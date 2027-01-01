"""Node specification 1.6 (dev21): BLOCK and LEAVE, unions, the python3-only
nodes, decorators, and the refusals that were missing.

Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 23 Dec 2026.

The lowering across targets is proved by tests/plan42_conformance.rex (cases
v16_*) and by tests/test_plan42_c_frontend.py (c_v16.c against the compiled
program, c_missing_header.c).
"""
import json
import shutil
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


def R(name, params, body, **extra):
    return {"op": "routine", "name": name, "params": params, "body": body, **extra}


def spec_of(*body, extra=(), label="1.6"):
    return {"spec": label, "module": "T", "nodes": list(extra) + [R("main", [], list(body))]}


def lower(spec, target="python3"):
    return plan42c.backend_for(target, plan42c.Plan42Program(spec)).compile()


def run_main(*body, extra=()):
    ns = {"__name__": "lowered"}
    exec(compile(lower(spec_of(*body, extra=extra)), "lowered", "exec"), ns)
    return ns["main"]()


def BLK(name, *body):
    return {"op": "block", "name": name, "body": list(body)}


def LV(name):
    return {"op": "leave", "name": name}


def INC(name, n):
    return {"op": "assign", "target": name, "value": {"op": "add", "left": name, "right": L(n)}}


def IF(cond, *body):
    return {"op": "if", "cond": cond, "body": list(body)}


def EQ(a, b):
    return {"op": "eq", "left": a, "right": b}


class Labels(unittest.TestCase):
    def test_a_1_6_node_under_an_older_label_is_invalid(self):
        cases = (
            BLK("a", LV("a")),
            {"op": "expr", "expr": {"op": "yield_from", "expr": "x"}},
            {"op": "import_from", "module": "m", "names": ["*"]},
        )
        for body in cases:
            rep = plan42c.validate_vocabulary(spec_of(body, label="1.5"))
            self.assertFalse(rep["valid"], body["op"])
            self.assertEqual(rep["label_problems"][0]["needs_spec"], "1.6")
            self.assertTrue(plan42c.validate_vocabulary(spec_of(body, label="1.6"))["valid"], body["op"])
        # yield, await and walrus were lowered before 1.6: an older label is not a problem
        for op in ("await", "yield"):
            rep = plan42c.validate_vocabulary(spec_of({"op": "expr", "expr": {"op": op, "expr": "x"}}, label="1.2"))
            self.assertEqual(rep["label_problems"], [], op)
        for extra in (R("f", [], [], decorators=["d"]), R("f", [], [], flags=["async"]),
                      {"op": "struct", "name": "U", "union": True, "fields": [{"name": "n", "type": "int"}]}):
            rep = plan42c.validate_vocabulary(spec_of(extra=[extra], label="1.5"))
            self.assertEqual([p["needs_spec"] for p in rep["label_problems"]], ["1.6"], extra["op"])

    def test_front_end_label(self):
        self.assertEqual(v14.label_for([BLK("a")], "1.2"), "1.6")
        self.assertEqual(v14.label_for([{"op": "do_while", "cond": L(False), "body": []}], "1.2"), "1.5")
        # dev25: at least this release's specification, and both modules agree
        self.assertGreaterEqual(v14.spec_number(plan42c.PLAN42_SPEC_VERSION), (1, 6))
        self.assertEqual(plan42c.PLAN42_SPEC_VERSION, v14.SPEC_VERSION)

    def test_a_leave_outside_its_block_is_a_field_problem(self):
        rep = plan42c.validate_vocabulary(spec_of(BLK("a", LV("b"))))
        self.assertFalse(rep["valid"])
        self.assertEqual(rep["field_problems"][0]["problem"], "no enclosing block named b")
        # a block does not reach into a routine declared inside it
        rep = plan42c.validate_vocabulary(spec_of(BLK("a", R("inner", [], [LV("a")]))))
        self.assertEqual(len(rep["field_problems"]), 1)
        self.assertTrue(plan42c.validate_vocabulary(spec_of(BLK("a", BLK("b", LV("a")))))["valid"])


