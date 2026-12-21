#!/usr/bin/env python3
"""c2plan42.py -- lift C source into a Plan42 program specification.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
21 Dec 2026.  The embedded-spec recovery (--recover, and any input that holds a
PLAN42_EMBEDDED_SPEC block) is the June framework's c2plan42.py, kept as is.

Why Python and libclang, in an ooRexx estate: the job is parsing real C
(macros, includes, GNU extensions), and libclang is the parser that does it;
nothing in ooRexx parses C.  The same split as py2plan42.py, which uses
Python's own ast module.  The harvest that calls it is ooRexx.

Parse only: nothing is compiled, linked or run.  What has a Plan42 form is
lifted structurally; a statement holding anything without one (pointer
arithmetic, bitwise operators, integer division and modulo -- C truncates,
Plan42's div is true division and floordiv floors --, sizeof, switch,
goto, ++ inside an expression, calls through pointers) becomes an impl block
named c.raw.NNNN carrying the C text and the reason, exactly as py2plan42
does for Python.

Output: Plan42 1.2 JSON with source {language: c, filename, sha256},
conversion_stats {structural_nodes, impl_blocks, unsupported_statements,
unsupported_expressions, warnings} and c_location on every node.
"""
from __future__ import annotations

import argparse
import base64
import gzip
import hashlib
import json
import re
import sys
from pathlib import Path
from typing import Any, Optional

BEGIN = "PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN"
END = "PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END"
VERSION = "0.5"


# ------------------------------------------------------------------ recovery
def recover(text: str) -> dict:
    """June framework: recover the Plan42 document embedded by the C backend."""
    start = text.find(BEGIN)
    if start < 0:
        raise ValueError("no embedded Plan42 begin marker found")
    start += len(BEGIN)
    end = text.find(END, start)
    if end < 0:
        raise ValueError("no embedded Plan42 end marker found")
    body = text[start:end]
    chunks = []
    for line in body.splitlines():
        line = line.strip()
        line = re.sub(r"^(?:/\*+|\*+/|\*|//|#)\s*", "", line).strip()
        line = re.sub(r"\*/$", "", line).strip()
        if re.fullmatch(r"[A-Za-z0-9+/=]+", line):
            chunks.append(line)
    if not chunks:
        raise ValueError("embedded Plan42 payload was empty")
    raw = gzip.decompress(base64.b64decode("".join(chunks)))
    data = json.loads(raw.decode("utf-8"))
    if not isinstance(data, dict):
        raise ValueError("embedded Plan42 payload did not decode to a JSON object")
    return data


# --------------------------------------------------------------------- lifter
class Unsupported(Exception):
    """An expression or statement with no Plan42 form; the statement that
    holds it becomes a raw impl block."""


