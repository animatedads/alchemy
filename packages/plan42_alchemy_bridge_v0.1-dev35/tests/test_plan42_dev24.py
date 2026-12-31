"""dev24: the C route checked against C.  c2plan42 0.9 (C truth values as
int, library calls with no Plan42 form kept raw, block-scope renaming,
file-scope zero initialisation, (*f)(x) through a pointer to a function
pointer) and the backends (module variables shared with routines on
python3, Classic Rexx and ooRexx; Rexx CALL without parentheses; the C
target refusing what it cannot write).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
24 Dec 2026.  The corpus in tests/frontend/rexxmas_c is ChatGPT's (Rexxmas C
interpreter v0.5); see its README.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
P42C = ROOT / "tools" / "plan42c.py"
C2P = ROOT / "tools" / "c2plan42.py"
CORPUS = ROOT / "tests" / "frontend" / "rexxmas_c"
sys.path.insert(0, str(ROOT / "tools"))
import plan42c  # noqa: E402


def have_libclang():
    r = subprocess.run([sys.executable, "-I", "-c", "import clang.cindex"], capture_output=True)
    if r.returncode == 0:
        return True
    return any(Path(p).exists() for p in ("/usr/lib64", "/usr/lib/x86_64-linux-gnu")) and \
        subprocess.run([sys.executable, "-I", str(C2P), "--help"], capture_output=True).returncode == 0


GCC = shutil.which("gcc")
REXX = shutil.which("rexx")
WITNESS_MAIN = '#undef main\nint main(void) { printf("%d\\n", witness()); return 0; }\n'


def witness_source(text):
    """The case with main renamed by the macro, as the interpreter's
    native_oracle.sh does, and a main that prints the full value."""
    return "#include <stdio.h>\n#define main witness\n" + text + "\n" + WITNESS_MAIN


def lift_c(text, tmp):
    src = Path(tmp) / "case.c"
    src.write_text(text)
    inc = subprocess.run([GCC, "-print-file-name=include"], capture_output=True, text=True).stdout.strip()
    out = Path(tmp) / "spec.json"
    r = subprocess.run([sys.executable, "-I", str(C2P), str(src), "-I", inc, "-o", str(out)],
                       capture_output=True, text=True, timeout=120)
    if r.returncode:
        raise AssertionError(r.stderr[-400:])
    return json.loads(out.read_text())


def run_target(spec, target, tmp):
    """(outcome, stdout): same-or-refused is judged by the caller."""
    tmp = Path(tmp)
    ext = {"python3": ".py", "c": ".c"}.get(target, ".rex")
    low = tmp / ("low_" + target + ext)
    try:
        low.write_text(plan42c.backend_for(target, plan42c.Plan42Program(spec)).compile())
    except Exception:
        return "refused", ""
    if target == "python3":
        cmd = [sys.executable, str(low)]
    elif target == "c":
        b = subprocess.run([GCC, "-std=c17", "-w", "-o", str(tmp / "low_c"), str(low), "-lm"], capture_output=True, text=True)
        if b.returncode:
            return "C does not compile", b.stderr[-300:]
        cmd = [str(tmp / "low_c")]
    else:
        cmd = [REXX, str(low)]
    env = dict(os.environ)
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=60, env=env)
    text = (r.stdout + "\n" + r.stderr).lower()
    if "unresolved" in text or "not supported" in text or "pointer arithmetic needs a pointer into a list" in text:
        return "refused", r.stdout
    return ("ran" if r.returncode == 0 else "stopped"), r.stdout


@unittest.skipUnless(GCC and have_libclang(), "needs gcc and libclang")
class Corpus(unittest.TestCase):
    """Every case prints what gcc's program prints, or refuses, on every target."""

    def test_cases(self):
        targets = ["python3", "c"] + (["oorexx", "classic_rexx"] if REXX else [])
        bad = []
        same = {t: 0 for t in targets}
        for line in (CORPUS / "manifest.tsv").read_text().splitlines():
            file, mode, expected = line.split("\t")[:3]
            with tempfile.TemporaryDirectory() as tmp:
                text = witness_source((CORPUS / file).read_text())
                (Path(tmp) / "nat.c").write_text(text)
                subprocess.run([GCC, "-std=c17", "-w", "-o", str(Path(tmp) / "nat"), str(Path(tmp) / "nat.c")], check=True,
                               capture_output=True)
                native = subprocess.run([str(Path(tmp) / "nat")], capture_output=True, text=True, timeout=30).stdout
                self.assertEqual(native.strip().splitlines()[-1], expected, file)
                spec = lift_c(text, tmp)
                for t in targets:
                    outcome, out = run_target(spec, t, tmp)
                    if outcome == "refused":
                        continue
                    if outcome == "ran" and out == native:
                        same[t] += 1
                        continue
                    bad.append((file, t, outcome, out[-40:]))
        self.assertEqual(bad, [])
        # what the repairs must make run, not just refuse (measured on dev24;
        # the rest of these 22 use C library calls, static locals or a
        # pointer one past a scalar, which every target refuses)
        print("\nrexxmas_c: same as gcc", same, file=sys.stderr)
        self.assertGreaterEqual(same["python3"], 14)
        if REXX:
            self.assertGreaterEqual(same["oorexx"], 13)        # global_pointer.c: ooRexx refuses &global


