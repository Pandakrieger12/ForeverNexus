"""Import new source releases without losing or silently replacing checked information.

  python3 tools/fetch.py                 download the sources to raw/
  python3 tools/update.py                import, compare, protect, validate. Writes build/update/report.md
  python3 tools/update.py --accept       the same, then replace data/ and record a database version
  python3 tools/update.py --restore V    bring back the data as it was before version V was accepted

Rules
  * An observed value is never replaced by an empty or weaker one.
  * Two different observed values are a conflict. The old value stays until data/review.json decides.
  * Measured values (health, coins, times) follow the source as long as they stay plausible.
  * Records that a source no longer names stay and are marked as stale.
  * Listed relations follow the newest source. Too many removals block the whole update.
data/review.json: {"decisions": {"n2431.max": "new"}, "allow": ["items.d", "talents"]}
"""
import argparse
import collections
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build  # noqa: E402
from import_data import KINDS, ROOT, SCHEMA, SCHEMAS, coverage, write, write_names  # noqa: E402
from import_world import discounted  # noqa: E402

GENERATED = [f'{t}.jsonl' for t in (*KINDS.values(), 'talents', 'abilities')] + ['names.json', 'values.json', 'classes.json', 'manifest.json']
COMMA = set('start end starts ends for any all exclusive next kill use need teaches boss c u t l lead hint in trainers books rares quests'.split())
DERIVED = {('i', 'flags'), ('i', 'conflicts'), ('z', 'low'), ('z', 'high'), ('d', 'max')}
MEASURED = {'health', 'respawn', 'xp', 'money', 'fee'}
# Averages that belong to a sample size: the larger sample wins as a whole.
SAMPLES = {'n': [('kills', ('gold',))], 'q': [('runs', ('seconds',))], 'd': [('runs', ('minutes', 'money', 'value', 'xp', 'group', 'level'))]}
TEXTS = {'text', 'textDe', 'title', 'titleDe'}
RANK = {'o': 3, 'd': 2, 'r': 1, None: 0}
LEAST_RECORDS, LEAST_CELLS, LEAST_GERMAN = 0.98, 0.9, 0.99


def read_kinds(folder):
    meta = json.loads((folder/'manifest.json').read_text(encoding='utf8'))
    kinds = {}
    for kind, title in KINDS.items():
        rows = {}
        for line in (folder/(title+'.jsonl')).read_text(encoding='utf8').splitlines():
            i, row, rel = json.loads(line)
            rows[i] = dict(zip(meta['fields'][title], row)), rel
        kinds[kind] = rows
    return meta, kinds


def split(name, text):
    return text.split(',' if name in COMMA else ';') if text else []


