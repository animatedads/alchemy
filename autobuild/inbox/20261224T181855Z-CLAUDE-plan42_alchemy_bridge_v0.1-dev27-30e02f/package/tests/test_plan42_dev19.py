"""Node specification 1.4 (dev19): validation, library status, compatibility
and the fail-closed behaviour of the lowered pointer model.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 22 Dec 2026.

The lowering itself is proved by tests/plan42_conformance.rex (cases v14_*),
by tests/test_plan42_frontend_roundtrip.py (Python fixture) and by
tests/test_plan42_c_frontend.py (C fixture against the compiled program).
"""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
P42C = ROOT / "tools" / "plan42c.py"
CASES = ROOT / "tests" / "conformance" / "v14"
sys.path.insert(0, str(ROOT / "tools"))
import plan42c  # noqa: E402
import plan42_v14 as v14  # noqa: E402


def L(v):
    return {"op": "literal", "value": v}


def spec_of(*body, extra=()):
    return {"spec": "1.4", "module": "T", "nodes": list(extra) + [{"op": "routine", "name": "main", "params": [], "body": list(body)}]}


def run_cli(spec, *args):
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "s.json"
        path.write_text(json.dumps(spec), encoding="utf-8")
        return subprocess.run([sys.executable, str(P42C), str(path), *args], capture_output=True, text=True, timeout=60)


def lower_python(spec):
    program = plan42c.Plan42Program(spec, source_path=None) if "source_path" in plan42c.Plan42Program.__init__.__code__.co_varnames else plan42c.Plan42Program(spec)
    return plan42c.backend_for("python3", program).compile()


class Validate(unittest.TestCase):
    def report(self, spec):
        return plan42c.validate_vocabulary(spec)

    def test_the_four_conformance_specs_are_valid(self):
        for f in sorted(CASES.glob("*.plan42.json")):
            rep = self.report(json.loads(f.read_text()))
            self.assertTrue(rep["valid"], (f.name, rep))
            self.assertEqual(rep["schema"], "plan42.validate/4")
            self.assertEqual(rep["spec_version"], v14.SPEC_VERSION)    # the validator's own version
            self.assertEqual(rep["label_problems"], [])

    def test_missing_wrong_and_unknown_fields_are_reported(self):
        spec = spec_of(
            {"op": "output", "expr": {"op": "deref"}},                                       # ptr missing
            {"op": "output", "expr": {"op": "wrap", "expr": L(1), "width": 12}},              # not 8/16/32/64
            {"op": "output", "expr": {"op": "bit_and", "left": L(1), "right": L(2), "bits": 8}},   # no such field
            {"op": "unpack", "targets": [], "value": L(1)},                                   # nothing to unpack into
            {"op": "output", "expr": {"op": "addr_of", "target": L(5)}},                      # not a place
        )
        rep = self.report(spec)
        self.assertFalse(rep["valid"])
        got = {(p["op"], p["field"]) for p in rep["field_problems"]}
        self.assertEqual(got, {("deref", "ptr"), ("wrap", "width"), ("bit_and", "bits"), ("unpack", "targets"), ("addr_of", "target")})
        self.assertEqual(run_cli(spec, "--validate").returncode, 4)

    def test_library_leaf_and_argument_count_are_checked(self):
        spec = spec_of(
            {"op": "output", "expr": {"op": "impl_use", "name": "preferred.string.frobnicate", "args": [L("a")]}},
            {"op": "output", "expr": {"op": "impl_use", "name": "preferred.string.lower", "args": [L("a"), L("b")]}},
        )
        rep = self.report(spec)
        self.assertFalse(rep["valid"])
        self.assertEqual([c["name"] for c in rep["unknown_capabilities"]], ["preferred.string.frobnicate"])
        self.assertEqual([(p["op"], p["field"]) for p in rep["field_problems"]], [("impl_use", "args")])

    def test_a_1_2_spec_is_still_read(self):
        spec = {"spec": "1.2", "module": "Old", "nodes": [{"op": "routine", "name": "main", "params": [], "body": [{"op": "output", "expr": L("ok")}]}]}
        ns = {"__name__": "lowered"}
        exec(compile(lower_python(spec), "old", "exec"), ns)


