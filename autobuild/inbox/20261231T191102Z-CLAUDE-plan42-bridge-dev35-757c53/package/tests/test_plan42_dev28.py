"""dev28: node specification 1.10.

1. Comparison has Python's meaning on Classic Rexx and ooRexx: " a" == "a"
   and "1.0" == "1" were true there (Rexx = pads with blanks and compares
   number-like text as numbers).
2. C strings: preferred.c.bytes and preferred.c.text; char arrays from string
   literals are char codes; puts, fputs and %s read text through
   preferred.c.text; strcmp compared with 0 compares texts (c2plan42 0.12).
3. A program name that is a Rexx built-in function name (a C function
   called length) is renamed on Rexx: it replaced the built-in for the
   runtime too.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
24 Dec 2026.
"""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_plan42_dev25 import GCC, REXX, libclang_ok, lift, native, run, nodes  # noqa: E402
import plan42c  # noqa: E402
import plan42_v14 as v14  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
FIXTURE = ROOT / "tests" / "frontend" / "c_strings.c"


def compare_program():
    def out(op, left, right):
        return {"op": "output", "expr": {"op": op, "left": left, "right": right}}
    lit = lambda v: {"op": "literal", "value": v}  # noqa: E731
    body = [{"op": "declare", "name": n, "value": lit(v)} for n, v in
            (("a", " a"), ("b", "a"), ("n", 10), ("m", 9), ("t", "10"), ("u", "9"))]
    body += [out("eq", "a", "b"), out("lt", "n", "m"), out("lt", lit("10"), lit("9")),
             out("neq", "a", lit("a")), out("eq", "n", lit(10.0)), out("gt", "t", lit("9"))]
    return {"spec": "1.10", "module": "C", "description": "dev28 comparisons.",
            "nodes": [{"op": "routine", "name": "main", "params": [], "body": body}]}


class Comparison(unittest.TestCase):
    def test_same_answers_on_python3_and_oorexx(self):
        spec = compare_program()
        with tempfile.TemporaryDirectory() as tmp:
            py = run(spec, "python3", tmp)
            self.assertEqual(py[1].split(), ["False", "False", "True", "True", "True", "False"])
            if REXX:
                self.assertEqual(run(spec, "oorexx", tmp)[1].split(), py[1].split())
                self.assertEqual(run(spec, "classic_rexx", tmp)[1].split(), ["0", "0", "1", "1", "1", "0"])

    def test_text_literal_compares_strictly(self):
        text = plan42c.backend_for("oorexx", plan42c.Plan42Program(compare_program())).compile()
        self.assertIn('(a \\== "a")', text)
        self.assertIn("p42_cmp(a, 'eq', b)", text)
        self.assertIn("(n = 10.0)", text)


class Specification(unittest.TestCase):
    def test_label_and_library(self):
        self.assertGreaterEqual(v14.spec_number(v14.SPEC_VERSION), (1, 10))
        self.assertEqual(plan42c.PLAN42_SPEC_VERSION, v14.SPEC_VERSION)
        for name in ("preferred.c.bytes", "preferred.c.text"):
            self.assertIn(name, v14.LIBRARY)
            self.assertEqual(v14.node_needs_spec({"op": "impl_use", "name": name, "args": []}), "1.10")

    def test_rexx_builtin_names_are_renamed(self):
        be = plan42c.backend_for("oorexx", plan42c.Plan42Program(compare_program()))
        self.assertEqual(be.rexx_name("length"), "length_")
        self.assertEqual(be.rexx_name("lengthy"), "lengthy")


class Compatibility(unittest.TestCase):
    def test_expression_used_as_a_statement_is_not_deliverable(self):
        """A top-level invoke validates (it is a known node with its fields)
        but python3 and the Rexx targets have no statement form for it: their
        programs failed when they ran while --compatibility said native."""
        spec = {"spec": "1.10", "module": "T", "description": "t.", "nodes": [
            {"op": "routine", "name": "main", "params": [], "body": [{"op": "output", "expr": {"op": "literal", "value": "hi"}}]},
            {"op": "invoke", "callee": "main", "args": []}]}
        for t in ("python3", "oorexx", "classicrexx"):
            r = plan42c.target_compatibility(plan42c.Plan42Program(spec), t)
            self.assertFalse(r["deliverable"], t)
            self.assertIn("refused", [i["kind"] for i in r["issues"]], t)
        spec["nodes"] = spec["nodes"][:1]
        self.assertTrue(plan42c.target_compatibility(plan42c.Plan42Program(spec), "python3")["deliverable"])


@unittest.skipUnless(GCC and libclang_ok(), "needs gcc and libclang")
class CStrings(unittest.TestCase):
    def test_fixture_against_gcc(self):
        text = FIXTURE.read_text()
        with tempfile.TemporaryDirectory() as tmp:
            nat = native(text, tmp)
            self.assertEqual(nat[0], 0)
            spec = lift(text, tmp)
            self.assertEqual(spec["spec"], "1.10")
            self.assertEqual([n.get("abstract") for n in nodes(spec, "impl")], [])
            self.assertEqual(run(spec, "python3", tmp), nat)
            if REXX:
                self.assertEqual(run(spec, "oorexx", tmp), nat)
                self.assertIsNone(run(spec, "classic_rexx", tmp))       # no pointers into lists

    def test_forms(self):
        text = ('#include <stdio.h>\n#include <string.h>\n'
                'int main(void) { const char *s = "cd"; char a[4] = "ab"; char e[2] = "xy";\n'
                '  if (strcmp(s, a) < 0) puts(a); printf("%s\\n", s); return strcmp(s, a) == 0; }\n')
        with tempfile.TemporaryDirectory() as tmp:
            spec = lift(text, tmp)
        decl = {n["name"]: n["value"] for n in nodes(spec, "declare")}
        self.assertEqual(decl["s"], {"op": "impl_use", "name": "preferred.c.bytes", "args": [{"op": "literal", "value": "cd"}]})
        self.assertEqual([x["value"] for x in decl["a"]["items"]], [97, 98, 0, 0])
        self.assertEqual([x["value"] for x in decl["e"]["items"]], [120, 121])        # no 0: C allows an exact fit
        cond = nodes(spec, "if")[0]["cond"]
        self.assertEqual(cond["op"], "lt")
        self.assertEqual([x["name"] for x in (cond["left"], cond["right"])], ["preferred.c.text"] * 2)
        out = [n["expr"] for n in nodes(spec, "output")]
        self.assertEqual(out[0]["name"], "preferred.c.text")                        # puts(a)
        fmt = [x for x in out if x.get("op") == "format"]
        self.assertEqual(fmt[0]["args"]["_f1"]["name"], "preferred.c.text")         # %s


if __name__ == "__main__":
    unittest.main()
