"""Generate load-on-demand Lua and a reproducible installation archive."""
import json
import re
from pathlib import Path
import shutil
import statistics
import sys
import zipfile

from import_data import KINDS, ROOT, SCHEMA, SCHEMAS, unique
from import_world import LINK, PLAIN
import stats

VERSION = '0.5.0-alpha'


def lua(value):
    if value is None:
        return 'nil'
    if type(value) is int:
        return str(value)
    if isinstance(value, str):
        if any(ord(c) < 32 for c in value) or '|' in value:
            raise ValueError(f'unsafe text: {value!r}')
        return json.dumps(value, ensure_ascii=False)
    if type(value) is float:
        return f'{value:.4g}'
    if isinstance(value, list):
        return '{'+','.join(map(lua, value))+'}'
    raise ValueError(value)


def read(path, fields, kind):
    rows = {}
    for line in path.read_text(encoding='utf8').splitlines():
        i, row, rel = json.loads(line, object_pairs_hook=unique)
        if type(i) is not int or i <= 0 or i in rows or len(row) != len(fields):
            raise ValueError(f'duplicate or invalid {kind} {i}')
        if not isinstance(row[0], str) or not row[0] or (row[1] is not None and not isinstance(row[1], str)):
            raise ValueError(f'invalid name {kind} {i}')
        if any(v is not None and type(v) not in (int, str) for v in row):
            raise ValueError(f'invalid value {kind} {i}')
        for name, text in rel.items():
            if not name.isalpha() or not isinstance(text, str) or not text:
                raise ValueError(f'invalid relation {kind} {i} {name}')
        rows[i] = row, rel
    return rows


def links(name, text):
    """Yield every typed link inside a relation string. The same syntax is parsed by Store.lua."""
    if name in PLAIN:
        return
    if name == 'bosses':
        text = ','.join(c for group in text.split(';') for c in [*group.split(':')[0].split('+'), *''.join(group.split(':')[2:]).split(',')] if c)
    for token in text.replace(';', ',').split(','):
        match = LINK.match(token)
        if not match:
            raise ValueError(f'invalid link {name}: {token}')
        yield match[1], int(match[2])


def spots(text):
    """Validate "map*observed=x,y,x,y;..." and yield map, observed count and points."""
    for part in text.split(';'):
        head, _, cells = part.partition('=')
        ui, _, seen = head.partition('*')
        values = [int(v) for v in cells.split(',')]
        if len(values) % 2 or not all(0 < v < 1000 for v in values) or int(seen or 0) > len(values)//2:
            raise ValueError(f'invalid position {part[:60]}')
        yield int(ui), int(seen or 0), list(zip(values[::2], values[1::2]))


def load(data):
    meta = json.loads((data/'manifest.json').read_text(encoding='utf8'))
    if meta['schema'] != SCHEMA:
        raise ValueError('incompatible manifest')
    kinds = {}
    for kind, title in KINDS.items():
        if meta['fields'][title] != SCHEMAS[kind]:
            raise ValueError(f'incompatible fields for {title}')
        kinds[kind] = read(data/(title+'.jsonl'), SCHEMAS[kind], kind)
        if len(kinds[kind]) != meta['coverage'][title]['count']:
            raise ValueError(f'incomplete {title}')
    for kind, rows in kinds.items():
        for i, (_, rel) in rows.items():
            for name, text in rel.items():
                for target, n in links(name, text):
                    if n not in kinds[target]:
                        raise ValueError(f'broken link {kind}{i}.{name}: {target}{n}')
                if name == 'pos':
                    for ui, _, _ in spots(text):
                        if ui not in kinds['z']:
                            raise ValueError(f'unknown map {ui}')
    return meta, kinds


# Guide records. Talents and abilities are imported, builds and guides are written by hand and checked here.
GUIDES = dict(t='talents', a='abilities', b='builds', g='guides')
BUILD = 'en de class tree role use source style talents'.split()
GUIDE = 'en de group class skill min max'.split()
ROLES, USES, SOURCES = ('tank', 'healer', 'dps'), ('level', 'pve', 'pvp'), ('sim', 'own', 'measured')
STAT = re.compile(r'^([SATIPhdafrynwekglHCEzxDbBopmMuvjqi]|mh|oh|rg)$')
BLOCKS = set('zones dungeons raids reference stats rolebuilds gold gather professions profession gathering rank build steps builds abilities'.split())


ACCESS = ('entrance', 'part', 'boss', 'shortcut')


