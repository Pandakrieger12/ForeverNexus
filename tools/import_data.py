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

ROOT = Path(__file__).resolve().parents[1]
FIELDS = 'en de quality level ilvl type subtype slot icon classes races skill rank bind speed set sell buy quantity faction reputation flags conflicts'.split()
CHECKS = ('quality', 'required_level', 'item_level', 'class', 'subclass', 'inventory_type', 'icon')
CODES = dict(v='vendors', d='drops', q='quests', c='crafts', x='conflicts', f='clientSparse')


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


def observations(db):
    result = collections.defaultdict(list)
    names = {t: dict(db.execute('select id,name_en from '+t+'s where name_en is not null'))
             for t in ('npc','object','quest')}
    for r in db.execute('select * from loot'):
        if r['type'] not in ('npc', 'object') or not 0 < r['drops'] <= r['opened']:
            raise ValueError('bad loot record')
        result[r['item']].append(['d', r['id'], r['type'], r['drops'], r['opened'], r['profession'], names[r['type']].get(r['id'])])
    for r in db.execute('select * from vendors'):
        result[r['item']].append(['v', r['npc'], r['limited'], names['npc'].get(r['npc'])])
    for r in db.execute('select * from quest_rewards'):
        result[r['item']].append(['q', r['quest'], r['count'], r['choice'], names['quest'].get(r['quest'])])
    return result


def recipes(db, source, result):
    # Only export Fatedfr relations that also match the Forever pack.
    reagents = collections.defaultdict(dict)
    for spell, item, count in db.execute('select spell,item,count from recipe_reagents'):
        reagents[spell][str(item)] = count
    for spell, skill, item in db.execute('select spell,profession,item from recipes where item>0'):
        rec = source['recipe'].get(str(spell), {})
        if rec.get('m') == item and rec.get('s') == skill:
            parts = rec.get('re', {})
            verified = parts if parts and parts == reagents[spell] else {}
            result[item].append(['c', spell, skill, sorted([int(k), v] for k, v in verified.items())])


def normalize(source, db):
    refs = observations(db)
    recipes(db, source, refs)
    pack = {r['id']: r for r in db.execute('select * from items')}
    de = source['loc']['deDE']['item']
    rows = {}
    for key, base in source['item'].items():
        i = int(key)
        info = source['iinfo'].get(key)
        other = pack.get(i)
        if 'i'+key in source['nyi'] or not (info or other):
            continue
        if not base[0] or len(base) != 14 or i <= 0 or i in rows:
            raise ValueError(f'bad item {i}')
        # Non-Sparse rows need a matching name and matching type in Forever.
        if not info and (not other['name_en'] or base[0].casefold() != other['name_en'].casefold()
                         or base[4] != other['class']):
            continue
        issues = []
        if other:
            for index, col in enumerate(CHECKS, 1):
                if base[index] is not None and other[col] is not None and base[index] != other[col]:
                    issues.append(FIELDS[index+1])
            for name, val, col in [('en',base[0],'name_en'), ('de',de.get(key),'name_de')]:
                if val and other[col] and val.casefold() != other[col].casefold():
                    issues.append(name)
        # Reject unconfirmed mixed-version fields instead of falling back to Classic.
        values = base[1:8]
        if not info:
            values = [None if FIELDS[n+2] in issues else v for n, v in enumerate(values)]
        extra = info or [None]*13
        price = source['iprice'].get(key)
        costs = [None]*3
        if price and other:
            for n, col in enumerate(('buy_price','sell_price')):
                if price[n] == other[col] and price[n] and price[n] > 0:
                    costs[n] = price[n]
                elif price[n] and other[col] and price[n] != other[col]:
                    issues.append(('buy','sell')[n])
            if costs[0]:
                costs[2] = price[2] if len(price)>2 else 1
        links = sorted(refs.get(i, []), key=lambda r: (r[0], -r[4] if r[0]=='d' else r[1], r[1], str(r)))
        flags = ''.join(sorted({r[0] for r in links})) + ('f' if info else '') + ('x' if issues else '')
        row = [base[0], de.get(key), *values, base[8] if info else None,
               base[11] if info else None, base[9] if info else None, base[10] if info else None,
               extra[0], extra[4], extra[5], costs[1], costs[0], costs[2],
               base[12] if info else None, base[13] if info else None, flags, ', '.join(issues)]
        if len(row) != len(FIELDS):
            raise ValueError('schema mismatch')
        rows[i] = [row, links]
    return rows


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('database', type=Path)
    parser.add_argument('pack', type=Path)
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
        rows = normalize(source, db)
        db.close()
    out = args.out
    out.mkdir(exist_ok=True, parents=True)
    with (out/'items.jsonl').open('w', encoding='utf8', newline='\n') as f:
        for i in sorted(rows):
            print(json.dumps([i, *rows[i]], ensure_ascii=False, separators=(',',':')), file=f)
    meta = dict(date=source['meta']['build'], revision=source['meta']['hash'], pack=day, api=api,
                databaseSHA256=digest(args.database), packSHA256=digest(args.pack), fields=FIELDS,
                count=len(rows), german=sum(bool(r[1]) for r,_ in rows.values()),
                **{v:sum(k in r[21] for r,_ in rows.values()) for k,v in CODES.items()})
    print(meta)
    (out/'manifest.json').write_text(json.dumps(meta, indent=2)+'\n', encoding='utf8')


if __name__ == '__main__':
    main()
