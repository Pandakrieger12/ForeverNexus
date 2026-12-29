"""Protection rules of the data update, the download checks and the completeness statistics."""
import hashlib
import io
import json
from pathlib import Path
import tarfile
import tempfile
import unittest

import build
import fetch
from import_data import KINDS, SCHEMAS
import stats
import update


def record(kind, rel=None, **values):
    return {f: values.get(f) for f in SCHEMAS[kind]}, rel or {}


def kinds(**given):
    return {k: given.get(k, {}) for k in KINDS}


def merged(kind, old, new, **options):
    m = update.Merge(kinds(**{kind: old}), kinds(**{kind: new}), date='2026-01-01', **options)
    rows = m.run()[kind]
    return {i: (dict(zip(SCHEMAS[kind], row)), rel) for i, (row, rel) in rows.items()}, m


class MergeTests(unittest.TestCase):
    def test_checked_value_is_not_replaced(self):
        old, new = {1: record('q', en='A', level=10, evidence='o')}, {1: record('q', en='A', level=12, evidence='o')}
        rows, m = merged('q', old, new)
        self.assertEqual(rows[1][0]['level'], 10)
        self.assertEqual((m.held['q1.level']['old'], m.held['q1.level']['new']), (10, 12))
        for decision, expected in (('new', 12), ('old', 10), ({'value': 11}, 11)):
            rows, m = merged('q', old, new, review={'decisions': {'q1.level': decision}})
            self.assertEqual(rows[1][0]['level'], expected)
            self.assertFalse(m.held)

    def test_unchecked_value_follows_the_source(self):
        rows, m = merged('q', {1: record('q', en='A', level=10, evidence='r')}, {1: record('q', en='A', level=12, evidence='r')})
        self.assertEqual(rows[1][0]['level'], 12)
        self.assertFalse(m.held)

    def test_nothing_known_becomes_empty_or_weaker(self):
        old = {1: record('q', {'start': 'n5', 'reward': 'i7:1:0:o'}, en='A', de='B', level=10, evidence='o')}
        rows, _ = merged('q', old, {1: record('q', {'reward': 'i7:1:0:r'}, en='A', evidence='r')})
        row, rel = rows[1]
        self.assertEqual((row['de'], row['level'], row['evidence']), ('B', 10, 'o'))
        self.assertEqual(rel, {'start': 'n5', 'reward': 'i7:1:0:o'})

    def test_missing_record_is_kept_and_marked(self):
        old = {1: record('n', en='A'), 2: record('n', en='B')}
        rows, m = merged('n', old, {1: record('n', en='A')})
        self.assertIn(2, rows)
        self.assertEqual(m.stale, {'n2': '2026-01-01'})
        _, m = merged('n', old, dict(old), stale={'n2': '2025-12-01'})
        self.assertEqual(m.stale, {}, 'a record that comes back is no longer outdated')

    def test_larger_loot_sample_wins(self):
        rows, m = merged('n', {1: record('n', {'loot': 'i1:50:100;i2:1:100'}, en='A')}, {1: record('n', {'loot': 'i1:1:10'}, en='A')})
        self.assertEqual(rows[1][1]['loot'], 'i1:50:100;i2:1:100')
        rows, _ = merged('n', {1: record('n', {'loot': 'i1:1:10'}, en='A')}, {1: record('n', {'loot': 'i1:50:100'}, en='A')})
        self.assertEqual(rows[1][1]['loot'], 'i1:50:100')

    def test_sample_belongs_together(self):
        rows, _ = merged('n', {1: record('n', en='A', gold=120, kills=50)}, {1: record('n', en='A', gold=900, kills=2)})
        self.assertEqual((rows[1][0]['gold'], rows[1][0]['kills']), (120, 50))

    def test_offers(self):
        old = {1: record('i', {'v': 'n5:1000:1:::1:o'}, en='A')}
        for new, price, held in (('n5:900:1:::1:o', '1000', 0), ('n5:4000:1:::1:o', '1000', 1), ('n5:4000:1:::1:r', '1000', 0)):
            rows, m = merged('i', old, {1: record('i', {'v': new}, en='A')})
            self.assertEqual(rows[1][1]['v'].split(':')[1], price, new)
            self.assertEqual(len(m.held), held, new)

    def test_positions(self):
        self.assertEqual(update.Merge.spots('1429*5=100,100;1411*1=5,5', '1429*2=900,900'), '1411*1=5,5;1429*5=100,100')

    def test_same_data_changes_nothing(self):
        _, real = update.read_kinds(build.ROOT/'data')
        m = update.Merge(real, real, date='2026-01-01')
        result = m.run()
        self.assertFalse(m.held or m.stale)
        self.assertEqual(sum(c['changed'] for c in m.counts.values()), 0)
        for kind, rows in real.items():
            self.assertEqual({i: rel for i, (_, rel) in result[kind].items()}, {i: rel for i, (_, rel) in rows.items()}, kind)
        # A source that lost a tenth of a category is refused as a whole
        self.assertEqual(update.shrinks(real, real), [])
        broken = dict(real, n=dict(list(real['n'].items())[len(real['n'])//10:]))
        self.assertIn('npcs', [f[0] for f in update.shrinks(real, broken)])
        silent = dict(real, i={i: (row, {k: v for k, v in rel.items() if k != 'd'}) for i, (row, rel) in real['i'].items()})
        self.assertEqual([f[0] for f in update.shrinks(real, silent)], ['items.d'])
        self.assertEqual(update.shrinks(real, silent, ['items.d']), [])

    def test_versions(self):
        self.assertEqual(update.version('2026-12-29', []), '2026.12.29.1')
        self.assertEqual(update.version('2026-12-29', [{'version': '2026.12.29.1'}, {'version': '2026.12.2.1'}]), '2026.12.29.2')

    def test_snapshot(self):
        with tempfile.TemporaryDirectory() as tmp:
            data, new, backup = (Path(tmp)/n for n in ('data', 'new', 'backup'))
            data.mkdir(), new.mkdir()
            (data/'items.jsonl').write_text('old')
            (data/'builds.json').write_text('mine')
            (new/'items.jsonl').write_text('new')
            (new/'history.json').write_text('[1]')
            update.install(new, data, backup, '1')
            self.assertEqual((data/'items.jsonl').read_text(), 'new')
            update.restore(data, backup, '1')
            self.assertEqual((data/'items.jsonl').read_text(), 'old')
            self.assertFalse((data/'history.json').exists())
            self.assertEqual((data/'builds.json').read_text(), 'mine', 'files written by hand are never touched')


class FetchTests(unittest.TestCase):
    LICENCE = b'free to use'

    def archive(self, names):
        out = io.BytesIO()
        with tarfile.open(fileobj=out, mode='w:gz') as t:
            for name, body in names.items():
                info = tarfile.TarInfo(name)
                info.size = len(body)
                t.addfile(info, io.BytesIO(body))
            link = tarfile.TarInfo('top/assets/link')
            link.type, link.linkname = tarfile.SYMTYPE, '/etc/passwd'
            t.addfile(link)
        return out.getvalue()

    def source(self, **more):
        return {'sim': dict(dict(url='https://example.org/{revision}', revision='abc', file='sim.tar.gz', minimum=10, limit=10_000,
                                 keep=['assets/'], licence=dict(member='LICENSE', sha256=hashlib.sha256(self.LICENCE).hexdigest())), **more)}

    def run_fetch(self, body, **more):
        with tempfile.TemporaryDirectory() as tmp:
            raw = Path(tmp)/'raw'
            result = fetch.fetch(raw, opener=lambda request, timeout: io.BytesIO(body), sources=self.source(**more))
            files = sorted(str(p.relative_to(raw)) for p in raw.rglob('*') if p.is_file())
            self.assertFalse([p for p in Path(tmp).iterdir() if p.name != 'raw'], 'nothing outside of the target')
            return result, files

    def test_only_expected_files(self):
        body = self.archive({'top/LICENSE': self.LICENCE, 'top/assets/a.json': b'{}', 'top/assets/../../../evil': b'x', 'top/other/run.sh': b'x'})
        result, files = self.run_fetch(body)
        self.assertEqual(files, ['sim.tar.gz', 'sim/assets/a.json', 'sources.lock.json'])
        self.assertEqual((result['sim']['files'], result['sim']['revision']), (1, 'abc'))

    def test_refused(self):
        body = self.archive({'top/LICENSE': self.LICENCE, 'top/assets/a.json': b'{}'})
        other = self.archive({'top/LICENSE': b'all rights reserved', 'top/assets/a.json': b'{}'})
        for data, more in ((other, {}), (body, dict(limit=20)), (body, dict(minimum=9999)), (body, dict(url='http://example.org')), (body, dict(keep=['none/']))):
            with self.assertRaises(fetch.Refused, msg=more):
                self.run_fetch(data, **more)


class StatisticsTests(unittest.TestCase):
    def test_completeness(self):
        meta, found = build.load(build.ROOT/'data')
        access = build.load_access(build.ROOT/'data', found)
        result = stats.measure(found, json.loads((build.ROOT/'data'/'values.json').read_text()), access)
        for title, values in result.items():
            for key, (known, of) in values.items():
                self.assertTrue(0 <= known <= of, (title, key))
                self.assertIn(key, stats.TITLES)
        self.assertEqual(result['items']['german'][0], meta['coverage']['items']['german'])
        self.assertEqual(result['instances']['access'], [len(access), len(found['d'])])
        text = stats.markdown(meta, result, stats.read(build.ROOT/'data'))
        self.assertIn(meta['version'], text)

    def test_access_rules_are_checked(self):
        with tempfile.TemporaryDirectory() as tmp:
            rule = dict(instance=1, item=1, kind='entrance', en='Key', de='Schlüssel')
            found = kinds(d={1: ()}, i={1: ()})
            for change, good in (({}, True), ({'item': 2}, False), ({'kind': 'guess'}, False), ({'de': ''}, False), ({'quests': ['q9']}, False)):
                (Path(tmp)/'access.json').write_text(json.dumps([{**rule, **change}]))
                if good:
                    self.assertEqual(len(build.load_access(Path(tmp), found)[1]), 1)
                else:
                    with self.assertRaises(ValueError, msg=change):
                        build.load_access(Path(tmp), found)


if __name__ == '__main__':
    unittest.main()
