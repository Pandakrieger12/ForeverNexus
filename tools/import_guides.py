"""Offline import for talents, class abilities, item values, enchants and reference gear sets.

python3 -I tools/import_guides.py <db.gz> <pack.zip> <wowsims checkout> --revision <commit> [--out dir]
The checkout needs ui/sim/talents/trees, ui/specs and assets/database/db.json of github.com/wowsims/forever (MIT)."""
import argparse
import collections
import gzip
import json
import math
from pathlib import Path
import re
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
from import_data import ROOT, digest, read_pack  # noqa: E402

TALENT = 'en de class tree index tier col max pre definition icon'.split()
ABILITY = 'en de class line level cost ranks icon'.split()
CLASSES = dict(warrior=1, paladin=2, hunter=3, rogue=4, priest=5, shaman=7, mage=8, warlock=9, druid=11)
GERMAN = dict(zip(CLASSES.values(), 'Krieger Paladin Jäger Schurke Priester Schamane Magier Hexenmeister Druide'.split()))
# Names of the talent trees as the client shows them. The client names win at run time where it offers them.
TREES = {
    1: ('Waffen', 'Furor', 'Schutz'), 2: ('Heilig', 'Schutz', 'Vergeltung'),
    3: ('Tierherrschaft', 'Treffsicherheit', 'Überleben'), 4: ('Meucheln', 'Kampf', 'Täuschung'),
    5: ('Disziplin', 'Heilig', 'Schatten'), 7: ('Elementar', 'Verstärkung', 'Wiederherstellung'),
    8: ('Arkan', 'Feuer', 'Frost'), 9: ('Gebrechen', 'Dämonologie', 'Zerstörung'),
    11: ('Gleichgewicht', 'Wilder Kampf', 'Wiederherstellung')}
# Class spells of the client tables that no recorded trainer sells: starting spells, class quests and open questions.
OTHER = {1: [[2457], [71], [355], [2458]], 2: [[20271], [679, 678, 1866, 680, 2495, 5569, 10332, 10333]],
         3: [[1515], [883], [982], [2641], [6991], [19801]], 4: [[1329283, 1329549]], 5: [[1309595, 1309633, 1309635, 1309636], [6346]],
         8: [[401502, 1237312, 1237313]], 9: [[688], [697], [712], [691], [1122], [18540]], 11: [[5487], [6795], [1066]]}
# One letter per value. The add-on reads the same letters.
STATS = {0: 'S', 1: 'A', 2: 'T', 3: 'I', 4: 'h', 5: 'd', 6: 'a', 7: 'f', 8: 'r', 9: 'y', 10: 'n', 11: 'w', 12: 'e', 13: 'P',
         14: 'k', 15: 'g', 16: 'l', 17: 'H', 18: 'C', 19: 'E', 20: 'z', 21: 'x', 22: 'D', 23: 'b', 24: 'B', 25: 'o', 26: 'p',
         27: 'm', 28: 'M', 29: 'u', 30: 'v', 31: 'j', 37: 'q', 39: 'i'}
DPS = 'W'
SLOTS = ('head neck shoulder back chest wrist hands waist legs feet finger1 finger2 trinket1 trinket2 '
         'main_hand off_hand ranged').split()
# Slot type of an enchant in the simulator -> item slot numbers of the client
ENCHANT_SLOT = {1: 1, 2: 2, 3: 3, 4: 15, 5: 5, 6: 9, 7: 10, 8: 6, 9: 7, 10: 8, 11: 11, 13: 16, 14: 18}


def slug(name):
    return re.sub(r'[^a-z0-9]+', '_', name.lower().replace("'", '').replace('’', '')).strip('_')


def pack_stats(values):
    out = []
    for key, value in sorted(values.items(), key=lambda kv: int(kv[0])):
        letter = STATS.get(int(key))
        if letter and value:
            if round(value) != value:
                raise ValueError(f'fractional value {key} {value}')
            out.append(f'{letter}{round(value)}')
    return ''.join(out)


