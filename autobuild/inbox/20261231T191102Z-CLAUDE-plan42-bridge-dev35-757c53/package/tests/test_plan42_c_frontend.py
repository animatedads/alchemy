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
        # dev20: do-while is DO_WHILE (it was UNTIL, which python3 tests
        # before the body) and a switch with no fall-through is an if chain
        self.assertEqual([b["op"] for b in body], ["if", "declare", "while", "do_while", "if", "return"])
        self.assertEqual(body[3]["cond"]["op"], "lt")
        self.assertEqual(body[1]["value"]["op"], "trunc_div")
        self.assertEqual(len(body[0]["elif"]), 2)
        # p->y = v * 2 assigns to a field of what p points at
        store = body[0]["elif"][1]["body"][0]
        self.assertEqual(store["target"], {"op": "attribute", "obj": {"op": "deref", "ptr": "p"}, "name": "y"})
        structs = [n for n in spec["nodes"] if n.get("op") == "struct"]
        self.assertEqual([(n["name"], [f["name"] for f in n["fields"]]) for n in structs], [("pt", ["x", "y"])])
        self.assertEqual(spec["spec"], "1.5")
        reasons = sorted(n["abstract"] for n in spec["nodes"] if n.get("op") == "impl")
        self.assertEqual(reasons, [])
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
    int n = *q++ + *q;
    return calls;
}
'''
        spec, _ = self.lift(source)
        reasons = sorted(n["abstract"] for n in spec["nodes"] if n.get("op") == "impl")
        self.assertEqual(reasons, [
            "cast of a pointer to an integer",
            "increment inside an expression, on a variable the expression also reads",
            "pointer cast that changes the pointee type",
            "static local variable (it keeps its value between calls)",
            # dev21: a union of numbers stays raw (its declaration and its use);
            # a union with a record or pointer member is lifted
            "union of numbers (reading another member reinterprets the bytes)",
            "union: union of numbers (reading another member reinterprets the bytes)",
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

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_dev20_fixture_lowers_like_the_compiled_program(self):
        """Node specification 1.5 and the 0.7 loop rules, end to end:
        tests/frontend/c_v15.c against the program the host compiler builds,
        on python3 and (when rexx is installed) ooRexx."""
        fixture = ROOT / "tests" / "frontend" / "c_v15.c"
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            spec_path = tmp / "c_v15.json"
            r = subprocess.run([sys.executable, "-I", str(C2P), str(fixture), "-o", str(spec_path)],
                               capture_output=True, text=True, timeout=120)
            self.assertEqual(r.returncode, 0, r.stderr)
            spec = json.loads(spec_path.read_text())
            self.assertEqual([n["abstract"] for n in spec["nodes"] if n.get("op") == "impl"], [])
            # dev28: the fixture passes a string literal as a char pointer, a
            # C string (preferred.c.bytes, node specification 1.10)
            self.assertEqual(spec["spec"], "1.10")
            text = json.dumps(spec)
            for op in ("alloc", "free", "do_while"):
                self.assertTrue('"op": "%s"' % op in text, op)
            self.assertFalse('"op": "until"' in text)
            v = subprocess.run([sys.executable, str(P42C), str(spec_path), "--validate"], capture_output=True, text=True, timeout=60)
            self.assertEqual(v.returncode, 0, v.stdout[-400:])
            lowered = tmp / "c_v15.py"
            subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", "python3", "-o", str(lowered)],
                           capture_output=True, timeout=60, check=True)
            got = subprocess.run([sys.executable, str(lowered)], capture_output=True, text=True, timeout=60)
            self.assertEqual(got.returncode, 0, got.stderr[-400:])
            lines = got.stdout.splitlines()
            self.assertEqual(len(lines), 20)
            # a search loop's variable after the loop, a limit changed in the
            # body, the value an empty loop leaves, do-while with continue
            self.assertEqual(lines[7:9], ["3 -1", "3"])
            self.assertEqual(lines[9], "3 0")
            self.assertEqual(lines[18:20], ["8", "11"])
            cc = shutil.which("gcc") or shutil.which("cc")
            if cc:
                binary = tmp / "c_v15.bin"
                subprocess.run([cc, "-std=gnu11", "-w", "-o", str(binary), str(fixture)], capture_output=True, timeout=120, check=True)
                want = subprocess.run([str(binary)], capture_output=True, text=True, timeout=60)
                self.assertEqual(got.stdout, want.stdout)
            rexx = shutil.which("rexx")
            if rexx:
                orx = tmp / "c_v15.rex"
                subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", "oorexx", "-o", str(orx)],
                               capture_output=True, timeout=60, check=True)
                ran = subprocess.run([rexx, str(orx)], capture_output=True, text=True, timeout=60)
                self.assertEqual(ran.returncode, 0, ran.stdout[-400:])
                self.assertEqual(ran.stdout, got.stdout)

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_dev20_a_counted_loop_is_for_range_only_when_that_is_what_c_does(self):
        source = '''
