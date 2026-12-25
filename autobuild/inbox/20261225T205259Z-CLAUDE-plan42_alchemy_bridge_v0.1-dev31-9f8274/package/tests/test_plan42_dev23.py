"""Node specification 1.8 (dev23): posonly parameters, strict concat, lazy
imports, and the python3 faults found by running CPython's own tests on the
lowering of its standard library (sphere plan42-harvest, gap G15).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
24 Dec 2026.

The behaviour check itself is oorexx_plan42_harvest 0.1-dev7,
bin/p42h_behaviour.rex with cpython= (an interpreter built from the pinned
commit); it is not run here.
"""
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


def L(v):
    return {"op": "literal", "value": v}


def lower(spec, target="python3"):
    return plan42c.backend_for(target, plan42c.Plan42Program(spec)).compile()


def lift_text(source):
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "m.py"
        src.write_text(textwrap.dedent(source))
        out = Path(tmp) / "m.json"
        r = subprocess.run([sys.executable, "-I", str(PY2P), str(src), "-o", str(out)],
                           capture_output=True, text=True, timeout=60)
        if r.returncode != 0:
            raise AssertionError(r.stderr[-500:])
        return json.loads(out.read_text())


def round_trip(source, *argv):
    source = textwrap.dedent(source)
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "orig.py"
        src.write_text(source)
        low = Path(tmp) / "low.py"
        low.write_text(lower(lift_text(source)))
        want = subprocess.run([sys.executable, str(src), *argv], capture_output=True, text=True, timeout=60)
        got = subprocess.run([sys.executable, str(low), *argv], capture_output=True, text=True, timeout=60)
        return want.stdout + want.stderr[-300:], got.stdout + got.stderr[-300:], low.read_text()


class Labels(unittest.TestCase):
    def test_version(self):
        # dev25: at least 1.8, and both modules agree (a newer release raises it)
        self.assertGreaterEqual(v14.spec_number(v14.SPEC_VERSION), (1, 8))
        self.assertEqual(plan42c.PLAN42_SPEC_VERSION, v14.SPEC_VERSION)

    def test_what_needs_1_8(self):
        self.assertEqual(v14.node_needs_spec({"op": "routine", "name": "f", "params": ["a"], "body": [],
                                              "param_kinds": {"a": "posonly"}}), "1.8")
        self.assertEqual(v14.node_needs_spec({"op": "concat", "left": L("a"), "right": "x", "strict": True}), "1.8")
        self.assertEqual(v14.node_needs_spec({"op": "import", "module": "io", "lazy": True}), "1.8")
        self.assertEqual(v14.node_needs_spec({"op": "import_from", "module": "a", "names": ["*"], "lazy": True}), "1.8")
        self.assertNotEqual(v14.node_needs_spec({"op": "concat", "left": L("a"), "right": "x"}), "1.8")
        self.assertEqual(v14.node_needs_spec({"op": "routine", "name": "f", "params": ["a"], "body": [],
                                              "param_kinds": {"a": "kwonly"}}), "1.5")

    def test_a_1_7_spec_is_still_read(self):
        spec = {"spec": "1.7", "module": "T", "nodes": [{"op": "output", "expr": L(1)}]}
        self.assertTrue(plan42c.validate_vocabulary(spec)["valid"])


class PosOnly(unittest.TestCase):
    def test_parameter_list(self):
        node = {"param_kinds": {"a": "posonly", "b": "posonly", "d": "kwonly"}}
        self.assertEqual(v14.py_param_list(node, ["a", "b", "c", "d"], ["a", "b = 2", "c", "d"]),
                         ["a", "b = 2", "/", "c", "*", "d"])
        self.assertEqual(v14.py_param_list({"param_kinds": {"a": "posonly"}}, ["a"], ["a"]), ["a", "/"])
        self.assertEqual(v14.py_param_list({"param_kinds": {"a": "posonly", "r": "vararg"}}, ["a", "r"], ["a", "r"]),
                         ["a", "/", "*r"])

    def test_round_trip(self):
        want, got, text = round_trip("""
            def f(a, b=2, /, c=3, *, d=4):
                return a + b + c + d
            class C:
                def m(self, x, /):
                    return x
            for call in (lambda: f(a=1), lambda: C().m(x=1)):
                try:
                    call(); print("accepted")
                except TypeError:
                    print("refused")
            print(f(1, c=2))
        """)
        self.assertEqual(got, want)
        self.assertIn("def f(a, b = 2, /, c = 3, *, d = 4):", text)