def load_access(data, kinds):
    """Hand-checked entry requirements. Every item, quest and creature has to exist in the database."""
    out = {}
    for a in json.loads((data/'access.json').read_text(encoding='utf8'), object_pairs_hook=unique):
        if a['instance'] not in kinds['d'] or a['item'] not in kinds['i'] or a['kind'] not in ACCESS \
                or a.get('scope') not in (None, 'self', 'group') or not a['en'] or not a['de'] \
                or a.get('npc') and a['npc'] not in kinds['n'] or any(q[0] != 'q' or int(q[1:]) not in kinds['q'] for q in a.get('quests', [])):
            raise ValueError(f"invalid access rule {a}")
        out.setdefault(a['instance'], []).append([a['kind'], a['item'], ','.join(a.get('quests', [])) or None, a.get('npc'), a.get('scope'), a['en'], a['de']])
    return out


def points(build, trees, talents):
    """Digits per tree -> points per tree. Every rule of the talent window is checked."""
    parts, spent = build['talents'].split('-'), []
    if len(parts) > 3:
        raise ValueError(f"build {build['id']}: too many trees")
    for tree, digits in zip(trees, parts):
        cells = {row[TIER-1]: (i, row) for i, row in talents.items() if row[3] == tree}
        taken = {n: int(c) for n, c in enumerate(digits, 1)}
        if len(taken) > len(cells):
            raise ValueError(f"build {build['id']}: talents beyond the tree")
        ranks = {cells[n][0]: v for n, v in taken.items()}
        for n, v in taken.items():
            i, row = cells[n]
            above = sum(p for m, p in taken.items() if cells[m][1][TIER] < row[TIER])
            if v > row[MAX] or v and above < 5*row[TIER] or v and row[PRE] and ranks.get(row[PRE], 0) < talents[row[PRE]][MAX]:
                raise ValueError(f"build {build['id']}: {row[0]} cannot have {v} points")
        spent.append(sum(taken.values()))
    if sum(spent) != 51:
        raise ValueError(f"build {build['id']}: {sum(spent)} points")
    return spent


def load_guides(data, items):
    classes = json.loads((data/'classes.json').read_text(encoding='utf8'))
    fields = classes['fields']
    kinds = {k: read(data/(GUIDES[k]+'.jsonl'), fields[GUIDES[k]], k) for k in 'ta'}
    for k in 'ta':
        if len(kinds[k]) != classes['coverage'][GUIDES[k]]['count']:
            raise ValueError(f'incomplete {GUIDES[k]}')
    global TIER, MAX, PRE
    TIER, MAX, PRE = (fields['talents'].index(f) for f in ('tier', 'max', 'pre'))
    talents = {i: row for i, (row, _) in kinds['t'].items()}
    known = {k[0] for k in classes['classes']}
    spells = {}
    for k in 'at':  # a talent wins over the trainer entry of the same name
        for i, (row, _) in kinds[k].items():
            spells[row[2], row[0]] = f'{k}{i}'
    source = json.loads((data/'builds.json').read_text(encoding='utf8'), object_pairs_hook=unique)
    styles = {}
    for key, s in source['styles'].items():
        cls = s['tree']//10
        if cls not in known or s['role'] not in ROLES or s['evidence'] not in SOURCES or s['steps_evidence'] not in SOURCES:
            raise ValueError(f'invalid style {key}')
        if s.get('weapon') not in (None, 'two', 'dual', 'shield', 'dagger'):
            raise ValueError(f'invalid weapon rule {key}')
        if s.get('cap') not in (None, 'melee', 'spell') or not all(STAT.match(k) and v >= 0 for k, v in s['weights'].items()):
            raise ValueError(f'invalid weights {key}')
        steps = []
        for name, en, de in s['steps']:
            if (cls, name) not in spells:
                raise ValueError(f'style {key}: unknown spell {name}')
            steps.append([spells[cls, name], en, de])
        styles[key] = dict(s, steps=steps)
    kinds['b'], kinds['g'], body = {}, {}, dict(b={}, g={})
    for b in source['builds']:
        style = styles[b['style']]
        cls = style['tree']//10
        spent = points(b, [cls*10+n for n in (1, 2, 3)], talents)
        if b['id'] in kinds['b'] or b['use'] not in USES or b['source'] not in SOURCES or b['id']//100 != cls:
            raise ValueError(f"invalid build {b['id']}")
        tree = cls*10+1+spent.index(max(spent))
        kinds['b'][b['id']] = [b['en'], b['de'], cls, tree, style['role'], b['use'], b['source'], b['style'], b['talents']], {}
        for name in ('gear', 'later'):
            if name in b and b[name] not in classes['sets']:
                raise ValueError(f"build {b['id']}: unknown set {b[name]}")
        body['b'][b['id']] = {k: b[k] for k in ('gear', 'later') if k in b}
    for g in json.loads((data/'guides.json').read_text(encoding='utf8'), object_pairs_hook=unique):
        if g['id'] in kinds['g'] or not all(b in BLOCKS if isinstance(b, str) else len(b) == 2 and all(b) for b in g['body']):
            raise ValueError(f"invalid guide {g['id']}")
        kinds['g'][g['id']] = [g.get(f) for f in GUIDE], {}
        body['g'][g['id']] = g['body']
    used = {b[k] for b in body['b'].values() for k in b}
    sets = {k: v for k, v in classes['sets'].items() if k in used}
    for key, cells in sets.items():
        if any(i not in items for _, i, _ in cells):
            raise ValueError(f'set {key}: unknown item')
    tables = dict(trees={t[0]: t[1:] for t in classes['trees']}, classes={c[0]: c[1:] for c in classes['classes']},
                  styles=styles, sets=sets, enchants=classes['enchants'], build=body['b'], guide=body['g'])
    return classes, kinds, tables