class BlockOnPython(unittest.TestCase):
    def test_a_simple_block_is_a_loop_that_runs_once(self):
        spec = spec_of({"op": "declare", "name": "t", "value": L(0)}, BLK("a", INC("t", 1), LV("a"), INC("t", 100)), {"op": "return", "expr": "t"})
        text = lower(spec)
        self.assertTrue("for _p42_once in (0,):" in text)
        self.assertFalse("_P42Leave(" in text)
        self.assertEqual(run_main(*spec["nodes"][0]["body"]), 1)

    def test_a_leave_inside_a_loop_raises_to_its_block(self):
        body = [{"op": "declare", "name": "t", "value": L(0)},
                BLK("a", {"op": "for_range", "var": "i", "from": L(0), "to": L(9), "body": [IF(EQ("i", L(3)), LV("a")), INC("t", 1)]}, INC("t", 100)),
                {"op": "return", "expr": "t"}]
        text = lower(spec_of(*body))
        self.assertTrue('raise _P42Leave("a")' in text)
        self.assertTrue("class _P42Leave(BaseException)" in text)
        self.assertEqual(run_main(*body), 3)

    def test_break_and_continue_pass_through_a_block(self):
        body = [{"op": "declare", "name": "t", "value": L(0)},
                {"op": "for_range", "var": "i", "from": L(0), "to": L(6), "body": [
                    BLK("s", IF(EQ("i", L(1)), {"op": "continue"}), IF(EQ("i", L(4)), {"op": "break"}), IF(EQ("i", L(2)), LV("s")), INC("t", 10)),
                    INC("t", 1)]},
                {"op": "return", "expr": "t"}]
        self.assertFalse("for _p42_once" in lower(spec_of(*body)))     # break would leave the wrong loop
        self.assertEqual(run_main(*body), 23)

    def test_the_nearest_block_of_a_name_ends(self):
        body = [{"op": "declare", "name": "t", "value": L(0)}, BLK("r", BLK("r", LV("r"), INC("t", 100)), INC("t", 1)), {"op": "return", "expr": "t"}]
        self.assertEqual(run_main(*body), 1)


class BlockOnRexx(unittest.TestCase):
    BODY = [BLK("a", {"op": "output", "expr": L("in")}, LV("a"), {"op": "output", "expr": L("no")})]
    THROUGH = [{"op": "for_range", "var": "i", "from": L(0), "to": L(2), "body": [BLK("s", IF(EQ("i", L(0)), {"op": "continue"}))]}]

    def test_oorexx_writes_a_labelled_group(self):
        text = lower(spec_of(*self.BODY), "oorexx")
        self.assertTrue("do label p42_blk_a" in text)
        self.assertTrue("leave p42_blk_a" in text)
        self.assertTrue("do label p42_blk_s" in lower(spec_of(*self.THROUGH), "oorexx"))

    def test_classic_rexx_writes_a_loop_that_runs_once(self):
        text = lower(spec_of(*self.BODY), "classicrexx")
        self.assertTrue("do p42_blk_a = 1 to 1" in text)
        self.assertTrue("leave p42_blk_a" in text)

    def test_classic_rexx_refuses_a_break_or_continue_through_a_block(self):
        spec = spec_of(*self.THROUGH)
        self.assertTrue("a break or continue passes through it" in lower(spec, "classicrexx"))
        program = plan42c.Plan42Program(spec)
        self.assertEqual(plan42c.target_compatibility(program, "classicrexx")["status"], "runtime_unresolved")
        self.assertEqual(plan42c.target_compatibility(program, "oorexx")["status"], "native")
        self.assertEqual(plan42c.target_compatibility(program, "python3")["status"], "native")