class StrictConcat(unittest.TestCase):
    def test_lift_and_write(self):
        spec = lift_text("def g(k):\n    return 'get' + k\n")
        self.assertEqual(spec["spec"], "1.8")
        self.assertIn('"strict": true', json.dumps(spec))
        want, got, _ = round_trip("""
            def g(k):
                return 'get' + k
            for k in ("x", None, 3):
                try:
                    print(g(k))
                except TypeError:
                    print("refused")
        """)
        self.assertEqual(got, want)

    def test_other_targets_keep_coercion(self):
        spec = {"spec": "1.8", "module": "T", "nodes": [{"op": "routine", "name": "main", "params": [], "body": [
            {"op": "output", "expr": {"op": "concat", "left": L("n="), "right": L(3), "strict": True}}]}]}
        self.assertIn("('n=' + 3)", lower(spec))
        self.assertNotIn("('n=' + 3)", lower(spec, "oorexx"))


class LazyImport(unittest.TestCase):
    def test_writer(self):
        spec = {"spec": "1.8", "module": "T", "nodes": [
            {"op": "import", "module": "io", "lazy": True},
            {"op": "import", "module": "textwrap", "names": ["dedent"], "lazy": True},
            {"op": "import_from", "module": "json", "names": [{"name": "dumps", "as": "d"}], "lazy": True}]}
        text = lower(spec)
        self.assertIn("lazy import io", text)
        self.assertIn("lazy from textwrap import dedent", text)
        self.assertIn("lazy from json import dumps as d", text)


class Annotations(unittest.TestCase):
    def test_recorded_and_written(self):
        spec = lift_text("def f(a: int, *r: str, k: 'K' = None, **kw: float) -> bool:\n    return True\n")
        routine = [n for n in spec["nodes"] if n.get("op") == "routine"][0]
        self.assertEqual(routine["python"]["param_annotations"], {"a": "int", "r": "str", "k": "'K'", "kw": "float"})
        want, got, _ = round_trip("""
            import functools, typing
            def f(a: int, *r: str, k: "K" = None, **kw: float) -> bool:
                return True
            @functools.singledispatch
            def show(x):
                return "any"
            @show.register
            def _(x: int):
                return "int"
            class C:
                def m(self, x: int) -> "C":
                    return self
            print(f.__annotations__, C.m.__annotations__, show(1), show("s"))
        """)
        self.assertEqual(got, want)

    def test_no_future_import_unless_the_program_has_it(self):
        _, _, text = round_trip("def f(a: int):\n    return a\nprint(f.__annotations__)\n")
        self.assertNotIn("from __future__ import annotations", text)
        want, got, text = round_trip("from __future__ import annotations\ndef f(a: int):\n    return a\nprint(f.__annotations__)\n")
        self.assertEqual(got, want)
        self.assertIn("from __future__ import annotations", text)


class Docstrings(unittest.TestCase):
    def test_as_written_or_none(self):
        want, got, text = round_trip('''
            r"""Module doc: print('\\\\').

                >>> 1 + 1
                2
            """
            import doctest, sys
            def nodoc():
                pass
            def withdoc():
                """Doc.

                    indented
                """
            class K:
                pass
            print(repr(__doc__), nodoc.__doc__, repr(withdoc.__doc__), K.__doc__)
            print(doctest.testmod(sys.modules[__name__]))
        ''')
        self.assertEqual(got, want)
        self.assertNotIn("converted to a Plan42", text)

    def test_a_spec_from_elsewhere_keeps_its_purpose(self):
        spec = {"spec": "1.8", "module": "T", "nodes": [{"op": "routine", "name": "f", "params": [], "body": [],
                                                          "business_purpose": "Adds."}]}
        self.assertIn("'Adds.'", lower(spec))


class Methods(unittest.TestCase):
    def test_a_class_body_helper_gains_no_self(self):
        want, got, text = round_trip("""
            class F:
                def _pair(first, second):
                    return first + second
                total = _pair(2, 3)
            print(F.total)
        """)
        self.assertEqual(got, want)
        self.assertIn("def _pair(first, second):", text)

    def test_a_method_from_elsewhere_still_gains_self(self):
        cls = {"op": "class", "name": "A", "methods": [{"op": "method", "name": "m", "params": ["x"], "body": []}],
               "attributes": []}
        self.assertIn("def m(self, x):", lower({"spec": "1.8", "module": "T", "nodes": [cls]}))


class EntryGuard(unittest.TestCase):
    def test_exact_guard_keeps_the_arguments(self):
        want, got, text = round_trip("""
            import argparse
            def main():
                p = argparse.ArgumentParser()
                p.add_argument("--n", type=int, default=1)
                print("main", p.parse_args().n)
            if __name__ == "__main__":
                main()
        """, "--n", "3")
        self.assertEqual(got, want)
        self.assertNotIn("_p42_argparse", text)

    def test_any_other_guard_runs_main_once(self):
        want, got, text = round_trip("""
            import sys
            def main():
                print("main", sys.argv[1:])
            if __name__ == "__main__":
                try:
                    main()
                except KeyError:
                    pass
        """, "--tab")
        self.assertEqual(got, want)
        calls = [ln for ln in text.splitlines() if ln.strip() == "main()"]    # not "def main():"
        self.assertEqual(len(calls), 1)

    def test_a_spec_from_elsewhere_keeps_its_entry(self):
        spec = {"spec": "1.8", "module": "T", "nodes": [{"op": "routine", "name": "main", "params": [], "body": []}]}
        self.assertIn('if __name__ == "__main__":', lower(spec))