def curve(items, known):
    """Strength of typical gear by level as a share of raid gear: weapon damage of uncommon and rare weapons.

    Percentages (hit, critical strike, haste) gain with the damage a character deals, fixed amounts do not. The
    weights of the simulations hold for raid gear, so the add-on scales percentages with this curve."""
    kind, level, quality, slot = (SCHEMAS['i'].index(f) for f in ('type', 'level', 'quality', 'slot'))
    hands = {False: [], True: []}
    for i, text in known.items():
        row, dps = items[int(i)][0], re.search(r'W(\d+)', text.split('*')[0])
        if dps and row[kind] == 2 and row[slot] in (13, 17, 21) and row[level]:
            hands[row[slot] == 17].append((row[level], row[quality], int(dps[1])))
    out = {}
    for at in range(15, 61):
        shares = []
        for weapons in hands.values():
            raid = [d for lv, q, d in weapons if lv == 60 and q == 4]
            near = [d for lv, q, d in weapons if abs(lv-at) <= 2 and q in (2, 3)]
            if len(raid) < 10 or len(near) < 5:
                raise ValueError(f'too few weapons at level {at}')
            shares.append(statistics.median(near)/statistics.median(raid))
        out[at] = max(out.get(at-1, 0), sum(shares)/2)
    # Too few weapons are known below level 15. The line down to a tenth at level 1 is an assumption.
    return [round(.1+(out[15]-.1)*(at-1)/14 if at < 15 else out[at], 3) for at in range(1, 61)]


def derive(kinds):
    """Reverse relations that only the generated package needs."""
    follow = {}
    for q, (_, rel) in kinds['q'].items():
        for name in ('any', 'all'):
            for _, before in links(name, rel[name]) if name in rel else ():
                follow.setdefault(before, set()).add(q)
        for _, after in links('next', rel['next']) if 'next' in rel else ():
            follow.setdefault(q, set()).add(after)
    for q, after in follow.items():
        kinds['q'][q][1]['follow'] = ','.join(f'q{i}' for i in sorted(after) if i != q)
    zones = {z: {k: set() for k in 'noqd'} for z in kinds['z']}
    for kind in 'nod':
        for i, (_, rel) in kinds[kind].items():
            for ui, _, _ in spots(rel['pos']) if 'pos' in rel else ():
                zones[ui][kind].add(i)
    zone = SCHEMAS['q'].index('zone')
    for q, (row, rel) in kinds['q'].items():
        if row[zone] in zones:
            zones[row[zone]]['q'].add(q)
        for kind, i in links('start', rel['start']) if 'start' in rel else ():
            if kind != 'i' and 'pos' in kinds[kind][i][1]:
                for ui, _, _ in spots(kinds[kind][i][1]['pos']):
                    zones[ui]['q'].add(q)
    for z, found in zones.items():
        kinds['z'][z][1].update({k: ','.join(f'{k}{i}' for i in sorted(v)) for k, v in found.items() if v})


# Load on demand packages: folder, global table, record kinds
PACKS = [('ForeverNexus_Data', 'ForeverNexusData', 'ir'), ('ForeverNexus_World', 'ForeverNexusWorld', 'nodz'),
         ('ForeverNexus_Quests', 'ForeverNexusQuests', 'q'), ('ForeverNexus_Guides', 'ForeverNexusGuides', 'tabg')]
ORDERS = dict(i=('quality', 'level', 'ilvl', 'sell'), n=('max', 'rank'), o=(), q=('level', 'min'), r=('learn', 'skill'),
              d=('min',), z=('low',), t=('tier',), a=('level',), b=(), g=())