struct box { int n; };
int dead(int n) { int i, s = 0; for (i = 0; i < n; i++) s += i; return s; }
int read_after(int n) { int i; for (i = 0; i < n; i++) { } return i; }
int search(const int *a, int n) { int i; for (i = 0; i < n; i++) if (a[i]) break; return i; }
int member_limit(struct box *b) { int i, s = 0; for (i = 0; i < b->n; i++) s += i; return s; }
int moving_limit(int n) { int i, s = 0; for (i = 0; i < n; i++) { s += i; n--; } return s; }
int address_taken(int n) { int i, s = 0; int *p = &i; for (i = 0; i < n; i++) s += *p; return s; }
'''
        spec, _ = self.lift(source)

        def shape(name):
            return [b["op"] for b in self.routine(spec, name)["body"] if b["op"] in ("for_range", "while", "assign")]
        # nothing reads i after the loop: FOR_RANGE alone
        self.assertEqual(shape("dead"), ["for_range"])
        # i is returned: FOR_RANGE, then the value C leaves (max(0, n))
        self.assertEqual(shape("read_after"), ["for_range", "assign"])
        fix = [b for b in self.routine(spec, "read_after")["body"] if b["op"] == "assign"][0]
        self.assertEqual(fix["value"]["op"], "ternary")
        # a break and a later read, a limit read through a pointer, a limit
        # the body changes, a variable whose address is taken: WHILE
        for name in ("search", "member_limit", "moving_limit", "address_taken"):
            self.assertEqual(shape(name)[-1], "while", name)
            self.assertFalse("for_range" in shape(name), name)

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_dev20_what_stays_raw(self):
        source = '''
