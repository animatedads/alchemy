"""Builds the Plan42 1.4 conformance specs in this directory.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 22 Dec 2026 (dev19).
Usage: python3 tests/conformance/v14/build_cases.py tests/conformance/v14
The expected lines in tests/conformance/cases.json were checked by hand
against section 8 of the node specification."""
import json, sys
from pathlib import Path
out = Path(sys.argv[1])
def L(v): return {"op": "literal", "value": v}
def V(n): return {"op": "var", "name": n}
def B(op, l, r, **kw): return {"op": op, "left": l, "right": r, **kw}
def O(e): return {"op": "output", "expr": e}
def D(n, v): return {"op": "declare", "name": n, "value": v}
def A(t, v): return {"op": "assign", "target": t, "value": v}
def C(r, *a): return {"op": "call", "routine": r, "args": list(a)}
def X(e): return {"op": "expr", "expr": e}
def R(name, params, body): return {"op": "routine", "name": name, "params": params, "body": body}
def RET(e): return {"op": "return", "expr": e}
def IF(c, body, else_body=None):
    n = {"op": "if", "cond": c, "body": body}
    if else_body: n["else_body"] = else_body
    return n
def F(t, **a): return {"op": "format", "template": t, "args": a}
def LIB(n, *a): return {"op": "impl_use", "name": "preferred." + n, "args": list(a)}
def M(o, n, *a): return {"op": "method", "obj": o, "name": n, "args": list(a)}
def AT(o, n): return {"op": "attribute", "obj": o, "name": n}
def IX(o, i): return {"op": "index", "obj": o, "index": i}
def LIST(*items): return {"op": "list", "items": list(items)}
def ADDR(t): return {"op": "addr_of", "target": t}
def DEREF(p): return {"op": "deref", "ptr": p}
def OFF(p, n): return {"op": "ptr_offset", "ptr": p, "offset": n}
def S(e): return {"op": "cast", "expr": e, "to": "str"}
def save(name, nodes, desc):
    (out / (name + ".plan42.json")).write_text(json.dumps({"spec": "1.4", "module": name, "description": desc, "nodes": nodes}, indent=1) + "\n")

# ---- bits and C integer arithmetic (python3, ooRexx, Classic Rexx)
u8 = {"width": 8, "signed": False}
save("v14_bits", [R("main", [], [
    O(B("bit_and", L(12), L(10))), O(B("bit_or", L(12), L(10))), O(B("bit_xor", L(12), L(10))),
    O({"op": "bit_not", "value": L(5)}),
    O(B("shl", L(1), L(40))), O(B("shr", L(-17), L(2))), O(B("bit_and", L(-6), L(255))),
    O({"op": "bit_not", "value": L(0), **u8}),
    O(B("shl", L(200), L(1), **u8)), O(B("shl", L(100), L(1), width=8, signed=True)),
    O({"op": "wrap", "expr": B("add", L(4294967295), L(1)), "width": 32, "signed": False}),
    O({"op": "wrap", "expr": B("sub", L(0), L(1)), "width": 16, "signed": False}),
    O({"op": "wrap", "expr": L(40000), "width": 16, "signed": True}),
    O(B("trunc_div", L(-7), L(2))), O(B("trunc_mod", L(-7), L(2))),
    O(B("trunc_div", L(7), L(-2))), O(B("trunc_mod", L(7), L(-2))),
    O(B("floordiv", L(-7), L(2))), O(B("mod", L(-7), L(2))),
    O(B("add", L(4294967295), L(1))), O(B("mul", L(123456789), L(1000))),
    D("flags", L(15)), A("flags", B("bit_or", V("flags"), B("shl", L(1), L(6)))), O(V("flags")),
    IF(B("neq", B("bit_and", V("flags"), L(64)), L(0)), [O(L("bit 6 set"))], [O(L("bit 6 clear"))]),
])], "Plan42 1.4: bitwise operators (unbounded and fixed width), wrap, C truncating division and remainder, exact whole numbers")