def quote(text):
    """Long Lua string. The add-on compiles the text when a record of that range is needed for the first time."""
    level = 1
    while ']'+'='*level in text:
        level += 1
    return f"[{'='*level}[\n{text}]{'='*level}]"


# Records per text. Unpacking one text has to stay well below the time of a single frame.
CHUNK, FILE = 200, 20


def generate(data, base):
    meta, kinds = load(data)
    access = load_access(data, kinds)
    derive(kinds)
    classes, guides, extra = load_guides(data, kinds['i'])
    known = json.loads((data/'values.json').read_text(encoding='utf8'))
    names = json.loads((data/'names.json').read_text(encoding='utf8'))
    dust = {int(c.split(':')[0][1:]) for r in names['disenchant'].values() for c in r[6].split(';')}
    meta['known'] = stats.measure(kinds, known, access, dust)
    for i, text in json.loads((data/'values.json').read_text(encoding='utf8'), object_pairs_hook=unique).items():
        if not re.fullmatch(r'([A-Za-z]-?\d+)*[!~]*(\*([A-Za-z]-?\d+)+)?', text):
            raise ValueError(f'invalid values {i}: {text}')
        kinds['i'][int(i)][1]['st'] = text
    extra['curve'] = curve(kinds['i'], known)
    for _, (_, rel) in guides['a'].items():
        for _, n in links('npcs', rel['npcs']) if 'npcs' in rel else ():
            if n not in kinds['n']:
                raise ValueError(f'unknown trainer {n}')
    kinds.update(guides)
    titles = {**KINDS, **GUIDES}
    columns = {**SCHEMAS, 't': classes['fields']['talents'], 'a': classes['fields']['abilities'], 'b': BUILD, 'g': GUIDE}
    for folder, var, members in PACKS:
        dest = base/folder
        dest.mkdir(parents=True, exist_ok=True)
        scripts = []

        def write(name, text):
            (dest/(name+'.lua')).write_text(text+'\n', encoding='utf8', newline='\n')
            scripts.append(f'  <Script file="{name}.lua"/>')

        tables = ','.join(f'{k}={{}}' for k in members)
        write('Header', f'{var}={{schema={SCHEMA},chunks={{{tables}}},order={{{tables}}},names={{}},date='
              + lua(meta['date'])+',pack='+lua(meta['pack'])+',revision='+lua(meta['revision'])+',version='+lua(meta['version'])+'}')
        old = {k: v for k, v in meta.get('stale', {}).items() if k[0] in members}
        if old:
            write('Stale', f'{var}.stale='+value(old))
        for kind in members:
            rows, ids = kinds[kind], sorted(kinds[kind])
            parts = [f'local c = {var}.chunks.{kind}']
            for start in range(0, len(ids), CHUNK):
                some, lines = ids[start:start+CHUNK], ['local r,l=...']
                for i in some:
                    row, rel = rows[i]
                    while row and row[-1] is None:
                        row = row[:-1]
                    lines.append(f'r[{i}]={lua(row)}')
                    if rel:
                        cells = ','.join(f'["{k}"]={lua(v)}' for k, v in sorted(rel.items()) if v)
                        lines.append(f'l[{i}]={{{cells}}}')
                parts.append(f'c[#c+1]={{{some[0]},{some[-1]},{quote(chr(10).join(lines))}}}')
                if len(parts) > FILE or start+CHUNK >= len(ids):
                    write(f'{titles[kind].title()}{start//CHUNK//FILE:02d}', '\n'.join(parts))
                    parts = parts[:1]
            lists = []
            orders = [('id', None), ('en', 0), ('de', 1), *((c, columns[kind].index(c)) for c in ORDERS[kind])]
            for title, col in orders:
                def key(i):
                    row = rows[i][0]
                    if col in (0, 1):
                        name = (row[col] or row[0]).casefold()
                        # Quotes and brackets in front do not count
                        return re.sub(r'^\W+', '', name) or name, i
                    ascending = kind != 'i'
                    return row[col] is None, (row[col] or 0)*(1 if ascending else -1), i
                order = sorted(ids, key=key) if col is not None else ids
                lists.append(f"{var}.order.{kind}.{title}={lua(','.join(map(str, order)))}")
            write('Index_'+kind, '\n'.join(lists))
        used = {'ForeverNexus_Data': ('skill', 'set', 'faction'), 'ForeverNexus_World': ('spell', 'disenchant'),
                'ForeverNexus_Quests': ('sort',)}.get(folder, ())
        for table in used:
            cells = ',\n'.join(f'[{k}]={lua(v)}' for k, v in names[table].items())
            write('Names_'+table, f"{var}.names.{table}={quote('return {'+cells+'}')}")
        if folder == 'ForeverNexus_World':
            write('Access', f'{var}.access={value(access)}')
            write('Hotfix', f"{var}.hotfix={value({int(k): v for k, v in names['hotfix'].items()})}")
        if folder == 'ForeverNexus_Guides':
            for name, table in extra.items():
                write(name.title(), f'{var}.{name}={value(table)}')
        write('Ready', var+'.ready=true')
        (dest/'Data.xml').write_text('<Ui xmlns="http://www.blizzard.com/wow/ui/">\n'+'\n'.join(scripts)+'\n</Ui>\n', newline='\n')
    meta['coverage'].update({GUIDES[k]: dict(count=len(rows), german=sum(bool(row[1]) for row, _ in rows.values())) for k, rows in guides.items()})
    return meta


