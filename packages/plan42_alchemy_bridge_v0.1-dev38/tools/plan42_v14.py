#!/usr/bin/env python3
"""plan42_v14.py -- Plan42 node specification 1.4: the nodes added after 1.2,
their field shapes, the portable library table, and the python3 / ooRexx /
Classic Rexx lowering for them.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 22 Dec 2026 (dev19).

plan42c.py imports this module and calls the hooks below; nothing here
changes how a 1.2 node is lowered.  Specification text:
spec/PLAN42_NODE_SPECIFICATION.md section 8.

Groups (each chosen from the dev19 census of what the Python and C front
ends could not lift):
  bits      bit_and bit_or bit_xor bit_not shl shr wrap
  cint      trunc_div trunc_mod
  ptr       addr_of deref ptr_offset ptr_diff sizeof copy   (+ struct records)
  func      func_ref invoke
  obj       is_instance has_attr get_attr type_of super_call  set_attr(stmt)
  unpack    unpack(stmt)   for_each "vars"
  lib       impl_use preferred.string.* .list.* .dict.* .math.*
"""
from __future__ import annotations

import json
import re
from typing import Any, Callable, Iterable, Optional

SPEC_VERSION = "1.15"    # dev37: write_tsv; 1.14 dev36, 1.13 dev35, 1.12 dev34, 1.11 dev33, 1.10 dev28, 1.9 dev25, 1.8 dev23, 1.7 dev22, 1.6 dev21, 1.5 dev20, 1.4 dev19

# dev22 (1.7).  Code 1.7: Claude (Opus 5.5).  NEG and POS are unary minus and
# plus.  Before 1.7 the Python front end wrote -x as 0 - x (wrong for a
# timedelta, a Decimal context, any class with __neg__) and dropped +x.
# Every target but python3 gets them rewritten to 0 - x and x before lowering
# (numeric_unary): there the operands are numbers.
OPS_17 = {"neg", "pos"}

# dev21 (1.6): nodes added after 1.5.  Code 1.6: Claude (Fable 5.2).
OPS_16 = {"block", "leave", "yield_from", "format_value", "import_from", "bytes", "ellipsis"}
# yield, await and walrus were lowered by the python3 backend before 1.6 but
# were in no document and no front end wrote them: 1.6 defines them, and a
# spec that uses them needs no newer label than before
PY_ONLY_16 = {"yield", "yield_from", "await", "walrus", "format_value", "import_from", "bytes", "ellipsis"}
PRE_14_PY = {"yield", "await", "walrus"}
LOOP_OPS = {"while", "until", "do_while", "for_range", "for_each", "for", "loop"}

# dev20 (1.5): nodes added after 1.4
OPS_15 = {"alloc", "free", "spread", "slice_step", "raise_value", "do_while"}

BIT_BINARY = {"bit_and": "&", "bit_or": "|", "bit_xor": "^", "shl": "<<", "shr": ">>"}
EXPRESSION_OPS = {
    "bit_and", "bit_or", "bit_xor", "bit_not", "shl", "shr", "wrap",
    "trunc_div", "trunc_mod",
    "addr_of", "deref", "ptr_offset", "ptr_diff", "sizeof", "copy",
    "func_ref", "invoke",
    "is_instance", "has_attr", "get_attr", "type_of", "super_call",
    "alloc", "spread", "slice_step",                      # 1.5
    "yield", "yield_from", "await", "walrus", "format_value", "bytes", "ellipsis",   # 1.6
    "neg", "pos",                                                                   # 1.7
}
STATEMENT_OPS = {"unpack", "set_attr", "free", "raise_value", "do_while",   # free, raise_value, do_while: 1.5
                 "block", "leave", "import_from",                           # 1.6
                 "exit"}                                                    # 1.9
ALL_OPS = EXPRESSION_OPS | STATEMENT_OPS

# ops a target lowers; anything else in ALL_OPS is refused loudly there
CLASSIC_REXX_OPS = {"bit_and", "bit_or", "bit_xor", "bit_not", "shl", "shr", "wrap", "trunc_div", "trunc_mod", "do_while", "block", "leave",
                    "exit"}                                                 # 1.9
OOREXX_OPS = set(ALL_OPS) - {"spread", "slice_step", "raise_value"} - PY_ONLY_16
PYTHON_OPS = set(ALL_OPS)

# ---------------------------------------------------------------------------
# Field shapes (--validate): required and optional fields of each 1.4 node.
# "expr" = any expression (a node or a bare variable name); "name" = text;
# "names" = text or a list of text; "exprs" = list of expressions;
# "int" = integer; "bool" = boolean; "lvalue" = var, index, attribute, deref.
# ---------------------------------------------------------------------------
FIELDS: dict[str, dict[str, dict[str, str]]] = {
    "bit_and": {"req": {"left": "expr", "right": "expr"}, "opt": {"width": "width", "signed": "bool"}},
    "bit_or": {"req": {"left": "expr", "right": "expr"}, "opt": {"width": "width", "signed": "bool"}},
    "bit_xor": {"req": {"left": "expr", "right": "expr"}, "opt": {"width": "width", "signed": "bool"}},
    "shl": {"req": {"left": "expr", "right": "expr"}, "opt": {"width": "width", "signed": "bool"}},
    "shr": {"req": {"left": "expr", "right": "expr"}, "opt": {"width": "width", "signed": "bool"}},
    "bit_not": {"req": {"value": "expr"}, "opt": {"width": "width", "signed": "bool"}},
    "wrap": {"req": {"expr": "expr", "width": "width"}, "opt": {"signed": "bool"}},
    "trunc_div": {"req": {"left": "expr", "right": "expr"}, "opt": {}},
    "trunc_mod": {"req": {"left": "expr", "right": "expr"}, "opt": {}},
    "addr_of": {"req": {"target": "lvalue"}, "opt": {}},
    "deref": {"req": {"ptr": "expr"}, "opt": {}},
    "ptr_offset": {"req": {"ptr": "expr", "offset": "expr"}, "opt": {}},
    "ptr_diff": {"req": {"left": "expr", "right": "expr"}, "opt": {}},
    "sizeof": {"req": {"type": "name"}, "opt": {"bytes": "int", "abi": "name"}},
    "copy": {"req": {"expr": "expr"}, "opt": {}},
    "func_ref": {"req": {"name": "name"}, "opt": {}},
    "invoke": {"req": {"callee": "expr"}, "opt": {"args": "exprs", "kwargs": "any"}},
    "is_instance": {"req": {"obj": "expr", "class": "names"}, "opt": {}},
    "has_attr": {"req": {"obj": "expr", "name": "expr"}, "opt": {}},
    "get_attr": {"req": {"obj": "expr", "name": "expr"}, "opt": {"default": "expr"}},
    "type_of": {"req": {"expr": "expr"}, "opt": {}},
    "super_call": {"req": {"name": "name"}, "opt": {"args": "exprs", "kwargs": "any"}},
    "unpack": {"req": {"targets": "lvalues", "value": "expr"}, "opt": {}},
    "set_attr": {"req": {"obj": "expr", "name": "expr", "value": "expr"}, "opt": {}},
    # 1.5
    "alloc": {"req": {"type": "name", "count": "expr"}, "opt": {}},
    "free": {"req": {"ptr": "expr"}, "opt": {}},
    "spread": {"req": {"expr": "expr"}, "opt": {}},
    "slice_step": {"req": {"obj": "expr", "step": "expr"}, "opt": {"from": "expr", "to": "expr"}},
    "raise_value": {"req": {"expr": "expr"}, "opt": {"cause": "expr"}},
    "do_while": {"req": {"cond": "expr", "body": "any"}, "opt": {}},
    # 1.6
    "block": {"req": {"name": "name", "body": "any"}, "opt": {}},
    "leave": {"req": {"name": "name"}, "opt": {}},
    "yield": {"req": {}, "opt": {"expr": "expr", "value": "expr"}},
    "yield_from": {"req": {"expr": "expr"}, "opt": {}},
    "await": {"req": {}, "opt": {"expr": "expr", "value": "expr"}},
    "walrus": {"req": {"name": "name"}, "opt": {"expr": "expr", "value": "expr"}},
    "format_value": {"req": {"expr": "expr"}, "opt": {"conv": "conv", "spec": "expr"}},
    "import_from": {"req": {"names": "imports"}, "opt": {"module": "text", "level": "int", "lazy": "bool"}},
    "bytes": {"req": {"hex": "hex"}, "opt": {}},
    "neg": {"req": {"value": "expr"}, "opt": {}},
    "pos": {"req": {"value": "expr"}, "opt": {}},
    "ellipsis": {"req": {}, "opt": {}},
    "exit": {"req": {}, "opt": {"code": "expr"}},                    # 1.9
}
WIDTHS = {8, 16, 32, 64}
LVALUE_OPS = {"var", "index", "attribute", "deref"}
# annotation keys any node may carry (front ends record where a node came from)
ANNOTATION_KEYS = {"op", "type", "c_type", "c_location", "c_note", "c", "python_location", "note", "on"}


def _is_expr(v: Any) -> bool:
    return isinstance(v, str) or (isinstance(v, dict) and isinstance(v.get("op"), str)) or isinstance(v, (int, float, bool))


def _is_lvalue(v: Any) -> bool:
    return isinstance(v, str) or (isinstance(v, dict) and str(v.get("op", "")).lower() in LVALUE_OPS)


def _shape_ok(kind: str, v: Any) -> bool:
    if kind == "expr":
        return _is_expr(v)
    if kind == "exprs":
        return isinstance(v, list) and all(_is_expr(x) for x in v)
    if kind == "lvalue":
        return _is_lvalue(v)
    if kind == "lvalues":
        return isinstance(v, list) and len(v) > 0 and all(_is_lvalue(x) for x in v)
    if kind == "name":
        return isinstance(v, str) and v != ""
    if kind == "names":
        return (isinstance(v, str) and v != "") or (isinstance(v, list) and len(v) > 0 and all(isinstance(x, str) and x for x in v))
    if kind == "int":
        return isinstance(v, int) and not isinstance(v, bool)
    if kind == "width":
        return isinstance(v, int) and not isinstance(v, bool) and v in WIDTHS
    if kind == "bool":
        return isinstance(v, bool)
    if kind == "conv":
        return v in {"r", "s", "a"}
    if kind == "hex":
        return isinstance(v, str) and len(v) % 2 == 0 and re.fullmatch(r"[0-9a-fA-F]*", v) is not None
    if kind == "text":
        return isinstance(v, str)
    if kind == "imports":                  # [{"name": n, "as": a?}] or ["*"]
        return isinstance(v, list) and len(v) > 0 and all(
            x == "*" or (isinstance(x, dict) and isinstance(x.get("name"), str) and x["name"] != ""
                         and ("as" not in x or (isinstance(x["as"], str) and x["as"] != ""))) for x in v)
    return True


def spec_number(label: Any) -> tuple[int, int]:
    m = re.match(r"\s*(\d+)\.(\d+)", str(label))
    return (int(m.group(1)), int(m.group(2))) if m else (0, 0)


def node_needs_spec(node: dict[str, Any]) -> Optional[str]:
    """The specification a node was added in, when that is 1.4 or later."""
    op = str(node.get("op", "")).lower()
    if op == "exit" or (op == "output" and (node.get("stream", "stdout") != "stdout" or node.get("newline", True) is False)):
        return "1.9"                       # dev25: exit; output to stderr, output without a line end
    if op in {"routine", "method"} and isinstance(node.get("param_kinds"), dict) \
            and "posonly" in node["param_kinds"].values():
        return "1.8"
    if op in {"import", "import_from"} and node.get("lazy"):
        return "1.8"                       # dev23: lazy import (Python 3.15)
    if op == "concat" and node.get("strict"):
        return "1.8"                       # dev23: no coercion to text                       # dev23: positional-only parameters
    if op in OPS_17 or (op == "declare" and ("annotation" in node or node.get("bind") is False)) \
            or (op == "assign" and "augmented" in node):
        return "1.7"
    if op in PRE_14_PY:
        return None                        # in plan42c's vocabulary before 1.4
    if op in OPS_16 or (op in {"routine", "method", "class"} and node.get("decorators")) \
            or (op == "routine" and "async" in [str(x).lower() for x in (node.get("flags") or [])]) \
            or (op == "struct" and node.get("union")):
        return "1.6"
    if op in OPS_15 or (op in {"routine", "method"} and node.get("param_kinds")):
        return "1.5"
    if op in ALL_OPS or (op == "for_each" and node.get("vars")):
        return "1.4"
    if op == "impl_use" and str(node.get("name", "")) in C_STRING_LIBRARY:
        return "1.10"                      # dev28: C strings
    if op == "impl_use" and str(node.get("name", "")) in {"preferred.file.stream_lines", "preferred.file.read_text", "preferred.file.read_lines",
                                                               "preferred.file.exists", "preferred.file.write_text",
                                                               "preferred.file.write_tsv"}:
        return None                        # named by the specification since 1.x; stored specs carry that label
    if op == "impl_use" and str(node.get("name", "")) in LIBRARY:
        return "1.4"
    return None


C_STRING_LIBRARY = {"preferred.c.bytes", "preferred.c.text"}


def label_problems(label: Any, walk: Iterable[tuple[str, dict[str, Any]]]) -> list[dict[str, Any]]:
    """dev20: a spec that uses a node newer than its "spec" label.  A reader
    of the label would not expect the node; a plan42c of the label's time
    cannot lower it."""
    have = spec_number(label)
    if have == (0, 0) or "candidate" in str(label):
        return []
    out: list[dict[str, Any]] = []
    for path, node in walk:
        need = node_needs_spec(node)
        if need and spec_number(need) > have:
            out.append({"path": path, "op": str(node.get("op")), "needs_spec": need, "spec": str(label)})
    return out


def block_problems(spec: Any) -> list[dict[str, Any]]:
    """dev21: a LEAVE that is not inside a BLOCK of its name in the same
    routine.  Reported with the field problems."""
    out: list[dict[str, Any]] = []

    def scan(value: Any, path: str, open_: tuple[str, ...]) -> None:
        if isinstance(value, list):
            for i, item in enumerate(value):
                scan(item, f"{path}[{i}]", open_)
            return
        if not isinstance(value, dict):
            return
        op = str(value.get("op", "")).lower()
        if op in {"routine", "method"}:
            open_ = ()                       # a block does not reach into a routine declared inside it
        if op == "leave" and str(value.get("name", "")) not in open_:
            out.append({"path": path, "op": "leave", "field": "name", "problem": "no enclosing block named " + str(value.get("name", ""))})
        if op == "block":
            open_ = open_ + (str(value.get("name", "")),)
        for k, v in value.items():
            if isinstance(v, (dict, list)):
                scan(v, f"{path}.{k}", open_)

    nodes = spec.get("nodes") if isinstance(spec, dict) else spec
    scan(nodes if isinstance(nodes, list) else [], "nodes", ())
    return out


def validate_fields(walk: Iterable[tuple[str, dict[str, Any]]]) -> list[dict[str, Any]]:
    """Field-shape problems of every 1.4 node: a missing required field, a
    field of the wrong shape, or a field the node does not have.  1.2 nodes
    are not checked here (their vocabulary check is in plan42c)."""
    problems: list[dict[str, Any]] = []
    for path, node in walk:
        op = str(node.get("op", "")).lower()
        if op == "impl_use":
            name = str(node.get("name", ""))
            lib = LIBRARY.get(name)
            if lib is not None:
                n = len(node.get("args") or [])
                if not lib["min"] <= n <= lib["max"]:
                    want = str(lib["min"]) if lib["min"] == lib["max"] else f"{lib['min']} to {lib['max']}"
                    problems.append({"path": path, "op": op, "field": "args", "problem": f"{name} takes {want} argument(s), got {n}"})
            continue
        if op == "for_each" and "vars" in node:
            v = node.get("vars")
            if not (isinstance(v, list) and len(v) > 0 and all(isinstance(x, str) and x for x in v)):
                problems.append({"path": path, "op": op, "field": "vars", "problem": "vars must be a list of variable names"})
            continue
        shape = FIELDS.get(op)
        if shape is None:
            continue
        for field, kind in shape["req"].items():
            if field not in node:
                problems.append({"path": path, "op": op, "field": field, "problem": "required field missing"})
            elif not _shape_ok(kind, node[field]):
                problems.append({"path": path, "op": op, "field": field, "problem": f"expected {kind}"})
        for field, kind in shape["opt"].items():
            if field in node and not _shape_ok(kind, node[field]):
                problems.append({"path": path, "op": op, "field": field, "problem": f"expected {kind}"})
        known = set(shape["req"]) | set(shape["opt"]) | ANNOTATION_KEYS
        for field in node:
            if field not in known:
                problems.append({"path": path, "op": op, "field": field, "problem": "field is not part of this node"})
        if op == "sizeof" and "bytes" not in node:
            # allowed (an incomplete or dependent type), but no target other
            # than C can lower it: reported by compatibility, not here
            pass
    return problems