class Lifter:
    COMPARE = {"<": "lt", "<=": "lte", ">": "gt", ">=": "gte", "==": "eq", "!=": "neq"}
    ARITH = {"+": "add", "-": "sub", "*": "mul"}
    COMPOUND = {"+=": "add", "-=": "sub", "*=": "mul"}

    def __init__(self, ci: Any, path: Path, text: bytes) -> None:
        self.ci = ci
        self.K = ci.CursorKind
        import ctypes
        lib = ci.conf.lib
        lib.clang_getCursorBinaryOperatorKind.argtypes = [ci.Cursor]
        lib.clang_getCursorBinaryOperatorKind.restype = ctypes.c_int
        lib.clang_getCursorUnaryOperatorKind.argtypes = [ci.Cursor]
        lib.clang_getCursorUnaryOperatorKind.restype = ctypes.c_int
        lib.clang_getBinaryOperatorKindSpelling.argtypes = [ctypes.c_int]
        lib.clang_getBinaryOperatorKindSpelling.restype = ci._CXString
        self.lib = lib
        self.RAW_STMT_KINDS = tuple(getattr(ci.CursorKind, n) for n in
                                    ("SWITCH_STMT", "GOTO_STMT", "LABEL_STMT", "INDIRECT_GOTO_STMT", "ASM_STMT", "MS_ASM_STMT", "GCC_ASM_STMT")
                                    if hasattr(ci.CursorKind, n))
        self.path = path
        self.text = text
        self.raw_count = 0
        self.impls: list[dict[str, Any]] = []
        self.stats = {"structural_nodes": 0, "impl_blocks": 0, "unsupported_statements": 0,
                      "unsupported_expressions": 0, "warnings": []}

    # ----------------------------------------------------------- utilities
    def loc(self, c: Any) -> dict[str, int]:
        e = c.extent
        return {"line": e.start.line, "col": e.start.column, "end_line": e.end.line, "end_col": e.end.column}

    def source(self, c: Any) -> str:
        e = c.extent
        if e.start.file is None or Path(str(e.start.file)) != self.path:
            return " ".join(t.spelling for t in c.get_tokens())
        return self.text[e.start.offset:e.end.offset].decode("utf-8", "replace")

    def in_main_file(self, c: Any) -> bool:
        f = c.location.file
        return f is not None and Path(str(f)) == self.path

    def kids(self, c: Any) -> list[Any]:
        return list(c.get_children())

    def strip(self, c: Any) -> Any:
        """Look through the AST's implicit and grouping layers."""
        while c.kind in (self.K.UNEXPOSED_EXPR, self.K.PAREN_EXPR) and len(self.kids(c)) == 1:
            c = self.kids(c)[0]
        return c

    # 0.3: operators come from libclang's own operator kinds, not from the
    # tokens: inside a macro expansion every token is the macro's name, so
    # 0.2 could not find 2,322 operators in the C harvest.
    UNARY = {1: ("++", False), 2: ("--", False), 3: ("++", True), 4: ("--", True), 5: ("&", True),
             6: ("*", True), 7: ("+", True), 8: ("-", True), 9: ("~", True), 10: ("!", True)}

    def op_token(self, c: Any, left: Any = None) -> str:
        """The operator of a binary or compound assignment."""
        k = self.lib.clang_getCursorBinaryOperatorKind(c)
        if k <= 0:
            raise Unsupported("binary operator of unknown kind")
        return self.ci._CXString.from_result(self.lib.clang_getBinaryOperatorKindSpelling(k))

    def unary_token(self, c: Any) -> tuple[str, bool]:
        k = self.lib.clang_getCursorUnaryOperatorKind(c)
        if k in self.UNARY:
            return self.UNARY[k]
        raise Unsupported("unary operator of unknown kind (__real__, __imag__, __extension__)")

    def is_float(self, t: Any) -> bool:
        k = t.get_canonical().kind
        return k in (self.ci.TypeKind.FLOAT, self.ci.TypeKind.DOUBLE, self.ci.TypeKind.LONGDOUBLE)

    def node(self, d: dict[str, Any], c: Any) -> dict[str, Any]:
        d["c_location"] = self.loc(c)
        self.stats["structural_nodes"] += 1
        return d

    # --------------------------------------------------------- expressions
    def expr(self, c: Any) -> Any:
        c = self.strip(c)
        K = self.K
        k = c.kind
        if k == K.INTEGER_LITERAL:
            tok = next(iter(c.get_tokens()), None)
            spelling = tok.spelling if tok is not None else "0"
            digits = re.sub(r"[uUlL]+$", "", spelling)
            try:
                value = int(digits, 0) if not re.fullmatch(r"0[0-7]+", digits) else int(digits, 8)
            except ValueError:
                raise Unsupported(f"integer literal {spelling}")
            return {"op": "literal", "value": value}
        if k == K.FLOATING_LITERAL:
            tok = next(iter(c.get_tokens()), None)
            try:
                return {"op": "literal", "value": float(re.sub(r"[fFlL]$", "", tok.spelling))}
            except (ValueError, AttributeError):
                raise Unsupported("floating literal")
        if k == K.STRING_LITERAL:
            parts = []
            for t in c.get_tokens():
                s = t.spelling
                if not s.startswith('"'):
                    raise Unsupported("prefixed or macro string literal")
                parts.append(self.c_string(s))
            return {"op": "literal", "value": "".join(parts)}
        if k == K.CHARACTER_LITERAL:
            tok = next(iter(c.get_tokens()), None)
            s = self.c_string('"' + tok.spelling[1:-1] + '"') if tok is not None else ""
            if len(s) != 1:
                raise Unsupported("character literal")
            return {"op": "literal", "value": ord(s), "c_char": tok.spelling}
        if k == K.DECL_REF_EXPR:
            ref = c.referenced
            if ref is not None and ref.kind == K.ENUM_CONSTANT_DECL:
                return c.spelling            # an enumerator is a constant name
            if ref is not None and ref.kind == K.FUNCTION_DECL:
                raise Unsupported("function used as a value")
            return c.spelling
        if k == K.BINARY_OPERATOR:
            left, right = self.kids(c)
            op = self.op_token(c, left)
            if op in self.COMPARE:
                return {"op": self.COMPARE[op], "left": self.expr(left), "right": self.expr(right)}
            if op == "&&":
                return {"op": "and", "left": self.expr(left), "right": self.expr(right)}
            if op == "||":
                return {"op": "or", "left": self.expr(left), "right": self.expr(right)}
            if op in self.ARITH:
                if self.pointerish(left) or self.pointerish(right):
                    raise Unsupported("pointer arithmetic")
                return {"op": self.ARITH[op], "left": self.expr(left), "right": self.expr(right)}
            if op == "/":
                if self.is_float(c.type):
                    return {"op": "div", "left": self.expr(left), "right": self.expr(right)}
                raise Unsupported("integer division (C truncates toward zero)")
            if op == "%":
                raise Unsupported("integer modulo (C takes the dividend's sign)")
            if op in {"&", "|", "^", "<<", ">>"}:
                raise Unsupported("bitwise operator")
            if op == ",":
                raise Unsupported("comma operator")
            raise Unsupported(f"assignment inside an expression ({op})")
        if k == K.UNARY_OPERATOR:
            op, prefix = self.unary_token(c)
            inner = self.kids(c)[0]
            if op == "!":
                return {"op": "not", "value": self.expr(inner), "expr": self.expr(inner)}
            if op == "-" and prefix:
                return {"op": "sub", "left": {"op": "literal", "value": 0}, "right": self.expr(inner)}
            if op == "+" and prefix:
                return self.expr(inner)
            if op in {"++", "--"}:
                raise Unsupported("increment inside an expression")
            if op in {"&", "*"}:
                raise Unsupported("address-of or dereference")
            if op == "~":
                raise Unsupported("bitwise operator")
            raise Unsupported(f"unary {op}")
        if k == K.CALL_EXPR:
            ch = self.kids(c)
            callee = self.strip(ch[0]) if ch else None
            if callee is None or callee.kind != K.DECL_REF_EXPR:
                raise Unsupported("call through a pointer")
            return {"op": "call", "routine": callee.spelling, "args": [self.expr(a) for a in ch[1:]]}
        if k == K.ARRAY_SUBSCRIPT_EXPR:
            base, key = self.kids(c)
            return {"op": "index", "obj": self.expr(base), "collection": self.expr(base), "index": self.expr(key), "key": self.expr(key)}
        if k == K.MEMBER_REF_EXPR:
            ch = self.kids(c)
            if not ch:
                raise Unsupported("member without an object")
            return {"op": "attribute", "obj": self.expr(ch[0]), "name": c.spelling}
        if k == K.CONDITIONAL_OPERATOR:
            cond, a, b = self.kids(c)
            return {"op": "ternary", "cond": self.expr(cond), "then": self.expr(a), "else": self.expr(b)}
        if k == K.CSTYLE_CAST_EXPR:
            inner = self.kids(c)[-1]
            t = c.type.get_canonical().kind
            TK = self.ci.TypeKind
            if t in (TK.FLOAT, TK.DOUBLE, TK.LONGDOUBLE) and not self.is_float(inner.type):
                return {"op": "cast", "to": "float", "expr": self.expr(inner)}
            if t in (TK.INT, TK.LONG, TK.LONGLONG, TK.SHORT, TK.UINT, TK.ULONG, TK.ULONGLONG, TK.USHORT) and self.is_float(inner.type):
                return {"op": "cast", "to": "int", "expr": self.expr(inner)}
            return self.expr(inner)            # a type-only cast: the value is unchanged
        if k == K.INIT_LIST_EXPR:
            return {"op": "list", "items": [self.expr(x) for x in self.kids(c)]}
        if k == K.CXX_UNARY_EXPR or k == K.UNEXPOSED_EXPR:
            raise Unsupported("sizeof, alignof or an expression the parser could not resolve")
        raise Unsupported(f"{k.name.lower()}")

    def pointerish(self, c: Any) -> bool:
        t = self.strip(c).type.get_canonical().kind
        TK = self.ci.TypeKind
        return t in (TK.POINTER, TK.CONSTANTARRAY, TK.INCOMPLETEARRAY, TK.VARIABLEARRAY)

    @staticmethod
    def c_string(token: str) -> str:
        body = token[1:-1]
        out = []
        i = 0
        simple = {"n": "\n", "t": "\t", "r": "\r", "0": "\0", "\\": "\\", "'": "'", '"': '"', "a": "\a", "b": "\b", "f": "\f", "v": "\v", "?": "?"}
        while i < len(body):
            ch = body[i]
            if ch == "\\" and i + 1 < len(body):
                nxt = body[i + 1]
                if nxt == "x":
                    m = re.match(r"[0-9A-Fa-f]+", body[i + 2:])
                    if m:
                        out.append(chr(int(m.group(0), 16) & 0xFF))
                        i += 2 + len(m.group(0))
                        continue
                if nxt in "01234567":
                    m = re.match(r"[0-7]{1,3}", body[i + 1:])
                    out.append(chr(int(m.group(0), 8)))
                    i += 1 + len(m.group(0))
                    continue
                out.append(simple.get(nxt, nxt))
                i += 2
                continue
            out.append(ch)
            i += 1
        return "".join(out)

    # ---------------------------------------------------------- statements
    def raw(self, c: Any, why: str) -> dict[str, Any]:
        self.raw_count += 1
        name = f"c.raw.{self.raw_count:04d}"
        self.impls.append({"op": "impl", "name": name, "abstract": why, "raw": True, "statement": True,
                           "params": [], "implementations": {"c": {"type": "inline", "inline": self.source(c)}},
                           "c_location": self.loc(c)})
        self.stats["impl_blocks"] += 1
        self.stats["unsupported_statements"] += 1
        return {"op": "impl_use", "name": name, "args": [], "business_purpose": why, "c_location": self.loc(c)}

    def block(self, c: Any) -> list[dict[str, Any]]:
        if c is None:
            return []
        if c.kind == self.K.COMPOUND_STMT:
            out: list[dict[str, Any]] = []
            for s in self.kids(c):
                out.extend(self.stmt(s))
            return out
        return self.stmt(c)

    def stmt(self, c: Any) -> list[dict[str, Any]]:
        try:
            return self._stmt(c)
        except Unsupported as exc:
            self.stats["unsupported_expressions"] += 1
            return [self.raw(c, str(exc))]

    def _stmt(self, c: Any) -> list[dict[str, Any]]:
        K = self.K
        k = c.kind
        if k == K.COMPOUND_STMT:
            return self.block(c)
        if k == K.NULL_STMT:
            return [self.node({"op": "pass"}, c)]
        if k == K.DECL_STMT:
            out = []
            for d in self.kids(c):
                if d.kind != K.VAR_DECL:
                    raise Unsupported(f"declaration of {d.kind.name.lower()}")
                out.append(self.var_decl(d))
            return out
        if k == K.RETURN_STMT:
            ch = self.kids(c)
            v = self.expr(ch[0]) if ch else None
            return [self.node({"op": "return", "expr": v, "value": v}, c)]
        if k == K.BREAK_STMT:
            return [self.node({"op": "break"}, c)]
        if k == K.CONTINUE_STMT:
            return [self.node({"op": "continue"}, c)]
        if k == K.IF_STMT:
            ch = self.kids(c)
            if len(ch) not in (2, 3) or ch[0].kind in (K.DECL_STMT, K.VAR_DECL):
                raise Unsupported("if with a declaration in its condition")
            node = {"op": "if", "cond": self.expr(ch[0])}
            node["then"] = self.block(ch[1])
            node["body"] = node["then"]
            node["elif"] = []
            node["else"] = []
            rest = ch[2] if len(ch) == 3 else None
            while rest is not None and rest.kind == K.IF_STMT and len(self.kids(rest)) in (2, 3):
                rc = self.kids(rest)
                node["elif"].append({"cond": self.expr(rc[0]), "body": self.block(rc[1])})
                rest = rc[2] if len(rc) == 3 else None
            if rest is not None:
                node["else"] = self.block(rest)
            return [self.node(node, c)]
        if k == K.WHILE_STMT:
            cond, body = self.kids(c)
            return [self.node({"op": "while", "cond": self.expr(cond), "body": self.block(body)}, c)]
        if k == K.DO_STMT:
            body, cond = self.kids(c)
            # do { } while (c) == repeat until not c
            return [self.node({"op": "until", "cond": {"op": "not", "value": self.expr(cond), "expr": self.expr(cond)},
                               "body": self.block(body)}, c)]
        if k == K.FOR_STMT:
            return self.for_stmt(c)
        if k in self.RAW_STMT_KINDS:
            raise Unsupported({K.SWITCH_STMT: "switch (case fall-through)", K.GOTO_STMT: "goto",
                               K.LABEL_STMT: "label (goto target)"}.get(k, "inline assembly or computed goto"))
        return [self.expr_stmt(c)]

    def var_decl(self, d: Any) -> dict[str, Any]:
        init = [x for x in self.kids(d) if x.kind.is_expression()]
        value = self.expr(init[-1]) if init else None
        node = {"op": "declare", "name": d.spelling, "target": d.spelling, "value": value, "expr": value,
                "c_type": d.type.spelling}
        if d.type.is_const_qualified() and value is not None:
            node = {"op": "const", "name": d.spelling, "value": value, "c_type": d.type.spelling}
        return self.node(node, d)

    def target(self, c: Any) -> Any:
        c = self.strip(c)
        if c.kind == self.K.DECL_REF_EXPR:
            return c.spelling
        if c.kind in (self.K.ARRAY_SUBSCRIPT_EXPR, self.K.MEMBER_REF_EXPR):
            return self.expr(c)
        raise Unsupported("assignment through a pointer")

    ASSERT_CALLS = {"__assert_fail", "__assert", "_assert", "__assert_rtn", "__assert2"}

    def assert_cond(self, c: Any) -> Optional[Any]:
        """assert(e) from a C library: the condition the expansion tests
        before it calls the library's failure routine (glibc's GNU form is a
        statement expression; others are cond ? (void)0 : fail(...))."""
        if not re.match(r"\s*assert\s*\(", self.source(c)):
            return None
        K = self.K
        for n in c.walk_preorder():
            if n.kind in (K.IF_STMT, K.CONDITIONAL_OPERATOR):
                ch = self.kids(n)
                if ch and any(m.kind == K.CALL_EXPR and m.spelling in self.ASSERT_CALLS for m in n.walk_preorder()):
                    return ch[0]
        return None

    def expr_stmt(self, c: Any) -> dict[str, Any]:
        K = self.K
        cond = self.assert_cond(c)
        if cond is not None:
            return self.node({"op": "assert", "cond": self.expr(cond)}, c)
        c0 = self.strip(c)
        if c0.kind == K.BINARY_OPERATOR:
            left, right = self.kids(c0)
            op = self.op_token(c0, left)
            if op == "=":
                t = self.target(left)
                v = self.expr(right)
                return self.node({"op": "assign", "target": t, "value": v, "expr": v}, c)
            raise Unsupported("comma operator" if op == "," else f"expression statement with operator {op}")
        if c0.kind == K.COMPOUND_ASSIGNMENT_OPERATOR:
            left, right = self.kids(c0)
            op = self.op_token(c0, left)
            if op in self.COMPOUND and isinstance(self.target(left), str) and not self.pointerish(left):
                # x op= e is lifted as py2plan42 lifts it: x = x op e
                t = self.target(left)
                v = {"op": self.COMPOUND[op], "left": t, "right": self.expr(right)}
                return self.node({"op": "assign", "name": t, "target": t, "value": v, "expr": v}, c)
            raise Unsupported(f"compound assignment {op}")
        if c0.kind == K.UNARY_OPERATOR:
            op, _prefix = self.unary_token(c0)
            if op in {"++", "--"}:
                inner = self.kids(c0)[0]
                if self.pointerish(inner) or not isinstance(self.target(inner), str):
                    raise Unsupported("pointer increment")
                t = self.target(inner)
                v = {"op": "add" if op == "++" else "sub", "left": t, "right": {"op": "literal", "value": 1}}
                return self.node({"op": "assign", "name": t, "target": t, "value": v, "expr": v}, c)
        if c0.kind == K.CALL_EXPR:
            call = self.expr(c0)
            return self.node({"op": "expr", "expr": call}, c)
        if c0.kind == K.CSTYLE_CAST_EXPR and c0.type.get_canonical().kind == self.ci.TypeKind.VOID:
            inner = self.strip(self.kids(c0)[-1])
            if inner.kind == K.DECL_REF_EXPR:
                return self.node({"op": "pass", "c_note": "(void) cast to silence an unused value"}, c)
            # (void)(x = y), (void)f(x): the statement inside the cast
            return self.expr_stmt(inner)
        if c0.kind == K.CONDITIONAL_OPERATOR and c0.type.get_canonical().kind == self.ci.TypeKind.VOID \
                and re.match(r"\s*assert\s*\(", self.source(c)):
            # assert(cond) expands to cond ? (void)0 : __assert_fail(...)
            return self.node({"op": "assert", "cond": self.expr(self.kids(c0)[0])}, c)
        raise Unsupported(f"expression statement {c0.kind.name.lower()}")

    def for_stmt(self, c: Any) -> list[dict[str, Any]]:
        """for (i = a; i < b; i++) with i untouched by the body is for_range;
        any other complete for is init + while + increment, unless a
        continue in its body would skip the increment."""
        K = self.K
        ch = self.kids(c)
        if len(ch) != 4:
            raise Unsupported("for loop with an empty clause")
        init, cond, inc, body = ch
        r = self.as_range(init, cond, inc, body)
        if r is not None:
            return [self.node(r, c)]
        if self.has_own_continue(body):
            raise Unsupported("for loop whose body continues past the increment")
        init_nodes = self.stmt(init) if init.kind == K.DECL_STMT else [self.expr_stmt(init)]
        loop = {"op": "while", "cond": self.expr(cond), "body": self.block(body) + [self.expr_stmt(inc)]}
        return init_nodes + [self.node(loop, c)]

    def as_range(self, init: Any, cond: Any, inc: Any, body: Any) -> Optional[dict[str, Any]]:
        K = self.K
        var = start = None
        try:
            if init.kind == K.DECL_STMT and len(self.kids(init)) == 1:
                d = self.kids(init)[0]
                vals = [x for x in self.kids(d) if x.kind.is_expression()]
                if not vals:
                    return None
                var, start = d.spelling, self.expr(vals[-1])
            else:
                i0 = self.strip(init)
                if i0.kind != K.BINARY_OPERATOR or self.op_token(i0, self.kids(i0)[0]) != "=":
                    return None
                l, rr = self.kids(i0)
                if self.strip(l).kind != K.DECL_REF_EXPR:
                    return None
                var, start = self.strip(l).spelling, self.expr(rr)
            c0 = self.strip(cond)
            if c0.kind != K.BINARY_OPERATOR:
                return None
            l, rr = self.kids(c0)
            op = self.op_token(c0, l)
            if self.strip(l).kind != K.DECL_REF_EXPR or self.strip(l).spelling != var or op not in {"<", "<=", ">", ">="}:
                return None
            stop = self.expr(rr)
            step = self.step_of(inc, var)
            if step is None or (op in {"<", "<="}) != (step > 0):
                return None
            if self.assigns(body, var) or self.has_effects(rr):
                return None
        except Unsupported:
            return None
        if op == "<=":
            stop = {"op": "add", "left": stop, "right": {"op": "literal", "value": 1}}
        if op == ">=":
            stop = {"op": "sub", "left": stop, "right": {"op": "literal", "value": 1}}
        node = {"op": "for_range", "var": var, "from": start, "to": stop, "body": self.block(body)}
        if step != 1:
            node["step"] = {"op": "literal", "value": step}
        return node

    def step_of(self, inc: Any, var: str) -> Optional[int]:
        K = self.K
        i0 = self.strip(inc)
        if i0.kind == K.UNARY_OPERATOR:
            op, _ = self.unary_token(i0)
            inner = self.strip(self.kids(i0)[0])
            if inner.kind == K.DECL_REF_EXPR and inner.spelling == var and op in {"++", "--"}:
                return 1 if op == "++" else -1
        if i0.kind == K.COMPOUND_ASSIGNMENT_OPERATOR:
            l, r = self.kids(i0)
            op = self.op_token(i0, l)
            r0 = self.strip(r)
            if self.strip(l).kind == K.DECL_REF_EXPR and self.strip(l).spelling == var and r0.kind == K.INTEGER_LITERAL and op in {"+=", "-="}:
                n = self.expr(r0)["value"]
                return n if op == "+=" else -n
        return None

    def assigns(self, c: Any, var: str) -> bool:
        K = self.K
        for n in c.walk_preorder():
            if n.kind in (K.BINARY_OPERATOR, K.COMPOUND_ASSIGNMENT_OPERATOR, K.UNARY_OPERATOR):
                ch = self.kids(n)
                if not ch:
                    continue
                first = self.strip(ch[0])
                if first.kind == K.DECL_REF_EXPR and first.spelling == var:
                    try:
                        op = self.op_token(n, ch[0]) if n.kind != K.UNARY_OPERATOR else self.unary_token(n)[0]
                    except Unsupported:
                        return True
                    if op in {"=", "+=", "-=", "*=", "/=", "%=", "&=", "|=", "^=", "<<=", ">>=", "++", "--", "&"}:
                        return True
        return False

    def has_effects(self, c: Any) -> bool:
        return any(n.kind == self.K.CALL_EXPR for n in c.walk_preorder())

    def has_own_continue(self, c: Any) -> bool:
        K = self.K
        stack = [c]
        while stack:
            n = stack.pop()
            if n.kind == K.CONTINUE_STMT:
                return True
            if n is not c and n.kind in (K.FOR_STMT, K.WHILE_STMT, K.DO_STMT):
                continue
            stack.extend(self.kids(n))
        return False

    # ------------------------------------------------------------ top level
    def translation_unit(self, tu: Any) -> list[dict[str, Any]]:
        K = self.K
        nodes: list[dict[str, Any]] = []
        for c in tu.cursor.get_children():
            if not self.in_main_file(c):
                continue
            if c.kind == K.FUNCTION_DECL and c.is_definition():
                nodes.append(self.routine(c))
            elif c.kind == K.ENUM_DECL:
                for e in c.get_children():
                    if e.kind == K.ENUM_CONSTANT_DECL:
                        nodes.append(self.node({"op": "const", "name": e.spelling,
                                                "value": {"op": "literal", "value": e.enum_value}}, e))
            elif c.kind == K.VAR_DECL:
                nodes.extend(self.stmt_decl_top(c))
        return nodes

    def stmt_decl_top(self, d: Any) -> list[dict[str, Any]]:
        try:
            return [self.var_decl(d)]
        except Unsupported as exc:
            self.stats["unsupported_expressions"] += 1
            return [self.raw(d, str(exc))]

    def routine(self, c: Any) -> dict[str, Any]:
        params = [p.spelling or f"arg{i}" for i, p in enumerate(c.get_arguments() or [], start=1)]
        body = None
        for ch in c.get_children():
            if ch.kind == self.K.COMPOUND_STMT:
                body = ch
        node = {"op": "routine", "name": c.spelling,
                "business_purpose": f"C function `{c.spelling}` converted to a Plan42 routine.",
                "params": params, "body": self.block(body),
                "c": {"returns": c.result_type.spelling, "static": c.storage_class == self.ci.StorageClass.STATIC,
                      "signature": c.displayname, "variadic": c.type.is_function_variadic() if c.type.kind == self.ci.TypeKind.FUNCTIONPROTO else False}}
        return self.node(node, c)


