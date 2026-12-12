import unittest
import tempfile
import zipfile
from pathlib import Path
from unittest.mock import patch
from audit_apk import inspect, exported_symbol, HOST, JNI

class NativeReleaseAudit(unittest.TestCase):
    def test_export_requires_defined_dynamic_function(self):
        for bind, vis, ndx, typ, expected in [
            ("GLOBAL", "DEFAULT", "12", "FUNC", True),
            ("GLOBAL", "DEFAULT", "UND", "FUNC", False),
            ("LOCAL", "DEFAULT", "12", "FUNC", False),
            ("GLOBAL", "HIDDEN", "12", "FUNC", False),
            ("GLOBAL", "DEFAULT", "12", "OBJECT", False),
        ]:
            with self.subTest(bind=bind, vis=vis, ndx=ndx, typ=typ):
                self.assertEqual(exported_symbol(f"1: 0000 5 {typ} {bind} {vis} {ndx} {JNI}", JNI), expected)

    def test_loader_paths_and_soname(self):
        with tempfile.TemporaryDirectory() as temp:
            apk = Path(temp) / "proof.apk"
            with zipfile.ZipFile(apk, "w") as z:
                z.writestr("lib/arm64-v8a/" + HOST, b"mock")
                z.writestr("assets/tiny.rex", b"return 0")
            def fake(flag, path):
                return {"-h": "Machine: AArch64", "-d": dynamic,
                        "--dyn-syms": f"1: 0000 5 FUNC GLOBAL DEFAULT 12 {JNI}"}[flag]
            with patch("audit_apk.readelf", side_effect=fake):
                dynamic = f"(SONAME) [{HOST}]\n(RUNPATH) [$ORIGIN]"
                self.assertTrue(inspect(apk, True, True)["pass"])
                dynamic = f"(SONAME) [{HOST}]\n(RUNPATH) [/data/data/com.termux/files/usr/lib:]"
                self.assertTrue(inspect(apk, True)["pass"])
                self.assertFalse(inspect(apk, True, True)["pass"])
                dynamic = "(SONAME) [libwrong.so]"
                self.assertFalse(inspect(apk, True)["pass"])

if __name__ == "__main__":
    unittest.main()
