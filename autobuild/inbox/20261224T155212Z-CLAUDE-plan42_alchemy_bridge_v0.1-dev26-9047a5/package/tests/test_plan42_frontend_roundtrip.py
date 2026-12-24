"""py2plan42 front-end regressions (dev9).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 18 Dec 2026.

1. Round trip: tests/frontend/py_constructs.py lifts to Plan42 with no raw
   fallback, lowers back to Python through plan42c, and prints exactly what
   the original prints.
2. Honesty: constructs Plan42 cannot express stay explicit raw fallbacks
   (impl blocks with a reason) instead of being approximated.
3. Keyword arguments are refused by every target that has none.
"""
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PY2 = ROOT / "tools" / "py2plan42.py"
P42C = ROOT / "tools" / "plan42c.py"
FIXTURE = ROOT / "tests" / "frontend" / "py_constructs.py"


def lift(source: Path, out: Path) -> dict:
    subprocess.run([sys.executable, "-I", str(PY2), str(source), "-o", str(out)],
                   check=True, capture_output=True, text=True, timeout=60)
    return json.loads(out.read_text(encoding="utf-8"))


class FrontEndRoundTrip(unittest.TestCase):
    def test_round_trip_is_identical_and_raw_free(self):
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            spec = lift(FIXTURE, tmp / "spec.json")
            raw = [n for n in spec["nodes"] if n.get("op") == "impl"]
            self.assertEqual(raw, [], "raw fallbacks: " + "; ".join(n.get("abstract", "") for n in raw))
            lowered = tmp / "lowered.py"
            subprocess.run([sys.executable, str(P42C), str(tmp / "spec.json"), "--target", "python3",
                            "-o", str(lowered)], check=True, capture_output=True, text=True, timeout=60)
            run_dir = FIXTURE.parent
            want = subprocess.run([sys.executable, str(FIXTURE)], cwd=run_dir, capture_output=True, text=True, timeout=60)
            got = subprocess.run([sys.executable, str(lowered)], cwd=run_dir, capture_output=True, text=True, timeout=60)
            self.assertEqual(want.returncode, 0, want.stderr)
            self.assertEqual(got.returncode, 0, got.stderr)
            self.assertEqual(got.stdout, want.stdout)

    def test_inexpressible_constructs_stay_raw(self):
        source = '''
def f(items, *rest, **opts):
    a, *b = items
    g(*items)
    h(**opts)
    x = items[::2]
    (c, d), e = items
    return [i for i in items for j in items]
'''
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            src = tmp / "src.py"
            src.write_text(source, encoding="utf-8")
            spec = lift(src, tmp / "spec.json")
            raw = [n for n in spec["nodes"] if n.get("op") == "impl"]
            # starred unpacking, nested unpacking, two-generator
            # comprehension.  (dev19: flat unpacking and a call through a
            # value are UNPACK and INVOKE.  dev20: *args and **kwargs calls
            # are SPREAD arguments and a step slice is SLICE_STEP.)
            self.assertEqual(len(raw), 3, [n.get("abstract") for n in raw])
            text = json.dumps(spec)
            for op in ("spread", "slice_step"):
                self.assertTrue('"op": "%s"' % op in text, op)
            f = [n for n in spec["nodes"] if n.get("name") == "f"][0]
            self.assertEqual(f["param_kinds"], {"rest": "vararg", "opts": "kwarg"})
            self.assertEqual(spec["spec"], "1.5")

    def test_dev19_nodes_lift_and_round_trip(self):
        """Node specification 1.4: tests/frontend/py_v14.py lifts with no
        raw fallback, says spec 1.4, and its python3 lowering prints what
        the original prints."""
        fixture = ROOT / "tests" / "frontend" / "py_v14.py"
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            spec = lift(fixture, tmp / "spec.json")
            # dev22: its augmented assignments carry the 1.7 field augmented;
            # dev23: its text + is a strict concat (1.8)
            self.assertEqual(spec["spec"], "1.8")
            raw = [n for n in spec["nodes"] if n.get("op") == "impl"]
            self.assertEqual(raw, [], "raw fallbacks: " + "; ".join(n.get("abstract", "") for n in raw))
            ops = set()

            def walk(n):
                if isinstance(n, dict):
                    if isinstance(n.get("op"), str):
                        ops.add(n["op"] + (":" + str(n.get("name")) if n["op"] == "impl_use" else ""))
                    for v in n.values():
                        walk(v)
                elif isinstance(n, list):
                    for v in n:
                        walk(v)
            walk(spec["nodes"])
            for want in ("bit_or", "bit_and", "bit_xor", "bit_not", "shl", "shr", "unpack", "super_call",
                         "is_instance", "has_attr", "get_attr", "set_attr", "type_of", "invoke", "func_ref",
                         "impl_use:preferred.string.split", "impl_use:preferred.list.append",
                         "impl_use:preferred.math.abs"):
                self.assertIn(want, ops)
            # dev22: Python's lazy builtins and dictionary views are not the
            # list-returning library functions; they stay ordinary calls
            for unwanted in ("impl_use:preferred.dict.items", "impl_use:preferred.list.enumerate",
                             "impl_use:preferred.list.zip", "impl_use:preferred.list.reversed"):
                self.assertNotIn(unwanted, ops)
            lowered = tmp / "lowered.py"
            subprocess.run([sys.executable, str(P42C), str(tmp / "spec.json"), "--target", "python3",
                            "-o", str(lowered)], check=True, capture_output=True, text=True, timeout=60)
            want = subprocess.run([sys.executable, str(fixture)], capture_output=True, text=True, timeout=60)
            got = subprocess.run([sys.executable, str(lowered)], capture_output=True, text=True, timeout=60)
            self.assertEqual(got.returncode, 0, got.stderr)
            self.assertEqual(got.stdout, want.stdout)

    def test_dev19_builtin_is_not_mapped_when_the_module_binds_its_name(self):
        source = "def sorted(x):\n    return x\n\ndef f(a):\n    return sorted(a)\n\ndef g(isinstance):\n    return isinstance(1, int)\n"
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            src = tmp / "src.py"
            src.write_text(source, encoding="utf-8")
            text = json.dumps(lift(src, tmp / "spec.json"))
            self.assertNotIn("preferred.list.sorted", text)
            self.assertNotIn("is_instance", text)

    def test_dev19_library_method_needs_an_evident_receiver(self):
        source = ("def f(param):\n    known = []\n    known.append(1)\n    param.append(2)\n"
                  "    mixed = []\n    mixed = param\n    mixed.append(3)\n")
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            src = tmp / "src.py"
            src.write_text(source, encoding="utf-8")
            spec = lift(src, tmp / "spec.json")
            body = spec["nodes"][0]["body"]
            kinds = [n["expr"]["op"] for n in body if n.get("op") == "expr"]
            # known is a list in every binding; param and mixed are not
            self.assertEqual(kinds, ["impl_use", "method", "method"])

    def test_acceptance_csv_check_behavioural_round_trip(self):
        """free-coder chat's acceptance shape (REQ-00012471): lift, lower to
        python3, run the sample's own tests against the lowered module.
        Covers defect B (embedded statements keep the caller's scope) and
        defect C (embedded source is reported emulated, never native)."""
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            src = ROOT / "tests" / "frontend" / "csv_check.py"
            lift(src, tmp / "csv.json")
            lowered = tmp / "csv_lowered.py"
            subprocess.run([sys.executable, str(P42C), str(tmp / "csv.json"), "--target", "python3",
                            "-o", str(lowered), "--compatibility", str(tmp / "compat.json")],
                           check=True, capture_output=True, text=True, timeout=60)
            compat = json.loads((tmp / "compat.json").read_text())
            # dev19: for i, row in enumerate(..., start=2) was the one raw
            # fallback; it is now FOR_EACH over two variables, so the lift
            # holds no embedded source and the status is native
            spec = json.loads((tmp / "csv.json").read_text())
            self.assertEqual([n for n in spec["nodes"] if n.get("op") == "impl"], [])
            self.assertEqual(compat["status"], "native", compat)
            env = dict(os.environ, CSV_CHECK_MODULE=str(lowered))
            run = subprocess.run([sys.executable, "-m", "unittest", "test_csv_check"],
                                 cwd=ROOT / "tests" / "frontend", env=env,
                                 capture_output=True, text=True, timeout=60)
            self.assertEqual(run.returncode, 0, run.stderr[-2000:])
            self.assertIn("Ran 5 tests", run.stderr)

    def test_embedded_source_is_reported_emulated_never_native(self):
        """Defect C (free-coder chat): a lift that still holds embedded
        source is emulated on python3, never native."""
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            src = tmp / "src.py"
            src.write_text("def main():\n    first, *rest = [1, 2, 3]\n    print(first)\n", encoding="utf-8")
            lift(src, tmp / "spec.json")
            subprocess.run([sys.executable, str(P42C), str(tmp / "spec.json"), "--target", "python3",
                            "-o", str(tmp / "out.py"), "--compatibility", str(tmp / "compat.json")],
                           check=True, capture_output=True, text=True, timeout=60)
            compat = json.loads((tmp / "compat.json").read_text())
            self.assertEqual(compat["status"], "emulated", compat)

    def test_lone_surrogate_is_carried_not_a_failure(self):
        # dev9: six harvested CPython/click test files failed with
        # UnicodeEncodeError; JSON's \\u escape carries a lone surrogate
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "sur.py"
            src.write_text('def main():\n    s = "\\ud834x"\n    print(len(s))\n', encoding="utf-8")
            out = Path(tmp) / "sur.plan42.json"
            r = subprocess.run([sys.executable, "-I", str(PY2), str(src), "-o", str(out)], capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 0, r.stderr)
            spec = json.loads(out.read_text(encoding="utf-8"))
            self.assertIn("\ud834", json.dumps(spec, ensure_ascii=False, indent=None).encode("utf-8", "surrogatepass").decode("utf-8", "surrogatepass"))

    def test_keyword_arguments_refused_where_absent(self):
        spec = {"spec": "1.1", "module": "Kw", "nodes": [
            {"op": "routine", "name": "main", "params": [], "body": [
                {"op": "expr", "expr": {"op": "call", "routine": "print", "args": [{"op": "literal", "value": "a"}],
                                         "kwargs": [{"name": "end", "value": {"op": "literal", "value": "!"}}]}}]}]}
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            (tmp / "kw.json").write_text(json.dumps(spec), encoding="utf-8")
            py = subprocess.run([sys.executable, str(P42C), str(tmp / "kw.json"), "--target", "python3",
                                 "-o", str(tmp / "kw.py")], capture_output=True, text=True, timeout=60)
            self.assertEqual(py.returncode, 0, py.stderr)
            self.assertIn("print('a', end='!')", (tmp / "kw.py").read_text().replace('"', "'"))
            for target in ("oorexx", "classicrexx"):
                r = subprocess.run([sys.executable, str(P42C), str(tmp / "kw.json"), "--target", target,
                                    "-o", str(tmp / ("kw." + target)), "--compatibility", str(tmp / "c.json")],
                                   capture_output=True, text=True, timeout=60)
                compat = json.loads((tmp / "c.json").read_text())
                kinds = {i["kind"] for i in compat.get("issues", [])}
                self.assertIn("keyword_arguments", kinds, (target, compat))
                self.assertIn("p42_unresolved_impl", (tmp / ("kw." + target)).read_text())


if __name__ == "__main__":
    unittest.main()