# ---- pointers, records, function values (python3, ooRexx)
save("v14_pointers", [
    {"op": "struct", "name": "Point", "fields": [{"name": "x", "type": "int"}, {"name": "y", "type": "int"}]},
    {"op": "struct", "name": "Box", "fields": [{"name": "corner", "type": "Point"}, {"name": "tags", "type": "int", "count": 2}]},
    R("swap", ["a", "b"], [D("t", DEREF(V("a"))), A(DEREF(V("a")), DEREF(V("b"))), A(DEREF(V("b")), V("t"))]),
    R("bump", ["p"], [A(DEREF(V("p")), B("add", DEREF(V("p")), L(1)))]),
    R("sum_list", ["p", "n"], [
        D("total", L(0)), D("last", OFF(V("p"), V("n"))),
        {"op": "while", "cond": B("lt", V("p"), V("last")), "body": [
            A("total", B("add", V("total"), DEREF(V("p")))), A("p", OFF(V("p"), L(1)))]},
        RET(V("total"))]),
    R("twice", ["n"], [RET(B("mul", V("n"), L(2)))]),
    R("main", [], [
        D("x", L(1)), D("y", L(2)),
        X(C("swap", ADDR(V("x")), ADDR(V("y")))),
        O(F("{a} {b}", a=V("x"), b=V("y"))),
        D("p", ADDR(V("x"))), X(C("bump", V("p"))), X(C("bump", V("p"))), O(V("x")),
        D("nums", LIST(L(10), L(20), L(30), L(40))),
        O(C("sum_list", ADDR(IX(V("nums"), L(0))), L(4))),
        D("q", ADDR(IX(V("nums"), L(1)))), A(DEREF(V("q")), L(21)), O(IX(V("nums"), L(1))),
        D("r", OFF(V("q"), L(2))), O(DEREF(V("r"))), O({"op": "ptr_diff", "left": V("r"), "right": V("q")}),
        IF(B("eq", OFF(V("q"), L(2)), V("r")), [O(L("same place"))], [O(L("different place"))]),
        IF(B("neq", V("p"), {"op": "nil"}), [O(L("p is set"))]),
        D("z", {"op": "nil"}), IF(B("eq", V("z"), {"op": "nil"}), [O(L("z is nil"))]),
        D("a", {"op": "new", "class": "Point", "args": [L(1), L(2)]}),
        D("b", {"op": "copy", "expr": V("a")}),
        A(AT(V("b"), "x"), L(9)),
        O(F("{a} {b}", a=AT(V("a"), "x"), b=AT(V("b"), "x"))),
        D("pa", ADDR(V("a"))), A(AT(DEREF(V("pa")), "y"), L(7)), O(AT(V("a"), "y")),
        D("px", ADDR(AT(V("a"), "x"))),
        A("a", {"op": "copy", "expr": V("b")}),
        O(DEREF(V("px"))),
        D("bx", {"op": "new", "class": "Box", "args": []}),
        A(AT(AT(V("bx"), "corner"), "x"), L(5)),
        A(IX(AT(V("bx"), "tags"), L(1)), L(8)),
        D("bx2", {"op": "copy", "expr": V("bx")}),
        A(AT(AT(V("bx2"), "corner"), "x"), L(6)),
        A(IX(AT(V("bx2"), "tags"), L(1)), L(3)),
        O(F("{a} {b} {c} {d}", a=AT(AT(V("bx"), "corner"), "x"), b=AT(AT(V("bx2"), "corner"), "x"),
            c=IX(AT(V("bx"), "tags"), L(1)), d=IX(AT(V("bx2"), "tags"), L(1)))),
        O({"op": "sizeof", "type": "int", "bytes": 4, "abi": "x86_64-linux-gnu"}),
        D("f", {"op": "func_ref", "name": "twice"}),
        O({"op": "invoke", "callee": V("f"), "args": [L(21)]}),
    ])], "Plan42 1.4: pointers as places (variables, list items, record fields), pointer offset and difference, records with value copy, a routine as a value")