def talents(sim, source, spells):
    rows, trees = {}, []
    for name, cls in CLASSES.items():
        data = json.loads((sim/'ui/sim/talents/trees'/f'{name}.json').read_text())
        if len(data) != 3:
            raise ValueError(f'{name}: {len(data)} trees')
        for number, tree in enumerate(data, 1):
            at = {}
            trees.append([cls*10+number, cls, number, tree['name'], TREES[cls][number-1]])
            for index, t in enumerate(tree['talents'], 1):
                i, where = t['spellId'], (t['location']['rowIdx'], t['location']['colIdx'])
                spell = source['spell'].get(str(i))
                if i in rows or where in at or not spell or not spell.get('d'):
                    raise ValueError(f'talent {t["fancyName"]} {i} is unknown to the client data')
                pre = t.get('prereqLocation')
                de, icon = spells.get(i, (None, None))
                rows[i] = [[spell.get('n') or t['fancyName'], de, cls, cls*10+number, index, where[0], where[1], t['maxPoints'],
                            at[pre['rowIdx'], pre['colIdx']] if pre else None, t['definitionId'], icon], {}]
                at[where] = i
    return rows, trees


def abilities(source, spells, trainers):
    """Class spells grouped by name: every rank with level and price from the class trainers."""
    found = {}
    for npc, t in source['trainer'].items():
        if t.get('t') != 0 or t.get('cl') not in GERMAN:
            continue
        for teach, (cost, _, _, level) in t['s'].items():
            learn = (source['tspell'].get(teach) or {}).get('learn') or int(teach)
            spell = source['spell'].get(str(learn)) or {}
            name = spell.get('n') or (source['tspell'].get(teach) or {}).get('n')
            if not name or not level:
                continue
            entry = found.setdefault((t['cl'], name), {'ranks': {}, 'npcs': set()})
            old = entry['ranks'].get(learn)
            # Trainers can ask different prices by reputation or city. The lowest seen price counts.
            entry['ranks'][learn] = (level, min(cost, old[1]) if old else cost)
            if int(npc) in trainers:
                entry['npcs'].add(int(npc))
    rows, uses = {}, collections.Counter()
    for entry in found.values():
        entry['ranks'] = sorted(entry['ranks'].items(), key=lambda kv: (kv[1][0], kv[0]))
        uses[entry['ranks'][0][0]] += 1
    for (cls, name), entry in sorted(found.items()):
        ranks = entry['ranks']
        first, last = ranks[0][0], ranks[-1][0]
        line = (source['sla'].get(str(last)) or source['sla'].get(str(first)) or [[None]])[0][0]
        if not line:
            continue  # Trainer lists of Classic servers. The Forever client no longer gives these spells to a class.
        # Spells such as Parry belong to several classes and need one record per class.
        i = first if uses[first] == 1 else cls*10_000_000+first
        if i in rows:
            raise ValueError(f'ability id {i} is used twice')
        de, icon = spells.get(first, (None, None))
        rows[i] = [[name, de, cls, line, ranks[0][1][0], ranks[0][1][1], len(ranks), icon],
                   {'ranks': ','.join(f's{s}:{level}:{cost}' for s, (level, cost) in ranks),
                    **({'npcs': ','.join(f'n{n}' for n in sorted(entry['npcs']))} if entry['npcs'] else {})}]
    for cls, spellbook in OTHER.items():
        for ranks in spellbook:
            entries = [source['spell'][str(i)] for i in ranks]
            line = source['sla'][str(ranks[0])][0][0]
            de, icon = spells.get(ranks[0], (None, None))
            if ranks[0] in rows or (cls, entries[0]['n']) in found:
                raise ValueError(f'ability {ranks[0]} is sold by trainers')
            rows[ranks[0]] = [[entries[0]['n'], de, cls, line, entries[0]['lvl'], 0, len(ranks), icon],
                              {'ranks': ','.join(f"s{i}:{e['lvl']}:0" for i, e in zip(ranks, entries))}]
    return rows


# Assumed attacks or received hits per minute for effects that only name a chance. An own estimate.
EVENTS = 20


