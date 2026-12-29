"""Offline import of a reviewed ForeverDB release and Petit Oeil pack."""
import argparse
import collections
import gzip
import hashlib
import json
from pathlib import Path
import sqlite3
import tempfile
import zipfile

from import_world import INSTANCE, NPC, OBJECT, QUEST, RECIPE, ZONE, World, label, test_item

ROOT = Path(__file__).resolve().parents[1]
FIELDS = ('en de quality level ilvl type subtype slot icon classes races skill rank bind speed set sell buy quantity '
          'faction reputation flags conflicts stack unique container').split()
CHECKS = ('quality', 'required_level', 'item_level', 'class', 'subclass', 'inventory_type', 'icon')
KINDS = dict(i='items', n='npcs', o='objects', q='quests', r='recipes', d='instances', z='zones')
SCHEMA = 3
SCHEMAS = dict(i=FIELDS, n=NPC, o=OBJECT, q=QUEST, r=RECIPE, d=INSTANCE, z=ZONE)


def unique(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f'duplicate key {key}')
        result[key] = value
    return result


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read_pack(pack, tmp):
    with zipfile.ZipFile(pack) as z:
        if z.getinfo('wowforever.sqlite').file_size > 128_000_000:
            raise ValueError('unexpected database size')
        tmp.write_bytes(z.read('wowforever.sqlite'))
        day = '-'.join(f'{v:02d}' for v in z.getinfo('wowforever.sqlite').date_time[:3])
        api = z.read('forever-api.txt').splitlines()[0].decode()
    db = sqlite3.connect(tmp.as_uri() + '?mode=ro', uri=True)
    db.row_factory = sqlite3.Row
    db.execute('pragma trusted_schema=off')
    return db, day, api


def normalize(source, db, report, listed=None, compare=None):
    """listed: equipment of the WoWSims Forever database, which is built from the Forever client tables.
    compare: counts how often independent sources agree, as {'field: source / source': [same, different]}."""
    listed = listed or {}
    compare = collections.defaultdict(lambda: [0, 0]) if compare is None else compare

    def match(field, one, two):
        if one is not None and two is not None:
            compare[field][one != two] += 1
    pack = {r['id']: r for r in db.execute('select * from items')}
    de = source['loc']['deDE']['item']
    rows = {}
    for key, base in source['item'].items():
        i = int(key)
        info = source['iinfo'].get(key)
        other = pack.get(i)
        twin = listed.get(i)
        # Two sources must name a record that has neither ItemSparse nor a pack entry, one of them from the client.
        client = source['src']['item'].get(key, 0) & 4
        sure = info or other or (twin and client and base[0] and base[0].startswith(twin['name']))
        if 'i'+key in source['nyi'] or not sure:
            continue
        if not base[0] or len(base) != 14 or i <= 0 or i in rows:
            raise ValueError(f'bad item {i}')
        # Non-Sparse rows need a matching name and matching type in Forever.
        if not info and other and (not other['name_en'] or base[0].casefold() != other['name_en'].casefold()
                                   or base[4] != other['class']):
            if not (twin and client and base[0].startswith(twin['name'])):
                continue
            other = None
        if test_item(base[0]):
            report['items: test or placeholder'] += 1
            continue
        issues = []
        if other:
            for index, col in enumerate(CHECKS, 1):
                match(FIELDS[index+1]+': ForeverDB / Data Pack', base[index], other[col])
            match('en: ForeverDB / Data Pack', base[0].casefold(), other['name_en'] and other['name_en'].casefold())
            match('de: ForeverDB / Data Pack', de.get(key) and de[key].casefold(), other['name_de'] and other['name_de'].casefold())
            for n, col in enumerate(('buy_price', 'sell_price')):
                match(('buy', 'sell')[n]+': ForeverDB / Data Pack', (source['iprice'].get(key) or [None]*2)[n] or None, other[col] or None)
        if twin:
            for n, fact in enumerate((twin.get('quality', 0), twin.get('reqLvl', 0) or None, twin['scalingOptions']['0']['ilvl'])):
                match(FIELDS[n+2]+': ForeverDB / WoWSims', base[1+n] or None, fact or None)
        if other:
            for index, col in enumerate(CHECKS, 1):
                if base[index] is not None and other[col] is not None and base[index] != other[col]:
                    issues.append(FIELDS[index+1])
            for name, val, col in [('en',base[0],'name_en'), ('de',de.get(key),'name_de')]:
                if val and other[col] and val.casefold() != other[col].casefold():
                    issues.append(name)
        # Records without ItemSparse take the Forever client's number instead of a Classic one.
        values = base[1:8]
        if not info:
            for n, col in enumerate(CHECKS):
                if FIELDS[n+2] in issues:
                    values[n] = other[col]
                    issues.remove(FIELDS[n+2])
                    report['conflicts resolved: attribute from the Forever client'] += 1
        if not info and not other:
            facts = twin.get('quality', 0), twin.get('reqLvl'), twin['scalingOptions']['0']['ilvl']
            for n, fact in enumerate(facts):
                if fact is not None and values[n] != fact:
                    values[n] = fact
                    report['conflicts resolved: attribute from the Forever client'] += 1
            report['items: confirmed by WoWSims Forever'] += 1
        # The first source shows some items with one of their random suffixes.
        if twin and base[0] != twin['name'] and base[0].startswith(twin['name']+' of '):
            base = [twin['name'], *base[1:]]
            de.pop(key, None)
            report['items: random suffix removed from the name'] += 1
        german = de.get(key) or (other and other['name_de'])
        if german and german == base[0] and not de.get(key):
            german = None
        extra = info or [None]*13
        price = source['iprice'].get(key)
        costs = [None]*3
        if price and other:
            for n, col in enumerate(('buy_price','sell_price')):
                if price[n] == other[col] and price[n] and price[n] > 0:
                    costs[n] = price[n]
                elif not info and other[col] and other[col] > 0:
                    # Without ItemSparse the first source falls back to Classic. The pack value is Forever's own.
                    costs[n] = other[col]
                    report['conflicts resolved: price from the Forever client'] += price[n] != 0
                elif price[n] and other[col] and price[n] != other[col]:
                    issues.append(('buy','sell')[n])
        elif price and info:
            # Prices of a full client record stay usable without a second source.
            costs[:2] = [p if p and p > 0 else None for p in price[:2]]
            report['prices: only in the client record'] += bool(costs[0] or costs[1])
        if price and costs[0]:
            costs[2] = price[2] if len(price)>2 else 1
        flags = ('f' if info else '' if other else 's') + ('x' if issues else '')
        row = [label(base[0]), label(german), *values, base[8] if info else None,
               base[11] if info else None, base[9] if info else None, base[10] if info else None,
               extra[0], extra[4], extra[5], costs[1], costs[0], costs[2],
               base[12] if info else None, base[13] if info else None, flags, ', '.join(issues),
               extra[1], extra[2], extra[3]]
        if len(row) != len(FIELDS):
            raise ValueError('schema mismatch')
        rows[i] = [row, {}]
    return rows


