import hashlib
import json
from pathlib import Path
import re
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile

from build import PACKS, ROOT, SECTIONS, VERSION, changelog, links, load, load_guides, lua, main, points, read, spots
from import_data import KINDS, SCHEMAS, unique
from import_world import test_item as is_test_item

DATA = ROOT/'data'


class BuildTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        # load() itself rejects broken links, unknown maps and invalid positions
        cls.meta, cls.kinds = load(DATA)

    def column(self, kind, name):
        at = SCHEMAS[kind].index(name)
        return {i: row[at] for i, (row, _) in self.kinds[kind].items()}

    def test_duplicates(self):
        with self.assertRaises(ValueError):
            json.loads('{"1":1,"1":2}', object_pairs_hook=unique)
        with tempfile.TemporaryDirectory() as tmp:
            sample = Path(tmp)/'duplicate'
            with (DATA/'items.jsonl').open() as f:
                sample.write_text(f.readline()*2)
            with self.assertRaises(ValueError):
                read(sample, SCHEMAS['i'], 'i')

    def test_encoding(self):
        self.assertEqual(lua([4, None, 'a"b']), '{4,nil,"a\\"b"}')
        for unsafe in ('hello\nworld', '|Hlink|h', '\x00'):
            with self.assertRaises(ValueError):
                lua(unsafe)

    def test_syntax(self):
        self.assertEqual(list(links('bosses', 'n1+n2:9:i5,i6;n3')), [('n', 1), ('n', 2), ('i', 5), ('i', 6), ('n', 3)])
        self.assertEqual(list(spots('1429*1=473,360,1,999')), [(1429, 1, [(473, 360), (1, 999)])])
        for wrong in ('1429=5', '1429=0,5', '1429*3=5,5', '1429=1000,5'):
            with self.assertRaises(ValueError):
                list(spots(wrong))
        with self.assertRaises(ValueError):
            list(links('d', 'x5'))

    def test_coverage(self):
        for kind, title in KINDS.items():
            found = self.meta['coverage'][title]
            rows = self.kinds[kind]
            self.assertEqual(found['count'], len(rows))
            self.assertEqual(found['german'], sum(bool(row[1]) for row, _ in rows.values()))
        self.assertEqual(self.kinds['i'][6948][0][:2], ['Hearthstone', 'Ruhestein'])
        # Values that v0.1.0-alpha already had must not get lost
        items = self.kinds['i'].values()
        self.assertGreater(len(items), 17500)
        for name, before in dict(v=1462, d=2226, q=801, c=1969).items():
            self.assertGreater(sum(name in rel for _, rel in items), before)

    def test_plausible(self):
        for i, name in self.column('i', 'en').items():
            self.assertFalse(is_test_item(name), (i, name))
        low, high = self.column('n', 'min'), self.column('n', 'max')
        for i in low:
            if low[i] is not None and high[i] is not None:
                self.assertTrue(0 < low[i] <= high[i] <= 100, i)
        for i, v in self.column('q', 'level').items():
            self.assertTrue(v is None or -1 <= v <= 70, (i, v))
        for name in ('evidence',):
            for kind in 'noqrd':
                self.assertLessEqual(set(self.column(kind, name).values()), {'o', 'd', 'r', None}, kind)
        for i, (_, rel) in self.kinds['i'].items():
            for cell in filter(None, rel.get('d', '').split(';')):
                hits, tries = map(int, cell.split(':')[1:3])
                self.assertTrue(0 < hits <= tries, (i, cell))

    def test_evidence_is_kept(self):
        """Offers and rewards always say whether Forever confirmed them."""
        for i, (_, rel) in self.kinds['i'].items():
            for cell in filter(None, rel.get('v', '').split(';')):
                self.assertIn(cell.split(':')[6:7], (['o'], ['r'], ['d']), (i, cell))
            for cell in filter(None, rel.get('q', '').split(';')):
                self.assertIn(cell.split(':')[3:4], (['o'], ['r'], ['d']), (i, cell))

    def test_sources_are_counted(self):
        """Items that only teach something have no source of their own."""
        ways = {'d', 'b', 'v', 'q', 'c', 'w', 'l', 'how'}
        self.assertEqual(self.meta['coverage']['items']['sourced'], sum(bool(ways & set(rel)) for _, rel in self.kinds['i'].values()))

    def test_guides(self):
        """load_guides() rejects builds that break the talent rules, unknown spells, items and sets."""
        classes, kinds, tables = load_guides(DATA, self.kinds['i'])
        self.assertEqual(len(kinds['t']), 467)
        self.assertEqual({row[2] for row, _ in kinds['b'].values()}, set(tables['classes']))
        for cls in tables['classes']:
            builds = [row for row, _ in kinds['b'].values() if row[2] == cls]
            self.assertEqual({row[5] for row in builds}, {'level', 'pve', 'pvp'}, cls)
            self.assertIn('class', {row[2] for row, _ in kinds['g'].values() if row[3] == cls})
        self.assertEqual({row[4] for row, _ in kinds['b'].values()}, {'tank', 'healer', 'dps'})
        # Everything that no simulation supports says so
        for i, (row, _) in kinds['b'].items():
            self.assertTrue(row[6] == 'own' or row[5] == 'pve', i)
        for row, _ in (*kinds['t'].values(), *kinds['a'].values(), *kinds['b'].values(), *kinds['g'].values()):
            self.assertTrue(row[0] and row[1])

    def test_talent_rules(self):
        _, kinds, _ = load_guides(DATA, self.kinds['i'])
        talents = {i: row for i, (row, _) in kinds['t'].items()}
        for wrong in ('0000005', '9', '55555555555555555555', '3-0-0-1', '30323213132215001-05050136'):
            with self.assertRaises(ValueError, msg=wrong):
                points(dict(id=1, talents=wrong), [11, 12, 13], talents)

    def test_changelog(self):
        titles = {key for key, _ in SECTIONS}
        for release in changelog():
            self.assertRegex(release['version'], r'^\d+\.\d+\.\d+')
            self.assertRegex(release['date'], r'^\d{4}-\d\d-\d\d$')
            self.assertIn(release['kind'], ('major', 'minor', 'bugfix'))
            self.assertLessEqual(set(release)-{'version', 'date', 'kind'}, titles)
            for key in titles & set(release):
                for entry in release[key]:
                    self.assertTrue(len(entry) == 2 and all(entry), entry)

    def test_versions(self):
        self.assertIn(f'N.version = "{VERSION}"', (ROOT/'addon/ForeverNexus/Core.lua').read_text())

    def test_locale(self):
        """Every text has both languages, and every literal key exists."""
        text = (ROOT/'addon/ForeverNexus/Locale.lua').read_text(encoding='utf8')
        body = text[text.index('local terms'):text.index('N.terms')]
        cells = re.findall(r'(\w+)=\{("(?:[^"\\]|\\.)*"),\s*("(?:[^"\\]|\\.)*")\}', body)
        keys = [c[0] for c in cells]
        self.assertEqual(len(keys), len(set(keys)), 'duplicate keys')
        self.assertEqual(len(keys), len(re.findall(r'\w+=\{', body)))
        for key, en, de in cells:
            self.assertEqual(sorted(re.findall(r'%[\d.]*[a-z]', en)), sorted(re.findall(r'%[\d.]*[a-z]', de)), key)
        for path in (ROOT/'addon/ForeverNexus').glob('*.lua'):
            for used in re.findall(r'\bL\("(\w+)"\)', path.read_text(encoding='utf8')):
                self.assertIn(used, keys, path.name)

    def test_no_credentials(self):
        """Access tokens never belong into a tracked file."""
        token = re.compile(rb'glpat-[\w-]{16,}|gh[pousr]_\w{30,}|github_pat_\w{30,}|-----BEGIN [A-Z ]*PRIVATE KEY|X-Api-Token:\s*[\w-]{20,}')
        for path in ROOT.rglob('*'):
            if path.relative_to(ROOT).parts[0] not in ('.git', 'raw', 'build', 'dist') and path.is_file():
                self.assertIsNone(token.search(path.read_bytes()), path)

    def test_no_personal_data(self):
        """Neither home folders nor private addresses of whoever builds the release."""
        private = re.compile(rb'/home/[a-z]\w+/|C:\\Users\\\w+|[\w.+-]+@(?:gmail|googlemail|gmx|web|outlook|hotmail|yahoo|icloud|proton\w*)\.\w+')
        for path in ROOT.rglob('*'):
            if path.relative_to(ROOT).parts[0] not in ('.git', 'raw', 'build', 'dist') and '__pycache__' not in path.parts and path.is_file():
                self.assertIsNone(private.search(path.read_bytes()), path)

    def test_archive(self):
        path = ROOT/'dist'/f'ForeverNexus-v{VERSION}.zip'
        previous = hashlib.sha256(path.read_bytes()).digest()
        main()
        self.assertEqual(previous, hashlib.sha256(path.read_bytes()).digest())
        with zipfile.ZipFile(path) as z:
            self.assertIsNone(z.testzip())
            loose = {n for n in z.namelist() if Path(n).suffix not in ('.lua', '.toc', '.xml', '.tga', '.md', '.txt', '')}
            self.assertTrue(all(n.startswith('ForeverNexus/Source/data/') and n.endswith(('.json', '.jsonl')) for n in loose), loose)
            self.assertLess(sum(i.file_size for i in z.infolist()), 60_000_000)
            names = z.namelist()
            self.assertEqual({name.split('/')[0] for name in names}, {'ForeverNexus', *(p[0] for p in PACKS)})
            lines = '\n'.join(z.read(n).decode() for n in names if n.startswith('ForeverNexus/') and n.endswith('.lua'))
            for icon in set(re.findall(r'icon="(\w+)"', lines)):
                self.assertIn(f'ForeverNexus/Media/{icon}.tga', names)
            for entry in names:
                folder = entry.split('/')[0]+'/'
                if entry.endswith('.toc'):
                    text = z.read(entry).decode()
                    self.assertIn('## Interface: 16001', text)
                    self.assertIn('## Version: '+VERSION, text)
                    self.assertEqual('LoadOnDemand: 1' in text, folder != 'ForeverNexus/')
                    for line in text.splitlines():
                        if line and not line.startswith('#'):
                            self.assertIn(folder+line, names)
                if entry.endswith('.xml'):
                    for tag in ET.fromstring(z.read(entry)):
                        if tag.tag.endswith('Script'):
                            self.assertIn(folder+tag.attrib['file'], names)


if __name__ == '__main__':
    unittest.main()