# ---------------------------------------------------------------------------
# Library table.  Semantics are Python's (the conformance oracle).  "py" is
# a function from rendered argument texts to a Python expression; "orx" is
# the ooRexx runtime routine.  min/max: argument counts.  Indexes are
# 0-based on every target.
# ---------------------------------------------------------------------------
def _m(method: str) -> Callable[[list[str]], str]:
    return lambda a: f"({a[0]}).{method}({', '.join(a[1:])})"


def _f(func: str) -> Callable[[list[str]], str]:
    return lambda a: f"{func}({', '.join(a)})"


def _lib(mn: int, mx: int, py: Callable[[list[str]], str], orx: Optional[str], doc: str, returns: str = "value") -> dict[str, Any]:
    return {"min": mn, "max": mx, "py": py, "orx": orx, "doc": doc, "returns": returns}


LIBRARY: dict[str, dict[str, Any]] = {
    # text
    # files (1.11): only inside the folder named by PLAN42_FILE_ROOT
    "preferred.file.stream_lines": _lib(1, 1, lambda a: f"_p42_preferred_file_stream_lines({a[0]})", "p42_f_stream_lines",
                                        "the lines of a UTF-8 text file inside PLAN42_FILE_ROOT, without line ends", "list"),
    "preferred.file.read_text": _lib(1, 1, lambda a: f"_p42_preferred_file_read_text({a[0]})", "p42_f_read_text",
                                     "the whole text of a UTF-8 file inside PLAN42_FILE_ROOT, unchanged", "text"),
    "preferred.file.read_lines": _lib(1, 1, lambda a: f"_p42_preferred_file_read_lines({a[0]})", "p42_f_stream_lines",
                                      "a list of the lines of a UTF-8 file inside PLAN42_FILE_ROOT, without line ends", "list"),
    "preferred.file.exists": _lib(1, 1, lambda a: f"_p42_preferred_file_exists({a[0]})", "p42_f_exists",
                                  "true when there is a file or folder at the path inside PLAN42_FILE_ROOT", "bool"),
    "preferred.file.write_text": _lib(2, 3, lambda a: f"_p42_preferred_file_write_text({', '.join(a)})", "p42_f_write_text",
                                      "writes a UTF-8 text file inside PLAN42_FILE_ROOT; replaces a file only when the third argument is true"),
    "preferred.file.write_tsv": _lib(2, 3, lambda a: f"_p42_preferred_file_write_tsv({', '.join(a)})", "p42_f_write_tsv",
                                     "writes a list or a dict as a tab-separated file: (path, rows, replace)"),
    "preferred.string.lower": _lib(1, 1, _m("lower"), "p42_s_lower", "text in lower case", "text"),
    "preferred.string.upper": _lib(1, 1, _m("upper"), "p42_s_upper", "text in upper case", "text"),
    "preferred.string.strip": _lib(1, 2, _m("strip"), "p42_s_strip", "text without leading and trailing white space (or the given characters)", "text"),
    "preferred.string.lstrip": _lib(1, 2, _m("lstrip"), "p42_s_lstrip", "text without leading white space (or the given characters)", "text"),
    "preferred.string.rstrip": _lib(1, 2, _m("rstrip"), "p42_s_rstrip", "text without trailing white space (or the given characters)", "text"),
    "preferred.string.split": _lib(1, 2, _m("split"), "p42_s_split", "list of the parts of text: split at runs of white space, or at each separator", "list"),
    "preferred.string.splitlines": _lib(1, 1, _m("splitlines"), "p42_s_splitlines", "list of the lines of text, without line ends", "list"),
    "preferred.string.join": _lib(2, 2, lambda a: f"({a[0]}).join({a[1]})", "p42_s_join", "the texts of a list joined by a separator (separator first)", "text"),
    "preferred.string.replace": _lib(3, 3, _m("replace"), "p42_s_replace", "text with every occurrence of old replaced by new", "text"),
    "preferred.string.startswith": _lib(2, 2, _m("startswith"), "p42_s_startswith", "true when text starts with the prefix", "bool"),
    "preferred.string.endswith": _lib(2, 2, _m("endswith"), "p42_s_endswith", "true when text ends with the suffix", "bool"),
    "preferred.string.find": _lib(2, 2, _m("find"), "p42_s_find", "0-based position of the first occurrence, or -1", "int"),
    "preferred.string.count": _lib(2, 2, _m("count"), "p42_s_count", "number of non-overlapping occurrences", "int"),
    "preferred.string.isdigit": _lib(1, 1, _m("isdigit"), "p42_s_isdigit", "true when text is one or more digits 0-9", "bool"),
    "preferred.string.isalpha": _lib(1, 1, _m("isalpha"), "p42_s_isalpha", "true when text is one or more letters (A-Z, a-z on Rexx)", "bool"),
    "preferred.string.isalnum": _lib(1, 1, _m("isalnum"), "p42_s_isalnum", "true when text is one or more letters or digits", "bool"),
    "preferred.string.isspace": _lib(1, 1, _m("isspace"), "p42_s_isspace", "true when text is one or more white space characters", "bool"),
    "preferred.string.capitalize": _lib(1, 1, _m("capitalize"), "p42_s_capitalize", "first character upper case, the rest lower case", "text"),
    "preferred.string.zfill": _lib(2, 2, _m("zfill"), "p42_s_zfill", "text padded on the left with zeros to a width, after any sign", "text"),
    "preferred.string.ljust": _lib(2, 3, _m("ljust"), "p42_s_ljust", "text padded on the right to a width", "text"),
    "preferred.string.rjust": _lib(2, 3, _m("rjust"), "p42_s_rjust", "text padded on the left to a width", "text"),
    "preferred.string.ord": _lib(1, 1, _f("ord"), "p42_s_ord", "code of a one-character text (0-127 on Rexx)", "int"),
    "preferred.string.chr": _lib(1, 1, _f("chr"), "p42_s_chr", "one-character text for a code (0-127 on Rexx)", "text"),
    "preferred.string.repr": _lib(1, 1, _f("repr"), "p42_repr", "text of a value as source would write it", "text"),
    # 1.10 (dev28): C strings.  A C string is a list of char codes (signed
    # where char is signed) ending in 0; a pointer to it is a pointer into
    # that list.
    "preferred.c.bytes": _lib(1, 1, _f("_p42_c_bytes"), "p42_c_bytes", "a C string literal used as a value: a pointer to element 0 of a new list of the text's UTF-8 bytes as C char codes, then 0", "value"),
    "preferred.c.text": _lib(1, 1, _f("_p42_c_text"), "p42_c_text", "the text a C char pointer or char array points at: its bytes up to the first 0, read as UTF-8", "text"),
    # lists
    "preferred.list.append": _lib(2, 2, _m("append"), "p42_l_append", "add one item at the end (changes the list)", "nil"),
    "preferred.list.extend": _lib(2, 2, _m("extend"), "p42_l_extend", "add every item of another collection at the end (changes the list)", "nil"),
    "preferred.list.insert": _lib(3, 3, _m("insert"), "p42_l_insert", "insert an item before a 0-based position (changes the list)", "nil"),
    "preferred.list.pop": _lib(1, 2, _m("pop"), "p42_l_pop", "remove and return the last item, or the item at a position", "value"),
    "preferred.list.remove": _lib(2, 2, _m("remove"), "p42_l_remove", "remove the first item equal to a value (changes the list)", "nil"),
    "preferred.list.index": _lib(2, 2, _m("index"), "p42_l_index", "0-based position of the first item equal to a value", "int"),
    "preferred.list.count": _lib(2, 2, _m("count"), "p42_l_count", "number of items equal to a value", "int"),
    "preferred.list.reverse": _lib(1, 1, _m("reverse"), "p42_l_reverse", "reverse the list in place", "nil"),
    "preferred.list.sort": _lib(1, 1, _m("sort"), "p42_l_sort", "sort the list in place, ascending (all numbers or all text)", "nil"),
    "preferred.list.sorted": _lib(1, 1, _f("sorted"), "p42_l_sorted", "new sorted list of a collection's items", "list"),
    "preferred.list.reversed": _lib(1, 1, lambda a: f"list(reversed({a[0]}))", "p42_l_reversed", "new list with the items in reverse order", "list"),
    "preferred.list.copy": _lib(1, 1, lambda a: f"list({a[0]})", "p42_l_copy", "new list with the same items", "list"),
    "preferred.list.clear": _lib(1, 1, _m("clear"), "p42_l_clear", "remove every item (changes the list)", "nil"),
    "preferred.list.sum": _lib(1, 1, _f("sum"), "p42_l_sum", "sum of the numbers in a collection", "number"),
    "preferred.list.min": _lib(1, 1, _f("min"), "p42_l_min", "smallest item of a collection", "value"),
    "preferred.list.max": _lib(1, 1, _f("max"), "p42_l_max", "largest item of a collection", "value"),
    "preferred.list.any": _lib(1, 1, _f("any"), "p42_l_any", "true when any item is true", "bool"),
    "preferred.list.all": _lib(1, 1, _f("all"), "p42_l_all", "true when every item is true", "bool"),
    "preferred.list.enumerate": _lib(1, 2, lambda a: f"[list(_p) for _p in enumerate({', '.join(a)})]", "p42_l_enumerate", "list of [position, item] pairs, positions from 0 or a start", "list"),
    "preferred.list.zip": _lib(2, 2, lambda a: f"[list(_p) for _p in zip({', '.join(a)})]", "p42_l_zip", "list of [a, b] pairs, as long as the shorter collection", "list"),
    # dictionaries
    "preferred.dict.get": _lib(2, 3, _m("get"), "p42_d_get", "value for a key, or a default (nil when not given)", "value"),
    "preferred.dict.keys": _lib(1, 1, lambda a: f"list(({a[0]}).keys())", "p42_d_keys", "list of the keys (insertion order on Python; unordered on ooRexx)", "list"),
    "preferred.dict.values": _lib(1, 1, lambda a: f"list(({a[0]}).values())", "p42_d_values", "list of the values (same order as keys)", "list"),
    "preferred.dict.items": _lib(1, 1, lambda a: f"[list(_p) for _p in ({a[0]}).items()]", "p42_d_items", "list of [key, value] pairs (same order as keys)", "list"),
    "preferred.dict.pop": _lib(2, 3, _m("pop"), "p42_d_pop", "remove a key and return its value, or a default", "value"),
    "preferred.dict.update": _lib(2, 2, _m("update"), "p42_d_update", "copy every key of another dictionary in (changes the dictionary)", "nil"),
    "preferred.dict.setdefault": _lib(3, 3, _m("setdefault"), "p42_d_setdefault", "value for a key, first storing a default when the key is absent", "value"),
    "preferred.dict.copy": _lib(1, 1, lambda a: f"dict({a[0]})", "p42_d_copy", "new dictionary with the same keys and values", "dict"),
    "preferred.dict.clear": _lib(1, 1, _m("clear"), "p42_d_clear", "remove every key (changes the dictionary)", "nil"),
    # numbers
    "preferred.math.abs": _lib(1, 1, _f("abs"), "p42_m_abs", "absolute value", "number"),
    "preferred.math.min": _lib(2, 8, _f("min"), "p42_m_min", "smallest of two or more numbers", "number"),
    "preferred.math.max": _lib(2, 8, _f("max"), "p42_m_max", "largest of two or more numbers", "number"),
    "preferred.math.floor": _lib(1, 1, lambda a: f"__import__('math').floor({a[0]})", "p42_m_floor", "largest whole number not above x", "int"),
    "preferred.math.ceil": _lib(1, 1, lambda a: f"__import__('math').ceil({a[0]})", "p42_m_ceil", "smallest whole number not below x", "int"),
    "preferred.math.gcd": _lib(2, 2, lambda a: f"__import__('math').gcd({', '.join(a)})", "p42_m_gcd", "greatest common divisor of two whole numbers", "int"),
}

# Python method name -> library function, by the run-time type of the
# receiver (S text, L list, D dictionary).  ooRexx lowers a METHOD node with
# one of these names through p42_send, which picks the library function when
# the receiver is a String, an Array or a Directory and otherwise sends the
# message to the object.  (A direct message would use the ooRexx method of
# the same name: Directory~items is a count, Array~remove takes an index.)
LIB_METHODS: dict[str, dict[str, str]] = {}
for _name in LIBRARY:
    _fam, _leaf = _name.split(".")[1], _name.split(".")[2]
    if _fam in {"math", "c", "file"} or _leaf in {"ord", "chr", "repr", "sorted", "reversed", "sum", "min", "max", "any", "all", "enumerate", "zip"}:
        continue
    LIB_METHODS.setdefault(_leaf, {})[{"string": "S", "list": "L", "dict": "D"}[_fam]] = _name

LIB_FAMILIES = ("preferred.string.", "preferred.list.", "preferred.dict.", "preferred.math.", "preferred.c.", "preferred.file.")
# the one leaf under these prefixes that the JSON registry defined before 1.4
LIB_LEGACY_LEAVES = {"preferred.string.normalise_unicode"}


def library_status(name: str, target: str) -> Optional[str]:
    """Per-leaf status of a library name on a target, or None when the name
    is not under a library family.  Before 1.4 the prefixes preferred.string.
    and preferred.math. reported native for any leaf on every target."""
    if not name.startswith(LIB_FAMILIES) or name in LIB_LEGACY_LEAVES:
        return None
    lib = LIBRARY.get(name)
    if lib is None:
        return "unknown"
    if target == "python3":
        return "native"
    if target == "oorexx":
        return "runtime_helper" if lib["orx"] else "refused"
    return "refused"


# ---------------------------------------------------------------------------
# What a spec needs from the runtimes
# ---------------------------------------------------------------------------
def _walk(value: Any) -> Iterable[dict[str, Any]]:
    if isinstance(value, dict):
        if isinstance(value.get("op"), str):
            yield value
        for v in value.values():
            if isinstance(v, (dict, list)):
                yield from _walk(v)
    elif isinstance(value, list):
        for item in value:
            yield from _walk(item)


def needs(spec: Any) -> set[str]:
    """Runtime sections a spec needs: bits cint ptr rec func obj unpack lib
    send, plus lib:<name> for each library function used."""
    out: set[str] = set()
    for n in _walk(spec):
        op = str(n.get("op", "")).lower()
        if op in BIT_BINARY or op in {"bit_not", "wrap"}:
            out.add("bits")
        elif op in {"trunc_div", "trunc_mod"}:
            out.add("cint")
        elif op in {"addr_of", "deref", "ptr_offset", "ptr_diff"}:
            out.add("ptr")
        elif op in {"alloc", "free"}:
            out.add("ptr")
            out.add("alloc")
        elif op in {"copy", "struct"}:
            out.add("rec")
            if op == "struct" and n.get("union"):
                out.add("union")                 # 1.6
        elif op == "block":
            # 1.6: python3 needs _P42Leave only for a block that is not a
            # loop that runs once (see py_stmt)
            body = n.get("body") or []
            if not (all(d == 0 for d in leaves_in(body, str(n.get("name", "")))) and not loop_exits_in(body)):
                out.add("block")
        elif op in {"func_ref", "invoke"}:
            out.add("func")
        elif op in {"is_instance", "has_attr", "get_attr", "type_of", "super_call", "set_attr"}:
            out.add("obj")
        elif op == "unpack" or (op == "for_each" and n.get("vars")):
            out.add("unpack")
        elif op == "impl_use" and str(n.get("name", "")) in LIBRARY:
            out.add("lib")
            out.add("lib:" + str(n.get("name")))
            if str(n.get("name", "")) in C_STRING_LIBRARY:
                out.add("ptr")                   # 1.10: C strings are pointers into lists
                out.add("cstr")
        elif op == "method" and str(n.get("name", "")) in LIB_METHODS:
            out.add("send")
            out.add("send:" + str(n.get("name")))
        if op == "assign" and isinstance(n.get("target"), dict) and str(n["target"].get("op", "")).lower() == "deref":
            out.add("ptr")
    if "rec" in out and "ptr" in out:
        pass
    return out


def uses_v14(spec: Any) -> bool:
    return bool(needs(spec))


def label_for(nodes: Any, default: str) -> str:
    """The "spec" label a front end writes: the newest specification any
    node needs, or the default when no node needs 1.4 or later."""
    newest = max((spec_number(node_needs_spec(n) or "0.0") for n in _walk(nodes)), default=(0, 0))
    return "%d.%d" % newest if newest > (0, 0) else default


# ---------------------------------------------------------------------------
# Scope analysis shared by the lowerings
# ---------------------------------------------------------------------------
def _name_of(v: Any) -> Optional[str]:
    if isinstance(v, str):
        return v
    if isinstance(v, dict) and str(v.get("op", "")).lower() == "var":
        return str(v.get("name", ""))
    return None


