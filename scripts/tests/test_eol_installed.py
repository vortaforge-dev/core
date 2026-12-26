"""Verify the archived EOL candidates remain intact; no game runtime."""
raise SystemExit("EOL: proje durduruldu (AI ile yazildi)")
import hashlib
import json
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

class InstalledEOL(unittest.TestCase):
    def test_archived_candidates_are_intact_and_mapped(self):
        manifest = json.loads((ROOT / 'archived/eol-kit/installed-packs.json').read_text(encoding='utf-8'))
        self.assertEqual(manifest['status'], 'experimental-not-runtime-validated')
        self.assertEqual(len(manifest['packs']), 18)
        registry = json.loads((ROOT / 'archived/archive.json').read_text(encoding='utf-8'))
        archived_paths = {record.get('path') for record in registry['projects']}
        paths = set()
        for record in manifest['packs']:
            self.assertNotIn(record['path'], paths)
            paths.add(record['path'])
            self.assertTrue(any(record['path'] == path or record['path'].startswith(path + '/')
                                for path in archived_paths if path),
                            record['path'])
            self.assertIn(record['guard_mode'], {'early-return', 'legacy-per-command'})
            self.assertGreaterEqual(record['function_count'], 0)
            archive = ROOT / 'archived/eol-candidates' / record['candidate']
            self.assertEqual(hashlib.sha256(archive.read_bytes()).hexdigest(), record['candidate_sha256'])
            with zipfile.ZipFile(archive) as z:
                self.assertIsNone(z.testzip())
                members = set(z.namelist())
                removed = set(record.get('post_install_removed', []))
                self.assertTrue(removed <= members)
                for digest in record.get('post_install_overrides', {}).values():
                    self.assertRegex(digest, r'^[0-9a-f]{64}$')

if __name__ == '__main__':
    unittest.main()