class Unions(unittest.TestCase):
    PAIR = {"op": "struct", "name": "Pair", "fields": [{"name": "a", "type": "int"}, {"name": "b", "type": "int"}]}
    VALUE = {"op": "struct", "name": "Value", "union": True,
             "fields": [{"name": "pair", "type": "Pair"}, {"name": "n", "type": "int"}]}

    def at(self, obj, name):
        return {"op": "attribute", "obj": obj, "name": name}

    def test_a_read_of_another_member_raises(self):
        body = [{"op": "declare", "name": "v", "value": {"op": "new", "class": "Value", "args": []}},
                {"op": "assign", "target": self.at("v", "n"), "value": L(5)},
                {"op": "return", "expr": self.at(self.at("v", "pair"), "a")}]
        with self.assertRaises(TypeError) as caught:
            run_main(*body, extra=[self.PAIR, self.VALUE])
        self.assertTrue("member pair read while n is the live member" in str(caught.exception))

    def test_zero_filled_until_stored_and_copied_with_its_live_member(self):
        body = [{"op": "declare", "name": "v", "value": {"op": "new", "class": "Value", "args": []}},
                {"op": "declare", "name": "zero", "value": self.at(self.at("v", "pair"), "b")},
                {"op": "assign", "target": self.at(self.at("v", "pair"), "a"), "value": L(4)},
                {"op": "declare", "name": "w", "value": {"op": "copy", "expr": "v"}},
                {"op": "assign", "target": self.at(self.at("v", "pair"), "a"), "value": L(9)},
                {"op": "return", "expr": {"op": "list", "items": ["zero", self.at(self.at("w", "pair"), "a"), self.at(self.at("v", "pair"), "a")]}}]
        self.assertEqual(run_main(*body, extra=[self.PAIR, self.VALUE]), [0, 4, 9])

    @unittest.skipUnless(shutil.which("rexx"), "no rexx")
    def test_oorexx_refuses_the_same_read(self):
        body = [{"op": "declare", "name": "v", "value": {"op": "new", "class": "Value", "args": []}},
                {"op": "assign", "target": self.at("v", "n"), "value": L(5)},
                {"op": "output", "expr": self.at("v", "n")},
                {"op": "output", "expr": self.at(self.at("v", "pair"), "a")},
                {"op": "output", "expr": L("not reached")}]
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "u.rex"
            path.write_text(lower(spec_of(*body, extra=[self.PAIR, self.VALUE]), "oorexx"))
            r = subprocess.run(["rexx", str(path)], capture_output=True, text=True, timeout=60)
        self.assertNotEqual(r.returncode, 0)
        self.assertEqual(r.stdout.splitlines()[0], "5")
        self.assertFalse("not reached" in r.stdout)
        self.assertTrue("PAIR read while N is the live member" in r.stdout + r.stderr)

    def test_other_targets_have_no_form(self):
        program = plan42c.Plan42Program(spec_of(extra=[self.PAIR, self.VALUE]))
        for t in ("classicrexx", "bash", "c"):
            self.assertFalse(plan42c.target_compatibility(program, t)["deliverable"], t)


