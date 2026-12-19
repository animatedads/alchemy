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
}

_IDENTIFIER_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")

# dev9: one operator table for binary and augmented operators
BINOP_MAP = {
    ast.Add: "add", ast.Sub: "sub", ast.Mult: "mul", ast.Div: "div", ast.Mod: "mod",
    ast.Pow: "pow", ast.FloorDiv: "floordiv",
}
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


def _literal_value(node: ast.AST) -> tuple[bool, Any]:
    try:
        return True, _jsonable(ast.literal_eval(node))
    except Exception:
        return False, None


def _source_segment(source: str, node: ast.AST) -> str:
    seg = ast.get_source_segment(source, node)
    if seg is not None:
        return seg
    return _safe_unparse(node)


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
                "sha256": hashlib.sha256(self.source.encode("utf-8")).hexdigest(),
                "conversion": "structural where possible; python impl fallback where required",
            },
            "nodes": all_nodes,
            "conversion_stats": self.stats.as_dict(),
        }
        if entry_guard:
            spec["source"]["python_entry_guard"] = True
        validate_plan42_shape(spec)
        return spec

    # ------------------------------------------------------------------
    # Statement conversion
    # ------------------------------------------------------------------

    def statement(self, stmt: ast.stmt, *, top_level: bool = False) -> list[dict[str, Any]]:
        if isinstance(stmt, ast.Import):
            if len(stmt.names) == 1:
                alias = stmt.names[0]
                node = {"op": "import", "module": alias.name, "python_location": _node_location(stmt)}
                if alias.asname:
                    node["as"] = alias.asname
                self.stats.structural_nodes += 1
                return [node]
            return [self.impl_statement(stmt, reason="Python import of several modules")]

        if isinstance(stmt, ast.ImportFrom):
            if stmt.module and stmt.level == 0 and all(a.asname is None and a.name != "*" for a in stmt.names):
                self.stats.structural_nodes += 1
                return [{"op": "import", "module": stmt.module, "names": [a.name for a in stmt.names], "python_location": _node_location(stmt)}]
            return [self.impl_statement(stmt, reason="Python relative, aliased or star import")]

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

    def function_def(self, node: ast.FunctionDef | ast.AsyncFunctionDef, *, is_async: bool) -> dict[str, Any]:
        params = self.arguments_to_params(node.args)
        doc = ast.get_docstring(node, clean=True) or f"Python function `{node.name}` converted to a Plan42 routine."
        decorators = [_safe_unparse(d) for d in node.decorator_list]
        returns = _safe_unparse(node.returns) if node.returns is not None else None
        defaults = self.param_defaults(node.args)
        if defaults is None:
            self.stats.warnings.append(f"{node.name}: a parameter default is outside Plan42 core vocabulary; whole function kept as Python")
            return self.impl_statement(node, reason="Parameter default outside Plan42 core vocabulary")
        routine = {
            "op": "routine",
            "name": node.name,
            "business_purpose": doc,
            "params": params,
            "body": self.block(node.body),
            "python": {
                "async": is_async,
                "decorators": decorators,
                "returns": returns,
                "signature": self.signature_text(node),
            },
            "python_location": _node_location(node),
        }
        if defaults:
            routine["param_defaults"] = defaults
        self.stats.structural_nodes += 1
        return routine

    def class_def(self, node: ast.ClassDef) -> dict[str, Any]:
        doc = ast.get_docstring(node, clean=True) or f"Python class `{node.name}` converted to a Plan42 class."
        body = node.body[_docstring_stmt_index(node.body):]
        methods: list[dict[str, Any]] = []
        attributes: list[str] = []
        residual: list[dict[str, Any]] = []

        for stmt in body:
            if isinstance(stmt, (ast.FunctionDef, ast.AsyncFunctionDef)):
                methods.append(self.method_def(stmt, is_async=isinstance(stmt, ast.AsyncFunctionDef)))
            elif isinstance(stmt, (ast.Assign, ast.AnnAssign)):
                names = self.assignment_target_names(stmt)
                if names:
                    attributes.extend(names)
                residual.extend(self.statement(stmt, top_level=False))
            else:
                residual.extend(self.statement(stmt, top_level=False))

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
                "keywords": {kw.arg or "**": _safe_unparse(kw.value) for kw in node.keywords},
                "residual_body": residual,
            },
            "python_location": _node_location(node),
        }
        self.stats.structural_nodes += 1
        return cls_node

    def method_def(self, node: ast.FunctionDef | ast.AsyncFunctionDef, *, is_async: bool) -> dict[str, Any]:
        doc = ast.get_docstring(node, clean=True) or f"Python method `{node.name}` converted to a Plan42 method."
        params = self.arguments_to_params(node.args)
        defaults = self.param_defaults(node.args)
        if defaults is None:
            self.stats.warnings.append(f"{node.name}: a parameter default is outside Plan42 core vocabulary; whole method kept as Python")
            return self.impl_statement(node, reason="Parameter default outside Plan42 core vocabulary")
        method = {
            "op": "method",
            "name": node.name,
            "params": params,
            "body": self.block(node.body),
            "flags": ["async"] if is_async else [],
            "business_purpose": doc,
            "python": {
                "decorators": [_safe_unparse(d) for d in node.decorator_list],
                "returns": _safe_unparse(node.returns) if node.returns is not None else None,
                "signature": self.signature_text(node),
            },
            "python_location": _node_location(node),
        }
        if defaults:
            method["param_defaults"] = defaults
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
            return self.impl_statement(stmt, reason="Unpacking assignment has no Plan42 form")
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
        self.stats.structural_nodes += 1
        return result

    def aug_assign(self, stmt: ast.AugAssign) -> Optional[dict[str, Any]]:
        if not isinstance(stmt.target, ast.Name):
            return None   # dev9: x.y += 1 / d[k] += 1 stay Python (read-modify-write on a structured target)
        target = _safe_unparse(stmt.target)
        right = self.expr(stmt.value)
        if right is None:
            return None
        op = BINOP_MAP.get(type(stmt.op))
        if op is None:
            return None
        value = {"op": op, "left": target, "right": right}
        self.stats.structural_nodes += 1
        return {
            "op": "assign",
            "name": target,
            "target": target,
            "value": value,
            "expr": value,
            "python_location": _node_location(stmt),
        }

    def for_statement(self, stmt: ast.For) -> Optional[dict[str, Any]]:
        if stmt.orelse:
            return None
        var = _is_simple_name_target(stmt.target)
        if var is None:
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

    def raise_statement(self, stmt: ast.Raise) -> Optional[dict[str, Any]]:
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
        if isinstance(exc, ast.Call) and isinstance(exc.func, (ast.Name, ast.Attribute)) and not exc.keywords and len(exc.args) <= 1:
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
            return {"op": "literal", "value": _jsonable(node.value)}

        if isinstance(node, ast.Name):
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
            op = BINOP_MAP.get(type(node.op))
            left = self.expr(node.left)
            right = self.expr(node.right)
            if op is None or left is None or right is None:
                return self.unsupported()
            # dev9: + with an operand that is evidently text is concatenation;
            # Rexx targets would otherwise emit numeric +
            if op == "add" and (_is_text(left) or _is_text(right)):
                return {"op": "concat", "left": left, "right": right}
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
            if isinstance(node.op, ast.USub):
                if isinstance(value, dict) and value.get("op") == "literal" and isinstance(value.get("value"), (int, float)) and not isinstance(value.get("value"), bool):
                    return {"op": "literal", "value": -value["value"]}
                return {"op": "sub", "left": {"op": "literal", "value": 0}, "right": value}
            if isinstance(node.op, ast.UAdd):
                return value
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

        if isinstance(node, ast.Call):
            if any(isinstance(a, ast.Starred) for a in node.args):
                return self.unsupported()
            args = [self.expr(arg) for arg in node.args]
            if any(arg is None for arg in args):
                return self.unsupported()
            kwargs: list[dict[str, Any]] = []
            for kw in node.keywords:
                if kw.arg is None:          # **mapping
                    return self.unsupported()
                value = self.expr(kw.value)
                if value is None:
                    return self.unsupported()
                kwargs.append({"name": kw.arg, "value": value})
            if isinstance(node.func, ast.Name):
                fname = node.func.id
                if fname in getattr(self, "module_classes", set()):
                    out = {"op": "new", "class": fname, "args": args}
                    if kwargs:
                        out["kwargs"] = kwargs
                    return out
                # dev9: builtins with a Plan42 node of their own
                if not kwargs and len(args) == 1 and fname in {"str", "int", "float", "bool"}:
                    return {"op": "cast", "expr": args[0], "to": fname}
                if not kwargs and len(args) == 1 and fname == "len":
                    return {"op": "len", "expr": args[0]}
                out = {"op": "call", "routine": fname, "args": args}
            elif isinstance(node.func, ast.Attribute):
                obj = self.expr(node.func.value)
                if obj is None:
                    return self.unsupported()
                out = {"op": "method", "obj": obj, "on": obj, "name": node.func.attr, "args": args}
            else:
                return self.unsupported()
            if kwargs:
                out["kwargs"] = kwargs
            return out

        if isinstance(node, ast.Subscript):
            collection = self.expr(node.value)
            if collection is None:
                return self.unsupported()
            if isinstance(node.slice, ast.Slice):
                if node.slice.step is not None:
                    return self.unsupported()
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
            if any(isinstance(e, ast.Starred) for e in node.elts):
                return self.unsupported()
            items = [self.expr(e) for e in node.elts]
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
                    if part.conversion != -1 or part.format_spec is not None:
                        return self.unsupported()
                    value = self.expr(part.value)
                    if value is None:
                        return self.unsupported()
                    slot = f"_f{len(args) + 1}"
                    args[slot] = value
                    template += "{" + slot + "}"
                else:
                    return self.unsupported()
            return {"op": "format", "template": template, "args": args}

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
    if spec.get("spec") != PLAN42_SPEC_VERSION:
        raise ValueError("Plan42 spec version must be 1.0")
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