LIBCLANG_GLOBS = ("/usr/lib64/libclang.so*", "/lib64/libclang.so*", "/usr/lib/libclang.so*",
                  "/usr/lib/x86_64-linux-gnu/libclang*.so*", "/usr/lib/aarch64-linux-gnu/libclang*.so*",
                  "/usr/lib/llvm-*/lib/libclang*.so*", "/usr/local/lib/libclang*.so*",
                  "/opt/homebrew/opt/llvm/lib/libclang.dylib", "/usr/local/opt/llvm/lib/libclang.dylib")


def libclang_candidates() -> list[str]:
    """Where a system libclang may be: PLAN42_LIBCLANG first, then the
    dynamic loader's own answer, then the usual install places (openSUSE's
    libclang13 package installs /usr/lib64/libclang.so.13)."""
    import ctypes.util
    import glob
    import os
    out: list[str] = []
    env = os.environ.get("PLAN42_LIBCLANG")
    if env:
        out.append(env)
    found = ctypes.util.find_library("clang")
    if found:
        out.append(found)
    for pattern in LIBCLANG_GLOBS:
        for f in sorted(glob.glob(pattern), reverse=True):
            if "libclang-cpp" not in f and f not in out:
                out.append(f)
    return out


def load_clang() -> Any:
    """dev18: the clang bindings and a working libclang, or None.  The pip
    wheel is used when it is installed; otherwise the bindings vendored in
    tools/vendor/clang load the system library, so no pip install is needed
    on an externally managed Python (openSUSE, PEP 668)."""
    import importlib
    import os
    tries: list[tuple[str, Optional[str]]] = []
    try:
        ci = importlib.import_module("clang.cindex")
        ci.conf.lib  # loads the library, or raises
        if ci.conf.lib is not None and hasattr(ci.conf.lib, "clang_getCursorBinaryOperatorKind"):
            return ci
    except Exception:
        pass
    for name in list(sys.modules):
        if name == "clang" or name.startswith("clang."):
            del sys.modules[name]
    vendor = str(Path(__file__).resolve().parent / "vendor")
    if vendor not in sys.path:
        sys.path.insert(0, vendor)
    try:
        ci = importlib.import_module("clang.cindex")
    except ImportError:
        return None
    for lib in libclang_candidates():
        try:
            ci.Config.loaded = False
            ci.Config.library_file = None
            ci.Config.set_library_file(lib)
            ci.Config.set_compatibility_check(False)
            ci.conf = ci.Config()
            if not hasattr(ci.conf.lib, "clang_getCursorBinaryOperatorKind"):
                tries.append((lib, "older than LLVM 17"))
                continue
            return ci
        except Exception as exc:  # not loadable: try the next one
            tries.append((lib, str(exc)[:80]))
            continue
    load_clang.tries = tries
    return None


