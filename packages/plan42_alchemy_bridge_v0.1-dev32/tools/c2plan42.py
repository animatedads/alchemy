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
lifted structurally; a statement holding anything without one (switch, goto,
++ inside an expression, a union, a pointer cast that changes the pointee
type, a static local) becomes an impl block named c.raw.NNNN carrying the C
text and the reason, exactly as py2plan42 does for Python.

0.6 (dev19, node specification 1.4): pointers are lifted as Plan42 places
(addr_of, deref, ptr_offset, ptr_diff), with array decay and the null
pointer made explicit; bitwise operators, C truncating division and
remainder, integer conversions and unsigned arithmetic (wrap), sizeof (with
the size libclang computes for this ABI), struct declarations, struct values
(copy), calls through pointers (invoke) and functions as values (func_ref).

0.7 (dev20, node specification 1.5): switch without fall-through is an
if/elif chain; for loops with several init or step expressions or an empty
clause; ++, -- and assignment inside an expression are moved out when the
variable is a local scalar read nowhere else in the expression; malloc,
calloc and free of typed objects are alloc and free; do-while is DO_WHILE.
A counted for loop is FOR_RANGE only when its limit cannot change in the
body and the loop variable's final value is not read afterwards (or is set
to C's final value after the loop); 0.4 to 0.6 did not check either.

0.8 (dev21, node specification 1.6): a statement, declaration or function
that a parse error touches stays raw, and so does every use of such a
declaration.  libclang guesses after an error (an undeclared function is
"int f()", an unknown type name is int) and stops reporting after the first
missing header; 0.4 to 0.7 lifted the guesses.  The file is now parsed with
keep-going so that every error is reported.  A forward goto to a label of
an enclosing block is BLOCK and LEAVE; a switch with fall-through or with a
break nested in a statement, and continue in a for loop that is not a
counted loop, use the same two nodes.  A union with a record or pointer
member is a STRUCT with "union": true (one member is live at a time).
Code 0.8: Claude (Fable 5.2), 23 Dec 2026.