class PythonOnly(unittest.TestCase):
    DECORATED = R("inc", ["x"], [{"op": "return", "expr": {"op": "add", "left": "x", "right": L(1)}}], decorators=["twice"])
    TWICE = R("twice", ["fn"], [R("inner", ["x"], [{"op": "return", "expr": {"op": "call", "routine": "fn", "args": [{"op": "call", "routine": "fn", "args": ["x"]}]}}]),
                                {"op": "return", "expr": "inner"}])

    def test_decorators_are_written(self):
        got = run_main({"op": "return", "expr": {"op": "call", "routine": "inc", "args": [L(1)]}}, extra=[self.TWICE, self.DECORATED])
        self.assertEqual(got, 3)                         # before dev21 the decorator was dropped: 2

    def test_a_static_method_takes_no_self(self):
        cls = {"op": "class", "name": "Box", "methods": [
            {"op": "method", "name": "make", "params": ["v"], "decorators": ["staticmethod"], "body": [{"op": "return", "expr": {"op": "mul", "left": "v", "right": L(2)}}]},
            {"op": "method", "name": "size", "params": ["self"], "decorators": ["property"], "body": [{"op": "return", "expr": L(7)}]}]}
        text = lower(spec_of(extra=[cls]))
        self.assertTrue("def make(v):" in text)
        self.assertTrue("@staticmethod" in text and "@property" in text)

    def test_every_base_and_class_keyword_is_written(self):
        cls = {"op": "class", "name": "A", "parents": ["B", "abc.ABC"], "methods": [], "decorators": ["final"],
               "python": {"keywords": {"metaclass": "Meta"}}}
        text = lower(spec_of(extra=[cls]))
        self.assertTrue("class A(B, abc.ABC, metaclass=Meta):" in text)
        self.assertTrue("@final" in text)
        orx = lower(spec_of(extra=[cls]), "oorexx")
        for why in ("decorators have no ooRexx form", "2 parent classes", "class keywords (metaclass)"):
            self.assertTrue(why in orx, why)

    def test_async_routine_and_await(self):
        spec = spec_of(extra=[R("double", ["x"], [{"op": "return", "expr": {"op": "mul", "left": "x", "right": L(2)}}], flags=["async"]),
                              R("run", [], [{"op": "return", "expr": {"op": "await", "expr": {"op": "call", "routine": "double", "args": [L(4)]}}}], flags=["async"])])
        text = lower(spec)
        self.assertTrue("async def double(x):" in text and "(await double(4))" in text)
        ns = {}
        exec(compile(text, "lowered", "exec"), ns)
        import asyncio
        self.assertEqual(asyncio.run(ns["run"]()), 8)

    def test_yield_format_value_walrus_and_import_from(self):
        gen = R("count", [], [{"op": "expr", "expr": {"op": "yield", "expr": L(1)}},
                              {"op": "declare", "name": "got", "value": {"op": "yield"}},
                              {"op": "expr", "expr": {"op": "yield_from", "expr": {"op": "list", "items": ["got", L(3)]}}}])
        got = run_main(
            {"op": "import_from", "module": "os", "level": 0, "names": [{"name": "path", "as": "p"}, {"name": "sep"}]},
            {"op": "declare", "name": "g", "value": {"op": "call", "routine": "count", "args": []}},
            {"op": "declare", "name": "a", "value": {"op": "call", "routine": "next", "args": ["g"]}},
            {"op": "expr", "expr": {"op": "call", "routine": "next", "args": ["g"]}},
            {"op": "declare", "name": "b", "value": {"op": "method", "obj": "g", "name": "send", "args": [L(2)]}},
            {"op": "return", "expr": {"op": "list", "items": [
                "a", "b", {"op": "call", "routine": "next", "args": ["g"]},
                {"op": "format_value", "expr": L(3.14159), "spec": L(".2f")},
                {"op": "format_value", "expr": L("x"), "conv": "r"},
                {"op": "format_value", "expr": L("x"), "conv": "r", "spec": L(">5")},
                {"op": "walrus", "name": "k", "expr": L(6)}, "k",
                {"op": "method", "obj": "p", "name": "basename", "args": [L("a/b")]}]}},
            extra=[gen])
        self.assertEqual(got, [1, 2, 3, "3.14", "'x'", "  'x'", 6, 6, "b"])

    def test_other_targets_refuse(self):
        spec = spec_of({"op": "output", "expr": {"op": "format_value", "expr": L(1), "spec": L("03d")}},
                       {"op": "import_from", "module": "m", "names": ["*"]}, extra=[self.TWICE, self.DECORATED])
        program = plan42c.Plan42Program(spec)
        self.assertEqual(plan42c.target_compatibility(program, "python3")["status"], "native")
        for t in ("oorexx", "classicrexx", "bash", "c"):
            res = plan42c.target_compatibility(program, t)
            self.assertEqual(res["status"], "runtime_unresolved", t)
            self.assertFalse(res["deliverable"], t)
        orx = lower(spec, "oorexx")
        for why in ("format_value has no ooRexx form", "import_from has no ooRexx form", "routine inc: decorators have no ooRexx form"):
            self.assertTrue(why in orx, why)

    def test_the_python_fixture_round_trips(self):
        fixture = ROOT / "tests" / "frontend" / "py_v16.py"
        want = subprocess.run([sys.executable, str(fixture)], capture_output=True, text=True, timeout=60)
        self.assertEqual(want.returncode, 0, want.stderr[-300:])
        with tempfile.TemporaryDirectory() as tmp:
            spec_path = Path(tmp) / "py_v16.json"
            r = subprocess.run([sys.executable, "-I", str(PY2P), str(fixture), "-o", str(spec_path)], capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 0, r.stderr[-300:])
            spec = json.loads(spec_path.read_text())
            # dev22: its annotated assignments carry the 1.7 field annotation
            self.assertEqual(spec["spec"], "1.7")
            self.assertEqual([n.get("abstract") for n in spec["nodes"] if n.get("op") == "impl"], [])
            text = json.dumps(spec)
            for op in ("yield", "yield_from", "await", "format_value", "walrus", "import_from"):
                self.assertTrue('"op": "%s"' % op in text, op)
            self.assertTrue('"decorators"' in text)
            lowered = Path(tmp) / "py_v16_lowered.py"
            subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", "python3", "-o", str(lowered)],
                           capture_output=True, timeout=60, check=True)
            got = subprocess.run([sys.executable, str(lowered)], capture_output=True, text=True, timeout=60)
        self.assertEqual(got.stdout, want.stdout)
        self.assertEqual(len(want.stdout.splitlines()), 6)


