"""Generate load-on-demand Lua and a reproducible installation archive."""
import json
import re
from pathlib import Path
import shutil
import sys
import zipfile

from import_data import KINDS, ROOT, SCHEMAS, unique
from import_world import LINK

VERSION = '0.2.0-alpha'


def lua(value):
    if value is None:
        return 'nil'
    if type(value) is int:
        return str(value)
    if isinstance(value, str):
        if any(ord(c) < 32 for c in value) or '|' in value:
            raise ValueError(f'unsafe text: {value!r}')
        return json.dumps(value, ensure_ascii=False)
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
    if name in ('pos', 'cast', 'w', 'rep'):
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
    if meta['schema'] != 2:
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
         ('ForeverNexus_Quests', 'ForeverNexusQuests', 'q')]
ORDERS = dict(i=('quality', 'level', 'ilvl', 'sell'), n=('max', 'rank'), o=(), q=('level', 'min'), r=('learn', 'skill'),
              d=('min',), z=('low',))


def generate(data, base):
    meta, kinds = load(data)
    derive(kinds)
    names = json.loads((data/'names.json').read_text(encoding='utf8'))
    for folder, var, members in PACKS:
        dest = base/folder
        dest.mkdir(parents=True, exist_ok=True)
        scripts = []

        def write(name, text):
            (dest/(name+'.lua')).write_text(text+'\n', encoding='utf8', newline='\n')
            scripts.append(f'  <Script file="{name}.lua"/>')

        tables = ','.join(f'{k}={{}}' for k in members)
        write('Header', f'{var}={{schema=2,rows={{{tables}}},rel={{{tables}}},order={{{tables}}},names={{}},date='
              + lua(meta['date'])+',pack='+lua(meta['pack'])+',revision='+lua(meta['revision'])+'}')
        for kind in members:
            rows, ids = kinds[kind], sorted(kinds[kind])
            for start in range(0, len(ids), 800):
                lines = [f'local r, l = {var}.rows.{kind}, {var}.rel.{kind}']
                for i in ids[start:start+800]:
                    row, rel = rows[i]
                    lines.append(f'r[{i}]={lua(row)}')
                    if rel:
                        cells = ','.join(f'["{k}"]={lua(v)}' for k, v in sorted(rel.items()) if v)
                        lines.append(f'l[{i}]={{{cells}}}')
                write(f'{KINDS[kind].title()}{start//800:02d}', '\n'.join(lines))
            orders = [('id', None), ('en', 0), ('de', 1), *((c, SCHEMAS[kind].index(c)) for c in ORDERS[kind])]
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
                write(f'Index_{kind}_{title}', f'{var}.order.{kind}.{title}='+lua(order))
        used = {'ForeverNexus_Data': ('skill', 'set', 'faction'), 'ForeverNexus_World': ('spell',),
                'ForeverNexus_Quests': ('sort',)}[folder]
        for table in used:
            cells = ',\n'.join(f'[{k}]={lua(v)}' for k, v in names[table].items())
            write('Names_'+table, f'{var}.names.{table}={{{cells}}}')
        write('Ready', var+'.ready=true')
        (dest/'Data.xml').write_text('<Ui xmlns="http://www.blizzard.com/wow/ui/">\n'+'\n'.join(scripts)+'\n</Ui>\n', newline='\n')
    return meta


def value(v):
    """Lua literal for the small structured files (changelog, coverage)."""
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, dict):
        return '{'+','.join(f'[{json.dumps(k)}]={value(x)}' for k, x in v.items())+'}'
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
    (addon/'Changelog.lua').write_text(
        'local _, N = ...\nN.changelog='+value(changelog())+'\nN.coverage='+
        value({k: dict(count=v['count'], german=v['german'], observed=v.get('observed', 0)) for k, v in meta['coverage'].items()})+'\n',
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
