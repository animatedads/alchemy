#!/usr/bin/env python3
"""
py2plan42.py

Convert Python source into a Plan42 JSON program specification.

This tool is intentionally parse-only: it never imports or executes the input
program.  It translates the Python AST into the Plan42 core vocabulary where it
can, and preserves anything outside that vocabulary as explicit `impl` /
`impl_use` Python implementation blocks.

That means real Python remains representable while the structural parts still
become language-independent Plan42 nodes.
"""

from __future__ import annotations

import argparse
import ast
import textwrap
import hashlib
import json
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Iterable, Optional

PLAN42_SPEC_VERSION = "1.0"

CORE_OPS = {
    "declare", "assign", "const",
    "add", "sub", "mul", "div", "mod",
    "eq", "neq", "lt", "gt", "lte", "gte",
    "and", "or", "not",
    "concat", "index", "call", "method", "new", "nil", "literal",
    "if", "select", "while", "until", "for_each", "for_range",
    "break", "continue", "return",
    "output", "input", "read_file", "write_file",
    "routine", "class", "module",
    "try", "catch", "raise",
    "impl", "impl_use",
    # dev9 (Claude (Opus 5.5)): ops plan42c already implements
    "expr", "assert", "with", "pass", "delete", "import",
    "pow", "floordiv", "is", "is_not", "in", "slice", "ternary", "lambda",
    "list", "tuple", "set", "dict", "list_comp", "set_comp", "gen_expr", "dict_comp",
    "format", "attribute", "var", "cast", "len",
    # dev19 (node specification 1.4)
    "bit_and", "bit_or", "bit_xor", "bit_not", "shl", "shr",
    "unpack", "set_attr", "is_instance", "has_attr", "get_attr", "type_of", "super_call", "invoke", "func_ref",
    "spread", "slice_step", "raise_value",          # dev20 (1.5)
    "yield", "yield_from", "await", "walrus", "format_value", "import_from", "bytes", "ellipsis",   # dev21 (1.6)
    "neg", "pos",                                    # dev22 (1.7)
}

# dev19: the 1.4 library table (same directory; works under python3 -I)
sys.path.insert(0, str(Path(__file__).resolve().parent))
import plan42_v14 as v14  # noqa: E402

_IDENTIFIER_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")

# dev9: one operator table for binary and augmented operators
BINOP_MAP = {
    ast.Add: "add", ast.Sub: "sub", ast.Mult: "mul", ast.Div: "div", ast.Mod: "mod",
    ast.Pow: "pow", ast.FloorDiv: "floordiv",
}
# dev19 (node specification 1.4): bitwise operators
BITOP_MAP = {
    ast.BitAnd: "bit_and", ast.BitOr: "bit_or", ast.BitXor: "bit_xor", ast.LShift: "shl", ast.RShift: "shr",
}
# dev19: Python builtins with a library function of the same meaning:
# name -> (library leaf, fewest arguments, most arguments).  min and max are
# chosen by argument count (one collection, or two or more numbers).
#
# dev22: only where the library function's python3 form is the Python call
# itself.  reversed, enumerate and zip give lazy iterators (of tuples); the
# library functions give lists (of lists), so dev19 to dev21 lowered
# next(reversed(xs)) to a TypeError and zip over an infinite iterator to a
# list that never ends.  dict.keys, values and items give live views; the
# library functions give copies.  Found by running the targets' own tests on
# the lowering (harvest 0.1-dev6, p42h_behaviour.rex).
BUILTIN_LIB = {
    "abs": ("math.abs", 1, 1), "sum": ("list.sum", 1, 1), "sorted": ("list.sorted", 1, 1),
    "any": ("list.any", 1, 1), "all": ("list.all", 1, 1),
    "ord": ("string.ord", 1, 1), "chr": ("string.chr", 1, 1), "repr": ("string.repr", 1, 1),
}
# library functions a Python method on an evident receiver must not become
PY_NOT_FAITHFUL = {"preferred.list.reversed", "preferred.list.enumerate", "preferred.list.zip",
                   "preferred.dict.keys", "preferred.dict.values", "preferred.dict.items"}


def _py_library_method(attr: str, kind: Optional[str]) -> Optional[str]:
    """The library function a method on an evident text, list or dict
    receiver may become, or None (dev22: only one the python3 lowering writes
    back as the same call)."""
    lib = v14.LIB_METHODS.get(attr, {}).get(kind or "")
    return None if lib in PY_NOT_FAITHFUL else lib
CMP_MAP = {
    ast.Eq: "eq", ast.NotEq: "neq", ast.Lt: "lt", ast.LtE: "lte", ast.Gt: "gt", ast.GtE: "gte",
    ast.Is: "is", ast.IsNot: "is_not",
}


def _safe_unparse(node: ast.AST) -> str:
    """Return Python source for an AST node without executing anything."""
    try:
        return ast.unparse(node)
    except Exception:
        return f"<{node.__class__.__name__}>"


def _jsonable(value: Any) -> Any:
    """Convert an ast.literal_eval result into JSON-compatible data."""
    if value is None or isinstance(value, (str, int, float, bool)):
        return value
    if isinstance(value, bytes):
        return value.decode("utf-8", errors="backslashreplace")
    if isinstance(value, (list, tuple, set, frozenset)):
        return [_jsonable(v) for v in value]
    if isinstance(value, dict):
        out: dict[str, Any] = {}
        for k, v in value.items():
            if isinstance(k, str):
                key = k
            elif isinstance(k, (int, float, bool)) or k is None:
                key = json.dumps(k, ensure_ascii=False)
            else:
                key = str(k)
            out[key] = _jsonable(v)
        return out
    return str(value)


def _json_faithful(value: Any) -> bool:
    """dev21: a constant that JSON holds as it is: text, whole numbers,
    finite floats, booleans, None, lists of these, and dictionaries of
    these with text keys.  A tuple, a set, bytes, a complex number, Ellipsis
    and a dictionary with any other key are not."""
    if value is None or isinstance(value, (str, bool, int)):
        return True
    if isinstance(value, float):
        return value == value and value not in (float("inf"), float("-inf"))
    if isinstance(value, list):
        return all(_json_faithful(v) for v in value)
    if isinstance(value, dict):
        return all(isinstance(k, str) and _json_faithful(v) for k, v in value.items())
    return False


def _literal_value(node: ast.AST) -> tuple[bool, Any]:
    """A display of constants as one LITERAL, only when JSON holds it as it
    is.  Before dev21 every display of constants went through _jsonable: a
    tuple or a set became a list, b"x" became "x", and {1: v} became
    {"1": v}."""
    try:
        value = ast.literal_eval(node)
    except Exception:
        return False, None
    if not _json_faithful(value):
        return False, None
    return True, value


def _source_segment(source: str, node: ast.AST) -> str:
    seg = _source_segment_as_written(source, node)
    # dev22: an elif is an If node whose text starts at the keyword elif;
    # kept as a raw statement it must read "if" (dateutil _parsetz: the raw
    # text did not parse, and the python3 lowering lost the branch)
    if isinstance(node, ast.If) and seg.lstrip().startswith("elif") and not seg.lstrip()[4:5].isidentifier():
        lead = len(seg) - len(seg.lstrip())
        seg = seg[:lead] + seg[lead + 2:]
    return seg


def _source_segment_as_written(source: str, node: ast.AST) -> str:
    seg = ast.get_source_segment(source, node)
    if seg is None:
        return _safe_unparse(node)
    if "\n" in seg and isinstance(node, ast.stmt):
        # dev21: the first line starts at the statement, the others keep
        # the file's indentation.  Take the statement's own indentation off
        # every line, when what is left still parses.
        padded = ast.get_source_segment(source, node, padded=True)
        if padded is not None:
            relative = textwrap.dedent(padded)
            try:
                ast.parse(relative)
                return relative
            except SyntaxError:
                pass
    return seg


def _node_location(node: ast.AST) -> dict[str, int]:
    loc: dict[str, int] = {}
    for attr in ("lineno", "col_offset", "end_lineno", "end_col_offset"):
        value = getattr(node, attr, None)
        if isinstance(value, int):
            loc[attr] = value
    return loc


def _is_main_guard(stmt: ast.stmt) -> bool:
    """if __name__ == "__main__": main()  (and nothing else)."""
    if not isinstance(stmt, ast.If) or stmt.orelse:
        return False
    t = stmt.test
    if not (isinstance(t, ast.Compare) and len(t.ops) == 1 and isinstance(t.ops[0], ast.Eq)):
        return False
    names = {_safe_unparse(t.left), _safe_unparse(t.comparators[0])}
    if names != {"__name__", "'__main__'"}:
        return False
    return all(isinstance(b, ast.Expr) and isinstance(b.value, ast.Call)
               and isinstance(b.value.func, ast.Name) and b.value.func.id == "main"
               and not b.value.args for b in stmt.body)


