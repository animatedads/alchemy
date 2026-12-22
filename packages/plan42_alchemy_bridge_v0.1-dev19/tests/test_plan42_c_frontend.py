"""C front end (dev17): tools/c2plan42.py lifts C into Plan42.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 21 Dec 2026.
Skips the lifting tests when no libclang loads (dev18: the pip wheel, or the
vendored bindings in tools/vendor/clang with a system libclang); the embedded-spec
recovery (June framework) needs nothing and always runs.
"""
import json
import shutil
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
        # dev19 (1.4): int h = v / 2 is a declare holding TRUNC_DIV (it was raw)
        self.assertEqual([b["op"] for b in body], ["if", "declare", "while", "until", "impl_use", "return"])
        self.assertEqual(body[1]["value"]["op"], "trunc_div")
        self.assertEqual(len(body[0]["elif"]), 2)
        # p->y = v * 2 assigns to a field of what p points at
        store = body[0]["elif"][1]["body"][0]
        self.assertEqual(store["target"], {"op": "attribute", "obj": {"op": "deref", "ptr": "p"}, "name": "y"})
        structs = [n for n in spec["nodes"] if n.get("op") == "struct"]
        self.assertEqual([(n["name"], [f["name"] for f in n["fields"]]) for n in structs], [("pt", ["x", "y"])])
        self.assertEqual(spec["spec"], "1.4")
        reasons = sorted(n["abstract"] for n in spec["nodes"] if n.get("op") == "impl")
        self.assertEqual(reasons, ["switch (case fall-through)"])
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

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_dev19_fixture_lifts_without_raw_and_lowers_like_the_compiled_program(self):
        """Node specification 1.4, end to end: tests/frontend/c_v14.c is
        compiled with the host C compiler and run; its lift is lowered to
        python3 (and to ooRexx when rexx is installed); every program must
        print the same lines."""
        fixture = ROOT / "tests" / "frontend" / "c_v14.c"
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            spec_path = tmp / "c_v14.json"
            r = subprocess.run([sys.executable, "-I", str(C2P), str(fixture), "-o", str(spec_path)],
                               capture_output=True, text=True, timeout=120)
            self.assertEqual(r.returncode, 0, r.stderr)
            spec = json.loads(spec_path.read_text())
            raw = [n["abstract"] for n in spec["nodes"] if n.get("op") == "impl"]
            self.assertEqual(raw, [])
            self.assertEqual(spec["spec"], "1.4")
            self.assertEqual(spec["conversion_stats"]["warnings"], [])
            text = json.dumps(spec)
            for op in ("addr_of", "deref", "ptr_offset", "ptr_diff", "sizeof", "copy", "struct", "wrap",
                       "trunc_div", "trunc_mod", "bit_or", "bit_and", "bit_not", "shl", "shr", "func_ref", "invoke"):
                self.assertIn('"op": "%s"' % op, text)
            v = subprocess.run([sys.executable, str(P42C), str(spec_path), "--validate"], capture_output=True, text=True, timeout=60)
            self.assertEqual(v.returncode, 0, v.stdout)
            lowered = tmp / "c_v14.py"
            subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", "python3", "-o", str(lowered)],
                           capture_output=True, timeout=60, check=True)
            got = subprocess.run([sys.executable, str(lowered)], capture_output=True, text=True, timeout=60)
            self.assertEqual(got.returncode, 0, got.stderr)
            lines = got.stdout.splitlines()
            self.assertEqual(lines[0], "2 1")
            self.assertEqual(len(lines), 20)
            cc = shutil.which("gcc") or shutil.which("cc")
            if cc:
                binary = tmp / "c_v14.bin"
                subprocess.run([cc, "-std=gnu11", "-w", "-o", str(binary), str(fixture)], capture_output=True, timeout=120, check=True)
                want = subprocess.run([str(binary)], capture_output=True, text=True, timeout=60)
                self.assertEqual(got.stdout, want.stdout)
            rexx = shutil.which("rexx")
            if rexx:
                orx = tmp / "c_v14.rex"
                subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", "oorexx", "-o", str(orx)],
                               capture_output=True, timeout=60, check=True)
                ran = subprocess.run([rexx, str(orx)], capture_output=True, text=True, timeout=60)
                self.assertEqual(ran.returncode, 0, ran.stdout[-500:])
                self.assertEqual(ran.stdout, got.stdout)

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_dev19_what_the_reference_model_cannot_carry_stays_raw(self):
        source = '''
union u { int i; float f; };
struct s { int a; };
int f(struct s *p, int *q, char *t) {
    static int calls = 0;
    union u v;
    long addr = (long)q;
    char *bytes = (char *)q;
    int n = *q++;
    return calls;
}
'''
        spec, _ = self.lift(source)
        reasons = sorted(n["abstract"] for n in spec["nodes"] if n.get("op") == "impl")
        self.assertEqual(reasons, [
            "cast of a pointer to an integer",
            "increment inside an expression",
            "pointer cast that changes the pointee type",
            "static local variable (it keeps its value between calls)",
            "union (its members share storage)",
        ])

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_dev19_null_decay_and_array_size(self):
        source = '''
#include <stddef.h>
int g(int *p) {
    int a[4];
    int *first = a;
    if (p == NULL) return 0;
    return a[1] + *first;
}
'''
        spec, _ = self.lift(source)
        body = self.routine(spec, "g")["body"]
        # int a[4]; is four zeros, not the value 4 (0.5 took the size for the value)
        self.assertEqual(body[0]["value"], {"op": "list", "items": [{"op": "literal", "value": 0}] * 4})
        # an array used as a pointer is the address of its first element
        self.assertEqual(body[1]["value"], {"op": "addr_of", "target": {"op": "index", "obj": "a", "index": {"op": "literal", "value": 0}}})
        # NULL is nil, not the number 0
        self.assertEqual(body[2]["cond"]["right"], {"op": "nil"})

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
