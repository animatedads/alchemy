"""Node specification 1.7 (dev22): NEG and POS, declare annotation and
bind:false, assign augmented, and the python3 faults the behaviour check
found (sphere plan42-harvest, gap G15).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
24 Dec 2026.

The behaviour check itself (nine third-party Python targets running their
own tests on the python3 lowering) is oorexx_plan42_harvest 0.1-dev6,
bin/p42h_behaviour.rex; it needs the targets' checkouts and is not run here.
"""
import ast
import json
import subprocess
import sys
import tempfile
import textwrap
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
P42C = ROOT / "tools" / "plan42c.py"
PY2P = ROOT / "tools" / "py2plan42.py"
sys.path.insert(0, str(ROOT / "tools"))
import plan42c  # noqa: E402
import plan42_v14 as v14  # noqa: E402

TARGETS = ("python3", "oorexx", "classic_rexx", "c", "rust", "bash")


def L(v):
    return {"op": "literal", "value": v}


def R(name, params, body, **extra):
    return {"op": "routine", "name": name, "params": params, "body": body, **extra}


def spec_of(*body, label="1.7"):
    return {"spec": label, "module": "T", "nodes": [R("main", [], list(body))]}


def lower(spec, target="python3"):
    return plan42c.backend_for(target, plan42c.Plan42Program(spec)).compile()


def lift_text(source):
    """py2plan42 on a source text; the spec as a dict."""
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "m.py"
        src.write_text(textwrap.dedent(source))
        out = Path(tmp) / "m.json"
        r = subprocess.run([sys.executable, "-I", str(PY2P), str(src), "-o", str(out)],
                           capture_output=True, text=True, timeout=60)
        if r.returncode != 0:
            raise AssertionError(r.stderr[-500:])
        return json.loads(out.read_text())


def round_trip(source):
    """(what the source prints, what its python3 lowering prints)"""
    source = textwrap.dedent(source)
    want = subprocess.run([sys.executable, "-c", source], capture_output=True, text=True, timeout=60)
    lowered = lower(lift_text(source))
    got = subprocess.run([sys.executable, "-c", lowered], capture_output=True, text=True, timeout=60)
    return want.stdout + want.stderr[-200:], got.stdout + got.stderr[-200:], lowered


def nodes(spec, op):
    found = []

    def walk(n):
        if isinstance(n, dict):
            if n.get("op") == op:
                found.append(n)
            for v in n.values():
                walk(v)
        elif isinstance(n, list):
            for v in n:
                walk(v)
    walk(spec)
    return found


class Labels(unittest.TestCase):
    def test_version(self):
        # dev25: at least 1.7, and both modules agree (a newer release raises it)
        self.assertGreaterEqual(v14.spec_number(v14.SPEC_VERSION), (1, 7))
        self.assertEqual(plan42c.PLAN42_SPEC_VERSION, v14.SPEC_VERSION)

    def test_what_needs_1_7(self):
        self.assertEqual(v14.node_needs_spec({"op": "neg", "value": "x"}), "1.7")
        self.assertEqual(v14.node_needs_spec({"op": "pos", "value": "x"}), "1.7")
        self.assertEqual(v14.node_needs_spec({"op": "declare", "name": "x", "annotation": "int"}), "1.7")
        self.assertEqual(v14.node_needs_spec({"op": "declare", "name": "x", "bind": False}), "1.7")
        self.assertEqual(v14.node_needs_spec({"op": "assign", "target": "x", "augmented": "add",
                                              "value": {"op": "add", "left": "x", "right": L(1)}}), "1.7")
        self.assertNotEqual(v14.node_needs_spec({"op": "declare", "name": "x", "value": L(1)}), "1.7")
        self.assertNotEqual(v14.node_needs_spec({"op": "assign", "target": "x", "value": L(1)}), "1.7")

    def test_a_1_6_spec_is_still_read(self):
        self.assertTrue(plan42c.validate_vocabulary(spec_of({"op": "output", "expr": L(1)}, label="1.6"))["valid"])


class NegPos(unittest.TestCase):
    def test_python3_writes_the_operators(self):
        text = lower(spec_of({"op": "declare", "name": "x", "value": L(4)},
                             {"op": "output", "expr": {"op": "neg", "value": "x"}},
                             {"op": "output", "expr": {"op": "pos", "value": "x"}}))
        self.assertIn("(-x)", text)
        self.assertIn("(+x)", text)

    def test_every_other_target_takes_the_plain_form(self):
        spec = spec_of({"op": "declare", "name": "x", "value": L(4)},
                       {"op": "output", "expr": {"op": "neg", "value": "x"}},
                       {"op": "output", "expr": {"op": "pos", "value": "x"}})
        for target in TARGETS[1:]:
            backend = plan42c.backend_for(target, plan42c.Plan42Program(spec))
            text = backend.compile()
            self.assertNotIn("neg", text.lower().replace("negative", ""), target)
            self.assertEqual(getattr(backend.diagnostics, "refused", []) or [], [], target)

    def test_the_rewrite(self):
        self.assertEqual(v14.numeric_unary({"op": "neg", "value": "x"}),
                         {"op": "sub", "left": L(0), "right": "x"})
        self.assertEqual(v14.numeric_unary({"op": "pos", "value": "x"}), "x")

    def test_python_lifts_and_round_trips(self):
        spec = lift_text("import datetime\nd = datetime.timedelta(hours=1)\nprint(-d, +d, -3)\n")
        self.assertEqual(len(nodes(spec, "neg")), 1)      # -3 is folded to a literal
        self.assertEqual(len(nodes(spec, "pos")), 1)
        want, got, _ = round_trip("""
            import collections, decimal, datetime
            decimal.getcontext().prec = 3
            print(-datetime.timedelta(hours=1), +decimal.Decimal("1.23456"), +collections.Counter(a=2, b=-1))
        """)
        self.assertEqual(got, want)