def _is_text(node: Any) -> bool:
    """True when a converted expression is evidently a string."""
    if not isinstance(node, dict):
        return False
    op = node.get("op")
    if op == "literal":
        return isinstance(node.get("value"), str)
    if op in {"format", "concat"}:
        return True
    if op == "cast":
        return node.get("to") == "str"
    return False


def _is_dotted_name(node: ast.AST) -> bool:
    """a, a.b, a.b.c on plain names only."""
    while isinstance(node, ast.Attribute):
        node = node.value
    return isinstance(node, ast.Name)


def _is_simple_name_target(target: ast.AST) -> Optional[str]:
    if isinstance(target, ast.Name):
        return target.id
    return None


def _is_literal_const_assignment(stmt: ast.Assign | ast.AnnAssign) -> tuple[bool, Optional[str], Any]:
    if isinstance(stmt, ast.Assign):
        if len(stmt.targets) != 1:
            return False, None, None
        name = _is_simple_name_target(stmt.targets[0])
        value_node = stmt.value
    else:
        name = _is_simple_name_target(stmt.target)
        value_node = stmt.value
    if not name or value_node is None:
        return False, None, None
    ok, value = _literal_value(value_node)
    if not ok:
        return False, None, None
    # Constants are normally module-level names.  We avoid inventing const-ness
    # for ordinary local lower-case variables.
    if name.isupper() or name.startswith("__"):
        return True, name, value
    return False, None, None


def _docstring_stmt_index(body: list[ast.stmt]) -> int:
    if body and isinstance(body[0], ast.Expr) and isinstance(body[0].value, ast.Constant) and isinstance(body[0].value.value, str):
        return 1
    return 0


def _sanitize_module_name(value: str) -> str:
    stem = Path(value).stem if value else "ConvertedPythonModule"
    parts = re.split(r"[^A-Za-z0-9]+", stem)
    name = "".join(p[:1].upper() + p[1:] for p in parts if p)
    if not name:
        name = "ConvertedPythonModule"
    if name[0].isdigit():
        name = "M" + name
    return name


@dataclass
class ConversionStats:
    structural_nodes: int = 0
    impl_blocks: int = 0
    unsupported_statements: int = 0
    unsupported_expressions: int = 0
    warnings: list[str] = field(default_factory=list)

    def as_dict(self) -> dict[str, Any]:
        return {
            "structural_nodes": self.structural_nodes,
            "impl_blocks": self.impl_blocks,
            "unsupported_statements": self.unsupported_statements,
            "unsupported_expressions": self.unsupported_expressions,
            "warnings": self.warnings,
        }


