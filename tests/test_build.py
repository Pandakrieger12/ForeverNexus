import hashlib
import json
from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile

from build import ROOT, VERSION, lua, read, main
from import_data import unique


class BuildTests(unittest.TestCase):
    def test_duplicates(self):
        with self.assertRaises(ValueError):
            json.loads('{"1":1,"1":2}', object_pairs_hook=unique)
        with tempfile.TemporaryDirectory() as tmp:
            sample = Path(tmp)/'duplicate'
            with (ROOT/'data/items.jsonl').open() as f:
                sample.write_text(f.readline()*2)
            with self.assertRaises(ValueError):
                read(sample)

    def test_encoding(self):
        self.assertEqual(lua([4,None,'a"b']), '{4,nil,"a\\"b"}')
        for unsafe in ('hello\nworld','|Hlink|h','\x00'):
            with self.assertRaises(ValueError):
                lua(unsafe)

    def test_manifest(self):
        data = ROOT/'data'
        meta = json.loads((data/'manifest.json').read_text())
        items = read(data/'items.jsonl')
        self.assertEqual(len(items),meta['count'])
        self.assertEqual(sum(bool(r[1]) for r,_ in items.values()),meta['german'])
        for key,code in zip(('vendors','drops','quests','crafts','conflicts'),'vdqcx'):
            self.assertEqual(sum(code in r[21] for r,_ in items.values()),meta[key])
        self.assertEqual(items[6948][0][:2],['Hearthstone','Ruhestein'])

    def test_archive(self):
        path = ROOT/'dist'/f'ForeverNexus-v{VERSION}.zip'
        previous = hashlib.sha256(path.read_bytes()).digest()
        main()
        self.assertEqual(previous,hashlib.sha256(path.read_bytes()).digest())
        with zipfile.ZipFile(path) as z:
            self.assertIsNone(z.testzip())
            self.assertEqual({name.split('/')[0] for name in z.namelist()},
                             {'ForeverNexus','ForeverNexus_Data'})
            for entry in z.namelist():
                folder = entry.split('/')[0]+'/'
                if entry.endswith('.toc'):
                    text=z.read(entry).decode()
                    self.assertIn('## Interface: 16001',text)
                    self.assertIn('## Version: '+VERSION,text)
                    for line in text.splitlines():
                        if line and not line.startswith('#'):
                            self.assertIn(folder+line,z.namelist())
                if entry.endswith('.xml'):
                    for tag in ET.fromstring(z.read(entry)):
                        self.assertIn(folder+tag.attrib['file'],z.namelist())


if __name__ == '__main__':
    unittest.main()
