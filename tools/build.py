"""Generate load-on-demand Lua and a reproducible installation archive."""
import json
from pathlib import Path
import shutil
import sys
import zipfile

from import_data import ROOT, FIELDS

VERSION = '0.1.0-alpha'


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


def read(path):
    rows = {}
    for line in path.read_text(encoding='utf8').splitlines():
        i, row, refs = json.loads(line)
        if type(i) is not int or i <= 0 or i in rows or len(row) != len(FIELDS):
            raise ValueError(f'duplicate or invalid item {i}')
        if not isinstance(row[0], str) or not row[0] or (row[1] is not None and not isinstance(row[1],str)):
            raise ValueError(i)
        if any(v is not None and type(v) is not int for v in row[2:21]):
            raise ValueError(i)
        for ref in refs:
            if ref[0] not in 'dvqc' or ref[1] <= 0 or ref[0] not in row[21]:
                raise ValueError(i)
            if ref[0] == 'd' and not 0 < ref[3] <= ref[4]:
                raise ValueError(i)
            if ref[0] == 'c' and any(a <= 0 or b <= 0 for a,b in ref[3]):
                raise ValueError(i)
        rows[i] = row, refs
    return rows


def generate(data, dest):
    meta = json.loads((data/'manifest.json').read_text())
    rows = read(data/'items.jsonl')
    if len(rows) != meta['count'] or meta['fields'] != FIELDS:
        raise ValueError('incompatible manifest')
    scripts = []

    def write(name, text):
        (dest/(name+'.lua')).write_text(text+'\n', encoding='utf8', newline='\n')
        scripts.append(f'  <Script file="{name}.lua"/>')

    write('Header', 'ForeverNexusData = {schema=1,items={},refs={},order={},date='+
          lua(meta['date'])+',pack='+lua(meta['pack'])+',revision='+lua(meta['revision'])+'}')
    ids = sorted(rows)
    for start in range(0, len(ids), 800):
        lines = ['local items, refs = ForeverNexusData.items, ForeverNexusData.refs']
        for i in ids[start:start+800]:
            row, refs = rows[i]
            lines.append(f'items[{i}]={lua(row)}')
            if refs:
                lines.append(f'refs[{i}]={lua(refs)}')
        write(f'Items{start//800:02d}', '\n'.join(lines))
    for label, col in [('id',None),('en',0),('de',1),('quality',2),('level',3),('ilvl',4),('sell',16)]:
        def key(i):
            row = rows[i][0]
            if col in (0,1):
                return ((row[col] or row[0]).casefold(), i)
            return (row[col] is None, -(row[col] or 0), i)
        order = sorted(ids, key=key) if col is not None else ids
        write('Index_'+label, f'ForeverNexusData.order.{label}='+lua(order))
    write('Ready', 'ForeverNexusData.ready=true')
    (dest/'Data.xml').write_text('<Ui xmlns="http://www.blizzard.com/wow/ui/">\n'+
                                 '\n'.join(scripts)+'\n</Ui>\n', newline='\n')


def main():
    build = ROOT/'build'/'AddOns'
    if build.exists():
        shutil.rmtree(build)
    shutil.copytree(ROOT/'addon',build)
    addon = build/'ForeverNexus'
    generate(ROOT/'data',build/'ForeverNexus_Data')
    for f in ('NOTICE.md','LICENSE','README.md','CHANGELOG.md'):
        shutil.copyfile(ROOT/f,addon/f)
    shutil.copytree(ROOT/'licenses',addon/'licenses')
    # Include the editable data, keep external build programs out of AddOns.
    src = addon/'Source'
    shutil.copytree(ROOT/'data',src/'data')
    (src/'README.txt').write_text(
        'Editable source for the generated Lua catalogue: data/items.jsonl and data/manifest.json.\n'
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
        target.mkdir(parents=True,exist_ok=True)
        generate(ROOT/'data',target)
    else:
        main()
