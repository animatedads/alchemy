"""Node specification 1.5 (dev20): the label check, loop meanings,
allocation, and the python3-only nodes.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 22 Dec 2026.

The lowering across targets is proved by tests/plan42_conformance.rex (cases
v15_*) and by tests/test_plan42_c_frontend.py (c_v15.c against the compiled
program).
"""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
P42C = ROOT / "tools" / "plan42c.py"
PY2P = ROOT / "tools" / "py2plan42.py"
sys.path.insert(0, str(ROOT / "tools"))
import plan42c  # noqa: E402
import plan42_v14 as v14  # noqa: E402


def L(v):
    return {"op": "literal", "value": v}


def spec_of(*body, extra=(), label="1.5"):
    return {"spec": label, "module": "T", "nodes": list(extra) + [{"op": "routine", "name": "main", "params": [], "body": list(body)}]}


def lower(spec, target="python3"):
    return plan42c.backend_for(target, plan42c.Plan42Program(spec)).compile()


def run_main(*body, extra=()):
    ns = {"__name__": "lowered"}
    exec(compile(lower(spec_of(*body, extra=extra)), "lowered", "exec"), ns)
    return ns["main"]()


class LabelCheck(unittest.TestCase):
    UNPACK = {"op": "unpack", "targets": ["a", "b"], "value": {"op": "list", "items": [L(1), L(2)]}}
    ALLOC = {"op": "declare", "name": "p", "value": {"op": "alloc", "type": "int", "count": L(2)}}

    def test_a_node_newer_than_the_label_is_invalid(self):
        for label, body, need in (("1.2", self.UNPACK, "1.4"), ("1.0", self.UNPACK, "1.4"), ("1.4", self.ALLOC, "1.5")):
            rep = plan42c.validate_vocabulary(spec_of(body, label=label))
            self.assertFalse(rep["valid"], label)
            self.assertEqual([(p["needs_spec"], p["spec"]) for p in rep["label_problems"]], [(need, label)])
            self.assertEqual(rep["unknown_ops"], [])

    def test_the_right_label_is_valid(self):
        self.assertTrue(plan42c.validate_vocabulary(spec_of(self.UNPACK, label="1.4"))["valid"])
        self.assertTrue(plan42c.validate_vocabulary(spec_of(self.ALLOC, label="1.5"))["valid"])
        lib = {"op": "output", "expr": {"op": "impl_use", "name": "preferred.string.lower", "args": [L("A")]}}
        self.assertFalse(plan42c.validate_vocabulary(spec_of(lib, label="1.2"))["valid"])
        self.assertTrue(plan42c.validate_vocabulary(spec_of(lib, label="1.4"))["valid"])

    def test_the_source_profile_label_is_left_alone(self):
        rep = v14.label_problems("1.3-candidate", [("$", self.UNPACK)])
        self.assertEqual(rep, [])

    def test_front_end_labels_by_the_newest_node(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            for name, source, label in (("plain", "def f(a):\n    return a + 1\n", "1.0"),
                                        ("unpack", "def f(a):\n    x, y = a\n    return x\n", "1.4"),
                                        ("spread", "def f(a):\n    return g(*a)\n", "1.5")):
                src = tmp / (name + ".py")
                src.write_text(source, encoding="utf-8")
                out = tmp / (name + ".json")
                subprocess.run([sys.executable, "-I", str(PY2P), str(src), "-o", str(out)], check=True, capture_output=True, timeout=60)
                self.assertEqual(json.loads(out.read_text())["spec"], label, name)
                r = subprocess.run([sys.executable, str(P42C), str(out), "--validate"], capture_output=True, text=True, timeout=60)
                self.assertEqual(json.loads(r.stdout)["label_problems"], [], name)


class Loops(unittest.TestCase):
    def test_until_tests_before_the_body_on_every_target(self):
        spec = spec_of({"op": "declare", "name": "k", "value": L(0)},
                       {"op": "until", "cond": {"op": "gte", "left": "k", "right": L(0)}, "body": [
                           {"op": "assign", "target": "k", "value": {"op": "add", "left": "k", "right": L(1)}}]},
                       {"op": "return", "expr": "k"})
        ns = {"__name__": "lowered"}
        exec(compile(lower(spec), "lowered", "exec"), ns)
        self.assertEqual(ns["main"](), 0)
        for target in ("oorexx", "classicrexx"):
            text = lower(spec, target)
            self.assertFalse("do until" in text, target)       # DO UNTIL tests after the body
            self.assertTrue("do while" in text, target)

    def test_do_while_runs_once_and_continue_reaches_the_test(self):
        once = run_main({"op": "declare", "name": "n", "value": L(10)},
                        {"op": "do_while", "cond": {"op": "lt", "left": "n", "right": L(5)}, "body": [
                            {"op": "assign", "target": "n", "value": {"op": "add", "left": "n", "right": L(1)}}]},
                        {"op": "return", "expr": "n"})
        self.assertEqual(once, 11)
        skipping = run_main({"op": "declare", "name": "i", "value": L(0)},
                            {"op": "do_while", "cond": {"op": "lt", "left": "i", "right": L(3)}, "body": [
                                {"op": "assign", "target": "i", "value": {"op": "add", "left": "i", "right": L(1)}},
                                {"op": "continue"}]},
                            {"op": "return", "expr": "i"})
        self.assertEqual(skipping, 3)                  # without the test a continue would loop for ever
        self.assertTrue("do until" in lower(spec_of({"op": "do_while", "cond": L(False), "body": [{"op": "pass"}]}), "oorexx"))


class Allocation(unittest.TestCase):
    P = {"op": "declare", "name": "p", "value": {"op": "alloc", "type": "int", "count": L(3)}}

    def test_alloc_gives_zero_values_and_free_empties_them(self):
        self.assertEqual(run_main(self.P, {"op": "return", "expr": {"op": "deref", "ptr": {"op": "ptr_offset", "ptr": "p", "offset": L(2)}}}), 0)
        with self.assertRaises(IndexError):            # use after free
            run_main(self.P, {"op": "free", "ptr": "p"}, {"op": "return", "expr": {"op": "deref", "ptr": "p"}})
        with self.assertRaises(TypeError):             # not the pointer alloc gave
            run_main(self.P, {"op": "free", "ptr": {"op": "ptr_offset", "ptr": "p", "offset": L(1)}})
        with self.assertRaises(ValueError):
            run_main({"op": "declare", "name": "q", "value": {"op": "alloc", "type": "int", "count": L(-1)}})
        self.assertIsNone(run_main({"op": "free", "ptr": {"op": "nil"}}))

    def test_alloc_of_a_struct_gives_separate_records(self):
        extra = [{"op": "struct", "name": "Pt", "fields": [{"name": "x", "type": "int"}]}]
        got = run_main({"op": "declare", "name": "p", "value": {"op": "alloc", "type": "Pt", "count": L(2)}},
                       {"op": "assign", "target": {"op": "attribute", "obj": {"op": "deref", "ptr": "p"}, "name": "x"}, "value": L(5)},
                       {"op": "return", "expr": {"op": "attribute", "obj": {"op": "deref", "ptr": {"op": "ptr_offset", "ptr": "p", "offset": L(1)}}, "name": "x"}},
                       extra=extra)
        self.assertEqual(got, 0)

    def test_compatibility(self):
        spec = spec_of(self.P, {"op": "free", "ptr": "p"})
        program = plan42c.Plan42Program(spec)
        self.assertEqual(plan42c.target_compatibility(program, "python3")["status"], "native")
        self.assertEqual(plan42c.target_compatibility(program, "oorexx")["status"], "native")
        for t in ("classicrexx", "bash", "c"):
            self.assertEqual(plan42c.target_compatibility(program, t)["status"], "runtime_unresolved", t)


class PythonOnly(unittest.TestCase):
    VARIADIC = {"op": "routine", "name": "total", "params": ["first", "rest"], "param_kinds": {"rest": "vararg"},
                "body": [{"op": "return", "expr": {"op": "len", "expr": "rest"}}]}

    def test_variadic_parameters(self):
        text = lower(spec_of({"op": "pass"}, extra=[self.VARIADIC]))
        self.assertTrue("def total(first, *rest):" in text)
        kwonly = {"op": "routine", "name": "f", "params": ["a", "key", "opts"], "param_kinds": {"key": "kwonly", "opts": "kwarg"},
                  "param_defaults": {"key": L(1)}, "body": [{"op": "pass"}]}
        self.assertTrue("def f(a, *, key = 1, **opts):" in lower(spec_of({"op": "pass"}, extra=[kwonly])))
        got = run_main({"op": "return", "expr": {"op": "call", "routine": "total", "args": [L(1), {"op": "spread", "expr": {"op": "list", "items": [L(2), L(3)]}}]}},
                       extra=[self.VARIADIC])
        self.assertEqual(got, 2)

    def test_other_targets_refuse(self):
        spec = spec_of({"op": "output", "expr": {"op": "slice_step", "obj": {"op": "list", "items": [L(1), L(2)]}, "step": L(2)}},
                       {"op": "raise_value", "expr": {"op": "call", "routine": "ValueError", "args": []}}, extra=[self.VARIADIC])
        program = plan42c.Plan42Program(spec)
        self.assertEqual(plan42c.target_compatibility(program, "python3")["status"], "native")
        for t in ("oorexx", "classicrexx", "bash", "c"):
            res = plan42c.target_compatibility(program, t)
            self.assertEqual(res["status"], "runtime_unresolved", t)
            self.assertFalse(res["deliverable"], t)
        text = lower(spec, "oorexx")
        self.assertTrue('variadic parameter: rest' in text)
        self.assertTrue("slice_step has no ooRexx form" in text)
        self.assertTrue("raise_value has no ooRexx form" in text)


if __name__ == "__main__":
    unittest.main()