class PythonToPlan42:
    """AST-to-Plan42 converter with explicit Python impl fallbacks."""

    def __init__(self, source: str, *, module_name: str, filename: str = "<stdin>") -> None:
        self.source = source
        self.filename = filename
        self.module_name = module_name
        self.impls: list[dict[str, Any]] = []
        self.impl_counter = 0
        self.stats = ConversionStats()

    def convert(self) -> dict[str, Any]:
        tree = ast.parse(self.source, filename=self.filename, type_comments=True)
        # dev9: classes defined in this module, so Name(...) on one is NEW
        self.module_classes = {n.name for n in ast.walk(tree) if isinstance(n, ast.ClassDef)}
        # dev19: every name the module binds anywhere.  A builtin (isinstance,
        # sorted ...) is mapped to its Plan42 node only when the module never
        # binds that name; a star import may bind anything.
        bindings: dict[str, int] = {}
        self.star_import = False
        for n in ast.walk(tree):
            names: list[str] = []
            if isinstance(n, ast.Name) and isinstance(n.ctx, (ast.Store, ast.Del)):
                names = [n.id]
            elif isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                names = [n.name]
            elif isinstance(n, ast.arg):
                names = [n.arg]
            elif isinstance(n, ast.alias):
                if n.name == "*":
                    self.star_import = True
                names = [(n.asname or n.name).split(".")[0]]
            elif isinstance(n, ast.ExceptHandler) and n.name:
                names = [n.name]
            elif isinstance(n, (ast.MatchAs, ast.MatchStar)) and n.name:
                names = [n.name]
            elif isinstance(n, ast.MatchMapping) and n.rest:
                names = [n.rest]
            elif isinstance(n, (ast.Global, ast.Nonlocal)):
                names = list(n.names)
            for name in names:
                bindings[name] = bindings.get(name, 0) + 1
        self.bound_names: set[str] = set(bindings)
        # a module-level def that nothing else in the module rebinds: a bare
        # reference to its name is that routine (FUNC_REF)
        self.module_functions = set() if self.star_import else {
            n.name for n in tree.body if isinstance(n, ast.FunctionDef) and bindings.get(n.name) == 1}
        self.scope_kinds: dict[str, str] = {}
        module_doc = ast.get_docstring(tree, clean=True) or "Python module converted into a Plan42 program specification."
        body = tree.body[_docstring_stmt_index(tree.body):]

        nodes: list[dict[str, Any]] = []
        entry_guard = False
        for stmt in body:
            # dev9: `if __name__ == "__main__": main()` is Python's entry idiom;
            # every Plan42 backend emits its own entry point for `main`, so the
            # guard is recorded, not converted (it ran main twice).
            if _is_main_guard(stmt):
                entry_guard = True
                continue
            converted = self.statement(stmt, top_level=True)
            nodes.extend(converted)

        all_nodes = self.impls + nodes
        spec = {
            "spec": PLAN42_SPEC_VERSION,
            "module": self.module_name,
            "description": module_doc,
            "source": {
                "language": "python3",
                "filename": self.filename,
                "docstring": ast.get_docstring(tree, clean=False),      # dev23: as written, or null
                "sha256": hashlib.sha256(self.source.encode("utf-8")).hexdigest(),
                "conversion": "structural where possible; python impl fallback where required",
            },
            "nodes": all_nodes,
            "conversion_stats": self.stats.as_dict(),
        }
        if entry_guard:
            spec["source"]["python_entry_guard"] = True
        # dev23 (1.8): the entry is explicit.  A Python module starts at main
        # only when its guard calls main(); otherwise it has no entry, and no
        # target may call main (py_lists.py defined main and never called it,
        # and every backend called it).
        spec["entry"] = "main" if entry_guard else None
        # dev19: a spec that uses a 1.4 node says so (plan42c before dev19
        # then refuses it instead of failing on an unknown node)
        spec["spec"] = v14.label_for(spec.get("nodes"), spec["spec"])
        has_main = any(isinstance(n, dict) and n.get("op") == "routine" and n.get("name") == "main" for n in spec["nodes"])
        if spec["entry"] is None and has_main and v14.spec_number(spec["spec"]) < (1, 8):
            spec["spec"] = "1.8"            # a reader before 1.8 would call that main
        validate_plan42_shape(spec)
        return spec

    # ------------------------------------------------------------------
    # Statement conversion
    # ------------------------------------------------------------------

    def statement(self, stmt: ast.stmt, *, top_level: bool = False) -> list[dict[str, Any]]:
        if isinstance(stmt, ast.Import):
            # dev23 (1.8): Python 3.15's lazy import (PEP 810)
            lazy = {"lazy": True} if getattr(stmt, "is_lazy", 0) else {}
            if len(stmt.names) == 1:
                alias = stmt.names[0]
                node = {"op": "import", "module": alias.name, **lazy, "python_location": _node_location(stmt)}
                if alias.asname:
                    node["as"] = alias.asname
                self.stats.structural_nodes += 1
                return [node]
            # dev21: import a, b as c  ->  one IMPORT each, in order
            out = []
            for alias in stmt.names:
                node = {"op": "import", "module": alias.name, **lazy, "python_location": _node_location(stmt)}
                if alias.asname:
                    node["as"] = alias.asname
                self.stats.structural_nodes += 1
                out.append(node)
            return out

        if isinstance(stmt, ast.ImportFrom):
            lazy = {"lazy": True} if getattr(stmt, "is_lazy", 0) else {}       # dev23 (1.8)
            if stmt.module and stmt.level == 0 and all(a.asname is None and a.name != "*" for a in stmt.names):
                self.stats.structural_nodes += 1
                return [{"op": "import", "module": stmt.module, "names": [a.name for a in stmt.names], **lazy, "python_location": _node_location(stmt)}]
            # dev21 (1.6, python3 only): relative, aliased and star imports
            names: list[Any] = ["*"] if any(a.name == "*" for a in stmt.names) else \
                [({"name": a.name, "as": a.asname} if a.asname else {"name": a.name}) for a in stmt.names]
            self.stats.structural_nodes += 1
            return [{"op": "import_from", "module": stmt.module or "", "level": stmt.level, "names": names, **lazy,
                     "python_location": _node_location(stmt)}]

        if isinstance(stmt, ast.FunctionDef):
            return [self.function_def(stmt, is_async=False)]

        if isinstance(stmt, ast.AsyncFunctionDef):
            return [self.function_def(stmt, is_async=True)]

        if isinstance(stmt, ast.ClassDef):
            return [self.class_def(stmt)]

        if isinstance(stmt, (ast.Assign, ast.AnnAssign)):
            is_const, name, value = _is_literal_const_assignment(stmt)
            if top_level and is_const and name is not None:
                node = {
                    "op": "const",
                    "name": name,
                    "value": value,
                    "business_purpose": "Module-level Python constant preserved from source.",
                    "python_location": _node_location(stmt),
                }
                self.stats.structural_nodes += 1
                return [node]
            return [self.assign_statement(stmt)]

        if isinstance(stmt, ast.AugAssign):
            node = self.aug_assign(stmt)
            return [node] if node is not None else [self.impl_statement(stmt, reason="Unsupported augmented assignment")]

        if isinstance(stmt, ast.Return):
            if stmt.value is None:
                node = {"op": "return", "python_location": _node_location(stmt)}
                self.stats.structural_nodes += 1
                return [node]
            expr = self.expr(stmt.value)
            if expr is None:
                return [self.impl_statement(stmt, reason="Return expression outside Plan42 core vocabulary")]
            node = {"op": "return", "expr": expr, "value": expr, "python_location": _node_location(stmt)}
            self.stats.structural_nodes += 1
            return [node]

        if isinstance(stmt, ast.If):
            cond = self.expr(stmt.test)
            if cond is None:
                return [self.impl_statement(stmt, reason="If condition outside Plan42 core vocabulary")]
            then_body = self.block(stmt.body)
            else_body = self.block(stmt.orelse) if stmt.orelse else []
            node = {
                "op": "if",
                "cond": cond,
                "then": then_body,
                "body": then_body,      # compatibility with older Plan42 PythonImplGenerator
                "else": else_body,
                "python_location": _node_location(stmt),
            }
            self.stats.structural_nodes += 1
            return [node]

        if isinstance(stmt, ast.While):
            if stmt.orelse:
                return [self.impl_statement(stmt, reason="Python while/else has no core Plan42 equivalent")]
            cond = self.expr(stmt.test)
            if cond is None:
                return [self.impl_statement(stmt, reason="While condition outside Plan42 core vocabulary")]
            node = {"op": "while", "cond": cond, "body": self.block(stmt.body), "python_location": _node_location(stmt)}
            self.stats.structural_nodes += 1
            return [node]

        if isinstance(stmt, ast.For):
            node = self.for_statement(stmt)
            return [node] if node is not None else [self.impl_statement(stmt, reason="For loop outside Plan42 core vocabulary")]

        if isinstance(stmt, ast.With):
            node = self.with_statement(stmt)
            return [node] if node is not None else [self.impl_statement(stmt, reason="With items outside Plan42 core vocabulary")]

        if isinstance(stmt, (ast.AsyncFor, ast.AsyncWith, ast.Match)):
            return [self.impl_statement(stmt, reason=f"{stmt.__class__.__name__} preserved as Python implementation")]

        if isinstance(stmt, ast.Try):
            node = self.try_statement(stmt)
            return [node] if node is not None else [self.impl_statement(stmt, reason="Try statement shape outside Plan42 core vocabulary")]

        if isinstance(stmt, ast.Raise):
            node = self.raise_statement(stmt)
            return [node] if node is not None else [self.impl_statement(stmt, reason="Raise shape outside Plan42 core vocabulary")]

        if isinstance(stmt, ast.Expr):
            out = self.expr_statement(stmt)
            return [out] if out is not None else [self.impl_statement(stmt, reason="Expression statement has no core Plan42 statement form")]

        if isinstance(stmt, ast.Break):
            self.stats.structural_nodes += 1
            return [{"op": "break", "python_location": _node_location(stmt)}]

        if isinstance(stmt, ast.Continue):
            self.stats.structural_nodes += 1
            return [{"op": "continue", "python_location": _node_location(stmt)}]

        if isinstance(stmt, ast.Pass):
            self.stats.structural_nodes += 1
            return [{"op": "pass", "python_location": _node_location(stmt)}]

        if isinstance(stmt, ast.Assert):
            cond = self.expr(stmt.test)
            if cond is None:
                return [self.impl_statement(stmt, reason="Assert condition outside Plan42 core vocabulary")]
            node = {"op": "assert", "cond": cond, "python_location": _node_location(stmt)}
            if stmt.msg is not None:
                msg = self.expr(stmt.msg)
                if msg is None:
                    return [self.impl_statement(stmt, reason="Assert message outside Plan42 core vocabulary")]
                node["message"] = msg
            self.stats.structural_nodes += 1
            return [node]

        if isinstance(stmt, ast.Delete):
            if len(stmt.targets) == 1:
                target = self.expr(stmt.targets[0])
                if target is not None:
                    self.stats.structural_nodes += 1
                    if isinstance(target, str):
                        return [{"op": "delete", "target": target, "python_location": _node_location(stmt)}]
                    return [{"op": "delete", "target": target, "python_location": _node_location(stmt)}]
            return [self.impl_statement(stmt, reason="Delete of several targets preserved as Python implementation")]

        if isinstance(stmt, (ast.Global, ast.Nonlocal)):
            return [self.impl_statement(stmt, reason=f"{stmt.__class__.__name__} preserved as Python implementation")]

        return [self.impl_statement(stmt, reason=f"Unsupported Python statement: {stmt.__class__.__name__}")]

    def block(self, body: list[ast.stmt]) -> list[dict[str, Any]]:
        start = _docstring_stmt_index(body)
        out: list[dict[str, Any]] = []
        for stmt in body[start:]:
            out.extend(self.statement(stmt, top_level=False))
        if not out:
            # Plan42 has no pass/noop.  Keep an explicit impl marker so empty
            # Python blocks stay representable and do not silently disappear.
            out.append(self.impl_inline("pass", reason="Empty Python block represented as pass"))
        return out

    # ------------------------------------------------------------------
    # dev19: which local variables are evidently text, a list or a dictionary
    # ------------------------------------------------------------------
    def is_builtin(self, name: str) -> bool:
        return not self.star_import and name not in self.bound_names

    def kind_of(self, node: ast.AST | None) -> Optional[str]:
        """'S' text, 'L' list, 'D' dictionary when the value of an expression
        is evidently one of them, else None.  Evident means: a literal, a
        display, a comprehension, str()/list()/dict()/sorted(), a library
        method on an evident receiver, or a local variable every binding of
        which is evident (see scope_kinds_of)."""
        if isinstance(node, ast.Constant):
            return "S" if isinstance(node.value, str) else None
        if isinstance(node, ast.JoinedStr):
            return "S"
        if isinstance(node, (ast.List, ast.ListComp)):
            return "L"
        if isinstance(node, (ast.Dict, ast.DictComp)):
            return "D"
        if isinstance(node, ast.Name):
            return self.scope_kinds.get(node.id)
        if isinstance(node, ast.BinOp):
            left = self.kind_of(node.left)
            if isinstance(node.op, ast.Add) and left in {"S", "L"} and left == self.kind_of(node.right):
                return left
            if isinstance(node.op, ast.Mod) and left == "S":
                return "S"
            return None
        if isinstance(node, ast.Call):
            if isinstance(node.func, ast.Name) and self.is_builtin(node.func.id):
                if node.func.id == "str":
                    return "S"
                if node.func.id in {"list", "sorted"}:
                    return "L"
                if node.func.id == "dict":
                    return "D"
            if isinstance(node.func, ast.Attribute):
                kind = self.kind_of(node.func.value)
                lib = _py_library_method(node.func.attr, kind)
                if lib:
                    return {"text": "S", "list": "L", "dict": "D"}.get(v14.LIBRARY[lib]["returns"])
        return None

    def scope_kinds_of(self, func: ast.AST) -> dict[str, str]:
        """Kinds of the local variables of one function.  A name has a kind
        only if every binding of it in the function is an assignment of an
        evident value of that kind; parameters, loop variables, unpacking,
        imports, global/nonlocal names and names a nested function rebinds
        have none."""
        binds: dict[str, list[Any]] = {}

        def bind(name: str, value: Any) -> None:
            binds.setdefault(name, []).append(value)

        def target(t: ast.AST, value: Any) -> None:
            if isinstance(t, ast.Name):
                bind(t.id, value)
            elif isinstance(t, (ast.Tuple, ast.List)):
                for e in t.elts:
                    target(e, None)
            elif isinstance(t, ast.Starred):
                target(t.value, None)

        def visit(n: ast.AST) -> None:
            for child in ast.iter_child_nodes(n):
                if isinstance(child, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef, ast.Lambda,
                                      ast.ListComp, ast.SetComp, ast.DictComp, ast.GeneratorExp)):
                    if hasattr(child, "name"):
                        bind(child.name, None)
                    for sub in ast.walk(child):
                        if isinstance(sub, (ast.Nonlocal, ast.Global)):
                            for nm in sub.names:
                                bind(nm, None)
                        elif isinstance(sub, ast.NamedExpr) and isinstance(sub.target, ast.Name):
                            bind(sub.target.id, None)
                    continue
                if isinstance(child, ast.Assign):
                    for t in child.targets:
                        target(t, child.value)
                elif isinstance(child, ast.AnnAssign):
                    if child.value is not None:
                        target(child.target, child.value)
                elif isinstance(child, (ast.For, ast.AsyncFor)):
                    target(child.target, None)
                elif isinstance(child, (ast.With, ast.AsyncWith)):
                    for item in child.items:
                        if item.optional_vars is not None:
                            target(item.optional_vars, None)
                elif isinstance(child, ast.ExceptHandler):
                    if child.name:
                        bind(child.name, None)
                elif isinstance(child, (ast.Import, ast.ImportFrom)):
                    for a in child.names:
                        bind((a.asname or a.name).split(".")[0], None)
                elif isinstance(child, ast.NamedExpr):
                    target(child.target, None)
                elif isinstance(child, (ast.Global, ast.Nonlocal)):
                    for nm in child.names:
                        bind(nm, None)
                elif isinstance(child, ast.Delete):
                    for t in child.targets:
                        target(t, None)
                elif isinstance(child, (ast.MatchAs, ast.MatchStar)):
                    if child.name:
                        bind(child.name, None)
                elif isinstance(child, ast.MatchMapping):
                    if child.rest:
                        bind(child.rest, None)
                visit(child)

        visit(func)
        args = getattr(func, "args", None)
        if isinstance(args, ast.arguments):
            for a in list(args.posonlyargs) + list(args.args) + list(args.kwonlyargs) + [x for x in (args.vararg, args.kwarg) if x]:
                bind(a.arg, None)
        saved = self.scope_kinds
        kinds: dict[str, str] = {}
        try:
            for _ in range(6):          # kinds proven so far prove more; stop when stable
                self.scope_kinds = kinds
                new: dict[str, str] = {}
                for name, values in binds.items():
                    found = {self.kind_of(v) if v is not None else None for v in values}
                    if len(found) == 1 and None not in found:
                        new[name] = next(iter(found))
                if new == kinds:
                    break
                kinds = new
        finally:
            self.scope_kinds = saved
        return kinds

    def lib_use(self, leaf: str, args: list[Any]) -> dict[str, Any]:
        return {"op": "impl_use", "name": "preferred." + leaf, "args": args}

    def class_names(self, node: ast.AST) -> Optional[Any]:
        """The class operand of isinstance: a name, a dotted name, or a tuple
        of them."""
        if isinstance(node, ast.Name) or (isinstance(node, ast.Attribute) and _is_dotted_name(node)):
            return _safe_unparse(node)
        if isinstance(node, ast.Tuple) and node.elts:
            names = [self.class_names(e) for e in node.elts]
            if all(isinstance(n, str) for n in names):
                return names
        return None

    def decorators(self, node: Any) -> Optional[list[Any]]:
        """dev21 (1.6): decorators as expressions, outermost first; None when
        one is outside the vocabulary.  Before dev21 they were recorded as
        text and the lowering dropped them."""
        out: list[Any] = []
        for d in node.decorator_list:
            e = self.expr(d)
            if e is None:
                return None
            out.append(e)
        return out

    def function_def(self, node: ast.FunctionDef | ast.AsyncFunctionDef, *, is_async: bool) -> dict[str, Any]:
        lifted_decorators = self.decorators(node)
        if lifted_decorators is None:
            self.stats.warnings.append(f"{node.name}: a decorator is outside Plan42 core vocabulary; whole function kept as Python")
            return self.impl_statement(node, reason="Decorator outside Plan42 core vocabulary")
        params = self.arguments_to_params(node.args)
        doc = ast.get_docstring(node, clean=True) or f"Python function `{node.name}` converted to a Plan42 routine."
        decorators = [_safe_unparse(d) for d in node.decorator_list]
        returns = _safe_unparse(node.returns) if node.returns is not None else None
        defaults = self.param_defaults(node.args)
        if defaults is None:
            self.stats.warnings.append(f"{node.name}: a parameter default is outside Plan42 core vocabulary; whole function kept as Python")
            return self.impl_statement(node, reason="Parameter default outside Plan42 core vocabulary")
        saved_kinds = self.scope_kinds          # dev19: evident kinds of this function's locals
        self.scope_kinds = self.scope_kinds_of(node)
        try:
            body = self.block(node.body)
        finally:
            self.scope_kinds = saved_kinds
        routine = {
            "op": "routine",
            "name": node.name,
            "business_purpose": doc,
            "params": params,
            "body": body,
            "python": {
                "async": is_async,
                "decorators": decorators,
                "returns": returns,
                "param_annotations": self.param_annotations(node.args),     # dev23
                "doc": ast.get_docstring(node, clean=False),                # dev23: as written, or null
                "signature": self.signature_text(node),
            },
            "python_location": _node_location(node),
        }
        if defaults:
            routine["param_defaults"] = defaults
        if self.param_kinds(node.args):
            routine["param_kinds"] = self.param_kinds(node.args)
        if lifted_decorators:
            routine["decorators"] = lifted_decorators
        if is_async:
            routine["flags"] = ["async"]             # dev21: the lowering wrote a plain def
        self.stats.structural_nodes += 1
        return routine

    def class_def(self, node: ast.ClassDef) -> dict[str, Any]:
        lifted_decorators = self.decorators(node)
        if lifted_decorators is None:
            self.stats.warnings.append(f"{node.name}: a decorator is outside Plan42 core vocabulary; whole class kept as Python")
            return self.impl_statement(node, reason="Decorator outside Plan42 core vocabulary")
        doc = ast.get_docstring(node, clean=True) or f"Python class `{node.name}` converted to a Plan42 class."
        body = node.body[_docstring_stmt_index(node.body):]
        methods: list[dict[str, Any]] = []
        attributes: list[str] = []
        residual: list[dict[str, Any]] = []
        # dev22: the order of the class body.  A class body runs top to
        # bottom, so a method default or decorator that names a class
        # attribute needs that attribute first (structlog:
        # parameters=_all_parameters).  "m" takes the next method, "r" the
        # next residual node.
        order: list[str] = []

        for stmt in body:
            if isinstance(stmt, (ast.FunctionDef, ast.AsyncFunctionDef)):
                methods.append(self.method_def(stmt, is_async=isinstance(stmt, ast.AsyncFunctionDef)))
                order.append("m")
            elif isinstance(stmt, (ast.Assign, ast.AnnAssign)):
                names = self.assignment_target_names(stmt)
                if names:
                    attributes.extend(names)
                lifted = self.statement(stmt, top_level=False)
                residual.extend(lifted)
                order.extend("r" * len(lifted))
            else:
                lifted = self.statement(stmt, top_level=False)
                residual.extend(lifted)
                order.extend("r" * len(lifted))

        bases = [_safe_unparse(b) for b in node.bases]
        cls_node = {
            "op": "class",
            "name": node.name,
            "parent": bases[0] if bases else None,
            "parents": bases,
            "methods": methods,
            "attributes": sorted(set(attributes)),
            "business_purpose": doc,
            "python": {
                "decorators": [_safe_unparse(d) for d in node.decorator_list],
                "doc": ast.get_docstring(node, clean=False),                # dev23: as written, or null
                "keywords": {kw.arg or "**": _safe_unparse(kw.value) for kw in node.keywords},
                "residual_body": residual,
                "body_order": "".join(order),
            },
            "python_location": _node_location(node),
        }
        if lifted_decorators:
            cls_node["decorators"] = lifted_decorators
        self.stats.structural_nodes += 1
        return cls_node

    def method_def(self, node: ast.FunctionDef | ast.AsyncFunctionDef, *, is_async: bool) -> dict[str, Any]:
        lifted_decorators = self.decorators(node)
        if lifted_decorators is None:
            self.stats.warnings.append(f"{node.name}: a decorator is outside Plan42 core vocabulary; whole method kept as Python")
            return self.impl_statement(node, reason="Decorator outside Plan42 core vocabulary")
        doc = ast.get_docstring(node, clean=True) or f"Python method `{node.name}` converted to a Plan42 method."
        params = self.arguments_to_params(node.args)
        defaults = self.param_defaults(node.args)
        if defaults is None:
            self.stats.warnings.append(f"{node.name}: a parameter default is outside Plan42 core vocabulary; whole method kept as Python")
            return self.impl_statement(node, reason="Parameter default outside Plan42 core vocabulary")
        saved_kinds = self.scope_kinds          # dev19
        self.scope_kinds = self.scope_kinds_of(node)
        try:
            body = self.block(node.body)
        finally:
            self.scope_kinds = saved_kinds
        method = {
            "op": "method",
            "name": node.name,
            "params": params,
            "body": body,
            "flags": ["async"] if is_async else [],
            "business_purpose": doc,
            "python": {
                "decorators": [_safe_unparse(d) for d in node.decorator_list],
                "returns": _safe_unparse(node.returns) if node.returns is not None else None,
                "param_annotations": self.param_annotations(node.args),     # dev23
                "doc": ast.get_docstring(node, clean=False),                # dev23: as written, or null
                "signature": self.signature_text(node),
            },
            "python_location": _node_location(node),
        }
        if defaults:
            method["param_defaults"] = defaults
        if self.param_kinds(node.args):
            method["param_kinds"] = self.param_kinds(node.args)
        if lifted_decorators:
            method["decorators"] = lifted_decorators
        self.stats.structural_nodes += 1
        return method

    def assign_statement(self, stmt: ast.Assign | ast.AnnAssign) -> dict[str, Any]:
        if isinstance(stmt, ast.Assign):
            if len(stmt.targets) != 1:
                return self.impl_statement(stmt, reason="Multiple assignment targets preserved as Python implementation")
            target_node = stmt.targets[0]
            value_node = stmt.value
        else:
            target_node = stmt.target
            value_node = stmt.value

        # dev9: unpacking has no Plan42 form; attribute and subscript targets
        # travel as structured nodes, not as source text
        if isinstance(target_node, (ast.Tuple, ast.List, ast.Starred)):
            # dev19 (1.4): a flat list of places is UNPACK; a starred or
            # nested target has no Plan42 form
            unpack = self.unpack_statement(stmt, target_node, value_node)
            if unpack is not None:
                return unpack
            return self.impl_statement(stmt, reason="Unpacking with a starred or nested target has no Plan42 form")
        structured_target = None
        if isinstance(target_node, (ast.Attribute, ast.Subscript)):
            if isinstance(target_node, ast.Attribute) and _is_dotted_name(target_node):
                base = self.expr(target_node.value)
                structured_target = {"op": "attribute", "obj": base, "name": target_node.attr} if base is not None else None
            else:
                structured_target = self.expr(target_node)
            if structured_target is None:
                return self.impl_statement(stmt, reason="Assignment target outside Plan42 core vocabulary")
        target = _safe_unparse(target_node)
        if value_node is None:
            value: Any = {"op": "nil"}
        else:
            maybe = self.expr(value_node)
            if maybe is None:
                return self.impl_statement(stmt, reason="Assignment expression outside Plan42 core vocabulary")
            value = maybe

        op = "declare" if isinstance(target_node, ast.Name) else "assign"
        result = {
            "op": op,
            "name": target,
            "target": structured_target if structured_target is not None else target,
            "value": value,
            "expr": value,
            "python_location": _node_location(stmt),
        }
        if isinstance(stmt, ast.AnnAssign) and stmt.annotation is not None:
            result["type"] = _safe_unparse(stmt.annotation)
            # dev22 (1.7): the annotation as written (python3 wrote Any for
            # anything but str, int, float, bool, list and dict, so
            # ClassVar and Final were lost); x: T with no value binds
            # nothing (it was written x: Any = None: a class variable the
            # source does not have, a default for a dataclass field, a
            # clash with __slots__ in click)
            result["annotation"] = _safe_unparse(stmt.annotation)
            if value_node is None:
                result["bind"] = False
        self.stats.structural_nodes += 1
        return result

    def place(self, node: ast.AST) -> Any:
        """A structured assignment target (dev19), or None."""
        if isinstance(node, ast.Name):
            return node.id
        if isinstance(node, ast.Attribute) and _is_dotted_name(node):
            base = self.expr(node.value)
            return {"op": "attribute", "obj": base, "name": node.attr} if base is not None else None
        if isinstance(node, (ast.Attribute, ast.Subscript)):
            return self.expr(node)
        return None

    @staticmethod
    def is_pure_place(node: ast.AST) -> bool:
        """A target that reads the same whichever way it is evaluated: names,
        attributes of them, and subscripts by a name or a constant."""
        if isinstance(node, ast.Name):
            return True
        if isinstance(node, ast.Attribute):
            return PythonToPlan42.is_pure_place(node.value)
        if isinstance(node, ast.Subscript):
            return PythonToPlan42.is_pure_place(node.value) and isinstance(node.slice, (ast.Name, ast.Constant))
        return False

    def unpack_statement(self, stmt: ast.stmt, target_node: ast.AST, value_node: Optional[ast.AST]) -> Optional[dict[str, Any]]:
        if not isinstance(target_node, (ast.Tuple, ast.List)) or not target_node.elts or value_node is None:
            return None
        targets: list[Any] = []
        for elt in target_node.elts:
            if not isinstance(elt, (ast.Name, ast.Attribute, ast.Subscript)):
                return None
            t = self.place(elt)
            if t is None:
                return None
            targets.append(t)
        value = self.expr(value_node)
        if value is None:
            return None
        self.stats.structural_nodes += 1
        return {"op": "unpack", "targets": targets, "value": value, "python_location": _node_location(stmt)}

    def aug_assign(self, stmt: ast.AugAssign) -> Optional[dict[str, Any]]:
        # dev19: x.y += 1 and d[k] += 1 lift when the target is a pure place
        # (the read and the write name the same place); & | ^ << >> lift too
        if not self.is_pure_place(stmt.target):
            return None
        target = _safe_unparse(stmt.target)
        structured = self.place(stmt.target)
        left = self.expr(stmt.target)
        right = self.expr(stmt.value)
        if right is None or structured is None or left is None:
            return None
        op = BINOP_MAP.get(type(stmt.op)) or BITOP_MAP.get(type(stmt.op))
        if op is None:
            return None
        value = {"op": op, "left": left, "right": right}
        self.stats.structural_nodes += 1
        # dev22 (1.7): augmented names the operator.  x += y is not
        # x = x + y in Python: on a list it extends the same object and takes
        # any iterable (more-itertools: todo += (fact, n // fact) while a loop
        # walks todo).  value keeps the plain form for other targets.
        return {
            "op": "assign",
            "name": target,
            "target": structured,
            "value": value,
            "expr": value,
            "augmented": op,
            "python_location": _node_location(stmt),
        }

    def for_statement(self, stmt: ast.For) -> Optional[dict[str, Any]]:
        if stmt.orelse:
            return None
        var = _is_simple_name_target(stmt.target)
        if var is None:
            # dev19 (1.4): for a, b in pairs -- a flat list of names
            t = stmt.target
            if isinstance(t, (ast.Tuple, ast.List)) and t.elts and all(isinstance(e, ast.Name) for e in t.elts):
                iterable = self.expr(stmt.iter)
                if iterable is None:
                    return None
                self.stats.structural_nodes += 1
                return {
                    "op": "for_each",
                    "vars": [e.id for e in t.elts],
                    "in": _safe_unparse(stmt.iter),
                    "iter_expr": iterable,
                    "body": self.block(stmt.body),
                    "python_location": _node_location(stmt),
                }
            return None
        range_parts = self.range_call_parts(stmt.iter)
        if range_parts is not None:
            start, stop, step = range_parts
            node = {
                "op": "for_range",
                "var": var,
                "from": start,
                "to": stop,
                "body": self.block(stmt.body),
                "python_location": _node_location(stmt),
            }
            if step is not None:           # dev9: no "step": null for range(a, b)
                node["step"] = step
            self.stats.structural_nodes += 1
            return node

        iter_text = _safe_unparse(stmt.iter)
        node = {
            "op": "for_each",
            "var": var,
            "item": var,
            "in": iter_text,
            "iter_expr": self.expr(stmt.iter) or iter_text,
            "body": self.block(stmt.body),
            "python_location": _node_location(stmt),
        }
        self.stats.structural_nodes += 1
        return node

    def range_call_parts(self, expr: ast.AST) -> Optional[tuple[Any, Any, Any]]:
        if not (isinstance(expr, ast.Call) and isinstance(expr.func, ast.Name) and expr.func.id == "range"):
            return None
        if expr.keywords or not (1 <= len(expr.args) <= 3):
            return None
        parts = [self.expr(arg) for arg in expr.args]
        if any(p is None for p in parts):
            return None
        if len(parts) == 1:
            return {"op": "literal", "value": 0}, parts[0], None
        if len(parts) == 2:
            return parts[0], parts[1], None
        return parts[0], parts[1], parts[2]

    def try_statement(self, stmt: ast.Try) -> Optional[dict[str, Any]]:
        # dev9: FINALLY is carried (plan42c emits it); ELSE has no Plan42 node
        if stmt.orelse:
            return None
        catches: list[dict[str, Any]] = []
        for handler in stmt.handlers:
            condition = _safe_unparse(handler.type) if handler.type is not None else "Exception"
            catches.append({
                "op": "catch",
                "condition": condition,
                "name": handler.name,
                "body": self.block(handler.body),
                "python_location": _node_location(handler),
            })
        node = {"op": "try", "body": self.block(stmt.body), "catches": catches, "python_location": _node_location(stmt)}
        if stmt.finalbody:
            node["finally"] = self.block(stmt.finalbody)
        self.stats.structural_nodes += 1
        return node

    def expr_statement(self, stmt: ast.Expr) -> Optional[dict[str, Any]]:
        value = stmt.value
        if isinstance(value, ast.Call) and isinstance(value.func, ast.Name) and value.func.id == "print":
            if len(value.args) == 1 and not value.keywords:
                expr = self.expr(value.args[0])
                if expr is not None:
                    self.stats.structural_nodes += 1
                    return {"op": "output", "expr": expr, "python_location": _node_location(stmt)}
        # dev9: any other expression evaluated for its effect (a call, a method
        # call, an await) is an EXPR statement; plan42c emits it as is.
        if isinstance(value, ast.Constant) and isinstance(value.value, str):
            return None  # a bare string (late docstring) stays an impl block
        # dev19 (1.4): setattr(obj, name, value) as a statement
        if isinstance(value, ast.Call) and isinstance(value.func, ast.Name) and value.func.id == "setattr" \
                and len(value.args) == 3 and not value.keywords and self.is_builtin("setattr") \
                and not any(isinstance(a, ast.Starred) for a in value.args):
            parts = [self.expr(a) for a in value.args]
            if all(x is not None for x in parts):
                self.stats.structural_nodes += 1
                return {"op": "set_attr", "obj": parts[0], "name": parts[1], "value": parts[2], "python_location": _node_location(stmt)}
        expr = self.expr(value)
        if expr is None:
            return None
        self.stats.structural_nodes += 1
        return {"op": "expr", "expr": expr, "python_location": _node_location(stmt)}

    def with_statement(self, stmt: ast.With) -> Optional[dict[str, Any]]:
        items: list[dict[str, Any]] = []
        for item in stmt.items:
            ctx = self.expr(item.context_expr)
            if ctx is None:
                return None
            entry: dict[str, Any] = {"context": ctx}
            if item.optional_vars is not None:
                if not isinstance(item.optional_vars, ast.Name):
                    return None
                entry["var"] = item.optional_vars.id
            items.append(entry)
        self.stats.structural_nodes += 1
        return {"op": "with", "items": items, "body": self.block(stmt.body), "python_location": _node_location(stmt)}

    def raise_value(self, stmt: ast.Raise) -> Optional[dict[str, Any]]:
        """dev20 (1.5): raise <any expression> [from <cause>]."""
        if stmt.exc is None:
            return None
        value = self.expr(stmt.exc)
        if value is None:
            return None
        node: dict[str, Any] = {"op": "raise_value", "expr": value, "python_location": _node_location(stmt)}
        if stmt.cause is not None:
            cause = self.expr(stmt.cause)
            if cause is None:
                return None
            node["cause"] = cause
        self.stats.structural_nodes += 1
        return node

    def raise_statement(self, stmt: ast.Raise) -> Optional[dict[str, Any]]:
        simple = self.raise_simple(stmt)
        return simple if simple is not None else self.raise_value(stmt)

    def raise_simple(self, stmt: ast.Raise) -> Optional[dict[str, Any]]:
        loc = _node_location(stmt)
        if stmt.cause is not None:
            return None
        if stmt.exc is None:
            self.stats.structural_nodes += 1
            return {"op": "raise", "condition": "", "python_location": loc}
        exc = stmt.exc
        if isinstance(exc, (ast.Name, ast.Attribute)):
            self.stats.structural_nodes += 1
            return {"op": "raise", "condition": _safe_unparse(exc), "python_location": loc}
        # dev22: one argument only.  RAISE holds a name and a message, so
        # raise f() and raise f lifted to the same node and the python3
        # lowering wrote raise f: right for a class, wrong for a call that
        # returns an exception (tenacity: raise self.last_attempt.result()).
        # raise f() is RAISE_VALUE, which keeps the call.
        if isinstance(exc, ast.Call) and isinstance(exc.func, (ast.Name, ast.Attribute)) and not exc.keywords and len(exc.args) == 1:
            node: dict[str, Any] = {"op": "raise", "condition": _safe_unparse(exc.func), "python_location": loc}
            if exc.args:
                msg = self.expr(exc.args[0])
                if msg is None:
                    return None
                node["message"] = msg
            self.stats.structural_nodes += 1
            return node
        return None

    # ------------------------------------------------------------------
    # Expression conversion
    # ------------------------------------------------------------------

    def expr(self, node: ast.AST | None) -> Any:
        if node is None:
            return {"op": "nil"}

        if isinstance(node, ast.Constant):
            if node.value is None:
                return {"op": "nil"}
            # dev21: only what JSON holds as it is.  b"x" was lifted as the
            # text "x", ... as the text "Ellipsis", 4j as the text "4j".
            if isinstance(node.value, bytes):
                return {"op": "bytes", "hex": node.value.hex()}
            if node.value is Ellipsis:
                return {"op": "ellipsis"}
            if not _json_faithful(node.value):
                return self.unsupported()
            return {"op": "literal", "value": node.value}

        if isinstance(node, ast.Name):
            if node.id in getattr(self, "module_functions", set()):
                return {"op": "func_ref", "name": node.id}      # dev19: a routine as a value
            return node.id

        if isinstance(node, ast.Attribute):
            # A dotted name (a.b.c on names) stays a variable reference: plan42c
            # and the harvest treat it as an anchor.  Any other base (a call,
            # a subscript) becomes an ATTRIBUTE node (dev9).
            if _is_dotted_name(node):
                return _safe_unparse(node)
            obj = self.expr(node.value)
            if obj is None:
                return self.unsupported()
            return {"op": "attribute", "obj": obj, "name": node.attr}

        if isinstance(node, ast.BinOp):
            op = BINOP_MAP.get(type(node.op)) or BITOP_MAP.get(type(node.op))   # dev19: & | ^ << >>
            left = self.expr(node.left)
            right = self.expr(node.right)
            if op is None or left is None or right is None:
                return self.unsupported()
            # dev9: + with an operand that is evidently text is concatenation;
            # Rexx targets would otherwise emit numeric +
            if op == "add" and (_is_text(left) or _is_text(right)):
                # dev23 (1.8): strict -- Python's + does not make text of the
                # other operand ('get' + None raises; configparser relies on it)
                return {"op": "concat", "left": left, "right": right, "strict": True}
            return {"op": op, "left": left, "right": right}

        if isinstance(node, ast.BoolOp):
            op = "and" if isinstance(node.op, ast.And) else "or"
            parts = [self.expr(v) for v in node.values]
            if any(p is None for p in parts) or not parts:
                return self.unsupported()
            current = parts[0]
            for part in parts[1:]:
                current = {"op": op, "left": current, "right": part}
            return current

        if isinstance(node, ast.UnaryOp):
            value = self.expr(node.operand)
            if value is None:
                return self.unsupported()
            if isinstance(node.op, ast.Not):
                return {"op": "not", "value": value, "expr": value}
            numeric = isinstance(value, dict) and value.get("op") == "literal" and isinstance(value.get("value"), (int, float)) \
                and not isinstance(value.get("value"), bool)
            if isinstance(node.op, ast.USub):
                if numeric:
                    return {"op": "literal", "value": -value["value"]}
                # dev22 (1.7): -x was 0 - x, wrong for a timedelta (pyyaml)
                # and any class with __neg__
                return {"op": "neg", "value": value}
            if isinstance(node.op, ast.UAdd):
                # dev22: +x was dropped; it rounds a Decimal to its context
                # and drops a Counter's non-positive counts
                return value if numeric else {"op": "pos", "value": value}
            if isinstance(node.op, ast.Invert):         # dev19
                return {"op": "bit_not", "value": value}
            return self.unsupported()

        if isinstance(node, ast.Compare):
            # a < b < c  ->  (a < b) and (b < c); in / not in -> IN (dev9)
            left = self.expr(node.left)
            if left is None:
                return self.unsupported()
            terms: list[Any] = []
            current_left = left
            for cmp_op, comparator in zip(node.ops, node.comparators):
                right = self.expr(comparator)
                if right is None:
                    return self.unsupported()
                if isinstance(cmp_op, ast.In):
                    term: Any = {"op": "in", "item": current_left, "collection": right}
                elif isinstance(cmp_op, ast.NotIn):
                    inner = {"op": "in", "item": current_left, "collection": right}
                    term = {"op": "not", "value": inner, "expr": inner}
                else:
                    name = CMP_MAP.get(type(cmp_op))
                    if name is None:
                        return self.unsupported()
                    term = {"op": name, "left": current_left, "right": right}
                terms.append(term)
                current_left = right
            result = terms[0]
            for term in terms[1:]:
                result = {"op": "and", "left": result, "right": term}
            return result

        if isinstance(node, ast.Starred):
            # dev20 (1.5): *items inside call arguments or a display
            inner = self.expr(node.value)
            if inner is None:
                return self.unsupported()
            return {"op": "spread", "expr": inner}

        if isinstance(node, ast.Call):
            # dev20 (1.5): f(*items) and f(**options) are SPREAD arguments;
            # a call that has one is never mapped to a builtin's own node
            has_star = any(isinstance(a, ast.Starred) for a in node.args) or any(kw.arg is None for kw in node.keywords)
            args = [self.expr(arg) for arg in node.args]
            if any(arg is None for arg in args):
                return self.unsupported()
            kwargs: list[dict[str, Any]] = []
            for kw in node.keywords:
                value = self.expr(kw.value)
                if value is None:
                    return self.unsupported()
                kwargs.append({"name": kw.arg if kw.arg is not None else "**", "value": value})
            if isinstance(node.func, ast.Name):
                fname = node.func.id
                if fname in getattr(self, "module_classes", set()):
                    out = {"op": "new", "class": fname, "args": args}
                    if kwargs:
                        out["kwargs"] = kwargs
                    return out
                # dev9: builtins with a Plan42 node of their own
                if not kwargs and not has_star and len(args) == 1 and fname in {"str", "int", "float", "bool"}:
                    return {"op": "cast", "expr": args[0], "to": fname}
                if not kwargs and not has_star and len(args) == 1 and fname == "len":
                    return {"op": "len", "expr": args[0]}
                # dev19 (1.4): object operations and library functions, only
                # when the module never binds the builtin's name
                if not kwargs and not has_star and self.is_builtin(fname):
                    if fname == "isinstance" and len(args) == 2:
                        classes = self.class_names(node.args[1])
                        if classes is not None:
                            return {"op": "is_instance", "obj": args[0], "class": classes}
                    if fname == "hasattr" and len(args) == 2:
                        return {"op": "has_attr", "obj": args[0], "name": args[1]}
                    if fname == "getattr" and len(args) in {2, 3}:
                        out = {"op": "get_attr", "obj": args[0], "name": args[1]}
                        if len(args) == 3:
                            out["default"] = args[2]
                        return out
                    if fname == "type" and len(args) == 1:
                        return {"op": "type_of", "expr": args[0]}
                    if fname in {"min", "max"} and len(args) >= 1:
                        if len(args) == 1:
                            return self.lib_use("list." + fname, args)
                        if len(args) <= v14.LIBRARY["preferred.math." + fname]["max"]:
                            return self.lib_use("math." + fname, args)
                    if fname in BUILTIN_LIB and BUILTIN_LIB[fname][1] <= len(args) <= BUILTIN_LIB[fname][2]:
                        return self.lib_use(BUILTIN_LIB[fname][0], args)
                out = {"op": "call", "routine": fname, "args": args}
            elif isinstance(node.func, ast.Attribute):
                # dev19: super().method(...) with no arguments to super
                base = node.func.value
                if isinstance(base, ast.Call) and isinstance(base.func, ast.Name) and base.func.id == "super" \
                        and not base.args and not base.keywords and self.is_builtin("super"):
                    out = {"op": "super_call", "name": node.func.attr, "args": args}
                    if kwargs:
                        out["kwargs"] = kwargs
                    return out
                obj = self.expr(node.func.value)
                if obj is None:
                    return self.unsupported()
                # dev19: a library method on a receiver that is evidently
                # text, a list or a dictionary
                kind = self.kind_of(node.func.value)
                libname = _py_library_method(node.func.attr, kind)
                if libname and not kwargs and not has_star and v14.LIBRARY[libname]["min"] <= len(args) + 1 <= v14.LIBRARY[libname]["max"]:
                    return {"op": "impl_use", "name": libname, "args": [obj] + args}
                out = {"op": "method", "obj": obj, "on": obj, "name": node.func.attr, "args": args}
            else:
                # dev19: a call through a value -- f(x)(y), table[k](x)
                callee = self.expr(node.func)
                if callee is None:
                    return self.unsupported()
                out = {"op": "invoke", "callee": callee, "args": args}
            if kwargs:
                out["kwargs"] = kwargs
            return out

        if isinstance(node, ast.Subscript):
            collection = self.expr(node.value)
            if collection is None:
                return self.unsupported()
            if isinstance(node.slice, ast.Slice):
                if node.slice.step is not None:
                    # dev20 (1.5): a slice with a step is its own node, so a
                    # target that cannot step refuses it (a "step" field on
                    # SLICE would have been ignored by the older backends)
                    stepped: dict[str, Any] = {"op": "slice_step", "obj": collection}
                    for field, part in (("from", node.slice.lower), ("to", node.slice.upper), ("step", node.slice.step)):
                        if part is not None:
                            lifted = self.expr(part)
                            if lifted is None:
                                return self.unsupported()
                            stepped[field] = lifted
                    return stepped
                out: dict[str, Any] = {"op": "slice", "obj": collection}
                if node.slice.lower is not None:
                    lower = self.expr(node.slice.lower)
                    if lower is None:
                        return self.unsupported()
                    out["from"] = lower
                if node.slice.upper is not None:
                    upper = self.expr(node.slice.upper)
                    if upper is None:
                        return self.unsupported()
                    out["to"] = upper
                return out
            key = self.expr(node.slice)
            if key is None:
                return self.unsupported()
            return {"op": "index", "collection": collection, "key": key}

        if isinstance(node, (ast.List, ast.Tuple, ast.Set, ast.Dict)):
            ok, value = _literal_value(node)
            if ok:
                return {"op": "literal", "value": value}
            if isinstance(node, ast.Dict):
                entries = []
                for k, v in zip(node.keys, node.values):
                    if k is None:              # {**other}
                        return self.unsupported()
                    kk = self.expr(k)
                    vv = self.expr(v)
                    if kk is None or vv is None:
                        return self.unsupported()
                    entries.append({"key": kk, "value": vv})
                return {"op": "dict", "entries": entries}
            items = [self.expr(e) for e in node.elts]          # dev20: a starred item is SPREAD
            if any(i is None for i in items):
                return self.unsupported()
            kind = "list" if isinstance(node, ast.List) else ("tuple" if isinstance(node, ast.Tuple) else "set")
            return {"op": kind, "items": items}

        if isinstance(node, ast.IfExp):
            cond = self.expr(node.test)
            then = self.expr(node.body)
            other = self.expr(node.orelse)
            if cond is None or then is None or other is None:
                return self.unsupported()
            return {"op": "ternary", "cond": cond, "then": then, "else": other}

        if isinstance(node, ast.Lambda):
            a = node.args
            if a.vararg or a.kwarg or a.kwonlyargs or a.posonlyargs or a.defaults:
                return self.unsupported()
            body = self.expr(node.body)
            if body is None:
                return self.unsupported()
            return {"op": "lambda", "params": [x.arg for x in a.args], "body": body}

        if isinstance(node, (ast.ListComp, ast.SetComp, ast.GeneratorExp, ast.DictComp)):
            if len(node.generators) != 1:
                return self.unsupported()
            gen = node.generators[0]
            if gen.is_async or not isinstance(gen.target, ast.Name):
                return self.unsupported()
            it = self.expr(gen.iter)
            ifs = [self.expr(c) for c in gen.ifs]
            if it is None or any(c is None for c in ifs):
                return self.unsupported()
            if isinstance(node, ast.DictComp):
                k = self.expr(node.key)
                v = self.expr(node.value)
                if k is None or v is None:
                    return self.unsupported()
                return {"op": "dict_comp", "key": k, "value": v, "var": gen.target.id, "in": it, "ifs": ifs}
            elt = self.expr(node.elt)
            if elt is None:
                return self.unsupported()
            kind = {ast.ListComp: "list_comp", ast.SetComp: "set_comp", ast.GeneratorExp: "gen_expr"}[type(node)]
            return {"op": kind, "expr": elt, "var": gen.target.id, "in": it, "ifs": ifs}

        if isinstance(node, ast.JoinedStr):
            # f"..{x}.."  ->  FORMAT with named slots _f1, _f2 ... (dev9).
            # Conversions (!r) and format specs (:>10) have no Plan42 form.
            template = ""
            args: dict[str, Any] = {}
            for part in node.values:
                if isinstance(part, ast.Constant) and isinstance(part.value, str):
                    template += part.value.replace("{", "{{").replace("}", "}}")
                elif isinstance(part, ast.FormattedValue):
                    value = self.expr(part.value)
                    if value is None:
                        return self.unsupported()
                    if part.conversion != -1 or part.format_spec is not None:
                        # dev21 (1.6, python3 only): {x!r:>10} is format(repr(x), ">10")
                        value = {"op": "format_value", "expr": value}
                        if part.conversion != -1:
                            value["conv"] = chr(part.conversion)
                        if part.format_spec is not None:
                            spec = self.expr(part.format_spec)
                            if spec is None:
                                return self.unsupported()
                            value["spec"] = spec
                    slot = f"_f{len(args) + 1}"
                    args[slot] = value
                    template += "{" + slot + "}"
                else:
                    return self.unsupported()
            return {"op": "format", "template": template, "args": args}

        # dev21 (1.6, python3 only)
        if isinstance(node, ast.Yield):
            if node.value is None:
                return {"op": "yield"}
            value = self.expr(node.value)
            return self.unsupported() if value is None else {"op": "yield", "expr": value}
        if isinstance(node, (ast.YieldFrom, ast.Await)):
            value = self.expr(node.value)
            if value is None:
                return self.unsupported()
            return {"op": "yield_from" if isinstance(node, ast.YieldFrom) else "await", "expr": value}
        if isinstance(node, ast.NamedExpr) and isinstance(node.target, ast.Name):
            value = self.expr(node.value)
            return self.unsupported() if value is None else {"op": "walrus", "name": node.target.id, "expr": value}

        self.stats.unsupported_expressions += 1
        return None

    def unsupported(self) -> None:
        self.stats.unsupported_expressions += 1
        return None

    # ------------------------------------------------------------------
    # Fallback implementation blocks
    # ------------------------------------------------------------------

    def impl_statement(self, stmt: ast.stmt, *, reason: str) -> dict[str, Any]:
        code = _source_segment(self.source, stmt)
        return self.impl_inline(code, reason=reason, location=_node_location(stmt))

    def impl_inline(self, code: str, *, reason: str, location: Optional[dict[str, int]] = None) -> dict[str, Any]:
        self.impl_counter += 1
        name = f"python.raw.{self.impl_counter:04d}"
        impl_node = {
            "op": "impl",
            "name": name,
            "abstract": reason,
            # dev9: source statements that run in the caller's scope; plan42c
            # emits them inline and never reports them as native Plan42
            "raw": True,
            "statement": True,
            "params": [],
            "implementations": {
                "python3": {
                    "type": "inline",
                    "inline": code,
                }
            },
        }
        if location:
            impl_node["python_location"] = location
        self.impls.append(impl_node)
        self.stats.impl_blocks += 1
        self.stats.unsupported_statements += 1
        return {
            "op": "impl_use",
            "name": name,
            "args": [],
            "business_purpose": reason,
            "python_location": location or {},
        }

    # ------------------------------------------------------------------
    # Helpers
    # ------------------------------------------------------------------

    def param_defaults(self, args: ast.arguments) -> Optional[dict[str, Any]]:
        """Default values by parameter name (dev9).  None means a default
        could not be expressed in Plan42, so the caller must not pretend."""
        out: dict[str, Any] = {}
        positional = list(args.posonlyargs) + list(args.args)
        for arg, default in zip(positional[len(positional) - len(args.defaults):], args.defaults):
            value = self.expr(default)
            if value is None:
                return None
            out[arg.arg] = value
        for arg, default in zip(args.kwonlyargs, args.kw_defaults):
            if default is None:
                continue
            value = self.expr(default)
            if value is None:
                return None
            out[arg.arg] = value
        return out

    @staticmethod
    def param_kinds(args: ast.arguments) -> dict[str, str]:
        """dev20 (1.5): which parameters take the rest of the positional
        arguments (vararg), the rest of the keyword arguments (kwarg), or
        may only be passed by keyword (kwonly)."""
        kinds: dict[str, str] = {}
        for a in args.posonlyargs:              # dev23 (1.8): before the "/"
            kinds[a.arg] = "posonly"
        if args.vararg:
            kinds[args.vararg.arg] = "vararg"
        for a in args.kwonlyargs:
            kinds[a.arg] = "kwonly"
        if args.kwarg:
            kinds[args.kwarg.arg] = "kwarg"
        return kinds

    def arguments_to_params(self, args: ast.arguments) -> list[str]:
        params: list[str] = []
        params.extend(a.arg for a in args.posonlyargs)
        params.extend(a.arg for a in args.args)
        if args.vararg:
            params.append(args.vararg.arg)
        params.extend(a.arg for a in args.kwonlyargs)
        if args.kwarg:
            params.append(args.kwarg.arg)
        return params

    def param_annotations(self, args: ast.arguments) -> dict[str, str]:
        """dev23: each parameter's annotation as written.  The python3
        lowering dropped them, so a program that reads its annotations
        (typing.get_type_hints, typeguard, singledispatch) saw none."""
        out: dict[str, str] = {}
        every = list(args.posonlyargs) + list(args.args) + list(args.kwonlyargs)
        every += [a for a in (args.vararg, args.kwarg) if a is not None]
        for a in every:
            if a.annotation is not None:
                out[a.arg] = _safe_unparse(a.annotation)
        return out

    def signature_text(self, node: ast.FunctionDef | ast.AsyncFunctionDef) -> str:
        try:
            source = _source_segment(self.source, node)
            first_line = source.splitlines()[0]
            return first_line.rstrip(":")
        except Exception:
            return f"def {node.name}(...)"

    def assignment_target_names(self, stmt: ast.Assign | ast.AnnAssign) -> list[str]:
        targets = stmt.targets if isinstance(stmt, ast.Assign) else [stmt.target]
        names: list[str] = []
        for target in targets:
            if isinstance(target, ast.Name):
                names.append(target.id)
            elif isinstance(target, ast.Attribute):
                names.append(_safe_unparse(target))
        return names


