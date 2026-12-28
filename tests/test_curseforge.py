import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import curseforge as cf


class CurseForgeTests(unittest.TestCase):
    def setUp(self):
        self.path = cf.ROOT/'dist'/f'ForeverNexus-v{cf.VERSION}.zip'
        self.meta = cf.package(cf.VERSION, self.path)

    def test_metadata(self):
        self.assertEqual(self.meta['releaseType'], 'beta')
        self.assertFalse(self.meta['isMarkedForManualRelease'])
        if cf.VERSION == '0.1.0-alpha':
            self.assertIn('In-game verification is pending', self.meta['changelog'])
            self.assertIn('Early alpha', self.meta['displayName'])

    def test_no_stable_build_or_modified_original(self):
        with self.assertRaises(ValueError):
            cf.package('1.0.0', self.path)
        with tempfile.TemporaryDirectory() as tmp:
            archive = Path(tmp)/'ForeverNexus-v0.1.0-alpha.zip'
            archive.write_bytes(b'changed')
            with self.assertRaises(ValueError):
                cf.package('0.1.0-alpha',archive)

    def test_version_match(self):
        sample = dict(name=cf.GAME, id=321)
        for versions in ([], [sample, sample], [dict(name='1.15.9', id=321)]):
            with self.assertRaises(ValueError):
                cf.game_id(versions)

    @patch('curseforge.api')
    def test_request(self, api):
        api.side_effect = [[dict(name=cf.GAME,id=321)], {'id':999}]
        with patch('builtins.print'):
            cf.submit('123','mock',self.path,self.meta)
        self.assertEqual(api.call_count,2)
        route, _, body, kind = api.call_args.args
        self.assertEqual(route,'projects/123/upload-file')
        boundary = kind.split('boundary=')[1].encode()
        parts = body.split(b'--'+boundary)
        meta = json.loads(parts[1].split(b'\r\n\r\n',1)[1])
        self.assertEqual(meta['gameVersions'], [321])
        self.assertEqual(meta['releaseType'],'beta')
        self.assertEqual(parts[2].split(b'\r\n\r\n',1)[1][:-2],self.path.read_bytes())
        api.reset_mock()
        with self.assertRaises(ValueError):
            cf.submit('123','mock',self.path,dict(self.meta,releaseType='release'))
        api.assert_not_called()