class Merge:
    def __init__(self, old, new, review=None, date=None, stale=None):
        self.old, self.new, self.date = old, new, date
        self.decisions = (review or {}).get('decisions', {})
        self.stale = dict(stale or {})
        self.held, self.changed = {}, []
        self.counts = collections.defaultdict(collections.Counter)

    def hold(self, token, field, old, new, why):
        """Returns the value to use. Open conflicts keep the old one."""
        name = f'{token}.{field}'
        choice = self.decisions.get(name)
        if choice == 'new':
            return new
        if choice is None:
            self.held[name] = dict(old=old, new=new, why=why)
        elif choice != 'old':
            return choice['value']
        return old

    # ---- columns
    def row(self, kind, i, a, b):
        token, out = f'{kind}{i}', dict(b)
        observed = a.get('evidence') == 'o' or kind == 'i' and 'f' in (a.get('flags') or '')
        lost = set((b.get('conflicts') or '').split(', '))
        done = set()
        for size, names in SAMPLES.get(kind, []):
            done |= {size, *names}
            if (a.get(size) or 0) > (b.get(size) or 0):
                out.update({n: a.get(n) for n in (size, *names)})
                self.counts[kind]['larger sample kept'] += 1
        for field, new in b.items():
            old = a.get(field)
            if field in done or old == new or old is None:
                continue
            if (kind, field) in DERIVED:
                continue
            if field == 'evidence':
                out[field] = max(old, new, key=RANK.get)
                self.counts[kind]['evidence kept'] += out[field] != new
            elif new is None:
                if field in lost:
                    continue
                out[field] = old
                self.counts[kind]['value kept, source is empty'] += 1
            elif field in MEASURED:
                if abs(new-old) > 0.25*max(new, old) and observed:
                    out[field] = self.hold(token, field, old, new, 'measured value differs by more than a quarter')
            elif field in TEXTS or not observed:
                continue
            elif field in ('en', 'de') and ''.join(old.casefold().split()) == ''.join(new.casefold().split()):
                continue
            elif kind == 'i' and 'f' in (b.get('flags') or ''):
                self.counts[kind]['changed by the client'] += 1
            elif kind == 'n' and field in ('side', 'roles', 'type', 'title', 'titleDe', 'reputation'):
                continue
            elif kind == 'n' and field in ('min', 'max'):
                out[field] = (min if field == 'min' else max)(old, new)  # creatures cover a range of levels
            else:
                out[field] = self.hold(token, field, old, new, 'two sources disagree about a checked value')
        return out

    # ---- relations
    def cells(self, kind, token, name, old, new):
        a = {self.key(name, c): c for c in split(name, old)}
        b = {self.key(name, c): c for c in split(name, new)}
        out, count = dict(b), self.counts[kind]
        for key, cell in a.items():
            other = b.get(key)
            if cell == other:
                continue
            one = cell.split(':')
            two = other.split(':') if other else None
            if name in ('d', 'loot') and kind in 'ino':
                if two is None or int(one[2]) > int(two[2]):
                    out[key] = cell
                    count['loot kept' if two is None else 'larger loot sample kept'] += 1
            elif name in ('v', 'sells'):
                one, two = one+['']*(7-len(one)), two and two+['']*(7-len(two))
                if one[6] == 'o' and (two is None or two[6] != 'o'):
                    out[key] = cell
                    count['offer kept'] += 1
                elif two and one[6] == two[6] == 'o':
                    out[key] = self.offer(token, name, one, two)
                else:
                    count['listed relation gone'] += two is None
            elif name in ('q', 'reward') and kind in 'iq':
                if one[3:] == ['o'] and (two is None or two[3:] != ['o']):
                    out[key] = cell
                    count['reward kept'] += 1
                elif two and one[3:] == two[3:] == ['o']:
                    out[key] = self.hold(token, f'{name}.{key}', cell, other, 'two recordings disagree')
                else:
                    count['listed relation gone'] += two is None
            elif name in ('cast', 'immune'):
                if two is None:
                    if one[1:2] not in ([], ['']):
                        out[key] = cell
                        count['cast kept'] += 1
                elif int(one[1] or 0) > int((two+[''])[1] or 0):
                    out[key] = ':'.join([two[0], one[1], *two[2:]] if len(two) > 2 else one)
            elif name in ('start', 'end', 'starts', 'ends', 'teaches', 'trainers'):
                if two is None:
                    out[key] = cell
                    count['link kept'] += 1
                elif len(one) > len(two):
                    out[key] = cell
            elif name in ('skin', 'skins') and two is None:
                out[key] = cell
            else:
                count['listed relation gone'] += two is None
        values = list(out.values())
        if name in ('d', 'loot') and kind in 'ino':
            values.sort(key=lambda c: (lambda p: (-int(p[1])/int(p[2]), -int(p[2]), c))(c.split(':')))
        elif name in ('v', 'sells'):
            values.sort(key=lambda c: (not c.endswith(':o'), int(c.split(':')[0][1:])))
        elif name in ('skin', 'skins'):
            values.sort(key=lambda c: (-int(c.split(':')[1]), int(c.split(':')[0][1:])))
        elif name == 'cast':
            values.sort(key=lambda c: -int((c.split(':')+[''])[1] or 0))
        return (',' if name in COMMA else ';').join(values)

    @staticmethod
    def key(name, cell):
        parts = cell.split(':')
        return parts[0]+'/'+(parts[3] if len(parts) > 3 else '') if name in ('d', 'loot') else parts[0]

    def offer(self, token, name, one, two):
        for n in range(1, 6):
            if two[n] == '':
                two[n] = one[n]
        if one[1] and two[1] and one[1] != two[1]:
            low, high = sorted((int(one[1]), int(two[1])))
            if discounted(low, high):
                two[1] = str(high)
                self.counts['i']['vendor price: discount ignored'] += 1
            elif one[2] == two[2]:
                two[1] = str(self.hold(token, f'{name}.{one[0]}', int(one[1]), int(two[1]), 'another price was seen'))
        return ':'.join(two).rstrip(':')

    @staticmethod
    def spots(old, new):
        """Observed points per map never get fewer."""
        def parts(text):
            out = {}
            for part in split('pos', text):
                head, _, cells = part.partition('=')
                ui, _, seen = head.partition('*')
                out[int(ui)] = int(seen or 0), part
            return out
        a, b = parts(old), parts(new)
        for ui, (seen, part) in a.items():
            if seen > b.get(ui, (0, ''))[0]:
                b[ui] = seen, part
        return ';'.join(part for _, (_, part) in sorted(b.items()))

    def relations(self, kind, token, a, b, observed):
        out = {}
        for name in sorted(a.keys() | b.keys()):
            old, new = a.get(name), b.get(name)
            if old == new or old is None:
                out[name] = new
            elif name == 'pos' and kind in 'no':
                out[name] = self.spots(old, new)
            elif name == 'pos':
                out[name] = new or old
            elif name == 'mats' and observed and new:
                out[name] = self.hold(token, name, old, new, 'the materials changed')
            elif name in ('bosses', 'mats', 'rep', 'how', 'w', 'fx') or name == 'in':
                out[name] = new if new or name in ('how', 'w', 'rep') else old
            else:
                out[name] = self.cells(kind, token, name, old, new)
        return {k: v for k, v in out.items() if v}

    def run(self):
        result = {}
        for kind, title in KINDS.items():
            old, new, rows = self.old[kind], self.new[kind], {}
            for i in old.keys() | new.keys():
                token = f'{kind}{i}'
                if i not in old:
                    row, rel = new[i]
                    self.counts[kind]['new'] += 1
                elif i not in new:
                    row, rel = old[i]
                    row = {f: row.get(f) for f in SCHEMAS[kind]}
                    self.stale.setdefault(token, self.date)
                    self.counts[kind]['no longer in the sources'] += 1
                else:
                    self.stale.pop(token, None)
                    (a, ar), (b, br) = old[i], new[i]
                    row = self.row(kind, i, a, b)
                    rel = self.relations(kind, token, ar, br, a.get('evidence') == 'o')
                    if {k: v for k, v in row.items() if v is not None} != {k: v for k, v in a.items() if v is not None} or rel != ar:
                        self.counts[kind]['changed'] += 1
                rows[i] = [[row.get(f) for f in SCHEMAS[kind]], rel]
            result[kind] = rows
        return result