def validate_plan42_shape(spec: dict[str, Any]) -> None:
    """Small structural check.  This is not the OORexx verifier; it catches converter bugs."""
    if spec.get("spec") not in {PLAN42_SPEC_VERSION, "1.4", "1.5", "1.6", "1.7", "1.8", "1.9", "1.10", "1.11", "1.12", "1.13", "1.14", v14.SPEC_VERSION}:
        raise ValueError("Plan42 spec version must be 1.0, 1.4, 1.5, 1.6 or " + v14.SPEC_VERSION)
    if not spec.get("module"):
        raise ValueError("Plan42 module name is required")
    nodes = spec.get("nodes")
    if not isinstance(nodes, list):
        raise ValueError("Plan42 nodes must be a list")

    def walk(node: Any, path: str) -> None:
        if isinstance(node, dict):
            op = node.get("op")
            if op is not None:
                if not isinstance(op, str):
                    raise ValueError(f"{path}.op must be a string")
                if op not in CORE_OPS:
                    raise ValueError(f"{path}.op is not a known Plan42 op: {op}")
            for key in ("body", "then", "else", "methods", "attributes", "catches", "finally"):
                value = node.get(key)
                if isinstance(value, list):
                    for i, child in enumerate(value):
                        walk(child, f"{path}.{key}[{i}]")
            # Expressions are dictionaries too; recursively checking every dict
            # would falsely require non-node dictionaries to have valid op keys.
            for key in ("value", "expr", "cond", "left", "right", "collection", "key", "obj", "item", "from", "to", "then", "else", "body", "in", "message", "target"):
                value = node.get(key)
                if isinstance(value, dict) and "op" in value:
                    walk(value, f"{path}.{key}")
                elif isinstance(value, list):
                    for i, child in enumerate(value):
                        if isinstance(child, dict) and "op" in child:
                            walk(child, f"{path}.{key}[{i}]")

    for idx, node in enumerate(nodes):
        walk(node, f"nodes[{idx}]")