def local_names(routine: dict[str, Any]) -> set[str]:
    """Names a routine binds: parameters, declares, plain assignments, loop
    variables, unpack targets, catch variables and impl_use results."""
    out = {str(p) for p in (routine.get("params") or [])}
    for n in _walk(routine.get("body")):
        op = str(n.get("op", "")).lower()
        if op == "declare":
            out.add(str(n.get("name", "")))
        elif op == "walrus":
            out.add(str(n.get("name", "")))
        elif op == "assign":
            t = n.get("target", n.get("name"))
            if isinstance(t, str):
                out.add(t)
        elif op in {"for_each", "for_range"}:
            if n.get("var"):
                out.add(str(n.get("var")))
            for v in (n.get("vars") or []):
                out.add(str(v))
        elif op == "unpack":
            for t in (n.get("targets") or []):
                if isinstance(t, str):
                    out.add(t)
        elif op == "catch" or ("var" in n and "body" in n and "type" in n):
            if n.get("var"):
                out.add(str(n.get("var")))
        elif op == "impl_use" and n.get("result"):
            out.add(str(n.get("result")))
    out.discard("")
    return out


def addressed_names(body: Any) -> set[str]:
    """Plain variables whose address a body takes (addr_of of a variable)."""
    out: set[str] = set()
    for n in _walk(body):
        if str(n.get("op", "")).lower() == "addr_of":
            name = _name_of(n.get("target"))
            if name and "." not in name:
                out.add(name)
    return out


def struct_fields(node: dict[str, Any]) -> list[dict[str, Any]]:
    """Fields of a STRUCT node as [{name, type, count?, default?}].  The 1.1
    text showed fields as {name: type}; both shapes are read."""
    fields = node.get("fields")
    out: list[dict[str, Any]] = []
    if isinstance(fields, dict):
        for k, v in fields.items():
            out.append({"name": str(k), "type": v if isinstance(v, str) else "any"})
    elif isinstance(fields, list):
        for f in fields:
            if isinstance(f, dict) and f.get("name"):
                out.append(f)
            elif isinstance(f, str):
                out.append({"name": f, "type": "any"})
    return out


def program_classes(spec: Any) -> set[str]:
    nodes = spec.get("nodes") if isinstance(spec, dict) and isinstance(spec.get("nodes"), list) else []
    return {str(n.get("name")) for n in nodes if isinstance(n, dict) and str(n.get("op", "")).lower() in {"class", "struct"} and n.get("name")}


def program_structs(spec: Any) -> set[str]:
    nodes = spec.get("nodes") if isinstance(spec, dict) and isinstance(spec.get("nodes"), list) else []
    return {str(n.get("name")) for n in nodes if isinstance(n, dict) and str(n.get("op", "")).lower() == "struct" and n.get("name")}


def _ident(name: Any) -> str:
    text = re.sub(r"[^A-Za-z0-9_]", "_", str(name))
    return text if re.match(r"[A-Za-z_]", text) else "_" + text


# ===========================================================================
# Python lowering
# ===========================================================================
PY_RUNTIME: dict[str, str] = {
    "bits": r'''
def _p42_wrap(value, width, signed=True):
    value = int(value) & ((1 << width) - 1)
    if signed and value >= (1 << (width - 1)):
        value -= (1 << width)
    return value


def _p42_shift(value, count, left):
    if count < 0:
        raise ValueError("Plan42 shift by a negative count")
    return value << count if left else value >> count
''',
    "cint": r'''
def _p42_trunc_div(a, b):
    if b == 0:
        raise ZeroDivisionError("Plan42 trunc_div by zero")
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b >= 0) else -q


def _p42_trunc_mod(a, b):
    return a - b * _p42_trunc_div(a, b)
''',
    "ptr": r'''
class _P42Var:
    """One addressable variable: how to read it and how to write it."""
    __slots__ = ("get", "set")

    def __init__(self, get, set):
        self.get = get
        self.set = set


class _P42Ptr:
    """Plan42 pointer: a place.  kind cell = a variable (block is a _P42Var),
    elem = item key of list block, attr = field key of object block."""
    __slots__ = ("kind", "block", "key")

    def __init__(self, kind, block, key):
        self.kind = kind
        self.block = block
        self.key = key

    def load(self):
        if self.kind == "elem":
            if not 0 <= self.key < len(self.block):
                raise IndexError("Plan42 pointer outside its list")
            return self.block[self.key]
        if self.kind == "attr":
            return getattr(self.block, self.key)
        return self.block.get()

    def store(self, value):
        if self.kind == "elem":
            if not 0 <= self.key < len(self.block):
                raise IndexError("Plan42 pointer outside its list")
            self.block[self.key] = value
        elif self.kind == "attr":
            setattr(self.block, self.key, value)
        else:
            self.block.set(value)

    def _same_block(self, other):
        return isinstance(other, _P42Ptr) and self.kind == other.kind and self.block is other.block

    def __eq__(self, other):
        return self._same_block(other) and self.key == other.key

    def __ne__(self, other):
        return not self.__eq__(other)

    def __hash__(self):
        return hash((self.kind, id(self.block), self.key))

    def _order(self, other):
        if not (self._same_block(other) and self.kind == "elem"):
            raise TypeError("Plan42 pointers into different objects cannot be ordered")
        return self.key - other.key

    def __lt__(self, other):
        return self._order(other) < 0

    def __le__(self, other):
        return self._order(other) <= 0

    def __gt__(self, other):
        return self._order(other) > 0

    def __ge__(self, other):
        return self._order(other) >= 0


def _p42_deref(ptr):
    if ptr is None:
        raise ValueError("Plan42 dereference of nil")
    if not isinstance(ptr, _P42Ptr):
        raise TypeError("Plan42 dereference of a value that is not a pointer")
    return ptr.load()


def _p42_store(ptr, value):
    if ptr is None:
        raise ValueError("Plan42 store through nil")
    if not isinstance(ptr, _P42Ptr):
        raise TypeError("Plan42 store through a value that is not a pointer")
    ptr.store(value)


def _p42_ptr_offset(ptr, count):
    if ptr is None:
        raise ValueError("Plan42 offset of nil")
    if not isinstance(ptr, _P42Ptr):
        raise TypeError("Plan42 offset of a value that is not a pointer")
    if ptr.kind != "elem":
        if count == 0:
            return ptr
        raise TypeError("Plan42 pointer arithmetic needs a pointer into a list")
    return _P42Ptr("elem", ptr.block, ptr.key + count)


def _p42_ptr_diff(a, b):
    if not (isinstance(a, _P42Ptr) and a._same_block(b) and a.kind == "elem"):
        raise TypeError("Plan42 pointer difference needs two pointers into one list")
    return a.key - b.key
''',
    "rec": r'''
class _P42Record:
    """A STRUCT value: named fields; assignment copies it (see _p42_copy)."""
    _p42_fields = ()

    def __repr__(self):
        return type(self).__name__ + "(" + ", ".join(f + "=" + repr(getattr(self, f)) for f in self._p42_fields) + ")"


def _p42_copy(value):
    """Value copy: records and lists are copied with what they hold;
    pointers and other objects are shared."""
    if isinstance(value, _P42Record):
        new = type(value).__new__(type(value))
        if "_p42_live" in value.__dict__ or hasattr(type(value), "_p42_defaults"):   # a union: its live member only
            if value.__dict__.get("_p42_live") is not None:
                new.__dict__["_p42_live"] = value.__dict__["_p42_live"]
                new.__dict__["_p42_value"] = _p42_copy(value.__dict__.get("_p42_value"))
            return new
        for f in value._p42_fields:
            setattr(new, f, _p42_copy(getattr(value, f)))
        return new
    if isinstance(value, list):
        return [_p42_copy(v) for v in value]
    return value


def _p42_value_assign(old, value):
    """Assignment of a record value: the record already at the target keeps
    its identity (pointers to its fields stay valid) and takes the fields."""
    if isinstance(old, _P42Record) and isinstance(value, _P42Record) and type(old) is type(value) and old is not value:
        if hasattr(type(old), "_p42_defaults"):      # a union: its live member only
            old.__dict__.pop("_p42_live", None)
            old.__dict__.pop("_p42_value", None)
            if value.__dict__.get("_p42_live") is not None:
                old.__dict__["_p42_live"] = value.__dict__["_p42_live"]
                old.__dict__["_p42_value"] = _p42_copy(value.__dict__.get("_p42_value"))
            return old
        for f in old._p42_fields:
            setattr(old, f, _p42_copy(getattr(value, f)))
        return old
    return _p42_copy(value)
''',
}


PY_RUNTIME["cstr"] = r'''
def _p42_c_bytes(text):
    """1.10: a C string literal used as a value."""
    codes = [b - 256 if b > 127 else b for b in text.encode("utf-8")]
    return _P42Ptr("elem", codes + [0], 0)


def _p42_c_text(p):
    """1.10: the text a C char pointer or char array points at."""
    if isinstance(p, str):
        return p
    if isinstance(p, _P42Ptr) and p.kind == "elem":
        block, i = p.block, p.key
    elif isinstance(p, list):
        block, i = p, 0
    else:
        raise TypeError("Plan42 C text of a value that is not a char pointer")
    out = bytearray()
    while True:
        if not 0 <= i < len(block):
            raise IndexError("Plan42 C text with no 0 after it")
        b = block[i]
        if isinstance(b, bool) or not isinstance(b, int):
            raise TypeError("Plan42 C text of a list that is not char codes")
        if b == 0:
            return out.decode("utf-8")
        out.append(b & 0xFF)
        i += 1
'''


PY_RUNTIME["union"] = r'''
class _P42Union(_P42Record):
    """A C union: one member is live at a time.  Reading another member
    would read the live one's bytes as another type; Plan42 does not model
    bytes, so that read raises.  A union nothing was written to reads as
    zero-filled storage."""
    _p42_defaults = {}

    def __init__(self, *first):
        if first:
            setattr(self, self._p42_fields[0], first[0])

    def __getattr__(self, name):
        if name.startswith("_p42_") or name not in type(self)._p42_fields:
            raise AttributeError(name)
        live = self.__dict__.get("_p42_live")
        if live is None:
            self.__dict__["_p42_live"] = name
            self.__dict__["_p42_value"] = type(self)._p42_defaults[name]()
        elif live != name:
            raise TypeError("Plan42 union " + type(self).__name__ + ": member " + name + " read while " + live + " is the live member")
        return self.__dict__["_p42_value"]

    def __setattr__(self, name, value):
        if name not in type(self)._p42_fields:
            raise AttributeError(name)
        self.__dict__["_p42_live"] = name
        self.__dict__["_p42_value"] = value

    def __repr__(self):
        live = self.__dict__.get("_p42_live")
        return type(self).__name__ + "(" + ("" if live is None else live + "=" + repr(self.__dict__.get("_p42_value"))) + ")"
'''

PY_RUNTIME["block"] = r'''
class _P42Leave(BaseException):
    """LEAVE of a BLOCK from inside a loop: carries the block's name."""
'''

PY_RUNTIME["alloc"] = r'''
def _p42_alloc(make, count):
    """count zero values of one type as a fresh list; a pointer to the first."""
    if count < 0:
        raise ValueError("Plan42 alloc of a negative count")
    return _P42Ptr("elem", [make() for _ in range(count)], 0)


def _p42_free(ptr):
    """Release what alloc gave.  The list is emptied, so a later read or
    store through any pointer into it raises IndexError."""
    if ptr is None:
        return
    if not (isinstance(ptr, _P42Ptr) and ptr.kind == "elem" and ptr.key == 0):
        raise TypeError("Plan42 free of a pointer that alloc did not give")
    del ptr.block[:]
'''


def py_runtime(spec: Any) -> list[str]:
    need = needs(spec)
    lines: list[str] = []
    for key in ("bits", "cint", "ptr", "cstr", "rec", "union", "block", "alloc"):
        if key in need:
            lines.extend(PY_RUNTIME[key].strip("\n").splitlines())
            lines.append("")
            lines.append("")
    return lines


def _py_fail(be: Any, what: str) -> str:
    be.diagnostics.warn("Plan42 1.4 node refused: " + what)
    be.diagnostics.unresolved_impls.append("v14:" + what)
    return "(_ for _ in ()).throw(NotImplementedError(" + json.dumps("Plan42 node not supported: " + what) + "))"


def _width_args(value: dict[str, Any]) -> Optional[str]:
    if value.get("width") is None:
        return None
    return f"{int(value['width'])}, {bool(value.get('signed', True))}"


def _py_class_ref(name: Any) -> str:
    return ".".join(_ident(p) for p in str(name).split("."))


def py_addr_of(be: Any, target: Any) -> str:
    name = _name_of(target)
    if name is not None:
        if "." in name:
            obj, _, attr = name.rpartition(".")
            return f"_P42Ptr('attr', {be.expr(obj)}, {json.dumps(attr)})"
        scope = getattr(be, "_v14_locals", None)
        if scope is not None and name in scope:
            return f"_P42Ptr('cell', _p42_r_{_ident(name)}, 0)"
        be._v14_global_refs = getattr(be, "_v14_global_refs", set()) | {name}
        return f"_P42Ptr('cell', _p42_gr_{_ident(name)}, 0)"
    if isinstance(target, dict):
        op = str(target.get("op", "")).lower()
        if op == "index":
            return f"_P42Ptr('elem', {be.expr(target.get('collection', target.get('obj')))}, {be.expr(target.get('key', target.get('index')))})"
        if op == "attribute":
            return f"_P42Ptr('attr', {be.expr(target.get('obj', target.get('on')))}, {json.dumps(str(target.get('name', target.get('attr', ''))))})"
        if op == "deref":
            return be.expr(target.get("ptr"))
    return _py_fail(be, "addr_of of a value that is not a place")


def py_expr(be: Any, value: dict[str, Any]) -> Optional[str]:
    """Python text of a 1.4 expression node, or None when it is not one."""
    op = str(value.get("op", "")).lower()
    if op in BIT_BINARY:
        left, right = be.expr(value.get("left")), be.expr(value.get("right"))
        if op in {"shl", "shr"}:
            text = f"_p42_shift({left}, {right}, {op == 'shl'})"
        else:
            text = f"({left} {BIT_BINARY[op]} {right})"
        w = _width_args(value)
        return f"_p42_wrap({text}, {w})" if w else text
    if op == "bit_not":
        text = f"(~{be.expr(value.get('value', value.get('expr')))})"
        w = _width_args(value)
        return f"_p42_wrap({text}, {w})" if w else text
    if op == "wrap":
        return f"_p42_wrap({be.expr(value.get('expr'))}, {_width_args(value)})"
    if op == "trunc_div":
        return f"_p42_trunc_div({be.expr(value.get('left'))}, {be.expr(value.get('right'))})"
    if op == "trunc_mod":
        return f"_p42_trunc_mod({be.expr(value.get('left'))}, {be.expr(value.get('right'))})"
    if op == "addr_of":
        return py_addr_of(be, value.get("target"))
    if op == "deref":
        return f"_p42_deref({be.expr(value.get('ptr'))})"
    if op == "ptr_offset":
        return f"_p42_ptr_offset({be.expr(value.get('ptr'))}, {be.expr(value.get('offset'))})"
    if op == "ptr_diff":
        return f"_p42_ptr_diff({be.expr(value.get('left'))}, {be.expr(value.get('right'))})"
    if op == "sizeof":
        if isinstance(value.get("bytes"), int) and not isinstance(value.get("bytes"), bool):
            return str(int(value["bytes"]))
        return _py_fail(be, "sizeof without a recorded size: " + str(value.get("type")))
    if op == "copy":
        return f"_p42_copy({be.expr(value.get('expr'))})"
    if op == "func_ref":
        return _py_class_ref(value.get("name"))
    if op == "invoke":
        return f"({be.expr(value.get('callee'))})({be.call_args(value)})"
    if op == "alloc":
        typ = str(value.get("type", ""))
        if typ in program_structs(be.program.spec):
            make = _ident(typ)
        else:
            make = {"int": "int", "float": "float", "str": "str", "bool": "bool"}.get(typ, "(lambda: None)")
        return f"_p42_alloc({make}, {be.expr(value.get('count'))})"
    if op == "spread":
        return "*" + be.expr(value.get("expr"))        # inside call arguments or a display
    if op == "slice_step":
        lo = be.expr(value["from"]) if value.get("from") is not None else ""
        hi = be.expr(value["to"]) if value.get("to") is not None else ""
        return f"{be.expr(value.get('obj'))}[{lo}:{hi}:{be.expr(value.get('step'))}]"
    if op == "is_instance":
        cls = value.get("class")
        names = [cls] if isinstance(cls, str) else list(cls or [])
        rendered = _py_class_ref(names[0]) if len(names) == 1 else "(" + ", ".join(_py_class_ref(n) for n in names) + ")"
        return f"isinstance({be.expr(value.get('obj'))}, {rendered})"
    if op == "has_attr":
        return f"hasattr({be.expr(value.get('obj'))}, {be.expr(value.get('name'))})"
    if op == "get_attr":
        extra = f", {be.expr(value.get('default'))}" if "default" in value else ""
        return f"getattr({be.expr(value.get('obj'))}, {be.expr(value.get('name'))}{extra})"
    if op == "type_of":
        return f"type({be.expr(value.get('expr'))})"
    if op == "super_call":
        return f"super().{_ident(value.get('name'))}({be.call_args(value)})"
    # 1.6, python3 only (yield, await and walrus are in plan42c's python3 backend)
    if op == "yield_from":
        return "(yield from " + be.expr(value.get("expr")) + ")"
    if op == "format_value":
        inner = be.expr(value.get("expr"))
        conv = {"r": "repr", "s": "str", "a": "ascii"}.get(str(value.get("conv", "")))
        if conv:
            inner = f"{conv}({inner})"
        if value.get("spec") is not None:
            return f"format({inner}, {be.expr(value.get('spec'))})"
        return inner if conv else f"format({inner})"
    if op == "neg":
        return "(-" + be.expr(value.get("value")) + ")"
    if op == "pos":
        return "(+" + be.expr(value.get("value")) + ")"
    if op == "bytes":
        return repr(bytes.fromhex(str(value.get("hex", ""))))
    if op == "ellipsis":
        return "..."
    return None