class LibraryStatus(unittest.TestCase):
    def test_per_leaf_status(self):
        st = plan42c.preferred_capability_status
        self.assertEqual(st("preferred.string.lower", "python3"), "native")
        self.assertEqual(st("preferred.string.lower", "oorexx"), "runtime_helper")
        self.assertEqual(st("preferred.string.lower", "classicrexx"), "refused")
        self.assertEqual(st("preferred.list.append", "bash"), "refused")
        # dev18 reported native for any leaf under these two prefixes
        for target in ("python3", "oorexx", "classicrexx", "bash", "c", "rust"):
            self.assertEqual(st("preferred.string.frobnicate", target), "unknown")
            self.assertEqual(st("preferred.math.frobnicate", target), "unknown")
        # the one leaf the JSON registry defined before 1.4 keeps its record
        self.assertEqual(st("preferred.string.normalise_unicode", "python3"), "native")
        # other families are untouched
        self.assertEqual(st("preferred.json.parse", "python3"), "native")

    def test_every_library_function_has_both_implementations(self):
        for name, lib in v14.LIBRARY.items():
            self.assertTrue(callable(lib["py"]), name)
            self.assertTrue(lib["orx"] == "p42_repr" or lib["orx"] in v14.ORX_LIB, name)
            self.assertLessEqual(lib["min"], lib["max"], name)
        for method, fams in v14.LIB_METHODS.items():
            for fam, libname in fams.items():
                self.assertIn(libname, v14.LIBRARY)
                self.assertIn(fam, "SLD")


class SpecificationText(unittest.TestCase):
    def test_every_library_function_and_node_is_in_the_specification(self):
        text = (ROOT / "spec" / "PLAN42_NODE_SPECIFICATION.md").read_text(encoding="utf-8")
        missing = [name for name in v14.LIBRARY if "| " + name + " |" not in text]
        self.assertEqual(missing, [])
        section8 = text[text.index("## 8. VERSION 1.4 ADDITIONS"):]      # sections 8 and 9
        missing_ops = [op for op in sorted(v14.ALL_OPS) if op not in section8]
        self.assertEqual(missing_ops, [])
        self.assertTrue(text.startswith("# Plan42 Node Specification"))
        self.assertTrue("Version: " + v14.SPEC_VERSION in text)
        self.assertEqual(plan42c.PLAN42_SPEC_VERSION, v14.SPEC_VERSION)


class Compatibility(unittest.TestCase):
    def statuses(self, spec):
        program = plan42c.Plan42Program(spec)
        return {t: plan42c.target_compatibility(program, t) for t in ("python3", "oorexx", "classicrexx", "bash", "c")}

    def test_pointer_case_by_target(self):
        res = self.statuses(json.loads((CASES / "v14_pointers.plan42.json").read_text()))
        self.assertEqual(res["python3"]["status"], "native", res["python3"]["issues"])
        self.assertEqual(res["oorexx"]["status"], "native", res["oorexx"]["issues"])
        # sizeof is carried with the lift ABI's value and says so
        self.assertEqual(res["python3"]["by_kind"].get("abi_dependent"), 1)
        for t in ("classicrexx", "bash", "c"):
            self.assertEqual(res[t]["status"], "runtime_unresolved", t)
            self.assertFalse(res[t]["deliverable"], t)

    def test_bits_case_by_target(self):
        res = self.statuses(json.loads((CASES / "v14_bits.plan42.json").read_text()))
        for t in ("python3", "oorexx", "classicrexx"):
            self.assertEqual(res[t]["status"], "native", (t, res[t]["issues"]))
        for t in ("bash", "c"):
            self.assertEqual(res[t]["status"], "runtime_unresolved", t)

    def test_oorexx_refuses_an_instance_test_it_cannot_answer(self):
        spec = spec_of({"op": "output", "expr": {"op": "is_instance", "obj": L(5), "class": "int"}})
        res = self.statuses(spec)
        self.assertEqual(res["python3"]["status"], "native")
        self.assertEqual(res["oorexx"]["status"], "runtime_unresolved")
        program = plan42c.Plan42Program(spec)
        self.assertTrue("p42_unresolved_impl(" in plan42c.backend_for("oorexx", program).compile().split("::routine")[0])

    def test_sizeof_without_a_size_is_refused(self):
        spec = spec_of({"op": "output", "expr": {"op": "sizeof", "type": "struct opaque"}})
        res = self.statuses(spec)
        self.assertEqual(res["python3"]["status"], "runtime_unresolved")