def average(effects):
    """Average gain of temporary effects: value x share of the time. None when no share can be derived."""
    total = {}
    for e in effects:
        stats, seconds = (e.get('scalingOptions') or {}).get('0', {}).get('stats'), e.get('effectDurationMs', 0)/1000
        if not stats or not seconds:
            continue
        proc, use = e.get('proc') or {}, e.get('onUse') or {}
        if use.get('cooldownMs'):
            share = min(1, seconds*1000/use['cooldownMs'])
        elif proc.get('ppm') or proc.get('procChance'):
            rate = proc.get('ppm') or proc['procChance']*EVENTS
            pause = 60/rate + proc.get('icdMs', 0)/1000
            # An effect that is triggered again while active only starts over.
            share = seconds/pause if proc.get('icdMs') else 1-math.exp(-seconds/pause)
        else:
            continue
        for stat, amount in stats.items():
            total[stat] = total.get(stat, 0)+amount*min(1, share)
    return {k: round(v) for k, v in total.items() if round(v)}


def items(db):
    """Fixed values of equipment. Items with random suffixes only have their fixed part.
    ! marks a special effect, ~ random values, * starts the average gain of a temporary effect."""
    out = {}
    for item in db['items']:
        base = item['scalingOptions']['0']
        text = pack_stats(base.get('stats', {}))
        if base.get('unroundedDps'):
            text += f"{DPS}{round(base['unroundedDps']*10)}"
        marks = ''
        if item.get('itemEffects'):
            marks += '!'
        if item.get('randomSuffixOptions'):
            marks += '~'
        gain = pack_stats(average(item.get('itemEffects') or []))
        if text or marks:
            out[item['id']] = text+marks+('*'+gain if gain else '')
    return out


def enchants(db, spells, known):
    out = []
    for e in db['enchants']:
        values = pack_stats({i: v for i, v in enumerate(e.get('unitStats', {}).get('stats', []))})
        if not values:
            continue
        for kind in [e['type'], *e.get('extraTypes', [])]:
            if kind not in ENCHANT_SLOT:
                raise ValueError(f'enchant slot {kind}')
            item, spell = e.get('itemId'), e.get('spellId')
            taught = [*e.get('applySpellIds', []), spell]
            recipe = next((s for s in taught if s in known), None)
            out.append([e['effectId'], ENCHANT_SLOT[kind], e.get('enchantType'), e['name'], spells.get((taught or [0])[0], (None,))[0],
                        item, recipe, e.get('lvl'), values, e.get('classAllowlist')])
    out.sort(key=lambda r: (r[1], r[0], r[3]))
    return out