def body_nodes(node: dict[str, Any]) -> Iterable[Any]:
    for k, v in node.items():
        if k != "op" and isinstance(v, (dict, list)):
            yield v


def leaves_in(value: Any, name: str, depth: int = 0) -> list[int]:
    """How deep each LEAVE of a block sits: the number of loops and blocks
    between it and the block.  A routine declared inside is not entered."""
    out: list[int] = []
    if isinstance(value, list):
        for item in value:
            out.extend(leaves_in(item, name, depth))
    elif isinstance(value, dict):
        op = str(value.get("op", "")).lower()
        if op in {"routine", "method"}:
            return out
        if op == "leave" and str(value.get("name", "")) == name:
            out.append(depth)
        if op == "block" and str(value.get("name", "")) == name:
            return out                       # a block of the same name inside takes its own leaves
        inner = depth + 1 if op in LOOP_OPS or op == "block" else depth
        for v in body_nodes(value):
            out.extend(leaves_in(v, name, inner))
    return out


def loop_exits_in(value: Any) -> bool:
    """A break or continue that goes to a loop outside this value."""
    if isinstance(value, list):
        return any(loop_exits_in(item) for item in value)
    if isinstance(value, dict):
        op = str(value.get("op", "")).lower()
        if op in {"break", "continue"}:
            return True
        if op in LOOP_OPS or op in {"routine", "method"}:
            return False
        return any(loop_exits_in(v) for v in body_nodes(value))
    return False


def _py_target(be: Any, t: Any) -> str:
    if isinstance(t, str):
        return ".".join(_ident(p) for p in t.split("."))
    return be.expr(t)


def py_stmt(be: Any, node: dict[str, Any]) -> bool:
    """Emit a 1.4 statement (or a 1.2 statement that carries a 1.4 field).
    Returns False when the node is not handled here."""
    op = str(node.get("op", "")).lower()
    if op == "unpack":
        targets = [_py_target(be, t) for t in (node.get("targets") or [])]
        left = ", ".join(targets) + ("," if len(targets) == 1 else "")
        be.emit_line(f"{left} = {be.expr(node.get('value'))}")
        return True
    if op == "set_attr":
        be.emit_line(f"setattr({be.expr(node.get('obj'))}, {be.expr(node.get('name'))}, {be.expr(node.get('value'))})")
        return True
    if op == "free":
        be.emit_line(f"_p42_free({be.expr(node.get('ptr'))})")
        return True
    if op == "raise_value":
        cause = f" from {be.expr(node.get('cause'))}" if "cause" in node else ""
        be.emit_line(f"raise {be.expr(node.get('expr'))}{cause}")
        return True
    if op == "do_while":
        # the body runs, then the condition is tested; a continue in the
        # body goes to the test (a "while True ... if not c: break" would
        # skip it)
        be._v14_loops = getattr(be, "_v14_loops", 0) + 1
        first = f"_p42_first_{be._v14_loops}"
        be.emit_line(f"{first} = True")
        be.emit_line(f"while {first} or ({be.expr(node.get('cond'))}):")
        be.indent += 1
        be.emit_line(f"{first} = False")
        be.emit_block([n for n in (node.get("body") or []) if isinstance(n, dict)])
        be.indent -= 1
        return True
    if annotation_only(node):
        # 1.7: x: T with no value binds nothing (it was written x: Any = None)
        be.emit_line(f"{_ident(node.get('name'))}: {node.get('annotation') or node.get('type') or 'object'}")
        return True
    if op == "block":
        # 1.6.  A block no loop sits inside of, with every LEAVE directly in
        # it, is a loop that runs once (LEAVE is break).  Otherwise LEAVE
        # raises and the block catches its own name.
        name = str(node.get("name", ""))
        body = [n for n in (node.get("body") or []) if isinstance(n, dict)]
        once = all(d == 0 for d in leaves_in(body, name)) and not loop_exits_in(body)
        stack = getattr(be, "_v16_blocks", [])
        be._v16_blocks = stack
        stack.append((name, once))
        if once:
            be.emit_line(f"for _p42_once in (0,):  # block {name}")
        else:
            be.emit_line(f"try:  # block {name}")
        be.indent += 1
        if body:
            be.emit_block(body)
        else:
            be.emit_line("pass")
        be.indent -= 1
        if not once:
            be.emit_line("except _P42Leave as _p42_leave:")
            be.emit_line(f"    if _p42_leave.args[0] != {json.dumps(name)}:")
            be.emit_line("        raise")
        stack.pop()
        return True
    if op == "leave":
        name = str(node.get("name", ""))
        for open_name, once in reversed(getattr(be, "_v16_blocks", [])):
            if open_name == name:
                be.emit_line("break" if once else f"raise _P42Leave({json.dumps(name)})")
                return True
        be.diagnostics.warn("LEAVE outside a BLOCK named " + name)
        be.diagnostics.unresolved_impls.append("v16:leave " + name)
        be.emit_line("raise RuntimeError(" + json.dumps("Plan42 LEAVE outside a BLOCK named " + name) + ")")
        return True
    if op == "import_from":
        module = "." * int(node.get("level") or 0) + str(node.get("module") or "")
        parts = []
        for x in node.get("names") or []:
            if x == "*":
                parts.append("*")
            else:
                parts.append(str(x.get("name")) + (" as " + _ident(x["as"]) if x.get("as") else ""))
        be.emit_line(("lazy " if node.get("lazy") else "") + f"from {module} import {', '.join(parts)}")      # dev23: lazy
        return True
    if op == "expr" and isinstance(node.get("expr", node.get("value")), dict) \
            and str(node.get("expr", node.get("value")).get("op", "")).lower() in {"yield", "yield_from", "await"}:
        text = be.expr(node.get("expr", node.get("value")))
        be.emit_line(text[1:-1])                     # a statement needs no parentheses
        return True
    if op == "for_each" and node.get("vars"):
        names = ", ".join(_ident(v) for v in node["vars"]) + ("," if len(node["vars"]) == 1 else "")
        iter_value = node.get("iter_expr", node.get("in", {"op": "literal", "value": []}))
        be.emit_line(f"for {names} in {be.expr(iter_value)}:")
        be.indent += 1
        body = node.get("body") if isinstance(node.get("body"), list) else []
        if body:
            be.emit_block([n for n in body if isinstance(n, dict)])
        else:
            be.emit_line("pass")
        be.indent -= 1
        return True
    if op == "struct" and node.get("union"):
        # 1.6: a union -- one live member; see _P42Union
        fields = struct_fields(node)
        name = _ident(node.get("name", "Record"))
        be.emit_line(f"class {name}(_P42Union):")
        be.indent += 1
        be.emit_line("_p42_fields = (" + "".join(json.dumps(f["name"]) + ", " for f in fields) + ")")
        be.emit_line("_p42_defaults = {" + ", ".join(json.dumps(f["name"]) + ": (lambda: " + py_field_default(be, f) + ")" for f in fields) + "}")
        be.indent -= 1
        return True
    if op == "struct":
        fields = struct_fields(node)
        name = _ident(node.get("name", "Record"))
        be.emit_line(f"class {name}(_P42Record):")
        be.indent += 1
        be.emit_line("_p42_fields = (" + "".join(json.dumps(f["name"]) + ", " for f in fields) + ")")
        be.emit_line()
        params = "".join(f", {_ident(f['name'])}=None" for f in fields)
        be.emit_line(f"def __init__(self{params}):")
        be.indent += 1
        if not fields:
            be.emit_line("pass")
        for f in fields:
            fname = _ident(f["name"])
            be.emit_line(f"self.{fname} = {py_field_default(be, f)} if {fname} is None else {fname}")
        be.indent -= 1
        be.indent -= 1
        return True
    if op == "assign":
        target = node.get("target", node.get("name"))
        value = node.get("expr", node.get("value"))
        is_copy = isinstance(value, dict) and str(value.get("op", "")).lower() == "copy"
        is_deref = isinstance(target, dict) and str(target.get("op", "")).lower() == "deref"
        if not is_copy and not is_deref:
            return False
        if is_deref:
            ptr = be.expr(target.get("ptr"))
            if is_copy:
                be.emit_line(f"_p42_store({ptr}, _p42_value_assign(_p42_deref({ptr}), {be.expr(value.get('expr'))}))")
            else:
                be.emit_line(f"_p42_store({ptr}, {be.expr(value)})")
            return True
        place = _py_target(be, target)
        be.emit_line(f"{place} = _p42_value_assign({place}, {be.expr(value.get('expr'))})")
        return True
    return False


def py_field_default(be: Any, f: dict[str, Any]) -> str:
    if "default" in f:
        return be.expr(f["default"])
    typ = str(f.get("type", "any"))
    structs = program_structs(be.program.spec)
    if typ in structs:
        one = f"{_ident(typ)}()"
    elif typ in {"int", "float"}:
        one = "0" if typ == "int" else "0.0"
    elif typ == "str":
        one = "''"
    elif typ == "bool":
        one = "False"
    else:
        one = "None"
    if f.get("count") is not None:
        return f"[{one} for _ in range({int(f['count'])})]"
    if typ == "list":
        return "[]"
    if typ == "dict":
        return "{}"
    return one


def variadic(node: dict[str, Any]) -> list[str]:
    """Parameters of a routine or method that take the rest of the
    arguments (param_kinds: vararg, kwarg) -- 1.5."""
    kinds = node.get("param_kinds") if isinstance(node.get("param_kinds"), dict) else {}
    return [str(k) for k, v in kinds.items() if v in {"vararg", "kwarg"}]


def py_param_list(node: dict[str, Any], names: list[Any], rendered: list[str]) -> list[str]:
    """Python parameter texts with *rest, **options and the keyword-only
    marker (param_kinds, 1.5).  Before dev20 def f(*rest) was lowered as
    def f(rest)."""
    kinds = node.get("param_kinds") if isinstance(node.get("param_kinds"), dict) else {}
    if not kinds:
        return rendered
    out: list[str] = []
    star_seen = False
    for name, text in zip(names, rendered):
        kind = kinds.get(str(name))
        if kind != "posonly" and out_posonly(out, kinds, names):
            out.append("/")
        if kind == "posonly":
            out.append(text)
        elif kind == "vararg":
            out.append("*" + text)
            star_seen = True
        elif kind == "kwarg":
            out.append("**" + text)
        elif kind == "kwonly":
            if not star_seen:
                out.append("*")
                star_seen = True
            out.append(text)
        else:
            out.append(text)
    if out_posonly(out, kinds, names):
        out.append("/")
    return out


def out_posonly(out: list[str], kinds: dict[str, Any], names: list[Any]) -> bool:
    """1.8: the "/" goes after the last positional-only parameter, once."""
    written = [n for n in names[:len([x for x in out if x not in ("/", "*")])]]
    return bool(written) and "/" not in out and kinds.get(str(written[-1])) == "posonly"


def py_enter(be: Any, routine: dict[str, Any]) -> None:
    """Called after a routine's (or method's) def line: record its locals and
    emit an accessor pair for each local variable whose address is taken."""
    stack = getattr(be, "_v14_stack", [])
    stack.append((getattr(be, "_v14_locals", None), getattr(be, "_v16_blocks", [])))
    be._v14_stack = stack
    be._v16_blocks = []                      # 1.6: a LEAVE does not reach a block outside its routine
    locals_ = local_names(routine)
    be._v14_locals = locals_
    for name in sorted(addressed_names(routine.get("body")) & locals_):
        ident = _ident(name)
        if name not in {str(p) for p in (routine.get("params") or [])}:
            # nonlocal needs the name bound in this routine before the accessor
            be.emit_line(f"{ident} = None")
        be.emit_line(f"def _p42_g_{ident}():")
        be.emit_line(f"    return {ident}")
        be.emit_line(f"def _p42_s_{ident}(_p42_v):")
        be.emit_line(f"    nonlocal {ident}")
        be.emit_line(f"    {ident} = _p42_v")
        be.emit_line(f"_p42_r_{ident} = _P42Var(_p42_g_{ident}, _p42_s_{ident})")


def py_leave(be: Any) -> None:
    stack = getattr(be, "_v14_stack", [])
    be._v14_locals, be._v16_blocks = stack.pop() if stack else (None, [])


def py_module_tail(be: Any) -> None:
    """Accessors for module-level variables whose address a routine takes."""
    for name in sorted(getattr(be, "_v14_global_refs", set())):
        ident = _ident(name)
        be.emit_line(f"def _p42_gg_{ident}():")
        be.emit_line(f"    return {ident}")
        be.emit_line(f"def _p42_gs_{ident}(_p42_v):")
        be.emit_line(f"    global {ident}")
        be.emit_line(f"    {ident} = _p42_v")
        be.emit_line(f"_p42_gr_{ident} = _P42Var(_p42_gg_{ident}, _p42_gs_{ident})")
        be.emit_line()


def py_lib_call(be: Any, node: dict[str, Any]) -> Optional[str]:
    lib = LIBRARY.get(str(node.get("name", "")))
    if lib is None:
        return None
    args = [be.expr(x) for x in (node.get("args") or [])]
    if not lib["min"] <= len(args) <= lib["max"]:
        return _py_fail(be, f"{node.get('name')} with {len(args)} argument(s)")
    return lib["py"](args)


# ===========================================================================
# Rexx lowering (bits and C integer arithmetic: ooRexx and Classic Rexx)
# ===========================================================================
# Bodies only; the backend adds "name: procedure" or "::routine name".
# 16 bytes of two's complement carry any integer below 2**126 in size.
REXX_INT_HELPERS: dict[str, list[str]] = {
    "p42_bits": [
        "parse arg kind, a, b, width, signed",
        "numeric digits 40",
        "if \\datatype(a, 'W') | (b \\== '' & \\datatype(b, 'W')) then call p42_raise 'TypeError', 'bitwise operation on a value that is not a whole number'",
        "if abs(a) >= 2 ** 126 then call p42_raise 'OverflowError', 'bitwise operand too large'",
        "select",
        "    when kind == 'and' then r = c2d(bitand(d2c(a, 16), d2c(b, 16)), 16)",
        "    when kind == 'or' then r = c2d(bitor(d2c(a, 16), d2c(b, 16)), 16)",
        "    when kind == 'xor' then r = c2d(bitxor(d2c(a, 16), d2c(b, 16)), 16)",
        "    when kind == 'not' then r = -a - 1",
        "    otherwise do",
        "        if b < 0 then call p42_raise 'ValueError', 'shift by a negative count'",
        "        if kind == 'shl' then do",
        "            if width == '' & b > 100 then call p42_raise 'OverflowError', 'shift result too large'",
        "            if b > 126 then r = 0",
        "            else r = a * 2 ** b",
        "        end",
        "        else do",
        "            if b > 126 then b = 126",
        "            r = a % (2 ** b)",
        "            if a < 0 & r * (2 ** b) \\= a then r = r - 1",
        "        end",
        "    end",
        "end",
        "if width \\== '' then return p42_wrap(r, width, signed)",
        "if abs(r) >= 2 ** 126 then call p42_raise 'OverflowError', 'bitwise result too large'",
        "return r",
    ],
    "p42_wrap": [
        "parse arg n, width, signed",
        "numeric digits 60",
        "if \\datatype(n, 'W') then call p42_raise 'TypeError', 'wrap of a value that is not a whole number'",
        "m = 2 ** width",
        "r = n // m",
        "if r < 0 then r = r + m",
        "if signed \\== 0 & r >= m / 2 then r = r - m",
        "return r",
    ],
    "p42_trunc_div": [
        "parse arg a, b",
        "if b = 0 then call p42_raise 'ZeroDivisionError', 'trunc_div by zero'",
        "return a % b",
    ],
    "p42_trunc_mod": [
        "parse arg a, b",
        "if b = 0 then call p42_raise 'ZeroDivisionError', 'trunc_mod by zero'",
        "return a // b",
    ],
}