def size(kinds):
    """Cells per relation, used to notice a source that suddenly lost a part of its data."""
    out = collections.Counter()
    for kind, title in KINDS.items():
        for _, rel in kinds[kind].values():
            for name, text in rel.items():
                out[f'{title}.{name}'] += len(split(name, text))
    return out


def shrinks(old, new, allow=()):
    """Reasons to refuse the source as a whole. Checked before anything is merged."""
    found = []
    for kind, title in KINDS.items():
        a, b = len(old[kind]), len(new[kind])
        if b < a*LEAST_RECORDS:
            found.append((title, a, b))
        if 'de' in SCHEMAS[kind]:
            a, b = (sum(bool(row.get('de')) for row, _ in k[kind].values()) for k in (old, new))
            if b < a*LEAST_GERMAN:
                found.append((title+'.de', a, b))
    a, b = size(old), size(new)
    found += [(k, n, b[k]) for k, n in sorted(a.items()) if n >= 50 and b[k] < n*LEAST_CELLS]
    return [f for f in found if f[0] not in allow]


def talent_changes(old, new):
    """Differences in the talent tables that could invalidate builds."""
    rows = [{r[0]: r[1][2:10] for r in map(json.loads, (f/'talents.jsonl').read_text(encoding='utf8').splitlines())} for f in (old, new)]
    return sorted(i for i in rows[0].keys() | rows[1].keys() if rows[0].get(i) != rows[1].get(i))


def version(date, history):
    base = date.replace('-', '.')
    return f"{base}.{1+sum(h['version'].startswith(base+'.') for h in history)}"


