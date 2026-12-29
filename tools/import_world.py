"""Normalise NPCs, objects, quests, recipes, instances and zones for Forever Nexus.

Every record carries an evidence letter:
  o  observed by players in WoW Forever (Community Data Pack or ForeverDB recordings)
  d  listed by a Forever-specific source (QuestieDB Forever, AllTheThings Forever, client tables)
  r  reference relation without Forever confirmation. Shown with a warning, never with a rate.
Records known only from Classic server databases are left out.
Relations are compact strings, because thousands of small Lua tables cost far more memory.
"""
import collections
import re

NPC = 'en de title titleDe min max rank type side roles evidence respawn health reputation gold kills'.split()
OBJECT = 'en de kind skill evidence respawn'.split()
QUEST = ('en de level min side races classes zone sort flags evidence xp money skill rank '
         'faction reputation text textDe parent given seconds runs').split()
RECIPE = 'en de skill learn yellow green grey item count evidence origin fee'.split()
INSTANCE = 'en de raid min max evidence runs minutes money value xp group level'.split()
ZONE = 'en de parent type low high'.split()
TYPES = {n: i for i, n in enumerate(('Beast Dragonkin Demon Elemental Giant Undead Humanoid Critter '
                                     'Mechanical').split(), 1)}
RANKS = {'normal': 0, 'elite': 1, 'rareelite': 2, 'worldboss': 3, 'rare': 4}
TEST = re.compile(r'\b(DNT|NYI|TEST|UNUSED|PH|DEPRECATED|REUSE|TXT|QA[A-Z]*)\b|\bQAEnchant|^Monster - |^(Test|Deprecated|Unused) '
                  r'|^(Fast|Level \d+|\d+) .*\bTest\b|^(JYoo|Twain|Eric|JEFF)\b.*\b[Tt]est|[Pp]laceholder')
FACTION_RACES = {1: 77, 2: 178}
# Relations whose cells are values and not links
PLAIN = {'pos', 'cast', 'immune', 'w', 'rep', 'how', 'ranks', 'st', 'fx'}
SCHOOLS = 'physical holy fire nature frost shadow arcane'.split()
# What a spell does, read from the English description of the Forever client. Shown as an overview of boss abilities.
EFFECTS = [('s', r'\bstun'), ('f', r'\bfear|\bflee|\bhorrif'), ('q', r'\bsilenc|cannot cast|\binterrupt'), ('h', r'\bheal(s|ing)\b|restores? .{0,30}health'),
           ('m', r'\bsummon|\bcalls? (for|forth)'), ('k', r'\bknock(s|ed|ing)? ?(back|down|up|away)?'),
           ('a', r'\bnearby (enem|play|foe)|all (enem|play|foe)|enemies (in|within|around)|in front of|\bcone\b|in an? area|radius'),
           ('d', r'over \S+ (sec|min)|every \S+ ?(sec|min)?|\bbleed'), ('p', r'\bpoison'), ('i', r'\bdisease|\binfect'), ('c', r'\bcurs'),
           ('r', r'\bslow|movement speed|\broot|immobili|\bfreez|\bfroz'), ('t', r'\bpolymorph|\btransform|\bsleep|\bcharm|mind control|\bcontrol of'),
           ('b', r'\bincreas\w+ (its|the caster|their|attack|damage|physical|melee)|\benrage|\bfrenzy')]
EFFECTS = [(k, re.compile(v, re.I)) for k, v in EFFECTS]
NODES = {'h': 'herb', 'm': 'ore', 'f': 'pool'}
SPOTS = 40
# Reputation takes 5 to 20 percent off a price, a PvP rank another 10 percent.
DISCOUNTS = (0.95, 0.9, 0.85, 0.8, 0.855, 0.81, 0.765, 0.72)


# Developer prefixes such as "OLDThug Belt", "(OLD)Axe", "zzOLD…", "[TMP] …" and "… (DND)"
MARKED = re.compile(r'^(zz)?\(?OLD\)?[A-Z ]| OLD$|\bDND\b|^\[TMP\]|^DEBUG |PLACEHOLDER')


def test_name(name):
    return bool(TEST.search(name or '') or MARKED.search(name or ''))


def test_item(name):
    return test_name(name) or bool(re.search(r'(?<!High )\b(test|deprecated?|delete me)\b', name, re.I))


def clean(text):
    """Quest text without client control sequences; $B marks line breaks, $N and $C stay readable."""
    if not text:
        return None
    text = re.sub(r'\$[Bb]', ' ', text)
    text = re.sub(r'\$[Gg]([^:;]*):([^;]*);', r'\1/\2', text)
    text = text.replace('$N', '<Name>').replace('$n', '<Name>').replace('$C', '<Class>').replace('$c', '<Class>')
    text = text.replace('$R', '<Race>').replace('$r', '<Race>').replace('|', '/')
    return ' '.join(text.split()) or None


def discounted(low, high):
    """A price that is lower by exactly one of these steps is no other price."""
    return low < high and any(abs(high*d-low) <= 1 for d in DISCOUNTS)


