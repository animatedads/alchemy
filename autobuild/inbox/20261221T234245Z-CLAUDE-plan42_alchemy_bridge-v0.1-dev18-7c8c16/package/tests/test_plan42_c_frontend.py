"""C front end (dev17): tools/c2plan42.py lifts C into Plan42.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 21 Dec 2026.
Skips the lifting tests when no libclang loads (dev18: the pip wheel, or the
vendored bindings in tools/vendor/clang with a system libclang); the embedded-spec
recovery (June framework) needs nothing and always runs.
"""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
C2P = ROOT / "tools" / "c2plan42.py"
P42C = ROOT / "tools" / "plan42c.py"

DEMO = r'''
#include <stdio.h>
enum colour { RED, GREEN = 5 };
static const int LIMIT = 10;
struct pt { int x; int y; };

static int sum_to(int n) {
    int total = 0;
    for (int i = 0; i < n; i++) {
        total += i;
    }
    return total;
}

static int classify(int v, struct pt *p) {
    if (v < 0) return -1;
    else if (v == 0) return 0;
    else if (p->x > v && v != LIMIT) { p->y = v * 2; return 2; }
    int h = v / 2;
    while (v > 1) { v = v - 3; }
    do { v++; } while (v < 5);
    switch (v) { case 1: break; }
    return h + (v ? 1 : 0);
}

int count_down(int n) {
    int steps = 0;
    for (int k = n; k >= 0; k -= 2) steps++;
    return steps;
}
'''


def have_libclang():
    """dev18: the wheel, or the vendored bindings with a system libclang."""
    sys.path.insert(0, str(ROOT / "tools"))
    try:
        import c2plan42
        return c2plan42.load_clang() is not None
    except Exception:
        return False
    finally:
        sys.path.remove(str(ROOT / "tools"))


class CFrontEnd(unittest.TestCase):
    def lift(self, text):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        src = Path(tmp.name) / "demo.c"
        src.write_text(text, encoding="utf-8")
        out = Path(tmp.name) / "demo.json"
        r = subprocess.run([sys.executable, "-I", str(C2P), str(src), "-o", str(out)], capture_output=True, text=True, timeout=120)
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(out.read_text()), out

    def routine(self, spec, name):
        return [n for n in spec["nodes"] if n.get("op") == "routine" and n.get("name") == name][0]

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_structure_and_raw_reasons(self):
        spec, _ = self.lift(DEMO)
        self.assertEqual(spec["source"]["language"], "c")
        consts = {n["name"]: n["value"]["value"] for n in spec["nodes"] if n.get("op") == "const"}
        self.assertEqual(consts, {"RED": 0, "GREEN": 5, "LIMIT": 10})
        loop = self.routine(spec, "sum_to")["body"][1]
        self.assertEqual((loop["op"], loop["var"], loop["from"]["value"], loop["to"]), ("for_range", "i", 0, "n"))
        down = self.routine(spec, "count_down")["body"][1]
        self.assertEqual((down["op"], down["step"]["value"]), ("for_range", -2))
        body = self.routine(spec, "classify")["body"]
        self.assertEqual([b["op"] for b in body], ["if", "impl_use", "while", "until", "impl_use", "return"])
        self.assertEqual(len(body[0]["elif"]), 2)
        reasons = sorted(n["abstract"] for n in spec["nodes"] if n.get("op") == "impl")
        self.assertEqual(reasons, ["integer division (C truncates toward zero)", "switch (case fall-through)"])
        self.assertTrue(all(n["name"].startswith("c.raw.") and n["raw"] for n in spec["nodes"] if n.get("op") == "impl"))

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_lifted_spec_is_valid_and_lowers(self):
        spec, path = self.lift(DEMO)
        r = subprocess.run([sys.executable, str(P42C), str(path), "--validate"], capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stdout)
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "demo.py"
            subprocess.run([sys.executable, str(P42C), str(path), "--target", "python3", "-o", str(out)],
                           capture_output=True, timeout=60, check=True)
            ns = {}
            exec(compile(out.read_text(), str(out), "exec"), ns)
            self.assertEqual(ns["sum_to"](5), 10)
            self.assertEqual(ns["count_down"](6), 4)

    def test_vendored_bindings_are_shipped(self):
        vendor = ROOT / "tools" / "vendor" / "clang"
        for name in ("__init__.py", "cindex.py", "enumerations.py", "LICENSE.TXT", "VENDORED.txt"):
            self.assertTrue((vendor / name).is_file(), name)
        self.assertIn("Apache License v2.0 with LLVM Exceptions", (vendor / "cindex.py").read_text()[:400])

    def test_recovery_of_embedded_spec(self):
        with tempfile.TemporaryDirectory() as tmp:
            c_out = Path(tmp) / "hello.c"
            subprocess.run([sys.executable, str(P42C), str(ROOT / "examples" / "hello_math.plan42.json"),
                            "--target", "c", "-o", str(c_out)], capture_output=True, timeout=60, check=True)
            r = subprocess.run([sys.executable, "-I", str(C2P), str(c_out)], capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 0, r.stderr)
            original = json.loads((ROOT / "examples" / "hello_math.plan42.json").read_text())
            self.assertEqual(json.loads(r.stdout), original)


if __name__ == "__main__":
    unittest.main()