# ---- object operations, unpacking (python3, ooRexx)
def METH(name, params, body): return {"op": "method", "name": name, "params": ["self"] + params, "body": body}
save("v14_objects", [
    {"op": "class", "name": "Animal", "parents": [], "methods": [
        METH("__init__", ["name"], [A("self.name", V("name"))]),
        METH("speak", [], [RET(L("..."))]),
        METH("describe", [], [RET(B("concat", B("concat", V("self.name"), L(" says ")), M(V("self"), "speak")))]),
    ]},
    {"op": "class", "name": "Dog", "parent": "Animal", "parents": ["Animal"], "methods": [
        METH("__init__", ["name", "tricks"], [X({"op": "super_call", "name": "__init__", "args": [V("name")]}), A("self.tricks", V("tricks"))]),
        METH("speak", [], [RET(L("woof"))]),
    ]},
    R("main", [], [
        D("d", {"op": "new", "class": "Dog", "args": [L("Rex"), L(2)]}),
        D("plain", {"op": "new", "class": "Animal", "args": [L("Thing")]}),
        O(M(V("d"), "describe")), O(M(V("plain"), "describe")),
        IF({"op": "is_instance", "obj": V("d"), "class": "Animal"}, [O(L("dog is an animal"))]),
        IF({"op": "is_instance", "obj": V("plain"), "class": "Dog"}, [O(L("animal is a dog"))], [O(L("animal is not a dog"))]),
        IF({"op": "is_instance", "obj": V("plain"), "class": ["Dog", "Animal"]}, [O(L("one of two classes"))]),
        IF({"op": "has_attr", "obj": V("d"), "name": L("tricks")}, [O(L("has tricks"))]),
        IF({"op": "has_attr", "obj": V("d"), "name": L("wings")}, [O(L("has wings"))], [O(L("no wings"))]),
        O({"op": "get_attr", "obj": V("d"), "name": L("name")}),
        O({"op": "get_attr", "obj": V("d"), "name": L("wings"), "default": L("none")}),
        {"op": "set_attr", "obj": V("d"), "name": L("tricks"), "value": L(3)},
        O(AT(V("d"), "tricks")),
        IF(B("is", {"op": "type_of", "expr": V("d")}, V("Dog")), [O(L("type is Dog"))], [O(L("type is not Dog"))]),
        IF(B("is", {"op": "type_of", "expr": V("d")}, V("Animal")), [O(L("type is Animal"))], [O(L("type is not Animal"))]),
        {"op": "unpack", "targets": ["first", "second"], "value": LIST(L(1), L(2))},
        O(B("add", V("first"), V("second"))),
        {"op": "unpack", "targets": ["first", "second"], "value": LIST(V("second"), V("first"))},
        O(F("{a} {b}", a=V("first"), b=V("second"))),
        {"op": "for_each", "vars": ["i", "w"], "in": LIB("list.enumerate", LIST(L("a"), L("b"))), "body": [O(F("{i} {w}", i=V("i"), w=V("w")))]},
        {"op": "for_each", "vars": ["n", "w"], "in": LIB("list.zip", LIST(L(1), L(2), L(3)), LIST(L("one"), L("two"))), "body": [O(F("{n}={w}", n=V("n"), w=V("w")))]},
    ])], "Plan42 1.4: instance test, dynamic attributes, class of a value, call to the parent class's method, unpacking, for_each over several variables")