def convert_file(input_path: Optional[Path], *, module_name: Optional[str]) -> dict[str, Any]:
    if input_path is None or str(input_path) == "-":
        source = sys.stdin.read()
        filename = "<stdin>"
        inferred = "StdinPythonModule"
    else:
        source = input_path.read_text(encoding="utf-8")
        filename = str(input_path)
        inferred = _sanitize_module_name(input_path.name)
    converter = PythonToPlan42(source, module_name=module_name or inferred, filename=filename)
    return converter.convert()


def main(argv: Optional[list[str]] = None) -> int:
    parser = argparse.ArgumentParser(
        description="Convert Python source into a Plan42 JSON program specification."
    )
    parser.add_argument("input", nargs="?", default="-", help="Python source file, or '-' / omitted for stdin")
    parser.add_argument("-o", "--output", help="Output JSON path. Defaults to stdout.")
    parser.add_argument("--module", help="Plan42 module name. Defaults to the input filename stem.")
    parser.add_argument("--compact", action="store_true", help="Write compact JSON instead of pretty JSON.")
    parser.add_argument("--stats", action="store_true", help="Print conversion stats to stderr.")
    args = parser.parse_args(argv)

    input_path = None if args.input == "-" else Path(args.input)
    try:
        spec = convert_file(input_path, module_name=args.module)
    except SyntaxError as exc:
        print(f"py2plan42: Python parse failed: {exc}", file=sys.stderr)
        return 2
    except Exception as exc:
        print(f"py2plan42: conversion failed: {exc}", file=sys.stderr)
        return 1

    if args.compact:
        text = json.dumps(spec, ensure_ascii=False, separators=(",", ":")) + "\n"
    else:
        text = json.dumps(spec, ensure_ascii=False, indent=2) + "\n"
    try:
        text.encode("utf-8")
    except UnicodeEncodeError:
        # dev9: a Python string may hold a lone surrogate ("\ud834"); UTF-8
        # cannot carry it, JSON's \u escape can (it was a front-end failure)
        text = json.dumps(spec, ensure_ascii=True, separators=(",", ":") if args.compact else None,
                          indent=None if args.compact else 2) + "\n"

    if args.output:
        Path(args.output).write_text(text, encoding="utf-8")
    else:
        sys.stdout.write(text)

    if args.stats:
        print(json.dumps(spec.get("conversion_stats", {}), ensure_ascii=False, indent=2), file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