def rexx_int_expr(be: Any, value: dict[str, Any]) -> Optional[str]:
    """Rexx text of a bits/cint node (both Rexx backends), or None."""
    op = str(value.get("op", "")).lower()
    if op in BIT_BINARY or op == "bit_not":
        kind = {"bit_and": "and", "bit_or": "or", "bit_xor": "xor", "bit_not": "not", "shl": "shl", "shr": "shr"}[op]
        a = be.expr(value.get("left") if op != "bit_not" else value.get("value", value.get("expr")))
        b = be.expr(value.get("right")) if op != "bit_not" else "''"
        if value.get("width") is not None:
            return f"p42_bits('{kind}', {a}, {b}, {int(value['width'])}, {1 if value.get('signed', True) else 0})"
        return f"p42_bits('{kind}', {a}, {b}, '', 1)"
    if op == "wrap":
        return f"p42_wrap({be.expr(value.get('expr'))}, {int(value.get('width', 64))}, {1 if value.get('signed', True) else 0})"
    if op == "trunc_div":
        return f"p42_trunc_div({be.expr(value.get('left'))}, {be.expr(value.get('right'))})"
    if op == "trunc_mod":
        return f"p42_trunc_mod({be.expr(value.get('left'))}, {be.expr(value.get('right'))})"
    return None


def rexx_do_while(be: Any, node: dict[str, Any]) -> bool:
    """DO_WHILE on both Rexx backends: DO UNTIL tests after the body, and
    ITERATE goes to the test."""
    if str(node.get("op", "")).lower() != "do_while":
        return False
    stop = {"op": "not", "value": node.get("cond"), "expr": node.get("cond")}
    be.emit_line("do until " + be.expr(be._cond(stop)))
    be.indent += 1
    be.emit_block([n for n in (node.get("body") or []) if isinstance(n, dict)])
    be.indent -= 1
    be.emit_line("end")
    return True


def rexx_block(be: Any, node: dict[str, Any], *, oorexx: bool) -> bool:
    """BLOCK and LEAVE (1.6).  ooRexx: a labelled DO group and LEAVE with
    its label.  Classic Rexx has no label on DO: the block is a loop that
    runs once, named by its control variable -- so a BREAK or CONTINUE that
    goes to a loop outside the block cannot pass through it (refused)."""
    op = str(node.get("op", "")).lower()
    if op not in {"block", "leave"}:
        return False
    label = "p42_blk_" + re.sub(r"[^A-Za-z0-9_]", "_", str(node.get("name", "")))
    stack = getattr(be, "_v16_blocks", [])
    be._v16_blocks = stack
    if op == "leave":
        if label not in stack:
            be.emit_line("call p42_unresolved_impl " + be._quote_text("LEAVE outside a BLOCK named " + str(node.get("name", ""))))
            be.diagnostics.unresolved_impls.append("v16:leave " + str(node.get("name", "")))
        else:
            be.emit_line("leave " + label)
        return True
    body = [n for n in (node.get("body") or []) if isinstance(n, dict)]
    if not oorexx and loop_exits_in(body):
        be.emit_line("call p42_unresolved_impl " + be._quote_text("block " + str(node.get("name", "")) + ": a break or continue passes through it"))
        be.diagnostics.unresolved_impls.append("v16:block with a break or continue through it")
        return True
    be.emit_line(f"do label {label}" if oorexx else f"do {label} = 1 to 1")
    be.indent += 1
    stack.append(label)
    be.emit_block(body)
    stack.pop()
    be.indent -= 1
    be.emit_line("end")
    return True


def rexx_int_helpers(spec: Any, *, oorexx: bool) -> list[str]:
    need = needs(spec)
    names: list[str] = []
    if "bits" in need:
        names += ["p42_bits", "p42_wrap"]
    if "cint" in need:
        names += ["p42_trunc_div", "p42_trunc_mod"]
    lines: list[str] = []
    for name in names:
        if oorexx:
            lines.append(f"::routine {name}")
        else:
            lines.append(f"{name}:")
            lines.append("    procedure")
        lines.extend("    " + text for text in REXX_INT_HELPERS[name])
        lines.append("")
    return lines


# ===========================================================================
# ooRexx lowering
# ===========================================================================
ORX_VERSION_METHODS = [
    "::method module_version class",
    "    return '0.1-dev19'",
    "::method module_lastChanged class",
    "    return '2026-12-22'",
]

ORX_RUNTIME: dict[str, list[str]] = {
    "ptr": [
        "::class P42Var",
        "::attribute v",
        "::method init",
        "    expose v",
        "    use arg v = .nil",
        *ORX_VERSION_METHODS,
        "",
        "::class P42Ptr",
        "::attribute kind",
        "::attribute block",
        "::attribute key",
        "::method init",
        "    expose kind block key",
        "    use arg kind, block, key",
        *ORX_VERSION_METHODS,
        "::method load",
        "    expose kind block key",
        "    if kind == 'elem' then do",
        "        if key < 0 | key >= block~items then call p42_raise 'IndexError', 'Plan42 pointer outside its list'",
        "        return block[key + 1]",
        "    end",
        "    if kind == 'attr' then return block~send(key)",
        "    return block~v",
        "::method store",
        "    expose kind block key",
        "    use arg value",
        "    if kind == 'elem' then do",
        "        if key < 0 | key >= block~items then call p42_raise 'IndexError', 'Plan42 pointer outside its list'",
        "        block[key + 1] = value",
        "    end",
        "    else if kind == 'attr' then block~send(key || '=', value)",
        "    else block~v = value",
        "::method sameBlock",
        "    expose kind block",
        "    use arg other",
        "    if other == .nil then return 0",
        "    if \\other~isA(.P42Ptr) then return 0",
        "    if other~kind \\== kind then return 0",
        "    return other~block~identityHash == block~identityHash",
        "::method '='",
        "    expose key",
        "    use arg other",
        "    if \\self~sameBlock(other) then return 0",
        "    return other~key == key",
        "::method '\\='",
        "    use arg other",
        "    return \\(self = other)",
        "::method '=='",
        "    use arg other",
        "    return self = other",
        "::method '\\=='",
        "    use arg other",
        "    return \\(self = other)",
        "::method order",
        "    expose kind key",
        "    use arg other",
        "    if \\self~sameBlock(other) then call p42_raise 'TypeError', 'Plan42 pointers into different objects cannot be ordered'",
        "    if kind \\== 'elem' then call p42_raise 'TypeError', 'Plan42 pointers into different objects cannot be ordered'",
        "    return key - other~key",
        "::method '<'",
        "    use arg other",
        "    return self~order(other) < 0",
        "::method '<='",
        "    use arg other",
        "    return self~order(other) <= 0",
        "::method '>'",
        "    use arg other",
        "    return self~order(other) > 0",
        "::method '>='",
        "    use arg other",
        "    return self~order(other) >= 0",
        "",
        "::routine p42_ptr_check",
        "    use arg ptr, what",
        "    if ptr == .nil then call p42_raise 'ValueError', 'Plan42' what 'of nil'",
        "    if ptr~isA(.P42Ptr) then return 1",
        "    call p42_raise 'TypeError', 'Plan42' what 'of a value that is not a pointer'",
        "",
        "::routine p42_deref",
        "    use arg ptr",
        "    call p42_ptr_check ptr, 'dereference'",
        "    return ptr~load",
        "",
        "::routine p42_store",
        "    use arg ptr, value",
        "    call p42_ptr_check ptr, 'store'",
        "    ptr~store(value)",
        "    return .nil",
        "",
        "::routine p42_ptr_offset",
        "    use arg ptr, count",
        "    call p42_ptr_check ptr, 'offset'",
        "    if ptr~kind \\== 'elem' then do",
        "        if count = 0 then return ptr",
        "        call p42_raise 'TypeError', 'Plan42 pointer arithmetic needs a pointer into a list'",
        "    end",
        "    return .P42Ptr~new('elem', ptr~block, ptr~key + count)",
        "",
        "::routine p42_ptr_diff",
        "    use arg a, b",
        "    call p42_ptr_check a, 'difference'",
        "    return a~order(b)",
        "",
    ],
    "rec": [
        "::class P42Record",
        *ORX_VERSION_METHODS,
        "::method p42_fields",
        "    return .array~new",
        "",
        "::routine p42_copy",
        "    use arg value",
        "    if value == .nil then return value",
        "    if value~isA(.P42Record) then do",
        "        new = value~class~new",
        "        if value~hasMethod('P42_LIVE') then do",
        "            if value~p42_live \\== .nil then new~p42_set(value~p42_live, p42_copy(value~p42_value))",
        "            return new",
        "        end",
        "        do f over value~p42_fields",
        "            new~send(f || '=', p42_copy(value~send(f)))",
        "        end",
        "        return new",
        "    end",
        "    if value~isA(.Array) then do",
        "        new = .array~new",
        "        do i = 1 to value~items",
        "            new~append(p42_copy(value[i]))",
        "        end",
        "        return new",
        "    end",
        "    return value",
        "",
        "::routine p42_value_assign",
        "    use arg old, value",
        "    same = 0",
        "    if old \\== .nil then do",
        "        if value \\== .nil then do",
        "            if old~isA(.P42Record) then do",
        "                if value~isA(.P42Record) then do",
        "                    if old~class~id == value~class~id then same = old~identityHash \\== value~identityHash",
        "                end",
        "            end",
        "        end",
        "    end",
        "    if \\same then return p42_copy(value)",
        "    if old~hasMethod('P42_LIVE') then do",
        "        old~p42_live = .nil",
        "        old~p42_value = .nil",
        "        if value~p42_live \\== .nil then old~p42_set(value~p42_live, p42_copy(value~p42_value))",
        "        return old",
        "    end",
        "    do f over old~p42_fields",
        "        old~send(f || '=', p42_copy(value~send(f)))",
        "    end",
        "    return old",
        "",
    ],
    "union": [
        "::class P42Union subclass P42Record",
        *ORX_VERSION_METHODS,
        "::attribute p42_live",
        "::attribute p42_value",
        "::method init",
        "    self~p42_live = .nil",
        "    self~p42_value = .nil",
        "    if arg() > 0 then self~p42_set(self~p42_fields[1], arg(1))",
        "::method p42_get",
        "    use arg name",
        "    if self~p42_live == .nil then do",
        "        self~p42_live = name",
        "        self~p42_value = self~p42_default(name)",
        "    end",
        "    else if self~p42_live \\== name then raise syntax 93.900 array('Plan42 union' self~class~id || ': member' name 'read while' self~p42_live 'is the live member')",
        "    return self~p42_value",
        "::method p42_set",
        "    use arg name, value",
        "    self~p42_live = name",
        "    self~p42_value = value",
        "",
    ],
    "func": [
        "::routine p42_invoke",
        "    use arg callee, args",
        "    if callee \\== .nil then if callee~isA(.Routine) then do",
        "        callee~callWith(args)",
        "        if var('RESULT') then return result",
        "        return .nil",
        "    end",
        "    call p42_raise 'TypeError', 'Plan42 invoke of a value that is not a routine'",
        "",
    ],
    "obj": [
        "::routine p42_getattr",
        "    use arg obj, name, default",
        "    if obj~hasMethod(name) then return obj~send(name)",
        "    if arg(3, 'E') then return default",
        "    call p42_raise 'AttributeError', name",
        "",
        "::routine p42_setattr",
        "    use arg obj, name, value",
        "    obj~send(name || '=', value)",
        "    return .nil",
        "",
    ],
    "alloc": [
        "::routine p42_alloc",
        "    use arg typ, count",
        "    if count < 0 then call p42_raise 'ValueError', 'Plan42 alloc of a negative count'",
        "    return .P42Ptr~new('elem', p42_filled(count, typ), 0)",
        "",
        "::routine p42_free",
        "    use arg ptr",
        "    if ptr == .nil then return .nil",
        "    ok = 0",
        "    if ptr~isA(.P42Ptr) then if ptr~kind == 'elem' then ok = ptr~key = 0",
        "    if \\ok then call p42_raise 'TypeError', 'Plan42 free of a pointer that alloc did not give'",
        "    ptr~block~empty",
        "    return .nil",
        "",
    ],
    "unpack": [
        "::routine p42_unpack",
        "    use arg value, count",
        "    items = p42_iter(value)",
        "    if items~items \\= count then call p42_raise 'ValueError', 'unpack needs' count 'values, got' items~items",
        "    return items",
        "",
    ],
}