# ---- library (python3, ooRexx)
save("v14_library", [R("main", [], [
    D("s", L("  Hello, World  ")),
    O(F("[{a}]", a=LIB("string.strip", V("s")))), O(F("[{a}]", a=LIB("string.lstrip", V("s")))), O(F("[{a}]", a=LIB("string.rstrip", V("s")))),
    O(LIB("string.strip", L("xxhixx"), L("x"))),
    O(LIB("string.lower", L("MiXed"))), O(LIB("string.upper", L("MiXed"))), O(LIB("string.capitalize", L("hELLO"))),
    O(LIB("string.split", L("a,b,,c"), L(","))), O(LIB("string.split", L("  two   words \t here "))),
    O(LIB("string.splitlines", L("one\ntwo\r\nthree\n"))),
    O(LIB("string.join", L("-"), LIST(L("a"), L("b"), L("c")))),
    O(LIB("string.replace", L("banana"), L("an"), L("AN"))),
    O(LIB("string.find", L("banana"), L("nan"))), O(LIB("string.find", L("banana"), L("x"))), O(LIB("string.count", L("banana"), L("an"))),
    IF(LIB("string.startswith", L("banana"), L("ban")), [O(L("starts with ban"))]),
    IF(LIB("string.endswith", L("banana"), L("nan")), [O(L("ends with nan"))], [O(L("does not end with nan"))]),
    IF(LIB("string.isdigit", L("2026")), [O(L("digits"))]),
    IF(LIB("string.isalpha", L("abc1")), [O(L("letters"))], [O(L("not only letters"))]),
    O(LIB("string.zfill", L("-42"), L(6))), O(F("[{a}][{b}]", a=LIB("string.ljust", L("ab"), L(4)), b=LIB("string.rjust", L("ab"), L(4), L("."))))
    , O(LIB("string.ord", L("A"))), O(LIB("string.chr", L(97))),
    D("nums", LIST(L(5), L(3), L(10))),
    X(LIB("list.append", V("nums"), L(1))), X(LIB("list.insert", V("nums"), L(1), L(7))), O(V("nums")),
    O(LIB("list.sorted", V("nums"))), X(LIB("list.sort", V("nums"))), O(V("nums")),
    X(LIB("list.reverse", V("nums"))), O(V("nums")),
    O(LIB("list.pop", V("nums"))), O(LIB("list.pop", V("nums"), L(0))), O(V("nums")),
    X(LIB("list.extend", V("nums"), LIST(L(3), L(3)))), X(LIB("list.remove", V("nums"), L(7))), O(V("nums")),
    O(LIB("list.index", V("nums"), L(3))), O(LIB("list.count", V("nums"), L(3))),
    O(F("{a} {b} {c}", a=LIB("list.sum", V("nums")), b=LIB("list.min", V("nums")), c=LIB("list.max", V("nums")))),
    O(LIB("list.sorted", LIST(L("pear"), L("Apple"), L("fig")))),
    O(LIB("list.reversed", LIST(L(1), L(2), L(3)))),
    IF(LIB("list.any", LIST(L(0), L(""), L(4))), [O(L("any true"))]),
    IF(LIB("list.all", LIST(L(1), L(""), L(4))), [O(L("all true"))], [O(L("not all true"))]),
    D("d", {"op": "dict", "entries": [{"key": L("a"), "value": L(1)}, {"key": L("b"), "value": L(2)}]}),
    O(LIB("dict.get", V("d"), L("a"))), O(LIB("dict.get", V("d"), L("zz"), L("none"))),
    O(S(LIB("dict.get", V("d"), L("zz")))),
    O(LIB("dict.setdefault", V("d"), L("c"), L(3))), O(LIB("dict.setdefault", V("d"), L("c"), L(99))),
    O(LIB("list.sorted", LIB("dict.keys", V("d")))), O(LIB("list.sorted", LIB("dict.values", V("d")))),
    O(LIB("dict.pop", V("d"), L("a"))), O(LIB("dict.pop", V("d"), L("a"), L("gone"))),
    X(LIB("dict.update", V("d"), {"op": "dict", "entries": [{"key": L("z"), "value": L(26)}]})),
    D("total", L(0)),
    {"op": "for_each", "vars": ["k", "v"], "in": LIB("dict.items", V("d")), "body": [A("total", B("add", V("total"), V("v")))]},
    O(V("total")),
    O(F("{a} {b} {c}", a=LIB("math.abs", L(-5)), b=LIB("math.min", L(3), L(1), L(2)), c=LIB("math.max", L(3), L(11)))),
    O(F("{a} {b} {c}", a=LIB("math.floor", L(-2.5)), b=LIB("math.ceil", L(2.1)), c=LIB("math.gcd", L(12), L(18)))),
    D("items", LIST()),
    X(M(V("items"), "append", L("x"))), X(M(V("items"), "append", L("y"))), X(M(V("items"), "insert", L(0), L("w"))),
    O(M(L(","), "join", V("items"))),
    O(M(L("a b  c"), "split")),
    O(M(V("d"), "get", L("b"))), O(M(V("d"), "get", L("nope"), L(0))),
    O({"op": "len", "expr": M(V("d"), "items")}),
    X(M(V("items"), "remove", L("x"))), O(V("items")),
])], "Plan42 1.4: the library table (text, list, dictionary, number) through impl_use, and the same functions reached by METHOD nodes")
print("built")