def value(v):
    """Lua literal for the small structured files (changelog, coverage, builds, guides)."""
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, dict):
        return '{'+','.join(f'[{k if type(k) is int else json.dumps(k)}]={value(x)}' for k, x in v.items())+'}'
    if isinstance(v, list):
        return '{'+','.join(map(value, v))+'}'
    return lua(v)


SECTIONS = [('features', 'New features'), ('improvements', 'Improvements'), ('fixes', 'Fixes'),
            ('important', 'Important changes'), ('limitations', 'Known limitations'), ('upcoming', 'Planned next')]


def changelog():
    releases = json.loads((ROOT/'data'/'changelog.json').read_text(encoding='utf8'))
    if releases[0]['version'] != VERSION:
        raise ValueError('changelog.json has no entry for this version')
    return releases


def changelog_markdown():
    out = ['# Changelog', '', '<!-- Generated by tools/build.py from data/changelog.json -->']
    for release in changelog():
        out += ['', f"## {release['version']} · {release['date']}"]
        for key, title in SECTIONS:
            if release.get(key):
                out += ['', f'### {title}', ''] + [f'- {entry[0]}' for entry in release[key]]
    return '\n'.join(out)+'\n'


def main():
    build = ROOT/'build'/'AddOns'
    if build.exists():
        shutil.rmtree(build)
    shutil.copytree(ROOT/'addon',build)
    addon = build/'ForeverNexus'
    meta = generate(ROOT/'data',build)
    (ROOT/'CHANGELOG.md').write_text(changelog_markdown(), encoding='utf8', newline='\n')
    (ROOT/'docs'/'datenbestand.md').write_text(stats.markdown(meta, meta['known'], stats.read(ROOT/'data')), encoding='utf8', newline='\n')
    (addon/'Changelog.lua').write_text(
        'local _, N = ...\nN.changelog='+value(changelog())+'\nN.coverage='+value(stats.table(meta, meta['known']))+'\nN.database='+value(dict(version=meta['version'], date=meta['date'], pack=meta['pack']))+'\n',
        encoding='utf8', newline='\n')
    for f in ('NOTICE.md','LICENSE','README.md','CHANGELOG.md'):
        shutil.copyfile(ROOT/f,addon/f)
    shutil.copytree(ROOT/'licenses',addon/'licenses')
    # Include the editable data, keep external build programs out of AddOns.
    src = addon/'Source'
    shutil.copytree(ROOT/'data',src/'data')
    (src/'README.txt').write_text(
        'Editable source for the generated Lua catalogue: data/*.jsonl, data/names.json and data/manifest.json.\n'
        'Build and import scripts and complete project history (GPLv3):\n'
        'https://github.com/Pandakrieger12/ForeverNexus/tree/main/tools\n'
        'https://git.thac.dev/Pandakrieger12/ForeverNexus/-/tree/main/tools\n'
        'For a tagged release, select v'+VERSION+'. Run python3 tools/build.py in the source checkout.\n',
        newline='\n')
    out = ROOT/'dist'/f'ForeverNexus-v{VERSION}.zip'
    out.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(out,'w') as archive:
        for path in sorted(build.rglob('*')):
            if path.is_file():
                name = path.relative_to(build).as_posix()
                archive.writestr(zipfile.ZipInfo(name), path.read_bytes(), zipfile.ZIP_DEFLATED, 9)
    print(out.name, out.stat().st_size, 'bytes')


if __name__ == '__main__':
    if len(sys.argv)==3 and sys.argv[1]=='--data-only':
        target=Path(sys.argv[2])
        generate(ROOT/'data',target)
    else:
        main()