def gear(sim, db, report):
    """The published reference sets with item and enchant numbers. SIML files name things, JSON files number them."""
    byslug, enchant = {}, {}
    for item in db['items']:
        byslug.setdefault(slug(item['name']), []).append(item)
    for e in db['enchants']:
        name = slug(e['name'])
        for short in {name, re.sub(r'^enchant_', '', name)}:
            enchant.setdefault(short, set()).add(e['effectId'])
            enchant.setdefault(f"{short}_{e['effectId']}", set()).add(e['effectId'])

    def item_id(word, where):
        match = re.match(r'^(.*?)(?:_ilvl(\d+))?$', word)
        found = byslug.get(word) or byslug.get(match[1]) or []
        if match[2]:
            found = [i for i in found if i['scalingOptions']['0']['ilvl'] == int(match[2])]
        numbered = re.match(r'^(.*)_(\d+)$', word)
        if not found and numbered:
            found = [i for i in byslug.get(numbered[1], []) if i['id'] == int(numbered[2])]
        if len(found) != 1:
            report.append(f'{where}: {word} is {"ambiguous" if found else "unknown"}')
            return None
        return found[0]['id']

    def enchant_id(word, slot):
        found = enchant.get(word) or enchant.get(re.sub(r'_(\d+)$', '', word)) or set()
        return min(found) if len(found) == 1 else None

    sets = {}
    base = sim/'ui/specs'
    for path in sorted(base.rglob('gear_sets/**/*')):
        if not path.name.endswith(('.gear.json', '.gear.siml')) or 'item_swap' in path.name:
            continue
        key = str(path.relative_to(base)).replace('/gear_sets/', '/').rsplit('.gear.', 1)[0]
        cells = []
        if path.suffix == '.json':
            for slot, entry in enumerate(json.loads(path.read_text())['items']):
                if entry.get('id'):
                    cells.append((slot, entry['id'], entry.get('enchant')))
        else:
            for line in path.read_text().splitlines():
                match = re.match(r'^\s*(\w+)\s+(\S.*)$', line.split('//')[0])
                if match and match[1] in SLOTS:
                    words = re.split(r'\s\+\s', match[2].strip())
                    number = item_id(words[0].split()[0], key)
                    if number:
                        cells.append((SLOTS.index(match[1]), number, enchant_id(words[1].strip(), match[1]) if len(words) > 1 else None))
        sets[key] = cells
    return sets


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('source', type=Path)
    parser.add_argument('pack', type=Path)
    parser.add_argument('sim', type=Path)
    parser.add_argument('--revision', required=True)
    parser.add_argument('--out', type=Path, default=ROOT/'data')
    args = parser.parse_args()
    report = []
    with tempfile.TemporaryDirectory() as tmp:
        source = json.load(gzip.open(args.source))
        db, day, _ = read_pack(args.pack, Path(tmp)/'pack.sqlite')
        spells = {r['id']: (r['name_de'], r['icon']) for r in db.execute('select id,name_de,icon from spells')}
        for key, name in source['loc']['deDE']['spell'].items():
            old = spells.get(int(key), (None, None))
            spells[int(key)] = (old[0] or name, old[1])
        rows = {n: [json.loads(line) for line in (args.out/(n+'.jsonl')).open(encoding='utf8')] for n in ('items', 'recipes', 'npcs')}
        sim = json.loads((args.sim/'assets/database/db.json').read_text())
        found, trees = talents(args.sim, source, spells)
        learned = abilities(source, spells, {row[0] for row in rows['npcs']})
        values = items(sim)
        known = {row[0] for row in rows['items']}
        wear = {row[0]: row[1][7] for row in rows['items']}
        report.append(f'item values without a catalogue entry: {sum(i not in known for i in values)}')
        report.append(f'equipment without values: {sum(bool(s) and i not in values for i, s in wear.items())}')
        values = {i: v for i, v in values.items() if i in known}
        sets = gear(args.sim, sim, report)
        missing = sorted({i for cells in sets.values() for _, i, _ in cells if i not in known})
        report.append(f'set items without a catalogue entry: {missing}')
        extra = dict(schema=1, revision=args.revision, date=day, trees=trees,
                     classes=[[i, name.title(), GERMAN[i]] for name, i in CLASSES.items()],
                     enchants=enchants(sim, spells, {row[0] for row in rows['recipes']}),
                     sets={k: [c for c in v if c[1] in known] for k, v in sets.items()},
                     databaseSHA256=digest(args.source), packSHA256=digest(args.pack),
                     itemsSHA256=digest(args.sim/'assets/database/db.json'),
                     fields=dict(talents=TALENT, abilities=ABILITY), coverage=dict(
                         talents=dict(count=len(found), german=sum(bool(r[0][1]) for r in found.values())),
                         abilities=dict(count=len(learned), german=sum(bool(r[0][1]) for r in learned.values())),
                         values=len(values)), report=report)
    for name, table in (('talents', found), ('abilities', learned)):
        with (args.out/(name+'.jsonl')).open('w', encoding='utf8', newline='\n') as f:
            for i in sorted(table):
                f.write(json.dumps([i, *table[i]], ensure_ascii=False, separators=(',', ':'))+'\n')
    with (args.out/'values.json').open('w', encoding='utf8', newline='\n') as f:
        f.write('{\n'+',\n'.join(f'"{i}":{json.dumps(values[i])}' for i in sorted(values))+'\n}\n')
    lines = [f'{json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}' for k, v in extra.items() if k not in ('enchants', 'sets')]
    lines.append('"enchants": [\n'+',\n'.join(json.dumps(e, ensure_ascii=False) for e in extra['enchants'])+'\n]')
    lines.append('"sets": {\n'+',\n'.join(f'{json.dumps(k)}: {json.dumps(v)}' for k, v in sorted(extra['sets'].items()))+'\n}')
    (args.out/'classes.json').write_text('{\n'+',\n'.join(lines)+'\n}\n', encoding='utf8', newline='\n')
    for line in report:
        print(line)
    print(extra['coverage'])


if __name__ == '__main__':
    main()