def without_embedded_spec(text):
    """The lowering's text without the copy of the spec it embeds as
    comments (it differs whenever the spec does)."""
    out, inside = [], False
    for ln in text.splitlines():
        if "PLAN42_EMBEDDED_SPEC" in ln:
            inside = "BEGIN" in ln
            continue
        if not inside:
            out.append(ln)
    return out


class EntryField(unittest.TestCase):
    """1.8: spec.entry.  One spec has one meaning on every target."""
    TARGETS = ("python3", "oorexx", "classic_rexx", "c", "rust", "bash")

    def spec(self, **extra):
        body = [{"op": "output", "expr": L("hello")}]
        return {"spec": "1.8", "module": "T", **extra,
                "nodes": [{"op": "routine", "name": "main", "params": [], "body": body}]}

    def run_target(self, target, text):
        """What the lowering prints, or None where this host lacks the tool."""
        import shutil
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            if target == "python3":
                f = tmp / "p.py"; f.write_text(text); cmd = [sys.executable, str(f)]
            elif target in ("oorexx", "classic_rexx"):
                if not shutil.which("rexx"):
                    return None
                f = tmp / "p.rex"; f.write_text(text); cmd = ["rexx", str(f)]
            elif target == "bash":
                f = tmp / "p.sh"; f.write_text(text); cmd = ["bash", str(f)]
            elif target == "c":
                if not shutil.which("gcc"):
                    return None
                f = tmp / "p.c"; f.write_text(text)
                subprocess.run(["gcc", "-o", str(tmp / "p"), str(f)], check=True, capture_output=True, timeout=120)
                cmd = [str(tmp / "p")]
            else:
                return None
            return subprocess.run(cmd, capture_output=True, text=True, timeout=60).stdout

    def test_null_entry_runs_nothing_on_any_target(self):
        checked = 0
        for target in self.TARGETS:
            ran = self.run_target(target, lower(self.spec(entry="main"), target))
            if ran is None:
                continue
            checked += 1
            self.assertIn("hello", ran, target)
            self.assertNotIn("hello", self.run_target(target, lower(self.spec(entry=None), target)), target)
        self.assertGreaterEqual(checked, 2)
        # Rust: no compiler is assumed; its main must not call the routine
        text = "\n".join(without_embedded_spec(lower(self.spec(entry=None), "rust")))
        self.assertNotIn("p42_user_main()", text.split("fn main()")[-1])

    def test_no_field_is_the_old_convention(self):
        for target in self.TARGETS:
            self.assertEqual(without_embedded_spec(lower(self.spec(), target)),
                             without_embedded_spec(lower(self.spec(entry="main"), target)), target)

    def test_front_end(self):
        spec = lift_text("def main():\n    print(1)\n")
        self.assertIsNone(spec["entry"])
        self.assertEqual(spec["spec"], "1.8")              # a reader before 1.8 would call it
        spec = lift_text("def main():\n    print(1)\nif __name__ == '__main__':\n    main()\n")
        self.assertEqual(spec["entry"], "main")
        spec = lift_text("def f():\n    return 1\n")
        self.assertIsNone(spec["entry"])
        self.assertNotEqual(spec["spec"], "1.8")            # no main: nothing for a reader to call

    def test_python_without_guard_prints_nothing(self):
        want, got, _ = round_trip("def main():\n    print('ran')\n")
        self.assertEqual(got, want)
        self.assertEqual(got, "")


class Fixture(unittest.TestCase):
    def test_py_v18_round_trips(self):
        fixture = ROOT / "tests" / "frontend" / "py_v18.py"
        want = subprocess.run([sys.executable, str(fixture), "--x"], capture_output=True, text=True, timeout=60)
        self.assertEqual(want.returncode, 0, want.stderr[-300:])
        with tempfile.TemporaryDirectory() as tmp:
            spec_path = Path(tmp) / "py_v18.json"
            subprocess.run([sys.executable, "-I", str(PY2P), str(fixture), "-o", str(spec_path)],
                           capture_output=True, timeout=60, check=True)
            self.assertEqual(json.loads(spec_path.read_text())["spec"], "1.8")
            lowered = Path(tmp) / "py_v18_lowered.py"
            subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", "python3", "-o", str(lowered)],
                           capture_output=True, timeout=60, check=True)
            got = subprocess.run([sys.executable, str(lowered), "--x"], capture_output=True, text=True, timeout=60)
        self.assertEqual(got.stdout, want.stdout)
        self.assertEqual(got.returncode, 0, got.stderr[-300:])


if __name__ == "__main__":
    unittest.main()