# ooRexx library routines.  Each entry: lines of the routine body after
# "::routine name"; "needs" lists other entries it calls.
ORX_WS = "' ' || '090a0b0c0d'x"
ORX_LIB: dict[str, dict[str, Any]] = {
    "p42_text": {"body": [
        "use arg s, what",
        "if s == .nil then call p42_raise 'TypeError', what 'needs text, got nil'",
        "if \\s~isA(.String) then call p42_raise 'TypeError', what 'needs text'",
        "return s",
    ]},
    "p42_list": {"body": [
        "use arg l, what",
        "if l == .nil then call p42_raise 'TypeError', what 'needs a list, got nil'",
        "if \\l~isA(.Array) then call p42_raise 'TypeError', what 'needs a list'",
        "return l",
    ]},
    "p42_map": {"body": [
        "use arg d, what",
        "if d == .nil then call p42_raise 'TypeError', what 'needs a dictionary, got nil'",
        "if \\d~isA(.Directory) then call p42_raise 'TypeError', what 'needs a dictionary'",
        "return d",
    ]},
    "p42_same": {"body": [
        "use arg a, b",
        "if a == .nil | b == .nil then return a == b",
        "if a~isA(.String) & b~isA(.String) then do",
        "    if datatype(a, 'N') & datatype(b, 'N') then return a = b",
        "    return a == b",
        "end",
        "return a = b",
    ]},
    # 1.11: the lines of a file inside PLAN42_FILE_ROOT
    "p42_f_path": {"needs": ["p42_f_real"], "body": [
        "use arg path",
        "root = value('PLAN42_FILE_ROOT', , 'ENVIRONMENT')",
        "if root == '' then call p42_raise 'RuntimeError', 'no file folder: set PLAN42_FILE_ROOT'",
        "if path == .nil then call p42_raise 'TypeError', 'a file path needs text, got nil'",
        "if left(path, 1) == '/' | pos('/../', '/' || path || '/') > 0 then call p42_raise 'ValueError', 'path leaves the folder:' path",
        "base = p42_f_real(root)",
        "if base == '' then call p42_raise 'FileNotFoundError', 'file not found:' root",
        "full = p42_f_real(base || '/' || path)",
        "if full == '' then call p42_raise 'FileNotFoundError', 'file not found:' path",
        "if full \\== base & left(full, length(strip(base, 'T', '/')) + 1) \\== strip(base, 'T', '/') || '/' then",
        "    call p42_raise 'ValueError', 'path leaves the folder:' path",
        "return full",
    ]},
    "p42_f_quote": {"body": [
        "use arg s",
        "return \"'\" || s~changeStr(\"'\", \"'\\''\") || \"'\"",
    ]},
    "p42_f_real": {"needs": ["p42_f_quote"], "body": [
        "use arg name",
        "out = .array~new",
        "err = .array~new",
        "cmd = 'realpath -m --' p42_f_quote(name)",
        "address system cmd with output using (out) error using (err)",
        "if rc <> 0 | out~items <> 1 then return ''",
        "return out[1]",
    ]},
    "p42_f_file": {"needs": ["p42_f_path"], "body": [
        "use arg path",
        "full = p42_f_path(path)",
        "out = .array~new",
        "cmd = 'if test -e' p42_f_quote(full) '; then if test -f' p42_f_quote(full) '; then echo file; else echo other; fi; else echo none; fi'",
        "address system cmd with output using (out)",
        "if out~items <> 1 | out[1] == 'none' then call p42_raise 'FileNotFoundError', 'file not found:' path",
        "if out[1] \\== 'file' then call p42_raise 'PermissionError', 'file not readable:' path",
        "return full",
    ]},
    "p42_f_read_text": {"needs": ["p42_f_file", "p42_f_utf8"], "body": [
        "use arg path",
        "stream = .stream~new(p42_f_file(path))",
        "if stream~open('read shared') \\== 'READY:' then call p42_raise 'PermissionError', 'file not readable:' path",
        "n = stream~chars",
        "text = ''",
        "if n > 0 then text = stream~charin(1, n)",
        "stream~close",
        "if \\ p42_f_utf8(text) then call p42_raise 'ValueError', 'not UTF-8:' path",
        "return text",
    ]},
    "p42_f_open": {"needs": ["p42_f_file", "p42_f_utf8"], "body": [
        "use arg path",
        "return .P42FileLines~new(p42_f_file(path), path)",
    ], "classes": [
        "::class P42FileLines",
        "::method init",
        "    expose stream name",
        "    use arg full, name",
        "    stream = .stream~new(full)",
        "    if stream~open('read shared') \\== 'READY:' then call p42_raise 'PermissionError', 'file not readable:' name",
        "::method more",
        "    expose stream",
        "    return stream~lines > 0",
        "::method next",
        "    expose stream name",
        "    line = stream~linein",
        "    if \\ p42_f_utf8(line) then call p42_raise 'ValueError', 'not UTF-8:' name",
        "    return line",
        "::method close",
        "    expose stream",
        "    stream~close",
        "",
    ]},
    "p42_f_utf8": {"body": [
        "use arg s",
        "if verify(s, xrange('00'x, '7F'x)) == 0 then return .true",
        "i = 1",
        "n = length(s)",
        "do while i <= n",
        "    b = c2d(substr(s, i, 1))",
        "    select",
        "        when b < 128 then do; more = 0; low = 0; end",
        "        when b >= 194 & b <= 223 then do; more = 1; low = 128; code = b - 192; end",
        "        when b >= 224 & b <= 239 then do; more = 2; low = 2048; code = b - 224; end",
        "        when b >= 240 & b <= 244 then do; more = 3; low = 65536; code = b - 240; end",
        "        otherwise return .false",
        "    end",
        "    if i + more > n then return .false",
        "    do k = 1 to more",
        "        x = c2d(substr(s, i + k, 1))",
        "        if x < 128 | x > 191 then return .false",
        "        code = code * 64 + x - 128",
        "    end",
        "    if more > 0 then do",
        "        if code < low | code > 1114111 | (code >= 55296 & code <= 57343) then return .false",
        "    end",
        "    i = i + more + 1",
        "end",
        "return .true",
    ]},
    "p42_f_exists": {"needs": ["p42_f_path", "p42_f_quote"], "body": [
        "use arg path",
        "out = .array~new",
        "cmd = 'if test -e' p42_f_quote(p42_f_path(path)) '; then echo 1; else echo 0; fi'",
        "address system cmd with output using (out)",
        "return out~items == 1 & out[1] == '1'",
    ]},
    "p42_f_write_text": {"needs": ["p42_f_path", "p42_f_quote"], "body": [
        "use arg path, text, replace = 0",
        "if text == .nil then call p42_raise 'TypeError', 'write_text needs text, got nil'",
        "if \\ text~isA(.String) then call p42_raise 'TypeError', 'write_text needs text'",
        "if replace \\== 0 & replace \\== 1 then call p42_raise 'TypeError', 'write_text: replace is true or false'",
        "full = p42_f_path(path)",
        "out = .array~new",
        "err = .array~new",
        "parent = left(full, lastpos('/', full) - 1)",
        "cmd = 'if test -d' p42_f_quote(full) '; then echo folder; elif test ! -d' p42_f_quote(parent) '; then echo nofolder; else echo ok; fi'",
        "address system cmd with output using (out) error using (err)",
        "if out~items <> 1 then call p42_raise 'PermissionError', 'file not writable:' path",
        "if out[1] == 'folder' then call p42_raise 'PermissionError', 'file not writable:' path",
        "if out[1] == 'nofolder' then call p42_raise 'FileNotFoundError', 'folder not found:' path",
        "if \\ replace then do",
        "    cmd = 'set -C; : >' p42_f_quote(full)",
        "    address system cmd with output using (out) error using (err)",
        "    if rc <> 0 then do",
        "        cmd = 'test -e' p42_f_quote(full)",
        "        address system cmd",
        "        if rc == 0 then call p42_raise 'FileExistsError', 'file exists:' path",
        "        call p42_raise 'PermissionError', 'file not writable:' path",
        "    end",
        "end",
        "stream = .stream~new(full)",
        "if stream~open('write replace') \\== 'READY:' then call p42_raise 'PermissionError', 'file not writable:' path",
        "if length(text) > 0 then do",
        "    if stream~charout(text) <> 0 then call p42_raise 'PermissionError', 'file not writable:' path",
        "end",
        "stream~close",
        "return .nil",
    ]},
    "p42_f_cell": {"body": [
        "use arg x",
        "if x == .nil then call p42_raise 'TypeError', 'write_tsv: a cell is nil'",
        "if \\x~isA(.String) then call p42_raise 'TypeError', 'write_tsv: a cell is not a single value'",
        "if pos('09'x, x) > 0 | pos('0a'x, x) > 0 | pos('0d'x, x) > 0 then",
        "    call p42_raise 'ValueError', 'write_tsv: a cell has a tab or a line end'",
        "return x",
    ]},
    "p42_f_write_tsv": {"needs": ["p42_f_cell", "p42_f_write_text"], "body": [
        "use arg path, rows, replace = 0",
        "out = .mutablebuffer~new",
        "if rows~isA(.Directory) then do",
        "    keys = rows~allIndexes",
        "    numbers = .true",
        "    do k over keys",
        "        if \\datatype(k, 'N') then numbers = .false",
        "    end",
        "    if numbers then keys~sortWith(.NumericComparator~new)",
        "    else keys~sort",
        "    do k over keys",
        "        v = rows[k]",
        "        if v~isA(.Array) then do",
        "            joined = .mutablebuffer~new",
        "            do i = 1 to v~items",
        "                if i > 1 then joined~append(' ')",
        "                joined~append(p42_f_cell(v[i]))",
        "            end",
        "            v = joined~string",
        "        end",
        "        out~append(p42_f_cell(k), '09'x, p42_f_cell(v), '0a'x)",
        "    end",
        "end",
        "else if rows~isA(.Array) then do",
        "    do r over rows",
        "        if r~isA(.Array) then do",
        "            do i = 1 to r~items",
        "                if i > 1 then out~append('09'x)",
        "                out~append(p42_f_cell(r[i]))",
        "            end",
        "        end",
        "        else out~append(p42_f_cell(r))",
        "        out~append('0a'x)",
        "    end",
        "end",
        "else call p42_raise 'TypeError', 'write_tsv needs a list or a dict of rows'",
        "return p42_f_write_text(path, out~string, replace)",
    ]},
    "p42_f_stream_lines": {"needs": ["p42_f_open", "p42_f_utf8"], "body": [
        "use arg path",
        "source = p42_f_open(path)",
        "out = .array~new",
        "do while source~more",
        "    out~append(source~next)",
        "end",
        "source~close",
        "return out",
    ]},
    "p42_s_lower": {"needs": ["p42_text"], "body": ["use arg s", "return p42_text(s, 'lower')~lower"]},
    "p42_s_upper": {"needs": ["p42_text"], "body": ["use arg s", "return p42_text(s, 'upper')~upper"]},
    "p42_s_trim": {"needs": ["p42_text"], "body": [
        "use arg s, chars, mode",
        "call p42_text s, 'strip'",
        f"if chars == .nil then chars = {ORX_WS}",
        "i = 1",
        "n = s~length",
        "if mode \\== 'T' then do while i <= n",
        "    if chars~pos(s~subchar(i)) = 0 then leave",
        "    i = i + 1",
        "end",
        "if mode \\== 'L' then do while n >= i",
        "    if chars~pos(s~subchar(n)) = 0 then leave",
        "    n = n - 1",
        "end",
        "return s~substr(i, n - i + 1)",
    ]},
    "p42_s_strip": {"needs": ["p42_s_trim"], "body": ["use arg s, chars = .nil", "return p42_s_trim(s, chars, 'B')"]},
    "p42_s_lstrip": {"needs": ["p42_s_trim"], "body": ["use arg s, chars = .nil", "return p42_s_trim(s, chars, 'L')"]},
    "p42_s_rstrip": {"needs": ["p42_s_trim"], "body": ["use arg s, chars = .nil", "return p42_s_trim(s, chars, 'T')"]},
    "p42_s_split": {"needs": ["p42_text"], "body": [
        "use arg s, sep = .nil",
        "call p42_text s, 'split'",
        "a = .array~new",
        "if sep == .nil then do",
        "    t = s~translate('     ', '090a0b0c0d'x)",
        "    do i = 1 to t~words",
        "        a~append(t~word(i))",
        "    end",
        "    return a",
        "end",
        "if sep == '' then call p42_raise 'ValueError', 'empty separator'",
        "start = 1",
        "do forever",
        "    p = s~pos(sep, start)",
        "    if p = 0 then leave",
        "    a~append(s~substr(start, p - start))",
        "    start = p + sep~length",
        "end",
        "a~append(s~substr(start))",
        "return a",
    ]},
    "p42_s_splitlines": {"needs": ["p42_text"], "body": [
        "use arg s",
        "call p42_text s, 'splitlines'",
        "t = s~changeStr('0d0a'x, '0a'x)~changeStr('0d'x, '0a'x)",
        "a = .array~new",
        "if t == '' then return a",
        "if t~right(1) == '0a'x then t = t~left(t~length - 1)",
        "start = 1",
        "do forever",
        "    p = t~pos('0a'x, start)",
        "    if p = 0 then leave",
        "    a~append(t~substr(start, p - start))",
        "    start = p + 1",
        "end",
        "a~append(t~substr(start))",
        "return a",
    ]},
    "p42_s_join": {"needs": ["p42_text"], "body": [
        "use arg sep, items",
        "call p42_text sep, 'join'",
        "a = p42_iter(items)",
        "out = .MutableBuffer~new",
        "do i = 1 to a~items",
        "    if i > 1 then out~append(sep)",
        "    out~append(p42_text(a[i], 'join item'))",
        "end",
        "return out~string",
    ]},
    "p42_s_replace": {"needs": ["p42_text"], "body": [
        "use arg s, old, new",
        "call p42_text s, 'replace'",
        "if old == '' then call p42_raise 'ValueError', 'replace of an empty text is not carried'",
        "return s~changeStr(old, new)",
    ]},
    "p42_s_startswith": {"needs": ["p42_text"], "body": [
        "use arg s, p",
        "call p42_text s, 'startswith'",
        "if s~length < p~length then return 0",
        "return s~left(p~length) == p",
    ]},
    "p42_s_endswith": {"needs": ["p42_text"], "body": [
        "use arg s, p",
        "call p42_text s, 'endswith'",
        "if s~length < p~length then return 0",
        "return s~right(p~length) == p",
    ]},
    "p42_s_find": {"needs": ["p42_text"], "body": [
        "use arg s, sub",
        "call p42_text s, 'find'",
        "if sub == '' then return 0",
        "return s~pos(sub) - 1",
    ]},
    "p42_s_count": {"needs": ["p42_text"], "body": [
        "use arg s, sub",
        "call p42_text s, 'count'",
        "if sub == '' then return s~length + 1",
        "return s~countStr(sub)",
    ]},
    "p42_s_isdigit": {"needs": ["p42_text"], "body": [
        "use arg s", "call p42_text s, 'isdigit'", "if s == '' then return 0", "return s~verify('0123456789') = 0"]},
    "p42_s_isalpha": {"needs": ["p42_text"], "body": [
        "use arg s", "call p42_text s, 'isalpha'", "if s == '' then return 0",
        "return s~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz') = 0"]},
    "p42_s_isalnum": {"needs": ["p42_text"], "body": [
        "use arg s", "call p42_text s, 'isalnum'", "if s == '' then return 0",
        "return s~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789') = 0"]},
    "p42_s_isspace": {"needs": ["p42_text"], "body": [
        "use arg s", "call p42_text s, 'isspace'", "if s == '' then return 0", f"return s~verify({ORX_WS}) = 0"]},
    "p42_s_capitalize": {"needs": ["p42_text"], "body": [
        "use arg s", "call p42_text s, 'capitalize'", "if s == '' then return s",
        "return s~left(1)~upper || s~substr(2)~lower"]},
    "p42_s_zfill": {"needs": ["p42_text"], "body": [
        "use arg s, width",
        "call p42_text s, 'zfill'",
        "if s~length >= width then return s",
        "sign = ''",
        "if s~left(1) == '-' | s~left(1) == '+' then do",
        "    sign = s~left(1)",
        "    s = s~substr(2)",
        "end",
        "return sign || s~right(width - sign~length, '0')",
    ]},
    "p42_s_ljust": {"needs": ["p42_text"], "body": [
        "use arg s, width, fill = ' '", "call p42_text s, 'ljust'", "if s~length >= width then return s", "return s~left(width, fill)"]},
    "p42_s_rjust": {"needs": ["p42_text"], "body": [
        "use arg s, width, fill = ' '", "call p42_text s, 'rjust'", "if s~length >= width then return s", "return s~right(width, fill)"]},
    "p42_s_ord": {"needs": ["p42_text"], "body": [
        "use arg c",
        "call p42_text c, 'ord'",
        "if c~length \\= 1 then call p42_raise 'TypeError', 'ord needs one character'",
        "n = c~c2d",
        "if n > 127 then call p42_raise 'ValueError', 'ord above 127 is not carried on Rexx'",
        "return n",
    ]},
    "p42_c_bytes": {"body": [
        "use arg text",
        "codes = .array~new",
        "do i = 1 to length(text)",
        "    b = c2d(substr(text, i, 1))",
        "    if b > 127 then b = b - 256",
        "    codes~append(b)",
        "end",
        "codes~append(0)",
        "return .P42Ptr~new('elem', codes, 0)",
    ]},
    "p42_c_text": {"body": [
        "use arg p",
        "if p~isA(.String) then return p",
        "if p~isA(.P42Ptr) then do",
        "    if p~kind \\== 'elem' then call p42_raise 'TypeError', 'C text of a pointer that is not into a list'",
        "    block = p~block",
        "    i = p~key",
        "end",
        "else if p~isA(.Array) then do",
        "    block = p",
        "    i = 0",
        "end",
        "else call p42_raise 'TypeError', 'C text of a value that is not a char pointer'",
        "out = .mutableBuffer~new",
        "do forever",
        "    if i < 0 | i >= block~items then call p42_raise 'IndexError', 'C text with no 0 after it'",
        "    b = block[i + 1]",
        "    if \\datatype(b, 'W') then call p42_raise 'TypeError', 'C text of a list that is not char codes'",
        "    if b = 0 then leave",
        "    out~append(d2c((b + 256) // 256))",
        "    i = i + 1",
        "end",
        "return out~string",
    ]},
    "p42_s_chr": {"body": [
        "use arg n",
        "if \\datatype(n, 'W') then call p42_raise 'TypeError', 'chr needs a whole number'",
        "if n < 0 | n > 127 then call p42_raise 'ValueError', 'chr outside 0-127 is not carried on Rexx'",
        "return n~d2c",
    ]},
    "p42_l_append": {"needs": ["p42_list"], "body": ["use arg l, x", "call p42_list l, 'append'", "l~append(x)", "return .nil"]},
    "p42_l_extend": {"needs": ["p42_list"], "body": [
        "use arg l, other", "call p42_list l, 'extend'", "more = p42_iter(other)",
        "do i = 1 to more~items", "    l~append(more[i])", "end", "return .nil"]},
    "p42_l_insert": {"needs": ["p42_list"], "body": [
        "use arg l, pos, x",
        "call p42_list l, 'insert'",
        "n = l~items",
        "if pos < 0 then pos = n + pos",
        "if pos < 0 then pos = 0",
        "if pos > n then pos = n",
        "if pos = 0 then l~insert(x, .nil)",
        "else l~insert(x, pos)",
        "return .nil",
    ]},
    "p42_l_pop": {"needs": ["p42_list"], "body": [
        "use arg l, pos = (-1)",
        "call p42_list l, 'pop'",
        "n = l~items",
        "if n = 0 then call p42_raise 'IndexError', 'pop from an empty list'",
        "if pos < 0 then pos = n + pos",
        "if pos < 0 | pos >= n then call p42_raise 'IndexError', 'pop index out of range'",
        "v = l[pos + 1]",
        "l~delete(pos + 1)",
        "return v",
    ]},
    "p42_l_where": {"needs": ["p42_list", "p42_same"], "body": [
        "use arg l, x",
        "do i = 1 to l~items",
        "    if p42_same(l[i], x) then return i",
        "end",
        "return 0",
    ]},
    "p42_l_remove": {"needs": ["p42_l_where"], "body": [
        "use arg l, x", "call p42_list l, 'remove'", "i = p42_l_where(l, x)",
        "if i = 0 then call p42_raise 'ValueError', 'remove: value is not in the list'", "l~delete(i)", "return .nil"]},
    "p42_l_index": {"needs": ["p42_l_where"], "body": [
        "use arg l, x", "call p42_list l, 'index'", "i = p42_l_where(l, x)",
        "if i = 0 then call p42_raise 'ValueError', 'index: value is not in the list'", "return i - 1"]},
    "p42_l_count": {"needs": ["p42_list", "p42_same"], "body": [
        "use arg l, x", "call p42_list l, 'count'", "n = 0",
        "do i = 1 to l~items", "    if p42_same(l[i], x) then n = n + 1", "end", "return n"]},
    "p42_l_reverse": {"needs": ["p42_list"], "body": [
        "use arg l", "call p42_list l, 'reverse'", "n = l~items",
        "do i = 1 to n % 2", "    t = l[i]", "    l[i] = l[n + 1 - i]", "    l[n + 1 - i] = t", "end", "return .nil"]},
    "p42_l_kind": {"body": [
        "use arg a, what",
        "nums = 1",
        "do i = 1 to a~items",
        "    x = a[i]",
        "    if x == .nil then call p42_raise 'TypeError', what 'of nil'",
        "    if \\x~isA(.String) then call p42_raise 'TypeError', what 'needs numbers or text'",
        "    if \\datatype(x, 'N') then nums = 0",
        "end",
        "return nums",
    ]},
    "p42_l_sort": {"needs": ["p42_list", "p42_l_kind"], "body": [
        "use arg l",
        "call p42_list l, 'sort'",
        "if p42_l_kind(l, 'sort') then s = l~copy~stableSortWith(.P42NumberOrder~new)",
        "else s = l~copy~stableSortWith(.P42TextOrder~new)",
        "do i = 1 to s~items",
        "    l[i] = s[i]",
        "end",
        "return .nil",
    ], "classes": [
        "::class P42NumberOrder",
        *ORX_VERSION_METHODS,
        "::method compare",
        "    use arg a, b",
        "    if a < b then return -1",
        "    if a > b then return 1",
        "    return 0",
        "",
        "::class P42TextOrder",
        *ORX_VERSION_METHODS,
        "::method compare",
        "    use arg a, b",
        "    if a << b then return -1",
        "    if a >> b then return 1",
        "    return 0",
        "",
    ]},
    "p42_l_sorted": {"needs": ["p42_l_sort"], "body": [
        "use arg x", "l = p42_iter(x)~copy", "call p42_l_sort l", "return l"]},
    "p42_l_reversed": {"body": [
        "use arg x", "a = p42_iter(x)", "r = .array~new",
        "do i = a~items to 1 by -1", "    r~append(a[i])", "end", "return r"]},
    "p42_l_copy": {"body": ["use arg x", "return p42_iter(x)~copy"]},
    "p42_l_clear": {"needs": ["p42_list"], "body": ["use arg l", "call p42_list l, 'clear'", "l~empty", "return .nil"]},
    "p42_l_sum": {"body": [
        "use arg x", "a = p42_iter(x)", "t = 0",
        "do i = 1 to a~items",
        "    if \\datatype(a[i], 'N') then call p42_raise 'TypeError', 'sum of a value that is not a number'",
        "    t = t + a[i]",
        "end", "return t"]},
    "p42_l_min": {"needs": ["p42_l_kind"], "body": [
        "use arg x", "a = p42_iter(x)",
        "if a~items = 0 then call p42_raise 'ValueError', 'min of an empty collection'",
        "nums = p42_l_kind(a, 'min')", "r = a[1]",
        "do i = 2 to a~items",
        "    if nums then do", "        if a[i] < r then r = a[i]", "    end",
        "    else if a[i] << r then r = a[i]",
        "end", "return r"]},
    "p42_l_max": {"needs": ["p42_l_kind"], "body": [
        "use arg x", "a = p42_iter(x)",
        "if a~items = 0 then call p42_raise 'ValueError', 'max of an empty collection'",
        "nums = p42_l_kind(a, 'max')", "r = a[1]",
        "do i = 2 to a~items",
        "    if nums then do", "        if a[i] > r then r = a[i]", "    end",
        "    else if a[i] >> r then r = a[i]",
        "end", "return r"]},
    "p42_l_any": {"body": [
        "use arg x", "a = p42_iter(x)",
        "do i = 1 to a~items", "    if p42_truthy(a[i]) then return 1", "end", "return 0"]},
    "p42_l_all": {"body": [
        "use arg x", "a = p42_iter(x)",
        "do i = 1 to a~items", "    if \\p42_truthy(a[i]) then return 0", "end", "return 1"]},
    "p42_l_enumerate": {"body": [
        "use arg x, start = 0", "a = p42_iter(x)", "r = .array~new",
        "do i = 1 to a~items", "    r~append(.array~of(start + i - 1, a[i]))", "end", "return r"]},
    "p42_l_zip": {"body": [
        "use arg x, y", "a = p42_iter(x)", "b = p42_iter(y)", "r = .array~new",
        "do i = 1 to min(a~items, b~items)", "    r~append(.array~of(a[i], b[i]))", "end", "return r"]},
    "p42_d_get": {"needs": ["p42_map"], "body": [
        "use arg d, k, default = .nil", "call p42_map d, 'get'", "if d~hasIndex(k) then return d[k]", "return default"]},
    "p42_d_keys": {"needs": ["p42_map"], "body": ["use arg d", "call p42_map d, 'keys'", "return d~allIndexes"]},
    "p42_d_values": {"needs": ["p42_map"], "body": [
        "use arg d", "call p42_map d, 'values'", "r = .array~new",
        "do k over d~allIndexes", "    r~append(d[k])", "end", "return r"]},
    "p42_d_items": {"needs": ["p42_map"], "body": [
        "use arg d", "call p42_map d, 'items'", "r = .array~new",
        "do k over d~allIndexes", "    r~append(.array~of(k, d[k]))", "end", "return r"]},
    "p42_d_pop": {"needs": ["p42_map"], "body": [
        "use arg d, k, default",
        "call p42_map d, 'pop'",
        "if d~hasIndex(k) then do",
        "    v = d[k]",
        "    d~remove(k)",
        "    return v",
        "end",
        "if arg(3, 'E') then return default",
        "call p42_raise 'KeyError', k",
    ]},
    "p42_d_update": {"needs": ["p42_map"], "body": [
        "use arg d, other", "call p42_map d, 'update'", "call p42_map other, 'update'",
        "do k over other~allIndexes", "    d[k] = other[k]", "end", "return .nil"]},
    "p42_d_setdefault": {"needs": ["p42_map"], "body": [
        "use arg d, k, default", "call p42_map d, 'setdefault'",
        "if \\d~hasIndex(k) then d[k] = default", "return d[k]"]},
    "p42_d_copy": {"needs": ["p42_map"], "body": ["use arg d", "call p42_map d, 'copy'", "return d~copy"]},
    "p42_d_clear": {"needs": ["p42_map"], "body": ["use arg d", "call p42_map d, 'clear'", "d~empty", "return .nil"]},
    "p42_m_num": {"body": [
        "use arg x, what",
        "if x == .nil then call p42_raise 'TypeError', what 'of nil'",
        "if \\datatype(x, 'N') then call p42_raise 'TypeError', what 'of a value that is not a number'",
        "return x",
    ]},
    "p42_m_abs": {"needs": ["p42_m_num"], "body": ["use arg x", "return abs(p42_m_num(x, 'abs'))"]},
    "p42_m_min": {"needs": ["p42_m_num"], "body": [
        "r = p42_m_num(arg(1), 'min')",
        "do i = 2 to arg()", "    if p42_m_num(arg(i), 'min') < r then r = arg(i)", "end", "return r"]},
    "p42_m_max": {"needs": ["p42_m_num"], "body": [
        "r = p42_m_num(arg(1), 'max')",
        "do i = 2 to arg()", "    if p42_m_num(arg(i), 'max') > r then r = arg(i)", "end", "return r"]},
    "p42_m_floor": {"needs": ["p42_m_num"], "body": [
        "use arg x", "call p42_m_num x, 'floor'", "t = trunc(x)", "if t > x then t = t - 1", "return t"]},
    "p42_m_ceil": {"needs": ["p42_m_num"], "body": [
        "use arg x", "call p42_m_num x, 'ceil'", "t = trunc(x)", "if t < x then t = t + 1", "return t"]},
    "p42_m_gcd": {"body": [
        "use arg a, b",
        "if \\datatype(a, 'W') | \\datatype(b, 'W') then call p42_raise 'TypeError', 'gcd needs whole numbers'",
        "a = abs(a)", "b = abs(b)",
        "do while b \\= 0", "    t = a // b", "    a = b", "    b = t", "end", "return a"]},
}