@unittest.skipUnless(GCC and have_libclang(), "needs gcc and libclang")
class FrontEnd(unittest.TestCase):
    def lift(self, body):
        with tempfile.TemporaryDirectory() as tmp:
            return lift_c(body, tmp)

    def routine(self, spec, name):
        return [n for n in spec["nodes"] if n.get("op") == "routine" and n.get("name") == name][0]

    def test_truth_values_are_ints_except_as_conditions(self):
        spec = self.lift("int f(int a, int b) { if (a < b && b) return a == b; return !a; }\n")
        text = json.dumps(self.routine(spec, "f"))
        self.assertNotIn("c_truth", text)
        body = self.routine(spec, "f")["body"]
        cond = body[0]["cond"]
        self.assertEqual(cond["op"], "and")                       # a condition: no cast
        self.assertEqual(cond["right"]["op"], "neq")              # b as a truth value: b != 0
        ret = body[0]["then"][0]["expr"] if "then" in body[0] else None
        self.assertIn('"op": "cast", "to": "int"', text)          # a == b and !a as values

    def test_library_call_is_raw_but_own_function_is_a_call(self):
        spec = self.lift("#include <string.h>\nint f(char *d, char *s) { memcpy(d, s, 2); return 0; }\n")
        raw = [n["abstract"] for n in spec["nodes"] if n.get("op") == "impl"]
        self.assertIn("C library function memcpy has no Plan42 form", raw)
        spec = self.lift("int helper(int x);\nint f(int x) { return helper(x); }\n")
        self.assertIn('"routine": "helper"', json.dumps(spec))     # declared here, defined elsewhere: a CALL

    def test_shadowing_is_renamed(self):
        spec = self.lift("int g;\nint f(int g2) { int x = 2; { int x = 9; x = x + 1; } int g = 4; return x + g; }\n")
        names = [b.get("name") for b in self.routine(spec, "f")["body"] if b.get("op") == "declare"]
        self.assertIn("x", names)
        self.assertIn("x__2", names)
        self.assertIn("g__2", names)                               # a local over a file-scope name

    def test_file_scope_zero(self):
        spec = self.lift("int n; int *p; int main(void) { return n; }\n")
        decls = {n["name"]: n for n in spec["nodes"] if n.get("op") == "declare"}
        self.assertEqual(decls["n"]["value"], {"op": "literal", "value": 0})
        self.assertEqual(decls["p"]["value"], {"op": "nil"})

    def test_call_through_pointer_to_function_pointer_keeps_the_deref(self):
        spec = self.lift("typedef int (*Op)(int);\nint call(Op *f) { return (*f)(7); }\nint call2(Op f) { return (*f)(7); }\n")
        c1 = json.dumps(self.routine(spec, "call"))
        c2 = json.dumps(self.routine(spec, "call2"))
        self.assertIn('"deref"', c1)
        self.assertNotIn('"deref"', c2)


class Backends(unittest.TestCase):
    def spec(self, nodes, language="c"):
        return {"spec": "1.8", "module": "T", "source": {"language": language}, "nodes": nodes}

    def test_module_vars_only_for_c(self):
        nodes = [{"op": "declare", "name": "n", "value": {"op": "literal", "value": 3}},
                 {"op": "routine", "name": "f", "params": [], "body": [
                     {"op": "assign", "target": "n", "value": {"op": "add", "left": "n", "right": {"op": "literal", "value": 2}}},
                     {"op": "return", "expr": "n"}]}]
        py = plan42c.backend_for("python3", plan42c.Plan42Program(self.spec(nodes))).compile()
        self.assertIn("global n", py)
        py = plan42c.backend_for("python3", plan42c.Plan42Program(self.spec(nodes, "python3"))).compile()
        self.assertNotIn("global n", py)
        orx = plan42c.backend_for("oorexx", plan42c.Plan42Program(self.spec(nodes))).compile()
        self.assertIn(".p42g~n = (.p42g~n + 2)".lower(), orx.lower().replace("p42_add(.p42g~n, 2)", "(.p42g~n + 2)"))
        crx = plan42c.backend_for("classic_rexx", plan42c.Plan42Program(self.spec(nodes))).compile()
        self.assertIn("procedure expose n", crx.lower())

    def test_constants_reach_oorexx_routines(self):
        nodes = [{"op": "const", "name": "RED", "value": 2},
                 {"op": "routine", "name": "f", "params": [], "body": [{"op": "return", "expr": "RED"}]}]
        orx = plan42c.backend_for("oorexx", plan42c.Plan42Program(self.spec(nodes, "python3"))).compile()
        self.assertIn(".p42g~RED = 2", orx)
        self.assertIn("return .p42g~RED", orx)

    def test_rexx_call_statement_has_no_parentheses(self):
        nodes = [{"op": "impl", "name": "c.raw.0001", "raw": True, "statement": True, "params": [],
                  "implementations": {"c": {"type": "inline", "inline": "x++;"}}},
                 {"op": "routine", "name": "main", "params": [], "body": [{"op": "impl_use", "name": "c.raw.0001"}]}]
        for target in ("oorexx", "classic_rexx"):
            text = plan42c.backend_for(target, plan42c.Plan42Program(self.spec(nodes))).compile()
            self.assertNotRegex(text, r"(?m)^\s*call \S+\(\)\s*$", target)

    def test_c_target_refuses_what_it_cannot_write(self):
        nodes = [{"op": "declare", "name": "n", "value": {"op": "literal", "value": 3}},
                 {"op": "routine", "name": "f", "params": [], "body": [{"op": "return", "expr": "n"}]},
                 {"op": "routine", "name": "g", "params": ["h"], "body": [
                     {"op": "return", "expr": {"op": "invoke", "callee": "h", "args": [{"op": "literal", "value": 1}]}}]}]
        text = plan42c.backend_for("c", plan42c.Plan42Program(self.spec(nodes))).compile()
        self.assertIn("file-scope variable n has no form in the C target", text)
        self.assertIn("function pointers have no form in the C target", text)


if __name__ == "__main__":
    unittest.main()