def report(meta, merge, blocked, same):
    lines = [f"# Datenabgleich {meta['version']}", '',
             'Automatisch erzeugt von `tools/update.py`. Es wurde nichts veröffentlicht.', '',
             'Ergebnis: '+('**gesperrt**' if blocked else 'keine Änderung' if same else 'übernehmbar'), '']
    if blocked:
        lines += ['## Sperrgründe', '', '| Bereich | Bisher | Neu |', '| --- | ---: | ---: |', *(f'| {a} | {b} | {c} |' for a, b, c in blocked), '']
    names = sorted({n for c in merge.counts.values() for n in c})
    lines += ['## Änderungen je Kategorie', '', '| Vorgang | '+' | '.join(KINDS.values())+' |', '| --- |'+' ---: |'*len(KINDS)]
    lines += [f'| {n} | '+' | '.join(str(merge.counts[k][n] or '–') for k in KINDS)+' |' for n in names]
    lines += ['', f'## Offene Konflikte ({len(merge.held)})', '',
              'Der bisherige Wert bleibt, bis `data/review.json` entscheidet (`"new"`, `"old"` oder `{"value": …}`).', '']
    if merge.held:
        lines += ['| Stelle | Bisher | Neu | Grund |', '| --- | --- | --- | --- |']
        for k, v in sorted(merge.held.items())[:300]:
            show = lambda x: str(x)[:60].replace('|', '/')
            lines.append(f"| {k} | {show(v['old'])} | {show(v['new'])} | {v['why']} |")
    lines += ['', '## Übereinstimmung der Quellen', '', '| Angabe | Gleich | Abweichend | Quote |', '| --- | ---: | ---: | ---: |']
    for name, (good, bad) in meta['compare'].items():
        lines.append(f'| {name} | {good} | {bad} | {100*good/max(1, good+bad):.1f} % |')
    lines += ['', '## Nicht mehr in den Quellen', '', f"{len(merge.stale)} Einträge: {', '.join(sorted(merge.stale)[:80]) or 'keine'}", '']
    return '\n'.join(lines)


def same_content(a, b):
    """Everything except for the manifest, which always names the new file hashes."""
    return all((a/f).exists() and (a/f).read_bytes() == (b/f).read_bytes() for f in GENERATED if f != 'manifest.json')


def install(merged, data, backup, label):
    """Snapshot first, then replace every file in one step each."""
    backup.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(backup/f'before-{label}.zip', 'w', zipfile.ZIP_DEFLATED) as z:
        for name in [*GENERATED, 'history.json', 'conflicts.json']:
            if (data/name).exists():
                z.write(data/name, name)
    for path in sorted(merged.iterdir()):
        target = data/(path.name+'.new')
        shutil.copyfile(path, target)
        os.replace(target, data/path.name)