#include <assert.h>
#include <stdlib.h>
int g;
int f(int v, int *p) {
    int n = 0;
    char *text = malloc(v + 1);
    assert(v > 0);
    switch (v) { case 1: n = 1; case 2: n = 2; break; }
    switch (v) { case 3: if (n) break; n = 3; break; }
    if (v && (n = *p)) n++;
    g = v++ + g;
    n = (v = g++);
    do { if (v) continue; v++; } while (v < 3);
    return n;
}
'''
        spec, _ = self.lift(source)
        reasons = sorted(n["abstract"] for n in spec["nodes"] if n.get("op") == "impl")
        self.assertEqual(reasons, [
            "C library function malloc has no Plan42 form",       # dev24: malloc of bytes (c2plan42 0.9)
            "assignment inside an expression (=), under &&, || or ?:",
            # dev29 (c2plan42 0.13): n = (v = g++) lifts; g++ on a file-scope
            # variable with no call beside it (tests/frontend/c_effects.c)
        ])
        body = self.routine(spec, "f")["body"]
        ops = [b["op"] for b in body]
        # dev21: fall-through and a nested break are BLOCK and LEAVE
        self.assertEqual(ops.count("block"), 2)
        self.assertTrue("assert" in ops)                 # glibc's assert is a comma expression
        # a byte buffer is not a typed object; dev24 (c2plan42 0.9): malloc of
        # it is raw, not a call to a routine no target defines
        self.assertFalse([b for b in body if b["op"] == "declare" and b.get("name") == "text"])
        self.assertTrue("impl_use" in ops)
        self.assertTrue("do_while" in ops)

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_dev21_fixture_lowers_like_the_compiled_program(self):
        """Node specification 1.6 and the 0.8 rules, end to end:
        tests/frontend/c_v16.c against the program the host compiler builds,
        on python3 and (when rexx is installed) ooRexx."""
        fixture = ROOT / "tests" / "frontend" / "c_v16.c"
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            spec_path = tmp / "c_v16.json"
            r = subprocess.run([sys.executable, "-I", str(C2P), str(fixture), "-o", str(spec_path)],
                               capture_output=True, text=True, timeout=120)
            self.assertEqual(r.returncode, 0, r.stderr)
            spec = json.loads(spec_path.read_text())
            self.assertEqual([n["abstract"] for n in spec["nodes"] if n.get("op") == "impl"], [])
            self.assertEqual(spec["spec"], "1.6")
            self.assertEqual(spec["source"]["parse_errors"], 0)
            text = json.dumps(spec)
            for op in ("block", "leave"):
                self.assertTrue('"op": "%s"' % op in text, op)
            self.assertTrue('"union": true' in text)
            v = subprocess.run([sys.executable, str(P42C), str(spec_path), "--validate"], capture_output=True, text=True, timeout=60)
            self.assertEqual(v.returncode, 0, v.stdout[-400:])
            lowered = tmp / "c_v16.py"
            subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", "python3", "-o", str(lowered)],
                           capture_output=True, timeout=60, check=True)
            got = subprocess.run([sys.executable, str(lowered)], capture_output=True, text=True, timeout=60)
            self.assertEqual(got.returncode, 0, got.stderr[-400:])
            lines = got.stdout.splitlines()
            self.assertEqual(len(lines), 20)
            # goto out and goto capped; fall-through with and without the
            # nested break; continue that still runs the step; a switch in a
            # loop; a union copied with its live member
            self.assertEqual(lines[0:4], ["25", "10", "-1", "-1"])
            self.assertEqual(lines[5:8], ["1111 11", "1110 10", "1000 1000"])
            self.assertEqual(lines[14:16], ["81", "626"])
            self.assertEqual(lines[19], "42 700")
            cc = shutil.which("gcc") or shutil.which("cc")
            if cc:
                binary = tmp / "c_v16.bin"
                subprocess.run([cc, "-std=gnu11", "-w", "-o", str(binary), str(fixture)], capture_output=True, timeout=120, check=True)
                want = subprocess.run([str(binary)], capture_output=True, text=True, timeout=60)
                self.assertEqual(got.stdout, want.stdout)
            if shutil.which("rexx"):
                orx = tmp / "c_v16.rex"
                subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", "oorexx", "-o", str(orx)],
                               capture_output=True, timeout=60, check=True)
                got_orx = subprocess.run(["rexx", str(orx)], capture_output=True, text=True, timeout=120)
                self.assertEqual(got_orx.returncode, 0, (got_orx.stdout + got_orx.stderr)[-400:])
                self.assertEqual(got_orx.stdout, got.stdout)

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_dev21_what_a_parse_error_touches_stays_raw(self):
        """0.4 to 0.7 lifted libclang's guesses: scale_it(x) / 2 with scale_it
        undeclared was an integer division."""
        fixture = ROOT / "tests" / "frontend" / "c_missing_header.c"
        r = subprocess.run([sys.executable, "-I", str(C2P), str(fixture), "--compact"], capture_output=True, text=True, timeout=120)
        self.assertEqual(r.returncode, 0, r.stderr)
        spec = json.loads(r.stdout)
        self.assertEqual(spec["source"]["parse_errors"], 8)      # with keep-going; one was reported before
        raw = {n["name"]: n["abstract"] for n in spec["nodes"] if n.get("op") == "impl"}
        text = json.dumps([n for n in spec["nodes"] if n.get("op") != "impl"])
        self.assertFalse("trunc_div" in text)                    # no integer division was invented
        self.assertFalse('"routine": "scale_it"' in text)
        routines = {n["name"]: n for n in spec["nodes"] if n.get("op") == "routine"}
        self.assertFalse("use" in routines)                      # its parameter type is a guess: the function is raw
        for name in ("half", "again", "tot", "box_n", "loc"):
            body = routines[name]["body"]
            self.assertEqual([b["op"] for b in body], ["impl_use"], name)
            self.assertTrue("parser" in raw[body[0]["name"]], name)
        self.assertTrue("dropped a statement" in raw[routines["loc"]["body"][0]["name"]])
        # what no guess touches is lifted
        self.assertEqual(routines["fine"]["body"][0]["op"], "return")
        # dev24 (c2plan42 0.9): printf with %g is a C library call with no
        # Plan42 form, so it is raw; before, it was a call to a routine no
        # target defines
        self.assertEqual([b["op"] for b in routines["main"]["body"]], ["declare", "impl_use", "return"])
        top = [n for n in spec["nodes"] if n.get("op") == "impl_use"]
        self.assertEqual(len(top), 3)                            # g_total, struct box, use()

    @unittest.skipUnless(have_libclang(), "no libclang (openSUSE: zypper install libclang13)")
    def test_dev21_gotos_that_stay_raw(self):
        source = '''
int f(int n) {
    int tries = 0;
retry:
    tries++;
    if (tries < n) goto retry;
    if (n > 5) { goto inside; }
    while (n > 0) { inside: n--; }
    return tries;
}
int g(int v) {
    switch (v) { default: v = 0; case 1: v = 9; }
    return v;
}
'''
        spec, _ = self.lift(source)
        reasons = sorted(set(n["abstract"] for n in spec["nodes"] if n.get("op") == "impl"))
        self.assertEqual(reasons, ["goto", "label (goto target)", "switch (default before a case)"])
        self.assertFalse('"op": "leave"' in json.dumps(spec))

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