def _orx_lib_closure(names: Iterable[str]) -> list[str]:
    seen: list[str] = []

    def add(name: str) -> None:
        if name in seen or name not in ORX_LIB:
            return
        for dep in ORX_LIB[name].get("needs", []):
            add(dep)
        seen.append(name)
    for n in names:
        add(n)
    return seen


def orx_send_routes(spec: Any) -> list[tuple[str, str, str, int]]:
    """(family letter, method name, routine, argument count) for every
    library method a spec's METHOD nodes may reach through p42_send."""
    routes: list[tuple[str, str, str, int]] = []
    for item in sorted(needs(spec)):
        if not item.startswith("send:"):
            continue
        method = item[5:]
        for fam, libname in sorted(LIB_METHODS[method].items()):
            lib = LIBRARY[libname]
            if not lib["orx"]:
                continue
            for n in range(lib["min"] - 1, lib["max"]):
                routes.append((fam, method, lib["orx"], n))
    return routes


def orx_runtime(spec: Any) -> list[str]:
    """ooRexx routines and classes a spec's 1.4 nodes need."""
    need = needs(spec)
    lines: list[str] = []
    lines.extend(rexx_int_helpers(spec, oorexx=True))
    for key in ("ptr", "rec", "union", "func", "obj", "unpack", "alloc"):
        if key in need:
            lines.extend(ORX_RUNTIME[key])
    routines = [LIBRARY[item[4:]]["orx"] for item in sorted(need) if item.startswith("lib:") and LIBRARY[item[4:]]["orx"]]
    routes = orx_send_routes(spec)
    routines += [r[2] for r in routes]
    classes: list[str] = []
    for name in _orx_lib_closure(routines):
        entry = ORX_LIB[name]
        lines.append(f"::routine {name}")
        lines.extend("    " + text for text in entry["body"])
        lines.append("")
        classes.extend(entry.get("classes", []))
    if "send" in need:
        lines.append("::routine p42_send")
        lines.append("    use arg obj, name, args")
        lines.append("    fam = ''")
        lines.append("    if obj == .nil then call p42_raise 'AttributeError', 'nil has no method' name")
        lines.append("    if obj~isA(.String) then fam = 'S'")
        lines.append("    else if obj~isA(.Array) then fam = 'L'")
        lines.append("    else if obj~isA(.Directory) then fam = 'D'")
        lines.append("    n = args~items")
        lines.append("    select")
        for fam, method, routine, n in routes:
            call_args = ", ".join(["obj"] + [f"args[{i + 1}]" for i in range(n)])
            if routine == "p42_s_join":       # the receiver of join is the separator
                call_args = "obj, args[1]"
            lines.append(f"        when fam == '{fam}' & name == '{method}' & n = {n} then return {routine}({call_args})")
        lines.append("        otherwise nop")
        lines.append("    end")
        lines.append("    if fam \\== '' then call p42_raise 'AttributeError', 'Plan42 library has no method' name 'with' n 'argument(s) for this value'")
        lines.append("    obj~sendWith(name, args)")
        lines.append("    if var('RESULT') then return result")
        lines.append("    return .nil")
        lines.append("")
    lines.extend(classes)
    return lines


def _orx_fail(be: Any, what: str) -> str:
    be.diagnostics.warn("Plan42 1.4 node refused on ooRexx: " + what)
    be.diagnostics.unresolved_impls.append("v14:" + what)
    return "p42_unresolved_impl(" + be._quote_text(what) + ")"


ORX_BUILTIN_CLASSES = {"dict": ".Directory"}


def orx_boxed(be: Any) -> set[str]:
    return getattr(be, "_v14_boxed", set())


def orx_addr_of(be: Any, target: Any) -> str:
    name = _name_of(target)
    if name is not None:
        if "." in name:
            obj, _, attr = name.rpartition(".")
            return f".P42Ptr~new('attr', {be.expr(obj)}, {be._quote_text(be.rexx_name(attr))})"
        if name in orx_boxed(be):
            return f".P42Ptr~new('cell', {be.rexx_name(name)}, 0)"
        return _orx_fail(be, "addr_of of a variable that is not local to the routine: " + name)
    if isinstance(target, dict):
        op = str(target.get("op", "")).lower()
        if op == "index":
            return f".P42Ptr~new('elem', {be.expr(target.get('collection', target.get('obj')))}, {be.expr(target.get('key', target.get('index')))})"
        if op == "attribute":
            attr = be.rexx_name(target.get("name", target.get("attr", "value")))
            return f".P42Ptr~new('attr', {be.expr(target.get('obj', target.get('on')))}, {be._quote_text(attr)})"
        if op == "deref":
            return be.expr(target.get("ptr"))
    return _orx_fail(be, "addr_of of a value that is not a place")


def _orx_args(be: Any, value: dict[str, Any]) -> str:
    items = [be.expr(x) for x in (value.get("args") or [])]
    return ".array~of(" + ", ".join(items) + ")" if items else ".array~new"


def orx_expr(be: Any, value: Any) -> Optional[str]:
    """ooRexx text of a 1.4 expression (or a 1.2 expression that 1.4
    changes: a boxed variable, a class used as a value, a library method),
    or None."""
    boxed = orx_boxed(be)
    name = _name_of(value)
    if name is not None:
        if name in boxed:
            return be.rexx_name(name) + "~v"
        if name in getattr(be, "_v14_classes", set()) and name not in getattr(be, "_v14_locals", set()):
            return "." + be.rexx_name(name)
        return None
    if not isinstance(value, dict):
        return None
    op = str(value.get("op", "")).lower()
    if op == "impl_use":
        return orx_lib_call(be, value)
    if op == "dict" and isinstance(value.get("entries"), list):
        # a dictionary display with computed keys or values (1.2 section 7.2;
        # the ooRexx backend had no form for it)
        parts: list[str] = []
        for item in value["entries"]:
            if isinstance(item, dict):
                parts.append(be.expr(item.get("key")))
                parts.append(be.expr(item.get("value")))
        return "p42_dict(" + ", ".join(parts) + ")"
    if op == "method" and str(value.get("name", "")) in LIB_METHODS and not value.get("kwargs"):
        return f"p42_send({be.expr(value.get('obj', value.get('on')))}, {be._quote_text(str(value.get('name')))}, {_orx_args(be, value)})"
    if op == "new" and str(value.get("class", value.get("name", ""))) in getattr(be, "_v14_structs", set()) and not value.get("kwargs"):
        args = ", ".join(be.expr(x) for x in (value.get("args") or []))
        return f".{be.rexx_name(value.get('class', value.get('name')))}~new({args})"
    if op not in EXPRESSION_OPS:
        return None
    if value.get("kwargs"):
        return None                      # the backend's keyword refusal
    text = rexx_int_expr(be, value)
    if text is not None:
        return text
    if op == "addr_of":
        return orx_addr_of(be, value.get("target"))
    if op == "deref":
        return f"p42_deref({be.expr(value.get('ptr'))})"
    if op == "ptr_offset":
        return f"p42_ptr_offset({be.expr(value.get('ptr'))}, {be.expr(value.get('offset'))})"
    if op == "ptr_diff":
        return f"p42_ptr_diff({be.expr(value.get('left'))}, {be.expr(value.get('right'))})"
    if op == "sizeof":
        if isinstance(value.get("bytes"), int) and not isinstance(value.get("bytes"), bool):
            return str(int(value["bytes"]))
        return _orx_fail(be, "sizeof without a recorded size: " + str(value.get("type")))
    if op == "copy":
        return f"p42_copy({be.expr(value.get('expr'))})"
    if op == "func_ref":
        return f".context~package~findRoutine({be._quote_text(be.rexx_name(value.get('name')).upper())})"
    if op == "invoke":
        return f"p42_invoke({be.expr(value.get('callee'))}, {_orx_args(be, value)})"
    if op == "alloc":
        return f"p42_alloc({be._quote_text(str(value.get('type', '')))}, {be.expr(value.get('count'))})"
    if op in {"spread", "slice_step"} or op in PY_ONLY_16:
        return _orx_fail(be, op + " has no ooRexx form")
    if op == "is_instance":
        cls = value.get("class")
        names = [cls] if isinstance(cls, str) else list(cls or [])
        obj = be.expr(value.get("obj"))
        tests = []
        for n in names:
            if n in getattr(be, "_v14_classes", set()):
                tests.append(f"{obj}~isA(.{be.rexx_name(n)})")
            elif n in ORX_BUILTIN_CLASSES:
                tests.append(f"{obj}~isA({ORX_BUILTIN_CLASSES[n]})")
            else:
                # numbers and text are one type on Rexx, and list, tuple and
                # set are all arrays: the test cannot be answered
                return _orx_fail(be, "is_instance of a class ooRexx cannot tell apart: " + str(n))
        return "(" + " | ".join(tests) + ")"
    if op == "has_attr":
        return f"{be.expr(value.get('obj'))}~hasMethod({be.expr(value.get('name'))})"
    if op == "get_attr":
        extra = f", {be.expr(value.get('default'))}" if "default" in value else ""
        return f"p42_getattr({be.expr(value.get('obj'))}, {be.expr(value.get('name'))}{extra})"
    if op == "type_of":
        return f"{be.expr(value.get('expr'))}~class"
    if op == "super_call":
        raw = str(value.get("name", ""))
        method = "init" if raw == "__init__" else be.rexx_name(raw)
        args = ", ".join(be.expr(x) for x in (value.get("args") or []))
        return f"self~{method}:super({args})" if args else f"self~{method}:super"
    return None