def builtin_include_dir() -> Optional[str]:
    import shutil
    import subprocess
    for cc in ("gcc", "cc", "clang"):
        if shutil.which(cc):
            try:
                out = subprocess.run([cc, "-print-file-name=include"], capture_output=True, text=True, timeout=10).stdout.strip()
            except (OSError, subprocess.SubprocessError):
                continue
            if out and Path(out, "stddef.h").exists():
                return out
    return None


def lift(path: Path, include_dirs: list[str], defines: list[str], std: str) -> dict[str, Any]:
    ci = load_clang()
    if ci is None:
        raise ImportError("no libclang")
    text = path.read_bytes()
    args = [f"-std={std}", "-ferror-limit=0", "-w"] + [f"-I{d}" for d in include_dirs] + [f"-D{d}" for d in defines]
    # the libclang wheel has no builtin headers (stddef.h, stdarg.h); use the
    # host compiler's, when there is one
    builtin = builtin_include_dir()
    if builtin:
        args += ["-isystem", builtin]
    idx = ci.Index.create()
    tu = idx.parse(str(path), args=args, options=ci.TranslationUnit.PARSE_DETAILED_PROCESSING_RECORD)
    lifter = Lifter(ci, Path(str(tu.spelling)), text)
    nodes = lifter.translation_unit(tu)
    errors = [d for d in tu.diagnostics if d.severity >= ci.Diagnostic.Error]
    for d in errors[:20]:
        lifter.stats["warnings"].append(f"parse: {d.spelling} at {d.location.line}:{d.location.column}")
    if len(errors) > 20:
        lifter.stats["warnings"].append(f"parse: {len(errors) - 20} more errors")
    module = re.sub(r"[^A-Za-z0-9_]", "_", path.stem).title() or "Module"
    return {
        "spec": "1.2",
        "module": module,
        "description": "C translation unit converted into a Plan42 program specification.",
        "source": {"language": "c", "filename": str(path), "sha256": hashlib.sha256(text).hexdigest(),
                   "conversion": "structural where possible; c impl fallback where required",
                   "front_end": f"c2plan42.py {VERSION} (libclang)",
                   "parse_errors": len(errors)},
        "nodes": lifter.impls + nodes,
        "conversion_stats": lifter.stats,
    }