def restore(data, backup, label):
    names = {*GENERATED, 'history.json', 'conflicts.json'}
    with zipfile.ZipFile(backup/f'before-{label}.zip') as z:
        found = z.namelist()
        if not set(found) <= names or z.testzip():
            raise ValueError('unexpected or damaged snapshot')
        for name in found:
            target = data/(name+'.new')
            target.write_bytes(z.read(name))
            os.replace(target, data/name)
    for name in names-set(found):
        (data/name).unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--raw', type=Path, default=ROOT/'raw')
    parser.add_argument('--data', type=Path, default=ROOT/'data')
    parser.add_argument('--work', type=Path, default=ROOT/'build'/'update')
    parser.add_argument('--accept', action='store_true')
    parser.add_argument('--restore')
    args = parser.parse_args()
    backup = args.raw/'backup'
    if args.restore:
        restore(args.data, backup, args.restore)
        build.load(args.data)
        print('restored the data from before', args.restore)
        return 0
    lock = json.loads((args.raw/'sources.lock.json').read_text())
    shutil.rmtree(args.work, ignore_errors=True)
    candidate, merged = args.work/'candidate', args.work/'merged'
    tool, sim = ROOT/'tools', args.raw/'wowsims'
    files = [str(args.raw/'forever.json.gz'), str(args.raw/'pack.zip')]
    subprocess.run([sys.executable, '-I', str(tool/'isolated.py'), 'import_data', *files, '--sim', str(sim/'assets/database/db.json'),
                    '--out', str(candidate)], check=True, stdout=subprocess.DEVNULL)
    old_meta, old = read_kinds(args.data)
    meta, new = read_kinds(candidate)
    path = args.data/'review.json'
    review = json.loads(path.read_text(encoding='utf8')) if path.exists() else {}
    path = args.data/'history.json'
    history = json.loads(path.read_text(encoding='utf8')) if path.exists() else []
    if meta['date'] < old_meta['date']:
        raise SystemExit('refused: the source is older than the current data')
    blocked = shrinks(old, new, review.get('allow', []))
    merge = Merge(old, new, review, old_meta['date'], old_meta.get('stale'))
    kinds = merge.run()
    merged.mkdir(parents=True)
    write(merged, kinds)
    names, before = (json.loads((f/'names.json').read_text(encoding='utf8')) for f in (candidate, args.data))
    for group, table in before.items():
        if group in ('disenchant', 'hotfix'):
            continue
        names[group] = {k: v for k, v in sorted({**table, **names.get(group, {})}.items(), key=lambda kv: int(kv[0]))}
    write_names(merged, names)
    subprocess.run([sys.executable, '-I', str(tool/'isolated.py'), 'import_guides', *files, str(sim), '--revision', lock['wowsims']['revision'],
                    '--out', str(merged)], check=True, stdout=subprocess.DEVNULL)
    changed = talent_changes(args.data, merged)
    if changed and 'talents' not in review.get('allow', []):
        blocked.append(('talents', 'geändert', len(changed)))
    values, before = (json.loads((f/'values.json').read_text()) for f in (merged, args.data))
    kept = {k: v for k, v in before.items() if k not in values}
    text = ',\n'.join(f'{json.dumps(k)}:{json.dumps(v)}' for k, v in sorted({**values, **kept}.items(), key=lambda kv: int(kv[0])))
    (merged/'values.json').write_text('{\n'+text+'\n}\n', encoding='utf8', newline='\n')
    meta.update(version=version(meta['date'], history), stale=dict(sorted(merge.stale.items())), coverage=coverage(kinds), held=len(merge.held))
    assert meta['schema'] == SCHEMA
    (merged/'manifest.json').write_text(json.dumps(meta, indent=2)+'\n', encoding='utf8')
    # The complete check of the package build: links, positions, counts, builds and gear sets.
    for name in ('builds.json', 'guides.json', 'access.json'):
        shutil.copyfile(args.data/name, merged/name)
    build.load(merged)
    build.load_guides(merged, kinds['i'])
    build.load_access(merged, kinds)
    for name in ('builds.json', 'guides.json', 'access.json'):
        (merged/name).unlink()
    same = same_content(args.data, merged)
    (args.work/'report.md').write_text(report(meta, merge, blocked, same), encoding='utf8')
    (merged/'conflicts.json').write_text(json.dumps(dict(sorted(merge.held.items())), ensure_ascii=False, indent=1)+'\n', encoding='utf8')
    counts = {KINDS[k]: dict(sorted(c.items())) for k, c in merge.counts.items() if c}
    (args.work/'result.json').write_text(json.dumps(dict(version=meta['version'], blocked=blocked, same=same, held=len(merge.held), counts=counts), indent=1)+'\n')
    print(f"{meta['version']}: {'BLOCKED' if blocked else 'no change' if same else 'ready'}, {len(merge.held)} open conflicts, report {args.work/'report.md'}")
    if blocked:
        print(*(f'  {a}: {b} -> {c}' for a, b, c in blocked), sep='\n')
        return 2
    if args.accept and not same:
        history.insert(0, dict(version=meta['version'], sources={k: {n: v[n] for n in ('sha256', 'revision') if n in v} for k, v in lock.items()},
                               schema=SCHEMA, records={KINDS[k]: len(v) for k, v in kinds.items()}, changes=counts, held=len(merge.held), stale=len(merge.stale)))
        (merged/'history.json').write_text(json.dumps(history, indent=1)+'\n', encoding='utf8')
        install(merged, args.data, backup, meta['version'])
        print('accepted. Undo with: python3 tools/update.py --restore', meta['version'])
    return 0


if __name__ == '__main__':
    sys.exit(main())