class Declare(unittest.TestCase):
    def test_bind_false_binds_nothing_on_any_target(self):
        spec = spec_of({"op": "declare", "name": "ghost", "bind": False, "annotation": "int"},
                       {"op": "output", "expr": L(1)})
        py = lower(spec)
        self.assertIn("ghost: int", py)
        self.assertNotIn("ghost: int =", py)
        for target in TARGETS[1:]:
            text = lower(spec, target)
            # Bash's "local ghost" declares and binds nothing, as x: T does
            # in a Python function; a value is what must not appear
            body = [ln for ln in text.splitlines() if "ghost" in ln and "=" in ln
                    and not ln.lstrip().startswith(("#", "/*", "//", "--"))]
            self.assertEqual(body, [], target)

    def test_annotation_is_written_verbatim(self):
        py = lower(spec_of({"op": "declare", "name": "n", "annotation": "t.Final[int]", "value": L(3)}))
        self.assertIn("n: t.Final[int] = 3", py)

    def test_slots_and_dataclass(self):
        want, got, _ = round_trip("""
            import dataclasses
            from typing import ClassVar, Final
            class Exit(RuntimeError):
                __slots__ = ("exit_code",)
                exit_code: Final[int]
                def __init__(self, code=0):
                    self.exit_code = code
            @dataclasses.dataclass
            class P:
                x: int
                y: int = 2
                n: ClassVar[int] = 7
            print(Exit(4).exit_code, P(1), [f.name for f in dataclasses.fields(P)])
        """)
        self.assertEqual(got, want)


class Augmented(unittest.TestCase):
    def test_lift_records_the_operator(self):
        spec = lift_text("x = [1]\nx += (2,)\ny = 6\ny ^= 3\n")
        aug = [n.get("augmented") for n in nodes(spec, "assign") if "augmented" in n]
        self.assertEqual(aug, ["add", "bit_xor"])
        self.assertEqual(spec["spec"], "1.7")

    def test_python3_writes_in_place(self):
        want, got, text = round_trip("""
            todo = [12]
            out = []
            for n in todo:
                if n > 3:
                    todo += (n // 2, 2)
                else:
                    out.append(n)
            s = {1}; s |= {2}; d = {"a": 1}; d["a"] += 4; x = 7; x //= 2; x **= 2
            print(out, s, d, x)
        """)
        self.assertEqual(got, want)
        self.assertIn("todo += ", text)

    def test_other_targets_use_the_plain_value(self):
        spec = spec_of({"op": "declare", "name": "x", "value": L(1)},
                       {"op": "assign", "target": "x", "augmented": "add",
                        "value": {"op": "add", "left": "x", "right": L(2)}},
                       {"op": "output", "expr": "x"})
        self.assertIn("x += 2", lower(spec))
        for target in ("oorexx", "classic_rexx", "c"):
            self.assertNotIn("+=", lower(spec, target), target)


class Raise(unittest.TestCase):
    def test_message_is_an_expression(self):
        py = lower(spec_of({"op": "declare", "name": "code", "value": L(3)},
                           {"op": "raise", "condition": "SystemExit", "message": "code"}))
        self.assertIn("raise SystemExit(code)", py)
        py = lower(spec_of({"op": "declare", "name": "why", "value": L("w")},
                           {"op": "assert", "cond": L(False), "message": "why"}))
        self.assertIn("assert False, why", py)

    def test_raise_of_a_call_keeps_the_call(self):
        spec = lift_text("def f(make):\n    raise make()\ndef g(E, c):\n    raise E(c)\n")
        self.assertEqual(len(nodes(spec, "raise_value")), 1)
        self.assertEqual([n["condition"] for n in nodes(spec, "raise")], ["E"])
        want, got, text = round_trip("""
            def make():
                return KeyError("k")
            def code_exit(code):
                raise SystemExit(code)
            try:
                raise make()
            except KeyError as e:
                print("KeyError", e)
            try:
                code_exit(5)
            except SystemExit as e:
                print("exit", e.code)
        """)
        self.assertEqual(got, want)