def label(text):
    return ' '.join(text.replace('|', '/').split()) if text else None


def number(v):
    return v if type(v) is int and v > 0 else None


def join(rows, sep=';'):
    return sep.join(rows) or None


def fields(*values):
    """Colon separated cells, trailing blanks removed."""
    return ':'.join('' if v is None else str(v) for v in values).rstrip(':')


class World:
    def __init__(self, source, db, items, listed=None):
        self.s, self.db, self.items, self.listed = source, db, items, listed or {}
        self.de = source['loc']['deDE']
        self.nyi = source['nyi']
        self.zone_names, self.compare = {}, collections.defaultdict(lambda: [0, 0])
        self.maps = {int(k) for k in source['umap']} - {947, 1463, 1464, 2665}
        self.pack = {t: {r['id']: r for r in db.execute(f'select * from {t}s')} for t in ('npc', 'object', 'quest')}
        self.report = collections.Counter()
        self.rel = collections.defaultdict(lambda: collections.defaultdict(list))
        seen = {k for t in ('seen', 'cseen') for k in source[t]}
        seen |= {'c'+k for t in ('npcok', 'vp', 'vendx', 'trn', 'ncast', 'nhp') for k in source[t] if k.isdigit()}
        self.recorded = seen
        self.quests = self.quest_ids()

    # ---- which records belong to Forever
    def forever(self, table, key):
        """Sources 0 to 4 are client tables, QuestieDB Forever and AllTheThings Forever."""
        return bool(self.s['src'][table].get(key, 0) & 0b11111)

    def evidence(self, kind, i):
        table, code, pack = dict(n=('npc', 'c', 'npc'), o=('obj', 'o', 'object'))[kind]
        if i in self.pack[pack] or code+str(i) in self.recorded:
            return 'o'
        return 'd' if self.forever(table, str(i)) else None

    def quest_ids(self):
        out = {}
        for key, row in self.s['quest'].items():
            i = int(key)
            observed = i in self.pack['quest'] or key in self.s['qinfo'] or key in self.s['qsp']
            flags = self.s['qflag'].get(key, '')
            if not row[0] or 'q'+key in self.nyi or 'u' in flags or test_name(row[0].replace('Test of', '')):
                self.report['quests: unavailable or test'] += 1
            elif key in self.s['qnoclient'] and not observed:
                self.report['quests: unknown to the Forever client'] += 1
            elif observed or self.forever('quest', key):
                out[i] = 'o' if observed else 'd'
            else:
                self.report['quests: Classic sources only'] += 1
        return out

    # ---- positions as "map*observed=x,y,x,y;..." in thousandths of the map
    def spots(self, code, i):
        out = collections.OrderedDict()
        known = collections.Counter()

        def add(ui, x, y, observed):
            if ui not in self.maps or not (0 < x < 1000 and 0 < y < 1000):
                self.report['positions: off map'] += 1
                return
            points = out.setdefault(ui, [])
            if len(points) < SPOTS and not any(abs(a-x) < 8 and abs(b-y) < 8 for a, b in points):
                points.append((x, y))
                known[ui] += observed
        for ui, x, y in self.observed.get(code+str(i), ()):
            add(ui, x, y, True)
        for table, observed in (('spm', False), ('spz', False)):
            for ui, p in self.s[table].get(code+str(i), {}).items():
                for x, y in zip(p[::2], p[1::2]):
                    add(int(ui), x, y, observed)
        if len(out) > 1:
            for ui in (1414, 1415):
                out.pop(ui, None)
        return join(f"{ui}{'*'+str(known[ui]) if known[ui] else ''}={','.join(f'{x},{y}' for x, y in p)}"
                    for ui, p in sorted(out.items()) if p)

    def prepare_spots(self):
        self.observed = collections.defaultdict(list)
        for t, i, ui, x, y in self.db.execute('select type,id,zone,x,y from positions order by type,id,zone,x,y'):
            self.observed[('c' if t == 'npc' else 'o')+str(i)].append((ui, round(x*1000), round(y*1000)))

    # ---- relations
    def loot(self):
        """Keep the larger of two samples. They may overlap, so they are never added."""
        best = {}
        for t, i, prof, item, hits, tries in self.db.execute('select type,id,profession,item,drops,opened from loot'):
            if t not in ('npc', 'object') or not 0 < hits <= tries:
                raise ValueError('bad loot record')
            best[('n' if t == 'npc' else 'o')+str(i), item, prof] = hits, tries, 'p'
        for code, rows in self.s['seen'].items():
            kind = {'c': 'n', 'o': 'o', 'i': 'i'}[code[0]]
            for item, (hits, tries) in rows.items():
                if not 0 < hits <= tries:
                    self.report['loot: inconsistent sample'] += 1
                    continue
                key = kind+code[1:], int(item), 0
                if kind == 'i' and int(code[1:]) not in self.items:
                    continue
                if key not in best or tries > best[key][1]:
                    best[key] = hits, tries, 'd'
        for (src, item, prof), (hits, tries, origin) in best.items():
            if item in self.items and 'i'+str(item) not in self.nyi:
                self.rel['i'+str(item)]['d'].append((-hits/tries, -tries, fields(src, hits, tries, prof or None, origin)))
                self.rel[src]['loot'].append((-hits/tries, -tries, fields('i'+str(item), hits, tries, prof or None, origin)))
                self.report['relations: loot'] += 1

    def vendors(self):
        rows = {}
        for npc, item, count, limited in self.db.execute('select npc,item,count,limited from vendors'):
            rows[npc, item] = [None, None, limited, None, None, 'o']
        for npc, stock in self.s['vp'].items():
            for item, r in stock.items():
                row = rows.setdefault((int(npc), int(item)), [None]*5+['o'])
                row[0], row[1], row[2] = number(r[0]), number(r[1]), row[2] or number(r[2])
        for npc, stock in self.s['vendx'].items():
            for item, r in stock.items():
                row = rows.setdefault((int(npc), int(item)), [None]*5+['o'])
                row[0], row[1], row[2] = number(r.get('p')), number(r.get('s')), number(r.get('n')) or row[2]
                if r.get('c'):
                    row[4] = '+'.join(f"{str(a).replace('cur:', 'c')}*{n}" for a, n in r['c'])
        known = {npc for npc, _ in rows}
        # Items credited only through Kovarel were licensed to ForeverDB, not to this project.
        kovarel = {i for f in self.s['kovrep'].values() for l in f.values() for i in l}
        for item, sellers in self.s['vend'].items():
            for npc in sellers:
                if npc not in known and int(item) not in kovarel:
                    rows.setdefault((npc, int(item)), [None]*5+['r'])
        for (npc, item), row in sorted(rows.items()):
            if item not in self.items or self.evidence('n', npc) is None:
                continue
            restock = self.s['vlim'].get(str(npc), {}).get(str(item))
            if restock:
                row[2], row[3] = row[2] or restock[0], number(restock[1])
            base = self.items[item][0]
            if row[0] and base[17] and (row[1] or 1) == (base[18] or 1):
                # Friendly vendors sell cheaper. The full price is the one that everybody pays.
                if discounted(row[0], base[17]):
                    row[0] = base[17]
                    self.report['vendor prices: discount removed'] += 1
                self.compare['price: seen at the vendor / client'][row[0] != base[17]] += 1
            order = (row[5] == 'r', npc)
            self.rel['i'+str(item)]['v'].append((*order, fields('n'+str(npc), *row)))
            self.rel['n'+str(npc)]['sells'].append((row[5] == 'r', item, fields('i'+str(item), *row)))
            self.report['relations: vendor '+row[5]] += 1

    def rewards(self):
        rows, observed = {}, set()
        for q, item, count, choice in self.db.execute('select quest,item,count,choice from quest_rewards'):
            rows[q, item] = count, choice, 'o'
            observed.add(q)
        for q, info in self.s['qinfo'].items():
            for name, choice in (('rw', 0), ('ch', 1)):
                for item in info.get(name) or []:
                    rows.setdefault((int(q), item), (1, choice, 'o'))
                    observed.add(int(q))
        for item, quests in self.s['rew'].items():
            for q in quests:
                if q not in observed:
                    detail = self.s['qrw'].get(str(q)) or [None]*4
                    rows.setdefault((q, int(item)), (1, int(int(item) in ((detail+[None]*4)[2] or [])), 'r'))
        for (q, item), row in sorted(rows.items()):
            if q in self.quests and item in self.items:
                self.rel['i'+str(item)]['q'].append(fields('q'+str(q), *row))
                self.rel['q'+str(q)]['reward'].append(fields('i'+str(item), *row))
                self.report['relations: reward '+row[2]] += 1

    def listings(self, instances):
        """Where the WoWSims Forever database places items that no other source explains. Shown as listed, without a rate."""
        places = {row[0]: i for i, (row, _) in instances.items()}
        areas = {int(k): v for k, v in self.zone_names.items()}
        for i, twin in self.listed.items():
            rel = self.rel['i'+str(i)]
            if i not in self.items or any(rel.get(k) for k in 'dbvqcwt'):
                continue
            where, how = [], []
            for entry in twin.get('sources', []):
                for kind, v in entry.items():
                    if kind == 'drop':
                        if v.get('npcId') and len(where) < 8 and self.evidence('n', v['npcId']):
                            where.append(f"n{v['npcId']}")
                        if v.get('zoneId') in areas and areas[v['zoneId']] in places:
                            where.append(f"d{places[areas[v['zoneId']]]}")
                        if v.get('otherName') == 'World Drop':
                            how.append('world')
                    elif kind == 'quest' and v.get('id') in self.quests:
                        where.append(f"q{v['id']}")
                    elif kind == 'soldBy' and v.get('npcId') and self.evidence('n', v['npcId']):
                        where.append(f"n{v['npcId']}")
                    elif kind == 'pvp':
                        how.append('pvp')
                    elif kind == 'rep' and str(v['repFactionId']) in self.s['rfac']:
                        how.append(f"rep:{v['repFactionId']}:{v['repLevel']}")
            rel['l'], rel['how'] = list(dict.fromkeys(where)), list(dict.fromkeys(how))
            self.report['items: source listed by WoWSims Forever'] += bool(where or how)

    def codes(self, values):
        for v in values or []:
            kind, i = {'c': 'n', 'o': 'o', 'i': 'i'}[v[0]], int(v[1:])
            if kind == 'i' and i not in self.items or kind != 'i' and self.evidence(kind, i) is None:
                self.report['links: unknown target'] += 1
                continue
            yield kind+str(i)

    def quest_links(self):
        givers = collections.defaultdict(lambda: collections.defaultdict(set))
        for q, role, t, i in self.db.execute('select quest,role,type,id from quest_npcs'):
            givers[q][role].add(('c' if t == 'npc' else 'o')+str(i))
        spots = collections.defaultdict(lambda: collections.defaultdict(list))
        for q, ui, x, y in self.db.execute('select quest,zone,x,y from quest_positions order by quest,objective,zone,x,y'):
            spots[q][ui].append((round(x*1000), round(y*1000)))
        starts = collections.defaultdict(list)
        for item, q in self.s['start'].items():
            starts[q].append('i'+item)
        for i in self.quests:
            key, rel = str(i), self.rel['q'+str(i)]
            detail = (self.s['qx'].get(key) or []) + [None]*24
            for role, table, extra in (('start', 'qg', starts[i]), ('end', 'qe', [])):
                merged = sorted(givers[i][role] | set(self.s[table].get(key) or []) | set(extra))
                for code in self.codes(merged):
                    rel[role].append(code)
                    self.rel[code]['starts' if role == 'start' else 'ends'].append('q'+key)
            for q in {detail[5], *(detail[19] or [])} - {None, i}:  # quests that only lead to another one
                if q in self.quests:
                    first, then = (i, q) if q == detail[5] else (q, i)
                    if f'q{then}' not in self.rel[f'q{first}']['lead']:
                        self.rel[f'q{first}']['lead'].append(f'q{then}')
                        self.rel[f'q{then}']['hint'].append(f'q{first}')
            for name, col in (('any', 2), ('all', 3), ('exclusive', 4)):
                rel[name] = [f'q{q}' for q in detail[col] or [] if q in self.quests]
            if detail[6] in self.quests:
                rel['next'].append(f'q{detail[6]}')
            for name, col, code in (('kill', 7, 'c'), ('use', 8, 'o'), ('need', 9, 'i'), ('need', 20, 'i')):
                for target in self.codes(code+str(t) for t in detail[col] or []):
                    if target not in rel[name]:
                        rel[name].append(target)
                        self.rel[target]['for'].append('q'+key)
            for target in self.codes(detail[22]):
                name = 'kill' if target[0] == 'n' else 'use'
                if target not in rel[name]:
                    rel[name].append(target)
                    self.rel[target]['for'].append('q'+key)
            rel['rep'] = [f'{f}:{v}' for f, v in zip((detail[14] or [])[::2], (detail[14] or [])[1::2])
                          if str(f) in self.s['rfac']]
            for table in (self.s['qsp'].get(key), detail[15], detail[21]):
                for ui, p in (table or {}).items():
                    spots[i][int(ui)] += zip(p[::2], p[1::2])
            out = []
            for ui, points in sorted(spots[i].items()):
                kept = []
                for x, y in points:
                    if ui in self.maps and 0 < x < 1000 and 0 < y < 1000 and len(kept) < SPOTS \
                            and not any(abs(a-x) < 10 and abs(b-y) < 10 for a, b in kept):
                        kept.append((x, y))
                if kept:
                    out.append(f"{ui}={','.join(f'{x},{y}' for x, y in kept)}")
            rel['pos'] = out

    # ---- output rows
    def npcs(self):
        roles = {'vendor': 'v', 'trainer': 't', 'flight_master': 'f'}
        out = {}
        for key, r in self.s['npc'].items():
            i = int(key)
            level = self.evidence('n', i)
            if level is None:
                self.report['npcs: Classic sources only'] += 1
                continue
            p, rel = self.pack['npc'].get(i), self.rel['n'+key]
            name = label(r[0] or p and p['name_en'])
            if not name or test_name(name) and level != 'o':
                self.report['npcs: unnamed or test'] += 1
                continue
            pos = self.spots('c', i)
            service = set(self.s['nsvc'].get(key, '')) | {roles[v] for v in (p and p['roles'] or '').split(',') if v}
            if rel['sells']:
                service.add('v')
            inside = sorted({self.area[a] for a in self.s['ind'].get('c'+key, []) if a in self.area} | self.bosses[i])
            if level != 'o' and not pos and not inside and not any(rel.values()):
                self.report['npcs: no position or relation'] += 1
                continue
            rank = RANKS[p['classification']] if p and p['classification'] else r[4]
            health = [h for h in self.s['nhp'].get(key) or [] if h[1]]
            kind = (self.s['ctype'].get(key) or [None])[0]
            for n, col in ((2, 'level_min'), (3, 'level_max')):
                if p and p[col] and r[n]:
                    self.compare[f"{('min', 'max')[n-2]}: ForeverDB / Data Pack"][p[col] != r[n]] += 1
            low, high = p and p['level_min'] or r[2], p and p['level_max'] or r[3]
            # -1 stands for a skull instead of a level, 9999 for creatures that scale with the player
            low, high = (v if v and 0 < v < 100 else None for v in (low, high))
            low, high = (min(low, high), max(low, high)) if low and high else (low or high, low or high)
            out[i] = [[name, label(self.de['npc'].get(key)), label(r[1]), label(self.de['npcsub'].get(key)),
                       low, high, rank, TYPES.get(kind),
                       self.s['nfac'].get(key), ''.join(sorted(service)) or None, level,
                       number(self.s['resp'].get(key)), number(health[0][1]) if health else None,
                       self.s['nrep'].get(key), *self.purse(key)],
                      dict(pos=pos, **{'in': join([f'd{d}' for d in inside], ',')}, cast=self.casts(key),
                           immune=join(fields(spell, n) for spell, (n, hit) in sorted(self.s['nimm'].get(key, {}).items(), key=lambda v: -v[1][0])
                                       if n >= 3 and not hit and (self.s['spell'].get(spell) or {}).get('n')))]
        return out

    def purse(self, key):
        """Average copper per looted corpse. Fewer than five corpses say nothing."""
        average, _, _, kills = self.s['gold'].get(key) or [None, None, None, 0]
        return [average, kills] if average and kills >= 5 else [None, None]

    def casts(self, key):
        """Seen casts first (spell:count:interrupted). Server references follow without a count, with trigger and pause."""
        seen, kicked = self.s['ncast'].get(key, {}), self.s['nkick'].get(key, {})
        listed = {k: v for k, v in self.s['nspell'].get(key, {}).items() if (self.s['spell'].get(k) or {}).get('n')}
        out = []
        for spell, count in sorted(seen.items(), key=lambda v: -v[1]):
            when = listed.pop(spell, [None, None, None])
            out.append(fields(spell, count, 1 if spell in kicked else None, when[0], number(when[1]), number(when[2])))
        for spell, when in sorted(listed.items(), key=lambda v: int(v[0])):
            out.append(fields(spell, None, 1 if spell in kicked else None, when[0], number(when[1]), number(when[2])))
        return join(out)

    def objects(self):
        out = {}
        for key, r in self.s['obj'].items():
            i, rel = int(key), self.rel['o'+key]
            level, node = self.evidence('o', i), self.s['gnode'].get(key)
            p = self.pack['object'].get(i)
            name = label(r[0] or p and p['name_en'])
            if level is None or not name or not (any(rel.values()) or node or level == 'o') or test_name(name) and level != 'o':
                continue
            kind = NODES.get((node or {}).get('k')) or ('chest' if key in self.s['treasure'] else None)
            out[i] = [[name, label(self.de['obj'].get(key)), kind, number((node or {}).get('sk')), level,
                       number(self.s['resp'].get('o'+key))], dict(pos=self.spots('o', i))]
        for i, p in self.pack['object'].items():
            if i not in out and p['name_en']:
                out[i] = [[label(p['name_en']), label(self.de['obj'].get(str(i))), None, None, 'o', None],
                          dict(pos=self.spots('o', i))]
        return out

    def quest_rows(self):
        zones = {v[0]: int(k) for k, v in self.s['umap'].items() if int(k) in self.maps}
        out = {}
        for i, level in self.quests.items():
            key = str(i)
            title, lv, low = self.s['quest'][key]
            detail = (self.s['qx'].get(key) or []) + [None]*24
            flags, info, p = self.s['qflag'].get(key, ''), self.s['qinfo'].get(key, {}), self.pack['quest'].get(i)
            side = 1 if 'A' in flags else 2 if 'H' in flags else None
            races = (detail[0] or 0) & 0x7fffffff
            if races in (0, 255, *FACTION_RACES.values()) or races & 255 == FACTION_RACES.get(side):
                races = None
            area = detail[10]
            zone, parent = None, area if area and area > 0 else 0
            while parent and not zone:
                place = self.s['area'].get(str(parent)) or [None, 0, 0]
                zone, parent = zones.get(place[0]), place[2]
            sort = -area if area and area < 0 else None
            inside = self.area.get(area)
            skill, rep = detail[13] or [None]*2, detail[18] or [None]*2
            text, german = self.s['qtext'].get(key) or {}, self.de['qtext'].get(key) or {}
            out[i] = [[label(title), label(self.de['quest'].get(key)), lv if lv and lv > 0 else None, number(low), side,
                       races, number(detail[1]), zone, sort, ''.join(sorted(set(flags) & set('bcepx'))) or None, level,
                       number(info.get('xb')) or number(p and p['xp']), number(info.get('m')) or number(p and p['money']),
                       skill[0], skill[1], rep[0], number(rep[1]), clean(info.get('o') or text.get('o')), clean(german.get('o')),
                       detail[16] if detail[16] in self.quests else None, detail[17] if detail[17] in self.items else None,
                       *(self.s['qwk'].get(key) or [None, None])],
                      dict(**{'in': f'd{inside}' if inside else None})]
        return out

    def recipes(self):
        names = {r['id']: r for r in self.db.execute('select id,name_en,name_de from spells')}
        packed = {r['spell']: r for r in self.db.execute('select * from recipes')}
        mats = collections.defaultdict(dict)
        for spell, item, count in self.db.execute('select spell,item,count from recipe_reagents'):
            mats[spell][item] = count
        teachers = collections.defaultdict(set)
        fees = {}
        for npc, spell, cost in self.db.execute('select npc,spell,cost from trainers'):
            teachers[spell].add(npc)
            if cost > 0:  # discounts by reputation only lower the price
                fees[spell] = max(cost, fees.get(spell, 0))
        out = {}
        for key, r in self.s['recipe'].items():
            i, p = int(key), packed.get(int(key))
            item = r.get('m')
            parts = {int(k): v for k, v in (r.get('re') or {}).items()}
            if p is None and not (self.s['sla'].get(key)):
                self.report['recipes: not in the Forever client'] += 1
                continue
            name = names.get(i)
            title = label((self.s['spell'].get(key) or {}).get('n') or name and name['name_en'])
            if not title or item and item not in self.items:
                self.report['recipes: unknown product'] += 1
                continue
            agreed = p is not None and p['profession'] == r['s'] and (not p['item'] or p['item'] == item)
            same = agreed and parts == mats[i]
            if p is not None and parts and mats[i]:
                self.compare['materials: ForeverDB / Data Pack'][parts != mats[i]] += 1
            if not same:
                self.report['recipes: materials differ between sources'] += 1
            use = parts if same or p is None else mats[i] or parts
            if any(k not in self.items for k in use):
                self.report['recipes: unknown material'] += 1
            use = {k: v for k, v in use.items() if k in self.items}
            trainers = sorted({n for n in set(r.get('t') or []) | teachers[i] if self.evidence('n', n)})
            books = sorted(b for b in r.get('i') or [] if b in self.items)
            out[i] = [[title, label(self.de['spell'].get(key) or name and name['name_de']), r['s'], number(r.get('l')),
                       number(r.get('y')), number(r.get('g')), number(r.get('r')), number(item),
                       number(p and p['item_count']) or (1 if item else None), 'o' if same else 'd', number(r.get('k')), fees.get(i)],
                      dict(mats=join(f'i{k}:{v}' for k, v in sorted(use.items())),
                           trainers=join([f"n{n}{':o' if n in teachers[i] else ''}" for n in trainers], ','),
                           books=join([f'i{b}' for b in books], ','))]
            if item:
                self.rel[f'i{item}']['c'].append(f'r{i}')
            for k in use:
                self.rel[f'i{k}']['u'].append(f'r{i}')
            for b in books:
                self.rel[f'i{b}']['t'].append(f'r{i}')
            for n in trainers:
                self.rel[f'n{n}']['teaches'].append(f'r{i}')
        return out

    def instances(self):
        self.area = {a: int(i) for i, v in self.s['inst'].items() for a in v['a']}
        self.bosses = collections.defaultdict(set)
        out = {}
        german = {r['instance']: r['name_de'] for r in self.db.execute('select instance,name_de from dungeon_entrances')}
        packed = collections.defaultdict(list)
        for r in self.db.execute('select instance,zone,x,y from dungeon_entrances order by instance,zone,x,y'):
            packed[r['instance']].append((r['zone'], round(r['x']*1000), round(r['y']*1000)))
        for key, r in self.s['inst'].items():
            i, bosses, top = int(key), [], []
            for b in r['b']:
                known = [n for n in b['n'] if self.evidence('n', n)]
                if not known:
                    self.report['bosses: unknown npc'] += 1
                    continue
                for n in known:
                    self.bosses[n].add(i)
                    row = self.s['npc'].get(str(n))
                    if row and row[3] and row[3] <= 63:
                        top.append(row[3])
                items = [x for x in b['i'] if x in self.items and 'i'+str(x) not in self.nyi]
                bosses.append(fields('+'.join(f'n{n}' for n in known), b['e'], ','.join(f'i{x}' for x in items)))
                for x in items:
                    for n in known:
                        self.rel[f'i{x}']['b'].append(f'n{n}:{i}')
                        self.rel[f'n{n}']['boss'].append(f'i{x}')
                    self.report['relations: boss loot list'] += 1
            rares = [n for n in r.get('r') or [] if self.evidence('n', n)]
            for n in rares:
                self.bosses[n].add(i)
            entrances = {}
            x = r.get('x') or []
            for spot in [*zip(x[::3], x[1::3], x[2::3]), *packed[i]]:
                if spot[0] in self.maps and spot[0] not in (1414, 1415) and not any(
                        s[0] == spot[0] and abs(s[1]-spot[1]) < 25 and abs(s[2]-spot[2]) < 25 for s in entrances):
                    entrances[spot] = 1
            maps = collections.defaultdict(list)
            for ui, a, b in entrances:
                maps[ui] += [a, b]
            out[i] = [[label(r['n']), label(self.de['map'].get(key) or german.get(i)), 1 if r.get('raid') else None,
                       number(r.get('lv')), max(top, default=None), 'd', *self.runs(key)],
                      dict(pos=join(f"{ui}={','.join(map(str, p))}" for ui, p in sorted(maps.items())),
                           bosses=join(bosses), rares=join([f'n{n}' for n in rares], ','),
                           quests=join([f'q{q}' for q in r.get('q') or [] if q in self.quests], ','))]
        return out

    def runs(self, key):
        """Medians of the recorded runs: count, minutes, coins, vendor value, experience, group size, player level."""
        d = self.s['dstat'].get(key)
        if not d or d['runs'] < 3:
            return [None]*7
        whole = lambda v: number(round(v)) if v else None
        return [d['runs'], whole(d.get('t') or d.get('ta')), whole(d.get('cp')), whole(d.get('vv')), whole(d.get('xp')), whole(d.get('g')), whole(d.get('lv'))]

    def professions(self):
        """Skinning rates per creature from Drop Tables. Every listed rate rests on at least three skinned corpses."""
        for item, rows in self.s['skin'].items():
            for npc, chance in rows if rows and isinstance(rows[0], list) else zip(rows[::2], rows[1::2]):
                if int(item) in self.items and self.evidence('n', npc) and chance > 0:
                    self.rel['i'+item]['skin'].append((-chance, npc, f'n{npc}:{chance}'))
                    self.rel[f'n{npc}']['skins'].append((-chance, int(item), f'i{item}:{chance}'))
                    self.report['relations: skinning'] += 1

    def effects(self):
        for item, rows in self.s['ieff'].items():
            row = self.items.get(int(item))
            if row and row[0][7]:
                self.rel['i'+item]['fx'] = [f'{e[0]}:{e[1]}' for e in rows if e[1] in (0, 1, 2) and (self.s['spell'].get(str(e[0])) or {}).get('n')]

    def spell(self, key):
        r = self.s['spell'][key]
        text = ' '.join(r.get(k) or '' for k in ('d', 'ad'))
        school = r.get('school') or 0
        # Bit masks with several schools stay empty
        school = next((n for n in range(7) if school == 1 << n), None)
        kinds = ''.join(k for k, test in EFFECTS if test.search(text)) or None
        return [label(r['n']), label(self.de['spell'].get(key)), school, number(r.get('cast')), kinds]

    def disenchants(self):
        """Client rules joined with the reference loot of Classic servers. The add-on never shows its chances as Forever values."""
        out = {}
        for n, (cls, sub, quality, low, high, loot, skill) in self.s['drule'].items():
            cells = [c for c in self.s['dloot'].get(str(loot)) or [] if c[0] in self.items]
            if cells:
                out[n] = [cls, sub, quality, low, high, skill, ';'.join(f'i{i}:{a}:{b}' for i, _, a, b in cells)]
        return out

    def hotfixes(self):
        out = {}
        for n, (day, text, keys) in self.s['hotfix'].items():
            links = [{'c': 'n'}.get(k[0], k[0])+k[1:] for k in keys]
            out[n] = [day, label(text), ','.join(links) or None]
        return out

    def zones(self, npcs):
        """Level range calculated from neutral and hostile creatures whose known spots are mostly in that zone."""
        levels = collections.defaultdict(list)
        for row, rel in npcs.values():
            spots = [p.partition('=') for p in (rel.get('pos') or '').split(';') if p]
            if spots and row[4] and row[4] <= 60 and row[8] is None and row[6] in (0, None) and row[7] != 8:
                ui = max(spots, key=lambda p: p[2].count(','))[0].partition('*')[0]
                levels[int(ui)].append(row[4])
        out = {}
        for key, r in self.s['umap'].items():
            i = int(key)
            if i in self.maps:
                lv = sorted(levels[i])
                low, high = (lv[len(lv)//5], lv[-1-len(lv)//5]) if len(lv) >= 12 and r[3] else (None, None)
                out[i] = [[r[0], label(self.de['uimap'].get(key)) or r[0], r[1], r[2], low, high], {}]
        return out

    def names(self, npcs, quests, recipes):
        """Only the skill, faction, category and spell names that exported rows use."""
        spells = {c.split(':')[0] for _, rel in npcs.values() for name in ('cast', 'immune') for c in (rel[name] or '').split(';') if c}
        spells |= {c.split(':')[0] for i in self.items for c in self.rel['i'+str(i)].get('fx', ())}
        skills = {str(r[0][2]) for r in recipes.values()} | {str(r[0][13]) for r in quests.values() if r[0][13]}
        skills |= {str(r[0][11]) for r in self.items.values() if r[0][11]}
        english = {str(r['id']): r['name_en'] for r in self.db.execute('select id,name_en from professions')}
        english.update({'633': 'Lockpicking', '762': 'Riding', '39': 'Subtlety', '40': 'Poisons', '148': 'Horse Riding',
                        '149': 'Wolf Riding', '2938': 'Blacksmithing', '2941': 'Engineering', '2942': 'First Aid'})
        factions = {k: v for k, v in self.s['rfac'].items()}
        sort = {'1': 'Epic', '22': 'Seasonal', '24': 'Herbalism', '61': 'Warlock', '81': 'Warrior', '82': 'Shaman',
                '101': 'Fishing', '121': 'Blacksmithing', '141': 'Paladin', '161': 'Mage', '162': 'Rogue',
                '181': 'Alchemy', '182': 'Leatherworking', '201': 'Engineering', '221': 'Treasure Map',
                '261': 'Hunter', '262': 'Priest', '263': 'Druid', '264': 'Tailoring', '284': 'Special',
                '304': 'Cooking', '324': 'First Aid', '344': 'Legendary', '364': 'Darkmoon Faire',
                '365': "Ahn'Qiraj War", '366': 'Lunar Festival', '367': 'Reputation', '368': 'Scourge Invasion',
                '369': 'Midsummer', '641': 'Nightmare Incursions', '666': 'Make Camp', '676': 'Night Elf'}
        german = dict(self.de['qsort'], **{'141': 'Paladin'})
        return dict(
            skill={k: [english.get(k), self.de['skill'].get(k)] for k in sorted(skills, key=int) if english.get(k) or self.de['skill'].get(k)},
            faction={k: [v, self.de['faction'].get(k)] for k, v in factions.items()},
            sort={k: [v, german.get(k)] for k, v in sort.items()},
            spell={k: self.spell(k) for k in sorted(spells, key=int) if k in self.s['spell'] and self.s['spell'][k].get('n')},
            disenchant=self.disenchants(), hotfix=self.hotfixes())

    def finish(self, kind, rows):
        """Move collected relations into their rows and drop links to records that were left out."""
        out = {}
        for i, (row, rel) in rows.items():
            for name, values in self.rel.get(kind+str(i), {}).items():
                if not values:
                    continue
                if isinstance(values[0], tuple):
                    values = [v[-1] for v in sorted(values)]
                rel[name] = join(values, ',' if name in ('start', 'end', 'starts', 'ends', 'for', 'any', 'all', 'exclusive',
                                                           'next', 'kill', 'use', 'need', 'teaches', 'boss', 'c', 'u', 't', 'l', 'lead', 'hint') else ';')
            out[i] = [row, {k: v for k, v in sorted(rel.items()) if v}]
        return out

    def build(self):
        self.prepare_spots()
        self.loot()
        self.vendors()
        self.rewards()
        self.professions()
        self.effects()
        instances = self.instances()
        self.quest_links()
        for item, level in self.s['world'].items():
            if int(item) in self.items:
                self.rel['i'+item]['w'].append(str(level))
        recipes = self.recipes()
        self.listings(instances)
        npcs, objects, quests = self.npcs(), self.objects(), self.quest_rows()
        zones = self.zones(npcs)
        kinds = dict(n=npcs, o=objects, q=quests, r=recipes, d=instances, z=zones)
        kinds = {k: self.finish(k, v) for k, v in kinds.items()}
        items = {i: [row, {}] for i, row in ((i, r[0]) for i, r in self.items.items())}
        kinds['i'] = self.finish('i', items)
        return prune(kinds, self.report), self.names(npcs, quests, recipes)


LINK = re.compile(r'^([noqirdztabg])(\d+)')


def prune(kinds, report):
    """Remove relation entries whose target record is not exported."""
    for rows in kinds.values():
        for _, rel in rows.values():
            for name, text in list(rel.items()):
                if name in PLAIN:
                    continue
                if name == 'bosses':
                    groups = []
                    for group in text.split(';'):
                        who, encounter, items = (group.split(':')+['', ''])[:3]
                        who = '+'.join(t for t in who.split('+') if int(t[1:]) in kinds['n'])
                        items = ','.join(t for t in items.split(',') if t and int(t[1:]) in kinds['i'])
                        report['links: pruned bosses'] += not who
                        if who:
                            groups.append(f'{who}:{encounter}:{items}'.rstrip(':'))
                    rel[name] = ';'.join(groups)
                    if not groups:
                        del rel[name]
                    continue
                sep = ';' if ';' in text or ':' in text and ',' not in text else ','
                kept = [t for t in text.split(sep) if (m := LINK.match(t)) and int(m[2]) in kinds[m[1]]]
                report['links: pruned'] += len(text.split(sep))-len(kept)
                if kept:
                    rel[name] = sep.join(kept)
                else:
                    del rel[name]
    return kinds