class LoweredPython(unittest.TestCase):
    def run_main(self, *body, extra=()):
        ns = {"__name__": "lowered"}
        exec(compile(lower_python(spec_of(*body, extra=extra)), "lowered", "exec"), ns)
        return ns["main"]()

    def test_pointer_faults_are_loud(self):
        nil = {"op": "nil"}
        with self.assertRaises(ValueError):
            self.run_main({"op": "return", "expr": {"op": "deref", "ptr": nil}})
        with self.assertRaises(TypeError):
            self.run_main({"op": "return", "expr": {"op": "deref", "ptr": L("text")}})
        past = {"op": "ptr_offset", "ptr": {"op": "addr_of", "target": {"op": "index", "obj": "xs", "index": L(0)}}, "offset": L(2)}
        with self.assertRaises(IndexError):
            self.run_main({"op": "declare", "name": "xs", "value": {"op": "list", "items": [L(1), L(2)]}},
                          {"op": "return", "expr": {"op": "deref", "ptr": past}})
        with self.assertRaises(TypeError):
            self.run_main({"op": "declare", "name": "x", "value": L(1)},
                          {"op": "return", "expr": {"op": "ptr_offset", "ptr": {"op": "addr_of", "target": "x"}, "offset": L(1)}})

    def test_one_past_the_end_may_be_formed_and_compared(self):
        first = {"op": "addr_of", "target": {"op": "index", "obj": "xs", "index": L(0)}}
        got = self.run_main({"op": "declare", "name": "xs", "value": {"op": "list", "items": [L(1), L(2)]}},
                            {"op": "return", "expr": {"op": "ptr_diff", "left": {"op": "ptr_offset", "ptr": first, "offset": L(2)}, "right": first}})
        self.assertEqual(got, 2)

    def test_address_of_a_module_level_variable(self):
        extra = [{"op": "declare", "name": "counter", "value": L(10)},
                 {"op": "routine", "name": "bump", "params": ["p"], "body": [
                     {"op": "assign", "target": {"op": "deref", "ptr": "p"}, "value": {"op": "add", "left": {"op": "deref", "ptr": "p"}, "right": L(5)}}]}]
        got = self.run_main({"op": "expr", "expr": {"op": "call", "routine": "bump", "args": [{"op": "addr_of", "target": "counter"}]}},
                            {"op": "return", "expr": "counter"}, extra=extra)
        self.assertEqual(got, 15)

    def test_bits_and_c_integer_arithmetic(self):
        def val(e):
            return self.run_main({"op": "return", "expr": e})
        self.assertEqual(val({"op": "wrap", "expr": L(-1), "width": 8, "signed": False}), 255)
        self.assertEqual(val({"op": "wrap", "expr": L(128), "width": 8, "signed": True}), -128)
        self.assertEqual(val({"op": "trunc_div", "left": L(-7), "right": L(2)}), -3)
        self.assertEqual(val({"op": "trunc_mod", "left": L(-7), "right": L(2)}), -1)
        self.assertEqual(val({"op": "shl", "left": L(1), "right": L(31), "width": 32, "signed": True}), -2147483648)
        with self.assertRaises(ZeroDivisionError):
            val({"op": "trunc_div", "left": L(1), "right": L(0)})
        with self.assertRaises(ValueError):
            val({"op": "shl", "left": L(1), "right": L(-1)})

    def test_runtime_is_emitted_only_when_needed(self):
        plain = lower_python(spec_of({"op": "output", "expr": L("x")}))
        self.assertFalse("_P42Ptr" in plain)
        self.assertFalse("_p42_wrap" in plain)
        self.assertTrue("_p42_wrap" in lower_python(spec_of({"op": "output", "expr": {"op": "wrap", "expr": L(1), "width": 8}})))


class OORexxText(unittest.TestCase):
    def lower(self, spec):
        return plan42c.backend_for("oorexx", plan42c.Plan42Program(spec)).compile()

    def test_whole_numbers_are_exact_to_30_digits(self):
        self.assertTrue("::options digits 30" in self.lower(spec_of({"op": "output", "expr": L(1)})))
        classic = plan42c.backend_for("classicrexx", plan42c.Plan42Program(spec_of({"op": "output", "expr": L(1)}))).compile()
        self.assertTrue("numeric digits 30" in classic)

    def test_dotted_assignment_is_a_message_not_a_local_variable(self):
        spec = {"spec": "1.4", "module": "T", "nodes": [{"op": "class", "name": "C", "parents": [], "methods": [
            {"op": "method", "name": "__init__", "params": ["self", "name"], "body": [{"op": "assign", "target": "self.name", "value": "name"}]}]}]}
        text = self.lower(spec)
        self.assertTrue("self~name = name" in text)
        self.assertFalse("self_name" in text)

    def test_library_method_goes_through_the_dispatcher(self):
        spec = spec_of({"op": "expr", "expr": {"op": "method", "obj": "xs", "name": "remove", "args": [L(1)]}},
                       {"op": "output", "expr": {"op": "method", "obj": "d", "name": "items", "args": []}})
        text = self.lower(spec)
        # Array~remove takes an index and Directory~items is a count: a
        # direct message would be silently wrong
        self.assertTrue('__p42_discard = p42_send(xs, "remove", .array~of(1))' in text)
        self.assertTrue('p42_send(d, "items", .array~new)' in text)
        self.assertTrue("::routine p42_send" in text)

    def test_isolated_mode_import(self):
        r = subprocess.run([sys.executable, "-I", str(P42C), str(CASES / "v14_bits.plan42.json"), "--validate"],
                           capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)


if __name__ == "__main__":
    unittest.main()