class RoutinesATargetCannotCarry(unittest.TestCase):
    """Before dev21 Classic Rexx, C and Bash wrote a routine with a
    parameter that takes the rest of the arguments as if it took one."""
    VARIADIC = R("total", ["first", "rest"], [{"op": "return", "expr": "first"}], param_kinds={"rest": "vararg"})

    def test_each_target_refuses_in_the_routine(self):
        spec = spec_of(extra=[self.VARIADIC], label="1.5")
        self.assertTrue('call p42_unresolved_impl "variadic parameter: rest"' in lower(spec, "classicrexx"))
        self.assertTrue("variadic parameter: rest" in lower(spec, "oorexx"))
        c = lower(spec, "c")
        start = c.index("static void total(")
        body = c[c.index("{", start):c.index("}", start)]
        self.assertEqual(body.strip("{ \n"), 'p42_unresolved("variadic parameter: rest");')      # and nothing else
        self.assertTrue("p42_unresolved 'variadic parameter: rest'" in lower(spec, "bash"))
        self.assertFalse("p42_unresolved" in lower(spec, "python3").replace("_p42_unresolved", ""))


class CBackendTypes(unittest.TestCase):
    """The C backend wrote C that newer compilers reject (and older ones
    compiled into a program that passed a number to fputs)."""

    def test_a_whole_number_in_a_concat_is_printed_as_a_number(self):
        spec = spec_of({"op": "for_range", "var": "i", "from": L(0), "to": L(2), "body": [
            {"op": "output", "expr": {"op": "concat", "left": L("i="), "right": {"op": "cast", "expr": "i", "to": "str"}}}]}, label="1.2")
        c = lower(spec, "c")
        self.assertTrue('printf("%ld", i);' in c)
        self.assertFalse("fputs(i, stdout)" in c)

    def test_a_parameter_used_as_a_number_is_a_number(self):
        spec = spec_of(extra=[R("grade", ["score"], [{"op": "if", "cond": {"op": "gte", "left": "score", "right": L(90)}, "body": [{"op": "output", "expr": L("A")}]}])], label="1.2")
        self.assertTrue("static void grade(long score)" in lower(spec, "c"))

    def test_nothing_is_written_after_a_refusal_in_the_same_block(self):
        spec = spec_of({"op": "unpack", "targets": ["a", "b"], "value": {"op": "list", "items": [L(1), L(2)]}},
                       {"op": "output", "expr": {"op": "add", "left": "a", "right": "b"}}, label="1.4")
        c = lower(spec, "c")
        self.assertTrue("not reached: 1 more statement(s) of this block are not written" in c)
        self.assertFalse("p42_checked_add(a, b)" in c)

    def test_for_each_over_a_variable_of_unknown_type_is_refused(self):
        # .len and .data were written on a const char *
        spec = spec_of(extra=[R("show", ["items"], [{"op": "for_each", "var": "x", "in": {"op": "var", "name": "items"}, "body": [{"op": "output", "expr": "x"}]}])], label="1.2")
        c = lower(spec, "c")
        self.assertTrue("for_each over a variable this backend does not know to be a list" in c)
        self.assertFalse("items.len" in c)

    @unittest.skipUnless(shutil.which("gcc"), "no gcc")
    def test_every_conformance_case_compiles_under_the_rules_of_a_newer_compiler(self):
        cases = json.loads((ROOT / "tests" / "conformance" / "cases.json").read_text())["cases"]
        strict = ["-Werror=implicit-function-declaration", "-Werror=int-conversion", "-Werror=incompatible-pointer-types", "-Werror=implicit-int"]
        with tempfile.TemporaryDirectory() as tmp:
            for case in cases:
                out = Path(tmp) / (case["id"] + ".c")
                out.write_text(lower(json.loads((ROOT / case["spec"]).read_text()), "c"))
                r = subprocess.run(["gcc", "-std=c11", *strict, "-fsyntax-only", str(out)], capture_output=True, text=True, timeout=60)
                self.assertEqual(r.returncode, 0, case["id"] + ": " + r.stderr[-300:])


if __name__ == "__main__":
    unittest.main()
