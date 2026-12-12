import tempfile
import unittest
import zipfile
from pathlib import Path
from repair_dev24 import repack
from audit_apk_layout import audit

class RepairTests(unittest.TestCase):
    def test_repair_and_refuse_unrelated_layouts(self):
        with tempfile.TemporaryDirectory() as tmp:
            src, dst = Path(tmp)/'source.apk', Path(tmp)/'fixed.apk'
            with zipfile.ZipFile(src,'w') as z:
                z.writestr('AndroidManifest.xml', b'manifest')
                z.writestr('../dex/classes.dex', b'dex\n035\0')
                z.writestr('lib/arm64-v8a/libwire_mobile_host.so', b'library')
                z.writestr('META-INF/OLD.RSA', b'old')
            self.assertTrue(audit(str(src)))
            repack(src, dst)
            self.assertFalse(audit(str(dst)))
            with zipfile.ZipFile(dst) as z:
                self.assertEqual(z.read('classes.dex'), b'dex\n035\0')
                self.assertNotIn('META-INF/OLD.RSA', z.namelist())
            with self.assertRaises(ValueError):
                repack(dst, Path(tmp)/'wrong.apk')
    def test_other_traversal_is_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            src, dst = Path(tmp)/'source.apk', Path(tmp)/'fixed.apk'
            with zipfile.ZipFile(src,'w') as z:
                z.writestr('AndroidManifest.xml', b'manifest')
                z.writestr('../dex/classes.dex', b'dex\n035\0')
                z.writestr('lib/arm64-v8a/libwire_mobile_host.so', b'library')
                z.writestr('../unexpected', b'bad')
            with self.assertRaises(ValueError):
                repack(src,dst)

if __name__ == '__main__': unittest.main()