def main(argv: Optional[list[str]] = None) -> int:
    ap = argparse.ArgumentParser(description="Lift C source into Plan42 JSON (or recover a Plan42 document embedded by the C backend).")
    ap.add_argument("source")
    ap.add_argument("-o", "--output")
    ap.add_argument("--recover", action="store_true", help="only recover an embedded Plan42 document")
    ap.add_argument("-I", dest="include", action="append", default=[], help="include directory (repeatable)")
    ap.add_argument("-D", dest="define", action="append", default=[], help="preprocessor define (repeatable)")
    ap.add_argument("--std", default="gnu11")
    ap.add_argument("--compact", action="store_true")
    ap.add_argument("--stats", action="store_true", help="print conversion_stats to stderr")
    ns = ap.parse_args(argv)
    path = Path(ns.source)
    text = path.read_text(encoding="utf-8", errors="replace")
    if ns.recover or BEGIN in text:
        data = recover(text)
    else:
        try:
            data = lift(path, ns.include, ns.define, ns.std)
        except ImportError:
            tried = "; ".join(f"{f}: {why}" for f, why in getattr(load_clang, "tries", [])) or "none found"
            sys.stderr.write("c2plan42: no usable libclang (LLVM 17 or later). Install the system library "
                             "(openSUSE: zypper install libclang13; Debian/Ubuntu: apt install libclang1) "
                             "or set PLAN42_LIBCLANG to its file. Tried: " + tried + "\n")
            return 3
    if ns.stats and "conversion_stats" in data:
        sys.stderr.write(json.dumps(data["conversion_stats"], indent=2) + "\n")
    out = json.dumps(data, ensure_ascii=True, separators=(",", ":") if ns.compact else None,
                     indent=None if ns.compact else 2, sort_keys=False) + "\n"
    if ns.output:
        Path(ns.output).write_text(out, encoding="utf-8")
    else:
        sys.stdout.write(out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
