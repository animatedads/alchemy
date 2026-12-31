"""dev25: Plan42 node specification 1.9.  OUTPUT gains stream and newline;
EXIT ends the program with a status; c2plan42 0.10 lifts exit, putchar,
fputc, putc, fputs, fprintf to stdout or stderr, and printf with any line
structure.  Each runnable target must give the standard output, standard
error and exit status of the program gcc builds, or refuse.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
24 Dec 2026.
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
C2P = ROOT / "tools" / "c2plan42.py"
FIXTURE = ROOT / "tests" / "frontend" / "c_v19.c"
sys.path.insert(0, str(ROOT / "tools"))
import plan42c  # noqa: E402
import plan42_v14 as v14  # noqa: E402

GCC = shutil.which("gcc")
REXX = shutil.which("rexx")


def libclang_ok():
    return subprocess.run([sys.executable, "-I", str(C2P), "--help"], capture_output=True).returncode == 0


def lift(text, tmp):
    src = Path(tmp) / "case.c"
    src.write_text(text)
    inc = subprocess.run([GCC, "-print-file-name=include"], capture_output=True, text=True).stdout.strip()
    out = Path(tmp) / "spec.json"
    r = subprocess.run([sys.executable, "-I", str(C2P), str(src), "-I", inc, "-o", str(out)],
                       capture_output=True, text=True, timeout=120)
    if r.returncode:
        raise AssertionError(r.stderr[-400:])
    return json.loads(out.read_text())


def native(text, tmp):
    src = Path(tmp) / "nat.c"
    src.write_text(text)
    subprocess.run([GCC, "-std=c17", "-w", "-o", str(Path(tmp) / "nat"), str(src)], check=True, capture_output=True)
    r = subprocess.run([str(Path(tmp) / "nat")], capture_output=True, text=True, timeout=30)
    return r.returncode, r.stdout, r.stderr


def run(spec, target, tmp):
    """None when the target refuses; else (status, stdout, stderr)."""
    low = Path(tmp) / ("low_" + target + (".py" if target == "python3" else ".rex"))
    try:
        low.write_text(plan42c.backend_for(target, plan42c.Plan42Program(spec)).compile())
    except Exception:
        return None
    cmd = [sys.executable, str(low)] if target == "python3" else [REXX, str(low)]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=60, env=dict(os.environ))
    if "unresolved" in (r.stdout + r.stderr).lower():
        return None
    return r.returncode, r.stdout, r.stderr


def nodes(spec, op):
    found = []

    def walk(x):
        if isinstance(x, dict):
            if x.get("op") == op:
                found.append(x)
            for v in x.values():
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)
    walk(spec)
    return found


class Specification(unittest.TestCase):
    def test_label(self):
        # dev28: at least 1.9, and both modules agree (a newer release raises it)
        self.assertGreaterEqual(v14.spec_number(v14.SPEC_VERSION), (1, 9))
        self.assertEqual(plan42c.PLAN42_SPEC_VERSION, v14.SPEC_VERSION)

    def test_needs_1_9(self):
        self.assertEqual(v14.node_needs_spec({"op": "exit"}), "1.9")
        self.assertEqual(v14.node_needs_spec({"op": "output", "expr": {"op": "literal", "value": "x"},
                                              "stream": "stderr"}), "1.9")
        self.assertEqual(v14.node_needs_spec({"op": "output", "expr": {"op": "literal", "value": "x"},
                                              "newline": False}), "1.9")
        self.assertIsNone(v14.node_needs_spec({"op": "output", "expr": {"op": "literal", "value": "x"}}))

    def test_exit_fields(self):
        self.assertIn("exit", v14.STATEMENT_OPS)
        self.assertEqual(v14.FIELDS["exit"]["opt"], {"code": "expr"})


def program(body):
    return {"spec": "1.9", "module": "T", "description": "dev25 lowering test.", "nodes": [
        {"op": "routine", "name": "main", "params": [], "body": body},
        {"op": "invoke", "routine": "main", "args": []}]}


class Lowering(unittest.TestCase):
    def lower(self, body, target):
        return plan42c.backend_for(target, plan42c.Plan42Program(program(body))).compile()

    def test_c_and_bash_refuse(self):
        for body in ([{"op": "exit", "code": {"op": "literal", "value": 2}}],
                     [{"op": "output", "expr": {"op": "literal", "value": "x"}, "newline": False}],
                     [{"op": "output", "expr": {"op": "literal", "value": "x"}, "stream": "stderr"}]):
            for t in ("c", "bash"):
                self.assertIn("unresolved", self.lower(body, t), (t, body))   # refused where it would run

    def test_classic_rexx_refuses_stderr(self):
        text = self.lower([{"op": "output", "expr": {"op": "literal", "value": "x"}, "stream": "stderr"}],
                          "classic_rexx")
        self.assertIn("p42_unresolved_impl 'output to standard error'", text)

    def test_python3_forms(self):
        text = self.lower([{"op": "output", "expr": {"op": "literal", "value": "x"}, "stream": "stderr",
                            "newline": False},
                           {"op": "exit", "code": {"op": "literal", "value": 4}}], "python3")
        self.assertIn("file=sys.stderr", text)
        self.assertIn("end=''", text)
        self.assertIn("sys.exit(4)", text)
        self.assertIn("import sys", text)

    def test_oorexx_exit_from_routine(self):
        text = self.lower([{"op": "exit", "code": {"op": "literal", "value": 4}}], "oorexx")
        self.assertIn("P42EXIT", text)


@unittest.skipUnless(GCC and libclang_ok(), "needs gcc and libclang")
class FrontEnd(unittest.TestCase):
    def test_forms(self):
        text = ('#include <stdio.h>\n#include <stdlib.h>\nFILE *log_f;\n'
                'int main(void){ putchar(65); putchar(\'b\'); fputs("s", stderr); '
                'fprintf(stderr, "%d\\n", 3); fprintf(log_f, "x"); printf("%5d\\n", 2); exit(1); }\n')
        with tempfile.TemporaryDirectory() as tmp:
            spec = lift(text, tmp)
        self.assertEqual(spec["spec"], "1.9")
        self.assertEqual(len(nodes(spec, "exit")), 1)
        outs = nodes(spec, "output")
        self.assertEqual(len(outs), 4)                                     # putchar x2, fputs, fprintf(stderr)
        self.assertEqual(sum(1 for o in outs if o.get("stream") == "stderr"), 2)
        self.assertTrue(all(o.get("newline") is False for o in outs))
        self.assertEqual(outs[1]["expr"], {"op": "literal", "value": "b"})
        self.assertEqual(outs[0]["expr"]["name"], "preferred.string.chr")
        self.assertGreaterEqual(len(nodes(spec, "raw")) + len(nodes(spec, "impl")), 1)   # log_f and %5d stay raw

    def test_fixture_against_gcc(self):
        targets = ["python3"] + (["oorexx", "classic_rexx"] if REXX else [])
        text = FIXTURE.read_text()
        with tempfile.TemporaryDirectory() as tmp:
            nat = native(text, tmp)
            self.assertEqual(nat[0], 3)
            spec = lift(text, tmp)
            results = {t: run(spec, t, tmp) for t in targets}
        self.assertEqual(results["python3"], nat)
        if REXX:
            self.assertEqual(results["oorexx"], nat)
            self.assertIsNone(results["classic_rexx"])                    # refuses standard error

    def test_string_literals_from_macros(self):
        """c2plan42 0.9 lifted a string literal that a macro in another file
        supplies as "" (its cursor has no tokens), without a message.  0.10
        lifts the literal libclang parsed, as UTF-8 bytes, and refuses
        __FILE__ and bytes that are not UTF-8."""
        with tempfile.TemporaryDirectory() as tmp:
            (Path(tmp) / "h.h").write_text('#define MSG "hi\\\\t" "there!"\n#define HERE puts(__FILE__)\n')
            text = ('#include <stdio.h>\n#include "h.h"\n#define LOCAL "local \\101"\n'
                    'int main(void){ puts(MSG); puts(LOCAL); puts("caf\u00e9"); return 0; }\n')
            nat = native(text, tmp)
            spec = lift(text, tmp)
            self.assertEqual(nat[1], "hi\\tthere!\nlocal A\ncaf\u00e9\n")
            self.assertEqual(run(spec, "python3", tmp), nat)
            if REXX:
                self.assertEqual(run(spec, "oorexx", tmp), nat)
            for bad, why in (('puts("\\xff");', "UTF-8"), ("HERE;", "__FILE__")):
                spec = lift('#include <stdio.h>\n#include "h.h"\nint main(void){ ' + bad + ' return 0; }\n', tmp)
                self.assertTrue(any(why in str(n.get("abstract", "")) for n in nodes(spec, "impl")), bad)

    def test_stdout_exit_on_classic_rexx(self):
        if not REXX:
            self.skipTest("needs rexx")
        text = ('#include <stdio.h>\n#include <stdlib.h>\n'
                'void f(int n){ for(int i=0;i<n;i++) putchar(\'*\'); putchar(\'\\n\'); if (n>2) exit(n); }\n'
                'int main(void){ printf("x"); printf("%d|%s\\n", 4, "t"); f(2); f(4); printf("never\\n"); return 0; }\n')
        with tempfile.TemporaryDirectory() as tmp:
            nat = native(text, tmp)
            spec = lift(text, tmp)
            for t in ("python3", "oorexx", "classic_rexx"):
                self.assertEqual(run(spec, t, tmp), nat, t)


if __name__ == "__main__":
    unittest.main()