# ======================= node specification 1.5 (dev20) =======================
def save15(name, nodes, desc):
    (out / (name + ".plan42.json")).write_text(json.dumps({"spec": "1.5", "module": name, "description": desc, "nodes": nodes}, indent=1) + "\n")
def W(cond, body): return {"op": "while", "cond": cond, "body": body}
NIL = {"op": "nil"}

# ---- loops: UNTIL tests before the body on every target; DO_WHILE after (python3, ooRexx, Classic Rexx)
save15("v15_loops", [R("main", [], [
    D("k", L(0)),
    {"op": "until", "cond": B("gte", V("k"), L(0)), "body": [A("k", B("add", V("k"), L(1)))]},
    O(V("k")),
    D("m", L(0)),
    {"op": "until", "cond": B("gte", V("m"), L(3)), "body": [A("m", B("add", V("m"), L(1)))]},
    O(V("m")),
    D("n", L(10)),
    {"op": "do_while", "cond": B("lt", V("n"), L(5)), "body": [A("n", B("add", V("n"), L(1)))]},
    O(V("n")),
    D("i", L(0)), D("total", L(0)),
    {"op": "do_while", "cond": B("lt", V("i"), L(4)), "body": [
        A("i", B("add", V("i"), L(1))),
        IF(B("eq", V("i"), L(2)), [{"op": "continue"}]),
        A("total", B("add", V("total"), V("i")))]},
    O(F("{a} {b}", a=V("i"), b=V("total"))),
    D("j", L(0)), D("seen", L(0)),
    # the right side divides by zero when j is 2: it must not be evaluated then
    {"op": "do_while", "cond": {"op": "and", "left": B("lt", V("j"), L(2)), "right": B("gt", B("floordiv", L(12), B("sub", L(2), V("j"))), L(0))}, "body": [
        A("seen", B("add", V("seen"), B("floordiv", L(12), B("sub", L(2), V("j"))))), A("j", B("add", V("j"), L(1)))]},
    O(F("{a} {b}", a=V("j"), b=V("seen"))),
])], "Plan42 1.5: UNTIL tests before its body (0 passes when the condition is true on entry); DO_WHILE tests after it, and CONTINUE goes to the test")