def coverage(kinds):
    result = {}
    for kind, title in KINDS.items():
        rows = kinds[kind].values()
        german = SCHEMAS[kind].index('de')
        entry = dict(count=len(rows), german=sum(bool(r[german]) for r, _ in rows))
        if 'evidence' in SCHEMAS[kind]:
            col = SCHEMAS[kind].index('evidence')
            entry['observed'] = sum(r[col] == 'o' for r, _ in rows)
        relations = collections.Counter(name for _, rel in rows for name in rel)
        entry['with'] = dict(sorted(relations.items()))
        result[title] = entry
    sources = set('dbvqcwl') | {'how'}
    items = kinds['i'].values()
    result['items'].update(
        sourced=sum(bool(sources & set(rel)) for _, rel in items),
        confirmed=sum(bool({'d', 'b', 'c'} & set(rel)) or ':o' in rel.get('v', '')+rel.get('q', '') for _, rel in items),
        conflicts=sum('x' in r[21] for r, _ in items), clientSparse=sum('f' in r[21] for r, _ in items))
    return result


def write(out, kinds):
    for kind, title in KINDS.items():
        with (out/(title+'.jsonl')).open('w', encoding='utf8', newline='\n') as f:
            for i in sorted(kinds[kind]):
                print(json.dumps([i, *kinds[kind][i]], ensure_ascii=False, separators=(',',':')), file=f)


def write_names(out, names):
    lines = [f'{json.dumps(k)}: '+'{\n'+',\n'.join(f'{json.dumps(i)}: {json.dumps(v, ensure_ascii=False)}' for i, v in names[k].items())+'\n}'
             for k in sorted(names)]
    (out/'names.json').write_text('{\n'+',\n'.join(lines)+'\n}\n', encoding='utf8', newline='\n')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('database', type=Path)
    parser.add_argument('pack', type=Path)
    parser.add_argument('--sim', type=Path, help='assets/database/db.json of github.com/wowsims/forever (MIT)')
    parser.add_argument('--out', type=Path, default=ROOT/'data')
    args = parser.parse_args()
    with gzip.open(args.database, 'rt', encoding='utf8') as stream:
        source = json.load(stream, object_pairs_hook=unique)
    if source['meta']['schema'] != 1:
        raise ValueError('unreviewed ForeverDB schema')
    with tempfile.TemporaryDirectory() as tmp:
        db, day, api = read_pack(args.pack, Path(tmp)/'pack.sqlite')
        if 'Forever' not in api:
            raise ValueError('wrong game')
        report, compare = collections.Counter(), collections.defaultdict(lambda: [0, 0])
        sim = json.loads(args.sim.read_text()) if args.sim else dict(items=[], zones=[])
        listed = {i['id']: i for i in sim['items']}
        items = normalize(source, db, report, listed, compare)
        world = World(source, db, items, listed)
        world.compare = compare
        world.zone_names = {z['id']: z['name'] for z in sim['zones']}
        kinds, names = world.build()
        report += world.report
        db.close()
    out = args.out
    out.mkdir(exist_ok=True, parents=True)
    write(out, kinds)
    names['set'] = {k: [v['n'], source['loc']['deDE']['tset'].get(k)] for k, v in source['iset'].items() if v.get('n')}
    write_names(out, names)
    meta = dict(schema=SCHEMA, date=source['meta']['build'], revision=source['meta']['hash'], pack=day, api=api,
                databaseSHA256=digest(args.database), packSHA256=digest(args.pack),
                simSHA256=digest(args.sim) if args.sim else None, fields={KINDS[k]: v for k, v in SCHEMAS.items()},
                coverage=coverage(kinds), compare=dict(sorted(compare.items())), report=dict(sorted(report.items())))
    print(json.dumps(meta['coverage'], indent=1), json.dumps(meta['report'], indent=1))
    (out/'manifest.json').write_text(json.dumps(meta, indent=2)+'\n', encoding='utf8')


if __name__ == '__main__':
    main()