class LazyBuiltins(unittest.TestCase):
    def test_not_lifted_as_list_functions(self):
        spec = lift_text("d = {1: 2}\nfor a, b in zip(d.keys(), d.values()):\n    print(a, b)\n"
                         "print(list(enumerate('ab')), list(reversed([1])), list(d.items()))\n")
        names = {n.get("name") for n in nodes(spec, "impl_use")}
        for name in ("preferred.list.zip", "preferred.list.enumerate", "preferred.list.reversed",
                     "preferred.dict.keys", "preferred.dict.values", "preferred.dict.items"):
            self.assertNotIn(name, names)

    def test_zip_over_an_infinite_iterator_ends(self):
        want, got, _ = round_trip("""
            import itertools
            d = {"a": 1}
            keys = d.keys()
            d["b"] = 2
            print(list(zip(itertools.count(), "xy")), len(keys))
        """)
        self.assertEqual(got, want)


class ClassBody(unittest.TestCase):
    def test_order_is_recorded_and_followed(self):
        source = """
            class A:
                base = 3
                def f(self, x=base):
                    return x
                g = f
            print(A().f(), A().g())
        """
        spec = lift_text(source)
        cls = nodes(spec, "class")[0]
        self.assertEqual(cls["python"]["body_order"], "rmr")
        want, got, _ = round_trip(source)
        self.assertEqual(got, want)

    def test_an_order_that_does_not_fit_falls_back(self):
        cls = {"op": "class", "name": "A", "methods": [], "attributes": [],
               "python": {"residual_body": [{"op": "declare", "name": "k", "value": L(1)}], "body_order": "mm"}}
        text = lower({"spec": "1.7", "module": "T", "nodes": [cls]})
        self.assertIn("k = 1", text)


class RawElif(unittest.TestCase):
    def test_raw_text_reads_if(self):
        source = """
            def kind(items):
                if not items:
                    pass
                elif 1 <= items.count(",") and not [y for x in items if x != "," for y in x if y not in "0123456789"]:
                    return "numbers"
                return "none"
            print(kind([]), kind(["1", ","]), kind(["a"]))
        """
        spec = lift_text(source)
        raws = [n for n in spec["nodes"] if n.get("op") == "impl" and n.get("raw")]
        self.assertTrue(raws)
        for n in raws:
            code = n["implementations"]["python3"]["inline"]
            self.assertFalse(code.lstrip().startswith("elif"), code[:40])
            ast.parse(textwrap.dedent(code))
        want, got, text = round_trip(source)
        self.assertEqual(got, want)
        self.assertNotIn("_p42_unresolved_impl", text)


class Imports(unittest.TestCase):
    def test_free_names(self):
        self.assertEqual(plan42c._free_names('"""a Path"""\nx = 1\n', {"Path", "Any"}), set())
        self.assertEqual(plan42c._free_names("class Path:\n    pass\np = Path()\n", {"Path"}), set())
        self.assertEqual(plan42c._free_names("p = Path('.')\n", {"Path"}), {"Path"})
        self.assertEqual(plan42c._free_names("from pathlib import Path\np = Path('.')\n", {"Path"}), set())

    def test_no_import_the_program_did_not_have(self):
        text = lower(lift_text('"""Path and Any, in words only."""\nprint(1)\n'))
        self.assertNotIn("from pathlib import Path", text)
        self.assertNotIn("from typing import Any", text)
        r = subprocess.run([sys.executable, "-c", text + "\nimport sys\nprint('pathlib' in sys.modules)\n"],
                           capture_output=True, text=True, timeout=60)
        self.assertEqual(r.stdout.split(), ["1", "False"])

    def test_an_unresolved_call_fails_loudly(self):
        spec = spec_of({"op": "impl_use", "name": "python.raw.0001"})
        spec["nodes"].insert(0, {"op": "impl", "name": "python.raw.0001", "raw": True, "statement": True,
                                 "params": [], "implementations": {"python3": {"type": "inline", "inline": "elif x:"}}})
        text = lower(spec)
        self.assertIn("def _p42_unresolved_impl(", text)


class Fixture(unittest.TestCase):
    def test_py_v17_round_trips(self):
        fixture = ROOT / "tests" / "frontend" / "py_v17.py"
        want = subprocess.run([sys.executable, str(fixture)], capture_output=True, text=True, timeout=60)
        self.assertEqual(want.returncode, 0, want.stderr[-300:])
        with tempfile.TemporaryDirectory() as tmp:
            spec_path = Path(tmp) / "py_v17.json"
            subprocess.run([sys.executable, "-I", str(PY2P), str(fixture), "-o", str(spec_path)],
                           capture_output=True, timeout=60, check=True)
            spec = json.loads(spec_path.read_text())
            self.assertEqual(spec["spec"], "1.7")
            for op in ("neg", "pos", "raise_value"):
                self.assertTrue(nodes(spec, op), op)
            lowered = Path(tmp) / "py_v17_lowered.py"
            subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", "python3", "-o", str(lowered)],
                           capture_output=True, timeout=60, check=True)
            got = subprocess.run([sys.executable, str(lowered)], capture_output=True, text=True, timeout=60)
        self.assertEqual(got.stdout, want.stdout)
        self.assertEqual(got.returncode, 0, got.stderr[-300:])


if __name__ == "__main__":
    unittest.main()