Output: Plan42 JSON labelled with the newest specification a node needs
(1.2 when none needs 1.4 or later), with source {language: c, filename, sha256},
conversion_stats {structural_nodes, impl_blocks, unsupported_statements,
unsupported_expressions, warnings} and c_location on every node.
"""
from __future__ import annotations

import argparse
import base64
import bisect
import gzip
import hashlib
import json
import re
import sys
from pathlib import Path
from typing import Any, Optional

BEGIN = "PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN"
END = "PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END"
VERSION = "0.16"

# dev19: the 1.4 node tables (same directory; works under python3 -I)
sys.path.insert(0, str(Path(__file__).resolve().parent))
import plan42_v14 as v14  # noqa: E402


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
    BITS = {"&": "bit_and", "|": "bit_or", "^": "bit_xor", "<<": "shl", ">>": "shr"}
    MAX_ARRAY = 4096          # largest array written out as a list of defaults

    def __init__(self, ci: Any, path: Path, text: bytes) -> None:
        self.ci = ci
        self.tu_name = str(path)          # 0.10: __FILE__ in the main file
        self.K = ci.CursorKind
        import ctypes
        lib = ci.conf.lib
        lib.clang_getCursorBinaryOperatorKind.argtypes = [ci.Cursor]
        lib.clang_getCursorBinaryOperatorKind.restype = ctypes.c_int
        lib.clang_getCursorUnaryOperatorKind.argtypes = [ci.Cursor]
        lib.clang_getCursorUnaryOperatorKind.restype = ctypes.c_int
        lib.clang_getBinaryOperatorKindSpelling.argtypes = [ctypes.c_int]
        lib.clang_getBinaryOperatorKindSpelling.restype = ci._CXString
        # 0.6: sizeof values come from libclang's own constant evaluator
        try:
            lib.clang_Cursor_Evaluate.argtypes = [ci.Cursor]
            lib.clang_Cursor_Evaluate.restype = ctypes.c_void_p
            lib.clang_EvalResult_getKind.argtypes = [ctypes.c_void_p]
            lib.clang_EvalResult_getKind.restype = ctypes.c_int
            lib.clang_EvalResult_getAsLongLong.argtypes = [ctypes.c_void_p]
            lib.clang_EvalResult_getAsLongLong.restype = ctypes.c_longlong
            lib.clang_EvalResult_dispose.argtypes = [ctypes.c_void_p]
            lib.clang_EvalResult_dispose.restype = None
            self.can_evaluate = True
        except AttributeError:
            self.can_evaluate = False
        # 0.11: literal values come from the evaluator too (the tokens of a
        # literal that a macro supplies are not the literal)
        try:
            lib.clang_EvalResult_isUnsignedInt.argtypes = [ctypes.c_void_p]
            lib.clang_EvalResult_isUnsignedInt.restype = ctypes.c_uint
            lib.clang_EvalResult_getAsUnsigned.argtypes = [ctypes.c_void_p]
            lib.clang_EvalResult_getAsUnsigned.restype = ctypes.c_ulonglong
            lib.clang_EvalResult_getAsDouble.argtypes = [ctypes.c_void_p]
            lib.clang_EvalResult_getAsDouble.restype = ctypes.c_double
        except AttributeError:
            self.can_evaluate = False
        self.abi = "not recorded"
        self.typedef_names: dict[int, str] = {}
        self.return_record = False
        # 0.7: the function being lifted, and what its body does to variables
        self.fn: Any = None
        self.addr_taken: set[int] = set()
        self.renames: dict[int, str] = {}       # 0.9: a declaration's name in the spec
        self.file_names: set[str] = set()       # 0.9: names at file scope
        self.fn_goto = False
        self.fn_refs: dict[int, list[Any]] = {}
        self.fn_fors: list[Any] = []
        self.effects: dict[int, Any] = {}
        self.temp_counter = 0
        # 0.8: parse errors by file (offsets), and what they make unreliable
        self.err: dict[str, list[int]] = {}
        self.tainted: set[int] = set()
        # 0.8: labels a goto may LEAVE to; where break and continue go
        self.fn_gotos: dict[str, list[Any]] = {}
        self.open_labels: list[str] = []
        self.break_to: list[Optional[str]] = []
        self.continue_to: list[Optional[str]] = []
        self.block_counter = 0
        self.lib = lib
        self.LOOP_KINDS = (ci.CursorKind.WHILE_STMT, ci.CursorKind.DO_STMT, ci.CursorKind.FOR_STMT)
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
    # ------------------------------------------------- 0.8: parse errors
    PARSE_ERROR = "the parser reported an error here (often a missing header)"
    TAINTED = "use of a declaration the parser could not read (often a missing header)"

    def note_errors(self, tu: Any) -> int:
        """Record where the parser reported errors, and mark every
        declaration an error touches.  After an error libclang guesses: an
        undeclared function is "int f()", an unknown type name is int."""
        K = self.K
        n = 0
        for d in tu.diagnostics:
            if d.severity >= self.ci.Diagnostic.Error and d.location.file is not None:
                self.err.setdefault(d.location.file.name, []).append(d.location.offset)
                n += 1
        for offs in self.err.values():
            offs.sort()
        if not self.err:
            return 0
        inner = (K.FIELD_DECL, K.PARM_DECL, K.VAR_DECL, K.ENUM_CONSTANT_DECL, K.STRUCT_DECL, K.UNION_DECL, K.TYPEDEF_DECL, K.ENUM_DECL)
        for c in tu.cursor.get_children():
            if not self.touched(c):
                continue
            if c.kind == K.FUNCTION_DECL and c.is_definition():
                if not self.header_error(c):
                    continue                  # the error is in the body: statements deal with it
            self.tainted.add(c.hash)
            for d in c.walk_preorder():
                if d.kind in inner:
                    self.tainted.add(d.hash)
        return n

    def error_between(self, file: Any, a: int, b: int) -> bool:
        if file is None:
            return False
        offs = self.err.get(file.name)
        if not offs:
            return False
        i = bisect.bisect_left(offs, a)
        return i < len(offs) and offs[i] <= b

    def touched(self, c: Any) -> bool:
        """An error lies inside the cursor's extent."""
        if not self.err:
            return False
        e = c.extent
        return self.error_between(e.start.file, e.start.offset, e.end.offset)

    def header_error(self, fn: Any) -> bool:
        """An error in a function definition before its body: the return
        type or a parameter cannot be trusted."""
        body = [k for k in fn.get_children() if k.kind == self.K.COMPOUND_STMT]
        e = fn.extent
        end = body[-1].extent.start.offset - 1 if body else e.end.offset
        return self.error_between(e.start.file, e.start.offset, end)

    def own_error(self, c: Any) -> bool:
        """An error inside a statement but outside the statements it holds
        (those are checked when they are lifted)."""
        if not self.err or not self.touched(c):
            return False
        f = c.extent.start.file
        offs = self.err.get(f.name) if f is not None else None
        if not offs:
            return False
        a, b = c.extent.start.offset, c.extent.end.offset
        spans = [(k.extent.start.offset, k.extent.end.offset) for k in c.get_children() if k.kind.is_statement()]
        i = bisect.bisect_left(offs, a)
        while i < len(offs) and offs[i] <= b:
            if not any(x <= offs[i] <= y for x, y in spans):
                return True
            i += 1
        return False

    def tainted_type(self, t: Any) -> bool:
        """A type named through a declaration an error touched."""
        TK = self.ci.TypeKind
        for _ in range(12):
            try:
                d = t.get_declaration()
            except Exception:
                return False
            if d is not None and d.hash in self.tainted:
                return True
            k = t.kind
            if k == TK.POINTER:
                t = t.get_pointee()
            elif k in (TK.CONSTANTARRAY, TK.INCOMPLETEARRAY, TK.VARIABLEARRAY):
                t = t.get_array_element_type()
            elif k == TK.TYPEDEF:
                t = d.underlying_typedef_type
            elif k == TK.ELABORATED:
                t = t.get_named_type()
            else:
                return False
        return False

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

    # --------------------------------------------------------------- types
    def canon(self, t: Any) -> Any:
        return t.get_canonical()

    def int_info(self, t: Any) -> Optional[tuple[int, bool]]:
        """(width in bits, signed) of an integer type; None for anything
        else (enumerations and _Bool included: they are not wrapped)."""
        TK = self.ci.TypeKind
        k = self.canon(t).kind
        signed = {TK.CHAR_S: True, TK.SCHAR: True, TK.SHORT: True, TK.INT: True, TK.LONG: True, TK.LONGLONG: True,
                  TK.CHAR_U: False, TK.UCHAR: False, TK.USHORT: False, TK.UINT: False, TK.ULONG: False, TK.ULONGLONG: False}
        if k not in signed:
            return None
        width = self.canon(t).get_size() * 8
        if width not in (8, 16, 32, 64):
            return None
        return (width, signed[k])

    def is_pointer(self, t: Any) -> bool:
        return self.canon(t).kind == self.ci.TypeKind.POINTER

    def is_array(self, t: Any) -> bool:
        TK = self.ci.TypeKind
        return self.canon(t).kind in (TK.CONSTANTARRAY, TK.INCOMPLETEARRAY, TK.VARIABLEARRAY)

    def is_record(self, t: Any) -> bool:
        return self.canon(t).kind == self.ci.TypeKind.RECORD

    def is_function(self, t: Any) -> bool:
        TK = self.ci.TypeKind
        return self.canon(t).kind in (TK.FUNCTIONPROTO, TK.FUNCTIONNOPROTO)

    def record_decl(self, t: Any) -> Any:
        return self.canon(t).get_declaration()

    def union_ok(self, d: Any) -> bool:
        """0.8: a union is lifted (as a STRUCT that checks which member is
        live) when it has a record or pointer member.  A union of numbers
        only is there to read one member's bytes as another: that stays raw."""
        TK = self.ci.TypeKind
        for f in d.get_children():
            if f.kind == self.K.FIELD_DECL:
                ft = self.canon(f.type)
                while ft.kind in (TK.CONSTANTARRAY, TK.INCOMPLETEARRAY):
                    ft = self.canon(ft.get_array_element_type())
                if ft.kind in (TK.RECORD, TK.POINTER):
                    return True
        return False

    def struct_name(self, t: Any) -> str:
        d = self.record_decl(t)
        if d.kind == self.K.UNION_DECL and not self.union_ok(d):
            raise Unsupported("union of numbers (reading another member reinterprets the bytes)")
        return self.record_name(d)

    def record_name(self, d: Any) -> str:
        name = d.spelling or ""
        if not name or "unnamed" in name or "anonymous" in name:
            name = self.typedef_names.get(d.hash, "")
        if not name:
            # 0.8: a struct or union declared inside another and named only
            # by its field: <outer>_<field>
            parent = d.semantic_parent
            if parent is not None and parent.kind in (self.K.STRUCT_DECL, self.K.UNION_DECL):
                for f in parent.get_children():
                    if f.kind == self.K.FIELD_DECL and f.spelling:
                        ft = self.canon(f.type)
                        while ft.kind == self.ci.TypeKind.CONSTANTARRAY:
                            ft = self.canon(ft.get_array_element_type())
                        if ft.get_declaration().hash == d.hash:
                            return self.record_name(parent) + "_" + f.spelling
        if not name:
            raise Unsupported("anonymous struct")
        while name in getattr(self, "ordinary_names", ()):
            name += "_rec"                      # 0.14: the tag's own name space
        return name

    @staticmethod
    def unqualified(spelling: str) -> str:
        return " ".join(w for w in re.sub(r"\b(const|volatile|restrict|__restrict)\b", " ", spelling).split())

    def strip_parens(self, c: Any) -> Any:
        while c.kind == self.K.PAREN_EXPR and len(self.kids(c)) == 1:
            c = self.kids(c)[0]
        return c

    def is_zero_literal(self, c: Any) -> bool:
        c = self.strip(c)
        if c.kind == self.K.INTEGER_LITERAL:
            try:
                return self.expr(c)["value"] == 0
            except Unsupported:
                return False
        if c.kind == self.K.CSTYLE_CAST_EXPR and self.kids(c):
            return self.is_zero_literal(self.kids(c)[-1])
        return False

    def default_value(self, t: Any, budget: Optional[list[int]] = None) -> Any:
        """The value a zero-initialised object of a type holds."""
        TK = self.ci.TypeKind
        ct = self.canon(t)
        budget = budget if budget is not None else [self.MAX_ARRAY]
        if ct.kind == TK.CONSTANTARRAY:
            n = ct.get_array_size()
            budget[0] -= n
            if budget[0] < 0:
                raise Unsupported("array too large to write out")
            return {"op": "list", "items": [self.default_value(ct.get_array_element_type(), budget) for _ in range(n)]}
        if ct.kind in (TK.INCOMPLETEARRAY, TK.VARIABLEARRAY):
            raise Unsupported("variable-length array")
        if ct.kind == TK.RECORD:
            return {"op": "new", "class": self.struct_name(ct), "args": []}
        if ct.kind == TK.POINTER:
            return {"op": "nil"}
        if self.is_float(ct):
            return {"op": "literal", "value": 0.0}
        return {"op": "literal", "value": 0}

    def convert(self, v: Any, from_t: Any, to_t: Any) -> Any:
        """A C arithmetic conversion as Plan42: WRAP when an integer changes
        to a narrower width or a different signedness, CAST between whole
        and floating numbers; nothing when the value cannot change."""
        TK = self.ci.TypeKind
        fk, tk = self.canon(from_t).kind, self.canon(to_t).kind
        if tk == TK.BOOL and fk != TK.BOOL:
            return {"op": "cast", "to": "int", "expr": {"op": "neq", "left": v, "right": {"op": "literal", "value": 0}}}
        fi, ti = self.int_info(from_t), self.int_info(to_t)
        if fi and ti:
            need = ti[0] < fi[0] or (not ti[1] and fi[1]) or (ti[1] and not fi[1] and ti[0] <= fi[0])
            if not need:
                return v
            if isinstance(v, dict) and v.get("op") == "literal" and isinstance(v.get("value"), int) and not isinstance(v.get("value"), bool):
                lo = -(1 << (ti[0] - 1)) if ti[1] else 0
                hi = (1 << (ti[0] - 1)) - 1 if ti[1] else (1 << ti[0]) - 1
                if lo <= v["value"] <= hi:
                    return v
            return {"op": "wrap", "expr": v, "width": ti[0], "signed": ti[1]}
        if self.is_float(to_t) and (fi or fk in (TK.BOOL, TK.ENUM)):
            return {"op": "cast", "to": "float", "expr": v}
        if ti and self.is_float(from_t):
            return {"op": "cast", "to": "int", "expr": v}
        return v

    def unsigned_wrap(self, v: Any, t: Any) -> Any:
        """Unsigned arithmetic is modulo 2**width in C."""
        info = self.int_info(t)
        if info and not info[1]:
            return {"op": "wrap", "expr": v, "width": info[0], "signed": False}
        return v

    def narrow_store(self, v: Any, t: Any) -> Any:
        """The value a compound assignment stores back: wrapped when the
        target is unsigned or narrower than int."""
        info = self.int_info(t)
        if info and (not info[1] or info[0] < 32):
            return {"op": "wrap", "expr": v, "width": info[0], "signed": info[1]}
        return v

    @staticmethod
    def truth(v: Any) -> dict[str, Any]:
        """0.9: a C truth value used as a value is the int 0 or 1."""
        return {"op": "cast", "to": "int", "expr": v, "c_truth": True}

    def as_condition(self, c: Any) -> Any:
        """0.9: an operand of && , || or ! as a truth value: a C truth value
        as it is; any other scalar compared with zero (a pointer with nil)."""
        sa = self.strcmp_args(c)
        if sa is not None:
            return {"op": "neq", "left": self.text_value(sa[0]), "right": self.text_value(sa[1])}   # 0.12
        v = self.expr(c)
        if isinstance(v, dict) and v.get("c_truth"):
            return v["expr"]
        zero = {"op": "nil"} if self.is_pointer(c.type) else {"op": "literal", "value": 0}
        return {"op": "neq", "left": v, "right": zero}

    def by_value(self, v: Any, t: Any) -> Any:
        """A struct is copied when it is assigned, passed or returned."""
        if self.is_record(t) and not (isinstance(v, dict) and v.get("op") in {"new", "copy"}):
            return {"op": "copy", "expr": v}
        return v

    @staticmethod
    def neg(v: Any) -> Any:
        if isinstance(v, dict) and v.get("op") == "literal" and isinstance(v.get("value"), int) and not isinstance(v.get("value"), bool):
            return {"op": "literal", "value": -v["value"]}
        return {"op": "sub", "left": {"op": "literal", "value": 0}, "right": v}

    @staticmethod
    def deref(ptr: Any) -> Any:
        """*p; *&x is x."""
        if isinstance(ptr, dict) and ptr.get("op") == "addr_of":
            return ptr["target"]
        return {"op": "deref", "ptr": ptr}

    @staticmethod
    def addr_of(place: Any) -> Any:
        """&x; &*p is p."""
        if isinstance(place, dict) and place.get("op") == "deref":
            return place["ptr"]
        return {"op": "addr_of", "target": place}

    def sizeof(self, c: Any) -> dict[str, Any]:
        toks = [t.spelling for t in c.get_tokens()]
        if toks and toks[0] == "sizeof":
            what = " ".join(toks[1:]).strip()
            if what.startswith("(") and what.endswith(")"):
                what = what[1:-1].strip()
        elif not toks:
            # 0.15: written by a macro in another file, the expression has no
            # tokens (libyaml's EVENT_INIT macros, sizeof(yaml_event_t)).  It
            # is sizeof or alignof; the evaluator's value tells them apart
            # when the operand's size and alignment differ, and gives the
            # same value when they are equal.
            kids = self.kids(c)
            operand = self.canon(kids[0].type) if kids else None
            value = self.evaluate(c)
            if operand is None or value is None or value != operand.get_size():
                raise Unsupported("alignof or an expression the parser could not resolve")
            what = self.unqualified(kids[0].type.spelling)
        else:
            raise Unsupported("alignof or an expression the parser could not resolve")
        node: dict[str, Any] = {"op": "sizeof", "type": what or "?"}
        if self.can_evaluate:
            res = self.lib.clang_Cursor_Evaluate(c)
            if res:
                try:
                    if self.lib.clang_EvalResult_getKind(res) == 1:      # CXEval_Int
                        node["bytes"] = int(self.lib.clang_EvalResult_getAsLongLong(res))
                        node["abi"] = self.abi
                finally:
                    self.lib.clang_EvalResult_dispose(res)
        return node

    # --------------------------------------------------------- expressions
    def implicit(self, outer: Any, inner: Any) -> Any:
        """An implicit conversion (libclang shows it as an unexposed
        expression with one child): array decay, function decay, the null
        pointer, an arithmetic conversion, or nothing."""
        K = self.K
        TK = self.ci.TypeKind
        to_t, from_t = self.canon(outer.type), self.canon(inner.type)
        if to_t.kind == TK.INVALID or from_t.kind == TK.INVALID:
            return self.expr(inner)
        if to_t.kind == TK.POINTER and self.is_array(from_t):
            if self.strip(inner).kind == K.STRING_LITERAL:
                # 0.12 (Plan42 1.10): a pointer to a new list of char codes
                # ending in 0.  Before, the literal was Plan42 text, so s[0]
                # was the text "c" (C: 99), s + 1 failed, and an array that
                # held the text could not be written.
                return self.c_bytes(inner)
            return {"op": "addr_of", "target": {"op": "index", "obj": self.expr(inner), "index": {"op": "literal", "value": 0}}}
        if self.is_function(from_t):
            core = self.strip(inner)
            if core.kind == K.DECL_REF_EXPR:
                return {"op": "func_ref", "name": core.spelling}
            return self.expr(inner)
        if to_t.kind == TK.POINTER and (self.int_info(from_t) or from_t.kind in (TK.BOOL, TK.ENUM)):
            if self.is_zero_literal(inner):
                return {"op": "nil"}
            raise Unsupported("conversion of an integer to a pointer")
        if to_t.kind == TK.POINTER or from_t.kind == TK.POINTER:
            if to_t.kind == TK.BOOL:
                return {"op": "cast", "to": "int", "expr": {"op": "neq", "left": self.expr(inner), "right": {"op": "nil"}}}
            if to_t.kind != TK.POINTER:
                raise Unsupported("conversion of a pointer to an integer")
            made = self.maybe_alloc(inner, to_t)         # 0.7: T *p = malloc(...)
            if made is not None:
                return made
            return self.expr(inner)
        return self.convert(self.expr(inner), from_t, to_t)

    def lvalue(self, c: Any) -> Any:
        """A place: a variable name, or an index, attribute or deref node."""
        c = self.strip_parens(c)
        K = self.K
        if c.kind == K.DECL_REF_EXPR:
            ref = c.referenced
            if ref is not None and ref.kind == K.FUNCTION_DECL:
                raise Unsupported("assignment to a function")
            return self.vname(ref, c.spelling)                # 0.9
        if c.kind in (K.ARRAY_SUBSCRIPT_EXPR, K.MEMBER_REF_EXPR):
            if c.kind == K.MEMBER_REF_EXPR and c.referenced is not None and c.referenced.is_bitfield():
                raise Unsupported("bit-field as a place")
            return self.expr(c)
        if c.kind == K.UNARY_OPERATOR and self.unary_token(c)[0] == "*":
            v = self.deref(self.expr(self.kids(c)[0]))
            return v
        raise Unsupported("place that is not a variable, an element, a member or *p")

    def expr(self, c: Any) -> Any:
        c = self.strip_parens(c)
        K = self.K
        TK = self.ci.TypeKind
        k = c.kind
        if self.effects:                       # 0.7: an effect moved out of this expression
            moved = self.effects.get(c.hash)
            if moved is not None:
                return moved
        if self.tainted:                       # 0.8
            ref = c.referenced if k in (K.DECL_REF_EXPR, K.MEMBER_REF_EXPR, K.CALL_EXPR) else None
            if (ref is not None and ref.hash in self.tainted) or self.tainted_type(c.type):
                raise Unsupported(self.TAINTED)
        if k == K.UNEXPOSED_EXPR:
            ch = self.kids(c)
            if len(ch) == 1:
                return self.implicit(c, ch[0])
            raise Unsupported("an expression the parser could not resolve (often a missing header)")
        if k == K.INTEGER_LITERAL:
            # 0.11: the evaluator's value.  0.10 read the first token, and a
            # literal that a macro in another file supplies has none: it
            # was lifted as 0 (N, EXIT_FAILURE, INT_MAX) without a message.
            value = self.literal_number(c, 1)
            if value is None:
                raise Unsupported("integer literal the evaluator could not read")
            return {"op": "literal", "value": value}
        if k == K.FLOATING_LITERAL:
            # 0.11: a double or float literal only; a long double one has
            # more precision and range than a Plan42 number (0x1p10000L is
            # inf as a double), and a literal that overflows has no JSON form
            if self.canon(c.type).kind not in (self.ci.TypeKind.DOUBLE, self.ci.TypeKind.FLOAT):
                raise Unsupported("long double literal (more precision than a Plan42 number)")
            value = self.literal_number(c, 2)
            if value is None or value != value or value in (float("inf"), float("-inf")):
                raise Unsupported("floating literal")
            return {"op": "literal", "value": value}
        if k == K.STRING_LITERAL:
            # 0.10: the literal as the compiler sees it (libclang's spelling:
            # adjacent pieces joined, macros expanded).  The tokens of the
            # cursor's extent are not it when the literal comes from a macro:
            # empty when the macro is in another file (0.9 lifted "" there,
            # without a message), the text from the #define to the use when
            # it is in the same file.
            sp = c.spelling
            if not (len(sp) >= 2 and sp[0] == '"' and sp[-1] == '"'):
                raise Unsupported("prefixed or macro string literal")
            value = self.c_text(sp)
            loc = c.location.file
            if loc is not None and value in {loc.name, str(self.tu_name)}:
                raise Unsupported("__FILE__ (the name depends on how the compiler is called)")
            return {"op": "literal", "value": value}
        if k == K.CHARACTER_LITERAL:
            # 0.11: the evaluator's value (an int, as C has it: '\\xff' is -1
            # where char is signed); the spelling only when it is the literal
            value = self.literal_number(c, 1)
            if value is None:
                raise Unsupported("character literal")
            toks = [t.spelling for t in c.get_tokens()]
            node = {"op": "literal", "value": value}
            if len(toks) == 1 and toks[0].startswith("'"):
                node["c_char"] = toks[0]
            return node
        if hasattr(K, "GNU_NULL_EXPR") and k == K.GNU_NULL_EXPR:
            return {"op": "nil"}
        if k == K.DECL_REF_EXPR:
            ref = c.referenced
            if ref is not None and ref.kind == K.ENUM_CONSTANT_DECL:
                return c.spelling            # an enumerator is a constant name
            if ref is not None and ref.kind == K.FUNCTION_DECL:
                return {"op": "func_ref", "name": c.spelling}
            if ref is not None and ref.kind in (K.VAR_DECL, K.PARM_DECL):
                return self.vname(ref, c.spelling)            # 0.9
            return c.spelling
        if k == K.BINARY_OPERATOR:
            left, right = self.kids(c)
            op = self.op_token(c, left)
            lp, rp = self.is_pointer(left.type), self.is_pointer(right.type)
            # 0.9 (Plan42 dev24): in C a comparison, && , || and ! are the int
            # 0 or 1.  They are CAST int around the truth value, marked; a pass
            # after the lift (strip_truth_casts) removes the cast wherever the
            # value is a condition.  Before, return a == b gave a boolean
            # (python3 printed True), and 5 && 7 gave 7.
            if op in self.COMPARE:
                # 0.12: strcmp(a, b) compared with 0 is a comparison of the two
                # texts (C compares as unsigned char, which for UTF-8 is code
                # point order, as Plan42 compares text)
                flip = {"lt": "gt", "lte": "gte", "gt": "lt", "gte": "lte", "eq": "eq", "neq": "neq"}
                for call, other, cmp in ((left, right, self.COMPARE[op]), (right, left, flip[self.COMPARE[op]])):
                    sa = self.strcmp_args(call)
                    if sa is not None and self.evaluate(other) == 0:
                        return self.truth({"op": cmp, "left": self.text_value(sa[0]), "right": self.text_value(sa[1])})
                return self.truth({"op": self.COMPARE[op], "left": self.expr(left), "right": self.expr(right)})
            if op == "&&":
                return self.truth({"op": "and", "left": self.as_condition(left), "right": self.as_condition(right)})
            if op == "||":
                return self.truth({"op": "or", "left": self.as_condition(left), "right": self.as_condition(right)})
            if op in {"+", "-"} and (lp or rp):
                if lp and rp:
                    if op != "-":
                        raise Unsupported("sum of two pointers")
                    return {"op": "ptr_diff", "left": self.expr(left), "right": self.expr(right)}
                if op == "-" and rp:
                    raise Unsupported("integer minus pointer")
                ptr, count = (left, right) if lp else (right, left)
                n = self.expr(count)
                return {"op": "ptr_offset", "ptr": self.expr(ptr), "offset": n if op == "+" else self.neg(n)}
            if op in self.ARITH:
                return self.unsigned_wrap({"op": self.ARITH[op], "left": self.expr(left), "right": self.expr(right)}, c.type)
            if op == "/":
                if self.is_float(c.type):
                    return {"op": "div", "left": self.expr(left), "right": self.expr(right)}
                return {"op": "trunc_div", "left": self.expr(left), "right": self.expr(right)}
            if op == "%":
                return {"op": "trunc_mod", "left": self.expr(left), "right": self.expr(right)}
            if op in self.BITS:
                node = {"op": self.BITS[op], "left": self.expr(left), "right": self.expr(right)}
                info = self.int_info(c.type)
                if op == "<<" and info:
                    node["width"], node["signed"] = info
                return node
            if op == ",":
                raise Unsupported("comma operator")
            raise Unsupported(f"assignment inside an expression ({op})")
        if k == K.UNARY_OPERATOR:
            op, prefix = self.unary_token(c)
            inner = self.kids(c)[0]
            if op == "!":
                cond = self.as_condition(inner)
                return self.truth({"op": "not", "value": cond, "expr": cond})
            if op == "-" and prefix:
                return self.unsigned_wrap(self.neg(self.expr(inner)), c.type)
            if op == "+" and prefix:
                return self.expr(inner)
            if op in {"++", "--"}:
                raise Unsupported("increment inside an expression")
            if op == "&":
                core = self.strip_parens(inner)
                if core.kind == K.DECL_REF_EXPR and core.referenced is not None and core.referenced.kind == K.FUNCTION_DECL:
                    return {"op": "func_ref", "name": core.spelling}
                if self.is_array(core.type):
                    raise Unsupported("address of a whole array")
                place = self.lvalue(core)
                if isinstance(place, dict) and place.get("op") == "deref":
                    return place["ptr"]                 # &*p, &p[i]
                return {"op": "addr_of", "target": place}
            if op == "*":
                if self.is_pointer(inner.type) and self.is_function(self.canon(inner.type).get_pointee()):
                    return self.expr(inner)              # *fp is fp
                return self.deref(self.expr(inner))
            if op == "~":
                node = {"op": "bit_not", "value": self.expr(inner)}
                info = self.int_info(c.type)
                if info:
                    node["width"], node["signed"] = info
                return node
            raise Unsupported(f"unary {op}")
        if k == K.CALL_EXPR:
            ch = self.kids(c)
            if not ch:
                raise Unsupported("call without a callee")
            callee = self.strip(ch[0])
            args = [self.by_value(self.expr(a), a.type) for a in ch[1:]]
            if callee.kind == K.DECL_REF_EXPR and callee.referenced is not None and callee.referenced.kind == K.FUNCTION_DECL:
                if callee.spelling in {"abs", "labs", "llabs"} and len(args) == 1 and not self.defines(callee.referenced):
                    return {"op": "impl_use", "name": "preferred.math.abs", "args": args}
                # 0.9: a C library function this front end does not lift (memcpy,
                # memset, strcat, malloc of bytes, a printf with a width...) is
                # not a Plan42 routine: as a CALL it named a routine no target
                # defines, and every target failed when it ran.  It stays raw.
                if self.is_library(callee.referenced):
                    raise Unsupported(f"C library function {callee.spelling} has no Plan42 form")
                return {"op": "call", "routine": callee.spelling, "args": args}
            # a call through a pointer: fp(x), (*fp)(x), table[i](x), s->handler(x)
            # 0.9: (*fp)(x) is fp(x) only when fp is itself a function pointer;
            # (*f)(x) with f a pointer to a function pointer reads the pointer
            # first (fn_heap.c: the call went to the cell, not the function)
            if callee.kind == K.UNARY_OPERATOR and self.unary_token(callee)[0] == "*":
                operand = self.kids(callee)[0]
                pointee = self.canon(operand.type).get_pointee() if self.is_pointer(operand.type) else None
                if pointee is not None and self.canon(pointee).kind in (self.ci.TypeKind.FUNCTIONPROTO, self.ci.TypeKind.FUNCTIONNOPROTO):
                    callee = operand
            return {"op": "invoke", "callee": self.expr(callee), "args": args}
        if k == K.ARRAY_SUBSCRIPT_EXPR:
            base, key = self.kids(c)
            b = self.strip_parens(base)
            if b.kind == K.UNEXPOSED_EXPR and len(self.kids(b)) == 1 and self.is_array(self.kids(b)[0].type):
                obj = self.expr(self.kids(b)[0])         # an array: an element of it
                return {"op": "index", "obj": obj, "collection": obj, "index": self.expr(key), "key": self.expr(key)}
            if self.is_array(b.type):
                obj = self.expr(b)
                return {"op": "index", "obj": obj, "collection": obj, "index": self.expr(key), "key": self.expr(key)}
            if not self.is_pointer(base.type):
                raise Unsupported("subscript of a value that is neither an array nor a pointer")
            return {"op": "deref", "ptr": {"op": "ptr_offset", "ptr": self.expr(base), "offset": self.expr(key)}}
        if k == K.MEMBER_REF_EXPR:
            ch = self.kids(c)
            if not ch:
                raise Unsupported("member without an object")
            base_t = self.canon(ch[0].type)
            arrow = base_t.kind == TK.POINTER
            rec = self.canon(base_t.get_pointee()) if arrow else base_t
            if rec.kind == TK.RECORD:
                rd = rec.get_declaration()
                if rd.kind == K.UNION_DECL and not self.union_ok(rd):
                    raise Unsupported("union of numbers (reading another member reinterprets the bytes)")
                fd = c.referenced
                if fd is not None and fd.semantic_parent is not None and fd.semantic_parent.hash != rd.hash:
                    raise Unsupported("member of an anonymous struct or union")
            obj = self.deref(self.expr(ch[0])) if arrow else self.expr(ch[0])
            return {"op": "attribute", "obj": obj, "name": c.spelling}
        if k == K.CONDITIONAL_OPERATOR:
            cond, a, b = self.kids(c)
            return {"op": "ternary", "cond": self.expr(cond), "then": self.expr(a), "else": self.expr(b)}
        if k == K.CSTYLE_CAST_EXPR:
            inner = self.kids(c)[-1]
            to_t, from_t = self.canon(c.type), self.canon(inner.type)
            if to_t.kind == TK.VOID:
                return self.expr(inner)
            if to_t.kind == TK.POINTER:
                if self.int_info(from_t) or from_t.kind in (TK.BOOL, TK.ENUM):
                    if self.is_zero_literal(inner):
                        return {"op": "nil"}
                    raise Unsupported("cast of an integer to a pointer")
                made = self.maybe_alloc(inner, to_t)     # 0.7: (T *)malloc(...)
                if made is not None:
                    return made
                src = self.strip(inner).type if self.is_array(self.strip(inner).type) else inner.type
                src_t = self.canon(src)
                a = self.canon(to_t.get_pointee())
                b = self.canon(src_t.get_pointee()) if src_t.kind == TK.POINTER else self.canon(src_t.get_array_element_type())
                same = self.unqualified(a.spelling) == self.unqualified(b.spelling)
                if not (same or a.kind == TK.VOID or b.kind == TK.VOID):
                    raise Unsupported("pointer cast that changes the pointee type")
                return self.expr(inner)
            if from_t.kind == TK.POINTER or self.is_array(from_t):
                raise Unsupported("cast of a pointer to an integer")
            return self.convert(self.expr(inner), from_t, to_t)
        if k == K.INIT_LIST_EXPR:
            return self.init_list(c)
        if k == K.CXX_UNARY_EXPR:
            return self.sizeof(c)
        raise Unsupported(f"{k.name.lower()}")

    # ------------------------------------------------------ 0.7: allocation
    def literal_number(self, c: Any, kind: int) -> Any:
        """0.11: a numeric literal's value from libclang's evaluator: kind 1
        an int (unsigned where the literal's type is), kind 2 a double."""
        if not self.can_evaluate:
            return None
        res = self.lib.clang_Cursor_Evaluate(c)
        if not res:
            return None
        try:
            if self.lib.clang_EvalResult_getKind(res) != kind:
                return None
            if kind == 2:
                return float(self.lib.clang_EvalResult_getAsDouble(res))
            if self.lib.clang_EvalResult_isUnsignedInt(res):
                return int(self.lib.clang_EvalResult_getAsUnsigned(res))
            return int(self.lib.clang_EvalResult_getAsLongLong(res))
        finally:
            self.lib.clang_EvalResult_dispose(res)

    def evaluate(self, c: Any) -> Optional[int]:
        """The value of an integer constant expression, or None."""
        if not self.can_evaluate:
            return None
        res = self.lib.clang_Cursor_Evaluate(c)
        if not res:
            return None
        try:
            if self.lib.clang_EvalResult_getKind(res) == 1:
                return int(self.lib.clang_EvalResult_getAsLongLong(res))
        finally:
            self.lib.clang_EvalResult_dispose(res)
        return None

    def count_of(self, c: Any, size: int) -> Optional[Any]:
        """How many objects of `size` bytes a byte count is, or None when it
        is not evidently a whole number of them."""
        value = self.evaluate(c)
        if value is not None:
            return {"op": "literal", "value": value // size} if value % size == 0 and value >= 0 else None
        core = self.strip(c)
        if core.kind == self.K.BINARY_OPERATOR and self.op_token(core, self.kids(core)[0]) == "*":
            left, right = self.kids(core)
            for const, other in ((left, right), (right, left)):
                m = self.evaluate(const)
                if m is not None and m > 0 and m % size == 0:
                    n = self.expr(other)
                    return n if m == size else {"op": "mul", "left": n, "right": {"op": "literal", "value": m // size}}
        return None

    def maybe_alloc(self, inner: Any, to_ptr: Any) -> Optional[dict[str, Any]]:
        """malloc(sizeof(T)), malloc(n * sizeof(T)) or calloc(n, sizeof(T))
        converted to T *: ALLOC of that many T.  None when the call is
        anything else (a byte buffer, a size that is not a multiple of T):
        it then stays an external call, as before."""
        K = self.K
        TK = self.ci.TypeKind
        call = self.strip(inner)
        if call.kind != K.CALL_EXPR:
            return None
        ch = self.kids(call)
        callee = self.strip(ch[0]) if ch else None
        if callee is None or callee.kind != K.DECL_REF_EXPR or callee.referenced is None \
                or callee.referenced.kind != K.FUNCTION_DECL or callee.spelling not in {"malloc", "calloc"} \
                or self.defines(callee.referenced):
            return None
        elem = self.canon(self.canon(to_ptr).get_pointee())
        size = elem.get_size()
        if elem.kind in (TK.VOID, TK.CHAR_S, TK.CHAR_U, TK.SCHAR, TK.UCHAR) or size <= 0:
            return None                         # bytes or text: not a typed object
        try:
            typ = self.field_type(elem)
            if "count" in typ:
                return None
            args = ch[1:]
            if callee.spelling == "malloc" and len(args) == 1:
                count = self.count_of(args[0], size)
            elif callee.spelling == "calloc" and len(args) == 2:
                count = None
                for n, sz in ((args[0], args[1]), (args[1], args[0])):
                    if self.evaluate(sz) == size:
                        count = self.expr(n)
                        break
            else:
                count = None
        except Unsupported:
            return None
        if count is None:
            return None
        return {"op": "alloc", "type": typ["type"], "count": count, "c_type": elem.spelling}

    # --------------------------------- 0.7: what a function does to variables
    def enter_function(self, fn: Any) -> None:
        K = self.K
        self.fn = fn
        self.addr_taken = set()
        self.fn_goto = False
        self.fn_refs = {}
        self.fn_fors = []
        if fn is None:
            return
        self.rename_shadows(fn)
        self.fn_gotos = {}
        self.open_labels = []
        self.break_to = []
        self.continue_to = []
        for n in fn.walk_preorder():
            k = n.kind
            if k in (K.GOTO_STMT, K.LABEL_STMT, K.INDIRECT_GOTO_STMT):
                self.fn_goto = True
                if k == K.GOTO_STMT:
                    refs = self.kids(n)
                    self.fn_gotos.setdefault(refs[0].spelling if refs else "", []).append(n)
                elif k == K.INDIRECT_GOTO_STMT:
                    self.fn_gotos.setdefault("", []).append(n)       # it may go to any label
            elif self.err and k in (K.VAR_DECL, K.PARM_DECL) and self.touched(n):
                self.tainted.add(n.hash)                             # 0.8: a local the parser guessed
            elif k == K.FOR_STMT:
                self.fn_fors.append(n)
            elif k == K.DECL_REF_EXPR and n.referenced is not None:
                self.fn_refs.setdefault(n.referenced.hash, []).append(n)
            elif k == K.UNARY_OPERATOR:
                try:
                    op = self.unary_token(n)[0]
                except Unsupported:
                    op = ""                  # __extension__, __real__, __imag__: not address-of
                if op == "&":
                    for d in n.walk_preorder():
                        if d.kind == K.DECL_REF_EXPR and d.referenced is not None:
                            self.addr_taken.add(d.referenced.hash)

    def local_scalar(self, decl: Any) -> bool:
        """A parameter or automatic local that is not an array or a struct
        and whose address is never taken: nothing but an assignment to its
        name can change it."""
        K = self.K
        if decl is None or self.fn is None:
            return False
        if decl.kind == K.VAR_DECL:
            parent = decl.semantic_parent
            SC = self.ci.StorageClass
            if parent is None or parent.kind != K.FUNCTION_DECL or decl.storage_class in (SC.STATIC, SC.EXTERN):
                return False
        elif decl.kind != K.PARM_DECL:
            return False
        if self.is_array(decl.type) or self.is_record(decl.type):
            return False
        return decl.hash not in self.addr_taken

    def invariant(self, c: Any, body: Any) -> bool:
        """True when an expression has the same value on every pass of a
        loop body: constants, sizeof, and local scalars the body does not
        assign, combined by arithmetic."""
        K = self.K
        k = c.kind
        if k in (K.INTEGER_LITERAL, K.CHARACTER_LITERAL, K.CXX_UNARY_EXPR):
            return True
        if k == K.DECL_REF_EXPR:
            ref = c.referenced
            if ref is not None and ref.kind == K.ENUM_CONSTANT_DECL:
                return True
            return self.local_scalar(ref) and not self.assigns(body, c.spelling)
        ch = self.kids(c)
        if k in (K.PAREN_EXPR, K.UNEXPOSED_EXPR, K.CSTYLE_CAST_EXPR):
            exprs = [x for x in ch if x.kind.is_expression()]
            return len(exprs) == 1 and self.invariant(exprs[0], body)
        try:
            if k == K.BINARY_OPERATOR and len(ch) == 2:
                return self.op_token(c, ch[0]) in {"+", "-", "*", "/", "%", "<<", ">>", "&", "|"} \
                    and self.invariant(ch[0], body) and self.invariant(ch[1], body)
            if k == K.UNARY_OPERATOR and len(ch) == 1:
                return self.unary_token(c)[0] in {"-", "+", "~"} and self.invariant(ch[0], body)
        except Unsupported:
            return False
        return False

    def has_own_break(self, c: Any) -> bool:
        K = self.K
        stack = [(c, True)]
        while stack:
            n, root = stack.pop()
            if n.kind == K.BREAK_STMT:
                return True
            if not root and n.kind in (K.FOR_STMT, K.WHILE_STMT, K.DO_STMT, K.SWITCH_STMT):
                continue
            stack.extend((x, False) for x in self.kids(n))
        return False

    def for_init_writes(self, loop: Any, decl_hash: int) -> bool:
        """True when a for statement's init assigns the variable without
        reading it."""
        K = self.K
        try:
            init = self.for_clauses(loop)[0]
        except Unsupported:
            return False
        if init is None or init.kind == K.DECL_STMT:
            return False
        for part in self.comma_list(init):
            p0 = self.strip(part)
            if p0.kind != K.BINARY_OPERATOR:
                continue
            left, right = self.kids(p0)
            try:
                if self.op_token(p0, left) != "=":
                    continue
            except Unsupported:
                continue
            l0 = self.strip(left)
            if l0.kind == K.DECL_REF_EXPR and l0.referenced is not None and l0.referenced.hash == decl_hash:
                return not any(d.kind == K.DECL_REF_EXPR and d.referenced is not None and d.referenced.hash == decl_hash
                               for d in right.walk_preorder())
        return False

    def loop_var_dead(self, loop: Any, decl: Any) -> bool:
        """True when nothing can read the value a for loop leaves in its
        variable: every other use of the variable is inside a for statement
        that sets it first and does not contain this loop."""
        if self.fn is None or self.fn_goto or decl is None:
            return False
        s, e = loop.extent.start.offset, loop.extent.end.offset
        for ref in self.fn_refs.get(decl.hash, []):
            o = ref.extent.start.offset
            if s <= o < e:
                continue
            covered = False
            for other in self.fn_fors:
                os_, oe = other.extent.start.offset, other.extent.end.offset
                if os_ <= o < oe and not (os_ <= s and e <= oe) and self.for_init_writes(other, decl.hash):
                    covered = True
                    break
            if not covered:
                return False
        return True

    # ------------------------- 0.7: effects inside an expression, moved out
    def comma_list(self, c: Any) -> list[Any]:
        """a, b, c as [a, b, c]; anything else as [it].  0.14: (void)e, a
        value thrown away on purpose, is e (cJSON writes
        (void)(a = a->next), b = b->next in for steps)."""
        K = self.K
        c0 = self.strip_parens(c)
        if c0.kind == K.CSTYLE_CAST_EXPR and c0.type.kind == self.ci.TypeKind.VOID and len(self.kids(c0)) == 1:
            return self.comma_list(self.kids(c0)[0])
        if c0.kind == K.BINARY_OPERATOR and len(self.kids(c0)) == 2:
            left, right = self.kids(c0)
            try:
                if self.op_token(c0, left) == ",":
                    return self.comma_list(left) + self.comma_list(right)
            except Unsupported:
                pass
        return [c]

    def gather_effects(self, c: Any, conditional: bool, out: list[tuple[str, Any, bool]], top: bool = False) -> None:
        """Assignments and increments inside an expression, innermost first:
        (when, cursor, conditional).  when is "pre" (the value is read after
        the effect) or "post" (before).  conditional: under the right side
        of && or ||, or a branch of ?:."""
        K = self.K
        k = c.kind
        ch = self.kids(c)
        if k in (K.PAREN_EXPR, K.UNEXPOSED_EXPR) and len(ch) == 1:
            self.gather_effects(ch[0], conditional, out, top)
            return
        if k == K.BINARY_OPERATOR and len(ch) == 2:
            op = self.op_token(c, ch[0])
            if op in {"&&", "||"}:
                self.gather_effects(ch[0], conditional, out)
                self.gather_effects(ch[1], True, out)
                return
            if op == ",":
                raise Unsupported("comma operator")
            if op == "=":
                if not top and self.split_form(c):
                    # 0.16: x = A ? B : C with effects in B or C is one
                    # effect; hoist runs it as cond_assign's if statement
                    self.gather_effects(ch[0], conditional, out)
                    out.append(("pre", c, conditional))
                    return
                self.gather_effects(ch[0], conditional, out)
                self.gather_effects(ch[1], conditional, out)
                if not top:
                    out.append(("pre", c, conditional))
                return
        elif k == K.COMPOUND_ASSIGNMENT_OPERATOR:
            for x in ch:
                self.gather_effects(x, conditional, out)
            if not top:
                out.append(("pre", c, conditional))
            return
        elif k == K.UNARY_OPERATOR and len(ch) == 1:
            op, prefix = self.unary_token(c)
            if op in {"++", "--"}:
                self.gather_effects(ch[0], conditional, out)
                if not top:
                    out.append(("pre" if prefix else "post", c, conditional))
                return
        elif k == K.CONDITIONAL_OPERATOR and len(ch) == 3:
            self.gather_effects(ch[0], conditional, out)
            self.gather_effects(ch[1], True, out)
            self.gather_effects(ch[2], True, out)
            return
        for x in ch:
            self.gather_effects(x, conditional, out)

    def has_inner_effects(self, c: Any) -> bool:
        out: list[tuple[str, Any, bool]] = []
        try:
            self.gather_effects(c, False, out)
        except Unsupported:
            return True
        return bool(out)

    def hoist(self, c: Any, top: bool = False) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
        """Move the assignments and increments inside one full expression
        out of it: statements to run before it and after it.  Only when the
        result cannot differ from C: each effect is unconditional, on a
        local scalar whose address is never taken, and that variable
        appears nowhere else in the expression."""
        K = self.K
        found: list[tuple[str, Any, bool]] = []
        self.gather_effects(c, False, found, top)
        pre: list[dict[str, Any]] = []
        post: list[dict[str, Any]] = []
        # 0.13: cursors inside the value an assignment stores (a call there
        # runs where the assignment runs, before the rest of the expression)
        in_rhs: set[int] = set()
        for _, e, _ in found:
            if e.kind in (K.BINARY_OPERATOR, K.COMPOUND_ASSIGNMENT_OPERATOR) and len(self.kids(e)) == 2:
                in_rhs.update(n.hash for n in self.kids(e)[1].walk_preorder())
        for when, e, conditional in found:
            what = "increment inside an expression" if e.kind == K.UNARY_OPERATOR else "assignment inside an expression (=)"
            if conditional:
                raise Unsupported(what + ", under &&, || or ?:")
            target = self.strip_parens(self.kids(e)[0])
            if target.kind == K.DECL_REF_EXPR and self.local_scalar(target.referenced):
                h = target.referenced.hash
                uses = sum(1 for d in c.walk_preorder() if d.kind == K.DECL_REF_EXPR and d.referenced is not None and d.referenced.hash == h)
                if uses != 1:
                    raise Unsupported(what + ", on a variable the expression also reads")
                # 0.13: the variable's name in the spec (0.12 used the C
                # spelling, so an inner x renamed x__2 read the outer x)
                moved: Any = self.vname(target.referenced, target.spelling)
            else:
                # 0.13: a place that is not a local scalar (p->v, a[i], *p, a
                # file-scope variable).  Moved out only when nothing else in
                # the expression can see it change: the place is computed
                # without effects, and no call runs beside it (a call inside
                # an assigned value runs with that assignment).  The value
                # used is the place read again after the store, which is the
                # value C gives the assignment.
                if not self.pure(target):
                    raise Unsupported(what + ", to a place computed with effects")
                if any(n.kind == K.CALL_EXPR and n.hash not in in_rhs for n in c.walk_preorder()):
                    raise Unsupported(what + ", to a place that is not a local scalar, with a call beside it")
                moved = self.expr(target)
            if self.split_form(e):
                # 0.16: (c = shgetc(f)) >= 0 -- the ?: runs first as an if
                # statement.  Nothing else in the expression may see what
                # its branches change: no call outside it, and no other
                # mention of a variable they change.
                inside = {n.hash for n in e.walk_preorder()}
                changed = self.changed_decls(self.kids(e)[1])
                for n in c.walk_preorder():
                    if n.hash in inside:
                        continue
                    if n.kind == K.CALL_EXPR or (n.kind == K.DECL_REF_EXPR and n.referenced is not None
                                                 and n.referenced.hash in changed):
                        raise Unsupported(what + ", under &&, || or ?:")
                saved = dict(self.effects)
                try:
                    nodes = self.cond_assign(e)
                finally:
                    self.effects = saved
                if nodes is None:
                    raise Unsupported(what + ", under &&, || or ?:")
                (pre if when == "pre" else post).extend(nodes)
                self.effects[e.hash] = moved
                continue
            node = self.expr_stmt(e)
            (pre if when == "pre" else post).append(node)
            self.effects[e.hash] = moved
        return pre, post

    def temp(self, stem: str) -> str:
        self.temp_counter += 1
        return f"p42_{stem}_{self.temp_counter}"

    def expr_statements(self, c: Any) -> list[dict[str, Any]]:
        """An expression used as a statement (also each part of a, b, c)."""
        if self.assert_cond(c) is not None:          # glibc's assert expands to a comma expression
            return [self.expr_stmt(c)]
        parts = self.comma_list(c)
        if len(parts) > 1:
            out: list[dict[str, Any]] = []
            for part in parts:
                out.extend(self.expr_statements(part))
            return out
        if parts[0] is not c:
            # 0.16: (void)e, one part.  0.15 and earlier went on with the
            # cast: hoist took e's own ++, -- or = as an inner effect and
            # expr_stmt ran it again, so (void)x--; took 2 from x (BUG-058).
            inner = parts[0]
            if self.pure(inner) and not self.has_inner_effects(inner):
                return [self.node({"op": "pass", "c_note": "(void) cast to silence an unused value"}, c)]
            return self.expr_statements(inner)
        split = self.cond_assign(c)
        if split is not None:
            return split                                 # 0.16
        split = self.cond_statement(c)
        if split is not None:
            return split                                 # 0.16
        try:
            pre, post = self.hoist(c, top=True)
            return pre + [self.expr_stmt(c)] + post
        finally:
            self.effects.clear()

    def split_form(self, e: Any) -> bool:
        """0.16: x = A ? B : C where B or C has effects of its own."""
        K = self.K
        if e.kind != K.BINARY_OPERATOR or len(self.kids(e)) != 2:
            return False
        try:
            if self.op_token(e, self.kids(e)[0]) != "=":
                return False
        except Unsupported:
            return False
        r = self.strip_parens(self.kids(e)[1])
        if r.kind != K.CONDITIONAL_OPERATOR or len(self.kids(r)) != 3:
            return False
        return self.has_inner_effects(self.kids(r)[1]) or self.has_inner_effects(self.kids(r)[2])

    def changed_decls(self, c: Any) -> set[int]:
        """The declarations whose variables an expression changes: every
        variable named in the place of an assignment or ++/-- inside it."""
        K = self.K
        out: set[int] = set()
        for n in c.walk_preorder():
            place = None
            try:
                if n.kind == K.UNARY_OPERATOR and self.unary_token(n)[0] in {"++", "--"}:
                    place = self.kids(n)[0]
                elif n.kind == K.COMPOUND_ASSIGNMENT_OPERATOR or (n.kind == K.BINARY_OPERATOR and self.op_token(n) == "="):
                    place = self.kids(n)[0]
            except Unsupported:
                continue
            if place is not None:
                out.update(d.referenced.hash for d in place.walk_preorder()
                           if d.kind == K.DECL_REF_EXPR and d.referenced is not None)
        return out

    def cond_statement(self, c: Any) -> Optional[list[dict[str, Any]]]:
        """0.16: A ? B : C as a statement (its value unused; musl's shunget,
        f->shlim >= 0 ? (void)f->rpos-- : (void)0).  C evaluates A, then one
        branch: if A: B's statements else: C's.  A branch with no effect and
        no call, such as (void)0, is no statement.  glibc's assert keeps its
        own form.  Otherwise None."""
        K = self.K
        s = self.strip(c)
        if s.kind != K.CONDITIONAL_OPERATOR or len(self.kids(s)) != 3 or re.match(r"\s*assert\s*\(", self.source(c)):
            return None
        a, b, e = self.kids(s)
        arms = []
        for x in (b, e):
            idle = self.pure(x) and not self.has_inner_effects(x)
            arms.append([] if idle else self.expr_statements(x))
        if not arms[0] and not arms[1]:
            return None
        pre, cond = self.cond_with_effects(a, c)
        then = arms[0] or [self.node({"op": "pass"}, c)]
        return pre + [self.node({"op": "if", "cond": cond, "then": then, "body": then, "elif": [], "else": arms[1]}, c)]

    def cond_assign(self, c: Any) -> Optional[list[dict[str, Any]]]:
        """0.16: x = A ? B : C as a statement, where B or C changes something
        (dtoa's w = xa > xa0 ? *--xa : 0; musl's c = shgetc(f)).  It is
        if A: x = B else: x = C, each branch's effects moved out as in any
        statement.  Only when nothing can differ from C: the ?: has x's
        type (no conversion between them), the place x is computed without
        effects and names no variable that B or C changes.  A's own effects
        are moved out as in an if condition.  Otherwise None (the statement
        goes the usual way)."""
        K = self.K
        s = self.strip_parens(c)
        if s.kind != K.BINARY_OPERATOR or len(self.kids(s)) != 2:
            return None
        left, right = self.kids(s)
        try:
            if self.op_token(s, left) != "=":
                return None
        except Unsupported:
            return None
        r = self.strip_parens(right)
        if r.kind != K.CONDITIONAL_OPERATOR or len(self.kids(r)) != 3:
            return None
        a, b, e = self.kids(r)
        if not (self.has_inner_effects(b) or self.has_inner_effects(e)):
            return None
        if self.canon(r.type).spelling != self.canon(left.type).spelling or not self.pure(left):
            return None
        changed = self.changed_decls(b) | self.changed_decls(e)
        if any(d.kind == K.DECL_REF_EXPR and d.referenced is not None and d.referenced.hash in changed
               for d in left.walk_preorder()):
            return None
        pre, cond = self.cond_with_effects(a, c)
        arms = []
        for x in (b, e):
            try:
                bpre, bpost = self.hoist(x)
                v = self.by_value(self.expr(x), left.type)
            finally:
                self.effects.clear()
            arms.append(bpre + [self.node({"op": "assign", "target": self.target(left), "value": v, "expr": v}, c)] + bpost)
        return pre + [self.node({"op": "if", "cond": cond, "then": arms[0], "body": arms[0], "elif": [], "else": arms[1]}, c)]

    def cond_with_effects(self, cond: Any, c: Any) -> tuple[list[dict[str, Any]], Any]:
        """A condition whose effects are moved out: (statements to run first,
        the condition's value).  With effects that follow the reading, the
        value goes through a temporary."""
        try:
            pre, post = self.hoist(cond)
            sa = self.strcmp_args(cond)
            if sa is not None:                       # 0.12: if (strcmp(a, b)): the texts differ
                value = {"op": "neq", "left": self.text_value(sa[0]), "right": self.text_value(sa[1])}
            else:
                value = self.expr(cond)
        finally:
            self.effects.clear()
        if post:
            name = self.temp("c")
            pre = pre + [self.node({"op": "declare", "name": name, "target": name, "value": value, "expr": value}, c)] + post
            value = name
        return pre, value

    def memset_zero(self, c: Any) -> Optional[dict[str, Any]]:
        """0.15: memset(&x, 0, sizeof x) as a statement, for the library's
        memset: x = the zero value of its type (all bits zero is 0, 0.0 and
        the null pointer on the targets Plan42 models).  The place is &x,
        an array (its first element's address), or a pointer p (then *p);
        the byte count must be the size of the whole object, and the place
        computed without effects.  Anything else stays raw."""
        K = self.K
        ch = self.kids(c)
        callee = self.strip(ch[0]) if ch else None
        if callee is None or callee.kind != K.DECL_REF_EXPR or callee.spelling != "memset" or len(ch) != 4 \
                or callee.referenced is None or not self.is_library(callee.referenced):
            return None
        dest, fill, count = ch[1:]
        if self.evaluate(fill) != 0:
            return None
        d = self.strip(dest)
        place = None
        if d.kind == K.UNARY_OPERATOR and self.unary_token(d)[0] == "&":
            place = self.kids(d)[0]
        elif self.is_array(self.canon(d.type)):
            place = d
        elif self.is_pointer(d.type) and d.kind == K.DECL_REF_EXPR:
            pointee = self.canon(d.type).get_pointee()
            if pointee.kind == self.ci.TypeKind.VOID or self.evaluate(count) != self.canon(pointee).get_size():
                return None
            return {"op": "assign", "target": self.deref(self.expr(d)),
                    "value": self.default_value(pointee), "expr": self.default_value(pointee)}
        if place is None or not self.pure(place):
            return None
        t = self.canon(place.type)
        if self.evaluate(count) != t.get_size():
            return None
        zero = self.default_value(place.type)
        return {"op": "assign", "target": self.target(place), "value": zero, "expr": zero}

    def cond_breaks(self, cond: Any, c: Any) -> list[dict[str, Any]]:
        """0.14: a loop condition as statements at the top of the loop body
        that leave the loop when it is false, for a condition whose effects
        must run on every pass and only where C runs them:
          A && B    ->  A's tests, then B's
          A ? B : 0 ->  the same (jq's foreach macros write this)
          X, Y      ->  X as statements, then Y's tests
          a true constant -> nothing
          anything else -> its effects moved out (as for while), then
                           "if not value: break"."""
        K = self.K
        core = self.strip_parens(cond)
        if core.kind == K.BINARY_OPERATOR and len(self.kids(core)) == 2:
            left, right = self.kids(core)
            op = self.op_token(core, left)
            if op == "&&":
                return self.cond_breaks(left, c) + self.cond_breaks(right, c)
            if op == ",":
                return self.expr_statements(left) + self.cond_breaks(right, c)
        if core.kind == K.CONDITIONAL_OPERATOR and len(self.kids(core)) == 3:
            test, then, other = self.kids(core)
            if self.evaluate(other) == 0:
                return self.cond_breaks(test, c) + self.cond_breaks(then, c)
        v = self.evaluate(core)
        if v is not None and v != 0:
            return []
        before, value = self.cond_with_effects(core, c)
        leave = {"op": "if", "cond": {"op": "not", "value": value, "expr": value},
                 "then": [{"op": "break"}], "body": [{"op": "break"}], "elif": [], "else": []}
        return before + [self.node(leave, core)]

    def switch_stmt(self, c: Any) -> list[dict[str, Any]]:
        """switch as an if/elif chain, when no case falls through into the
        next and no break inside a case is nested in another statement."""
        K = self.K
        ch = self.kids(c)
        if len(ch) != 2 or ch[1].kind != K.COMPOUND_STMT:
            raise Unsupported("switch (not a block of cases)")
        subject, block = ch
        groups: list[dict[str, Any]] = []
        current: Optional[dict[str, Any]] = None
        for s in self.kids(block):
            labels: list[Any] = []
            st = s
            while st.kind in (K.CASE_STMT, K.DEFAULT_STMT):
                kids = self.kids(st)
                if st.kind == K.CASE_STMT:
                    if len(kids) != 2:
                        raise Unsupported("switch (case range)")
                    labels.append(kids[0])
                    st = kids[1]
                else:
                    if len(kids) != 1:
                        raise Unsupported("switch (default the parser could not read)")
                    labels.append(None)
                    st = kids[0]
            if labels:
                if current is not None and not current["closed"]:
                    raise Unsupported("switch (case fall-through)")
                current = {"labels": labels, "stmts": [], "closed": False}
                groups.append(current)
            elif current is None:
                raise Unsupported("switch (statement before the first case)")
            elif current["closed"]:
                raise Unsupported("switch (statement after a break)")
            body = self.kids(st) if st.kind == K.COMPOUND_STMT else [st]
            for b in body:
                if current["closed"]:
                    raise Unsupported("switch (statement after a break)")
                if b.kind == K.BREAK_STMT:
                    current["closed"] = True
                    continue
                if self.has_own_break(b):
                    raise Unsupported("switch (break inside a nested statement)")
                current["stmts"].append(b)
                if b.kind in (K.RETURN_STMT, K.CONTINUE_STMT):
                    current["closed"] = True
        out: list[dict[str, Any]] = []
        pre, value = self.cond_with_effects(subject, c)
        out.extend(pre)
        if not (isinstance(value, str) or (isinstance(value, dict) and value.get("op") == "literal")):
            name = self.temp("switch")              # the subject is evaluated once
            out.append(self.node({"op": "declare", "name": name, "target": name, "value": value, "expr": value}, c))
            value = name
        arms: list[tuple[Any, list[dict[str, Any]]]] = []
        default: Optional[list[dict[str, Any]]] = None
        for g in groups:
            stmts: list[dict[str, Any]] = []
            for b in g["stmts"]:
                stmts.extend(self.stmt(b))
            if any(lab is None for lab in g["labels"]):
                default = stmts
                continue
            test: Any = None
            for lab in g["labels"]:
                one = {"op": "eq", "left": value, "right": self.expr(lab)}
                test = one if test is None else {"op": "or", "left": test, "right": one}
            arms.append((test, stmts or [{"op": "pass"}]))
        if not arms:
            return out + (default or [self.node({"op": "pass"}, c)])
        node: dict[str, Any] = {"op": "if", "cond": arms[0][0], "then": arms[0][1], "body": arms[0][1],
                                "elif": [{"cond": t, "body": b} for t, b in arms[1:]], "else": default or []}
        return out + [self.node(node, c)]

    SWITCH_GENERAL = ("switch (case fall-through)", "switch (break inside a nested statement)", "switch (statement after a break)")

    def switch_general(self, c: Any) -> list[dict[str, Any]]:
        """0.8: a switch whose cases fall through, or that breaks from
        inside a nested statement, as a BLOCK: one IF per group of cases in
        order, a flag that says a group above was entered and did not
        break, and LEAVE for every break.  The default must come last."""
        K = self.K
        subject, block = self.kids(c)
        groups: list[dict[str, Any]] = []
        current: Optional[dict[str, Any]] = None
        for s in self.kids(block):
            labels: list[Any] = []
            st = s
            while st.kind in (K.CASE_STMT, K.DEFAULT_STMT):
                kids = self.kids(st)
                if st.kind == K.CASE_STMT:
                    if len(kids) != 2:
                        raise Unsupported("switch (case range)")
                    labels.append(kids[0])
                    st = kids[1]
                else:
                    if len(kids) != 1:
                        raise Unsupported("switch (default the parser could not read)")
                    labels.append(None)
                    st = kids[0]
            if labels:
                current = {"labels": labels, "stmts": []}
                groups.append(current)
            elif current is None:
                raise Unsupported("switch (statement before the first case)")
            current["stmts"].append(st)
        if any(lab is None for g in groups[:-1] for lab in g["labels"]):
            raise Unsupported("switch (default before a case)")
        closers = (K.BREAK_STMT, K.RETURN_STMT, K.CONTINUE_STMT, K.GOTO_STMT)
        for g in groups:
            last = g["stmts"][-1] if g["stmts"] else None
            while last is not None and last.kind == K.COMPOUND_STMT:
                inner = self.kids(last)
                last = inner[-1] if inner else None
            g["falls"] = last is None or last.kind not in closers
        self.block_counter += 1
        name = f"switch_{self.block_counter}"
        out: list[dict[str, Any]] = []
        pre, value = self.cond_with_effects(subject, c)
        out.extend(pre)
        if not (isinstance(value, str) or (isinstance(value, dict) and value.get("op") == "literal")):
            subject_name = self.temp("switch")          # the subject is evaluated once
            out.append(self.node({"op": "declare", "name": subject_name, "target": subject_name, "value": value, "expr": value}, c))
            value = subject_name
        entered: Optional[str] = None
        is_default = [any(lab is None for lab in g["labels"]) for g in groups]
        if any(groups[i - 1]["falls"] and not is_default[i] for i in range(1, len(groups))):
            entered = self.temp("entered")
            no = {"op": "literal", "value": False}
            out.append(self.node({"op": "declare", "name": entered, "target": entered, "value": no, "expr": no}, c))
        body: list[dict[str, Any]] = []
        self.break_to.append(name)
        try:
            for i, g in enumerate(groups):
                stmts: list[dict[str, Any]] = []
                if entered is not None and g["falls"] and i < len(groups) - 1 and not is_default[i + 1]:
                    yes = {"op": "literal", "value": True}
                    stmts.append(self.node({"op": "assign", "target": entered, "value": yes, "expr": yes}, c))
                for b in g["stmts"]:
                    stmts.extend(self.stmt(b))
                if any(lab is None for lab in g["labels"]):
                    body.extend(stmts)                  # the default, last: reached means taken
                    continue
                test: Any = None
                for lab in g["labels"]:
                    one = {"op": "eq", "left": value, "right": self.expr(lab)}
                    test = one if test is None else {"op": "or", "left": test, "right": one}
                if entered is not None and i > 0 and groups[i - 1]["falls"]:
                    test = {"op": "or", "left": entered, "right": test}
                stmts = stmts or [{"op": "pass"}]
                body.append(self.node({"op": "if", "cond": test, "then": stmts, "body": stmts, "elif": [], "else": []}, c))
        finally:
            self.break_to.pop()
        return out + [self.node({"op": "block", "name": name, "body": body, "c_note": "a switch; break leaves this block"}, c)]

    def is_library(self, decl: Any) -> bool:
        """0.9: a function the translation unit does not define and a system
        header declares.  A function of the program's own other files is not
        one: it is a CALL to another module."""
        if self.defines(decl):
            return False
        try:
            return bool(decl.location.is_in_system_header)
        except Exception:
            return False

    def rename_shadows(self, fn: Any) -> None:
        """0.9: C block scopes.  Plan42 has one scope per routine, so a
        variable declared where an outer one of the same name is visible (an
        inner block, a parameter or a local over a file-scope name) gets a
        name of its own: x, x__2.  Before, { int x = 9; } wrote the outer x
        (shadow.c returned 10 for 2), and a local over a global became the
        global on targets that share module variables."""
        K = self.K
        decls = [p for p in (fn.get_arguments() or [])]
        decls += [n for n in fn.walk_preorder() if n.kind == K.VAR_DECL and n.semantic_parent is not None
                  and n.semantic_parent.kind != K.TRANSLATION_UNIT]
        taken = set(self.file_names) | {d.spelling for d in decls if d.spelling}
        seen = set(self.file_names)
        for d in decls:
            name = d.spelling
            if not name:
                continue
            if name in seen:
                k = 2
                while f"{name}__{k}" in taken:
                    k += 1
                new = f"{name}__{k}"
                taken.add(new)
                self.renames[d.hash] = new
            else:
                seen.add(name)

    def vname(self, decl: Any, spelling: str = "") -> str:
        """0.9: the name a variable or parameter has in the spec."""
        if decl is None:
            return spelling
        return self.renames.get(decl.hash, decl.spelling or spelling)

    def defines(self, decl: Any) -> bool:
        """True when the translation unit itself defines a function (so a
        libc name is the program's own)."""
        d = decl.get_definition()
        return d is not None and self.in_main_file(d)

    def init_list(self, c: Any) -> Any:
        """{...}: a struct value (NEW with positional fields) or an array
        (LIST, padded with zero values to the array's size, as C pads)."""
        TK = self.ci.TypeKind
        ct = self.canon(c.type)
        items = self.kids(c)
        for it in items:
            text = self.source(it).lstrip()
            if text.startswith(".") or text.startswith("["):
                raise Unsupported("designated initialiser")
        if ct.kind == TK.RECORD:
            fields = [f for f in ct.get_declaration().get_children() if f.kind == self.K.FIELD_DECL]
            if ct.get_declaration().kind == self.K.UNION_DECL:
                # 0.8: {v} sets the first member; {} sets none
                if len(items) > 1 or (items and not fields):
                    raise Unsupported("union initialiser with more than one value")
                args = [self.by_value(self.expr(items[0]), fields[0].type)] if items else []
                return {"op": "new", "class": self.struct_name(ct), "args": args}
            if len(items) > len(fields):
                raise Unsupported("initialiser with more values than fields")
            args = [self.init_value(it, f.type) for it, f in zip(items, fields)]
            args += [self.default_value(f.type) for f in fields[len(items):]]
            return {"op": "new", "class": self.struct_name(ct), "args": args}
        if ct.kind == TK.CONSTANTARRAY:
            n = ct.get_array_size()
            if n > self.MAX_ARRAY:
                raise Unsupported("array too large to write out")
            elem = ct.get_array_element_type()
            out = [self.init_value(it, elem) for it in items]
            out += [self.default_value(elem) for _ in range(n - len(out))]
            return {"op": "list", "items": out}
        return {"op": "list", "items": [self.expr(x) for x in items]}

    # ----------------------------------------- 0.12 (Plan42 1.10): C strings
    def init_value(self, it: Any, t: Any) -> Any:
        """The value an initialiser gives an object of type t: a char array
        from a string literal is its char codes, padded with 0 to the array's
        size (C pads; char a[2] = "ab" has no 0)."""
        core = self.strip(it)
        ct = self.canon(t)
        if core.kind == self.K.STRING_LITERAL and self.is_array(ct):
            return self.char_array(core, ct)
        return self.by_value(self.expr(it), t)

    def char_codes(self, lit: Any) -> list[int]:
        """The bytes of a string literal as C char values (signed where char
        is signed, as it is for gcc on x86-64), without the final 0."""
        text = self.expr(lit)["value"]
        signed = self.canon(lit.type).get_array_element_type().kind == self.ci.TypeKind.CHAR_S
        return [b - 256 if signed and b > 127 else b for b in text.encode("utf-8")]

    def char_array(self, lit: Any, ct: Any) -> dict[str, Any]:
        codes = self.char_codes(lit)
        n = ct.get_array_size() if ct.kind == self.ci.TypeKind.CONSTANTARRAY else len(codes) + 1
        if n > self.MAX_ARRAY:
            raise Unsupported("array too large to write out")
        codes = (codes + [0] * n)[:n]
        return {"op": "list", "items": [{"op": "literal", "value": b} for b in codes]}

    def c_bytes(self, lit: Any) -> dict[str, Any]:
        text = self.expr(lit)
        return {"op": "impl_use", "name": "preferred.c.bytes", "args": [text]}

    def text_value(self, c: Any) -> Any:
        """The text a char pointer or char array argument stands for where C
        reads it as text (puts, fputs, %s, strcmp): a string literal as it
        is, anything else through preferred.c.text."""
        core = self.strip(c)
        if core.kind == self.K.STRING_LITERAL:
            return self.expr(core)
        return {"op": "impl_use", "name": "preferred.c.text", "args": [self.expr(c)]}

    def strcmp_args(self, c: Any) -> Optional[list[Any]]:
        """The two arguments of a call to the library's strcmp, or None."""
        core = self.strip(c)
        if core.kind != self.K.CALL_EXPR:
            return None
        ch = self.kids(core)
        callee = self.strip(ch[0]) if ch else None
        if callee is None or callee.kind != self.K.DECL_REF_EXPR or callee.spelling != "strcmp" \
                or callee.referenced is None or not self.is_library(callee.referenced) or len(ch) != 3:
            return None
        return ch[1:]

    def pointerish(self, c: Any) -> bool:
        t = self.strip(c).type.get_canonical().kind
        TK = self.ci.TypeKind
        return t in (TK.POINTER, TK.CONSTANTARRAY, TK.INCOMPLETEARRAY, TK.VARIABLEARRAY)

    @staticmethod
    def c_text(token: str) -> str:
        """0.10: a C string literal's bytes, as UTF-8 text.  Escapes give
        bytes (libclang spells each byte of a non-ASCII character as an
        octal escape); bytes that are not UTF-8 have no Plan42 text."""
        body = token[1:-1]
        out = bytearray()
        i = 0
        simple = {"n": 10, "t": 9, "r": 13, "\\": 92, "'": 39, '"': 34, "a": 7, "b": 8, "f": 12, "v": 11, "?": 63}
        while i < len(body):
            ch = body[i]
            if ch == "\\" and i + 1 < len(body):
                nxt = body[i + 1]
                if nxt == "x":
                    m = re.match(r"[0-9A-Fa-f]+", body[i + 2:])
                    if m:
                        out.append(int(m.group(0), 16) & 0xFF)
                        i += 2 + len(m.group(0))
                        continue
                if nxt in "01234567":
                    m = re.match(r"[0-7]{1,3}", body[i + 1:])
                    out.append(int(m.group(0), 8) & 0xFF)
                    i += 1 + len(m.group(0))
                    continue
                if nxt not in simple:
                    raise Unsupported(f"string escape \\{nxt}")
                out.append(simple[nxt])
                i += 2
                continue
            out.extend(ch.encode("utf-8"))
            i += 1
        try:
            return out.decode("utf-8")
        except UnicodeDecodeError:
            raise Unsupported("string literal whose bytes are not UTF-8 text")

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
            if self.err and self.own_error(c):
                # 0.8: an error between the statements the parser kept: it
                # dropped one (a declaration of an unknown type, and what used it)
                self.stats["unsupported_expressions"] += 1
                return [self.raw(c, self.PARSE_ERROR + "; the parser dropped a statement of this block")]
            return self.stmt_list(self.kids(c))
        return self.stmt(c)

    def loop_body(self, body: Any, cont: Optional[str] = None) -> list[dict[str, Any]]:
        """The body of a loop: break and continue inside it are the loop's
        own (0.8), unless continue must first run the loop's step (cont)."""
        self.break_to.append(None)
        self.continue_to.append(cont)
        try:
            return self.block(body)
        finally:
            self.break_to.pop()
            self.continue_to.pop()

    def holds(self, outer: Any, inner: Any) -> bool:
        a, b = outer.extent, inner.extent
        return a.start.offset <= b.start.offset and b.end.offset <= a.end.offset

    def label_reach(self, items: list[Any], k: int) -> Optional[int]:
        """For the label statement items[k]: the index of the first
        statement of this block that holds a goto to it, when every goto to
        it in the function is inside the statements before it (k itself
        when nothing jumps to it); None when a goto comes from elsewhere."""
        if self.fn_gotos.get(""):
            return None                              # a computed goto may go to any label
        first = k
        for g in self.fn_gotos.get(items[k].spelling, []):
            at = next((i for i in range(k) if self.holds(items[i], g)), None)
            if at is None:
                return None
            first = min(first, at)
        return first

    def stmt_list(self, items: list[Any]) -> list[dict[str, Any]]:
        """The statements of one block.  0.8: a label that is a statement of
        the block, reached only by gotos in the statements before it, ends a
        BLOCK that those gotos LEAVE.  Any other goto or label stays raw."""
        K = self.K
        reach = {i: self.label_reach(items, i) for i, it in enumerate(items) if it.kind == K.LABEL_STMT}
        good = [i for i, r in reach.items() if r is not None]
        if not good:
            out: list[dict[str, Any]] = []
            for s in items:
                out.extend(self.stmt(s))
            return out
        k = max(good)
        j = reach[k]
        changed = True
        while changed:                               # a label inside the block whose gotos start earlier
            changed = False
            for i in good:
                if j < i < k and reach[i] < j:
                    j, changed = reach[i], True
        name = items[k].spelling
        out = self.stmt_list(items[:j])
        if j < k:
            self.open_labels.append(name)
            try:
                inner = self.stmt_list(items[j:k])
            finally:
                self.open_labels.pop()
            out.append(self.node({"op": "block", "name": name, "body": inner, "c_note": "the statements a goto to this label jumps over"}, items[k]))
        labelled = self.kids(items[k])
        if labelled:
            out.extend(self.stmt(labelled[-1]))
        return out + self.stmt_list(items[k + 1:])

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
        if self.err and self.own_error(c):           # 0.8: libclang guessed here
            raise Unsupported(self.PARSE_ERROR)
        if k == K.NULL_STMT:
            return [self.node({"op": "pass"}, c)]
        if k == K.DECL_STMT:
            out = []
            for d in self.kids(c):
                if d.kind != K.VAR_DECL:
                    raise Unsupported(f"declaration of {d.kind.name.lower()}")
                exprs = [x for x in self.kids(d) if x.kind.is_expression()]
                try:                                     # 0.7: int v = *p++;
                    pre, post = self.hoist(exprs[-1]) if exprs and not self.is_array(d.type) else ([], [])
                    out.extend(pre + [self.var_decl(d, local=True)] + post)
                finally:
                    self.effects.clear()
            return out
        if k == K.RETURN_STMT:
            ch = self.kids(c)
            pre: list[dict[str, Any]] = []
            try:
                if ch:
                    # an effect after the value is read is on a local the
                    # function is leaving: it is dropped
                    pre, _post = self.hoist(ch[0])
                v = self.expr(ch[0]) if ch else None
            finally:
                self.effects.clear()
            if v is not None and self.return_record:
                v = self.by_value(v, ch[0].type)         # a struct is returned by value
            return pre + [self.node({"op": "return", "expr": v, "value": v}, c)]
        if k == K.BREAK_STMT:
            if self.break_to and self.break_to[-1]:      # 0.8: the break of a switch lifted as a BLOCK
                return [self.node({"op": "leave", "name": self.break_to[-1]}, c)]
            return [self.node({"op": "break"}, c)]
        if k == K.CONTINUE_STMT:
            if self.continue_to and self.continue_to[-1]:  # 0.8: the loop's step still has to run
                return [self.node({"op": "leave", "name": self.continue_to[-1]}, c)]
            return [self.node({"op": "continue"}, c)]
        if k == K.GOTO_STMT:
            refs = self.kids(c)
            if refs and refs[0].spelling in self.open_labels:
                return [self.node({"op": "leave", "name": refs[0].spelling}, c)]
            raise Unsupported("goto")
        if k == K.IF_STMT:
            ch = self.kids(c)
            if len(ch) not in (2, 3) or ch[0].kind in (K.DECL_STMT, K.VAR_DECL):
                raise Unsupported("if with a declaration in its condition")
            before, cond_value = self.cond_with_effects(ch[0], c)   # 0.7: if ((p = find(x)) != NULL)
            node = {"op": "if", "cond": cond_value}
            node["then"] = self.block(ch[1])
            node["body"] = node["then"]
            node["elif"] = []
            node["else"] = []
            rest = ch[2] if len(ch) == 3 else None
            while rest is not None and rest.kind == K.IF_STMT and len(self.kids(rest)) in (2, 3):
                rc = self.kids(rest)
                if self.has_inner_effects(rc[0]):
                    break                                # its effects run only when reached: nest it under else
                node["elif"].append({"cond": self.expr(rc[0]), "body": self.block(rc[1])})
                rest = rc[2] if len(rc) == 3 else None
            if rest is not None:
                node["else"] = self.block(rest)
            return before + [self.node(node, c)]
        if k == K.WHILE_STMT:
            cond, body = self.kids(c)
            if self.has_inner_effects(cond):
                # 0.7: while ((c = next()) != 0) -- the effects run on every
                # pass, before the test; a continue comes back to them.
                # 0.14: through cond_breaks (&&, ?: and the comma operator)
                return [self.node({"op": "while", "cond": {"op": "literal", "value": True},
                                   "body": self.cond_breaks(cond, c) + self.loop_body(body)}, c)]
            return [self.node({"op": "while", "cond": self.expr(cond), "body": self.loop_body(body)}, c)]
        if k == K.DO_STMT:
            body, cond = self.kids(c)
            # 0.7: DO_WHILE (1.5) tests after the body.  0.4 to 0.6 wrote
            # UNTIL, which python3 lowers as a loop that tests first.
            return [self.node({"op": "do_while", "cond": self.expr(cond), "body": self.loop_body(body)}, c)]
        if k == K.FOR_STMT:
            return self.for_stmt(c)
        if k == K.SWITCH_STMT:
            try:
                return self.switch_stmt(c)
            except Unsupported as exc:
                if str(exc) not in self.SWITCH_GENERAL:
                    raise
            return self.switch_general(c)
        if k in self.RAW_STMT_KINDS:
            raise Unsupported({K.GOTO_STMT: "goto",
                               K.LABEL_STMT: "label (goto target)"}.get(k, "inline assembly or computed goto"))
        return self.expr_statements(c)

    def var_decl(self, d: Any, *, local: bool = False) -> dict[str, Any]:
        TK = self.ci.TypeKind
        if local and d.storage_class == self.ci.StorageClass.STATIC:
            raise Unsupported("static local variable (it keeps its value between calls)")
        ct = self.canon(d.type)
        exprs = [x for x in self.kids(d) if x.kind.is_expression()]
        init = exprs[-1] if exprs else None
        if self.is_array(ct):
            # the array's size expressions are children too: only an
            # initialiser list or a string is an initial value (0.5 took the
            # size of "int a[5];" for its value)
            core = self.strip(init) if init is not None else None
            if core is None or core.kind not in (self.K.INIT_LIST_EXPR, self.K.STRING_LITERAL):
                init = None
        if init is not None:
            value = self.init_value(init, ct)
        elif self.is_array(ct) or self.is_record(ct):
            value = self.default_value(ct)               # C leaves it indeterminate; zero is one such value
        elif not local:
            # 0.9: an object at file scope (and so with static storage) with no
            # initialiser is zero; before, it had no value (global_zero.c)
            value = self.default_value(ct)
        else:
            value = None
        name = self.vname(d)                                 # 0.9
        node = {"op": "declare", "name": name, "target": name, "value": value, "expr": value,
                "c_type": d.type.spelling}
        if d.type.is_const_qualified() and value is not None and not self.is_array(ct) and not self.is_record(ct):
            node = {"op": "const", "name": name, "value": value, "c_type": d.type.spelling}
        return self.node(node, d)

    def target(self, c: Any) -> Any:
        return self.lvalue(c)

    def pure(self, c: Any) -> bool:
        """True when evaluating a place twice is the same as once (no call,
        no ++/--, no assignment inside it)."""
        K = self.K
        for n in c.walk_preorder():
            if n.kind in (K.CALL_EXPR, K.COMPOUND_ASSIGNMENT_OPERATOR):
                return False
            if n.kind == K.UNARY_OPERATOR:
                try:
                    if self.unary_token(n)[0] in {"++", "--"}:
                        return False
                except Unsupported:
                    return False
            if n.kind == K.BINARY_OPERATOR:
                try:
                    if self.op_token(n) in {"=", ","}:
                        return False
                except Unsupported:
                    return False
        return True

    def compound_value(self, op: str, left: Any, right: Any) -> Any:
        """The value x op= e stores: x op e computed as C computes it, then
        converted to x's type."""
        cur = self.expr(left)
        lt = self.canon(left.type)
        if self.is_pointer(lt):
            if op not in {"+", "-"}:
                raise Unsupported(f"compound assignment {op}= on a pointer")
            n = self.expr(right)
            return {"op": "ptr_offset", "ptr": cur, "offset": n if op == "+" else self.neg(n)}
        r = self.expr(right)
        floating = self.is_float(lt) or self.is_float(right.type)
        if op in self.ARITH:
            v: Any = {"op": self.ARITH[op], "left": cur, "right": r}
        elif op == "/":
            v = {"op": "div" if floating else "trunc_div", "left": cur, "right": r}
        elif op == "%":
            v = {"op": "trunc_mod", "left": cur, "right": r}
        elif op in self.BITS:
            v = {"op": self.BITS[op], "left": cur, "right": r}
            info = self.int_info(lt)
            if op == "<<" and info:
                v["width"], v["signed"] = max(info[0], 32), info[1]
        else:
            raise Unsupported(f"compound assignment {op}=")
        if floating and not self.is_float(lt):
            v = {"op": "cast", "to": "int", "expr": v}
        return self.narrow_store(v, lt)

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
                v = self.by_value(self.expr(right), left.type)    # a struct is assigned by value
                return self.node({"op": "assign", "target": t, "value": v, "expr": v}, c)
            raise Unsupported("comma operator" if op == "," else f"expression statement with operator {op}")
        if c0.kind == K.COMPOUND_ASSIGNMENT_OPERATOR:
            left, right = self.kids(c0)
            op = self.op_token(c0, left)
            # 0.6: x op= e is x = x op e for any place that reads the same
            # twice; pointers move by ptr_offset; & | ^ << >> / % lift too
            if not self.pure(left):
                raise Unsupported(f"compound assignment {op} to a place with side effects")
            t = self.target(left)
            v = self.compound_value(op[:-1], left, right)
            return self.node({"op": "assign", "target": t, "value": v, "expr": v}, c)
        if c0.kind == K.UNARY_OPERATOR:
            op, _prefix = self.unary_token(c0)
            if op in {"++", "--"}:
                inner = self.kids(c0)[0]
                if not self.pure(inner):
                    raise Unsupported("increment of a place with side effects")
                t = self.target(inner)
                cur = self.expr(inner)
                if self.is_pointer(inner.type):
                    v = {"op": "ptr_offset", "ptr": cur, "offset": {"op": "literal", "value": 1 if op == "++" else -1}}
                else:
                    v = self.narrow_store({"op": "add" if op == "++" else "sub", "left": cur, "right": {"op": "literal", "value": 1}},
                                          inner.type)
                return self.node({"op": "assign", "target": t, "value": v, "expr": v}, c)
        if c0.kind == K.CALL_EXPR:
            out = self.stdio_output(c0)
            if out is not None:
                return self.node(out, c)
            ch0 = self.kids(c0)
            callee = self.strip(ch0[0]) if ch0 else None
            if callee is not None and callee.kind == K.DECL_REF_EXPR and callee.spelling == "free" and len(ch0) == 2 \
                    and callee.referenced is not None and callee.referenced.kind == K.FUNCTION_DECL \
                    and not self.defines(callee.referenced):
                return self.node({"op": "free", "ptr": self.expr(ch0[1])}, c)     # 0.7
            zeroed = self.memset_zero(c0)
            if zeroed is not None:
                return self.node(zeroed, c)                                         # 0.15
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

    PRINTF_SPEC = re.compile(r"%(?:hh|h|ll|l|z|j|t)?([diucs%])")

    def stdio_output(self, c: Any) -> Optional[dict[str, Any]]:
        """0.6: puts("text") and a printf that writes exactly one line with
        plain %d %i %u %c %s conversions are OUTPUT (a FORMAT for printf).
        0.10 (Plan42 1.9): a printf with any line ends, fprintf and fputs to
        stdout or stderr, putchar, fputc and putc are OUTPUT with stream and
        newline:false (the text says where its lines end); exit(n) is EXIT.
        A printf with a width, a precision, %f, %x, %g... stays raw: its text
        would differ between targets."""
        K = self.K
        ch = self.kids(c)
        callee = self.strip(ch[0]) if ch else None
        if callee is None or callee.kind != K.DECL_REF_EXPR or callee.referenced is None \
                or callee.referenced.kind != K.FUNCTION_DECL or self.defines(callee.referenced):
            return None
        name = callee.spelling
        args = ch[1:]
        if name == "puts" and len(args) == 1:
            return {"op": "output", "expr": self.text_value(args[0])}             # 0.12
        if name == "exit" and len(args) == 1:
            return {"op": "exit", "code": self.expr(args[0])}                        # 0.10
        if name == "putchar" and len(args) == 1:
            return self.out(self.chr_of(args[0]), "stdout")                             # 0.10
        if name in {"fputc", "putc"} and len(args) == 2:
            stream = self.std_stream(args[1])
            return None if stream is None else self.out(self.chr_of(args[0]), stream)    # 0.10
        if name == "fputs" and len(args) == 2:
            stream = self.std_stream(args[1])
            return None if stream is None else self.out(self.text_value(args[0]), stream)  # 0.10, 0.12
        stream = "stdout"
        if name == "fprintf" and len(args) >= 2:
            stream = self.std_stream(args[0])
            if stream is None:
                return None
            args = args[1:]
        elif name != "printf":
            return None
        if not args or self.strip(args[0]).kind != K.STRING_LITERAL:
            return None
        fmt = self.expr(self.strip(args[0]))["value"]
        if "{" in fmt or "}" in fmt:
            return None
        one_line = fmt.endswith("\n") and "\n" not in fmt[:-1] and stream == "stdout"
        body = fmt[:-1] if one_line else fmt
        if "%" in self.PRINTF_SPEC.sub("", body):
            return None                                   # a conversion this form does not carry
        specs = [m.group(1) for m in self.PRINTF_SPEC.finditer(body)]
        if len([x for x in specs if x != "%"]) != len(args) - 1:
            return None
        values = iter(args[1:])
        slots: dict[str, Any] = {}

        def slot(m: Any) -> str:
            kind = m.group(1)
            if kind == "%":
                return "%"
            arg = next(values)
            v = self.text_value(arg) if kind == "s" else self.expr(arg)         # 0.12
            if kind == "c":
                v = {"op": "impl_use", "name": "preferred.string.chr", "args": [v]}
            name = f"_f{len(slots) + 1}"
            slots[name] = v
            return "{" + name + "}"
        template = self.PRINTF_SPEC.sub(slot, body)
        value = {"op": "literal", "value": template} if not slots else {"op": "format", "template": template, "args": slots}
        if one_line:
            return {"op": "output", "expr": value}
        return self.out(value, stream)

    @staticmethod
    def out(value: Any, stream: str) -> dict[str, Any]:
        """0.10: OUTPUT of text that carries its own line ends."""
        node = {"op": "output", "expr": value, "newline": False}
        if stream != "stdout":
            node["stream"] = stream
        return node

    def chr_of(self, c: Any) -> Any:
        """0.10: the one-character text putchar writes: a character literal
        as text, any other int through preferred.string.chr."""
        core = self.strip(c)
        v = self.expr(c)
        if core.kind == self.K.CHARACTER_LITERAL and isinstance(v, dict) and isinstance(v.get("value"), int) \
                and 0 <= v["value"] < 128:
            return {"op": "literal", "value": chr(v["value"])}
        return {"op": "impl_use", "name": "preferred.string.chr", "args": [v]}

    def std_stream(self, c: Any) -> Optional[str]:
        """0.10: "stdout" or "stderr" when the argument is that stream."""
        core = self.strip(c)
        if core.kind == self.K.DECL_REF_EXPR and core.spelling in {"stdout", "stderr"}:
            return core.spelling
        toks = [t.spelling for t in core.get_tokens()]
        if toks in (["stdout"], ["stderr"]):
            return toks[0]
        return None

    def for_clauses(self, c: Any) -> tuple[Any, Any, Any, Any]:
        """(init, cond, step, body) of a for statement; an empty clause is
        None.  The children alone do not say which clause is missing, so the
        header's tokens are read."""
        ch = self.kids(c)
        toks = [t.spelling for t in c.get_tokens()]
        if not toks or toks[0] != "for":
            # the loop comes from a macro: its header's tokens are not in the
            # source.  Four children are the three clauses and the body.
            if len(ch) == 4:
                return ch[0], ch[1], ch[2], ch[3]
            raise Unsupported("for loop from a macro, with an empty clause")
        if "(" not in toks:
            raise Unsupported("for loop the parser could not read")
        depth = 0
        segs: list[list[str]] = [[]]
        for t in toks[toks.index("("):]:
            if t in {"(", "[", "{"}:
                depth += 1
                if depth == 1:
                    continue
            elif t in {")", "]", "}"}:
                depth -= 1
                if depth == 0:
                    break
            if depth == 1 and t == ";":
                segs.append([])
                continue
            segs[-1].append(t)
        if len(segs) != 3 or len(ch) != sum(1 for x in segs if x) + 1:
            raise Unsupported("for loop the parser could not read")
        it = iter(ch)
        init = next(it) if segs[0] else None
        cond = next(it) if segs[1] else None
        step = next(it) if segs[2] else None
        return init, cond, step, next(it)

    def for_stmt(self, c: Any) -> list[dict[str, Any]]:
        """A counted loop is FOR_RANGE when that cannot differ from C (see
        as_range).  Any other for is its init statements, then a WHILE whose
        body ends with the step statements -- unless a continue in the body
        would skip the step."""
        K = self.K
        init, cond, step, body = self.for_clauses(c)
        if init is not None and cond is not None and step is not None:
            r = self.as_range(c, init, cond, step, body)
            if r is not None:
                return r
        out: list[dict[str, Any]] = []
        if init is not None:
            out.extend(self._stmt(init) if init.kind == K.DECL_STMT else self.expr_statements(init))
        top: list[dict[str, Any]] = []
        if cond is not None and self.has_inner_effects(cond):
            # 0.14: for (...; i < n ? (x = get(i), 1) : 0; i++) -- the
            # condition's effects run on every pass, after the step
            top = self.cond_breaks(cond, c)
            cond_value: Any = {"op": "literal", "value": True}
        else:
            cond_value = {"op": "literal", "value": True} if cond is None else self.expr(cond)
        tail = self.expr_statements(step) if step is not None else []
        if step is not None and self.has_own_continue(body):
            # 0.8: continue must still run the step: the body is a BLOCK
            # that continue leaves, and the step follows it
            self.block_counter += 1
            name = f"next_{self.block_counter}"
            inner = self.loop_body(body, cont=name)
            lifted = [self.node({"op": "block", "name": name, "body": inner, "c_note": "continue leaves this block; the loop's step follows it"}, body)]
        else:
            lifted = self.loop_body(body)
        loop = {"op": "while", "cond": cond_value, "body": top + lifted + tail}
        return out + [self.node(loop, c)]

    def as_range(self, c: Any, init: Any, cond: Any, inc: Any, body: Any) -> Optional[list[dict[str, Any]]]:
        """for (i = a; i < b; i += s) as FOR_RANGE, only when:
        - i is a local scalar whose address is never taken, and the body
          does not assign it;
        - b has the same value on every pass (0.7; FOR_RANGE reads its limit
          once, C reads it every pass);
        - nothing reads the value the loop leaves in i, or the value C
          leaves is assigned after the loop (0.7; FOR_RANGE leaves the last
          value used, C the first value that failed the test)."""
        K = self.K
        var = start = decl = start_cursor = None
        declared_here = False
        try:
            if init.kind == K.DECL_STMT and len(self.kids(init)) == 1:
                d = self.kids(init)[0]
                vals = [x for x in self.kids(d) if x.kind.is_expression()]
                if not vals or d.kind != K.VAR_DECL:
                    return None
                var, start_cursor, decl, declared_here = self.vname(d), vals[-1], d, True      # 0.9
            else:
                i0 = self.strip(init)
                if i0.kind != K.BINARY_OPERATOR or self.op_token(i0, self.kids(i0)[0]) != "=":
                    return None
                l, rr = self.kids(i0)
                if self.strip(l).kind != K.DECL_REF_EXPR:
                    return None
                var, start_cursor, decl = self.vname(self.strip(l).referenced, self.strip(l).spelling), rr, self.strip(l).referenced
            if not self.local_scalar(decl) or self.has_inner_effects(start_cursor):
                return None
            start = self.expr(start_cursor)
            c0 = self.strip(cond)
            if c0.kind != K.BINARY_OPERATOR:
                return None
            l, rr = self.kids(c0)
            op = self.op_token(c0, l)
            if self.strip(l).kind != K.DECL_REF_EXPR or self.strip(l).spelling != var or op not in {"<", "<=", ">", ">="}:
                return None
            if not self.invariant(rr, body):
                return None
            stop = self.expr(rr)
            step = self.step_of(inc, var)
            if step is None or (op in {"<", "<="}) != (step > 0):
                return None
            if self.assigns(body, var):
                return None
        except Unsupported:
            return None
        if op == "<=":
            stop = {"op": "add", "left": stop, "right": {"op": "literal", "value": 1}}
        if op == ">=":
            stop = {"op": "sub", "left": stop, "right": {"op": "literal", "value": 1}}
        after: list[dict[str, Any]] = []
        if not declared_here and not self.loop_var_dead(c, decl):
            # the value C leaves in i is read later: assign it after the loop
            if self.has_own_break(body) or abs(step) != 1 or self.fn_goto or not self.invariant(start_cursor, body):
                return None
            last = {"op": "ternary", "cond": {"op": "lt" if step > 0 else "gt", "left": start, "right": stop}, "then": stop, "else": start}
            after = [self.node({"op": "assign", "target": var, "value": last, "expr": last, "c_note": "the value the C loop leaves"}, cond)]
        node = {"op": "for_range", "var": var, "from": start, "to": stop, "body": self.loop_body(body)}
        if step != 1:
            node["step"] = {"op": "literal", "value": step}
        return [self.node(node, c)] + after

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
        # 0.9: file-scope names, which a local of the same name must not become
        self.file_names = {c.spelling for c in tu.cursor.get_children()
                           if c.kind in (K.VAR_DECL, K.FUNCTION_DECL) and c.spelling and self.in_main_file(c)}
        # 0.14: every ordinary name the file declares (variables, parameters,
        # functions).  A struct tag lives in its own name space in C; in the
        # targets a record is a name like any other, so a struct n and an
        # int n collide (python3: "int object is not callable")
        self.ordinary_names = {c.spelling for c in tu.cursor.walk_preorder()
                               if c.kind in (K.VAR_DECL, K.PARM_DECL, K.FUNCTION_DECL) and c.spelling
                               and c.location.file is not None and self.in_main_file(c)}
        # 0.6: a struct that has no tag is named by its typedef
        for c in tu.cursor.get_children():
            if c.kind == K.TYPEDEF_DECL:
                try:
                    d = c.underlying_typedef_type.get_canonical().get_declaration()
                    if d.kind in (K.STRUCT_DECL, K.UNION_DECL) and d.hash not in self.typedef_names:
                        self.typedef_names[d.hash] = c.spelling
                except Exception:
                    continue
        for c in tu.cursor.get_children():
            if not self.in_main_file(c):
                continue
            if c.kind in (K.STRUCT_DECL, K.UNION_DECL) and c.is_definition():
                nodes.extend(self.struct_decl(c))
            elif c.kind == K.FUNCTION_DECL and c.is_definition():
                if c.hash in self.tainted:           # 0.8
                    self.stats["unsupported_expressions"] += 1
                    nodes.append(self.raw(c, "function whose return type or parameters the parser could not read (often a missing header)"))
                else:
                    nodes.append(self.routine(c))
            elif c.kind == K.ENUM_DECL:
                for e in c.get_children():
                    if e.kind == K.ENUM_CONSTANT_DECL:
                        nodes.append(self.node({"op": "const", "name": e.spelling,
                                                "value": {"op": "literal", "value": e.enum_value}}, e))
            elif c.kind == K.VAR_DECL:
                nodes.extend(self.stmt_decl_top(c))
        return nodes

    def field_type(self, t: Any) -> dict[str, Any]:
        TK = self.ci.TypeKind
        ct = self.canon(t)
        if ct.kind == TK.CONSTANTARRAY:
            inner = self.field_type(ct.get_array_element_type())
            if "count" in inner:
                raise Unsupported("struct field that is an array of arrays")
            n = ct.get_array_size()
            if n > self.MAX_ARRAY:
                raise Unsupported("array too large to write out")
            inner["count"] = n
            return inner
        if ct.kind in (TK.INCOMPLETEARRAY, TK.VARIABLEARRAY):
            raise Unsupported("struct field that is a flexible array")
        if ct.kind == TK.RECORD:
            return {"type": self.struct_name(ct)}
        if ct.kind == TK.POINTER:
            return {"type": "ptr"}
        if self.is_float(ct):
            return {"type": "float"}
        return {"type": "int"}

    def struct_decl(self, c: Any) -> list[dict[str, Any]]:
        """A struct definition as a Plan42 STRUCT (fields in order).  0.8: a
        union with a record or pointer member is a STRUCT with "union":
        true; a record declared inside another comes first, named
        <outer>_<field>."""
        K = self.K
        what = "union" if c.kind == K.UNION_DECL else "struct"
        try:
            if c.hash in self.tainted:
                raise Unsupported(self.PARSE_ERROR)
            name = self.struct_name(c.type)
            fields = []
            nested = []
            for f in c.get_children():
                if f.kind == K.FIELD_DECL:
                    if f.is_bitfield():
                        raise Unsupported("bit-field")
                    if not f.spelling:
                        raise Unsupported("anonymous member")
                    fields.append({"name": f.spelling, **self.field_type(f.type), "c_type": f.type.spelling})
                elif f.kind in (K.UNION_DECL, K.STRUCT_DECL) and f.is_definition():
                    nested.append(f)
            node = {"op": "struct", "name": name, "fields": fields}
            if c.kind == K.UNION_DECL:
                node["union"] = True
            out: list[dict[str, Any]] = []
            for f in nested:                              # every field type was named above, so these lift
                out.extend(self.struct_decl(f))
            return out + [self.node(node, c)]
        except Unsupported as exc:
            self.stats["unsupported_expressions"] += 1
            return [self.raw(c, what + ": " + str(exc))]

    def stmt_decl_top(self, d: Any) -> list[dict[str, Any]]:
        try:
            if d.hash in self.tainted:               # 0.8
                raise Unsupported(self.PARSE_ERROR)
            return [self.var_decl(d)]
        except Unsupported as exc:
            self.stats["unsupported_expressions"] += 1
            return [self.raw(d, str(exc))]

    def routine(self, c: Any) -> dict[str, Any]:
        self.return_record = self.is_record(c.result_type)
        self.enter_function(c)                   # 0.7
        params = [self.vname(p) or f"arg{i}" for i, p in enumerate(c.get_arguments() or [], start=1)]    # 0.9: after the renames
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


def ctypes_c_void_p() -> Any:
    import ctypes
    return ctypes.c_void_p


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


CONDITION_FIELDS = {"if": ("cond",), "while": ("cond",), "do_while": ("cond",), "until": ("cond",),
                    "ternary": ("cond",), "assert": ("cond",), "and": ("left", "right"),
                    "or": ("left", "right"), "not": ("value", "expr")}


def strip_truth_casts(value: Any) -> Any:
    """0.9: where Plan42 wants a condition, a C truth value needs no CAST to
    int; everywhere else the CAST stays.  The c_truth mark is removed."""
    if isinstance(value, list):
        return [strip_truth_casts(v) for v in value]
    if not isinstance(value, dict):
        return value
    out = {k: strip_truth_casts(v) for k, v in value.items() if k != "c_truth"}
    for field in CONDITION_FIELDS.get(str(out.get("op", "")).lower(), ()):
        cond = value.get(field)
        if isinstance(cond, dict) and cond.get("c_truth"):
            out[field] = strip_truth_casts(cond["expr"])
    return out


def lift(path: Path, include_dirs: list[str], defines: list[str], std: str, clang_args: Optional[list[str]] = None) -> dict[str, Any]:
    ci = load_clang()
    if ci is None:
        raise ImportError("no libclang")
    text = path.read_bytes()
    args = [f"-std={std}", "-ferror-limit=0", "-w"] + list(clang_args or []) + [f"-I{d}" for d in include_dirs] + [f"-D{d}" for d in defines]
    # the libclang wheel has no builtin headers (stddef.h, stdarg.h); use the
    # host compiler's, when there is one
    builtin = builtin_include_dir()
    if builtin:
        args += ["-isystem", builtin]
    idx = ci.Index.create()
    # 0.8: keep going after a fatal error (a missing header), so that every
    # later error is reported; CXTranslationUnit_KeepGoing is 0x200
    tu = idx.parse(str(path), args=args, options=ci.TranslationUnit.PARSE_DETAILED_PROCESSING_RECORD | 0x200)
    lifter = Lifter(ci, Path(str(tu.spelling)), text)
    lifter.note_errors(tu)
    try:                                  # the ABI the sizeof values belong to
        lifter.lib.clang_getTranslationUnitTargetInfo.restype = ctypes_c_void_p()
        lifter.lib.clang_TargetInfo_getTriple.restype = ci._CXString
        lifter.lib.clang_TargetInfo_getTriple.argtypes = [ctypes_c_void_p()]
        info = lifter.lib.clang_getTranslationUnitTargetInfo(tu)
        lifter.abi = ci._CXString.from_result(lifter.lib.clang_TargetInfo_getTriple(info)) or "not recorded"
    except Exception:
        lifter.abi = "not recorded"
    nodes = strip_truth_casts(lifter.translation_unit(tu))
    errors = [d for d in tu.diagnostics if d.severity >= ci.Diagnostic.Error]
    for d in errors[:20]:
        lifter.stats["warnings"].append(f"parse: {d.spelling} at {d.location.line}:{d.location.column}")
    if len(errors) > 20:
        lifter.stats["warnings"].append(f"parse: {len(errors) - 20} more errors")
    module = re.sub(r"[^A-Za-z0-9_]", "_", path.stem).title() or "Module"
    return {
        # a spec that uses a 1.4 node says so
        "spec": v14.label_for(lifter.impls + nodes, "1.2"),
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
    ap.add_argument("--clang-arg", dest="clang_arg", action="append", default=[],
                    help="one more argument for the parser, e.g. --clang-arg=-ffreestanding (repeatable; 0.8)")
    ap.add_argument("--compact", action="store_true")
    ap.add_argument("--stats", action="store_true", help="print conversion_stats to stderr")
    ns = ap.parse_args(argv)
    path = Path(ns.source)
    text = path.read_text(encoding="utf-8", errors="replace")
    if ns.recover or BEGIN in text:
        data = recover(text)
    else:
        try:
            data = lift(path, ns.include, ns.define, ns.std, ns.clang_arg)
        except ImportError:
            tried = "; ".join(f"{f}: {why}" for f, why in getattr(load_clang, "tries", [])) or "none found"
            sys.stderr.write("c2plan42: no usable libclang (LLVM 17 or later). Install the system library "
                             "(openSUSE: zypper install libclang13; Debian/Ubuntu: apt install libclang1) "
                             "or set PLAN42_LIBCLANG to its file. Tried: " + tried + "\n")
            return 3
    if ns.stats and "conversion_stats" in data:
        sys.stderr.write(json.dumps(data["conversion_stats"], indent=2) + "\n")
    out = json.dumps(data, ensure_ascii=True, allow_nan=False,   # 0.11: NaN and Infinity are not JSON
                     separators=(",", ":") if ns.compact else None,
                     indent=None if ns.compact else 2, sort_keys=False) + "\n"
    if ns.output:
        Path(ns.output).write_text(out, encoding="utf-8")
    else:
        sys.stdout.write(out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