# ---- allocation (python3, ooRexx)
def FLD(p, name): return AT(DEREF(p), name)
save15("v15_memory", [
    {"op": "struct", "name": "Node", "fields": [{"name": "value", "type": "int"}, {"name": "next", "type": "ptr"}]},
    R("push", ["head", "value"], [
        D("n", {"op": "alloc", "type": "Node", "count": L(1)}),
        A(FLD(V("n"), "value"), V("value")), A(FLD(V("n"), "next"), V("head")), RET(V("n"))]),
    R("main", [], [
        D("head", NIL),
        {"op": "for_range", "var": "i", "from": L(1), "to": L(4), "body": [A("head", C("push", V("head"), B("mul", V("i"), L(10))))]},
        D("total", L(0)), D("p", V("head")),
        W(B("neq", V("p"), NIL), [A("total", B("add", V("total"), FLD(V("p"), "value"))), A("p", FLD(V("p"), "next"))]),
        O(F("{a} {b}", a=V("total"), b=FLD(V("head"), "value"))),
        D("cells", {"op": "alloc", "type": "int", "count": L(4)}),
        A(DEREF(OFF(V("cells"), L(2))), L(7)),
        O(F("{a} {b}", a=DEREF(V("cells")), b=DEREF(OFF(V("cells"), L(2))))),
        D("last", OFF(V("cells"), L(3))), A(DEREF(V("last")), L(9)),
        O({"op": "ptr_diff", "left": V("last"), "right": V("cells")}),
        W(B("neq", V("head"), NIL), [D("rest", FLD(V("head"), "next")), {"op": "free", "ptr": V("head")}, A("head", V("rest"))]),
        {"op": "free", "ptr": V("cells")},
        {"op": "free", "ptr": NIL},
        IF(B("eq", V("head"), NIL), [O(L("released"))]),
    ])], "Plan42 1.5: ALLOC of records and of numbers, a linked list built and walked through pointers, FREE (also of nil)")

# ---- Python-only nodes (python3; every other target must refuse)
save15("v15_python", [
    {"op": "routine", "name": "total", "params": ["first", "rest"], "param_kinds": {"rest": "vararg"},
     "body": [D("t", V("first")), {"op": "for_each", "var": "x", "in": V("rest"), "body": [A("t", B("add", V("t"), V("x")))]}, RET(V("t"))]},
    {"op": "routine", "name": "label", "params": ["name", "sep", "options"], "param_kinds": {"sep": "kwonly", "options": "kwarg"},
     "param_defaults": {"sep": L("-")},
     "body": [RET(B("concat", B("concat", V("name"), V("sep")), S({"op": "len", "expr": V("options")})))]},
    R("main", [], [
        D("xs", LIST(L(1), L(2), L(3), L(4), L(5), L(6))),
        O({"op": "call", "routine": "total", "args": [{"op": "spread", "expr": V("xs")}]}),
        O({"op": "call", "routine": "total", "args": [L(100), {"op": "spread", "expr": LIST(L(1), L(2))}, L(3)]}),
        O({"op": "call", "routine": "label", "args": [L("a")], "kwargs": [{"name": "sep", "value": L("+")}, {"name": "**", "value": {"op": "dict", "entries": [{"key": L("k"), "value": L(1)}]}}]}),
        O(LIST(L(0), {"op": "spread", "expr": {"op": "slice", "obj": V("xs"), "to": L(2)}}, L(9))),
        O({"op": "slice_step", "obj": V("xs"), "step": L(2)}),
        O({"op": "slice_step", "obj": V("xs"), "from": L(4), "to": L(1), "step": L(-1)}),
        O({"op": "slice_step", "obj": L("abcdef"), "step": L(-1)}),
        {"op": "try", "body": [
            {"op": "raise_value", "expr": {"op": "call", "routine": "ValueError", "args": [L("bad"), L(7)]},
             "cause": {"op": "call", "routine": "KeyError", "args": [L("k")]}}],
         "catches": [{"type": "ValueError", "var": "e", "body": [O(IX(AT(V("e"), "args"), L(1)))]}]},
    ])], "Plan42 1.5, python3 only: SPREAD in arguments and displays, parameters that take the rest of the arguments, SLICE_STEP, RAISE_VALUE with a cause")
print("built 1.5")