def orx_lib_call(be: Any, node: dict[str, Any]) -> Optional[str]:
    name = str(node.get("name", ""))
    lib = LIBRARY.get(name)
    if lib is None:
        return None
    if name in be.program.impls or name in be.program.routines:
        return None
    args = [be.expr(x) for x in (node.get("args") or [])]
    if not lib["orx"] or not lib["min"] <= len(args) <= lib["max"]:
        return _orx_fail(be, f"{name} with {len(args)} argument(s)")
    return f"{lib['orx']}({', '.join(args)})"


def orx_store(be: Any, target: Any, value_text: str) -> bool:
    """Emit an assignment to a boxed variable or through a pointer."""
    name = _name_of(target) if not isinstance(target, dict) or str(target.get("op", "")).lower() == "var" else None
    if name is not None and name in orx_boxed(be):
        be.emit_line(f"{be.rexx_name(name)}~v = {value_text}")
        return True
    if isinstance(target, dict) and str(target.get("op", "")).lower() == "deref":
        be.emit_line(f"call p42_store {be.expr(target.get('ptr'))}, {value_text}")
        return True
    return False


def _orx_assign_any(be: Any, target: Any, value_text: str) -> None:
    if orx_store(be, target, value_text):
        return
    name = _name_of(target)
    if name is not None and "." in name:
        # a.b.c = v is a message a~b~c = v (rexx_name would have made one
        # local variable a_b_c of it, silently)
        obj, _, attr = name.rpartition(".")
        be.emit_line(f"{be.expr(obj)}~{be.rexx_name(attr)} = {value_text}")
        return
    if isinstance(target, dict):
        be.emit_structured_assign(target, value_text)
    else:
        be.emit_line(f"{be.rexx_name(target)} = {value_text}")


def orx_stmt(be: Any, node: dict[str, Any]) -> bool:
    """Emit a 1.4 statement on ooRexx (or a 1.2 statement that 1.4 changes).
    Returns False when the node is not handled here."""
    op = str(node.get("op", "")).lower()
    boxed = orx_boxed(be)
    if op == "declare" and str(node.get("name", "")) in boxed:
        value = node.get("value", node.get("expr"))
        rendered = be.default_for_type(node.get("type")) if value is None else be.expr(value)
        be.emit_line(f"{be.rexx_name(node.get('name'))}~v = {rendered}")
        return True
    if op == "assign":
        target = node.get("target", node.get("name"))
        value = node.get("expr", node.get("value"))
        is_copy = isinstance(value, dict) and str(value.get("op", "")).lower() == "copy"
        is_deref = isinstance(target, dict) and str(target.get("op", "")).lower() == "deref"
        tname = _name_of(target) if not isinstance(target, dict) or str(target.get("op", "")).lower() == "var" else None
        dotted = tname is not None and "." in tname
        if not (is_copy or is_deref or dotted or (tname is not None and tname in boxed)):
            return False
        if is_copy:
            current = be.expr(target) if not is_deref else f"p42_deref({be.expr(target.get('ptr'))})"
            value_text = f"p42_value_assign({current}, {be.expr(value.get('expr'))})"
        else:
            value_text = be.expr(value)
        _orx_assign_any(be, target, value_text)
        return True
    if op == "unpack":
        targets = node.get("targets") or []
        be.loop_counter = getattr(be, "loop_counter", 0) + 1
        tmp = f"__p42_u{be.loop_counter}"
        be.emit_line(f"{tmp} = p42_unpack({be.expr(node.get('value'))}, {len(targets)})")
        for i, t in enumerate(targets):
            _orx_assign_any(be, t, f"{tmp}[{i + 1}]")
        return True
    if op == "for_each" and node.get("vars"):
        names = list(node["vars"])
        be.loop_counter = getattr(be, "loop_counter", 0) + 1
        item = f"__p42_e{be.loop_counter}"
        tmp = f"__p42_u{be.loop_counter}"
        coll = be.expr(node.get("iter_expr", node.get("in", node.get("collection", {"op": "list", "items": []}))))
        be.emit_line(f"do {item} over p42_iter({coll})")
        be.indent += 1
        be.emit_line(f"{tmp} = p42_unpack({item}, {len(names)})")
        for i, n in enumerate(names):
            _orx_assign_any(be, n, f"{tmp}[{i + 1}]")
        be.emit_block([n for n in (node.get("body") or []) if isinstance(n, dict)])
        be.indent -= 1
        be.emit_line("end")
        return True
    if op == "set_attr":
        be.emit_line(f"call p42_setattr {be.expr(node.get('obj'))}, {be.expr(node.get('name'))}, {be.expr(node.get('value'))}")
        return True
    if op == "free":
        be.emit_line(f"call p42_free {be.expr(node.get('ptr'))}")
        return True
    if rexx_do_while(be, node):
        return True
    if rexx_block(be, node, oorexx=True):            # 1.6
        return True
    if op == "import_from":
        be.emit_line("call p42_unresolved_impl " + be._quote_text("import_from has no ooRexx form"))
        be.diagnostics.unresolved_impls.append("v16:import_from")
        return True
    if op == "raise_value":
        be.emit_line("call p42_unresolved_impl " + be._quote_text("raise_value has no ooRexx form"))
        be.diagnostics.unresolved_impls.append("v14:raise_value")
        return True
    if op == "impl_use" and str(node.get("name", "")) in LIBRARY:
        call = orx_lib_call(be, node)
        if call is None:
            return False
        result = node.get("result")
        _orx_assign_any(be, result if result else "__p42_discard", call)
        return True
    if op == "expr":
        inner = node.get("expr", node.get("value"))
        if not isinstance(inner, dict):
            return False
        inner_op = str(inner.get("op", "")).lower()
        if inner_op == "super_call" and not inner.get("kwargs"):
            be.emit_line(orx_expr(be, inner) or "nop")       # a message instruction
            return True
        if (inner_op == "method" and str(inner.get("name", "")) in LIB_METHODS and not inner.get("kwargs")) \
                or inner_op in {"invoke", "impl_use"} and (inner_op != "impl_use" or str(inner.get("name", "")) in LIBRARY):
            text = orx_expr(be, inner)
            if text is None:
                return False
            # a bare function call would be run as a host command
            be.emit_line(f"__p42_discard = {text}")
            return True
    return False


def orx_struct(be: Any, node: dict[str, Any]) -> None:
    """A STRUCT node as an ooRexx class with one attribute per field."""
    fields = struct_fields(node)
    name = be.rexx_name(node.get("name", "Record"))
    if node.get("union"):
        # 1.6: a union -- one live member; see P42Union
        be.emit_line(f"::class {name} subclass P42Union")
        be.emit_line("::method p42_fields")
        be.emit_line("    return .array~of(" + ", ".join(be._quote_text(be.rexx_name(f["name"]).upper()) for f in fields) + ")" if fields else "    return .array~new")
        be.emit_line("::method p42_default")
        be.emit_line("    use arg name")
        for f in fields:
            be.emit_line(f"    if name == {be._quote_text(be.rexx_name(f['name']).upper())} then return {orx_field_default(be, f)}")
        be.emit_line("    return .nil")
        for f in fields:
            fname = be.rexx_name(f["name"])
            be.emit_line(f"::method {fname}")
            be.emit_line(f"    return self~p42_get({be._quote_text(fname.upper())})")
            be.emit_line(f"::method '{fname.upper()}='")
            be.emit_line("    use arg value")
            be.emit_line(f"    self~p42_set({be._quote_text(fname.upper())}, value)")
        be.emit_line()
        return
    be.emit_line(f"::class {name} subclass P42Record")
    for f in fields:
        be.emit_line(f"::attribute {be.rexx_name(f['name'])}")
    be.emit_line("::method p42_fields")
    be.emit_line("    return .array~of(" + ", ".join(be._quote_text(be.rexx_name(f["name"])) for f in fields) + ")" if fields else "    return .array~new")
    be.emit_line("::method init")
    if fields:
        be.emit_line("    use arg " + ", ".join(f"a{i + 1} = .nil" for i in range(len(fields))))
    for i, f in enumerate(fields):
        fname = be.rexx_name(f["name"])
        be.emit_line(f"    if a{i + 1} == .nil then self~{fname} = {orx_field_default(be, f)}")
        be.emit_line(f"    else self~{fname} = a{i + 1}")
    be.emit_line()


def orx_field_default(be: Any, f: dict[str, Any]) -> str:
    if "default" in f:
        return be.expr(f["default"])
    typ = str(f.get("type", "any"))
    if typ in getattr(be, "_v14_structs", set()):
        one = f".{be.rexx_name(typ)}~new"
    elif typ in {"int", "float", "bool"}:
        one = "0"
    elif typ == "str":
        one = "''"
    else:
        one = ".nil"
    if f.get("count") is not None:
        return f"p42_filled({int(f['count'])}, {be._quote_text(typ)})"
    if typ == "list":
        return ".array~new"
    if typ == "dict":
        return ".directory~new"
    return one


def orx_filled_routine(be: Any, spec: Any) -> list[str]:
    """p42_filled(count, type): a list of count default values (a struct
    field that is an array)."""
    structs = sorted(program_structs(spec))
    used = any(f.get("count") is not None for n in _walk(spec) if str(n.get("op", "")).lower() == "struct" for f in struct_fields(n))
    used = used or "alloc" in needs(spec)
    if not used:
        return []
    lines = ["::routine p42_filled", "    use arg count, typ", "    a = .array~new", "    do i = 1 to count", "        select"]
    for s in structs:
        lines.append(f"            when typ == {be._quote_text(s)} then a~append(.{be.rexx_name(s)}~new)")
    lines += ["            when typ == 'int' | typ == 'float' | typ == 'bool' then a~append(0)",
              "            when typ == 'str' then a~append('')",
              "            otherwise a~append(.nil)", "        end", "    end", "    return a", ""]
    return lines


def orx_enter(be: Any, routine: dict[str, Any]) -> None:
    """Called after a routine's (or method's) USE ARG: every local variable
    whose address is taken lives in a P42Var for the whole routine."""
    locals_ = local_names(routine)
    be._v14_locals = locals_
    params = {str(p) for p in (routine.get("params") or [])}
    why = routine_refusal(routine, "ooRexx")     # dev21: also decorators and async
    if why:
        # e.g. USE ARG would bind one argument to a parameter that takes the rest
        be.emit_line("call p42_unresolved_impl " + be._quote_text(why))
        be.diagnostics.unresolved_impls.append("v14:variadic parameter" if variadic(routine) else "v16:" + why)
    boxed = addressed_names(routine.get("body")) & locals_
    be._v14_boxed = boxed
    for name in sorted(boxed):
        rn = be.rexx_name(name)
        be.emit_line(f"{rn} = .P42Var~new({rn})" if name in params else f"{rn} = .P42Var~new")
    # a loop variable cannot live in a P42Var (DO assigns it directly)
    for n in _walk(routine.get("body")):
        if str(n.get("op", "")).lower() in {"for_each", "for_range"} and str(n.get("var", "")) in boxed:
            be.emit_line("call p42_unresolved_impl 'addr_of of a loop variable: " + str(n.get("var")).replace("'", "") + "'")
            be.diagnostics.unresolved_impls.append("v14:addr_of loop variable")


def routine_refusal(node: dict[str, Any], target: str) -> Optional[str]:
    """dev21: why a target cannot carry a routine or method at all (it then
    refuses when called), or None."""
    if target == "python3":
        return None
    name = str(node.get("name", ""))
    if variadic(node):
        return "variadic parameter: " + ", ".join(variadic(node))
    if node.get("decorators"):
        return f"routine {name}: decorators have no {target} form"
    if "async" in [str(x).lower() for x in (node.get("flags") or [])]:
        return f"routine {name}: async has no {target} form"
    return None


def orx_program_refusals(spec: Any) -> list[str]:
    """dev21: classes ooRexx cannot carry as written.  A class directive
    cannot refuse, so the program does, before anything runs."""
    out: list[str] = []
    nodes = spec.get("nodes") if isinstance(spec, dict) and isinstance(spec.get("nodes"), list) else []
    for n in nodes:
        if not isinstance(n, dict) or str(n.get("op", "")).lower() != "class":
            continue
        name = str(n.get("name", ""))
        if n.get("decorators"):
            out.append(f"class {name}: decorators have no ooRexx form")
        parents = [x for x in (n.get("parents") or []) if x and str(x) != "object"]
        if len(parents) > 1:
            out.append(f"class {name}: {len(parents)} parent classes (ooRexx SUBCLASS takes one)")
        meta = n.get("python") if isinstance(n.get("python"), dict) else {}
        if isinstance(meta.get("keywords"), dict) and meta["keywords"]:
            out.append(f"class {name}: class keywords ({', '.join(sorted(meta['keywords']))}) have no ooRexx form")
    return out


def orx_leave(be: Any) -> None:
    be._v14_boxed = set()
    be._v14_locals = set()
    be._v16_blocks = []


def orx_prepare(be: Any) -> None:
    be._v14_classes = program_classes(be.program.spec)
    be._v14_structs = program_structs(be.program.spec)
    be._v14_boxed = set()
    be._v14_locals = set()


# ===========================================================================
# Compatibility
# ===========================================================================
def annotation_only(node: Any) -> bool:
    """1.7: a DECLARE with bind false: x: T, which binds nothing."""
    return isinstance(node, dict) and str(node.get("op", "")).lower() == "declare" and node.get("bind") is False


def numeric_unary(value: Any) -> Any:
    """1.7: a copy of a spec with NEG as 0 - x and POS as x, for every target
    but python3, where the operands are numbers."""
    if isinstance(value, list):
        return [numeric_unary(v) for v in value]
    if not isinstance(value, dict):
        return value
    op = str(value.get("op", "")).lower()
    if op == "neg":
        return {"op": "sub", "left": {"op": "literal", "value": 0}, "right": numeric_unary(value.get("value"))}
    if op == "pos":
        return numeric_unary(value.get("value"))
    return {k: numeric_unary(v) for k, v in value.items()}


def target_issue(node: dict[str, Any], target: str) -> Optional[tuple[str, str, str]]:
    """(kind, severity, reason) when a target cannot carry a 1.4 node (or
    carries it with a caveat), else None."""
    op = str(node.get("op", "")).lower()
    if op in OPS_17:
        return None                        # every target: see numeric_unary
    if op == "output" and node.get("stream", "stdout") == "stderr" and target == "classicrexx":
        return ("refused_statement", "high", "Classic Rexx has no portable name for standard error (loud refusal emitted)")
    if op in {"routine", "method"} and variadic(node) and target != "python3":
        return ("refused_statement", "high", f"{target} does not carry parameters that take the rest of the arguments: " + ", ".join(variadic(node)))
    if op == "for_each" and node.get("vars") and target not in {"python3", "oorexx"}:
        return ("refused_statement", "high", f"{target} has no form for for_each over several variables (loud refusal emitted)")
    if op in {"routine", "method", "class"} and node.get("decorators") and target != "python3":
        return ("refused_statement", "high", f"{target} has no form for a decorator on {op} {node.get('name', '')} (loud refusal emitted)")
    if op in {"routine", "method"} and "async" in [str(x).lower() for x in (node.get("flags") or [])] and target != "python3":
        return ("refused_statement", "high", f"{target} has no form for an async {op} (loud refusal emitted)")
    if op == "block" and target == "classicrexx" and loop_exits_in(node.get("body")):
        return ("refused_statement", "high", "Classic Rexx cannot pass a break or continue through a block (loud refusal emitted)")
    if op == "struct" and target not in {"python3", "oorexx"}:
        return ("refused_statement", "high", f"{target} has no record form for struct (loud refusal emitted)")
    if op == "method" and str(node.get("name", "")) in LIB_METHODS and target == "oorexx":
        return None
    if op not in ALL_OPS:
        return None
    supported = {"python3": PYTHON_OPS, "oorexx": OOREXX_OPS, "classicrexx": CLASSIC_REXX_OPS}.get(target, set())
    kind = "refused_statement" if op in STATEMENT_OPS else "refused_expression"
    if op not in supported:
        return (kind, "high", f"{target} has no form for {op} (loud refusal emitted)")
    if op == "sizeof":
        if not isinstance(node.get("bytes"), int):
            return (kind, "high", "sizeof carries no size; only a C target could compute it")
        return ("abi_dependent", "low", f"sizeof({node.get('type')}) is the lift ABI's value {node.get('bytes')} ({node.get('abi', 'ABI not recorded')})")
    if op == "is_instance" and target == "oorexx":
        cls = node.get("class")
        names = [cls] if isinstance(cls, str) else list(cls or [])
        odd = [n for n in names if n in {"str", "int", "float", "bool", "list", "tuple", "set", "bytes", "object"}]
        if odd:
            return (kind, "high", "ooRexx cannot tell these classes apart: " + ", ".join(odd) + " (loud refusal emitted)")
    return None


def spec_table() -> list[dict[str, Any]]:
    """The library table for documents and --library."""
    rows = []
    for name in sorted(LIBRARY):
        lib = LIBRARY[name]
        rows.append({"name": name, "min_args": lib["min"], "max_args": lib["max"], "returns": lib["returns"], "doc": lib["doc"],
                     "python3": "native", "oorexx": "runtime_helper" if lib["orx"] else "refused"})
    return rows
