#!/usr/bin/env python3
"""
plan42c.py

Ouroboros compiler for Plan42 program specifications.

Current production backend: Python 3.
Registered future backend slots: Rust, ooRexx, C++, Java, Bash.

The compiler is intentionally backend-oriented rather than Python-special-case
spaghetti.  Plan42 nodes are lowered through a Backend interface.  Language
escape hatches (`impl` / `impl_use`) are resolved through an ImplRegistry so
round-tripped real programs can keep their host-language detail while the
portable Plan42 structure remains visible.
"""

from __future__ import annotations

import argparse
import ast
import json
import os
import re
import subprocess
import sys
import textwrap
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Iterable, Optional

PLAN42_SPEC_VERSION = "1.15"  # dev37: write_tsv (section 20); dev36: exists, write_text (section 19); dev35: read_lines (section 18); dev34: read_text (section 17); dev33: preferred.file.stream_lines (section 16); dev28: node specification 1.10 (section 15, C strings); 1.9 dev25 (section 14); 1.8 dev23, 1.7 dev22, 1.6 dev21, 1.5 dev20, 1.4 dev19, 1.2 dev9

# dev19: the 1.4 nodes, library table and their lowering live in plan42_v14.py
# (same directory; the path is added so the import also works under python3 -I)
sys.path.insert(0, str(Path(__file__).resolve().parent))
import plan42_v14 as v14  # noqa: E402
PYTHON_TARGETS = {"python", "python3", "py"}
KNOWN_TARGETS = {"python", "python3", "py", "rust", "oorexx", "oo-rexx", "oo_rexx", "orx", "classicrexx", "classic-rexx", "classic_rexx", "regina", "rexx", "c", "c11", "cpp", "c++", "java", "bash", "sh"}


# ---------------------------------------------------------------------------
# Utility helpers
# ---------------------------------------------------------------------------


def read_json(path: Path) -> dict[str, Any]:
    with path.open("r", encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, dict):
        raise ValueError("Plan42 input must be a JSON object")
    return data


def write_text(path: Optional[Path], text: str) -> None:
    if path is None or str(path) == "-":
        sys.stdout.write(text)
        if text and not text.endswith("\n"):
            sys.stdout.write("\n")
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def py_name(value: Any, *, fallback: str = "_p42_value") -> str:
    """Return a safe Python identifier derived from arbitrary Plan42 text.

    Leading/trailing underscores are preserved.  That matters for Python
    protocol methods such as ``__init__`` and is also useful for generated
    helper names.
    """
    s = str(value if value is not None and value != "" else fallback)
    if s and set(s) == {"_"}:
        return s            # dev21: _ and __ are names; both became _p42_value (a duplicate parameter)
    s = re.sub(r"[^0-9A-Za-z_]", "_", s)
    if not s or set(s) == {"_"}:
        s = fallback or "p42_value"
        s = re.sub(r"[^0-9A-Za-z_]", "_", s)
    if s[0].isdigit():
        s = "_" + s
    if s in PYTHON_KEYWORDS:
        s += "_"
    return s


PYTHON_KEYWORDS = {
    "False", "None", "True", "and", "as", "assert", "async", "await", "break",
    "class", "continue", "def", "del", "elif", "else", "except", "finally",
    "for", "from", "global", "if", "import", "in", "is", "lambda", "nonlocal",
    "not", "or", "pass", "raise", "return", "try", "while", "with", "yield",
}



def normalise_inline_block(code: str) -> str:
    """Remove source-file indentation from an inline Python block.

    ast.get_source_segment can return a first line with no indentation while
    preserving absolute indentation on following lines.  We try several tail
    dedents and keep the first one that parses as Python.
    """
    raw = code.strip("\n")
    if not raw.strip():
        return ""
    lines = raw.splitlines()
    first = lines[0].lstrip()
    if len(lines) == 1:
        return first.strip()

    rest = lines[1:]

    def lead_count(line: str) -> int:
        return len(line) - len(line.lstrip(" "))

    leads = sorted({lead_count(line) for line in rest if line.strip()})
    candidates: list[str] = []
    candidates.append(textwrap.dedent(raw).strip())
    for remove in leads:
        new_rest = []
        for line in rest:
            if not line.strip():
                new_rest.append("")
            elif line.startswith(" " * remove):
                new_rest.append(line[remove:])
            else:
                new_rest.append(line.lstrip())
        candidates.append("\n".join([first] + new_rest).strip())
    for remove in leads:
        adjusted = max(0, remove - 4)
        new_rest = []
        for line in rest:
            if not line.strip():
                new_rest.append("")
            elif line.startswith(" " * adjusted):
                new_rest.append(line[adjusted:])
            else:
                new_rest.append(line.lstrip())
        candidates.append("\n".join([first] + new_rest).strip())

    seen = set()
    for cand in candidates:
        if cand in seen:
            continue
        seen.add(cand)
        try:
            ast.parse(cand)
            return cand
        except SyntaxError:
            pass
    # Last resort: keep the first line and comment the raw remainder so the
    # generated file remains parseable instead of failing the whole compiler.
    commented = [first]
    commented.extend("# raw: " + line.lstrip() for line in rest if line.strip())
    return "\n".join(commented).strip()

def is_expr_like_source(src: str) -> bool:
    """True when inline Python source can safely be returned as an expression."""
    stripped = src.strip()
    if not stripped or "\n" in stripped:
        return False
    try:
        ast.parse(stripped, mode="eval")
        return True
    except SyntaxError:
        return False


def indent_lines(lines: Iterable[str], prefix: str) -> list[str]:
    return [prefix + line if line else prefix.rstrip() for line in lines]


def json_literal(value: Any) -> str:
    return repr(value)


PLAN42_PY_TYPE_NAMES = {
    "str": "str",
    "int": "int",
    "float": "float",
    "bool": "bool",
    "list": "list",
    "dict": "dict",
    "any": "Any",
    "object": "Any",
}


def canonical_type_name(value: Any) -> str:
    """Return a normalised lightweight Plan42 type name."""
    if value is None:
        return ""
    text = str(value).strip().lower()
    aliases = {
        "string": "str", "text": "str", "char*": "str",
        "integer": "int", "long": "int",
        "double": "float", "number": "float",
        "boolean": "bool",
        "array": "list", "tuple": "list",
        "map": "dict", "directory": "dict", "hash": "dict",
    }
    return aliases.get(text, text)


def py_type_annotation(value: Any) -> str:
    typ = canonical_type_name(value)
    return PLAN42_PY_TYPE_NAMES.get(typ, "Any") if typ else "Any"


def typed_default_expr(value: Any) -> str:
    typ = canonical_type_name(value)
    if typ == "str":
        return "''"
    if typ == "int":
        return "0"
    if typ == "float":
        return "0.0"
    if typ == "bool":
        return "False"
    if typ == "list":
        return "[]"
    if typ == "dict":
        return "{}"
    return "None"


def plan42_name(value: Any) -> str:
    """Render a Plan42 variable reference name for Python.

    ``var`` nodes should be identifier-like, but existing Plan42 specs used
    bare strings for dotted attributes and other source-ish references.  Keep
    simple dotted references readable while still sanitising each segment.
    """
    text = str(value if value is not None else "_")
    if "." in text and all(part and re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", part) for part in text.split(".")):
        return ".".join(py_name(part) for part in text.split("."))
    if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", text):
        return py_name(text)
    return text


def normalise_target(target: str) -> str:
    t = target.strip().lower()
    if t in {"c11"}:
        return "c"
    if t == "c++":
        return "cpp"
    if t in {"oorexx", "oo-rexx", "oo_rexx", "orx"}:
        return "oorexx"
    if t in {"classic-rexx", "classic_rexx", "classicrexx", "regina", "rexx"}:
        return "classicrexx"
    if t == "sh":
        return "bash"
    if t == "py":
        return "python3"
    if t == "python":
        return "python3"
    return t


def node_list(value: Any) -> list[dict[str, Any]]:
    if isinstance(value, list):
        return [x for x in value if isinstance(x, dict)]
    return []


# ---------------------------------------------------------------------------
# Validation and indexes
# ---------------------------------------------------------------------------


# Preferred capability registry
# ---------------------------------------------------------------------------

PREFERRED_CAPABILITY_BACKENDS: dict[str, dict[str, str]] = {
    # Immediate framework/native family.  These names intentionally cover the
    # concrete leaves used in early Plan42 specs and also serve as prefix rules
    # for audit/compatibility checks.
    "preferred.log.debug": {"python3":"native", "oorexx":"framework_native", "classicrexx":"fallback", "bash":"fallback", "c":"runtime_helper", "rust":"fallback"},
    "preferred.log.info": {"python3":"native", "oorexx":"framework_native", "classicrexx":"fallback", "bash":"fallback", "c":"runtime_helper", "rust":"fallback"},
    "preferred.log.warn": {"python3":"native", "oorexx":"framework_native", "classicrexx":"fallback", "bash":"fallback", "c":"runtime_helper", "rust":"fallback"},
    "preferred.log.error": {"python3":"native", "oorexx":"framework_native", "classicrexx":"fallback", "bash":"fallback", "c":"runtime_helper", "rust":"fallback"},
    "preferred.log.fatal": {"python3":"native", "oorexx":"framework_native", "classicrexx":"fallback", "bash":"fallback", "c":"runtime_helper", "rust":"fallback"},
    "preferred.log.structured": {"python3":"native", "oorexx":"framework_native", "classicrexx":"fallback", "bash":"fallback", "c":"runtime_helper", "rust":"fallback"},

    # CLI is mostly emit-time; individual leaves are recognised so specs can
    # describe argument intent without forcing boilerplate into routine bodies.
    "preferred.cli.parse": {"python3":"emit_time", "oorexx":"emit_time", "classicrexx":"emit_time", "bash":"emit_time", "c":"emit_time", "rust":"emit_time"},
    "preferred.cli.string": {"python3":"emit_time", "oorexx":"emit_time", "classicrexx":"emit_time", "bash":"emit_time", "c":"emit_time", "rust":"emit_time"},
    "preferred.cli.int": {"python3":"emit_time", "oorexx":"emit_time", "classicrexx":"emit_time", "bash":"emit_time", "c":"emit_time", "rust":"emit_time"},
    "preferred.cli.flag": {"python3":"emit_time", "oorexx":"emit_time", "classicrexx":"emit_time", "bash":"emit_time", "c":"emit_time", "rust":"emit_time"},
    "preferred.cli.positional": {"python3":"emit_time", "oorexx":"emit_time", "classicrexx":"emit_time", "bash":"emit_time", "c":"emit_time", "rust":"emit_time"},
    "preferred.cli.list": {"python3":"emit_time", "oorexx":"emit_time", "classicrexx":"emit_time", "bash":"emit_time", "c":"emit_time", "rust":"emit_time"},

    # JSON is immediate.  C/Rust need runtime/library support, but the contract
    # is known and auditable rather than an anonymous impl_use.
    "preferred.json.parse": {"python3":"native", "oorexx":"framework_native", "classicrexx":"runtime_helper", "bash":"runtime_helper", "c":"runtime_helper", "rust":"library_required"},
    "preferred.json.stringify": {"python3":"native", "oorexx":"framework_native", "classicrexx":"runtime_helper", "bash":"runtime_helper", "c":"runtime_helper", "rust":"library_required"},
    "preferred.json.read": {"python3":"native", "oorexx":"framework_native", "classicrexx":"runtime_helper", "bash":"runtime_helper", "c":"runtime_helper", "rust":"library_required"},
    "preferred.json.write": {"python3":"native", "oorexx":"framework_native", "classicrexx":"runtime_helper", "bash":"runtime_helper", "c":"runtime_helper", "rust":"library_required"},
    "preferred.json.write_atomic": {"python3":"native", "oorexx":"framework_native", "classicrexx":"runtime_helper", "bash":"runtime_helper", "c":"runtime_helper", "rust":"library_required"},

    # API is a contract family, not just HTTP transport.  Backends without a
    # safe adapter/runtime must say so instead of making ad hoc curl/system calls.
    "preferred.api.adapter": {"python3":"runtime_helper", "oorexx":"framework_candidate", "classicrexx":"refused", "bash":"degraded", "c":"refused", "rust":"library_required"},
    "preferred.api.request": {"python3":"runtime_helper", "oorexx":"framework_candidate", "classicrexx":"refused", "bash":"degraded", "c":"refused", "rust":"library_required"},
    "preferred.api.get": {"python3":"runtime_helper", "oorexx":"framework_candidate", "classicrexx":"refused", "bash":"degraded", "c":"refused", "rust":"library_required"},
    "preferred.api.post": {"python3":"runtime_helper", "oorexx":"framework_candidate", "classicrexx":"refused", "bash":"degraded", "c":"refused", "rust":"library_required"},
    "preferred.api.paginate": {"python3":"runtime_helper", "oorexx":"framework_candidate", "classicrexx":"refused", "bash":"degraded", "c":"refused", "rust":"library_required"},
    "preferred.api.auth.bearer": {"python3":"runtime_helper", "oorexx":"framework_candidate", "classicrexx":"refused", "bash":"degraded", "c":"refused", "rust":"library_required"},
    "preferred.api.validate_request": {"python3":"native", "oorexx":"framework_candidate", "classicrexx":"degraded", "bash":"degraded", "c":"runtime_helper", "rust":"library_required"},
    "preferred.api.validate_response": {"python3":"native", "oorexx":"framework_candidate", "classicrexx":"degraded", "bash":"degraded", "c":"runtime_helper", "rust":"library_required"},
    "preferred.api.map_error": {"python3":"runtime_helper", "oorexx":"framework_candidate", "classicrexx":"degraded", "bash":"degraded", "c":"runtime_helper", "rust":"library_required"},
    "preferred.api.audit_call": {"python3":"native", "oorexx":"framework_native", "classicrexx":"fallback", "bash":"fallback", "c":"runtime_helper", "rust":"fallback"},

    # Next waves are recognised so audits can classify them before full emitter
    # support is complete.
    "preferred.tsv.": {"python3":"native", "oorexx":"framework_candidate", "classicrexx":"runtime_helper", "bash":"runtime_helper", "c":"runtime_helper", "rust":"library_required"},
    "preferred.math.": {"python3":"native", "oorexx":"native", "classicrexx":"native", "bash":"native", "c":"runtime_helper", "rust":"native"},
    "preferred.string.": {"python3":"native", "oorexx":"native", "classicrexx":"native", "bash":"native", "c":"runtime_helper", "rust":"native"},
    "preferred.time.": {"python3":"native", "oorexx":"framework_candidate", "classicrexx":"runtime_helper", "bash":"runtime_helper", "c":"runtime_helper", "rust":"native"},
    "preferred.yaml.": {"python3":"library_required", "oorexx":"pending_yaml_cls", "classicrexx":"refused", "bash":"degraded", "c":"refused", "rust":"library_required"},
    "preferred.crypto.": {"python3":"library_required", "oorexx":"framework_native", "classicrexx":"refused", "bash":"refused", "c":"runtime_helper", "rust":"library_required"},
}

PREFERRED_STATUS_SEVERITY = {
    "native": "none",
    "emit_time": "none",
    "framework_native": "none",
    "runtime_helper": "low",
    "fallback": "low",
    "framework_candidate": "medium",
    "library_required": "medium",
    "degraded": "medium",
    "pending_yaml_cls": "medium",
    "refused": "high",
    "unknown": "high",
}


def preferred_capability_status(name: str, target: str) -> str:
    """Return the preferred capability implementation status for a target.

    Exact names win.  Prefix records ending in '.' allow whole capability
    families such as preferred.tsv.* to be recognised without enumerating every
    leaf in plan42c.py.
    """
    t = normalise_target(target)
    # dev19: the library families have a per-leaf table; a leaf that is not
    # in it is unknown (the prefix rule reported native for any leaf name)
    lib_status = v14.library_status(name, t)
    if lib_status is not None:
        return lib_status
    if name in PREFERRED_CAPABILITY_BACKENDS:
        return PREFERRED_CAPABILITY_BACKENDS[name].get(t, "unknown")
    matches = [k for k in PREFERRED_CAPABILITY_BACKENDS if k.endswith(".") and name.startswith(k)]
    if matches:
        key = max(matches, key=len)
        return PREFERRED_CAPABILITY_BACKENDS[key].get(t, "unknown")
    return "unknown"


def preferred_capability_severity(status: str) -> str:
    return PREFERRED_STATUS_SEVERITY.get(status, "high")


def plan42_preferred_declarations(spec: dict[str, Any]) -> list[str]:
    """Collect module-level preferred declarations from either dict or list form."""
    raw = spec.get("preferreds", spec.get("preferred_capabilities", []))
    out: list[str] = []
    if isinstance(raw, dict):
        for key, value in raw.items():
            if str(key).startswith("preferred."):
                out.append(str(key))
            elif isinstance(value, dict) and str(value.get("name", "")).startswith("preferred."):
                out.append(str(value.get("name")))
    elif isinstance(raw, list):
        for item in raw:
            if isinstance(item, str) and item.startswith("preferred."):
                out.append(item)
            elif isinstance(item, dict) and str(item.get("name", "")).startswith("preferred."):
                out.append(str(item.get("name")))
    return sorted(set(out))


# ---------------------------------------------------------------------------


@dataclass
class CompileDiagnostics:
    warnings: list[str] = field(default_factory=list)
    unresolved_impls: list[str] = field(default_factory=list)
    preferred_capabilities: list[dict[str, Any]] = field(default_factory=list)
    emitted_nodes: int = 0
    emitted_impl_helpers: int = 0

    def warn(self, msg: str) -> None:
        self.warnings.append(msg)

    def as_dict(self) -> dict[str, Any]:
        return {
            "warnings": self.warnings,
            "unresolved_impls": self.unresolved_impls,
            "preferred_capabilities": self.preferred_capabilities,
            "emitted_nodes": self.emitted_nodes,
            "emitted_impl_helpers": self.emitted_impl_helpers,
        }


@dataclass
class ImplDefinition:
    name: str
    params: list[str]
    abstract: str
    implementations: dict[str, Any]
    node: dict[str, Any]

    def implementation_for(self, language: str) -> Optional[dict[str, Any]]:
        aliases = [language]
        if language == "python3":
            aliases.extend(["python", "py"])
        elif language == "oorexx":
            aliases.extend(["rexx"])
        elif language == "cpp":
            aliases.extend(["c++"])
        for key in aliases:
            val = self.implementations.get(key)
            if isinstance(val, dict):
                return val
        # Case-insensitive fallback because some older specs use PYTHON3.
        upper_langs = {k.upper(): v for k, v in self.implementations.items() if isinstance(v, dict)}
        for key in aliases:
            val = upper_langs.get(key.upper())
            if isinstance(val, dict):
                return val
        return None


class Plan42Program:
    def __init__(self, spec: dict[str, Any]) -> None:
        self.spec = spec
        self.nodes: list[dict[str, Any]] = node_list(spec.get("nodes"))
        self.impls: dict[str, ImplDefinition] = {}
        self.routines: set[str] = set()
        self.classes: set[str] = set()
        self.constants: set[str] = set()
        self._index()

    def _index(self) -> None:
        for node in self.nodes:
            op = str(node.get("op", "")).lower()
            name = str(node.get("name", ""))
            if op == "impl" and name:
                params = node.get("params") if isinstance(node.get("params"), list) else []
                impls = node.get("implementations") if isinstance(node.get("implementations"), dict) else {}
                self.impls[name] = ImplDefinition(
                    name=name,
                    params=[str(p) for p in params],
                    abstract=str(node.get("abstract", "")),
                    implementations=impls,
                    node=node,
                )
            elif op == "routine" and name:
                self.routines.add(name)
            elif op == "class" and name:
                self.classes.add(name)
            elif op == "const" and name:
                self.constants.add(name)

    def validate(self) -> None:
        if not isinstance(self.spec, dict):
            raise ValueError("Plan42 spec must be a JSON object")
        if str(self.spec.get("spec", PLAN42_SPEC_VERSION)) not in {"1.0", "1.1", "1.2", "1.4", "1.5", "1.6", "1.7", "1.8", "1.9", "1.10", "1.11", "1.12", "1.13", "1.14", PLAN42_SPEC_VERSION}:
            raise ValueError(f"unsupported Plan42 spec version: {self.spec.get('spec')!r}")
        if not self.spec.get("module"):
            raise ValueError("Plan42 spec requires a module name")
        if not isinstance(self.spec.get("nodes"), list):
            raise ValueError("Plan42 spec requires nodes[]")

    def feature_summary(self) -> dict[str, Any]:
        return {
            "module": self.spec.get("module"),
            "node_count": len(self.nodes),
            "routines": sorted(self.routines),
            "classes": sorted(self.classes),
            "constants": sorted(self.constants),
            "impls": sorted(self.impls),
        }


# ---------------------------------------------------------------------------
# Backend interface
# ---------------------------------------------------------------------------


class Backend:
    language = "generic"
    file_extension = ".txt"

    def __init__(self, program: Plan42Program, *, include_runtime: str = "auto") -> None:
        self.program = program
        self.include_runtime = include_runtime
        self.diagnostics = CompileDiagnostics()
        self.lines: list[str] = []
        self.indent = 0

    def compile(self) -> str:
        raise NotImplementedError

    def module_vars(self) -> set[str]:
        """dev24: variables a program keeps at module level and its routines
        share (C's file-scope objects).  Only for a spec lifted from C: a
        Python function that assigns a module name without `global` makes a
        local of its own, so there the names are not shared."""
        if hasattr(self, "_module_vars"):
            return self._module_vars
        spec = self.program.spec if isinstance(self.program.spec, dict) else {}
        source = spec.get("source") if isinstance(spec.get("source"), dict) else {}
        names: set[str] = set()
        if source.get("language") == "c":
            for n in self.program.nodes:
                if isinstance(n, dict) and str(n.get("op", "")).lower() == "declare" and isinstance(n.get("name"), str):
                    names.add(n["name"])
        self._module_vars = names
        return names

    def entry_node(self, *, any_case: bool = False) -> Optional[dict[str, Any]]:
        """dev23 (1.8): the routine the program starts at.  spec.entry names
        it, or is null for a program with no entry (a Python module that
        defines main and never calls it); without the field, the routine
        named main, as before 1.8.  Every backend asks here, so one spec has
        one meaning on every target."""
        spec = self.program.spec if isinstance(self.program.spec, dict) else {}
        name = spec.get("entry", "main") if "entry" in spec else "main"
        if name is None:
            return None
        for n in self.program.nodes:
            if isinstance(n, dict) and str(n.get("op", "")).lower() == "routine":
                got = str(n.get("name", ""))
                if got == name or (any_case and got.lower() == str(name).lower()):
                    return n
        return None

    def emit_line(self, line: str = "") -> None:
        self.lines.append(("    " * self.indent) + line if line else "")

    def emit_block(self, nodes: list[dict[str, Any]]) -> None:
        if not nodes:
            self.emit_line("pass")
            return
        before = len(self.lines)
        for node in nodes:
            self.emit_node(node)
        if len(self.lines) == before:
            self.emit_line("pass")

    def emit_node(self, node: dict[str, Any]) -> None:
        raise NotImplementedError

    def expr(self, value: Any) -> str:
        raise NotImplementedError


class UnsupportedBackend(Backend):
    language = "unsupported"

    def compile(self) -> str:
        raise NotImplementedError(
            f"{self.language} backend is registered but not implemented yet. "
            "The compiler architecture is ready; only the Python3 backend is production-ready in this drop."
        )


class RustBackend(Backend):
    """Plan42 -> Rust scaffold backend.

    This is intentionally a conservative scaffold, not the final Rust lane.  It
    gives Plan42 a real Python-side Rust emitter for typed, safe, boring nodes so
    the target is no longer a hollow registration.  Anything outside that subset
    is emitted as an explicit diagnostic/comment instead of being guessed.
    """

    language = "rust"
    file_extension = ".rs"

    RUST_KEYWORDS = {
        "as", "break", "const", "continue", "crate", "else", "enum", "extern",
        "false", "fn", "for", "if", "impl", "in", "let", "loop", "match", "mod",
        "move", "mut", "pub", "ref", "return", "self", "Self", "static", "struct",
        "super", "trait", "true", "type", "unsafe", "use", "where", "while", "async",
        "await", "dyn",
    }

    BINOPS = {
        "add": "+", "sub": "-", "mul": "*", "div": "/", "mod": "%",
        "eq": "==", "neq": "!=", "lt": "<", "lte": "<=", "gt": ">", "gte": ">=",
        "and": "&&", "or": "||",
    }

    def __init__(self, program: Plan42Program, *, include_runtime: str = "auto") -> None:
        super().__init__(program, include_runtime=include_runtime)
        self.var_types: dict[str, str] = {}
        self._seed_types()

    def _seed_types(self) -> None:
        for node in self.program.nodes:
            if not isinstance(node, dict):
                continue
            op = str(node.get("op", "")).lower()
            if op in {"const", "declare", "assign"} and node.get("name"):
                typ = canonical_type_name(node.get("type")) or self.infer_type(node.get("value", node.get("expr")))
                if typ:
                    self.var_types[str(node.get("name"))] = typ
            if op == "routine":
                ptypes = node.get("param_types") if isinstance(node.get("param_types"), dict) else {}
                for pname, ptype in ptypes.items():
                    self.var_types[str(pname)] = canonical_type_name(ptype) or "str"

    def compile(self) -> str:
        self.program.validate()
        self.lines = []
        module = str(self.program.spec.get("module", "Plan42Module"))
        self.emit_line("// Generated from Plan42 by plan42c.py -- Rust scaffold target")
        self.emit_line("// Module: " + self.safe_comment(module))
        self._emit_embedded_spec_comments()
        self.emit_line("#![allow(dead_code)]")
        self.emit_line("#![allow(unused_variables)]")
        self.emit_line("#![allow(unused_mut)]")
        self.emit_line()
        for node in self.program.nodes:
            if isinstance(node, dict) and str(node.get("op", "")).lower() == "const":
                self.emit_const(node)
        if any(isinstance(n, dict) and str(n.get("op", "")).lower() == "const" for n in self.program.nodes):
            self.emit_line()
        for node in self.program.nodes:
            if not isinstance(node, dict):
                continue
            op = str(node.get("op", "")).lower()
            if op == "routine":
                self.emit_routine(node)
                self.emit_line()
            elif op in {"const", "impl"}:
                continue
            else:
                self.emit_line(f"// top-level Plan42 op {self.safe_comment(op)} preserved; Rust scaffold does not execute it yet")
                self.diagnostics.warn(f"Rust scaffold preserved top-level op as comment: {op}")
        self.emit_rust_main()
        return "\n".join(self.lines).rstrip() + "\n"

    def safe_comment(self, text: Any) -> str:
        return str(text).replace("/*", "/ *").replace("*/", "* /").replace("\n", " ")

    def rust_name(self, value: Any, fallback: str = "p42_value") -> str:
        s = str(value if value is not None and value != "" else fallback)
        s = re.sub(r"[^0-9A-Za-z_]", "_", s)
        if not s or set(s) == {"_"}:
            s = fallback
        if s[0].isdigit():
            s = "_" + s
        if s in self.RUST_KEYWORDS:
            s += "_"
        return s

    def rust_func_name(self, value: Any) -> str:
        name = self.rust_name(value, "routine")
        if name == "main":
            return "p42_user_main"
        return name

    def rust_string(self, value: Any) -> str:
        return json.dumps(str(value), ensure_ascii=False)

    def rust_type(self, typ: Any) -> str:
        t = canonical_type_name(typ)
        if t == "int":
            return "i64"
        if t == "float":
            return "f64"
        if t == "bool":
            return "bool"
        if t == "list":
            return "Vec<String>"
        if t == "dict":
            return "std::collections::BTreeMap<String, String>"
        if t == "str":
            return "String"
        return "String"

    def default_expr_for_type(self, typ: Any) -> str:
        t = canonical_type_name(typ)
        if t == "int":
            return "0"
        if t == "float":
            return "0.0"
        if t == "bool":
            return "false"
        if t == "list":
            return "Vec::<String>::new()"
        if t == "dict":
            return "std::collections::BTreeMap::<String, String>::new()"
        return "String::new()"

    def infer_type(self, value: Any) -> str:
        if isinstance(value, dict):
            op = str(value.get("op", "")).lower()
            if op == "literal":
                declared = canonical_type_name(value.get("type"))
                if declared:
                    return declared
                v = value.get("value")
                if isinstance(v, bool):
                    return "bool"
                if isinstance(v, int):
                    return "int"
                if isinstance(v, float):
                    return "float"
                if isinstance(v, list):
                    return "list"
                if isinstance(v, dict):
                    return "dict"
                return "str"
            if op == "var":
                return self.var_types.get(str(value.get("name")), canonical_type_name(value.get("type")) or "str")
            if op in {"add", "sub", "mul", "div", "mod", "len"}:
                return "int"
            if op in {"eq", "neq", "lt", "lte", "gt", "gte", "and", "or", "not", "in"}:
                return "bool"
            if op in {"concat", "format", "index", "slice", "call"}:
                return canonical_type_name(value.get("type")) or "str"
            if op == "cast":
                return canonical_type_name(value.get("to")) or self.infer_type(value.get("expr"))
            if op in {"list", "tuple", "set", "range"}:
                return "list"
            return canonical_type_name(value.get("type")) or "str"
        if isinstance(value, bool):
            return "bool"
        if isinstance(value, int):
            return "int"
        if isinstance(value, float):
            return "float"
        if isinstance(value, list):
            return "list"
        if isinstance(value, dict):
            return "dict"
        return "str"

    def _emit_embedded_spec_comments(self) -> None:
        try:
            import base64, gzip
            payload = json.dumps(self.program.spec, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
            encoded = base64.b64encode(gzip.compress(payload, mtime=0)).decode("ascii")
            self.emit_line("// PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN")
            for i in range(0, len(encoded), 72):
                self.emit_line("// " + encoded[i:i+72])
            self.emit_line("// PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END")
            self.emit_line()
        except Exception as exc:
            self.diagnostics.warn(f"failed to embed Plan42 spec in Rust output: {exc}")

    def emit_const(self, node: dict[str, Any]) -> None:
        name = self.rust_name(node.get("name", "CONST")).upper()
        value = node.get("value", {"op": "literal", "value": ""})
        typ = canonical_type_name(node.get("type")) or self.infer_type(value)
        self.var_types[str(node.get("name", name))] = typ
        if typ == "str":
            raw = value.get("value") if isinstance(value, dict) and str(value.get("op", "")).lower() == "literal" else value
            self.emit_line(f"const {name}: &str = {self.rust_string(raw)};")
        elif typ in {"int", "float", "bool"}:
            self.emit_line(f"const {name}: {self.rust_type(typ)} = {self.expr(value)};")
        else:
            self.emit_line(f"// const {name} with Plan42 type {typ} is preserved; Rust scaffold only emits scalar consts")
            self.diagnostics.warn(f"Rust scaffold preserved non-scalar const as comment: {name}")

    def routine_return_type(self, node: dict[str, Any]) -> str:
        declared = canonical_type_name(node.get("return_type"))
        if declared:
            return declared
        for child in node.get("body", []) or []:
            if isinstance(child, dict) and str(child.get("op", "")).lower() == "return":
                return self.infer_type(child.get("expr", child.get("value")))
        return "unit"

    def emit_routine(self, node: dict[str, Any]) -> None:
        name = self.rust_func_name(node.get("name", "routine"))
        params = node.get("params") if isinstance(node.get("params"), list) else []
        ptypes = node.get("param_types") if isinstance(node.get("param_types"), dict) else {}
        rendered = []
        for p in params:
            typ = canonical_type_name(ptypes.get(str(p))) or self.var_types.get(str(p), "str")
            self.var_types[str(p)] = typ
            rendered.append(f"{self.rust_name(p)}: {self.rust_type(typ)}")
        ret = self.routine_return_type(node)
        suffix = "" if ret == "unit" else f" -> {self.rust_type(ret)}"
        body = node.get("body", []) or []
        self.emit_line(f"fn {name}({', '.join(rendered)}){suffix} {{")
        self.indent += 1
        self.emit_block(body)
        last_returns = bool(body) and isinstance(body[-1], dict) and str(body[-1].get("op", "")).lower() == "return"
        if ret != "unit" and not last_returns:
            self.emit_line(self.default_expr_for_type(ret))
        self.indent -= 1
        self.emit_line("}")

    def emit_rust_main(self) -> None:
        main_node = self.entry_node()                # dev23 (1.8): spec.entry
        self.emit_line("fn main() {")
        self.indent += 1
        if main_node is None:
            self.emit_line('// no Plan42 routine named "main" was present')
        else:
            self.emit_line("let mut _p42_args = std::env::args().skip(1);")
            args = []
            params = main_node.get("params") if isinstance(main_node.get("params"), list) else []
            ptypes = main_node.get("param_types") if isinstance(main_node.get("param_types"), dict) else {}
            for i, p in enumerate(params):
                name = f"_p42_arg_{i}"
                typ = canonical_type_name(ptypes.get(str(p))) or self.var_types.get(str(p), "str")
                if typ == "int":
                    self.emit_line(f"let {name}: i64 = _p42_args.next().unwrap_or_else(|| \"0\".to_string()).parse::<i64>().unwrap_or(0);")
                elif typ == "float":
                    self.emit_line(f"let {name}: f64 = _p42_args.next().unwrap_or_else(|| \"0\".to_string()).parse::<f64>().unwrap_or(0.0);")
                elif typ == "bool":
                    self.emit_line(f"let {name}: bool = matches!(_p42_args.next().unwrap_or_else(|| \"false\".to_string()).as_str(), \"1\" | \"true\" | \"TRUE\" | \"yes\" | \"YES\");")
                else:
                    self.emit_line(f"let {name}: String = _p42_args.next().unwrap_or_else(|| \"world\".to_string());")
                args.append(name)
            call = f"p42_user_main({', '.join(args)})"
            if self.routine_return_type(main_node) == "unit":
                self.emit_line(call + ";")
            else:
                self.emit_line("let _p42_status = " + call + ";")
        self.indent -= 1
        self.emit_line("}")

    def emit_block(self, nodes: list[dict[str, Any]]) -> None:
        if not nodes:
            self.emit_line("// pass")
            return
        before = len(self.lines)
        for node in nodes:
            self.emit_node(node)
        if len(self.lines) == before:
            self.emit_line("// pass")

    def node_body(self, node: dict[str, Any], *names: str) -> list[dict[str, Any]]:
        for name in names:
            value = node.get(name)
            if isinstance(value, list):
                return value
        return []

    def emit_node(self, node: dict[str, Any]) -> None:
        if v14.annotation_only(node):        # dev22 (1.7): x: T binds nothing
            return
        op = str(node.get("op", "")).lower()
        if op in {"noop", "pass"}:
            self.emit_line("// pass")
        elif op == "declare":
            name = self.rust_name(node.get("name", "value"))
            typ = canonical_type_name(node.get("type")) or self.infer_type(node.get("value", node.get("expr")))
            self.var_types[str(node.get("name", name))] = typ
            value = node.get("value", node.get("expr", {"op": "literal", "value": None}))
            self.emit_line(f"let mut {name}: {self.rust_type(typ)} = {self.expr(value)};")
        elif op == "assign":
            name = self.rust_name(node.get("name", "value"))
            value = node.get("value", node.get("expr", {"op": "literal", "value": None}))
            self.emit_line(f"{name} = {self.expr(value)};")
        elif op == "output" and (node.get("stream", "stdout") != "stdout" or node.get("newline", True) is False):
            value = node.get("expr", node.get("value", {"op": "literal", "value": ""}))
            macro = ("eprint!" if node.get("stream") == "stderr" else "print!") if node.get("newline", True) is False else "eprintln!"
            self.emit_line(f"{macro}(\"{{}}\", {self.expr(value)});")     # dev25 (1.9)
        elif op == "exit":
            code = node.get("code")
            self.emit_line("std::process::exit(" + ("0" if code is None else f"({self.expr(code)}) as i32") + ");")   # dev25 (1.9)
        elif op == "output":
            value = node.get("expr", node.get("value", {"op": "literal", "value": ""}))
            self.emit_line(f"println!(\"{{}}\", {self.expr(value)});")
        elif op == "return":
            value = node.get("expr", node.get("value", {"op": "literal", "value": None}))
            self.emit_line(f"return {self.expr(value)};")
        elif op == "if":
            self.emit_if(node)
        elif op == "while":
            self.emit_line(f"while {self.expr(node.get('cond', {'op': 'literal', 'value': False}))} {{")
            self.indent += 1
            self.emit_block(self.node_body(node, "body", "then"))
            self.indent -= 1
            self.emit_line("}")
        elif op == "for_range":
            self.emit_for_range(node)
        elif op == "for_each":
            self.emit_for_each(node)
        elif op == "break":
            self.emit_line("break;")
        elif op == "continue":
            self.emit_line("continue;")
        elif op == "assert":
            self.emit_line(f"assert!({self.expr(node.get('cond', node.get('expr', {'op':'literal', 'value': True})))});")
        elif op == "raise":
            msg = node.get("message", node.get("expr", {"op": "literal", "value": "Plan42 raise"}))
            self.emit_line(f"panic!(\"{{}}\", {self.expr(msg)});")
        elif op == "impl_use":
            self.emit_line(f"// unresolved impl_use {self.safe_comment(node.get('name', ''))}; Rust scaffold did not execute it")
            self.diagnostics.unresolved_impls.append(str(node.get("name", "")))
        else:
            self.emit_line(f"// unsupported Plan42 op {self.safe_comment(op)} preserved by Rust scaffold")
            self.diagnostics.warn(f"Rust scaffold preserved unsupported op: {op}")

    def emit_if(self, node: dict[str, Any]) -> None:
        cond = self.expr(node.get("cond", {"op": "literal", "value": False}))
        self.emit_line(f"if {cond} {{")
        self.indent += 1
        self.emit_block(self.node_body(node, "body", "then"))
        self.indent -= 1
        else_body = self.node_body(node, "else_body", "else")
        if else_body:
            self.emit_line("} else {")
            self.indent += 1
            self.emit_block(else_body)
            self.indent -= 1
        self.emit_line("}")

    def emit_for_range(self, node: dict[str, Any]) -> None:
        var = self.rust_name(node.get("var", "i"))
        start = self.expr(node.get("from", node.get("start", {"op": "literal", "value": 0, "type": "int"})))
        end = self.expr(node.get("to", node.get("end", {"op": "literal", "value": 0, "type": "int"})))
        step_node = node.get("step", {"op": "literal", "value": 1, "type": "int"})
        step = 1
        if isinstance(step_node, dict) and str(step_node.get("op", "")).lower() == "literal":
            try:
                step = int(step_node.get("value", 1))
            except Exception:
                step = 1
        range_expr = f"{start}..{end}"
        if step > 1:
            range_expr = f"({range_expr}).step_by({step})"
        self.emit_line(f"for {var} in {range_expr} {{")
        self.indent += 1
        self.var_types[str(node.get("var", var))] = "int"
        self.emit_block(self.node_body(node, "body"))
        self.indent -= 1
        self.emit_line("}")

    def emit_for_each(self, node: dict[str, Any]) -> None:
        var = self.rust_name(node.get("var", "item"))
        coll = self.expr(node.get("in", node.get("collection", {"op": "list", "items": []})))
        self.emit_line(f"for {var} in {coll} {{")
        self.indent += 1
        self.var_types[str(node.get("var", var))] = "str"
        self.emit_block(self.node_body(node, "body"))
        self.indent -= 1
        self.emit_line("}")

    def expr(self, value: Any) -> str:
        if not isinstance(value, dict):
            if value is None:
                return "String::new()"
            if isinstance(value, bool):
                return "true" if value else "false"
            if isinstance(value, int) or isinstance(value, float):
                return repr(value)
            if isinstance(value, list):
                return "vec![" + ", ".join(self.expr({"op": "literal", "value": x}) for x in value) + "]"
            return f"String::from({self.rust_string(value)})"
        op = str(value.get("op", "")).lower()
        if op == "literal":
            v = value.get("value")
            typ = canonical_type_name(value.get("type")) or self.infer_type(value)
            if v is None:
                return self.default_expr_for_type(typ)
            if typ == "bool" or isinstance(v, bool):
                return "true" if bool(v) else "false"
            if typ in {"int", "float"} or isinstance(v, (int, float)):
                return repr(v)
            if typ == "list" or isinstance(v, list):
                return "vec![" + ", ".join(self.expr({"op": "literal", "value": x, "type": "str"}) for x in (v or [])) + "]"
            return f"String::from({self.rust_string(v)})"
        if op == "nil":
            return "String::new()"
        if op == "var":
            return self.rust_name(value.get("name", "value"))
        if op == "cast":
            inner = self.expr(value.get("expr", value.get("value")))
            to = canonical_type_name(value.get("to"))
            if to == "str":
                return f"({inner}).to_string()"
            if to == "int":
                return f"({inner}).to_string().parse::<i64>().unwrap_or(0)"
            if to == "float":
                return f"({inner}).to_string().parse::<f64>().unwrap_or(0.0)"
            if to == "bool":
                return f"!({inner}).to_string().is_empty()"
            return inner
        if op in self.BINOPS:
            left = self.expr(value.get("left"))
            right = self.expr(value.get("right"))
            return f"({left} {self.BINOPS[op]} {right})"
        if op == "not":
            return f"!({self.expr(value.get('expr', value.get('value')) )})"
        if op == "concat":
            parts = value.get("args", value.get("parts"))
            if not isinstance(parts, list):
                parts = [value.get("left"), value.get("right")]
            fmt = "{}" * len([p for p in parts if p is not None])
            args = ", ".join(self.expr(p) for p in parts if p is not None)
            return f"format!({self.rust_string(fmt)}{', ' if args else ''}{args})"
        if op == "format":
            template = str(value.get("template", ""))
            args_obj = value.get("args") if isinstance(value.get("args"), dict) else {}
            ordered: list[str] = []
            def repl(match: re.Match[str]) -> str:
                key = match.group(1)
                if key in args_obj:
                    ordered.append(self.expr(args_obj[key]))
                    return "{}"
                return match.group(0).replace("{", "{{").replace("}", "}}")
            rendered_template = re.sub(r"\{([A-Za-z_][A-Za-z0-9_]*)\}", repl, template)
            rendered_template = rendered_template.replace("\n", "\\n")
            return f"format!({self.rust_string(rendered_template)}{', ' if ordered else ''}{', '.join(ordered)})"
        if op == "call":
            name = self.rust_func_name(value.get("routine", value.get("name", "call")))
            args = ", ".join(self.expr(x) for x in (value.get("args") or []))
            return f"{name}({args})"
        if op == "len":
            inner = self.expr(value.get("expr", value.get("value")))
            return f"({inner}).len() as i64"
        if op == "in":
            item = self.expr(value.get("item", value.get("left")))
            coll = self.expr(value.get("collection", value.get("right")))
            return f"({coll}).contains(&{item})"
        if op == "index":
            coll = self.expr(value.get("collection", value.get("obj")))
            idx = self.expr(value.get("key", value.get("index")))
            return f"({coll})[{idx} as usize].clone()"
        if op == "ternary":
            cond = self.expr(value.get("cond"))
            yes = self.expr(value.get("then", value.get("if_true")))
            no = self.expr(value.get("else", value.get("if_false")))
            return f"if {cond} {{ {yes} }} else {{ {no} }}"
        if op in {"list", "tuple", "set"}:
            items = value.get("items", value.get("values", value.get("args", [])))
            if not isinstance(items, list):
                items = []
            return "vec![" + ", ".join(self.expr(x) for x in items) + "]"
        if op == "impl_use":
            name = str(value.get("name", ""))
            self.diagnostics.unresolved_impls.append(name)
            return f"/* unresolved impl_use {self.safe_comment(name)} */ {self.default_expr_for_type(value.get('type'))}"
        if op in {"method", "new", "attribute"}:
            self.diagnostics.warn(f"Rust scaffold preserved object expression without native semantics: {op}")
            return self.default_expr_for_type(value.get("type"))
        self.diagnostics.warn(f"unsupported Rust expression op emitted as default: {op}")
        return self.default_expr_for_type(value.get("type"))


class OORexxBackend(UnsupportedBackend):
    language = "oorexx"
    file_extension = ".cls"


class ClassicRexxBackend(Backend):
    """Conservative Plan42 -> Classic Rexx backend for Regina.

    This target deliberately sticks to portable classic Rexx constructs: SAY,
    PARSE ARG, PROCEDURE, DO/END, LEAVE, ITERATE, RETURN, WORDS/WORD, and simple
    expression syntax.  It is intended as the first Regina-friendly backend, not
    an ooRexx object emitter.
    """

    language = "regina"
    file_extension = ".rexx"

    BINOPS = {
        "add": "+", "sub": "-", "mul": "*", "div": "/", "mod": "//",
        "eq": "=", "neq": "\\=", "lt": "<", "lte": "<=", "gt": ">", "gte": ">=",
        # dev9: Rexx ** is power; % is integer division (truncates toward
        # zero, Python // floors: they differ for negative operands, recorded
        # in the node specification); strict comparison stands for identity
        "pow": "**", "floordiv": "%", "is": "==", "is_not": "\\==",
    }

    # dev28: Python's comparison on Rexx.  Rexx = and < compare as numbers
    # when both sides are numbers, and otherwise pad the shorter text with
    # blanks: " a" = "a" and "1.0" = "1" are true in Rexx, false in Python.
    # Text compares strictly (==, <<): Python compares text by code point,
    # and the byte order of UTF-8 is code point order.
    STRICT_CMP = {"eq": "==", "neq": "\\==", "lt": "<<", "lte": "<<=", "gt": ">>", "gte": ">>="}

    @staticmethod
    def literal_kind(node: Any) -> str:
        if isinstance(node, dict) and node.get("op") == "literal":
            v = node.get("value")
            if isinstance(v, bool):
                return "other"
            if isinstance(v, (int, float)):
                return "number"
            if isinstance(v, str):
                return "text"
        return "other"

    def compare(self, op: str, left: Any, right: Any) -> str:
        """dev28: a text literal on either side: strict.  A number literal:
        Rexx's numeric comparison, as before.  Otherwise p42_cmp decides at
        run time (numbers by value, other text strictly)."""
        l, r = self.expr(left), self.expr(right)
        kinds = {self.literal_kind(left), self.literal_kind(right)}
        nil = any(isinstance(x, dict) and x.get("op") == "nil" for x in (left, right))
        if nil and op in {"eq", "neq"}:
            return f"({l} {'==' if op == 'eq' else chr(92) + '=='} {r})"      # dev29: identity with nil
        if "text" in kinds:
            return f"({l} {self.STRICT_CMP[op]} {r})"
        if "number" in kinds:
            return f"({l} {self.BINOPS[op]} {r})"
        return f"p42_cmp({l}, '{op}', {r})"

    def __init__(self, program: Plan42Program, *, include_runtime: str = "auto") -> None:
        super().__init__(program, include_runtime=include_runtime)
        self.loop_counter = 0
        self.label_counter = 0
        self.lambda_counter = 0
        self.impl_helper_names: dict[str, str] = {}

    def compile(self) -> str:
        self.program.validate()
        self.lines = []
        self._emit_header()
        self._emit_embedded_spec_comments()
        self._emit_top_level()
        self._emit_impl_helpers()
        self._emit_routines()
        return "\n".join(self.lines).rstrip() + "\n"

    def _emit_header(self) -> None:
        module = str(self.program.spec.get("module", "Plan42Module"))
        self.emit_line("/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */")
        self.emit_line(f"/* Module: {module} */")
        desc = str(self.program.spec.get("description", "")).strip()
        if desc:
            for line in desc.splitlines():
                self.emit_line("/* " + line.replace("*/", "* /") + " */")
        self.emit_line("signal on syntax name p42_syntax")
        # dev19: whole numbers are exact to 30 digits (the default of 9
        # silently rounded 4294967295 + 1 to 4.29496730E+9)
        self.emit_line("numeric digits 30")
        self.emit_line()

    def _emit_embedded_spec_comments(self) -> None:
        try:
            import base64, gzip
            payload = json.dumps(self.program.spec, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
            encoded = base64.b64encode(gzip.compress(payload, mtime=0)).decode("ascii")
            self.emit_line("/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN")
            for i in range(0, len(encoded), 76):
                self.emit_line("   " + encoded[i:i+76])
            self.emit_line("   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */")
            self.emit_line()
        except Exception as exc:
            self.diagnostics.warn(f"failed to embed Plan42 spec in Rexx output: {exc}")

    def _emit_top_level(self) -> None:
        main_node = None
        emitted_top = False
        for node in self.program.nodes:
            op = str(node.get("op", "")).lower()
            if op in {"impl", "routine", "class", "method"}:
                if op == "routine" and node is self.entry_node():      # dev23 (1.8)
                    main_node = node
                continue
            self.emit_node(node)
            emitted_top = True
        if main_node is not None:
            params = [self.rexx_name(p) for p in (main_node.get("params") or [])]
            if params:
                self.emit_line("parse arg " + " ".join("__p42_arg_" + str(i+1) for i in range(len(params))))
                args = ", ".join("__p42_arg_" + str(i+1) for i in range(len(params)))
                self.emit_line(f"call {self.rexx_name('main')} {args}")
            else:
                self.emit_line(f"call {self.rexx_name('main')}")
            emitted_top = True
        if emitted_top:
            self.emit_line("exit 0")
            self.emit_line()
        self.emit_line("p42_syntax:")
        self.indent += 1
        self.emit_line("say 'Plan42 Regina runtime error:' rc 'at line' sigl")
        self.emit_line("exit rc")
        self.indent -= 1
        self.emit_line()
        self._emit_runtime_helpers()

    def _next_label(self, prefix: str) -> str:
        self.label_counter += 1
        return self.rexx_name(prefix + '_' + str(self.label_counter))

    def _block_ends_with_return(self, nodes: list[dict[str, Any]]) -> bool:
        if not nodes:
            return False
        last = nodes[-1]
        if not isinstance(last, dict):
            return False
        op = str(last.get("op", "")).lower()
        if op == "return":
            return True
        # Conservative: only avoid fallback for an if when both branches end in RETURN.
        if op == "if":
            then_nodes = node_list(last.get("then")) or node_list(last.get("body"))
            else_nodes = node_list(last.get("else")) or node_list(last.get("else_body"))
            return self._block_ends_with_return(then_nodes) and self._block_ends_with_return(else_nodes)
        return False

    def _emit_runtime_helpers(self) -> None:
        # dev10: Python truthiness, +, // and %, text index and slice
        self.emit_line("p42_truthy:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line('parse arg v')
        self.emit_line("if v == '' then return 0")
        self.emit_line("if datatype(v, 'N') then return v \\= 0")
        self.emit_line("if v == 'False' | v == 'None' then return 0")
        self.emit_line('return 1')
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_add:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line('parse arg a, b')
        self.emit_line("if datatype(a, 'N') & datatype(b, 'N') then return a + b")
        self.emit_line('return a || b')
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_floordiv:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line('parse arg a, b')
        self.emit_line("if b = 0 then call p42_raise 'ZeroDivisionError', 'integer division or modulo by zero'")
        self.emit_line('q = a % b')
        self.emit_line('if a // b \\= 0 & ((a < 0) \\= (b < 0)) then q = q - 1')
        self.emit_line('return q')
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_mod:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line('parse arg a, b')
        self.emit_line("if b = 0 then call p42_raise 'ZeroDivisionError', 'integer division or modulo by zero'")
        self.emit_line('r = a // b')
        self.emit_line('if r \\= 0 & ((r < 0) \\= (b < 0)) then r = r + b')
        self.emit_line('return r')
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_char:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line('parse arg s, i')
        self.emit_line('n = length(s)')
        self.emit_line('if i < 0 then i = n + i')
        self.emit_line("if i < 0 | i >= n then call p42_raise 'IndexError', 'string index out of range'")
        self.emit_line('return substr(s, i + 1, 1)')
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_strslice:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line('parse arg s, lo, hi')
        self.emit_line('n = length(s)')
        self.emit_line("if lo == '' then lo = 0")
        self.emit_line("if hi == '' then hi = n")
        self.emit_line('if lo < 0 then lo = max(n + lo, 0)')
        self.emit_line('if hi < 0 then hi = n + hi')
        self.emit_line('hi = min(hi, n)')
        self.emit_line("if hi <= lo then return ''")
        self.emit_line('return substr(s, lo + 1, hi - lo)')
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_unresolved_impl:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg name")
        self.emit_line("say 'Plan42 unresolved Regina implementation:' name")
        self.emit_line("exit 99")
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_raise:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg typ, msg")
        self.emit_line("say 'Plan42 Regina raised:' typ msg")
        self.emit_line("exit 98")
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_len:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg obj")
        self.emit_line("return length(obj)")
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_number:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg x")
        self.emit_line("if \\datatype(x, 'N') then call p42_raise 'ValueError', 'not a number:' x")
        self.emit_line("return x")
        self.indent -= 1
        self.emit_line()
        # dev28: Python's comparison (numbers by value, text strictly)
        for line in [
            "p42_cmp:",
            "    procedure",
            "    parse arg a, op, b",
            "    if datatype(a, 'N') & datatype(b, 'N') then select",
            "        when op = 'eq' then return a = b",
            "        when op = 'neq' then return a \\= b",
            "        when op = 'lt' then return a < b",
            "        when op = 'lte' then return a <= b",
            "        when op = 'gt' then return a > b",
            "        otherwise return a >= b",
            "    end",
            "    select",
            "        when op = 'eq' then return a == b",
            "        when op = 'neq' then return a \\== b",
            "        when op = 'lt' then return a << b",
            "        when op = 'lte' then return a <<= b",
            "        when op = 'gt' then return a >> b",
            "        otherwise return a >>= b",
            "    end",
        ]:
            self.emit_line(line)
        self.emit_line()
        self.emit_line("p42_index:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg obj, idx")
        self.emit_line("if datatype(idx, 'W') then return word(obj, idx + 1)")
        self.emit_line("do __i = 1 to words(obj)")
        self.indent += 1
        self.emit_line("__pair = word(obj, __i)")
        self.emit_line("parse var __pair __k '=' __v")
        self.emit_line("if __k = idx then return __v")
        self.indent -= 1
        self.emit_line("end")
        self.emit_line("return ''")
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_in:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg item, coll")
        self.emit_line("if wordpos(item, coll) > 0 then return 1")
        self.emit_line("do __i = 1 to words(coll)")
        self.indent += 1
        self.emit_line("__pair = word(coll, __i)")
        self.emit_line("parse var __pair __k '=' __v")
        self.emit_line("if __k = item then return 1")
        self.indent -= 1
        self.emit_line("end")
        self.emit_line("return 0")
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_slice:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg obj, first, last")
        self.emit_line("first = first + 1")
        self.emit_line("if last = '' then last = words(obj)")
        self.emit_line("count = last - first + 1")
        self.emit_line("if count < 0 then count = 0")
        self.emit_line("return subword(obj, first, count)")
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_ternary:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg cond, thenv, elsev")
        self.emit_line("if cond then return thenv")
        self.emit_line("return elsev")
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_format:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg template, pairs")
        self.emit_line("out = template")
        self.emit_line("do __i = 1 to words(pairs)")
        self.indent += 1
        self.emit_line("__pair = word(pairs, __i)")
        self.emit_line("parse var __pair __k '=' __v")
        self.emit_line("out = changestr('{' || __k || '}', out, __v)")
        self.indent -= 1
        self.emit_line("end")
        self.emit_line("return out")
        self.indent -= 1
        self.emit_line()
        self.emit_line("p42_method:")
        self.indent += 1
        self.emit_line("procedure")
        self.emit_line("parse arg obj, method, a1, a2")
        self.emit_line("select")
        self.indent += 1
        self.emit_line("when method = 'get' then return p42_index(obj, a1)")
        self.emit_line("when method = 'strip' then return strip(obj)")
        self.emit_line("when method = 'upper' then return translate(obj)")
        self.emit_line("when method = 'lower' then return translate(obj, 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')")
        self.emit_line("when method = 'words' then return words(obj)")
        self.emit_line("when method = 'word' then return word(obj, a1)")
        self.emit_line("otherwise do")
        self.indent += 1
        self.emit_line("say 'Plan42 unresolved Regina method:' method")
        self.emit_line("exit 97")
        self.indent -= 1
        self.emit_line("end")
        self.indent -= 1
        self.emit_line("end")
        self.indent -= 1
        self.emit_line()
        for line in v14.rexx_int_helpers(self.program.spec, oorexx=False):   # dev19
            self.emit_line(line)

    def _emit_impl_helpers(self) -> None:
        for name in sorted(self.program.impls):
            impl_def = self.program.impls[name]
            helper = self.impl_helper_name(name)
            self.impl_helper_names[name] = helper
            impl = impl_def.implementation_for("regina")
            self.emit_line(f"{helper}:")
            self.indent += 1
            self.emit_line(self.procedure_line())
            if impl_def.params:
                self.emit_line("parse arg " + ", ".join(self.rexx_name(p) for p in impl_def.params))
            if impl_def.abstract:
                self.emit_line("/* " + impl_def.abstract.replace("*/", "* /") + " */")
            if impl is None:
                self.emit_line("return p42_unresolved_impl(" + self._quote_text(name) + ")")
                self.diagnostics.unresolved_impls.append(name)
            else:
                self._emit_impl_body(impl_def, impl)
            self.indent -= 1
            self.emit_line()
            self.diagnostics.emitted_impl_helpers += 1

    def _emit_impl_body(self, impl_def: ImplDefinition, impl: dict[str, Any]) -> None:
        impl_type = str(impl.get("type", "inline")).lower()
        if impl_type in {"inline", "library", "command"}:
            body = impl.get("body")
            inline = impl.get("inline")
            if isinstance(body, list):
                body_nodes = node_list(body)
                self.emit_block(body_nodes)
                if not self._block_ends_with_return(body_nodes):
                    self.emit_line("return ''")
                return
            if isinstance(inline, str) and inline.strip():
                for line in inline.strip("\n").splitlines():
                    self.emit_line(line.rstrip())
                if not inline.strip().lower().startswith("return") and "\nreturn" not in inline.lower():
                    self.emit_line("return ''")
                return
        self.emit_line("return ''")

    def _emit_routines(self) -> None:
        for node in self.program.nodes:
            if str(node.get("op", "")).lower() == "routine":
                self.emit_routine(node)
                self.emit_line()

    # ---------------------------------------------------------------- dev10
    # Python evaluates `and`, `or` and `x if c else y` lazily; Rexx `&`, `|`
    # and p42_ternary evaluate every operand.  A right operand (or an arm)
    # that can have an effect or fail -- a call, an index, a cast -- is
    # therefore evaluated in statements before the node that holds it, with
    # Python's order and short-circuit; the node then reads a temporary.
    SAFE_OPS = {"literal", "var", "nil", "eq", "neq", "lt", "lte", "gt", "gte",
                "not", "is", "is_not", "add", "sub", "mul", "concat", "format", "len",
                "and", "or", "in", "list", "tuple", "set", "p42_raw"}
    BODY_KEYS = {"body", "then", "else", "else_body", "elif", "catches", "finally",
                 "finally_body", "arms", "cases", "default", "methods", "nodes"}

    def _unsafe(self, value: Any) -> bool:
        for _p, n in _walk_plan42(value):
            if str(n.get("op", "")).lower() not in self.SAFE_OPS:
                return True
        return False

    def _lazy_needed(self, value: Any) -> bool:
        for _p, n in _walk_plan42(value):
            op = str(n.get("op", "")).lower()
            if op in {"and", "or"} and self._unsafe(n.get("right")):
                return True
            if op == "ternary":
                return True
        return False

    def _new_hoist(self) -> str:
        self.hoist_counter = getattr(self, "hoist_counter", 0) + 1
        return f"__p42_h{self.hoist_counter}"

    def _raw(self, text: str) -> dict[str, Any]:
        return {"op": "p42_raw", "text": text}

    def _hoist_expr(self, value: Any) -> Any:
        """Return value with every lazy operator replaced by a temporary,
        emitting the statements that compute it."""
        if isinstance(value, list):
            return [self._hoist_expr(v) for v in value]
        if not isinstance(value, dict) or not self._lazy_needed(value):
            return value
        op = str(value.get("op", "")).lower()
        if op in {"and", "or"} and self._unsafe(value.get("right")):
            t = self._new_hoist()
            left = self._hoist_expr(value.get("left"))
            self.emit_line(f"{t} = {self.expr(left)}")
            test = f"p42_truthy({t})" if op == "and" else f"\\p42_truthy({t})"
            self.emit_line(f"if {test} then do")
            self.indent += 1
            right = self._hoist_expr(value.get("right"))
            self.emit_line(f"{t} = {self.expr(right)}")
            self.indent -= 1
            self.emit_line("end")
            return {"op": "var", "name": t}
        if op == "ternary":
            t = self._new_hoist()
            cond = self._hoist_expr(value.get("cond"))
            self.emit_line(f"if p42_truthy({self.expr(cond)}) then do")
            self.indent += 1
            then_v = self._hoist_expr(value.get("then", value.get("true")))
            self.emit_line(f"{t} = {self.expr(then_v)}")
            self.indent -= 1
            self.emit_line("end")
            self.emit_line("else do")
            self.indent += 1
            else_v = self._hoist_expr(value.get("else", value.get("false")))
            self.emit_line(f"{t} = {self.expr(else_v)}")
            self.indent -= 1
            self.emit_line("end")
            return {"op": "var", "name": t}
        out = dict(value)
        for k, v in value.items():
            if isinstance(v, (dict, list)):
                out[k] = self._hoist_expr(v)
        return out

    BOOL_RESULT_OPS = {"eq", "neq", "lt", "lte", "gt", "gte", "not", "and", "or", "in", "is", "is_not"}

    def _cond(self, value: Any) -> Any:
        """A condition as Rexx needs it: 0/1.  Python truthiness for any
        other value goes through p42_truthy."""
        if isinstance(value, dict) and str(value.get("op", "")).lower() in self.BOOL_RESULT_OPS:
            return value
        if isinstance(value, dict) and str(value.get("op", "")).lower() == "literal" and isinstance(value.get("value"), bool):
            return value
        return self._raw("p42_truthy(" + self.expr(value) + ")")

    def _prepare(self, node: dict[str, Any]) -> Optional[dict[str, Any]]:
        """Hoist the lazy parts of one statement.  Returns the node to emit
        (the same object when nothing changed), or None when the statement
        was emitted here."""
        op = str(node.get("op", "")).lower()
        if op in {"while", "until", "do_while"}:
            cond = node.get("cond")
            if not self._lazy_needed(cond):
                return node
            first = ""
            if op == "do_while":
                # dev20: the test is skipped on the first pass only; ITERATE
                # in the body comes back to the test
                self.loop_counter = getattr(self, "loop_counter", 0) + 1
                first = f"p42_first_{self.loop_counter}"
                self.emit_line(f"{first} = 1")
            self.emit_line("do forever")
            self.indent += 1
            if op == "while":
                c = self._hoist_expr(cond)
                self.emit_line(f"if \\({self.expr(self._cond(c))}) then leave")
                self.emit_block(node_list(node.get("body")))
            elif op == "until":
                # dev20: UNTIL tests before the body (it tested after)
                c = self._hoist_expr(cond)
                self.emit_line(f"if {self.expr(self._cond(c))} then leave")
                self.emit_block(node_list(node.get("body")))
            else:
                self.emit_line(f"if \\{first} then do")
                self.indent += 1
                c = self._hoist_expr(cond)
                self.emit_line(f"if \\({self.expr(self._cond(c))}) then leave")
                self.indent -= 1
                self.emit_line("end")
                self.emit_line(f"{first} = 0")
                self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("end")
            return None
        if op == "if":
            elifs = node.get("elif") if isinstance(node.get("elif"), list) else []
            changed = False
            new = node
            if any(self._lazy_needed(a.get("cond")) for a in elifs if isinstance(a, dict)):
                # an elif condition is evaluated only when the ones before
                # it failed: nest it under the else
                first, rest = elifs[0], elifs[1:]
                else_body = node_list(node.get("else")) or node_list(node.get("else_body"))
                new = dict(node)
                new["elif"] = []
                new.pop("else_body", None)
                new["else"] = [{"op": "if", "cond": first.get("cond"), "then": first.get("body"),
                                "elif": rest, "else": else_body}]
                changed = True
            if self._lazy_needed(new.get("cond")):
                if not changed:
                    new = dict(node)
                new["cond"] = self._hoist_expr(new.get("cond"))
            return new
        lazy_keys = [k for k, v in node.items() if k not in self.BODY_KEYS and isinstance(v, (dict, list)) and self._lazy_needed(v)]
        if not lazy_keys:
            return node
        new = dict(node)
        for k in lazy_keys:
            new[k] = self._hoist_expr(node[k])
        return new

    def emit_node(self, node: dict[str, Any]) -> None:
        if v14.annotation_only(node):        # dev22 (1.7): x: T binds nothing
            return
        prepared = self._prepare(node)
        if prepared is None:
            self.diagnostics.emitted_nodes += 1
            return
        self._emit_node_core(prepared)

    def _emit_node_core(self, node: dict[str, Any]) -> None:
        op = str(node.get("op", "")).lower()
        if v14.rexx_do_while(self, node):       # dev20: DO_WHILE (1.5)
            self.diagnostics.emitted_nodes += 1
            return
        if v14.rexx_block(self, node, oorexx=False):   # dev21: BLOCK and LEAVE (1.6)
            self.diagnostics.emitted_nodes += 1
            return
        self.diagnostics.emitted_nodes += 1
        if op == "const":
            self.emit_line(f"{self.var_target(node.get('name'))} = {self.rexx_literal(node.get('value'))}")      # dev24: var_target
        elif op == "declare":
            name = self.var_target(node.get("name", "p42_value"))
            value_node = node.get("value", node.get("expr"))
            rendered = self.default_for_type(node.get("type")) if value_node is None else self.expr(value_node)
            self.emit_line(f"{name} = {rendered}")
        elif op == "assign":
            target_node = node.get("target", node.get("name", "p42_value"))
            value_text = self.expr(node.get('expr', node.get('value')))
            if isinstance(target_node, dict):
                self.emit_structured_assign(target_node, value_text)
            else:
                target = self.var_target(target_node)
                self.emit_line(f"{target} = {value_text}")
        elif op == "routine":
            self.emit_routine(node)
        elif op == "return":
            val = node.get("expr", node.get("value"))
            self.emit_line("return" if val is None else "return " + self.expr(val))
        elif op == "output":
            text = self.expr(node.get("expr", node.get("value")))
            if node.get("stream", "stdout") == "stderr":
                # dev25 (1.9): Regina and ooRexx name standard error differently
                self.emit_line("call p42_unresolved_impl 'output to standard error'")
                self.diagnostics.unresolved_impls.append("v19:output to stderr")
            elif node.get("newline", True) is False:
                self.emit_line("call charout , " + text)          # dev25 (1.9)
            else:
                self.emit_line("say " + text)
        elif op == "exit":
            # dev25 (1.9): EXIT in an internal routine ends the program
            code = node.get("code")
            self.emit_line("exit" + ("" if code is None else " " + self.expr(code)))
        elif op == "if":
            self.emit_if(node)
        elif op == "while":
            self.emit_line("do while " + self.expr(self._cond(node.get("cond"))))
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("end")
        elif op == "until":
            # dev20: UNTIL tests before the body, as python3, C and Bash
            # lower it ("while not cond").  DO UNTIL tested after the body,
            # so the Rexx targets ran the body once more than the others
            # when the condition was true on entry.  DO_WHILE (1.5) is the
            # loop that tests after the body.
            _stop = node.get("cond")
            self.emit_line("do while " + self.expr(self._cond({"op": "not", "value": _stop, "expr": _stop})))
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("end")
        elif op == "for_each":
            self.loop_counter += 1
            var = self.rexx_name(node.get("var", node.get("item", "item")))
            seq = "__p42_words_" + str(self.loop_counter)
            idx = "__p42_i_" + str(self.loop_counter)
            self.emit_line(f"{seq} = {self.expr(node.get('iter_expr', node.get('in', {'op':'literal','value':[]})))}")
            self.emit_line(f"do {idx} = 1 to words({seq})")
            self.indent += 1
            self.emit_line(f"{var} = word({seq}, {idx})")
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("end")
        elif op == "for_range":
            var = self.rexx_name(node.get("var", "i"))
            start = self.expr(node.get("from", {"op":"literal","value":0}))
            stop = self.expr(node.get("to", node.get("stop", {"op":"literal","value":0})))
            step_node = node.get("step")
            step = self.expr(step_node if step_node is not None else {"op": "literal", "value": 1})
            self.emit_line(f"do {var} = {start} to ({stop}) - 1 by {step}")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("end")
        elif op == "try":
            self.emit_try(node)
        elif op == "raise":
            typ = self.expr(node.get("type", {"op":"literal","value":"Error"}))
            msg = self.expr(node.get("message", {"op":"literal","value":""}))
            self.emit_line(f"call p42_raise {typ}, {msg}")
        elif op == "match":
            self.emit_match(node)
        elif op == "struct":
            self.emit_line("/* Plan42 struct/record declaration: " + self.rexx_name(node.get("name", "Record")) + " */")
        elif op == "break":
            self.emit_line("leave")
        elif op == "continue":
            self.emit_line("iterate")
        elif op == "impl_use":
            call = self.impl_call_expr(node)
            result = node.get("result")
            if result:
                self.emit_line(f"{self.rexx_name(result)} = {call}")
            elif call.endswith(")") and "(" in call:
                # dev24: CALL takes its arguments without parentheses; "call
                # name()" is a syntax error, so a refused raw part stopped Rexx
                # with Error 35.1 instead of reaching its loud refusal
                name, _, rest = call.partition("(")
                self.emit_line(f"call {name} {rest[:-1]}".rstrip())
            else:
                self.emit_line(f"call {call}")
        elif op == "module":
            self.emit_block(node_list(node.get("body")))
        elif op in {"pass", "noop"}:
            self.emit_line("nop")
        elif op == "assert":
            # dev9: listed native but had no emitter (a Python assert was skipped)
            cond = self.expr(node.get("cond", node.get("expr")))
            msg = node.get("message")
            msg_text = self.expr(msg) if msg is not None else self._quote_text("assertion failed")
            self.emit_line(f"if \\({cond}) then call p42_raise 'AssertionError', {msg_text}")
        elif op == "delete":
            target = node.get("target", node.get("name"))
            if isinstance(target, str) and re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", target):
                self.emit_line(f"drop {self.rexx_name(target)}")
            else:
                self.emit_line("call p42_unresolved_impl 'delete of a structured target'")
                self.diagnostics.unresolved_impls.append("delete")
        elif op == "call":
            # dev38: a call that stands as a statement, as {"op":"expr"} holding
            # it does. CALL runs it once and needs no result from it.
            self._emit_node_core({"op": "expr", "expr": node})
        elif op == "expr":
            # dev9: an expression evaluated for its effect (it was a silent no-op)
            inner = node.get("expr", node.get("value"))
            inner_op = str(inner.get("op", "")).lower() if isinstance(inner, dict) else ""
            if inner_op == "call" and str(inner.get("routine", inner.get("name", ""))) == "print" \
                    and "print" not in self.program.routines and not inner.get("kwargs"):
                # dev10: Python print(a, b, ...) -- the texts joined by one space
                pieces = [self.text_piece(a) for a in (inner.get("args") or [])]
                self.emit_line("say " + (" ' ' || ".join(p + " ||" for p in pieces)[:-3] if pieces else "''"))
                return
            text = self.expr(inner)
            if inner_op == "method" and "~" in text:
                self.emit_line(text)                       # message instruction
            elif inner_op == "call" and text.endswith(")") and "(" in text:
                name, _, rest = text.partition("(")
                self.emit_line(f"call {name} {rest[:-1]}".rstrip())
            else:
                self.emit_line(f"__p42_discard = {text}")
        else:
            # dev9: never a comment that looks generated -- fail at run time
            self.emit_line(f"call p42_unresolved_impl 'unsupported Plan42 op: {op}'")
            self.diagnostics.unresolved_impls.append(f"op:{op}")
            self.diagnostics.warn(f"Rexx target has no form for op {op}; emitted a loud unresolved call")

    def emit_block(self, nodes: list[dict[str, Any]]) -> None:
        if not nodes:
            self.emit_line("nop")
            return
        before = len(self.lines)
        for node in nodes:
            self.emit_node(node)
        if len(self.lines) == before:
            self.emit_line("nop")

    def static_kind(self, value: Any) -> Optional[str]:
        """dev10: 'num', 'text', 'list' or None (decided at run time)."""
        if isinstance(value, str):
            return getattr(self, "var_kinds", {}).get(value)
        if not isinstance(value, dict):
            if isinstance(value, bool):
                return None
            if isinstance(value, (int, float)):
                return "num"
            return "text" if isinstance(value, str) else None
        op = str(value.get("op", "")).lower()
        if op == "literal":
            v = value.get("value")
            if isinstance(v, bool):
                return None
            if isinstance(v, (int, float)):
                return "num"
            if isinstance(v, str):
                return "text"
            if isinstance(v, list):
                return "list"
            return None
        if op == "var":
            return getattr(self, "var_kinds", {}).get(str(value.get("name")))
        if op in {"sub", "mul", "div", "pow", "mod", "floordiv", "len"}:
            return "num"
        if op in {"concat", "format"}:
            return "text"
        if op == "cast":
            to = canonical_type_name(value.get("to"))
            return "text" if to == "str" else ("num" if to in {"int", "float"} else None)
        if op in {"index", "slice"}:
            return "text" if self.static_kind(value.get("collection", value.get("obj"))) == "text" else None
        if op in {"list", "tuple", "set"}:
            return "list"
        if op == "add":
            kinds = {self.static_kind(value.get("left")), self.static_kind(value.get("right"))}
            if "text" in kinds:
                return "text"
            if kinds == {"num"}:
                return "num"
        return None

    def _infer_var_kinds(self, body: Any, params: list[str]) -> dict[str, str]:
        """A variable has a kind when every assignment in the routine gives
        it that kind (parameters are unknown)."""
        kinds: dict[str, Optional[str]] = {p: None for p in params}
        self.var_kinds = {}
        for _round in range(3):
            for _p, n in _walk_plan42(body):
                op = str(n.get("op", "")).lower()
                if op not in {"declare", "assign"}:
                    continue
                t = n.get("target", n.get("name"))
                if not isinstance(t, str):
                    continue
                k = self.static_kind(n.get("value", n.get("expr")))
                if t in kinds and kinds[t] != k:
                    kinds[t] = None
                elif t not in kinds:
                    kinds[t] = k
            for _p, n in _walk_plan42(body):
                if str(n.get("op", "")).lower() in {"for_each", "for_range"}:
                    v = n.get("var", n.get("item"))
                    if isinstance(v, str):
                        kinds[v] = "num" if str(n.get("op")).lower() == "for_range" else None
            self.var_kinds = {k: v for k, v in kinds.items() if v}
        return self.var_kinds

    def emit_routine(self, node: dict[str, Any]) -> None:
        self._infer_var_kinds(node_list(node.get("body")), [p if isinstance(p, str) else str(p) for p in (node.get("params") or [])])
        name = self.rexx_name(node.get("name", "routine"))
        self.emit_line(f"{name}:")
        self.indent += 1
        self.emit_line(self.procedure_line())
        raw_params = list(node.get("params") or [])
        params = [self.rexx_name(p) for p in raw_params]
        if params:
            self.emit_line("parse arg " + ", ".join(params))
        defaults = node.get("param_defaults") if isinstance(node.get("param_defaults"), dict) else {}
        for i, p in enumerate(raw_params):
            if p in defaults:
                self.emit_line(f"if arg({i + 1}, 'O') then {self.rexx_name(p)} = {self.expr(defaults[p])}")
        purpose = str(node.get("business_purpose", "")).strip()
        if purpose:
            self.emit_line("/* " + purpose.replace("*/", "* /") + " */")
        # dev21: a routine this target cannot carry refuses when called
        # (dev20 reported a variadic routine in --compatibility only)
        why = v14.routine_refusal(node, "classicrexx")
        if why:
            self.emit_line("call p42_unresolved_impl " + self._quote_text(why))
            self.diagnostics.unresolved_impls.append("v16:" + why)
        body_nodes = node_list(node.get("body"))
        self.emit_block(body_nodes)
        if not self._block_ends_with_return(body_nodes):
            self.emit_line("return ''")
        self.indent -= 1

    def emit_try(self, node: dict[str, Any]) -> None:
        if not hasattr(self, "_p42_try_refusals"):
            self._p42_try_refusals = rexx_try_refusals(self.program.spec)
        why = self._p42_try_refusals.get(id(node))
        if why:
            self.diagnostics.unresolved_impls.append("try: " + why)
            self.emit_line("call p42_unresolved_impl " + self._quote_text("try: " + why))
            return
        catch_label = self._next_label("p42_try_catch")
        finally_label = self._next_label("p42_try_finally")
        end_label = self._next_label("p42_try_end")
        catches = node.get("catches") if isinstance(node.get("catches"), list) else []
        finally_body = node_list(node.get("finally"))
        self.emit_line("signal on syntax name " + catch_label)
        self.emit_block(node_list(node.get("body")))
        self.emit_line("signal off syntax")
        if finally_body:
            self.emit_line("signal " + finally_label)
        else:
            self.emit_line("signal " + end_label)
        self.emit_line(catch_label + ":")
        self.indent += 1
        self.emit_line("signal off syntax")
        if catches:
            catch = catches[0]
            var = self.rexx_name(catch.get("var", "p42_exception"))
            self.emit_line(var + " = condition('O')")
            self.emit_block(node_list(catch.get("body")))
        else:
            # dev9: Python runs FINALLY before an uncaught condition leaves
            if finally_body:
                self.emit_block(finally_body)
            self.emit_line("say 'Plan42 uncaught condition:' condition('C') condition('D')")
            self.emit_line("exit 96")
        if finally_body:
            self.emit_line("signal " + finally_label)
        else:
            self.emit_line("signal " + end_label)
        self.indent -= 1
        if finally_body:
            self.emit_line(finally_label + ":")
            self.indent += 1
            self.emit_block(finally_body)
            self.emit_line("signal " + end_label)
            self.indent -= 1
        self.emit_line(end_label + ":")
        self.indent += 1
        self.emit_line("nop")
        self.indent -= 1

    def emit_match(self, node: dict[str, Any]) -> None:
        expr = self.expr(node.get("expr"))
        self.emit_line("select")
        self.indent += 1
        default_body: list[dict[str, Any]] = []
        for arm in node.get("arms", []) if isinstance(node.get("arms"), list) else []:
            pat = arm.get("pattern")
            body = node_list(arm.get("body"))
            if pat is None:
                default_body = body
                continue
            pat_expr = self.expr(pat if isinstance(pat, dict) else {"op":"literal","value":pat})
            self.emit_line("when " + expr + " = " + pat_expr + " then do")
            self.indent += 1
            self.emit_block(body)
            self.indent -= 1
            self.emit_line("end")
        self.emit_line("otherwise do")
        self.indent += 1
        self.emit_block(default_body)
        self.indent -= 1
        self.emit_line("end")
        self.indent -= 1
        self.emit_line("end")

    def emit_if(self, node: dict[str, Any]) -> None:
        self.emit_line("if " + self.expr(self._cond(node.get("cond"))) + " then do")
        self.indent += 1
        self.emit_block(node_list(node.get("then")) or node_list(node.get("body")))
        self.indent -= 1
        elifs = node.get("elif") if isinstance(node.get("elif"), list) else []
        for arm in elifs:
            self.emit_line("end")
            self.emit_line("else if " + self.expr(self._cond(arm.get("cond"))) + " then do")
            self.indent += 1
            self.emit_block(node_list(arm.get("body")))
            self.indent -= 1
        else_body = node_list(node.get("else")) or node_list(node.get("else_body"))
        if else_body:
            self.emit_line("end")
            self.emit_line("else do")
            self.indent += 1
            self.emit_block(else_body)
            self.indent -= 1
        self.emit_line("end")

    def expr(self, value: Any) -> str:
        if isinstance(value, dict) and value.get("kwargs"):
            # dev9: Rexx has no keyword arguments; refuse loudly (the
            # compatibility report carries keyword_arguments, high)
            self.diagnostics.unresolved_impls.append("keyword-arguments")
            return "p42_unresolved_impl('keyword arguments: " + str(value.get("routine", value.get("name", "call"))).replace("'", "") + "')"
        if value is None:
            return "''"
        if isinstance(value, str):
            return self.rexx_name(value)
        if not isinstance(value, dict):
            return self.rexx_literal(value)
        op = str(value.get("op", "")).lower()
        if op == "p42_raw":
            return str(value.get("text"))
        v14_text = v14.rexx_int_expr(self, value)    # dev19: bits, C integer division
        if v14_text is not None:
            return v14_text
        if op == "literal":
            return self.rexx_literal(value.get("value"))
        if op == "var":
            return self.rexx_name(value.get("name", "p42_value"))
        if op == "add":
            # dev10: Python + sums numbers and joins text
            kl, kr = self.static_kind(value.get("left")), self.static_kind(value.get("right"))
            if "text" in (kl, kr):
                return "(" + self.expr(value.get("left")) + " || " + self.expr(value.get("right")) + ")"
            if kl != "num" or kr != "num":
                return "p42_add(" + self.expr(value.get("left")) + ", " + self.expr(value.get("right")) + ")"
        if op in {"floordiv", "mod"}:
            # dev10: Python floors and takes the divisor's sign; Rexx % and //
            # truncate toward zero
            fn = "p42_floordiv" if op == "floordiv" else "p42_mod"
            return fn + "(" + self.expr(value.get("left")) + ", " + self.expr(value.get("right")) + ")"
        if op == "cast":
            inner = self.expr(value.get("expr"))
            to = canonical_type_name(value.get("to"))
            if to == "str":
                return "('' || " + inner + ")"
            if to == "int":
                return "trunc(" + inner + ")"      # dev9: no + 0 coercion
            if to == "float":
                return "p42_number(" + inner + ")"
            if to == "bool":
                return "(" + inner + " \\= 0 & " + inner + " \\= '')"
            return inner
        if op == "nil":
            return "''"
        if op in {"eq", "neq", "lt", "lte", "gt", "gte"}:
            return self.compare(op, value.get("left"), value.get("right"))
        if op in {"add", "sub", "mul", "div", "mod", "pow", "is", "is_not"}:
            return "(" + self.expr(value.get("left")) + " " + self.BINOPS[op] + " " + self.expr(value.get("right")) + ")"
        if op == "and":
            return "(" + self.expr(value.get("left")) + " & " + self.expr(value.get("right")) + ")"
        if op == "or":
            return "(" + self.expr(value.get("left")) + " | " + self.expr(value.get("right")) + ")"
        if op == "not":
            inner = value.get("value", value.get("expr"))
            return "(\\ " + self.expr(inner) + ")"
        if op == "concat":
            if isinstance(value.get("args"), list):
                parts = [self.expr(x) for x in value.get("args", [])]
            elif isinstance(value.get("parts"), list):
                parts = [self.expr(x) for x in value.get("parts", [])]
            else:
                parts = [self.expr(value.get("left")), self.expr(value.get("right"))]
            return " || ".join(parts) or "''"
        if op == "call":
            routine = self.rexx_name(value.get("routine", value.get("name", "call")))
            args = ", ".join(self.expr(x) for x in (value.get("args") or []))
            return f"{routine}({args})"
        if op == "impl_use":
            return self.impl_call_expr(value)
        if op == "format":
            # Plain Rexx concatenation: literal chunks and argument expressions.
            # (dev9: the earlier p42_format call quoted the argument expressions
            # into its pair string, so "hello {name}" printed "hello '".)
            template = str(value.get("template", ""))
            args = value.get("args") if isinstance(value.get("args"), dict) else {}
            pieces: list[str] = []
            pos = 0
            for m in re.finditer(r"\{([A-Za-z_][A-Za-z0-9_]*)\}", template):
                key = m.group(1)
                if key not in args:
                    continue
                if m.start() > pos:
                    pieces.append(self._quote_text(template[pos:m.start()]))
                pieces.append(self.text_piece(args[key]))
                pos = m.end()
            if pos < len(template):
                pieces.append(self._quote_text(template[pos:]))
            return " || ".join(pieces) if pieces else "''"
        if op == "in":
            return "p42_in(" + self.expr(value.get("item")) + ", " + self.expr(value.get("collection")) + ")"
        if op == "index":
            if self.static_kind(value.get("obj", value.get("collection"))) == "text":
                return "p42_char(" + self.expr(value.get("obj", value.get("collection"))) + ", " + self.expr(value.get("index", value.get("key"))) + ")"
            return "p42_index(" + self.expr(value.get("obj", value.get("collection"))) + ", " + self.expr(value.get("index", value.get("key"))) + ")"
        if op == "len":
            return "p42_len(" + self.expr(value.get("expr", value.get("value"))) + ")"
        if op == "slice" and self.static_kind(value.get("obj", value.get("collection"))) == "text":
            return "p42_strslice(" + self.expr(value.get("obj", value.get("collection"))) + ", " + (self.expr(value.get("from")) if value.get("from") is not None else "''") + ", " + (self.expr(value.get("to")) if value.get("to") is not None else "''") + ")"
        if op == "slice":
            return "p42_slice(" + self.expr(value.get("obj")) + ", " + self.expr(value.get("from", {"op":"literal","value":0})) + ", " + self.expr(value.get("to", {"op":"literal","value":""})) + ")"
        if op == "ternary":
            return "p42_ternary(" + self.expr(value.get("cond")) + ", " + self.expr(value.get("then")) + ", " + self.expr(value.get("else")) + ")"
        if op == "method":
            obj = self.expr(value.get("obj"))
            name = self.expr({"op":"literal", "value": value.get("name", ""), "type":"str"})
            args = [self.expr(x) for x in (value.get("args") or [])]
            while len(args) < 2:
                args.append("''")
            return "p42_method(" + ", ".join([obj, name] + args[:2]) + ")"
        if op == "lambda":
            self.lambda_counter += 1
            label = self.rexx_name("p42_lambda_" + str(self.lambda_counter))
            self.diagnostics.warn("Regina backend emitted lambda as named placeholder " + label)
            return self._quote_text(label)
        self.diagnostics.warn(f"unsupported Regina expression op emitted as loud failure: {op}")
        return f"p42_unresolved_impl({self._quote_text('expr:' + op)})"

    def text_piece(self, value: Any) -> str:
        """An expression as it appears when printed or formatted."""
        return "(" + self.expr(value) + ")"

    def impl_call_expr(self, node: dict[str, Any]) -> str:
        name = str(node.get("name", ""))
        args = ", ".join(self.expr(x) for x in (node.get("args") or []))
        if name in self.program.impls:
            return f"{self.impl_helper_name(name)}({args})"
        if name in self.program.routines:
            return f"{self.rexx_name(name)}({args})"
        self.diagnostics.unresolved_impls.append(name)
        return f"p42_unresolved_impl({self._quote_text(name)}{', ' + args if args else ''})"

    def impl_helper_name(self, name: str) -> str:
        return self.rexx_name("p42_impl_" + name)

    def default_for_type(self, typ: Any) -> str:
        t = canonical_type_name(typ)
        if t in {"int", "float"}:
            return "0"
        if t == "bool":
            return "0"
        return "''"

    def procedure_line(self) -> str:
        # dev24: a C program's file-scope variables are shared with its routines
        consts = [self.rexx_name(c) for c in sorted(set(self.program.constants) | self.module_vars())]
        if consts:
            return "procedure expose " + " ".join(consts)
        return "procedure"

    def emit_structured_assign(self, target: dict[str, Any], value_text: str) -> None:
        """Classic Rexx has no object or subscript assignment: refuse loudly
        (dev9).  The ooRexx backend overrides this with native forms."""
        self.diagnostics.unresolved_impls.append("structured-assignment")
        self.emit_line("call p42_unresolved_impl 'assignment to " + str(target.get("op", "?")) + "'")

    def rexx_literal(self, value: Any) -> str:
        if isinstance(value, dict):
            if "op" in value:
                return self.expr(value)
            return self._quote_text(" ".join(str(k) + "=" + str(v) for k, v in value.items()))
        if isinstance(value, bool):
            return "1" if value else "0"
        if isinstance(value, (int, float)):
            return str(value)
        if value is None:
            return "''"
        if isinstance(value, (list, tuple, set)):
            return self._quote_text(" ".join(str(x) for x in value))
        return self._quote_text(str(value))

    def _quote_text(self, text: str) -> str:
        # A Rexx string literal cannot hold a raw line end; carry CR and LF
        # as hexadecimal literals joined by concatenation (dev9).
        if "\n" not in text and "\r" not in text:
            return '"' + text.replace('"', '""') + '"'
        parts: list[str] = []
        buf = ""
        for ch in text:
            if ch in "\r\n":
                if buf:
                    parts.append('"' + buf.replace('"', '""') + '"')
                    buf = ""
                parts.append("'0a'x" if ch == "\n" else "'0d'x")
            else:
                buf += ch
        if buf:
            parts.append('"' + buf.replace('"', '""') + '"')
        return "(" + " || ".join(parts) + ")"

    def var_target(self, name: Any) -> str:
        """dev24: the place a variable is assigned; ooRexx puts a module
        variable in .p42g."""
        return self.rexx_name(name)

    def rexx_name(self, value: Any, *, fallback: str = "p42_value") -> str:
        text = str(value if value is not None and value != "" else fallback)
        text = re.sub(r"[^0-9A-Za-z_!?]", "_", text)
        if not text or set(text) == {"_"}:
            text = fallback
        if text[0].isdigit():
            text = "_" + text
        upper = text.upper()
        if upper in {"ARG", "DO", "END", "EXIT", "IF", "THEN", "ELSE", "RETURN", "SAY", "SELECT", "WHEN", "OTHERWISE", "SIGNAL", "CALL", "PROCEDURE", "PARSE", "PULL", "PUSH", "QUEUE", "TRACE", "NUMERIC"}:
            text += "_"
        elif upper in self.REXX_BUILTINS:
            # dev28: a routine of the program named like a Rexx built-in
            # function replaced that function for the runtime too (a C
            # "int length(const char *)" made p42_c_bytes and p42_len call
            # it).  Every name the program gives is renamed the same way.
            text += "_"
        return text

    REXX_BUILTINS = frozenset("""
        ABBREV ABS ADDRESS ARG B2X BEEP BITAND BITOR BITXOR C2D C2X CENTER CENTRE CHANGESTR
        CHARIN CHAROUT CHARS COMPARE CONDITION COPIES COUNTSTR D2C D2X DATATYPE DATE DELSTR
        DELWORD DIGITS DIRECTORY ENDLOCAL ERRORTEXT FILESPEC FORM FORMAT FUZZ INSERT LASTPOS
        LEFT LENGTH LINEIN LINEOUT LINES LOWER MAX MIN OVERLAY POS QUALIFY QUEUED RANDOM
        REVERSE RIGHT RXFUNCADD RXFUNCDROP RXFUNCQUERY RXQUEUE SETLOCAL SIGN SOURCELINE
        SPACE STREAM STRIP SUBSTR SUBWORD SYMBOL TIME TRANSLATE TRUNC UPPER USERID VALUE VAR
        VERIFY WORD WORDINDEX WORDLENGTH WORDPOS WORDS X2B X2C X2D XRANGE""".split())


# ---------------------------------------------------------------------------
# ooRexx backend
# ---------------------------------------------------------------------------


class OORexxBackend(ClassicRexxBackend):
    """Plan42 -> ooRexx backend.

    The ooRexx target uses an ooRexx application shape rather than the Classic
    Rexx label-only shape:

    * executable top-level code first;
    * Plan42 routine named ``main`` is inlined as that top-level code;
    * additional routines are emitted as ``::routine`` directives;
    * classes/methods are emitted as ``::class`` / ``::method`` directives;
    * ``::requires`` directives are emitted last.
    """

    language = "oorexx"
    file_extension = ".rex"

    def __init__(self, program: Plan42Program, *, include_runtime: str = "auto") -> None:
        super().__init__(program, include_runtime=include_runtime)
        self.requires: list[str] = []

    def compile(self) -> str:
        self.program.validate()
        self.lines = []
        v14.orx_prepare(self)                # dev19: classes, structs, scope state
        self._collect_requires()
        self._emit_header()
        self._emit_embedded_spec_comments()
        self._emit_oorexx_top_level()
        self._emit_oorexx_runtime_routines()
        for line in v14.orx_runtime(self.program.spec) + v14.orx_filled_routine(self, self.program.spec):   # dev19
            self.emit_line(line)
        self._emit_oorexx_impl_routines()
        self._emit_oorexx_routines()
        self._emit_oorexx_classes()
        self._emit_oorexx_requires()
        # dev19: whole numbers are exact to 30 digits in every routine and
        # method of the program (the default of 9 silently rounded them)
        self.emit_line("::options digits 30")
        return "\n".join(self.lines).rstrip() + "\n"

    def _emit_header(self) -> None:
        module = str(self.program.spec.get("module", "Plan42Module"))
        self.emit_line("/* Generated from Plan42 by plan42c.py: ooRexx target */")
        self.emit_line(f"/* Module: {module} */")
        desc = str(self.program.spec.get("description", "")).strip()
        if desc:
            for line in desc.splitlines():
                self.emit_line("/* " + line.replace("*/", "* /") + " */")
        self.emit_line("signal on syntax name p42_syntax")
        self.emit_line()

    def _collect_requires(self) -> None:
        seen: set[str] = set()
        def add_req(value: Any) -> None:
            if value is None:
                return
            text = str(value).strip()
            if text and text not in seen:
                seen.add(text)
                self.requires.append(text)
        spec_requires = self.program.spec.get("requires")
        if isinstance(spec_requires, list):
            for req in spec_requires:
                add_req(req)
        elif spec_requires:
            add_req(spec_requires)
        for node in self.program.nodes:
            op = str(node.get("op", "")).lower() if isinstance(node, dict) else ""
            if op in {"requires", "require"}:
                value = node.get("path", node.get("name", node.get("value")))
                add_req(value)
            node_requires = node.get("requires") if isinstance(node, dict) else None
            if isinstance(node_requires, list):
                for req in node_requires:
                    add_req(req)

    def _emit_oorexx_top_level(self) -> None:
        main_node = None
        emitted_top = False
        if self.shared_names():
            self.emit_line(".local~p42g = .directory~new      /* dev24: the program's module variables and constants */")
        for why in v14.orx_program_refusals(self.program.spec):     # dev21
            self.emit_line("call p42_unresolved_impl " + self._quote_text(why))
            self.diagnostics.unresolved_impls.append("v16:" + why)
            emitted_top = True
        for node in self.program.nodes:
            op = str(node.get("op", "")).lower()
            if op in {"impl", "routine", "class", "method", "struct", "requires", "require"}:
                if op == "routine" and node is self.entry_node():      # dev23 (1.8)
                    main_node = node
                continue
            self.emit_node(node)
            emitted_top = True
        if main_node is not None:
            params = [self.rexx_name(p) for p in (main_node.get("params") or [])]
            if params:
                self.emit_line("parse arg " + ", ".join(params))
            purpose = str(main_node.get("business_purpose", "")).strip()
            if purpose:
                self.emit_line("/* " + purpose.replace("*/", "* /") + " */")
            v14.orx_enter(self, main_node)   # dev19: addressable locals of main
            self.emit_block(node_list(main_node.get("body")))
            v14.orx_leave(self)
            emitted_top = True
        if emitted_top:
            self.emit_line("exit 0")
            self.emit_line()
        self.emit_line("p42_syntax:")
        self.indent += 1
        # dev25 (1.9): EXIT raised from anywhere ends the program with its code
        self.emit_line("p42_c = condition('O')")
        self.emit_line("if p42_c~at('ADDITIONAL') \\== .nil then if p42_c~at('ADDITIONAL')~items = 2 then if p42_c~at('ADDITIONAL')[1] == 'P42EXIT' then exit p42_c~at('ADDITIONAL')[2]")
        self.emit_line("say 'Plan42 ooRexx runtime error:' rc 'at line' sigl")
        self.emit_line("say condition('O')~at('MESSAGE')")
        self.emit_line("exit rc")
        self.indent -= 1
        self.emit_line()

    def _emit_oorexx_runtime_routines(self) -> None:
        # dev10: Python truthiness, +, // and %, text index and slice
        self.emit_line("::routine p42_truthy")
        self.indent += 1
        self.emit_line('use arg v')
        self.emit_line('if v == .nil then return 0')
        self.emit_line('if v~isA(.Collection) then return v~items > 0')
        self.emit_line('if \\v~isA(.String) then return 1')
        self.emit_line("if v == '' then return 0")
        self.emit_line("if datatype(v, 'N') then return v \\= 0")
        self.emit_line("if v == 'False' | v == 'None' then return 0")
        self.emit_line('return 1')
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_add")
        self.indent += 1
        self.emit_line('use arg a, b')
        self.emit_line("if datatype(a, 'N') & datatype(b, 'N') then return a + b")
        self.emit_line('return a || b')
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_floordiv")
        self.indent += 1
        self.emit_line('use arg a, b')
        self.emit_line("if b = 0 then call p42_raise 'ZeroDivisionError', 'integer division or modulo by zero'")
        self.emit_line('q = a % b')
        self.emit_line('if a // b \\= 0 & ((a < 0) \\= (b < 0)) then q = q - 1')
        self.emit_line('return q')
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_mod")
        self.indent += 1
        self.emit_line('use arg a, b')
        self.emit_line("if b = 0 then call p42_raise 'ZeroDivisionError', 'integer division or modulo by zero'")
        self.emit_line('r = a // b')
        self.emit_line('if r \\= 0 & ((r < 0) \\= (b < 0)) then r = r + b')
        self.emit_line('return r')
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_char")
        self.indent += 1
        self.emit_line('use arg s, i')
        self.emit_line('n = length(s)')
        self.emit_line('if i < 0 then i = n + i')
        self.emit_line("if i < 0 | i >= n then call p42_raise 'IndexError', 'string index out of range'")
        self.emit_line('return substr(s, i + 1, 1)')
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_strslice")
        self.indent += 1
        self.emit_line('use arg s, lo, hi')
        self.emit_line('n = length(s)')
        self.emit_line("if lo == '' then lo = 0")
        self.emit_line("if hi == '' then hi = n")
        self.emit_line('if lo < 0 then lo = max(n + lo, 0)')
        self.emit_line('if hi < 0 then hi = n + hi')
        self.emit_line('hi = min(hi, n)')
        self.emit_line("if hi <= lo then return ''")
        self.emit_line('return substr(s, lo + 1, hi - lo)')
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_unresolved_impl")
        self.indent += 1
        self.emit_line("use arg name")
        self.emit_line("say 'Plan42 unresolved ooRexx implementation:' name")
        self.emit_line("raise syntax 98.900 array('Plan42 unresolved ooRexx implementation:' name)")  # dev9: EXIT in a ::routine only returned
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_raise")
        self.indent += 1
        self.emit_line("use arg typ, msg")
        self.emit_line("say 'Plan42 ooRexx raised:' typ msg")
        self.emit_line("raise syntax 98.900 array('Plan42 raised' typ':' msg)")  # dev9: EXIT in a ::routine only returned
        self.indent -= 1
        self.emit_line()
        # dev9: lists are real .Array objects on ooRexx (they were word
        # strings, so squares.append(x) called String~append and silently
        # returned a new string).  Python indexes from 0 and from the end.
        for line in [
            "::routine p42_index",
            "    use arg obj, idx",
            "    if obj = .nil then return .nil",
            "    if obj~isA(.OrderedCollection) then do",
            "        if idx < 0 then idx = obj~items + idx",
            "        if idx < 0 | idx >= obj~items then call p42_raise 'IndexError', 'index out of range:' idx",
            "        return obj[idx + 1]",
            "    end",
            "    if obj~isA(.MapCollection) then do",
            "        if \\obj~hasIndex(idx) then call p42_raise 'KeyError', idx",
            "        return obj[idx]",
            "    end",
            "    if idx < 0 then idx = length(obj) + idx",
            "    if idx < 0 | idx >= length(obj) then call p42_raise 'IndexError', 'string index out of range:' idx",
            "    return substr(obj, idx + 1, 1)",
            "",
            "::routine p42_setindex",
            "    use arg obj, idx, val",
            "    if obj~isA(.OrderedCollection) then do",
            "        if idx < 0 then idx = obj~items + idx",
            "        if idx < 0 | idx >= obj~items then call p42_raise 'IndexError', 'assignment index out of range:' idx",
            "        obj[idx + 1] = val",
            "        return",
            "    end",
            "    obj[idx] = val",
            "    return",
            "",
            "::routine p42_iter",
            "    use arg obj",
            "    if obj~isA(.MapCollection) then return obj~allIndexes",
            "    if obj~isA(.Collection) then return obj~allItems",
            "    a = .array~new",
            "    do __i = 1 to length(obj)",
            "        a~append(substr(obj, __i, 1))",
            "    end",
            "    return a",
            "",
            "::routine p42_repr",
            "    use arg x",
            "    if x = .nil then return 'None'",
            "    if x~isA(.String) then do",
            "        if datatype(x, 'N') then return x",
            "        if pos(\"'\", x) > 0 & pos('\"', x) = 0 then return '\"' || x || '\"'",
            "        return \"'\" || x || \"'\"",
            "    end",
            "    return p42_str(x)",
            "",
            "::routine p42_bool",
            "    use arg b",
            "    if b then return 'True'",
            "    return 'False'",
            "",
            "::routine p42_str",
            "    use arg x",
            "    if x = .nil then return 'None'",
            "    if x~isA(.MapCollection) then do",
            "        out = ''",
            "        do k over x~allIndexes",
            "            if out \\== '' then out = out || ', '",
            "            out = out || p42_repr(k) || ': ' || p42_repr(x[k])",
            "        end",
            "        return '{' || out || '}'",
            "    end",
            "    if x~isA(.Collection) then do",
            "        out = ''",
            "        do v over x~allItems",
            "            if out \\== '' then out = out || ', '",
            "            out = out || p42_repr(v)",
            "        end",
            "        return '[' || out || ']'",
            "    end",
            "    return x",
        ]:
            self.emit_line(line)
        self.emit_line()
        self.emit_line("::routine p42_len")
        self.indent += 1
        self.emit_line("use arg obj")
        self.emit_line("if obj~isA(.Collection) then return obj~items")
        self.emit_line("return length(obj)")
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_number")
        self.indent += 1
        self.emit_line("use arg x")
        self.emit_line("if \\datatype(x, 'N') then call p42_raise 'ValueError', 'not a number:' x")
        self.emit_line("return x")
        self.indent -= 1
        self.emit_line()
        # dev28: Python's comparison (numbers by value, text strictly; a value
        # that is not a string uses its own class's operators, as before:
        # P42Ptr orders pointers into one list)
        for line in [
            "::routine p42_cmp",
            "    use arg a, op, b",
            "    if \\a~isA(.String) | \\b~isA(.String) then select",
            "        when op == 'eq' then return a = b",
            "        when op == 'neq' then return a \\= b",
            "        when op == 'lt' then return a < b",
            "        when op == 'lte' then return a <= b",
            "        when op == 'gt' then return a > b",
            "        otherwise return a >= b",
            "    end",
            "    if datatype(a, 'N') & datatype(b, 'N') then select",
            "        when op == 'eq' then return a = b",
            "        when op == 'neq' then return a \\= b",
            "        when op == 'lt' then return a < b",
            "        when op == 'lte' then return a <= b",
            "        when op == 'gt' then return a > b",
            "        otherwise return a >= b",
            "    end",
            "    select",
            "        when op == 'eq' then return a == b",
            "        when op == 'neq' then return a \\== b",
            "        when op == 'lt' then return a << b",
            "        when op == 'lte' then return a <<= b",
            "        when op == 'gt' then return a >> b",
            "        otherwise return a >>= b",
            "    end",
        ]:
            self.emit_line(line)
        self.emit_line()
        self.emit_line("::routine p42_dict")
        self.indent += 1
        self.emit_line("d = .directory~new")
        self.emit_line("do __i = 1 to arg() by 2")
        self.indent += 1
        self.emit_line("d[arg(__i)] = arg(__i + 1)")
        self.indent -= 1
        self.emit_line("end")
        self.emit_line("return d")
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_in")
        self.indent += 1
        self.emit_line("use arg item, coll")
        self.emit_line("if coll = .nil then return 0")
        self.emit_line("if coll~isA(.MapCollection) then return coll~hasIndex(item)")
        self.emit_line("if coll~isA(.Collection) then return coll~hasItem(item)")
        self.emit_line("if pos(item, coll) > 0 then return 1")  # dev9: Python 'in' on text is a substring test
        self.emit_line("return 0")
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_slice")
        self.indent += 1
        self.emit_line("use arg obj, first, last")
        self.emit_line("if obj = .nil then return .nil")
        self.emit_line("if obj~isA(.OrderedCollection) then size = obj~items")
        self.emit_line("else size = length(obj)")
        self.emit_line("if first = '' then first = 0")
        self.emit_line("if last = '' then last = size")
        self.emit_line("if first < 0 then first = max(size + first, 0)")
        self.emit_line("if last < 0 then last = size + last")
        self.emit_line("last = min(last, size)")
        self.emit_line("count = last - first")
        self.emit_line("if count <= 0 then do")
        self.emit_line("    if obj~isA(.OrderedCollection) then return .array~new")
        self.emit_line("    return ''")
        self.emit_line("end")
        self.emit_line("if obj~isA(.OrderedCollection) then return obj~section(first + 1, count)")
        self.emit_line("return substr(obj, first + 1, count)")  # dev9: Python slices text by character
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_ternary")
        self.indent += 1
        self.emit_line("use arg cond, thenv, elsev")
        self.emit_line("if cond then return thenv")
        self.emit_line("return elsev")
        self.indent -= 1
        self.emit_line()
        self.emit_line("::routine p42_format")
        self.indent += 1
        self.emit_line("use arg template, pairs")
        self.emit_line("out = template")
        self.emit_line("do __i = 1 to words(pairs)")
        self.indent += 1
        self.emit_line("__pair = word(pairs, __i)")
        self.emit_line("parse var __pair __k '=' __v")
        self.emit_line("out = changestr('{' || __k || '}', out, __v)")
        self.indent -= 1
        self.emit_line("end")
        self.emit_line("return out")
        self.indent -= 1
        self.emit_line()

    def _emit_oorexx_impl_routines(self) -> None:
        for name in sorted(self.program.impls):
            impl_def = self.program.impls[name]
            helper = self.impl_helper_name(name)
            self.impl_helper_names[name] = helper
            impl = impl_def.implementation_for("oorexx") or impl_def.implementation_for("rexx") or impl_def.implementation_for("generic")
            self.emit_line(f"::routine {helper}")
            self.indent += 1
            if impl_def.params:
                self.emit_line("use arg " + ", ".join(self.rexx_name(p) for p in impl_def.params))
            if impl_def.abstract:
                self.emit_line("/* " + impl_def.abstract.replace("*/", "* /") + " */")
            if impl is None:
                self.emit_line("return p42_unresolved_impl(" + self._quote_text(name) + ")")
                self.diagnostics.unresolved_impls.append(name)
            else:
                self._emit_impl_body(impl_def, impl)
            self.indent -= 1
            self.emit_line()
            self.diagnostics.emitted_impl_helpers += 1

    def _emit_oorexx_routines(self) -> None:
        for node in self.program.nodes:
            if str(node.get("op", "")).lower() == "routine" and node.get("name") != "main":
                self.emit_routine(node)
                self.emit_line()

    def _emit_oorexx_classes(self) -> None:
        for node in self.program.nodes:
            if str(node.get("op", "")).lower() == "class":
                self.emit_class(node)
                self.emit_line()
            elif str(node.get("op", "")).lower() == "struct":
                v14.orx_struct(self, node)   # dev19: a record class

    def _emit_oorexx_requires(self) -> None:
        if not self.requires:
            return
        for req in self.requires:
            self.emit_line(f"::requires {self._quote_text(req)}")

    def emit_routine(self, node: dict[str, Any]) -> None:
        self._infer_var_kinds(node_list(node.get("body")), [p if isinstance(p, str) else str(p) for p in (node.get("params") or [])])
        name = self.rexx_name(node.get("name", "routine"))
        self.emit_line(f"::routine {name}")
        self.indent += 1
        params = self.use_arg_params(node, list(node.get("params") or []))
        if params:
            self.emit_line("use arg " + ", ".join(params))
        purpose = str(node.get("business_purpose", "")).strip()
        if purpose:
            self.emit_line("/* " + purpose.replace("*/", "* /") + " */")
        body_nodes = node_list(node.get("body"))
        v14.orx_enter(self, node)            # dev19: addressable locals
        self.emit_block(body_nodes)
        if not self._block_ends_with_return(body_nodes):
            self.emit_line("return .nil")
        v14.orx_leave(self)
        self.indent -= 1

    def emit_structured_assign(self, target: dict[str, Any], value_text: str) -> None:
        """ooRexx: obj[key] = value and obj~name = value (dev9)."""
        op = str(target.get("op", "")).lower()
        if op == "index":
            obj = self.expr(target.get("collection", target.get("obj")))
            key = self.expr(target.get("key", target.get("index")))
            self.emit_line(f"call p42_setindex {obj}, {key}, {value_text}")
            return
        if op == "attribute":
            obj = self.expr(target.get("obj", target.get("on")))
            name = self.rexx_name(target.get("name", target.get("attr", "value")))
            self.emit_line(f"{obj}~{name} = {value_text}")
            return
        super().emit_structured_assign(target, value_text)

    def _self_attributes(self, node: dict[str, Any]) -> set[str]:
        found: set[str] = set()
        def walk(v: Any) -> None:
            if isinstance(v, dict):
                if str(v.get("op", "")).lower() == "attribute":
                    obj = v.get("obj", v.get("on"))
                    if obj == "self" or (isinstance(obj, dict) and obj.get("op") == "var" and obj.get("name") == "self"):
                        found.add(str(v.get("name", v.get("attr", ""))))
                for child in v.values():
                    walk(child)
            elif isinstance(v, list):
                for child in v:
                    walk(child)
            elif isinstance(v, str) and v.startswith("self.") and v.count(".") == 1:
                found.add(v[5:])
        walk(node.get("methods"))
        found.discard("")
        return found

    def dotted(self, name: str) -> str:
        """Python a.b.c on names is a message chain a~b~c on ooRexx (dev9);
        a Rexx compound variable would silently mean something else."""
        parts = name.split(".")
        return self.rexx_name(parts[0]) + "".join("~" + self.rexx_name(p) for p in parts[1:])

    def use_arg_params(self, node: dict[str, Any], raw_params: list[Any]) -> list[str]:
        """USE ARG names with ooRexx default values (dev9)."""
        defaults = node.get("param_defaults") if isinstance(node.get("param_defaults"), dict) else {}
        out = []
        for p in raw_params:
            text = self.rexx_name(p)
            if p in defaults:
                text += " = " + self.expr(defaults[p])
            out.append(text)
        return out

    def emit_class(self, node: dict[str, Any]) -> None:
        name = self.rexx_name(node.get("name", "GeneratedClass"))
        parents = [self.rexx_name(p) for p in (node.get("parents") or []) if p and str(p) != "object"]
        parent_text = " subclass " + parents[0] if parents else ""
        self.emit_line(f"::class {name}{parent_text}")
        purpose = str(node.get("business_purpose", "")).strip()
        if purpose:
            self.emit_line("/* " + purpose.replace("*/", "* /") + " */")
        # dev9: Python-shaped classes keep state as self.<name>; ooRexx needs
        # each one declared as an attribute so self~name and self~name = v work
        for attr in sorted(self._self_attributes(node)):
            self.emit_line(f"::attribute {self.rexx_name(attr)}")
        methods = node_list(node.get("methods"))
        if not methods:
            self.emit_line("::method p42_noop")
            self.indent += 1
            self.emit_line("return .nil")
            self.indent -= 1
            return
        for method in methods:
            self.emit_method(method)

    def emit_method(self, node: dict[str, Any]) -> None:
        raw_name = str(node.get("name", "method"))
        # dev9: Python's constructor is ooRexx's INIT
        name = "init" if raw_name == "__init__" else self.rexx_name(raw_name)
        params = self.use_arg_params(node, [p for p in (node.get("params") or []) if p not in {"self", "cls"}])
        self.emit_line(f"::method {name}")
        self.indent += 1
        expose = node.get("expose")
        if isinstance(expose, list) and expose:
            self.emit_line("expose " + " ".join(self.rexx_name(x) for x in expose))
        if params:
            self.emit_line("use arg " + ", ".join(params))
        purpose = str(node.get("business_purpose", "")).strip()
        if purpose:
            self.emit_line("/* " + purpose.replace("*/", "* /") + " */")
        body_nodes = node_list(node.get("body"))
        v14.orx_enter(self, node)            # dev19: addressable locals
        self.emit_block(body_nodes)
        if not self._block_ends_with_return(body_nodes):
            self.emit_line("return .nil")
        v14.orx_leave(self)
        self.indent -= 1

    BOOL_OPS = {"eq", "neq", "lt", "lte", "gt", "gte", "not", "and", "or", "in", "is", "is_not"}

    def text_piece(self, value: Any) -> str:
        """dev9: text of a value as Python's str() gives it -- lists and
        dictionaries in Python's form, and a value known to be boolean (a
        literal true/false, a comparison, in, not, and, or) as True/False.
        A boolean held in a variable is still 1/0 (node spec 7.5)."""
        if isinstance(value, dict):
            op = str(value.get("op", "")).lower()
            if op in self.BOOL_OPS or (op == "literal" and isinstance(value.get("value"), bool)):
                return "p42_bool(" + self.expr(value) + ")"
        return "p42_str(" + self.expr(value) + ")"

    def _is_stream_lines(self, source: Any) -> bool:
        if not isinstance(source, dict) or str(source.get("op", "")).lower() != "impl_use":
            return False
        name = str(source.get("name", ""))
        return (name == "preferred.file.stream_lines" and len(source.get("args") or []) == 1
                and name not in self.program.impls and name not in self.program.routines)

    def emit_node(self, node: dict[str, Any]) -> None:
        if v14.annotation_only(node):        # dev22 (1.7): x: T binds nothing
            return
        prepared = self._prepare(node)       # dev10: lazy and/or/ternary
        if prepared is None:
            self.diagnostics.emitted_nodes += 1
            return
        node = prepared
        op = str(node.get("op", "")).lower()
        if v14.orx_stmt(self, node):         # dev19: 1.4 statements
            self.diagnostics.emitted_nodes += 1
            return
        if op == "output":
            # dev9: print shows a list as Python does, not "an Array"
            self.diagnostics.emitted_nodes += 1
            text = self.text_piece(node.get("expr", node.get("value")))
            line = node.get("newline", True) is not False
            if node.get("stream", "stdout") == "stderr":                      # dev25 (1.9)
                self.emit_line(".error~" + ("lineout(" if line else "charout(") + text + ")")
            elif not line:
                self.emit_line("call charout , " + text)                       # dev25 (1.9)
            else:
                self.emit_line("say " + text)
            return
        if op == "exit":
            # dev25 (1.9): EXIT in a ::routine only returns from it; the
            # program's SYNTAX handler ends the program with the code
            self.diagnostics.emitted_nodes += 1
            code = node.get("code")
            self.emit_line("raise syntax 98.900 additional('P42EXIT', " + ("0" if code is None else self.expr(code)) + ")")
            return
        if op == "for_each":
            self.diagnostics.emitted_nodes += 1
            var = self.rexx_name(node.get("var", node.get("item", "item")))
            source = node.get("iter_expr", node.get("in", node.get("collection", {"op": "list", "items": []})))
            if self._is_stream_lines(source):
                # 1.11: read a line at a time, not the whole file
                self.loop_counter = getattr(self, "loop_counter", 0) + 1
                handle = f"__p42_f{self.loop_counter}"
                path = self.expr((source.get("args") or [None])[0])
                self.emit_line(f"{handle} = p42_f_open({path})")
                self.emit_line(f"do while {handle}~more")
                self.indent += 1
                self.emit_line(f"{var} = {handle}~next")
                self.emit_block(node_list(node.get("body")))
                self.indent -= 1
                self.emit_line("end")
                self.emit_line(f"{handle}~close")
                return
            coll = self.expr(source)
            self.emit_line(f"do {var} over p42_iter({coll})")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("end")
            return
        if op == "class":
            self.emit_class(node)
        elif op == "method":
            self.emit_method(node)
        elif op in {"requires", "require"}:
            return
        else:
            super().emit_node(node)

    def default_for_type(self, typ: Any) -> str:
        t = canonical_type_name(typ)
        if t in {"int", "float"}:
            return "0"
        if t == "bool":
            return "0"
        if t == "list":
            return ".array~new"
        if t == "dict":
            return ".directory~new"
        if t.startswith("option") or t == "nullable":
            return ".nil"
        return "''"

    def rexx_literal(self, value: Any) -> str:
        if value is None:
            return ".nil"
        # A JSON object literal is a real .Directory on ooRexx (dev9: it was a
        # "k=v" string, which p42_index could not read, so d["word"] gave NIL).
        if isinstance(value, dict) and "op" not in value:
            items: list[str] = []
            for k, v in value.items():
                items.append(self._quote_text(str(k)))
                items.append(self.rexx_literal(v))
            return "p42_dict(" + ", ".join(items) + ")"
        if isinstance(value, (list, tuple, set)):
            items = [self.rexx_literal(v) for v in value]
            return ".array~of(" + ", ".join(items) + ")" if items else ".array~new"
        return super().rexx_literal(value)

    def var_target(self, name: Any) -> str:
        # dev24: a ::routine sees no variable of the program's prolog, so a C
        # program's file-scope variables live in the directory .p42g, set up
        # first; before, f() { n += 2; } read the name N (global_mutation.c)
        # and a + b gave AB (multi_global.c)
        if isinstance(name, str) and name in self.shared_names():
            return ".p42g~" + self.rexx_name(name)
        return self.rexx_name(name)

    def shared_names(self) -> set[str]:
        """dev24: what every ooRexx routine must see: a C program's module
        variables, and the constants of any program (read only; a ::routine
        saw RED as the text RED, typedef_enum.c)."""
        return self.module_vars() | {str(c) for c in self.program.constants}

    def expr(self, value: Any) -> str:
        if isinstance(value, str) and value in self.shared_names():
            return ".p42g~" + self.rexx_name(value)      # dev24
        if isinstance(value, dict) and str(value.get("op", "")).lower() == "var" \
                and isinstance(value.get("name"), str) and value["name"] in self.shared_names():
            return ".p42g~" + self.rexx_name(value["name"])      # dev24: {"op": "var"} too
        if isinstance(value, dict) and value.get("kwargs"):
            # dev9: Rexx has no keyword arguments; refuse loudly (the
            # compatibility report carries keyword_arguments, high)
            self.diagnostics.unresolved_impls.append("keyword-arguments")
            return "p42_unresolved_impl('keyword arguments: " + str(value.get("routine", value.get("name", "call"))).replace("'", "") + "')"
        v14_text = v14.orx_expr(self, value)     # dev19: 1.4 expressions
        if v14_text is not None:
            return v14_text
        if isinstance(value, str) and "." in value:
            return self.dotted(value)
        if isinstance(value, dict):
            op = str(value.get("op", "")).lower()
            if op == "var" and "." in str(value.get("name", "")):
                return self.dotted(str(value.get("name")))
            if op == "attribute":
                return self.expr(value.get("obj", value.get("on"))) + "~" + self.rexx_name(value.get("name", value.get("attr", "value")))
            if op == "nil":
                return ".nil"
            if op in {"list", "tuple", "set"}:
                items = [self.expr(x) for x in (value.get("items") or value.get("values") or [])]
                return ".array~of(" + ", ".join(items) + ")" if items else ".array~new"
            if op == "index":
                return "p42_index(" + self.expr(value.get("obj", value.get("collection"))) + ", " + self.expr(value.get("index", value.get("key"))) + ")"
            if op == "cast" and canonical_type_name(value.get("to")) == "str":
                return self.text_piece(value.get("expr"))
            if op == "new":
                cls = self.rexx_name(value.get("class", value.get("name", "Object")))
                args = ", ".join(self.expr(x) for x in (value.get("args") or []))
                return f".{cls}~new({args})"
            if op == "method":
                obj = self.expr(value.get("obj"))
                method = self.rexx_name(value.get("name", "method"))
                args = ", ".join(self.expr(x) for x in (value.get("args") or []))
                return f"{obj}~{method}({args})"
        return super().expr(value)

class CBackend(Backend):
    """Safe, boring C11 backend for the native Plan42 subset.

    This backend deliberately prefers checked helper calls and clear refusals over
    clever C.  It is a first C membrane: useful for small typed Plan42 programs,
    exact embedded round-trips, and compatibility/preflight work.  Unsupported
    constructs are emitted as comments/no-ops with diagnostics instead of being
    laundered into unsafe pointer behaviour.
    """

    language = "c"
    file_extension = ".c"

    C_KEYWORDS = {
        "auto", "break", "case", "char", "const", "continue", "default", "do",
        "double", "else", "enum", "extern", "float", "for", "goto", "if",
        "inline", "int", "long", "register", "restrict", "return", "short",
        "signed", "sizeof", "static", "struct", "switch", "typedef", "union",
        "unsigned", "void", "volatile", "while", "_Bool", "bool", "true", "false",
    }

    NUMERIC_TYPES = {"int", "float", "bool"}

    def __init__(self, program: Plan42Program, *, include_runtime: str = "auto") -> None:
        super().__init__(program, include_runtime=include_runtime)
        self.var_types: dict[str, str] = {}
        self.tmp_counter = 0
        self.list_counter = 0
        self.current_function = ""
        self._seed_types()

    def _seed_types(self) -> None:
        for node in self.program.nodes:
            if not isinstance(node, dict):
                continue
            op = str(node.get("op", "")).lower()
            if op in {"const", "declare", "assign"} and node.get("name"):
                typ = canonical_type_name(node.get("type")) or self.infer_type(node.get("value", node.get("expr")))
                if typ:
                    self.var_types[str(node.get("name"))] = typ
            if op == "routine":
                ptypes = node.get("param_types") if isinstance(node.get("param_types"), dict) else {}
                for pname, ptype in ptypes.items():
                    self.var_types[str(pname)] = canonical_type_name(ptype) or "str"

    def compile(self) -> str:
        self.program.validate()
        self.lines = []
        module = str(self.program.spec.get("module", "Plan42Module"))
        self.emit_line("/* Generated from Plan42 by plan42c.py -- safe C11 target */")
        self.emit_line("/* Module: " + self.safe_comment(module) + " */")
        self._emit_embedded_spec_comments()
        self.emit_line("#include <errno.h>")
        self.emit_line("#include <limits.h>")
        self.emit_line("#include <stdbool.h>")
        self.emit_line("#include <stddef.h>")
        self.emit_line("#include <stdint.h>")
        self.emit_line("#include <stdio.h>")
        self.emit_line("#include <stdlib.h>")
        self.emit_line("#include <string.h>")
        self.emit_line()
        self.emit_runtime_helpers()
        self.emit_line()
        # forward declarations for routines
        for node in self.program.nodes:
            if isinstance(node, dict) and str(node.get("op", "")).lower() == "routine":
                self.emit_line(self.routine_signature(node, prototype=True) + ";")
        if any(isinstance(n, dict) and str(n.get("op", "")).lower() == "routine" for n in self.program.nodes):
            self.emit_line()
        # constants
        for node in self.program.nodes:
            if isinstance(node, dict) and str(node.get("op", "")).lower() == "const":
                self.emit_const(node)
        if any(isinstance(n, dict) and str(n.get("op", "")).lower() == "const" for n in self.program.nodes):
            self.emit_line()
        # routines
        for node in self.program.nodes:
            if not isinstance(node, dict):
                continue
            op = str(node.get("op", "")).lower()
            if op == "routine":
                self.emit_routine(node)
                self.emit_line()
            elif op in {"impl", "const"}:
                continue
            else:
                self._refuse(f"top-level {op}: the C backend runs routines and constants only")
                self._toplevel_refusals = getattr(self, "_toplevel_refusals", []) + list(self._pending)
                self._pending = []
        self.emit_c_main()
        if getattr(self, "_toplevel_refusals", None):
            # dev10: a refusal outside any routine stops main before it starts
            for i, line in enumerate(self.lines):
                if line.startswith("int main("):
                    self.lines[i + 1:i + 1] = ["    p42_unresolved(" + self.c_string(w) + ");" for w in self._toplevel_refusals]
                    break
        return "\n".join(self.lines).rstrip() + "\n"

    def safe_comment(self, text: Any) -> str:
        return str(text).replace("/*", "/ *").replace("*/", "* /").replace("\n", " ")

    def c_name(self, value: Any, fallback: str = "p42_value") -> str:
        s = str(value if value is not None and value != "" else fallback)
        s = re.sub(r"[^0-9A-Za-z_]", "_", s)
        if not s:
            s = fallback
        if s[0].isdigit():
            s = "_" + s
        if s in self.C_KEYWORDS:
            s = s + "_"
        return s

    def c_func_name(self, value: Any) -> str:
        name = self.c_name(value, "routine")
        if name == "main":
            return "p42_user_main"
        return name

    def c_string(self, value: Any) -> str:
        return json.dumps(str(value))

    def _emit_embedded_spec_comments(self) -> None:
        try:
            import base64, gzip
            payload = json.dumps(self.program.spec, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
            encoded = base64.b64encode(gzip.compress(payload, mtime=0)).decode("ascii")
            self.emit_line("/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN")
            for i in range(0, len(encoded), 72):
                self.emit_line(encoded[i:i+72])
            self.emit_line("PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */")
            self.emit_line()
        except Exception as exc:
            self.diagnostics.warn(f"failed to embed Plan42 spec in C output: {exc}")

    def emit_runtime_helpers(self) -> None:
        self.emit_line("#if defined(__GNUC__) || defined(__clang__)")
        self.emit_line("#define P42_UNUSED __attribute__((unused))")
        self.emit_line("#else")
        self.emit_line("#define P42_UNUSED")
        self.emit_line("#endif")
        self.emit_line("typedef struct { const char **data; size_t len; } p42_str_list;")
        self.emit_line("static void p42_unresolved(const char *what) { printf(\"Plan42 unresolved C implementation: %s\\n\", what); fflush(stdout); exit(99); }")
        self.emit_line("static inline void p42_abort(const char *msg) { fputs(msg ? msg : \"Plan42 C runtime abort\", stderr); fputc('\\n', stderr); exit(42); }")
        self.emit_line("static inline const char *p42_arg(int argc, char **argv, int idx, const char *fallback) { return (idx >= 0 && idx < argc && argv[idx]) ? argv[idx] : fallback; }")
        self.emit_line("static inline long p42_parse_long(const char *s) { char *end = NULL; errno = 0; long v = strtol(s ? s : \"0\", &end, 10); if (errno || (end && *end)) p42_abort(\"invalid integer argument\"); return v; }")
        self.emit_line("static inline bool p42_streq(const char *a, const char *b) { return strcmp(a ? a : \"\", b ? b : \"\") == 0; }")
        self.emit_line("static inline bool p42_str_in(const char *item, const char **items, size_t len) { for (size_t i = 0; i < len; i++) if (p42_streq(item, items[i])) return true; return false; }")
        self.emit_line("static inline long p42_checked_add(long a, long b) {")
        self.emit_line("#if defined(__GNUC__) || defined(__clang__)")
        self.emit_line("    long r; if (__builtin_add_overflow(a, b, &r)) p42_abort(\"checked add overflow\"); return r;")
        self.emit_line("#else")
        self.emit_line("    if ((b > 0 && a > LONG_MAX - b) || (b < 0 && a < LONG_MIN - b)) p42_abort(\"checked add overflow\"); return a + b;")
        self.emit_line("#endif")
        self.emit_line("}")
        self.emit_line("static inline long p42_checked_sub(long a, long b) {")
        self.emit_line("#if defined(__GNUC__) || defined(__clang__)")
        self.emit_line("    long r; if (__builtin_sub_overflow(a, b, &r)) p42_abort(\"checked sub overflow\"); return r;")
        self.emit_line("#else")
        self.emit_line("    if ((b < 0 && a > LONG_MAX + b) || (b > 0 && a < LONG_MIN + b)) p42_abort(\"checked sub overflow\"); return a - b;")
        self.emit_line("#endif")
        self.emit_line("}")
        self.emit_line("static inline long p42_checked_mul(long a, long b) {")
        self.emit_line("#if defined(__GNUC__) || defined(__clang__)")
        self.emit_line("    long r; if (__builtin_mul_overflow(a, b, &r)) p42_abort(\"checked mul overflow\"); return r;")
        self.emit_line("#else")
        self.emit_line("    if (a == 0 || b == 0) return 0; if (a == LONG_MIN && b == -1) p42_abort(\"checked mul overflow\"); if (b == LONG_MIN && a == -1) p42_abort(\"checked mul overflow\");")
        self.emit_line("    if (a > 0) { if (b > 0) { if (a > LONG_MAX / b) p42_abort(\"checked mul overflow\"); } else { if (b < LONG_MIN / a) p42_abort(\"checked mul overflow\"); } }")
        self.emit_line("    else { if (b > 0) { if (a < LONG_MIN / b) p42_abort(\"checked mul overflow\"); } else { if (a != 0 && b < LONG_MAX / a) p42_abort(\"checked mul overflow\"); } } return a * b;")
        self.emit_line("#endif")
        self.emit_line("}")
        self.emit_line("static inline long p42_checked_div(long a, long b) { if (b == 0) p42_abort(\"division by zero\"); return a / b; }")
        self.emit_line("static inline long p42_checked_mod(long a, long b) { if (b == 0) p42_abort(\"modulo by zero\"); return a % b; }")
        self.emit_line("static inline void p42_puts_safe(const char *s) { fputs(s ? s : \"\", stdout); fputc('\\n', stdout); }")

    def c_type(self, typ: Any) -> str:
        t = canonical_type_name(typ)
        if t == "int": return "long"
        if t == "float": return "double"
        if t == "bool": return "bool"
        if t == "list": return "p42_str_list"
        if t == "dict": return "void *"
        return "const char *"

    def default_for_type(self, typ: Any) -> str:
        t = canonical_type_name(typ)
        if t == "int": return "0"
        if t == "float": return "0.0"
        if t == "bool": return "false"
        if t == "list": return "(p42_str_list){NULL, 0}"
        if t == "dict": return "NULL"
        return "\"\""

    def infer_type(self, value: Any) -> str:
        if isinstance(value, dict):
            op = str(value.get("op", "")).lower()
            if op == "literal":
                declared = canonical_type_name(value.get("type"))
                if declared: return declared
                v = value.get("value")
                if isinstance(v, bool): return "bool"
                if isinstance(v, int): return "int"
                if isinstance(v, float): return "float"
                if isinstance(v, list): return "list"
                if isinstance(v, dict): return "dict"
                if v is None: return "str"
                return "str"
            if op == "var":
                return self.var_types.get(str(value.get("name")), canonical_type_name(value.get("type")) or "str")
            if op in {"add", "sub", "mul", "div", "mod", "len"}: return "int"
            if op in {"eq", "neq", "lt", "lte", "gt", "gte", "and", "or", "not", "in"}: return "bool"
            if op in {"concat", "format", "index", "slice"}: return "str"
            if op == "cast": return canonical_type_name(value.get("to")) or self.infer_type(value.get("expr"))
            if op in {"list", "tuple", "set", "range"}: return "list"
            return "str"
        if isinstance(value, bool): return "bool"
        if isinstance(value, int): return "int"
        if isinstance(value, float): return "float"
        if isinstance(value, list): return "list"
        if isinstance(value, str):
            # dev21: a bare name is a variable.  It was typed "str", so a
            # whole number was printed with fputs.
            return self.var_types.get(value, self.var_types.get(self.c_name(value), "str"))
        return "str"

    NUMERIC_USE = {"add", "sub", "mul", "div", "mod", "floordiv", "pow", "trunc_div", "trunc_mod", "lt", "lte", "gt", "gte", "eq", "neq"}

    def numeric_params(self, node: dict[str, Any]) -> dict[str, str]:
        """dev21: parameters with no declared type that the body uses as
        numbers (an operand beside a number).  They were typed const char *
        and compared with numbers."""
        cached = getattr(self, "_numeric_params", None)
        if cached is None:
            cached = self._numeric_params = {}
        if id(node) in cached:
            return cached[id(node)]
        declared = node.get("param_types") if isinstance(node.get("param_types"), dict) else {}
        open_ = {str(p) for p in (node.get("params") or []) if str(p) not in declared}
        found: dict[str, str] = {}

        def name_of(v: Any) -> Optional[str]:
            if isinstance(v, str):
                return v
            if isinstance(v, dict) and str(v.get("op", "")).lower() == "var":
                return str(v.get("name", ""))
            return None

        def number(v: Any) -> Optional[str]:
            if isinstance(v, bool):
                return None
            if isinstance(v, (int, float)):
                return "float" if isinstance(v, float) else "int"
            if isinstance(v, dict):
                op = str(v.get("op", "")).lower()
                if op == "literal" and not isinstance(v.get("value"), bool) and isinstance(v.get("value"), (int, float)):
                    return "float" if isinstance(v.get("value"), float) else "int"
                if op in {"add", "sub", "mul", "mod", "floordiv", "trunc_div", "trunc_mod", "len"}:
                    return "int"
            n = name_of(v)
            return found.get(n) if n else None

        def walk(v: Any) -> None:
            if isinstance(v, list):
                for x in v:
                    walk(x)
            elif isinstance(v, dict):
                if str(v.get("op", "")).lower() in self.NUMERIC_USE:
                    left, right = v.get("left"), v.get("right")
                    for a, b in ((left, right), (right, left)):
                        n = name_of(a)
                        kind = number(b)
                        if n in open_ and kind and found.get(n) != "float":
                            found[n] = kind
                for x in v.values():
                    if isinstance(x, (dict, list)):
                        walk(x)

        walk(node.get("body"))
        walk(node.get("body"))                   # a second pass: a parameter beside another now known
        cached[id(node)] = found
        return found

    def emit_const(self, node: dict[str, Any]) -> None:
        name = self.c_name(node.get("name", "CONST"))
        value = node.get("value", {"op":"literal", "value":""})
        if not isinstance(value, dict):
            value = {"op": "literal", "value": value}   # dev10: "hello" was read as a variable
        typ = canonical_type_name(node.get("type")) or self.infer_type(value)
        self.var_types[str(node.get("name", name))] = typ
        if typ == "list":
            vals = []
            if isinstance(value, dict) and str(value.get("op", "")).lower() == "literal" and isinstance(value.get("value"), list):
                vals = value.get("value")
            arr = name + "_DATA"
            self.emit_line(f"static P42_UNUSED const char *{arr}[] = {{{', '.join(self.c_string(v) for v in vals)}}};")
            self.emit_line(f"static P42_UNUSED const p42_str_list {name} = {{{arr}, sizeof({arr}) / sizeof({arr}[0])}};")
        else:
            self.emit_line(f"static P42_UNUSED const {self.c_type(typ)} {name} = {self.expr(value)};")

    def routine_signature(self, node: dict[str, Any], *, prototype: bool = False) -> str:
        name = self.c_func_name(node.get("name", "routine"))
        params = node.get("params") if isinstance(node.get("params"), list) else []
        ptypes = node.get("param_types") if isinstance(node.get("param_types"), dict) else {}
        rendered = []
        numeric = self.numeric_params(node)          # dev21
        for p in params:
            typ = canonical_type_name(ptypes.get(str(p))) or numeric.get(str(p)) or self.var_types.get(str(p), "str")
            rendered.append(f"{self.c_type(typ)} {self.c_name(p)}")
        return f"static void {name}({', '.join(rendered) if rendered else 'void'})"

    def emit_routine(self, node: dict[str, Any]) -> None:
        self.current_function = str(node.get("name", "routine"))
        for p in node.get("params") or []:           # dev24: before the signature, which the
            self.var_types.pop(str(p), None)         # prototype wrote with no types carried over
        self.emit_line(self.routine_signature(node) + " {")
        self.indent += 1
        why = v14.routine_refusal(node, "c") or self.c_refusal(node)        # dev21; dev24
        if why:
            # the routine refuses when called; its body is not written (it
            # used the parameters in ways C cannot type)
            self.emit_line("p42_unresolved(" + self.c_string(why) + ");")
            self.diagnostics.unresolved_impls.append("v16:" + why)
            self.indent -= 1
            self.emit_line("}")
            self.current_function = ""
            return
        ptypes = node.get("param_types") if isinstance(node.get("param_types"), dict) else {}
        for p in node.get("params") or []:           # dev21: a name typed by another routine does not carry over
            self.var_types.pop(str(p), None)
        for p, t in self.numeric_params(node).items():
            self.var_types[str(p)] = t
        for p, t in ptypes.items():
            self.var_types[str(p)] = canonical_type_name(t) or "str"
        self.emit_block(node_list(node.get("body")))
        self.indent -= 1
        self.emit_line("}")
        self.current_function = ""

    def c_refusal(self, node: dict[str, Any]) -> Optional[str]:
        """dev24: what this target does not write, so a routine that uses it
        refuses when called.  It wrote C that did not compile: a file-scope
        variable declared where the routines cannot see it (global_mutation.c),
        and a function-pointer parameter typed as text (fn_callback.c)."""
        shared = self.module_vars()
        found: list[str] = []

        def walk(v: Any) -> None:
            if isinstance(v, list):
                for x in v:
                    walk(x)
            elif isinstance(v, dict):
                op = str(v.get("op", "")).lower()
                if op in {"invoke", "func_ref"}:
                    found.append("function pointers have no form in the C target")
                for x in v.values():
                    walk(x)
            elif isinstance(v, str) and v in shared:
                found.append(f"file-scope variable {v} has no form in the C target")
        walk(node.get("body"))
        return found[0] if found else None

    def emit_c_main(self) -> None:
        main_node = self.entry_node(any_case=True)   # dev23 (1.8): spec.entry
        self.emit_line("int main(int argc, char **argv) {")
        self.indent += 1
        self.emit_line("(void)argc;")
        self.emit_line("(void)argv;")
        if main_node is not None:
            args = []
            params = main_node.get("params") if isinstance(main_node.get("params"), list) else []
            ptypes = main_node.get("param_types") if isinstance(main_node.get("param_types"), dict) else {}
            for idx, p in enumerate(params, start=1):
                cname = self.c_name("arg_" + str(p))
                typ = canonical_type_name(ptypes.get(str(p))) or self.var_types.get(str(p), "str")
                if typ == "int":
                    self.emit_line(f"long {cname} = p42_parse_long(p42_arg(argc, argv, {idx}, \"0\"));")
                elif typ == "float":
                    self.emit_line(f"double {cname} = atof(p42_arg(argc, argv, {idx}, \"0\"));")
                elif typ == "bool":
                    self.emit_line(f"bool {cname} = !p42_streq(p42_arg(argc, argv, {idx}, \"\"), \"\");")
                elif typ == "list":
                    self.emit_line(f"p42_str_list {cname} = {{(const char **)(argv + {idx}), (argc > {idx}) ? (size_t)(argc - {idx}) : 0}};")
                else:
                    self.emit_line(f"const char *{cname} = p42_arg(argc, argv, {idx}, \"\");")
                args.append(cname)
            self.emit_line(f"{self.c_func_name('main')}({', '.join(args)});")
        self.emit_line("return 0;")
        self.indent -= 1
        self.emit_line("}")

    def emit_block(self, nodes: list[dict[str, Any]]) -> None:
        if not nodes:
            self.emit_line("/* empty Plan42 block */")
            return
        before = len(self.lines)
        for i, node in enumerate(nodes):
            self._refused_here = False
            self.emit_node(node)
            if self._refused_here and i < len(nodes) - 1:
                # dev21: p42_unresolved does not return, so the rest of this
                # block is not reached.  It is not written: it may use what
                # the refused statement would have set, in ways that do not
                # compile.
                self.emit_line(f"/* not reached: {len(nodes) - 1 - i} more statement(s) of this block are not written */")
                break
        self._refused_here = False
        if len(self.lines) == before:
            self.emit_line("/* empty Plan42 block */")

    # ---------------------------------------------------------------- dev10
    # Fail closed: the dev1-dev9 C backend lowered what it could not carry to
    # a comment or a default value ("" or 0) -- a call inside an expression,
    # a return value, a dict index, a format outside output -- so programs
    # printed wrong output with rc 0.  Now each such point records a refusal;
    # the statement that holds it is preceded by p42_unresolved(...), which
    # prints a message and exits 99, and target_compatibility reports it high.
    def _refuse(self, what: str) -> None:
        if not hasattr(self, "refusals"):
            self.refusals = []
        if not hasattr(self, "_pending"):
            self._pending = []
        self.refusals.append((what.split(":", 1)[0].strip(), what))
        self._pending.append(what)
        self.diagnostics.unresolved_impls.append(what)

    def emit_node(self, node: dict[str, Any]) -> None:
        if v14.annotation_only(node):        # dev22 (1.7): x: T binds nothing
            return
        outer = getattr(self, "_pending", None)
        self._pending = []
        before = len(self.lines)
        self._emit_node_core(node)
        if self._pending:
            pad = "    " * self.indent
            stop = [pad + "p42_unresolved(" + self.c_string(w) + ");" for w in dict.fromkeys(self._pending)]
            keep: list[str] = []
            if str(node.get("op", "")).lower() == "declare":
                typ = self.var_types.get(str(node.get("name")), "str")
                keep = [pad + f"{self.c_type(typ)} {self.c_name(node.get('name', 'value'))} = {self.default_for_type(typ)};"]
            if str(node.get("op", "")).lower() == "unpack":
                # dev21: the names it would bind are still declared, so that
                # what follows compiles (it is not reached)
                for t in node.get("targets") or []:
                    if isinstance(t, str) and t not in self.var_types:
                        self.var_types[t] = "str"
                        keep.append(pad + f"{self.c_type('str')} {self.c_name(t)} = {self.default_for_type('str')};")
            self.lines[before:] = stop + keep
            self._refused_here = True                 # dev21: see emit_block
        self._pending = outer if outer is not None else []

    def _emit_node_core(self, node: dict[str, Any]) -> None:
        op = str(node.get("op", "")).lower()
        self.diagnostics.emitted_nodes += 1
        # dev19: 1.4 statements and library calls have no C form in this backend
        if op in v14.STATEMENT_OPS or (op == "for_each" and node.get("vars")) \
                or (op == "impl_use" and str(node.get("name", "")) in v14.LIBRARY):
            self._refuse(f"{op}: no C form in this backend")
            return
        if op == "output" and (node.get("stream", "stdout") != "stdout" or node.get("newline", True) is False):
            self._refuse("output to standard error or without a line end: no C form in this backend")   # dev25 (1.9)
            return
        if op == "const":
            self.emit_line(f"/* const {self.safe_comment(node.get('name'))} already emitted at file scope */")
        elif op == "declare":
            name = self.c_name(node.get("name", "value"))
            typ = canonical_type_name(node.get("type")) or self.infer_type(node.get("value", node.get("expr")))
            self.var_types[str(node.get("name", name))] = typ
            value = node.get("value", node.get("expr"))
            self.emit_line(f"{self.c_type(typ)} {name} = {self.expr(value) if value is not None else self.default_for_type(typ)};")
        elif op == "assign":
            target = node.get("target", node.get("name", "value"))
            if not isinstance(target, str):
                self._refuse("assign to an index or attribute: no C form in this backend")
                return
            self.emit_line(f"{self.c_name(target)} = {self.expr(node.get('expr', node.get('value')))};")
        elif op == "return":
            if node.get("expr") is not None or node.get("value") is not None:
                self._refuse("return value: C routines are void in this backend")
            self.emit_line("return;")
        elif op == "output":
            self.emit_output(node.get("expr", node.get("value")))
        elif op in {"noop", "pass"}:
            self.emit_line("/* noop */")
        elif op == "assert":
            cond = self.cond_expr(node.get("cond", node.get("expr", {"op":"literal","value":True})))
            msg = node.get("message", {"op":"literal", "value":"Plan42 assertion failed"})
            self.emit_line(f"if (!({cond})) p42_abort({self.expr(msg)});")
        elif op == "if":
            self.emit_if(node)
        elif op == "while":
            self.emit_line(f"while ({self.cond_expr(node.get('cond'))}) {{")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("}")
        elif op == "until":
            self.emit_line(f"while (!({self.cond_expr(node.get('cond'))})) {{")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("}")
        elif op == "for_range":
            self.emit_for_range(node)
        elif op == "for_each":
            self.emit_for_each(node)
        elif op == "break":
            self.emit_line("break;")
        elif op == "continue":
            self.emit_line("continue;")
        elif op in {"match", "select"}:
            self.emit_match(node)
        elif op == "impl_use":
            name = str(node.get("name", ""))
            if name in self.program.routines:
                args = ", ".join(self.expr(a) for a in node.get("args", []))
                self.emit_line(f"{self.c_func_name(name)}({args});")
            else:
                self._refuse(f"impl_use: {name} has no C implementation")
        elif op in {"try", "raise", "with", "import", "delete", "expr", "struct", "module"}:
            if op == "module":
                self.emit_block(node_list(node.get("body")))
            elif op == "raise":
                self.emit_line(f"p42_abort({self.expr(node.get('message', node.get('expr', {'op':'literal','value':'Plan42 raise'})))});")
                self.diagnostics.warn("C target lowered raise to p42_abort")
            elif op == "expr" and isinstance(node.get("expr"), dict) and str(node["expr"].get("op", "")).lower() == "call" \
                    and str(node["expr"].get("routine", node["expr"].get("name", ""))) in self.program.routines:
                call = node["expr"]
                args = ", ".join(self.expr(a) for a in (call.get("args") or []))
                self.emit_line(f"{self.c_func_name(call.get('routine', call.get('name')))}({args});")
            else:
                self._refuse(f"{op}: no C form in this backend")
        else:
            self._refuse(f"{op}: no C form in this backend")

    def emit_if(self, node: dict[str, Any]) -> None:
        self.emit_line(f"if ({self.cond_expr(node.get('cond'))}) {{")
        self.indent += 1
        self.emit_block(node_list(node.get("then")) or node_list(node.get("body")))
        self.indent -= 1
        for branch in node_list(node.get("elif")):
            self.emit_line(f"}} else if ({self.cond_expr(branch.get('cond'))}) {{")
            self.indent += 1
            self.emit_block(node_list(branch.get("body")))
            self.indent -= 1
        else_body = node_list(node.get("else")) or node_list(node.get("else_body"))
        if else_body:
            self.emit_line("} else {")
            self.indent += 1
            self.emit_block(else_body)
            self.indent -= 1
        self.emit_line("}")

    def emit_for_range(self, node: dict[str, Any]) -> None:
        var = self.c_name(node.get("var", "i"))
        start = self.expr(node.get("from", {"op":"literal", "value":0}))
        stop = self.expr(node.get("to", {"op":"literal", "value":0}))
        step = self.expr(node.get("step", {"op":"literal", "value":1}))
        step_name = self.c_name(f"p42_step_{self.tmp_counter}")
        self.tmp_counter += 1
        self.emit_line(f"long {step_name} = {step};")
        self.emit_line(f"if ({step_name} == 0) p42_abort(\"for_range step must not be zero\");")
        self.emit_line(f"for (long {var} = {start}; ({step_name} > 0) ? ({var} < ({stop})) : ({var} > ({stop})); {var} = p42_checked_add({var}, {step_name})) {{")
        self.indent += 1
        self.var_types[var] = "int"
        self.emit_block(node_list(node.get("body")))
        self.indent -= 1
        self.emit_line("}")

    def emit_for_each(self, node: dict[str, Any]) -> None:
        var = self.c_name(node.get("var", node.get("item", "item")))
        coll = node.get("iter_expr", node.get("in", {"op":"literal", "value":[]}))
        vals = None
        if isinstance(coll, dict) and str(coll.get("op", "")).lower() == "literal" and isinstance(coll.get("value"), list):
            vals = [str(v) for v in coll.get("value")]
        if vals is not None:
            arr = self.c_name(f"p42_list_{self.list_counter}")
            self.list_counter += 1
            self.emit_line(f"static P42_UNUSED const char *{arr}[] = {{{', '.join(self.c_string(v) for v in vals)}}};")
            self.emit_line(f"for (size_t {arr}_i = 0; {arr}_i < sizeof({arr}) / sizeof({arr}[0]); {arr}_i++) {{")
            self.indent += 1
            self.emit_line(f"const char *{var} = {arr}[{arr}_i];")
            self.var_types[var] = "str"
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("}")
            return
        if isinstance(coll, str):
            coll = {"op": "var", "name": coll}
        if isinstance(coll, dict) and str(coll.get("op", "")).lower() == "var":
            if self.infer_type(coll) != "list":      # dev21: .len and .data were written on a const char *
                self._refuse("for_each over a variable this backend does not know to be a list: no C form")
                return
            cname = self.c_name(coll.get("name", "items"))
            self.emit_line(f"for (size_t {cname}_i = 0; {cname}_i < {cname}.len; {cname}_i++) {{")
            self.indent += 1
            self.emit_line(f"const char *{var} = {cname}.data[{cname}_i];")
            self.var_types[var] = "str"
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("}")
            return
        self._refuse("for_each over a computed collection: no C form in this backend")

    def emit_match(self, node: dict[str, Any]) -> None:
        expr_value = node.get("expr", node.get("value"))
        arms = node.get("arms") if isinstance(node.get("arms"), list) else []
        if arms and expr_value is not None:
            first = True
            for arm in arms:
                if not isinstance(arm, dict):
                    continue
                pat = arm.get("pattern")
                if pat is None:
                    self.emit_line("else {" if not first else "{")
                else:
                    prefix = "if" if first else "else if"
                    self.emit_line(f"{prefix} (p42_streq({self.expr(expr_value)}, {self.c_string(pat)})) {{")
                first = False
                self.indent += 1
                self.emit_block(node_list(arm.get("body")))
                self.indent -= 1
                self.emit_line("}")
            return
        self._refuse("match form: no C form in this backend")

    def emit_output(self, value: Any) -> None:
        if isinstance(value, dict) and str(value.get("op", "")).lower() == "format":
            fmt, args = self.printf_for_format(value)
            self.emit_line(f"printf({self.c_string(fmt + chr(10))}{', ' if args else ''}{', '.join(args)});")
            return
        if isinstance(value, dict) and str(value.get("op", "")).lower() == "concat":
            parts = value.get("args") if isinstance(value.get("args"), list) else [value.get("left"), value.get("right")]
            for part in parts:
                self.emit_printf_part(part)
            self.emit_line("fputc('\\n', stdout);")
            return
        value = self.text_source(value)
        typ = self.infer_type(value)
        if typ in {"list", "dict"}:                  # dev21: it was passed to fputs
            self._refuse(f"output of a {typ}: no C form in this backend")
            return
        code = self.expr(value)
        if typ == "int":
            self.emit_line(f"printf(\"%ld\\n\", {code});")
        elif typ == "float":
            self.emit_line(f"printf(\"%g\\n\", {code});")
        elif typ == "bool":
            self.emit_line(f"p42_puts_safe(({code}) ? \"True\" : \"False\");")
        else:
            self.emit_line(f"p42_puts_safe({code});")

    def text_source(self, value: Any) -> Any:
        """dev21: cast(x, str) of a whole number or a boolean is printed as
        that number or boolean (it was passed to fputs as if it were text).
        The text of a float is refused: C's %g is not Python's str."""
        if isinstance(value, dict) and str(value.get("op", "")).lower() == "cast" and canonical_type_name(value.get("to")) == "str":
            inner = value.get("expr", value.get("value"))
            typ = self.infer_type(inner)
            if typ in {"int", "bool"}:
                return inner
            if typ == "float":
                self._refuse("text of a float: no C form in this backend")
        return value

    def emit_printf_part(self, value: Any) -> None:
        value = self.text_source(value)
        typ = self.infer_type(value)
        if typ in {"list", "dict"}:                  # dev21
            self._refuse(f"output of a {typ}: no C form in this backend")
            return
        code = self.expr(value)
        if typ == "int":
            self.emit_line(f"printf(\"%ld\", {code});")
        elif typ == "float":
            self.emit_line(f"printf(\"%g\", {code});")
        elif typ == "bool":
            self.emit_line(f"fputs(({code}) ? \"True\" : \"False\", stdout);")
        else:
            self.emit_line(f"fputs({code}, stdout);")

    def printf_for_format(self, node: dict[str, Any]) -> tuple[str, list[str]]:
        template = str(node.get("template", ""))
        args = node.get("args", {})
        ordered: list[tuple[str, Any]] = []
        if isinstance(args, dict):
            def repl(m):
                key = m.group(1)
                expr = args.get(key, {"op":"literal", "value":""})
                ordered.append((key, expr))
                typ = self.infer_type(expr)
                return "%ld" if typ == "int" else "%g" if typ == "float" else "%s"
            fmt = re.sub(r"\{([^{}]+)\}", repl, template)
        elif isinstance(args, list):
            fmt = template
            for idx, expr in enumerate(args):
                typ = self.infer_type(expr)
                spec = "%ld" if typ == "int" else "%g" if typ == "float" else "%s"
                fmt = fmt.replace("{" + str(idx) + "}", spec)
                ordered.append((str(idx), expr))
        else:
            fmt = template
        rendered_args = []
        for _, expr in ordered:
            typ = self.infer_type(expr)
            code = self.expr(expr)
            if typ == "bool":
                rendered_args.append(f"({code}) ? \"True\" : \"False\"")
            else:
                rendered_args.append(code)
        return fmt, rendered_args

    def expr(self, value: Any) -> str:
        if value is None:
            self._refuse("None: no C value in this backend")
            return "\"\""
        if isinstance(value, str):
            return self.c_name(value)
        if isinstance(value, bool):
            return "true" if value else "false"
        if isinstance(value, (int, float)):
            return str(value)
        if isinstance(value, list):
            self._refuse("list value: only for_each and in carry lists in C")
            return "(p42_str_list){NULL, 0}"
        if not isinstance(value, dict):
            return self.c_string(value)
        op = str(value.get("op", "")).lower()
        if op == "impl_use" and str(value.get("name", "")) in v14.LIBRARY:
            # dev19: the library table has no C implementation in this backend
            self._refuse(f"impl_use: {value.get('name')} has no C implementation")
            return "\"\""
        if op == "literal":
            v = value.get("value")
            if v is None:
                self._refuse("None: no C value in this backend")
                return "\"\""
            if isinstance(v, bool): return "true" if v else "false"
            if isinstance(v, (int, float)): return str(v)
            if isinstance(v, (list, dict)):
                self._refuse("list or dict value: only for_each and in carry lists in C")
                return "(p42_str_list){NULL, 0}"
            return self.c_string(v)
        if op == "nil":
            self._refuse("None: no C value in this backend")
            return "\"\""
        if op == "var":
            return self.c_name(value.get("name", "value"))
        if op == "cast":
            return self.cast_expr(value.get("expr"), value.get("to"))
        if op in {"add", "sub", "mul", "div", "mod"}:
            fn = {"add":"p42_checked_add", "sub":"p42_checked_sub", "mul":"p42_checked_mul", "div":"p42_checked_div", "mod":"p42_checked_mod"}[op]
            return f"{fn}({self.expr(value.get('left'))}, {self.expr(value.get('right'))})"
        if op in {"eq", "neq", "lt", "lte", "gt", "gte", "and", "or", "not", "in"}:
            return self.cond_expr(value)
        if op == "len":
            target = value.get("expr", value.get("value"))
            if isinstance(target, dict) and str(target.get("op", "")).lower() == "var":
                name = self.c_name(target.get("name", "value"))
                typ = self.var_types.get(str(target.get("name")), "")
                if typ == "list":
                    return f"(long){name}.len"
                return f"(long)strlen({name})"
            self._refuse("len of a computed value: no C form in this backend")
            return "0"
        if op == "ternary":
            return f"({self.cond_expr(value.get('cond'))} ? {self.expr(value.get('then', value.get('true')))} : {self.expr(value.get('else', value.get('false')))})"
        if op == "index":
            obj = value.get("obj", value.get("base"))
            idx = value.get("index")
            if isinstance(obj, dict) and str(obj.get("op", "")).lower() == "var" and self.var_types.get(str(obj.get("name"))) == "list":
                name = self.c_name(obj.get("name"))
                return f"(({self.expr(idx)} >= 0 && (size_t){self.expr(idx)} < {name}.len) ? {name}.data[{self.expr(idx)}] : (p42_abort(\"index out of bounds\"), \"\"))"
            self._refuse("index of a dict or computed value: no C form in this backend")
            return "\"\""
        if op == "format":
            self._refuse("format outside output: C strings are not built in this backend")
            return "\"\""
        if op == "concat":
            self._refuse("concat outside output: C strings are not built in this backend")
            return "\"\""
        if op == "call":
            self._refuse(f"call inside an expression: C routines are void in this backend ({value.get('routine', value.get('name'))})")
            return "\"\""
        if op == "impl_use":
            self._refuse(f"impl_use: {value.get('name')} has no C implementation")
            return "\"\""
        self._refuse(f"{op}: no C form in this backend")
        return self.default_for_type(self.infer_type(value))

    def cast_expr(self, expr: Any, to_type: Any) -> str:
        to = canonical_type_name(to_type)
        inner = self.expr(expr)
        if to == "int": return f"((long)({inner}))"
        if to == "float": return f"((double)({inner}))"
        if to == "bool": return f"(({inner}) ? true : false)"
        return inner

    def cond_expr(self, value: Any) -> str:
        if isinstance(value, bool):
            return "true" if value else "false"
        if not isinstance(value, dict):
            return f"({self.expr(value)} != 0)" if isinstance(value, (int, float)) else f"!p42_streq({self.expr(value)}, \"\")"
        op = str(value.get("op", "")).lower()
        if op == "literal":
            v = value.get("value")
            if isinstance(v, bool): return "true" if v else "false"
            if isinstance(v, (int, float)): return f"({v} != 0)"
            return f"!p42_streq({self.c_string(v or '')}, \"\")"
        if op == "var":
            name = str(value.get("name", "value"))
            typ = self.var_types.get(name, canonical_type_name(value.get("type")) or "str")
            code = self.c_name(name)
            if typ == "bool": return code
            if typ in {"int", "float"}: return f"({code} != 0)"
            return f"!p42_streq({code}, \"\")"
        if op in {"eq", "neq"}:
            left, right = value.get("left"), value.get("right")
            if self.infer_type(left) == "str" or self.infer_type(right) == "str":
                cmp = f"p42_streq({self.expr(left)}, {self.expr(right)})"
                return f"!({cmp})" if op == "neq" else cmp
            return f"({self.expr(left)} {'!=' if op == 'neq' else '=='} {self.expr(right)})"
        if op in {"lt", "lte", "gt", "gte"}:
            sym = {"lt":"<", "lte":"<=", "gt":">", "gte":">="}[op]
            return f"({self.expr(value.get('left'))} {sym} {self.expr(value.get('right'))})"
        if op == "and": return f"({self.cond_expr(value.get('left'))} && {self.cond_expr(value.get('right'))})"
        if op == "or": return f"({self.cond_expr(value.get('left'))} || {self.cond_expr(value.get('right'))})"
        if op == "not": return f"!({self.cond_expr(value.get('value', value.get('expr')))})"
        if op == "in":
            item = value.get("item", value.get("left"))
            coll = value.get("collection", value.get("right"))
            if isinstance(coll, dict) and str(coll.get("op", "")).lower() == "literal" and isinstance(coll.get("value"), list):
                vals = [str(v) for v in coll.get("value")]
                arr = "(const char *[]){" + ", ".join(self.c_string(v) for v in vals) + "}"
                return f"p42_str_in({self.expr(item)}, {arr}, {len(vals)})"
            if isinstance(coll, dict) and str(coll.get("op", "")).lower() == "var":
                name = self.c_name(coll.get("name", "items"))
                return f"p42_str_in({self.expr(item)}, {name}.data, {name}.len)"
            self._refuse("in on a computed collection: no C form in this backend")
            return "false"
        if op in {"is", "is_not", "ternary", "call", "index", "len", "method", "attribute", "new"}:
            return f"!p42_streq({self.expr(value)}, \"\")"
        if op in {"add", "sub", "mul", "div", "mod", "pow", "floordiv"}:
            return f"({self.expr(value)} != 0)"
        if op in {"concat", "format"}:
            return f"!p42_streq({self.expr(value)}, \"\")"
        self._refuse(f"{op} as a condition: no C form in this backend")
        return "false"


class CppBackend(UnsupportedBackend):
    language = "cpp"
    file_extension = ".cpp"


class JavaBackend(UnsupportedBackend):
    language = "java"
    file_extension = ".java"


class BashBackend(Backend):
    """Bash 4+ backend (dev10 rewrite).

    Architecture: Tom Dyer.  dev10 code: Claude (Opus 5.5).  The dev1-dev9
    backend (ChatGPT) lowered most nodes to comments or empty strings: a call
    inside an expression became "", main was never called, parameters were
    never bound, so every reference case printed nothing with rc 0.

    Value model: every value is one shell word (text or an integer).  Lists
    exist only as literal sequences for for_each and `in`.  Anything else --
    list values, dictionaries, objects, methods, lambdas, comprehensions,
    try/except, with, import, float division -- is refused loudly: the
    generated script calls p42_unresolved, which prints a message and exits
    99, and target_compatibility reports it as high.

    Calls: a routine leaves its result in __p42_ret and returns 0.  A call
    inside an expression is hoisted into the statements before it (no
    subshell, so exit and assignments behave), its result copied into a
    local temporary.  Conditions that need hoisted work (a call, a ternary,
    a short-circuit and/or with a call on the right) are evaluated into a
    temporary by nested if statements, so evaluation order and short-circuit
    match Python.  while loops re-evaluate such a condition on every pass.
    """

    language = "bash"
    file_extension = ".sh"

    ARITH = {"add": "+", "sub": "-", "mul": "*", "pow": "**"}
    COMPARE = {"lt": "-lt", "lte": "-le", "gt": "-gt", "gte": "-ge"}

    def __init__(self, program: Plan42Program, *, include_runtime: str = "auto") -> None:
        super().__init__(program, include_runtime=include_runtime)
        self.temp_counter = 0
        self.in_routine = False
        self.refusals: list[tuple[str, str]] = []

    # ------------------------------------------------------------------ driver
    def compile(self) -> str:
        self.program.validate()
        self.lines = []
        self.emit_line("#!/usr/bin/env bash")
        self.emit_line("# Generated from Plan42 by plan42c.py (Bash backend, dev10)")
        self.emit_line("set -uo pipefail")
        self.emit_line()
        self._emit_embedded_spec_comments()
        self._emit_runtime()
        has_main = False
        for node in self.program.nodes:
            op = str(node.get("op", "")).lower()
            if op == "impl":
                self._emit_impl(node)
                continue
            if op == "routine" and node is self.entry_node() and node.get("name") == "main":    # dev23 (1.8)
                has_main = True
            self.emit_node(node)
            if op == "routine":
                self.emit_line()
        if has_main:
            self.emit_line('main "$@"')
            self.emit_line("exit 0")
        return "\n".join(self.lines).rstrip() + "\n"

    def _emit_embedded_spec_comments(self) -> None:
        try:
            import base64, gzip
            payload = json.dumps(self.program.spec, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
            encoded = base64.b64encode(gzip.compress(payload, mtime=0)).decode("ascii")
            self.emit_line("# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN")
            for i in range(0, len(encoded), 76):
                self.emit_line("# " + encoded[i:i+76])
            self.emit_line("# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END")
            self.emit_line()
        except Exception as exc:
            self.diagnostics.warn(f"failed to embed Plan42 spec in Bash output: {exc}")

    def _emit_runtime(self) -> None:
        for line in BASH_RUNTIME.strip("\n").splitlines():
            self.emit_line(line)
        self.emit_line()

    # ------------------------------------------------------------- refusals
    def refuse(self, what: str) -> None:
        """Emit a loud refusal at this point of the script."""
        self.refusals.append((what.split(":", 1)[0].strip(), what))
        self.diagnostics.unresolved_impls.append(what)
        self.emit_line("p42_unresolved " + self.quote(what))

    # --------------------------------------------------------------- words
    @staticmethod
    def quote(text: Any) -> str:
        s = str(text)
        return "'" + s.replace("'", "'\"'\"'") + "'"

    def literal_word(self, value: Any) -> Optional[str]:
        if value is None:
            return "None"
        if value is True:
            return "True"
        if value is False:
            return "False"
        if isinstance(value, (int, float)):
            return str(value)
        if isinstance(value, str):
            return self.quote(value)
        return None   # list or dict: no Bash value

    def new_temp(self) -> str:
        self.temp_counter += 1
        return f"__p42_t{self.temp_counter}"

    def bind_temp(self, rhs: str) -> str:
        name = self.new_temp()
        self.emit_line(("local " if self.in_routine else "") + f"{name}={rhs}")
        return name

    def word(self, value: Any) -> str:
        """Lower an expression to one shell word, hoisting any work it needs
        into statements emitted before the caller's line."""
        if value is None:
            return "None"
        if isinstance(value, str):
            return '"${' + py_name(value) + '}"'
        if not isinstance(value, dict):
            w = self.literal_word(value)
            if w is None:
                self.refuse("list or dict value: Bash backend carries scalars only")
                return "''"
            return w
        op = str(value.get("op", "")).lower()
        if op == "literal":
            w = self.literal_word(value.get("value"))
            if w is None:
                self.refuse("list or dict value: Bash backend carries scalars only")
                return "''"
            return w
        if op == "nil":
            return "None"
        if op == "var":
            return '"${' + py_name(value.get("name", "_")) + '}"'
        if op in {"concat"}:
            parts = value.get("args") if isinstance(value.get("args"), list) else [value.get("left"), value.get("right")]
            return "".join(self.word(p) for p in parts) or "''"
        if op == "format":
            return self.format_word(value)
        if op == "add" and "text" in (self._static_kind(value.get("left")), self._static_kind(value.get("right"))):
            # text + text is a join; the value model cannot tell "2" from 2,
            # so the static kind decides first (node spec 7.5)
            return self.word(value.get("left")) + self.word(value.get("right"))
        if op == "add" and not (self._static_int(value.get("left")) and self._static_int(value.get("right"))):
            # Python's + is integer sum or text join, decided by the values
            a = self.bind_temp(self.word(value.get("left")))
            b = self.bind_temp(self.word(value.get("right")))
            self.emit_line(f'p42_add "${{{a}}}" "${{{b}}}"')
            return '"${' + self.bind_temp('"${__p42_ret}"') + '}"'
        if op in self.ARITH or op in {"mod", "floordiv"}:
            return '"$((' + self.arith(value) + '))"'
        if op == "div":
            self.refuse("div: Python true division gives a float; Bash arithmetic is integer only")
            return "''"
        if op == "cast":
            to = canonical_type_name(value.get("to"))
            inner = self.word(value.get("expr"))
            if to in {"str", ""}:
                return inner
            if to == "int":
                t = self.bind_temp(inner)
                self.emit_line(f'p42_int "${{{t}}}"')
                r = self.bind_temp('"${__p42_ret}"')
                return '"${' + r + '}"'
            if to == "bool":
                return self.bool_word(value.get("expr"), truthy=True)
            self.refuse(f"cast to {to}: no Bash form")
            return "''"
        if op in {"eq", "neq", "lt", "lte", "gt", "gte", "not", "and", "or", "in", "is", "is_not"}:
            return self.bool_word(value)
        if op == "ternary":
            t = self.new_temp()
            self.emit_line(("local " if self.in_routine else "") + f"{t}=''")
            cond = self.test(value.get("cond"))
            self.emit_line(f"if {cond}; then")
            self.indent += 1
            self.emit_line(f"{t}={self.word(value.get('then', value.get('true')))}")
            self.indent -= 1
            self.emit_line("else")
            self.indent += 1
            self.emit_line(f"{t}={self.word(value.get('else', value.get('false')))}")
            self.indent -= 1
            self.emit_line("fi")
            return '"${' + t + '}"'
        if op == "len":
            inner = self.word(value.get("expr", value.get("value")))
            t = self.bind_temp(inner)
            return '"${#' + t + '}"'
        if op == "index":
            coll = self.word(value.get("collection", value.get("obj")))
            key = self.word(value.get("key", value.get("index")))
            c = self.bind_temp(coll)
            k = self.bind_temp(key)
            self.emit_line(f'p42_str_index "${{{c}}}" "${{{k}}}"')
            return '"${' + self.bind_temp('"${__p42_ret}"') + '}"'
        if op == "slice":
            obj = self.bind_temp(self.word(value.get("obj", value.get("collection"))))
            lo = self.bind_temp(self.word(value.get("from")) if value.get("from") is not None else "''")
            hi = self.bind_temp(self.word(value.get("to")) if value.get("to") is not None else "''")
            self.emit_line(f'p42_str_slice "${{{obj}}}" "${{{lo}}}" "${{{hi}}}"')
            return '"${' + self.bind_temp('"${__p42_ret}"') + '}"'
        if op == "call":
            self.emit_call_statement(value)
            return '"${' + self.bind_temp('"${__p42_ret}"') + '}"'
        if op == "impl_use":
            self.emit_impl_use(value)
            return '"${' + self.bind_temp('"${__p42_ret}"') + '}"'
        if op == "range":
            self.refuse("range value: use for_range")
            return "''"
        self.refuse(f"{op}: no Bash form")
        return "''"

    def format_word(self, value: dict[str, Any]) -> str:
        template = str(value.get("template", ""))
        args = value.get("args", {})
        out: list[str] = []
        pos = 0
        for m in re.finditer(r"\{([A-Za-z_0-9][A-Za-z0-9_]*)\}", template):
            key = m.group(1)
            if isinstance(args, dict):
                if key not in args:
                    continue
                arg = args[key]
            elif isinstance(args, list) and key.isdigit() and int(key) < len(args):
                arg = args[int(key)]
            else:
                continue
            if m.start() > pos:
                out.append(self.quote(template[pos:m.start()]))
            out.append(self.word(arg))
            pos = m.end()
        if pos < len(template):
            out.append(self.quote(template[pos:]))
        return "".join(out) or "''"

    def _static_kind(self, value: Any) -> Optional[str]:
        """'int', 'text' or None (known only at run time)."""
        if self._static_int(value):
            return "int"
        if isinstance(value, dict):
            op = str(value.get("op", "")).lower()
            if op == "literal" and isinstance(value.get("value"), str):
                return "text"
            if op in {"concat", "format", "index", "slice"}:
                return "text"
            if op == "cast" and canonical_type_name(value.get("to")) == "str":
                return "text"
            if op == "add":
                kinds = {self._static_kind(value.get("left")), self._static_kind(value.get("right"))}
                if "text" in kinds:
                    return "text"
        return None

    def _static_int(self, value: Any) -> bool:
        if isinstance(value, str):
            return py_name(value) in getattr(self, "int_vars", set())
        if isinstance(value, dict):
            op = str(value.get("op", "")).lower()
            if op == "var":
                return py_name(value.get("name", "")) in getattr(self, "int_vars", set())
            if op == "literal":
                v = value.get("value")
                return isinstance(v, int) and not isinstance(v, bool)
            if op in {"sub", "mul", "pow", "mod", "floordiv", "len"}:
                return True
            if op == "add":
                return self._static_int(value.get("left")) and self._static_int(value.get("right"))
        return False

    def arith(self, value: Any) -> str:
        """Integer arithmetic text for $(( )).  Operands that are not
        arithmetic are hoisted words checked by p42_int (a non-integer stops
        the script instead of being read as a variable name)."""
        if isinstance(value, dict):
            op = str(value.get("op", "")).lower()
            if op == "literal" and isinstance(value.get("value"), int) and not isinstance(value.get("value"), bool):
                return str(value.get("value"))
            if op in self.ARITH:
                return f"({self.arith(value.get('left'))} {self.ARITH[op]} {self.arith(value.get('right'))})"
            if op in {"mod", "floordiv"}:
                # dev11: inline Python semantics (floor, divisor's sign);
                # a zero divisor is checked before the statement
                a = self.arith(value.get("left"))
                b = self.arith(value.get("right"))
                if not re.fullmatch(r"-?[1-9][0-9]*", b):
                    self.emit_line(f'(( {b} != 0 )) || p42_raise ZeroDivisionError "integer division or modulo by zero"')
                pymod = f"((({a}) % ({b}) + ({b})) % ({b}))"
                return pymod if op == "mod" else f"((({a}) - {pymod}) / ({b}))"
            if op == "literal" and isinstance(value.get("value"), float):
                self.refuse("float arithmetic: Bash arithmetic is integer only")
                return "0"
        name = None
        if isinstance(value, str):
            name = value
        elif isinstance(value, dict) and str(value.get("op", "")).lower() == "var":
            name = str(value.get("name", ""))
        if name is not None:
            # dev11: a variable operand is used in place, after one cheap
            # integer check per statement (skipped when the routine only ever
            # gives it integers); a function call per operand was too slow
            v = py_name(name)
            if v not in getattr(self, "int_vars", set()) and v not in getattr(self, "_guarded", set()):
                self.emit_line(f'[[ "${{{v}}}" =~ ^[+-]?[0-9]+$ ]] || p42_int "${{{v}}}"')
                self._guarded = getattr(self, "_guarded", set()) | {v}
            return "${" + v + "}"
        w = self.word(value)
        t = self.bind_temp(w)
        self.emit_line(f'p42_int "${{{t}}}"')
        return "${" + self.bind_temp('"${__p42_ret}"') + "}"

    # ------------------------------------------------------------ conditions
    def _needs_hoist(self, value: Any) -> bool:
        for _p, n in _walk_plan42(value):
            if str(n.get("op", "")).lower() in {"call", "impl_use", "ternary", "index", "slice", "len", "cast", "mod", "floordiv", "format", "concat"}:
                return True
        return False

    def test(self, value: Any) -> str:
        """A Bash test command for a Plan42 condition (Python truthiness).
        Any work it needs is hoisted before the caller's line; and/or keep
        Python's short-circuit by evaluating into a temporary."""
        if isinstance(value, dict):
            op = str(value.get("op", "")).lower()
            if op in {"and", "or"} and self._needs_hoist(value.get("right")):
                t = self.bool_temp(value)
                return f'[[ "${{{t}}}" == True ]]'
            if op == "and":
                return f"{{ {self.test(value.get('left'))} && {self.test(value.get('right'))}; }}"
            if op == "or":
                return f"{{ {self.test(value.get('left'))} || {self.test(value.get('right'))}; }}"
            if op == "not":
                return f"! {self.test(value.get('value', value.get('expr')))}"
            if op in {"eq", "is"}:
                return f"[[ {self.word(value.get('left'))} == {self.word(value.get('right'))} ]]"
            if op in {"neq", "is_not"}:
                return f"[[ {self.word(value.get('left'))} != {self.word(value.get('right'))} ]]"
            if op in self.COMPARE:
                return f"(( {self.arith(value.get('left'))} {({'lt':'<','lte':'<=','gt':'>','gte':'>='})[op]} {self.arith(value.get('right'))} ))"
            if op == "in":
                item = self.word(value.get("item", value.get("left")))
                coll = value.get("collection", value.get("right"))
                if isinstance(coll, dict) and str(coll.get("op", "")).lower() in {"literal", "list", "tuple", "set"}:
                    items = coll.get("value") if str(coll.get("op")).lower() == "literal" else coll.get("items")
                    if isinstance(items, list):
                        words = [self.word(x) if isinstance(x, dict) else (self.literal_word(x) or "''") for x in items]
                        t = self.bind_temp(item)
                        return "p42_in_words \"${" + t + "}\" " + (" ".join(words) or "''")
                hay = self.word(coll)
                return f"[[ {hay} == *{item}* ]]"
            if op == "literal":
                v = value.get("value")
                return "true" if (v not in (None, False, 0, "", 0.0)) else "false"
        w = self.word(value)
        return f"p42_truthy {w}"

    def bool_temp(self, value: Any) -> str:
        """Evaluate a condition into a temporary holding True or False, with
        Python's evaluation order and short-circuit."""
        t = self.new_temp()
        self.emit_line(("local " if self.in_routine else "") + f"{t}=False")
        op = str(value.get("op", "")).lower() if isinstance(value, dict) else ""
        if op == "and":
            self.emit_line(f"if {self.test(value.get('left'))}; then")
            self.indent += 1
            self.emit_line(f"if {self.test(value.get('right'))}; then {t}=True; fi")
            self.indent -= 1
            self.emit_line("fi")
        elif op == "or":
            self.emit_line(f"if {self.test(value.get('left'))}; then")
            self.indent += 1
            self.emit_line(f"{t}=True")
            self.indent -= 1
            self.emit_line("else")
            self.indent += 1
            self.emit_line(f"if {self.test(value.get('right'))}; then {t}=True; fi")
            self.indent -= 1
            self.emit_line("fi")
        else:
            self.emit_line(f"if {self.test(value)}; then {t}=True; fi")
        return t

    def bool_word(self, value: Any, *, truthy: bool = False) -> str:
        return '"${' + self.bool_temp(value) + '}"'

    # ------------------------------------------------------------ statements
    def emit_call_statement(self, value: dict[str, Any]) -> None:
        routine = str(value.get("routine", value.get("name", "")))
        if value.get("kwargs"):
            self.refuse("keyword arguments: Bash has none")
            return
        if routine == "print" and routine not in self.program.routines:
            # Python's print(a, b, ...): the words joined by one space
            args = [self.word(a) for a in (value.get("args") or [])]
            if not args:
                self.emit_line("printf '\\n'")
            else:
                self.emit_line("printf '%s\\n' " + " ' ' ".join(args).replace(" ' ' ", "' '"))
            return
        if routine not in self.program.routines:
            if routine in self.program.impls:
                self.emit_impl_use({"name": routine, "args": value.get("args") or []})
                return
            self.refuse(f"call: unknown routine {routine}")
            return
        args = [self.word(a) for a in (value.get("args") or [])]
        self.emit_line(" ".join([py_name(routine)] + args))

    def emit_impl_use(self, node: dict[str, Any]) -> None:
        name = str(node.get("name", ""))
        if name in self.program.routines and name not in self.program.impls:
            # dev11: impl_use naming a routine is a call (model-written
            # Plan42 does this; the Python and Rexx backends accept it)
            self.emit_call_statement({"op": "call", "routine": name, "args": node.get("args") or []})
            return
        if name in self.program.impls and self.program.impls[name].implementation_for("bash") is not None:
            args = [self.word(a) for a in (node.get("args") or [])]
            self.emit_line(" ".join([self.impl_name(name)] + args))
            return
        self.refuse(f"impl_use: {name} has no bash implementation")

    def impl_name(self, name: str) -> str:
        return py_name("p42_impl_" + name)

    def _emit_impl(self, node: dict[str, Any]) -> None:
        name = str(node.get("name", ""))
        impl_def = self.program.impls.get(name)
        if impl_def is None:
            return
        impl = impl_def.implementation_for("bash") or impl_def.implementation_for("sh")
        if impl is None:
            return
        body = impl.get("body", impl.get("inline", impl.get("code")))
        if not isinstance(body, str) or not body.strip():
            return
        self.emit_line(f"{self.impl_name(name)}() {{")
        self.indent += 1
        for i, p in enumerate(impl_def.params, start=1):
            self.emit_line(f'local {py_name(p)}="${{{i}-}}"')
        self.emit_line("__p42_ret=None")
        for line in body.strip("\n").splitlines():
            self.emit_line(line)
        self.indent -= 1
        self.emit_line("}")
        self.emit_line()

    def _int_vars(self, body: Any, params: list[str]) -> set[str]:
        """Variables the routine only ever gives integers: for_range
        variables, and names whose every assignment is an integer expression
        given the other integer variables (a fixed point, so d = d + 1
        counts)."""
        assigns: dict[str, list[Any]] = {}
        excluded = {py_name(p) for p in params}
        for _p, n in _walk_plan42(body):
            op = str(n.get("op", "")).lower()
            if op == "for_range" and isinstance(n.get("var"), str):
                assigns.setdefault(py_name(n["var"]), []).append({"op": "literal", "value": 0})
            elif op in {"declare", "assign"}:
                t = n.get("target", n.get("name"))
                if isinstance(t, str):
                    assigns.setdefault(py_name(t), []).append(n.get("value", n.get("expr")))
            elif op == "for_each":
                v = n.get("var", n.get("item"))
                if isinstance(v, str):
                    excluded.add(py_name(v))
            elif op in {"aug_assign", "delete"}:
                t = n.get("target", n.get("name"))
                if isinstance(t, str):
                    excluded.add(py_name(t))
        current = {k for k in assigns if k not in excluded}
        while True:
            self.int_vars = current
            keep = {k for k in current if all(self._static_int(v) for v in assigns[k])}
            if keep == current:
                return current
            current = keep

    def _locals_of(self, nodes: Any) -> list[str]:
        names: list[str] = []
        for _p, n in _walk_plan42(nodes):
            op = str(n.get("op", "")).lower()
            if op in {"routine", "class", "method", "lambda"}:
                continue
            nm = None
            if op in {"declare", "assign", "aug_assign"}:
                t = n.get("target", n.get("name"))
                nm = t if isinstance(t, str) else (n.get("name") if isinstance(n.get("name"), str) else None)
            elif op in {"for_each", "for_range"}:
                nm = n.get("var", n.get("item"))
            if isinstance(nm, str) and nm and py_name(nm) not in names:
                names.append(py_name(nm))
        return names

    def emit_routine(self, node: dict[str, Any]) -> None:
        name = py_name(node.get("name", "routine"))
        params = [p if isinstance(p, str) else str(p.get("name", "p")) for p in (node.get("params") or [])]
        defaults = node.get("param_defaults") if isinstance(node.get("param_defaults"), dict) else {}
        self.emit_line(f"{name}() {{")
        self.indent += 1
        was = self.in_routine
        self.in_routine = True
        why = v14.routine_refusal(node, "bash")      # dev21
        if why:
            self.refuse(why)
        for i, p in enumerate(params, start=1):
            pn = py_name(p)
            if p in defaults:
                self.emit_line(f"local {pn}")
                self.emit_line(f"if (( $# >= {i} )); then {pn}=\"${{{i}}}\"; else")
                self.indent += 1
                self.emit_line(f"{pn}={self.word(defaults[p])}")
                self.indent -= 1
                self.emit_line("fi")
            else:
                self.emit_line(f'local {pn}="${{{i}-}}"')
        body = node_list(node.get("body"))
        self.int_vars = self._int_vars(body, params)
        local_names = [n for n in self._locals_of(body) if n not in {py_name(p) for p in params}]
        if local_names:
            self.emit_line("local " + " ".join(local_names))
        self.emit_line("__p42_ret=None")
        self.emit_block(body)
        self.emit_line("return 0")
        self.in_routine = was
        self.indent -= 1
        self.emit_line("}")

    def emit_block(self, nodes: list[dict[str, Any]]) -> None:
        before = len(self.lines)
        for node in nodes:
            self.emit_node(node)
        if len(self.lines) == before:
            self.emit_line(":")

    def emit_node(self, node: dict[str, Any]) -> None:
        if v14.annotation_only(node):        # dev22 (1.7): x: T binds nothing
            return
        op = str(node.get("op", "")).lower()
        self.diagnostics.emitted_nodes += 1
        self._guarded = set()
        if op == "const":
            w = self.word(node.get("value", {"op": "literal", "value": None}) if isinstance(node.get("value"), dict) else {"op": "literal", "value": node.get("value")})
            self.emit_line(f"readonly {py_name(node.get('name'))}={w}")
        elif op in {"declare", "assign"}:
            target = node.get("target", node.get("name", "_"))
            value_node = node.get("value", node.get("expr"))
            if not isinstance(target, str):
                self.refuse("assign to an index or attribute: Bash backend carries scalars only")
                return
            if value_node is None:
                w = "''" if op == "declare" else "None"
            else:
                w = self.word(value_node)
            self.emit_line(f"{py_name(target)}={w}")
        elif op == "aug_assign":
            target = node.get("target", node.get("name"))
            opname = str(node.get("operator", node.get("binop", "add"))).lower()
            if not isinstance(target, str) or opname not in self.ARITH:
                self.refuse(f"aug_assign {opname}: no Bash form")
                return
            self.emit_line(f"{py_name(target)}=$(( {self.arith({'op': 'var', 'name': target})} {self.ARITH[opname]} {self.arith(node.get('value', node.get('expr')))} ))")
        elif op == "routine":
            self.emit_routine(node)
        elif op == "return":
            val = node.get("expr", node.get("value"))
            self.emit_line(f"__p42_ret={self.word(val) if val is not None else 'None'}")
            self.emit_line("return 0")
        elif op == "output" and (node.get("stream", "stdout") != "stdout" or node.get("newline", True) is False):
            self.refuse("output to standard error or without a line end: no Bash form in this backend")   # dev25 (1.9)
        elif op == "exit":
            self.refuse("exit: no Bash form in this backend (a function may run in a subshell)")         # dev25 (1.9)
        elif op == "output":
            self.emit_line(f"printf '%s\\n' {self.word(node.get('expr', node.get('value')))}")
        elif op in {"noop", "pass"}:
            self.emit_line(":")
        elif op == "assert":
            cond = self.test(node.get("cond", node.get("expr", {"op": "literal", "value": True})))
            msg = node.get("message")
            m = self.word(msg) if msg is not None else self.quote("assertion failed")
            self.emit_line(f"if ! {cond}; then p42_raise AssertionError {m}; fi")
        elif op == "delete":
            target = node.get("target", node.get("name"))
            if isinstance(target, str):
                self.emit_line(f"unset {py_name(target)}")
            else:
                self.refuse("delete of an index or attribute: no Bash form")
        elif op == "expr":
            inner = node.get("expr", node.get("value"))
            iop = str(inner.get("op", "")).lower() if isinstance(inner, dict) else ""
            if iop == "call":
                self.emit_call_statement(inner)
            elif iop == "impl_use":
                self.emit_impl_use(inner)
            else:
                w = self.word(inner)
                self.emit_line(f": {w}")
        elif op == "call":
            self.emit_call_statement(node)
        elif op == "impl_use":
            self.emit_impl_use(node)
        elif op == "if":
            self.emit_if(node)
        elif op == "while":
            self.emit_loop_while(node.get("cond"), node_list(node.get("body")), negate=False)
        elif op == "until":
            self.emit_loop_while(node.get("cond"), node_list(node.get("body")), negate=True)
        elif op == "for_each":
            var = py_name(node.get("var", node.get("item", "item")))
            seq = node.get("iter_expr", node.get("in", node.get("collection")))
            words = self.iter_words(seq)
            if words is None:
                return
            self.emit_line(f"for {var} in {words}; do")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("done")
        elif op == "for_range":
            var = py_name(node.get("var", "i"))
            start = self.bind_temp('"$((' + self.arith(node.get("from", {"op": "literal", "value": 0})) + '))"')
            stop = self.bind_temp('"$((' + self.arith(node.get("to", node.get("stop", {"op": "literal", "value": 0}))) + '))"')
            step_node = node.get("step")
            step = self.bind_temp('"$((' + self.arith(step_node) + '))"') if step_node is not None else None
            if step is None:
                self.emit_line(f"for (( {var}=${{{start}}}; {var}<${{{stop}}}; {var}+=1 )); do")
            else:
                self.emit_line(f'(( ${{{step}}} != 0 )) || p42_raise ValueError "range() arg 3 must not be zero"')
                self.emit_line(f"for (( {var}=${{{start}}}; (${{{step}}} > 0 && {var}<${{{stop}}}) || (${{{step}}} < 0 && {var}>${{{stop}}}); {var}+=${{{step}}} )); do")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
            self.emit_line("done")
        elif op == "break":
            self.emit_line("break")
        elif op == "continue":
            self.emit_line("continue")
        elif op == "raise":
            cond = node.get("condition", node.get("type", "Error"))
            cname = cond if isinstance(cond, str) else str(cond.get("value", cond.get("name", "Error"))) if isinstance(cond, dict) else "Error"
            msg = node.get("message", node.get("expr"))
            m = self.word(msg) if msg is not None else "''"
            self.emit_line(f"p42_raise {self.quote(cname)} {m}")
        elif op == "try":
            if node_list(node.get("catches")) or node.get("catch") or node.get("handlers"):
                self.refuse("try/except: Bash has no exception model")
                return
            # try/finally: run the finally block whether the body returns or
            # not; a raise (p42_raise) stops the script, as an uncaught
            # Python exception would, after the finally has not run -- the
            # compatibility report marks this emulated.
            self.emit_block(node_list(node.get("body")))
            self.emit_block(node_list(node.get("finally")) or node_list(node.get("finally_body")))
        elif op in {"match", "select"}:
            self.emit_match(node)
        elif op == "module":
            self.emit_block(node_list(node.get("body")))
        elif op in {"requires", "require"}:
            return
        else:
            self.refuse(f"{op}: no Bash form")

    def emit_loop_while(self, cond: Any, body: list[dict[str, Any]], *, negate: bool) -> None:
        if self._needs_hoist(cond) or (isinstance(cond, dict) and str(cond.get("op", "")).lower() in {"and", "or"}):
            self.emit_line("while true; do")
            self.indent += 1
            t = self.test(cond)
            self.emit_line(f"if {'' if negate else '! '}{t}; then break; fi")
            self.emit_block(body)
            self.indent -= 1
            self.emit_line("done")
            return
        t = self.test(cond)
        self.emit_line(f"{'until' if negate else 'while'} {t}; do")
        self.indent += 1
        self.emit_block(body)
        self.indent -= 1
        self.emit_line("done")

    def emit_if(self, node: dict[str, Any]) -> None:
        self.emit_line(f"if {self.test(node.get('cond'))}; then")
        self.indent += 1
        self.emit_block(node_list(node.get("then")) or node_list(node.get("body")))
        self.indent -= 1
        branches = node_list(node.get("elif"))
        else_body = node_list(node.get("else")) or node_list(node.get("else_body"))
        if branches:
            # each elif's condition is evaluated only when the ones before
            # it failed, so its hoisted work goes inside the else
            self.emit_line("else")
            self.indent += 1
            first = branches[0]
            self.emit_if({"cond": first.get("cond"), "then": first.get("body"),
                          "elif": branches[1:], "else": else_body})
            self.indent -= 1
        elif else_body:
            self.emit_line("else")
            self.indent += 1
            self.emit_block(else_body)
            self.indent -= 1
        self.emit_line("fi")

    def emit_match(self, node: dict[str, Any]) -> None:
        expr_value = node.get("expr", node.get("value"))
        arms = node.get("arms") if isinstance(node.get("arms"), list) else []
        if arms and expr_value is not None:
            self.emit_line(f"case {self.word(expr_value)} in")
            self.indent += 1
            for arm in arms:
                if not isinstance(arm, dict):
                    continue
                pattern = arm.get("pattern")
                pat = "*" if pattern in (None, "_", "*") else self.quote(pattern)
                self.emit_line(f"{pat})")
                self.indent += 1
                self.emit_block(node_list(arm.get("body")))
                self.emit_line(";;")
                self.indent -= 1
            self.indent -= 1
            self.emit_line("esac")
            return
        cases = node.get("cases") if isinstance(node.get("cases"), list) else []
        default_body = node_list(node.get("default")) or node_list(node.get("else"))
        if not cases:
            self.emit_block(default_body)
            return
        first, rest = cases[0], cases[1:]
        self.emit_if({"cond": first.get("cond"), "then": first.get("body"),
                      "elif": [{"cond": c.get("cond"), "body": c.get("body")} for c in rest if isinstance(c, dict)],
                      "else": default_body})

    def iter_words(self, value: Any) -> Optional[str]:
        if isinstance(value, dict):
            op = str(value.get("op", "")).lower()
            items = None
            if op == "literal" and isinstance(value.get("value"), list):
                items = value.get("value")
            elif op in {"list", "tuple"}:
                items = value.get("items") or value.get("values") or []
            if items is not None:
                ws = []
                for x in items:
                    ws.append(self.word(x) if isinstance(x, dict) else (self.literal_word(x) or "''"))
                return " ".join(ws) if ws else ""
        self.refuse("for_each over a non-literal sequence: Bash backend has no list values")
        return None


BASH_RUNTIME = r'''
# Plan42 Bash runtime (dev10).  Results travel in __p42_ret; no subshells.
__p42_ret=None
p42_unresolved() {
    printf 'Plan42 unresolved Bash implementation: %s\n' "$1"
    exit 99
}
p42_raise() {
    printf 'Plan42 raised %s: %s\n' "$1" "${2-}" >&2
    exit 98
}
p42_int() {
    if [[ "$1" =~ ^[+-]?[0-9]+$ ]]; then __p42_ret=$(( 10#${1#[+-]} )); [[ "$1" == -* ]] && __p42_ret=$(( -__p42_ret )); return 0; fi
    p42_raise ValueError "invalid literal for int(): '$1'"
}
p42_add() {
    local int='^[+-]?[0-9]+$' num='^[+-]?[0-9]*\.[0-9]+$'
    if [[ "$1" =~ $int && "$2" =~ $int ]]; then __p42_ret=$(( 10#${1#[+-]} * ${1%%[0-9]*}1 + 10#${2#[+-]} * ${2%%[0-9]*}1 )); return 0; fi
    if [[ "$1" =~ $num || "$2" =~ $num ]]; then p42_unresolved 'float arithmetic: Bash arithmetic is integer only'; fi
    if [[ "$1" =~ $int || "$2" =~ $int ]]; then p42_raise TypeError "can only concatenate str (not \"int\") to str"; fi
    __p42_ret="$1$2"
}
p42_truthy() {
    case "$1" in ""|0|False|None|0.0) return 1 ;; esac
    return 0
}
p42_in_words() {
    local needle="$1"; shift
    local w
    for w in "$@"; do [[ "$w" == "$needle" ]] && return 0; done
    return 1
}
p42_floordiv() {
    (( $2 != 0 )) || p42_raise ZeroDivisionError "integer division or modulo by zero"
    local q=$(( $1 / $2 ))
    if (( ($1 % $2 != 0) && (($1 < 0) != ($2 < 0)) )); then q=$(( q - 1 )); fi
    __p42_ret=$q
}
p42_mod() {
    (( $2 != 0 )) || p42_raise ZeroDivisionError "integer division or modulo by zero"
    local r=$(( $1 % $2 ))
    if (( r != 0 && ((r < 0) != ($2 < 0)) )); then r=$(( r + $2 )); fi
    __p42_ret=$r
}
p42_str_index() {
    local s="$1" i="$2" n=${#1}
    p42_int "$i"; i=$__p42_ret
    (( i < 0 )) && i=$(( n + i ))
    (( i >= 0 && i < n )) || p42_raise IndexError "string index out of range"
    __p42_ret="${s:i:1}"
}
p42_str_slice() {
    local s="$1" lo="${2-}" hi="${3-}" n=${#1}
    [[ -z "$lo" || "$lo" == None ]] && lo=0
    [[ -z "$hi" || "$hi" == None ]] && hi=$n
    (( lo < 0 )) && lo=$(( n + lo )); (( lo < 0 )) && lo=0
    (( hi < 0 )) && hi=$(( n + hi )); (( hi > n )) && hi=$n
    if (( hi <= lo )); then __p42_ret=""; else __p42_ret="${s:lo:hi-lo}"; fi
}
'''


# ---------------------------------------------------------------------------
# Python 3 backend
# ---------------------------------------------------------------------------


class PythonBackend(Backend):
    language = "python3"
    file_extension = ".py"

    BINOPS = {
        "add": "+", "sub": "-", "mul": "*", "div": "/", "mod": "%",
        "eq": "==", "neq": "!=", "lt": "<", "lte": "<=", "gt": ">", "gte": ">=",
        # dev9: power, floor division and identity (py2plan42 emits these)
        "pow": "**", "floordiv": "//", "is": "is", "is_not": "is not",
    }

    def __init__(self, program: Plan42Program, *, include_runtime: str = "auto") -> None:
        super().__init__(program, include_runtime=include_runtime)
        self.impl_helper_names: dict[str, str] = {}
        self.required_imports: set[str] = set()
        self.uses_preferred_runtime = False
        self.uses_wik_runtime = False
        if self.program.spec.get("preferreds") or self.program.spec.get("preferred_capabilities"):
            self.uses_preferred_runtime = True

    def compile(self) -> str:
        self.program.validate()
        self.lines = []
        self._scan_runtime_requirements()
        self._emit_header()
        self._emit_embedded_spec_comments()
        # dev22: the imports are chosen after the body is written, so that
        # pathlib.Path and typing.Any are imported only when the output uses
        # them (click's test_light_imports: the lowering imported pathlib
        # into every module).
        mark = len(self.lines)
        if self._should_include_runtime():
            self._emit_runtime_helpers()
        if self.include_runtime != "never":
            for line in v14.py_runtime(self.program.spec):      # dev19
                self.emit_line(line)
        self._emit_impl_helpers()
        top = len(self.lines)
        self._emit_top_level_nodes()
        tail_start = len(self.lines)
        v14.py_module_tail(self)                                # dev19
        # dev24: the accessors go before the module's statements: a file-scope
        # initialiser can take an address (int *p = &a;, global_pointer.c),
        # and ran before the accessor it needed was defined
        accessors = self.lines[tail_start:]
        self.lines = self.lines[:top] + accessors + self.lines[top:tail_start]
        self._emit_entry_guard()
        body = self.lines[mark:]
        self.lines = self.lines[:mark]
        self._emit_imports("\n".join(body))
        text = "\n".join(body)
        if "_p42_unresolved_impl(" in text and not re.search(r"^def _p42_unresolved_impl\(", text, re.M):
            # dev22: a call to an unresolved implementation fails loudly; it
            # was a NameError when no other runtime helper was needed
            self.emit_line("def _p42_unresolved_impl(name, *args):")
            self.emit_line('    raise NotImplementedError(f"Plan42 implementation is unresolved: {name} args={args!r}")')
            self.emit_line()
        self.lines += body
        return "\n".join(self.lines).rstrip() + "\n"

    def _scan_runtime_requirements(self) -> None:
        def walk(value: Any) -> None:
            if isinstance(value, dict):
                op = str(value.get("op", "")).lower()
                name = str(value.get("name", ""))
                if op == "impl_use" and name.startswith("preferred.") and (name not in v14.LIBRARY or name.startswith("preferred.file.")):
                    self.uses_preferred_runtime = True
                    self.diagnostics.preferred_capabilities.append({"name": name, "target": self.language, "status": preferred_capability_status(name, self.language)})
                if op == "impl_use" and name.startswith("wik."):
                    self.uses_wik_runtime = True
                for child in value.values():
                    walk(child)
            elif isinstance(value, list):
                for child in value:
                    walk(child)
        walk(self.program.nodes)

    @staticmethod
    def assigned_names(body: Any) -> set[str]:
        """dev24: the plain names a routine body assigns, not looking inside
        routines or classes it defines."""
        out: set[str] = set()

        def walk(v: Any) -> None:
            if isinstance(v, list):
                for x in v:
                    walk(x)
            elif isinstance(v, dict):
                op = str(v.get("op", "")).lower()
                if op in {"routine", "class", "method", "lambda"}:
                    return
                if op in {"assign", "declare"}:
                    t = v.get("target", v.get("name"))
                    if isinstance(t, str):
                        out.add(t)
                if op in {"for_range", "for_each"} and isinstance(v.get("var"), str):
                    out.add(v["var"])
                for x in v.values():
                    walk(x)
        walk(body)
        return out

    def _emit_docstring(self, node: dict[str, Any]) -> None:
        """dev23: a definition lifted from Python gets its own docstring, as
        written, or none.  Before, the cleaned text was written, and a
        definition without one got "Python function `f` converted ..." --
        __doc__ is part of what a program can read (doctest, argparse and
        click help, -OO)."""
        meta = node.get("python") if isinstance(node.get("python"), dict) else None
        if meta is not None and "doc" in meta:
            if meta["doc"] is not None:
                self.emit_line(repr(meta["doc"]))
            return
        purpose = str(node.get("business_purpose", "")).strip()
        if purpose:
            self.emit_line(repr(purpose))

    def _should_include_runtime(self) -> bool:
        if self.include_runtime == "always":
            return True
        if self.include_runtime == "never":
            return False
        return self.uses_preferred_runtime or self.uses_wik_runtime

    def _emit_header(self) -> None:
        module = self.program.spec.get("module", "Plan42Module")
        source = self.program.spec.get("source") if isinstance(self.program.spec.get("source"), dict) else {}
        if "docstring" in source:
            # dev23: a module lifted from Python keeps its own docstring, or
            # none; the note on where it came from is a comment
            self.emit_line("#!/usr/bin/env python3")
            self.emit_line(f"# Generated from Plan42 module: {module}, by plan42c.py.  Do not hand-edit")
            self.emit_line("# generated output unless you are deliberately breaking the Ouroboros loop.")
            if source["docstring"] is not None:
                self.emit_line(repr(source["docstring"]))
            self.emit_line()
            return
        self.emit_line("#!/usr/bin/env python3")
        self.emit_line('"""')
        self.emit_line(f"Generated from Plan42 module: {module}")
        description = str(self.program.spec.get("description", "")).strip()
        if description:
            for line in description.splitlines():
                self.emit_line(line)
        self.emit_line("")
        self.emit_line("This file was emitted by plan42c.py.  Do not hand-edit generated output")
        self.emit_line("unless you are deliberately breaking the Ouroboros loop.")
        self.emit_line('"""')
        self.emit_line()

    def _emit_embedded_spec_comments(self) -> None:
        try:
            import base64, gzip
            payload = json.dumps(self.program.spec, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
            encoded = base64.b64encode(gzip.compress(payload, mtime=0)).decode("ascii")
            self.emit_line("# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN")
            for i in range(0, len(encoded), 76):
                self.emit_line("# " + encoded[i:i+76])
            self.emit_line("# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END")
            self.emit_line()
        except Exception as exc:
            self.diagnostics.warn(f"failed to embed Plan42 spec in Python output: {exc}")

    def _emit_imports(self, body: str = "") -> None:
        # dev23: from __future__ import annotations only when the program has
        # it (the loop below copies a lifted one).  It makes every annotation
        # text, which a program that reads its annotations can see.  The
        # writer's own annotations are builtin names or Any, which need it
        # no more than they need it imported (_free_names).
        imports: set[str] = set()
        needed = _free_names(body, {"Path", "Any"})
        if "Path" in needed:
            imports.add("from pathlib import Path")
        if "Any" in needed:
            imports.add("from typing import Any")
        if self._should_include_runtime():
            imports.update({"import json", "import re", "import sys"})
        imports.update(self.required_imports)
        # dev21: a lifted "from __future__ import x" belongs here; written
        # where it stood, after the helpers, it does not compile
        for node in self.program.nodes:
            if isinstance(node, dict) and str(node.get("op", "")).lower() == "import" and str(node.get("module", "")) == "__future__":
                for name in node.get("names") or []:
                    imports.add(f"from __future__ import {name}")
        for line in sorted(imports, key=lambda x: (not x.startswith("from __future__"), x)):
            self.emit_line(line)
        self.emit_line()

    def _emit_runtime_helpers(self) -> None:
        runtime = RUNTIME_HELPERS.strip("\n").splitlines()
        for line in runtime:
            self.emit_line(line)
        self.emit_line()

    def _emit_impl_helpers(self) -> None:
        if not self.program.impls:
            return
        for name in sorted(self.program.impls):
            impl_def = self.program.impls[name]
            if self._is_embedded_statement(impl_def):
                continue   # dev9: emitted inline at its use, see emit_impl_use_statement
            helper = self.impl_helper_name(name)
            self.impl_helper_names[name] = helper
            py_impl = impl_def.implementation_for("python3")
            params = ", ".join(py_name(p) for p in impl_def.params)
            self.emit_line(f"def {helper}({params}):")
            self.indent += 1
            if impl_def.abstract:
                self.emit_line(f"# {impl_def.abstract}")
            if py_impl is None:
                self.emit_line(f"raise NotImplementedError({json.dumps('No Python3 implementation for ' + name)})")
                self.diagnostics.unresolved_impls.append(name)
            else:
                self._emit_impl_body(impl_def, py_impl)
            self.indent -= 1
            self.emit_line()
            self.diagnostics.emitted_impl_helpers += 1

    def _emit_impl_body(self, impl_def: ImplDefinition, impl: dict[str, Any]) -> None:
        impl_type = str(impl.get("type", "inline")).lower()
        requires = impl.get("requires")
        if isinstance(requires, list):
            for req in requires:
                r = str(req)
                if r.startswith("import ") or r.startswith("from "):
                    self.emit_line(r)
                else:
                    self.emit_line(f"# requires: {r}")
        if impl_type in {"inline", "library", "command"}:
            inline = impl.get("inline")
            body = impl.get("body")
            if isinstance(body, list):
                self.emit_block(node_list(body))
                return
            if isinstance(inline, str):
                code = self._substitute_impl_placeholders(inline, impl_def.params)
                self._emit_inline_python(code)
                return
            self.emit_line("return None")
            return
        if impl_type == "external_call":
            self._emit_external_call(impl_def, impl)
            return
        if impl_type == "spec":
            nested = impl.get("spec") or impl.get("body")
            if isinstance(nested, dict):
                nested_program = Plan42Program(nested)
                nested_backend = PythonBackend(nested_program, include_runtime=self.include_runtime)
                nested_text = nested_backend.compile()
                self.emit_line("# nested spec implementation omitted from inline helper body")
                self.emit_line("return None")
                self.diagnostics.warn(f"nested spec implementation for {impl_def.name} was not inlined")
                _ = nested_text
                return
            self.emit_line("return None")
            return
        self.emit_line(f"raise NotImplementedError({json.dumps('Unsupported implementation type: ' + impl_type)})")

    def _substitute_impl_placeholders(self, inline: str, params: list[str]) -> str:
        code = inline
        for p in params:
            code = code.replace("{" + p + "}", py_name(p))
        return code

    def _emit_inline_python(self, code: str) -> None:
        stripped = normalise_inline_block(code)
        if not stripped:
            self.emit_line("return None")
            return
        if stripped.startswith("from __future__ import"):
            self.emit_line(f"# skipped future import preserved from impl: {stripped}")
            self.emit_line("return None")
            return
        if is_expr_like_source(stripped):
            self.emit_line("return " + stripped)
            return
        # Statement/block source.  It is emitted inside the helper.  Future
        # imports are intentionally filtered above because Python forbids them
        # inside nested scopes.
        lines = stripped.splitlines()
        for line in lines:
            self.emit_line(line)
        # Make helper bodies valid even for statement-only snippets.
        tail = lines[-1].strip() if lines else ""
        if not tail.startswith(("return", "raise", "yield")):
            self.emit_line("return None")

    def _emit_external_call(self, impl_def: ImplDefinition, impl: dict[str, Any]) -> None:
        command = str(impl.get("command", ""))
        args_template = impl.get("args_template") if isinstance(impl.get("args_template"), list) else []
        self.emit_line("import subprocess")
        args = [command]
        for arg in args_template:
            s = str(arg)
            for p in impl_def.params:
                s = s.replace("{" + p + "}", "{" + py_name(p) + "}")
            args.append(s)
        self.emit_line(f"_cmd = {args!r}")
        for idx, arg in enumerate(args):
            if "{" in arg:
                self.emit_line(f"_cmd[{idx}] = _cmd[{idx}].format(**locals())")
        self.emit_line("_result = subprocess.run(_cmd, capture_output=True, text=True, timeout=60)")
        self.emit_line("return {\"rc\": _result.returncode, \"stdout\": _result.stdout, \"stderr\": _result.stderr}")

    def _emit_top_level_nodes(self) -> None:
        for node in self.program.nodes:
            if str(node.get("op", "")).lower() == "impl":
                continue
            self.emit_node(node)
            op = str(node.get("op", "")).lower()
            if op in {"routine", "class"}:
                self.emit_line()

    def _emit_entry_guard(self) -> None:
        if self.entry_node() is None:                # dev23 (1.8): spec.entry null, or no such routine
            return
        source = self.program.spec.get("source") if isinstance(self.program.spec.get("source"), dict) else {}
        if source.get("language") == "python3" and "entry" in self.program.spec:
            # dev23: a Python program keeps its own entry.  Its guard, when it
            # is exactly main(), was recorded and is written back as it was;
            # any other guard was lifted with the module.  Before, an
            # argparse parser with no arguments was put in front of main()
            # (every argument refused), and a lifted guard ran main twice
            # (json.tool: --tab refused on the second run).
            self.emit_line()
            self.emit_line('if __name__ == "__main__":')
            self.emit_line("    main()")
            return
        main_node = None
        for node in self.program.nodes:
            if str(node.get("op", "")).lower() == "routine" and node.get("name") == "main":
                main_node = node
                break
        if main_node is None:
            return
        params = [py_name(p) for p in (main_node.get("params") or [])]
        param_types = main_node.get("param_types") if isinstance(main_node.get("param_types"), dict) else {}
        cli_spec = {}
        preferreds = self.program.spec.get("preferreds", self.program.spec.get("preferred_capabilities", {}))
        if isinstance(preferreds, dict):
            raw_cli = preferreds.get("preferred.cli.parse") or preferreds.get("cli") or {}
            if isinstance(raw_cli, dict):
                cli_spec = raw_cli.get("arguments", raw_cli.get("args", raw_cli)) if isinstance(raw_cli, dict) else {}
        self.emit_line()
        self.emit_line("if __name__ == \"__main__\":")
        self.indent += 1
        self.emit_line("import argparse as _p42_argparse")
        self.emit_line("_p42_parser = _p42_argparse.ArgumentParser()")
        for p in params:
            arg_meta = cli_spec.get(p, {}) if isinstance(cli_spec, dict) else {}
            if not isinstance(arg_meta, dict):
                arg_meta = {}
            typ = canonical_type_name(arg_meta.get("type", param_types.get(p, "str")))
            flag = str(arg_meta.get("flag", "--" + p.replace("_", "-")))
            required = bool(arg_meta.get("required", False))
            has_default = "default" in arg_meta
            default = arg_meta.get("default", False if typ == "bool" else ([] if typ.startswith("list") else ""))
            help_text = str(arg_meta.get("help", ""))
            pieces = [json_literal(flag), f"dest={json_literal(p)}"]
            if help_text and not typ.startswith("list"):
                pieces.append(f"help={json_literal(help_text)}")
            if typ == "bool":
                pieces.append("action='store_true'")
                if has_default:
                    pieces.append(f"default={json_literal(bool(default))}")
            elif typ == "int":
                pieces.append("type=int")
                pieces.append(f"required={required!r}")
                pieces.append(f"default={json_literal(default if has_default else 0 if not required else None)}")
            elif typ == "float":
                pieces.append("type=float")
                pieces.append(f"required={required!r}")
                pieces.append(f"default={json_literal(default if has_default else 0.0 if not required else None)}")
            elif typ.startswith("list"):
                pieces.append("default=" + json_literal(default if has_default else ""))
                pieces.append("help=" + json_literal(help_text + " (comma-separated)" if help_text else "comma-separated"))
            else:
                pieces.append(f"required={required!r}")
                pieces.append(f"default={json_literal(default if has_default else '' if not required else None)}")
            self.emit_line("_p42_parser.add_argument(" + ", ".join(pieces) + ")")
        self.emit_line("_p42_args = _p42_parser.parse_args()")
        for p in params:
            typ = canonical_type_name((cli_spec.get(p, {}) if isinstance(cli_spec, dict) and isinstance(cli_spec.get(p, {}), dict) else {}).get("type", param_types.get(p, "str")))
            if typ.startswith("list"):
                self.emit_line(f"_p42_{p} = _p42_split_cli_list(_p42_args.{p})")
            else:
                self.emit_line(f"_p42_{p} = _p42_args.{p}")
        call_args = ", ".join(f"_p42_{p}" for p in params)
        self.emit_line(f"main({call_args})")
        self.indent -= 1

    def impl_helper_name(self, name: str) -> str:
        return "_p42_impl_" + py_name(name)

    def preferred_helper_name(self, name: str) -> str:
        return "_p42_" + py_name(name.replace("preferred.", "preferred_"))

    def wik_helper_name(self, name: str) -> str:
        return "_p42_" + py_name(name.replace("wik.", "wik_"))

    def emit_node(self, node: dict[str, Any]) -> None:
        op = str(node.get("op", "")).lower()
        self.diagnostics.emitted_nodes += 1
        if v14.py_stmt(self, node):          # dev19: 1.4 statements
            return
        if op == "const":
            value = node.get("value", {"op": "nil"})
            if isinstance(value, dict) and value.get("op"):
                rendered = self.expr(value)
            else:
                rendered = json_literal(value)
            self.emit_line(f"{py_name(node.get('name'))} = {rendered}")
        elif op == "routine":
            self.emit_routine(node)
        elif op == "class":
            self.emit_class(node)
        elif op == "method":
            self.emit_method(node)
        elif op == "declare":
            name = py_name(node.get("name", "_"))
            value_node = node.get("value", node.get("expr"))
            rendered = typed_default_expr(node.get("type")) if value_node is None else self.expr(value_node)
            annotation = ""
            if node.get("annotation") and self.include_runtime != "never":
                annotation = f": {node.get('annotation')}"     # dev22 (1.7): the Python annotation as written
            elif node.get("type") and self.include_runtime != "never":
                annotation = f": {py_type_annotation(node.get('type'))}"
            self.emit_line(f"{name}{annotation} = {rendered}")
        elif op == "assign":
            target = node.get("target", node.get("name", "_"))
            if isinstance(target, dict):
                rendered_target = self.expr(target)
            else:
                rendered_target = plan42_name(target)
            value = node.get('expr', node.get('value'))
            aug = node.get("augmented")
            symbol = {**self.BINOPS, **v14.BIT_BINARY}.get(str(aug)) if aug else None
            # dev22 (1.7): x op= y keeps Python's in-place meaning
            if symbol and isinstance(value, dict) and value.get("op") == aug and "right" in value:
                self.emit_line(f"{rendered_target} {symbol}= {self.expr(value['right'])}")
            else:
                self.emit_line(f"{rendered_target} = {self.expr(value)}")
        elif op == "return":
            val = node.get("expr", node.get("value"))
            self.emit_line("return" if val is None else f"return {self.expr(val)}")
        elif op == "output":
            extra = ""                                   # dev25 (1.9): newline, stream
            if node.get("newline", True) is False:
                extra += ", end=''"
            if node.get("stream", "stdout") == "stderr":
                extra += ", file=sys.stderr"
                self.required_imports.add("import sys")
            self.emit_line(f"print({self.expr(node.get('expr', node.get('value')))}{extra})")
        elif op == "exit":
            # dev25 (1.9): the program ends with this status.  A C program's
            # exit; finally blocks still run, and C has none.
            self.required_imports.add("import sys")
            code = node.get("code")
            self.emit_line("sys.exit(" + ("0" if code is None else self.expr(code)) + ")")
        elif op in {"noop", "pass"}:
            self.emit_line("pass")
        elif op == "assert":
            cond = self.expr(node.get("cond", node.get("expr", {"op":"literal","value":True})))
            msg = node.get("message")
            if msg is None:
                self.emit_line(f"assert {cond}")
            else:
                self.emit_line(f"assert {cond}, {self.expr(msg)}")      # dev22: expression slot
        elif op == "delete":
            target = node.get("target", node.get("name"))
            if isinstance(target, dict):
                self.emit_line(f"del {self.expr(target)}")
            elif target:
                self.emit_line(f"del {plan42_name(target)}")
            else:
                self.emit_line("pass  # empty delete")
        elif op == "import":
            module = str(node.get("module", "")).strip()
            names = node.get("names") if isinstance(node.get("names"), list) else []
            if module == "__future__":
                self.emit_line("pass  # from __future__ import " + ", ".join(str(x) for x in names) + ": written with the imports at the top")
            elif names and module:
                rendered = ", ".join(str(x) for x in names)
                self.emit_line(("lazy " if node.get("lazy") else "") + f"from {module} import {rendered}")      # dev23: lazy
            elif module:
                alias = str(node.get("as", "")).strip()
                self.emit_line(("lazy " if node.get("lazy") else "") + f"import {module}" + (f" as {py_name(alias)}" if alias else ""))
            else:
                self.emit_line("pass  # empty import")
        elif op == "expr":
            self.emit_line(self.expr(node.get("expr", node.get("value"))))
        elif op == "call":
            self.emit_line(self.expr(node))
        elif op == "with":
            items = node.get("items") if isinstance(node.get("items"), list) else []
            parts = []
            for item in items:
                if not isinstance(item, dict):
                    continue
                ctx = self.expr(item.get("context", item.get("expr")))
                var = item.get("var", item.get("as"))
                parts.append(f"{ctx} as {py_name(var)}" if var else ctx)
            if not parts:
                parts = [self.expr(node.get("context", node.get("expr", {"op":"literal","value":None})))]
            self.emit_line("with " + ", ".join(parts) + ":")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
        elif op == "struct":
            self.required_imports.add("from dataclasses import dataclass")
            name = py_name(node.get("name", "GeneratedStruct"))
            self.emit_line("@dataclass")
            self.emit_line(f"class {name}:")
            self.indent += 1
            fields = node.get("fields") if isinstance(node.get("fields"), dict) else {}
            if fields:
                for fname, ftype in fields.items():
                    self.emit_line(f"{py_name(fname)}: {py_type_annotation(ftype)} = {typed_default_expr(ftype)}")
            else:
                self.emit_line("pass")
            self.indent -= 1
        elif op == "if":
            self.emit_if(node)
        elif op == "while":
            self.emit_line(f"while {self.expr(node.get('cond'))}:")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
        elif op == "until":
            self.emit_line(f"while not ({self.expr(node.get('cond'))}):")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
        elif op == "for_each":
            var = py_name(node.get("var", node.get("item", "item")))
            iter_value = node.get("iter_expr", node.get("in", {"op": "literal", "value": []}))
            iterable = self.expr(iter_value) if isinstance(iter_value, dict) else plan42_name(iter_value)
            self.emit_line(f"for {var} in {iterable}:")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
        elif op == "for_range":
            var = py_name(node.get("var", "i"))
            start = self.expr(node.get("from", {"op": "literal", "value": 0}))
            stop = self.expr(node.get("to", {"op": "literal", "value": 0}))
            step = node.get("step")
            if step is None:
                self.emit_line(f"for {var} in range({start}, {stop}):")
            else:
                self.emit_line(f"for {var} in range({start}, {stop}, {self.expr(step)}):")
            self.indent += 1
            self.emit_block(node_list(node.get("body")))
            self.indent -= 1
        elif op == "try":
            self.emit_try(node)
        elif op == "raise":
            condition = str(node.get("condition", node.get("type", "Exception")))
            message = node.get("message", node.get("expr", ""))
            if message:
                # dev22: message is an expression slot, as on every other
                # backend; a bare string there is a name (click: raise Exit(code)
                # was written raise Exit('code')).
                self.emit_line(f"raise {condition}({self.expr(message)})")
            else:
                self.emit_line(f"raise {condition}")
        elif op == "break":
            self.emit_line("break")
        elif op == "continue":
            self.emit_line("continue")
        elif op == "impl_use":
            self.emit_impl_use_statement(node)
        elif op == "module":
            self.emit_block(node_list(node.get("body")))
        elif op in {"select", "match"}:
            self.emit_select(node)
        else:
            # dev9: an unknown statement fails when reached (it was `pass`)
            self.emit_line("raise NotImplementedError(" + json.dumps("Plan42 op not supported: " + op) + ")")
            self.diagnostics.warn(f"unsupported op emitted as a loud failure: {op}")

    def emit_routine(self, node: dict[str, Any]) -> None:
        name = py_name(node.get("name", "routine"))
        param_types = node.get("param_types") if isinstance(node.get("param_types"), dict) else {}
        meta = node.get("python") if isinstance(node.get("python"), dict) else {}
        written = meta.get("param_annotations") if isinstance(meta.get("param_annotations"), dict) else {}
        rendered_params = []
        defaults = node.get("param_defaults") if isinstance(node.get("param_defaults"), dict) else {}
        for p in (node.get("params") or []):
            pname = py_name(p)
            if p in written:                          # dev23: the annotation as written
                rendered = f"{pname}: {written[p]}"
            elif p in param_types:
                rendered = f"{pname}: {py_type_annotation(param_types[p])}"
            else:
                rendered = pname
            if p in defaults:
                rendered += f" = {self.expr(defaults[p])}"
            rendered_params.append(rendered)
        params = ", ".join(v14.py_param_list(node, list(node.get("params") or []), rendered_params))   # dev20: *rest, **options
        for d in node.get("decorators") or []:       # dev21 (1.6); they were dropped before
            self.emit_line("@" + self.expr(d))
        flags = [str(x).lower() for x in (node.get("flags") or [])]
        returns = f" -> {meta['returns']}" if meta.get("returns") else ""      # dev23
        self.emit_line(f"{'async def' if 'async' in flags else 'def'} {name}({params}){returns}:")
        self.indent += 1
        self._emit_docstring(node)                   # dev23
        shared = sorted(self.assigned_names(node.get("body")) & self.module_vars() - set(map(str, node.get("params") or [])))
        if shared:
            # dev24: a C function that assigns a file-scope variable assigns
            # the module's; without global, Python made a local (UnboundLocalError)
            self.emit_line("global " + ", ".join(py_name(n) for n in shared))
        v14.py_enter(self, node)             # dev19: addressable locals
        self.emit_block(node_list(node.get("body")))
        v14.py_leave(self)
        self.indent -= 1

    def emit_class(self, node: dict[str, Any]) -> None:
        name = py_name(node.get("name", "GeneratedClass"))
        parents = [str(p) for p in (node.get("parents") or []) if p]
        # dev21: every base and class keyword (only the first base was
        # written, and "metaclass=" was dropped).  The Python front end
        # records them as source text.
        python_meta = node.get("python") if isinstance(node.get("python"), dict) else {}
        keywords = python_meta.get("keywords") if isinstance(python_meta.get("keywords"), dict) else {}
        simple = re.compile(r"[A-Za-z_][A-Za-z0-9_]*$")
        bases = [py_name(b) if simple.match(b) else b for b in parents]
        bases += [("**" + str(v)) if k == "**" else f"{k}={v}" for k, v in keywords.items()]
        for d in node.get("decorators") or []:       # dev21 (1.6)
            self.emit_line("@" + self.expr(d))
        self.emit_line(f"class {name}({', '.join(bases) if bases else 'object'}):")
        self.indent += 1
        self._emit_docstring(node)                   # dev23
        emitted = False
        methods = node_list(node.get("methods"))
        residual = python_meta.get("residual_body")
        residual = node_list(residual) if isinstance(residual, list) else []
        order = python_meta.get("body_order")
        # dev22: follow the source order of the class body when the front
        # end recorded it and it accounts for every member; otherwise the
        # old layout (methods, then the rest).
        if not (isinstance(order, str) and order.count("m") == len(methods) and order.count("r") == len(residual)):
            order = "m" * len(methods) + "r" * len(residual)
        mi = ri = 0
        for kind in order:
            if kind == "m":
                self.emit_method(methods[mi])
                self.emit_line()
                mi += 1
            else:
                self.emit_node(residual[ri])
                ri += 1
            emitted = True
        if not emitted:
            self.emit_line("pass")
        self.indent -= 1

    def emit_method(self, node: dict[str, Any]) -> None:
        name = py_name(node.get("name", "method"))
        params = list(node.get("params") or [])
        decorators = node.get("decorators") or []
        static = "staticmethod" in decorators        # dev21: a static method has no self
        meta = node.get("python") if isinstance(node.get("python"), dict) else {}
        # dev23: a method lifted from Python has its whole parameter list; a
        # class-body helper may name its first parameter anything, or be
        # called as a plain function while the class body runs (fractions:
        # _operator_fallbacks(monomorphic_operator, fallback_operator))
        if not static and "signature" not in meta and (not params or params[0] not in {"self", "cls"}):
            params = ["self"] + params
        param_types = node.get("param_types") if isinstance(node.get("param_types"), dict) else {}
        meta = node.get("python") if isinstance(node.get("python"), dict) else {}
        written = meta.get("param_annotations") if isinstance(meta.get("param_annotations"), dict) else {}
        defaults = node.get("param_defaults") if isinstance(node.get("param_defaults"), dict) else {}
        rendered_params = []
        for p in params:
            pname = py_name(p)
            if p in written:                          # dev23: the annotation as written
                rendered = f"{pname}: {written[p]}"
            elif p in param_types and p not in {"self", "cls"}:
                rendered = f"{pname}: {py_type_annotation(param_types[p])}"
            else:
                rendered = pname
            if p in defaults:
                rendered += f" = {self.expr(defaults[p])}"
            rendered_params.append(rendered)
        param_text = ", ".join(v14.py_param_list(node, list(params), rendered_params))   # dev20: *rest, **options
        flags = [str(x).lower() for x in (node.get("flags") or [])]
        prefix = "async def" if "async" in flags else "def"
        for d in decorators:                         # dev21 (1.6); they were dropped before
            self.emit_line("@" + self.expr(d))
        returns = f" -> {meta['returns']}" if meta.get("returns") else ""      # dev23
        self.emit_line(f"{prefix} {name}({param_text}){returns}:")
        self.indent += 1
        self._emit_docstring(node)                   # dev23
        v14.py_enter(self, node)             # dev19: addressable locals
        self.emit_block(node_list(node.get("body")))
        v14.py_leave(self)
        self.indent -= 1

    def emit_if(self, node: dict[str, Any]) -> None:
        self.emit_line(f"if {self.expr(node.get('cond'))}:")
        self.indent += 1
        body = node_list(node.get("then")) or node_list(node.get("body"))
        self.emit_block(body)
        self.indent -= 1
        for branch in node_list(node.get("elif")):
            self.emit_line(f"elif {self.expr(branch.get('cond'))}:")
            self.indent += 1
            self.emit_block(node_list(branch.get("body")))
            self.indent -= 1
        else_body = node_list(node.get("else")) or node_list(node.get("else_body"))
        if else_body:
            self.emit_line("else:")
            self.indent += 1
            self.emit_block(else_body)
            self.indent -= 1

    def emit_try(self, node: dict[str, Any]) -> None:
        self.emit_line("try:")
        self.indent += 1
        self.emit_block(node_list(node.get("body")))
        self.indent -= 1
        catches = node_list(node.get("catches"))
        finally_body = node_list(node.get("finally")) or node_list(node.get("finally_body"))
        if not catches and not finally_body:
            self.emit_line("except Exception:")
            self.indent += 1
            self.emit_line("raise")
            self.indent -= 1
            return
        # dev9: a try with only a finally keeps its finally (it was dropped)
        for catch in catches:
            condition = str(catch.get("condition", catch.get("type", "Exception")))
            name = catch.get("name", catch.get("var"))
            suffix = f" as {py_name(name)}" if name else ""
            self.emit_line(f"except {condition}{suffix}:")
            self.indent += 1
            self.emit_block(node_list(catch.get("body")))
            self.indent -= 1
        if finally_body:
            self.emit_line("finally:")
            self.indent += 1
            self.emit_block(finally_body)
            self.indent -= 1

    def emit_select(self, node: dict[str, Any]) -> None:
        arms = node.get("arms") if isinstance(node.get("arms"), list) else []
        match_expr = node.get("expr", node.get("value"))
        if arms and match_expr is not None:
            temp = "_p42_match_value"
            self.emit_line(f"{temp} = {self.expr(match_expr)}")
            emitted_any = False
            for arm in arms:
                if not isinstance(arm, dict):
                    continue
                pattern = arm.get("pattern")
                if pattern is None:
                    self.emit_line("else:")
                else:
                    keyword = "if" if not emitted_any else "elif"
                    pat_expr = self.expr(pattern) if isinstance(pattern, dict) else json_literal(pattern)
                    self.emit_line(f"{keyword} {temp} == {pat_expr}:")
                self.indent += 1
                self.emit_block(node_list(arm.get("body")))
                self.indent -= 1
                emitted_any = True
            if not emitted_any:
                self.emit_line("pass  # empty match")
            return
        cases = node.get("cases") if isinstance(node.get("cases"), list) else []
        emitted_any = False
        for idx, case in enumerate(cases):
            if not isinstance(case, dict):
                continue
            keyword = "if" if idx == 0 else "elif"
            self.emit_line(f"{keyword} {self.expr(case.get('cond'))}:")
            self.indent += 1
            self.emit_block(node_list(case.get("body")))
            self.indent -= 1
            emitted_any = True
        default_body = node_list(node.get("default")) or node_list(node.get("else"))
        if default_body:
            self.emit_line("else:")
            self.indent += 1
            self.emit_block(default_body)
            self.indent -= 1
            emitted_any = True
        if not emitted_any:
            self.emit_line("pass  # empty select")

    @staticmethod
    def _is_embedded_statement(impl_def: ImplDefinition) -> bool:
        """A front end's raw fallback: source statements that must run in the
        caller's scope (defect B, free-coder chat, 18 Dec 2026: as a separate
        zero-argument function its locals, assignments and returns were lost)."""
        n = impl_def.node if isinstance(impl_def.node, dict) else {}
        return bool(n.get("statement") or n.get("raw")) or str(impl_def.name).startswith("python.raw.")

    def emit_impl_use_statement(self, node: dict[str, Any]) -> None:
        name = str(node.get("name", ""))
        impl_def = self.program.impls.get(name)
        if impl_def is not None and self._is_embedded_statement(impl_def):
            py_impl = impl_def.implementation_for("python3")
            code = str((py_impl or {}).get("inline", "")) if py_impl else ""
            if not code:
                self.emit_line(f"_p42_unresolved_impl({json_literal(name)})")
                self.diagnostics.unresolved_impls.append(name)
                return
            # dev21: lines after the first keep the source file's
            # indentation; textwrap.dedent alone left them where they were
            relative = textwrap.dedent(code)
            try:
                ast.parse(relative)
            except SyntaxError:
                # a spec from a front end before dev21: take the statement's
                # own column off the lines after the first
                loc = impl_def.node.get("python_location") if isinstance(impl_def.node, dict) else None
                col = loc.get("col_offset") if isinstance(loc, dict) else None
                lines = code.splitlines()
                if isinstance(col, int) and col > 0 and len(lines) > 1:
                    relative = "\n".join([lines[0]] + [ln[col:] if ln[:col].strip() == "" else ln for ln in lines[1:]])
                try:
                    ast.parse(relative)
                except SyntaxError:
                    # not guessed at: a wrong indentation can still parse and mean something else
                    self.emit_line(f"_p42_unresolved_impl({json_literal(name)})")
                    self.diagnostics.unresolved_impls.append(name)
                    self.diagnostics.warn(f"raw Python statement {name} does not parse at any known indentation")
                    return
            for line in relative.splitlines():
                self.emit_line(line)
            return
        call = self.impl_call_expr(node)
        result = node.get("result")
        if result:
            self.emit_line(f"{py_name(result)} = {call}")
        else:
            self.emit_line(call)

    def expr(self, value: Any) -> str:
        if value is None:
            return "None"
        if isinstance(value, str):
            # Backward compatibility: legacy Plan42 used bare strings as variable
            # references.  New specs should use {"op":"var","name":"..."}
            # or {"op":"literal","value":"...","type":"str"}.
            return plan42_name(value)
        if not isinstance(value, dict):
            return json_literal(value)
        op = str(value.get("op", "")).lower()
        if op == "literal":
            return json_literal(value.get("value"))
        if op == "var":
            return plan42_name(value.get("name", "_"))
        if op == "cast":
            inner = self.expr(value.get("expr"))
            typ = canonical_type_name(value.get("to"))
            casts = {"str": "str", "int": "int", "float": "float", "bool": "bool", "list": "list", "dict": "dict"}
            func = casts.get(typ)
            return f"{func}({inner})" if func else inner
        if op == "nil":
            return "None"
        if op in {"list", "tuple", "set"}:
            items_raw = value.get("items") or value.get("values") or []
            items = ", ".join(self.expr(x) for x in items_raw)
            if op == "list":
                return f"[{items}]"
            if op == "tuple":
                if len(items_raw) == 1:
                    items += ","
                return f"({items})"
            if not items_raw:
                return "set()"                       # dev21: {} is an empty dictionary
            return f"{{{items}}}"
        if op == "dict":
            entries = value.get("entries", value.get("items", {}))
            if isinstance(entries, dict):
                return "{" + ", ".join(f"{json_literal(k)}: {self.expr(v)}" for k, v in entries.items()) + "}"
            parts = []
            for item in entries if isinstance(entries, list) else []:
                if isinstance(item, dict):
                    parts.append(f"{self.expr(item.get('key'))}: {self.expr(item.get('value'))}")
            return "{" + ", ".join(parts) + "}"
        if op == "attribute":
            return f"{self.expr(value.get('obj', value.get('on')))}.{py_name(value.get('name', value.get('attr', '_')))}"
        if op == "lambda":
            params = ", ".join(py_name(p) for p in (value.get("params") or []))
            body = self.expr(value.get("body", {"op":"nil"}))
            return f"(lambda {params}: {body})"
        if op in {"list_comp", "set_comp", "gen_expr"}:
            elt = self.expr(value.get("expr", value.get("elt", {"op":"nil"})))
            var = py_name(value.get("var", "item"))
            iterable = self.expr(value.get("in", value.get("iter", {"op":"literal","value":[]})))
            conds = value.get("ifs") if isinstance(value.get("ifs"), list) else []
            suffix = "".join(" if " + self.expr(c) for c in conds)
            inner = f"{elt} for {var} in {iterable}{suffix}"
            if op == "list_comp":
                return f"[{inner}]"
            if op == "set_comp":
                return f"{{{inner}}}"
            return f"({inner})"
        if op == "dict_comp":
            key = self.expr(value.get("key", {"op":"nil"}))
            val = self.expr(value.get("value", {"op":"nil"}))
            var = py_name(value.get("var", "item"))
            iterable = self.expr(value.get("in", value.get("iter", {"op":"literal","value":[]})))
            conds = value.get("ifs") if isinstance(value.get("ifs"), list) else []
            suffix = "".join(" if " + self.expr(c) for c in conds)
            return f"{{{key}: {val} for {var} in {iterable}{suffix}}}"
        if op == "await":
            return f"(await {self.expr(value.get('expr', value.get('value')))} )".replace(" )", ")")
        if op == "yield":
            expr = value.get("expr", value.get("value"))
            return "(yield)" if expr is None else f"(yield {self.expr(expr)})"   # dev21: a bare yield inside an expression needs its parentheses
        if op == "walrus":
            return f"({py_name(value.get('name', '_'))} := {self.expr(value.get('value', value.get('expr')))} )".replace(" )", ")")
        if op == "range":
            args = [value.get("from", {"op":"literal","value":0}), value.get("to"), value.get("step")]
            args = [a for a in args if a is not None]
            return "range(" + ", ".join(self.expr(a) for a in args) + ")"
        if op in self.BINOPS:
            return f"({self.expr(value.get('left'))} {self.BINOPS[op]} {self.expr(value.get('right'))})"
        if op == "and":
            return f"({self.expr(value.get('left'))} and {self.expr(value.get('right'))})"
        if op == "or":
            return f"({self.expr(value.get('left'))} or {self.expr(value.get('right'))})"
        if op == "not":
            inner = value.get("value", value.get("expr"))
            return f"(not {self.expr(inner)})"
        if op == "concat":
            if isinstance(value.get("args"), list):
                parts = [self.expr(x) for x in value.get("args", [])]
            else:
                parts = [self.expr(value.get("left")), self.expr(value.get("right"))]
            if value.get("strict"):                   # dev23 (1.8): Python's + as it is
                return "(" + " + ".join(parts) + ")"
            return " + ".join(f"str({p})" for p in parts if p != "None") or "''"
        if op == "format":
            template = json_literal(str(value.get("template", "")))
            args = value.get("args", {})
            if isinstance(args, dict):
                rendered = ", ".join(f"{py_name(k)}={self.expr(v)}" for k, v in args.items())
                return f"{template}.format({rendered})"
            if isinstance(args, list):
                rendered = ", ".join(self.expr(v) for v in args)
                return f"{template}.format({rendered})"
            return template
        if op == "in":
            item = self.expr(value.get("item", value.get("left")))
            coll = self.expr(value.get("collection", value.get("right")))
            return f"({item} in {coll})"
        if op == "slice":
            obj = self.expr(value.get("obj", value.get("collection")))
            start = self.expr(value.get("from", value.get("start"))) if value.get("from", value.get("start")) is not None else ""
            stop = self.expr(value.get("to", value.get("end"))) if value.get("to", value.get("end")) is not None else ""
            return f"{obj}[{start}:{stop}]"
        if op == "ternary":
            cond = self.expr(value.get("cond"))
            then = self.expr(value.get("then", value.get("true")))
            other = self.expr(value.get("else", value.get("false")))
            return f"({then} if {cond} else {other})"
        if op == "len":
            return f"len({self.expr(value.get('expr', value.get('value')))} )".replace(" )", ")")
        if op == "call":
            routine = plan42_name(value.get("routine", value.get("name", "call")))
            return f"{routine}({self.call_args(value)})"
        if op == "method":
            obj = self.expr(value.get("obj", value.get("on")))
            name = str(value.get("name", ""))
            return f"{obj}.{name}({self.call_args(value)})"
        if op == "new":
            cls = py_name(value.get("class", value.get("name", "object")))
            return f"{cls}({self.call_args(value)})"
        if op == "index":
            collection = self.expr(value.get("collection", value.get("obj")))
            key = self.expr(value.get("key", value.get("index")))
            return f"{collection}[{key}]"
        if op == "impl_use":
            return self.impl_call_expr(value)
        v14_text = v14.py_expr(self, value)  # dev19: 1.4 expressions
        if v14_text is not None:
            return v14_text
        # dev9: an unknown expression fails when evaluated (it was None)
        self.diagnostics.warn(f"unsupported expression op emitted as a loud failure: {op}")
        return "(_ for _ in ()).throw(NotImplementedError(" + json.dumps("Plan42 op not supported: " + op) + "))"

    def call_args(self, value: dict[str, Any]) -> str:
        """Positional arguments, then keyword arguments ("kwargs": a list of
        {"name": ..., "value": expr}) -- dev9, Claude (Opus 5.5)."""
        parts = [self.expr(x) for x in (value.get("args") or [])]
        for kw in (value.get("kwargs") or []):
            if isinstance(kw, dict):
                if kw.get("name") == "**":      # dev20: f(**options)
                    parts.append(f"**{self.expr(kw.get('value'))}")
                else:
                    parts.append(f"{py_name(kw.get('name', '_'))}={self.expr(kw.get('value'))}")
        return ", ".join(parts)

    def impl_call_expr(self, node: dict[str, Any]) -> str:
        name = str(node.get("name", ""))
        args = ", ".join(self.expr(x) for x in (node.get("args") or []))
        if name in self.program.impls:
            return f"{self.impl_helper_name(name)}({args})"
        if name in self.program.routines:
            return f"{py_name(name)}({args})"
        lib_text = v14.py_lib_call(self, node)   # dev19: library table
        if lib_text is not None:
            return lib_text
        if name.startswith("preferred."):
            return f"{self.preferred_helper_name(name)}({args})"
        if name.startswith("wik."):
            return f"{self.wik_helper_name(name)}({args})"
        self.diagnostics.unresolved_impls.append(name)
        return f"_p42_unresolved_impl({json_literal(name)}, {args})"


def _free_names(body: str, names: set[str]) -> set[str]:
    """dev22: which of names the generated body reads without binding them
    itself.  Strings, comments and the program's own definitions do not
    count (click: a docstring saying "Path", and click's own class Path,
    each made the lowering import pathlib)."""
    try:
        tree = ast.parse(body)
    except SyntaxError:
        return set(names)          # cannot tell: import as before dev22
    used: set[str] = set()
    bound: set[str] = set()
    for n in ast.walk(tree):
        if isinstance(n, ast.Name):
            (used if isinstance(n.ctx, ast.Load) else bound).add(n.id)
        elif isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            bound.add(n.name)
        elif isinstance(n, (ast.Import, ast.ImportFrom)):
            for alias in n.names:
                bound.add((alias.asname or alias.name).split(".")[0])
    return {x for x in names if x in used and x not in bound}


RUNTIME_HELPERS = r'''

def _p42_unresolved_impl(name, *args):
    raise NotImplementedError(f"Plan42 implementation is unresolved: {name} args={args!r}")


def _p42_file_path(path):
    import os
    root = os.environ.get("PLAN42_FILE_ROOT", "")
    if not root:
        raise RuntimeError("no file folder: set PLAN42_FILE_ROOT")
    text = str(path)
    if os.path.isabs(text) or ".." in text.split("/"):
        raise ValueError("path leaves the folder: " + text)
    base = os.path.realpath(root)
    full = os.path.realpath(os.path.join(base, text))
    if full != base and not full.startswith(base.rstrip("/") + "/"):
        raise ValueError("path leaves the folder: " + text)
    return full


class _p42_preferred_file_stream_lines:
    # each loop over it reads the file again from the start, on every target
    def __init__(self, input_path):
        self.input_path = input_path

    def __iter__(self):
        return _p42_file_lines(self.input_path)


def _p42_file_to_read(path):
    import os
    full = _p42_file_path(path)
    if not os.path.exists(full):
        raise FileNotFoundError("file not found: " + str(path))
    if not os.path.isfile(full):
        raise PermissionError("file not readable: " + str(path))
    return full


def _p42_preferred_file_read_text(input_path):
    full = _p42_file_to_read(input_path)
    try:
        with open(full, "rb") as source:
            data = source.read()
    except OSError:
        raise PermissionError("file not readable: " + str(input_path)) from None
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError:
        raise ValueError("not UTF-8: " + str(input_path)) from None


def _p42_preferred_file_exists(path):
    import os
    return os.path.exists(_p42_file_path(path))


def _p42_preferred_file_write_text(path, text, replace=False):
    import os
    if not isinstance(text, str):
        raise TypeError("write_text needs text")
    if not isinstance(replace, int) or replace not in (0, 1):
        raise TypeError("write_text: replace is true or false")
    full = _p42_file_path(path)
    if os.path.isdir(full):
        raise PermissionError("file not writable: " + str(path))
    if not os.path.isdir(os.path.dirname(full)):
        raise FileNotFoundError("folder not found: " + str(path))
    data = text.encode("utf-8")
    try:
        with open(full, "wb" if replace else "xb") as target:
            target.write(data)
    except FileExistsError:
        raise FileExistsError("file exists: " + str(path)) from None
    except OSError:
        raise PermissionError("file not writable: " + str(path)) from None


def _p42_preferred_file_read_lines(input_path):
    return list(_p42_file_lines(input_path))


def _p42_file_lines(input_path):
    full = _p42_file_to_read(input_path)
    try:
        source = open(full, "r", encoding="utf-8", newline="\n")
    except OSError:
        raise PermissionError("file not readable: " + str(input_path)) from None
    with source:
        try:
            for line in source:
                if line.endswith("\n"):
                    line = line[:-2] if line.endswith("\r\n") else line[:-1]
                yield line
        except UnicodeDecodeError:
            raise ValueError("not UTF-8: " + str(input_path)) from None


def _p42_preferred_data_jsonl_parse(raw_line):
    raw = raw_line.strip()
    if not raw:
        return None
    try:
        return json.loads(raw)
    except Exception:
        return None


def _p42_preferred_ui_progress(line_n, progress_interval, message=""):
    try:
        interval = int(progress_interval)
    except Exception:
        interval = 0
    if interval > 0 and int(line_n) % interval == 0:
        print(f"[plan42] {line_n}: {message}", file=sys.stderr)


def _p42_preferred_file_multiwrite_open(output_dir, target_langs, kinds):
    root = Path(output_dir)
    root.mkdir(parents=True, exist_ok=True)
    handles = {}
    for lang in target_langs:
        for kind in kinds:
            path = root / f"{lang}.{kind}"
            handles[(lang, kind)] = path.open("w", encoding="utf-8")
    return handles


def _p42_preferred_file_multiwrite_write(handles, lang, kind, text):
    handle = handles.get((lang, kind))
    if handle is None:
        raise KeyError(f"no Plan42 multiwrite handle for {(lang, kind)!r}")
    handle.write(str(text))


def _p42_preferred_file_multiwrite_close(handles):
    for handle in handles.values():
        handle.close()


def _p42_tsv_cell(value):
    if value is None:
        raise TypeError("write_tsv: a cell is nil")
    if isinstance(value, (list, tuple, set, dict)):
        raise TypeError("write_tsv: a cell is not a single value")
    text = str(value)
    if "\t" in text or "\n" in text or "\r" in text:
        raise ValueError("write_tsv: a cell has a tab or a line end")
    return text


def _p42_preferred_file_write_tsv(path, rows, replace=False):
    if rows is None or isinstance(rows, (str, bytes, int, float)):
        raise TypeError("write_tsv needs a list or a dict of rows")
    lines = []
    if isinstance(rows, dict):
        for key in sorted(rows):
            value = rows[key]
            if isinstance(value, (list, tuple, set)):
                value = " ".join(_p42_tsv_cell(x) for x in value)
            lines.append(_p42_tsv_cell(key) + "\t" + _p42_tsv_cell(value) + "\n")
    else:
        for row in rows:
            if isinstance(row, (list, tuple)):
                lines.append("\t".join(_p42_tsv_cell(x) for x in row) + "\n")
            else:
                lines.append(_p42_tsv_cell(row) + "\n")
    _p42_preferred_file_write_text(path, "".join(lines), replace)


def _p42_soundex_key(text):
    s = re.sub(r"[^A-Za-z]", "", str(text).upper())
    if not s:
        s = re.sub(r"\s+", "", str(text).upper())[:1] or "_"
    first = s[0]
    table = str.maketrans({
        "B":"1","F":"1","P":"1","V":"1",
        "C":"2","G":"2","J":"2","K":"2","Q":"2","S":"2","X":"2","Z":"2",
        "D":"3","T":"3","L":"4","M":"5","N":"5","R":"6",
    })
    digits = s.translate(table)
    compact = []
    last = ""
    for ch in digits[1:]:
        if ch.isdigit() and ch != last:
            compact.append(ch)
        last = ch
    return (first + "".join(compact) + "000")[:4]


def _p42_preferred_data_soundex_from_ipa(output_dir, lang):
    path = Path(output_dir) / f"{lang}.ipa"
    buckets = {}
    if not path.exists():
        return buckets
    with path.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            if not line or "\t" not in line:
                continue
            word, ipa = line.split("\t", 1)
            key = _p42_soundex_key(ipa or word)
            buckets.setdefault(key, []).append(word)
    return buckets


_P42_TOPIC_NOISE = {
    "noun", "verb", "adjective", "adverb", "proper", "pronoun", "article",
    "preposition", "conjunction", "interjection", "particle", "determiner",
    "plural", "singular", "masculine", "feminine", "neuter", "common",
    "uncountable", "countable", "transitive", "intransitive", "obsolete",
}


def _normalise_topic(raw):
    text = str(raw or "").strip().lower()
    text = re.sub(r"^[a-z]{2,5}[:_/ -]+", "", text)
    text = re.sub(r"[^\w\s-]+", " ", text, flags=re.UNICODE)
    words = [w for w in re.split(r"\s+", text) if w and w not in _P42_TOPIC_NOISE]
    if not words:
        return ""
    topic = " ".join(words).strip()
    return topic if len(topic) >= 3 else ""


def _extract_topics(entry):
    found = set()
    def add(value):
        if isinstance(value, str):
            n = _normalise_topic(value)
            if n:
                found.add(n)
        elif isinstance(value, list):
            for item in value:
                add(item)
    for key in ("topics", "categories", "tags", "raw_tags"):
        add(entry.get(key))
    for sense in entry.get("senses", []) or []:
        if not isinstance(sense, dict):
            continue
        for key in ("topics", "categories", "tags", "raw_tags"):
            add(sense.get(key))
        for gloss in sense.get("glosses", []) or []:
            if isinstance(gloss, str) and len(gloss) <= 80:
                add(gloss)
    return sorted(found)


def _first_ipa(entry):
    for sound in entry.get("sounds", []) or []:
        if not isinstance(sound, dict):
            continue
        ipa = sound.get("ipa") or sound.get("enpr") or ""
        if ipa:
            return str(ipa).strip("/[] ")
    return ""


def _p42_collapse_tsv(path, merge=False):
    p = Path(path)
    if not p.exists():
        return
    rows = {}
    order = []
    with p.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            if not line:
                continue
            if "\t" in line:
                key, value = line.split("\t", 1)
            else:
                key, value = line, ""
            if key not in rows:
                rows[key] = set() if merge else value
                order.append(key)
            if merge:
                rows[key].update(x for x in value.split() if x)
    with p.open("w", encoding="utf-8") as f:
        for key in order:
            value = " ".join(sorted(rows[key])) if merge else rows[key]
            f.write(f"{key}\t{value}\n")


def _p42_wik_collapse_words(output_dir, lang):
    _p42_collapse_tsv(Path(output_dir) / f"{lang}.words", merge=False)


def _p42_wik_collapse_scope(output_dir, lang):
    _p42_collapse_tsv(Path(output_dir) / f"{lang}.scope", merge=True)


def _p42_wik_collapse_ipa(output_dir, lang):
    _p42_collapse_tsv(Path(output_dir) / f"{lang}.ipa", merge=False)

def _p42_split_cli_list(value):
    if value is None or value == "":
        return []
    if isinstance(value, (list, tuple)):
        return [str(x) for x in value]
    return [x.strip() for x in str(value).split(",") if x.strip()]


def _p42_preferred_log_debug(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").debug(str(message), extra={"plan42_context": context or {}})


def _p42_preferred_log_info(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").info(str(message), extra={"plan42_context": context or {}})


def _p42_preferred_log_warn(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").warning(str(message), extra={"plan42_context": context or {}})


def _p42_preferred_log_error(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").error(str(message), extra={"plan42_context": context or {}})


def _p42_preferred_log_fatal(message, context=None):
    import logging as _logging
    _logging.getLogger("plan42").critical(str(message), extra={"plan42_context": context or {}})
    raise SystemExit(1)


def _p42_preferred_log_structured(level, event, fields=None):
    import logging as _logging
    payload = {"event": str(event), "fields": fields or {}}
    _logging.getLogger("plan42").log(getattr(_logging, str(level).upper(), _logging.INFO), json.dumps(payload, sort_keys=True))


def _p42_preferred_json_parse(text):
    return json.loads(text)


def _p42_preferred_json_stringify(value):
    return json.dumps(value, ensure_ascii=False, sort_keys=True)


def _p42_preferred_json_read(path):
    with Path(path).open("r", encoding="utf-8") as _f:
        return json.load(_f)


def _p42_preferred_json_write(value, path):
    p = Path(path)
    p.parent.mkdir(parents=True, exist_ok=True)
    with p.open("w", encoding="utf-8") as _f:
        json.dump(value, _f, ensure_ascii=False, sort_keys=True, indent=2)
        _f.write("\n")


def _p42_preferred_json_write_atomic(value, path):
    p = Path(path)
    p.parent.mkdir(parents=True, exist_ok=True)
    tmp = p.with_name(p.name + ".tmp")
    _p42_preferred_json_write(value, tmp)
    tmp.replace(p)


def _p42_preferred_api_adapter(config):
    if not isinstance(config, dict):
        raise TypeError("preferred.api.adapter expects a dict")
    out = dict(config)
    out.setdefault("timeout", 30)
    out.setdefault("headers", {})
    out.setdefault("audit", True)
    return out


def _p42_preferred_api_auth_bearer(token):
    if not token:
        raise ValueError("empty bearer token refused")
    return {"Authorization": "Bearer " + str(token)}


def _p42_preferred_api_validate_request(schema, payload):
    # Minimal structural validator.  Full schema engines belong behind backend
    # libraries; this catches required keys without inventing a schema dialect.
    if not isinstance(schema, dict):
        return True
    required = schema.get("required", [])
    missing = [k for k in required if not isinstance(payload, dict) or k not in payload]
    if missing:
        raise ValueError("API request missing required keys: " + ", ".join(map(str, missing)))
    return True


def _p42_preferred_api_validate_response(schema, payload):
    return _p42_preferred_api_validate_request(schema, payload)


def _p42_preferred_api_map_error(status, body=None):
    return {"status": int(status), "body": body, "retryable": int(status) in {408, 409, 425, 429, 500, 502, 503, 504}}


def _p42_preferred_api_audit_call(name, details=None):
    _p42_preferred_log_structured("info", "api.call", {"name": name, "details": details or {}})


def _p42_preferred_api_request(adapter, endpoint, params=None):
    import urllib.parse as _urlparse
    import urllib.request as _urlrequest
    cfg = _p42_preferred_api_adapter(adapter)
    base = str(cfg.get("base_url", "")).rstrip("/")
    if not base:
        raise ValueError("preferred.api.request requires base_url")
    endpoint_text = str(endpoint).lstrip("/")
    url = base + "/" + endpoint_text
    method = str(cfg.get("method", "GET")).upper()
    headers = dict(cfg.get("headers", {}))
    timeout = int(cfg.get("timeout", 30))
    data = None
    if method == "GET" and params:
        url += ("&" if "?" in url else "?") + _urlparse.urlencode(params)
    elif params is not None:
        data = json.dumps(params).encode("utf-8")
        headers.setdefault("Content-Type", "application/json")
    req = _urlrequest.Request(url, data=data, headers=headers, method=method)
    if cfg.get("audit", True):
        _p42_preferred_api_audit_call(endpoint_text, {"method": method})
    with _urlrequest.urlopen(req, timeout=timeout) as resp:
        raw = resp.read()
        text = raw.decode("utf-8", errors="replace")
        ctype = resp.headers.get("Content-Type", "")
        if "json" in ctype.lower():
            try:
                return json.loads(text)
            except Exception:
                return text
        return text


def _p42_preferred_api_get(adapter, endpoint, params=None):
    cfg = dict(adapter)
    cfg["method"] = "GET"
    return _p42_preferred_api_request(cfg, endpoint, params)


def _p42_preferred_api_post(adapter, endpoint, payload=None):
    cfg = dict(adapter)
    cfg["method"] = "POST"
    return _p42_preferred_api_request(cfg, endpoint, payload)
'''


# ---------------------------------------------------------------------------
# Compatibility preflight
# ---------------------------------------------------------------------------

STATEMENT_OPS = {
    "const", "declare", "assign", "routine", "class", "method", "struct", "return",
    "output", "noop", "pass", "assert", "delete", "import", "expr", "with",
    "if", "while", "until", "for_each", "for_range", "try",
    "catch", "raise", "break", "continue", "module", "select", "match", "impl", "impl_use",
}
EXPRESSION_OPS = {
    "literal", "var", "cast", "nil", "add", "sub", "mul", "div", "mod",
    "eq", "neq", "lt", "lte", "gt", "gte", "and", "or", "not",
    "concat", "format", "in", "index", "slice", "ternary", "len",
    "call", "method", "new", "attribute", "lambda", "list", "tuple", "set", "dict",
    "pow", "floordiv", "is", "is_not",
    "list_comp", "set_comp", "dict_comp", "gen_expr", "await", "yield", "walrus", "range", "impl_use",
}
# dev19: node specification 1.4 (plan42_v14.py)
STATEMENT_OPS |= v14.STATEMENT_OPS
EXPRESSION_OPS |= v14.EXPRESSION_OPS
PYTHON_NATIVE_OPS = STATEMENT_OPS | EXPRESSION_OPS
# dev9: the whole Plan42 node vocabulary, for --validate and compatibility
KNOWN_OPS = STATEMENT_OPS | EXPRESSION_OPS | {"requires", "require"}


def validate_vocabulary(spec: Any) -> dict[str, Any]:
    """dev9: every node's op must be in the Plan42 vocabulary (node spec 1.2).
    Returns {valid, node_count, unknown_ops: [{path, op, near}]}.  A generator
    used to drop or no-op an op it did not know, so an invented node (a model
    writing Plan42) passed silently."""
    import difflib
    unknown: list[dict[str, Any]] = []
    capabilities: list[dict[str, Any]] = []
    external: list[dict[str, Any]] = []
    count = 0
    nodes = spec.get("nodes") if isinstance(spec, dict) and isinstance(spec.get("nodes"), list) else []
    routines = {str(n.get("name")) for n in nodes if isinstance(n, dict) and str(n.get("op", "")).lower() == "routine"}
    impls = {str(n.get("name")) for n in nodes if isinstance(n, dict) and str(n.get("op", "")).lower() == "impl"}
    known_caps = sorted(k for k in PREFERRED_CAPABILITY_BACKENDS if not k.endswith("."))
    for path, node in _walk_plan42(spec):
        count += 1
        op = str(node.get("op", "")).lower()
        if op not in KNOWN_OPS:
            near = difflib.get_close_matches(op, sorted(KNOWN_OPS), n=3, cutoff=0.6)
            unknown.append({"path": path, "op": op, "near": near})
            continue
        # dev11: a capability that nothing defines makes the spec
        # unrunnable on every target; it was valid by --validate and only
        # runtime_unresolved in --compatibility
        if op == "impl_use":
            name = str(node.get("name", ""))
            if name in routines or name in impls:
                continue
            if name.startswith("preferred.") and preferred_capability_status(name, "python3") != "unknown":
                continue
            near = difflib.get_close_matches(name, known_caps, n=3, cutoff=0.6)
            capabilities.append({"path": path, "name": name, "near": near})
        elif op == "call":
            name = str(node.get("routine", node.get("name", "")))
            if name and name not in routines and name not in impls:
                external.append({"path": path, "name": name})
    # dev19: field shapes of the 1.4 nodes and argument counts of library calls
    field_problems = v14.validate_fields(_walk_plan42(spec))
    field_problems += v14.block_problems(spec)       # dev21: a LEAVE outside its BLOCK
    # dev20: a node newer than the spec's own "spec" label
    label = spec.get("spec") if isinstance(spec, dict) else None
    label_problems = v14.label_problems(label, _walk_plan42(spec))
    return {"schema": "plan42.validate/4", "spec_version": PLAN42_SPEC_VERSION,
            "valid": not unknown and not capabilities and not field_problems and not label_problems, "node_count": count,
            "unknown_ops": unknown, "unknown_capabilities": capabilities,
            "field_problems": field_problems, "label_problems": label_problems,
            # calls to names the spec does not define: Python builtins lower
            # on python3 only; listed, not invalid
            "external_calls": external}
BASH_NATIVE_STATEMENTS = {"const", "declare", "assign", "routine", "return", "output", "noop", "pass", "assert", "delete", "if", "while", "until", "for_each", "for_range", "break", "continue", "module", "match", "select"}
BASH_NATIVE_EXPRS = {"literal", "var", "cast", "nil", "add", "sub", "mul", "div", "mod", "eq", "neq", "lt", "lte", "gt", "gte", "not", "and", "or", "concat", "format", "in", "len", "list", "tuple", "set", "range"}
CLASSIC_REXX_NATIVE_STATEMENTS = {"const", "declare", "assign", "routine", "return", "output", "expr", "noop", "pass", "assert", "delete", "if", "while", "until", "for_each", "for_range", "break", "continue", "module", "match", "select", "raise"}
CLASSIC_REXX_NATIVE_EXPRS = {"literal", "var", "cast", "nil", "add", "sub", "mul", "div", "mod", "eq", "neq", "lt", "lte", "gt", "gte", "not", "and", "or", "concat", "format", "in", "len", "slice", "ternary", "list", "tuple", "set", "call", "impl_use", "pow", "floordiv", "is", "is_not"}
OOREXX_NATIVE_STATEMENTS = CLASSIC_REXX_NATIVE_STATEMENTS | {"class", "method", "struct"}   # dev19: struct is a record class
OOREXX_NATIVE_EXPRS = CLASSIC_REXX_NATIVE_EXPRS | {"method", "new", "attribute", "index"}
RUST_NATIVE_STATEMENTS = {"const", "declare", "assign", "routine", "return", "output", "noop", "pass", "assert", "if", "while", "for_each", "for_range", "break", "continue", "raise", "impl", "impl_use"}
RUST_NATIVE_EXPRS = {"literal", "var", "cast", "nil", "add", "sub", "mul", "div", "mod", "eq", "neq", "lt", "lte", "gt", "gte", "not", "and", "or", "concat", "format", "in", "len", "index", "ternary", "list", "tuple", "set", "call", "impl_use"}
C_NATIVE_STATEMENTS = {"const", "declare", "assign", "routine", "return", "output", "noop", "pass", "assert", "if", "while", "until", "for_each", "for_range", "break", "continue", "module", "match", "select", "raise", "impl", "impl_use"}
C_NATIVE_EXPRS = {"literal", "var", "cast", "nil", "add", "sub", "mul", "div", "mod", "eq", "neq", "lt", "lte", "gt", "gte", "not", "and", "or", "concat", "format", "in", "len", "index", "ternary", "list", "tuple", "set"}


REXX_LOOP_OPS = {"while", "until", "for_each", "for_range", "loop", "repeat"}
REXX_EARLY_EXIT_OPS = {"return", "break", "continue"}


def _contains_op(nodes: Any, ops: set[str]) -> bool:
    for _path, n in _walk_plan42(nodes):
        if str(n.get("op", "")).lower() in ops:
            return True
    return False


def rexx_try_refusals(spec: Any) -> dict[int, str]:
    """dev9: the Rexx backends lower TRY with SIGNAL to labels.  SIGNAL ends
    every active DO loop in the routine, so a TRY inside a loop would stop the
    loop; and a RETURN, BREAK or CONTINUE inside a TRY that has FINALLY would
    leave without running the FINALLY.  Those TRY nodes are refused (keyed by
    id of the node), never emitted wrongly."""
    refused: dict[int, str] = {}

    def walk(value: Any, in_loop: bool) -> None:
        if isinstance(value, list):
            for item in value:
                walk(item, in_loop)
            return
        if not isinstance(value, dict):
            return
        op = str(value.get("op", "")).lower()
        if op in {"routine", "method", "class"}:
            in_loop = False
        if op == "try":
            if in_loop:
                refused[id(value)] = "try inside a loop (SIGNAL would end the loop)"
            elif node_list(value.get("finally")) and _contains_op(value.get("body"), REXX_EARLY_EXIT_OPS):
                refused[id(value)] = "return, break or continue inside a try that has finally"
        child_in_loop = in_loop or op in REXX_LOOP_OPS
        for k, v in value.items():
            if isinstance(v, (dict, list)):
                walk(v, child_in_loop)

    walk(spec, False)
    return refused


def _walk_plan42(value: Any, path: str = "$") -> Iterable[tuple[str, dict[str, Any]]]:
    if isinstance(value, dict):
        if isinstance(value.get("op"), str):
            yield path, value
        for k, v in value.items():
            if isinstance(v, (dict, list)):
                yield from _walk_plan42(v, f"{path}.{k}")
    elif isinstance(value, list):
        for i, item in enumerate(value):
            yield from _walk_plan42(item, f"{path}[{i}]")


def target_compatibility(program: Plan42Program, target: str) -> dict[str, Any]:
    raw_target = target.strip().lower()
    t = normalise_target(target)
    display_target = "regina" if t == "classicrexx" and raw_target in {"regina", "rexx"} else t
    issues: list[dict[str, Any]] = []
    by_kind: dict[str, int] = {}

    def issue(kind: str, severity: str, path: str, op: str, reason: str) -> None:
        by_kind[kind] = by_kind.get(kind, 0) + 1
        issues.append({"kind": kind, "severity": severity, "path": path, "op": op, "reason": reason})

    try_refusals = rexx_try_refusals(program.spec) if t in {"classicrexx", "oorexx"} else {}
    for path, node in _walk_plan42(program.spec):
        op = str(node.get("op", "")).lower()
        if op not in KNOWN_OPS:
            issue("unknown_op", "high", path, op, "not a Plan42 node (see --validate)")
            continue
        # dev19: 1.4 nodes -- a target lowers one or refuses it loudly
        v14_issue = v14.target_issue(node, t)
        if v14_issue is not None:
            issue(v14_issue[0], v14_issue[1], path, op, v14_issue[2])
        if op in v14.ALL_OPS:
            if node.get("kwargs") and t != "python3":
                issue("keyword_arguments", "high", path, op, f"{t} has no keyword arguments; call carries {len(node.get('kwargs') or [])}")
            continue
        if op == "try" and t in {"classicrexx", "oorexx"}:
            why = try_refusals.get(id(node))
            if why:
                issue("refused_statement", "high", path, op, f"{t}: {why} (loud refusal emitted)")
            else:
                issue("emulated_statement", "medium", path, op, f"{t} lowers try with SIGNAL ON SYNTAX; only the first catch is used")
            continue
        # dev9 (defect C, free-coder chat): a program resting on a front end's
        # embedded source is not native Plan42 for any target -- the backend
        # contract forbids collapsing native and emulated
        if op == "impl" and (node.get("raw") or node.get("statement") or str(node.get("name", "")).startswith("python.raw.")):
            sev = "medium" if t == "python3" else "high"
            issue("embedded_source", sev, path, op, f"impl {node.get('name')} is embedded source text, not Plan42")
        # dev9: keyword arguments exist natively only in Python; every other
        # target must refuse rather than pass them positionally or drop them.
        if node.get("kwargs") and t != "python3":
            issue("keyword_arguments", "high", path, op, f"{t} has no keyword arguments; call carries {len(node.get('kwargs') or [])}")
        if op == "impl":
            impls = node.get("implementations") if isinstance(node.get("implementations"), dict) else {}
            aliases = [t] + (["python", "py"] if t == "python3" else []) + (["sh"] if t == "bash" else []) + (["rexx", "regina", "classic-rexx", "classic_rexx"] if t == "classicrexx" else []) + (["oo_rexx", "oo-rexx", "orx"] if t == "oorexx" else []) + (["c11"] if t == "c" else [])
            if not any(isinstance(impls.get(a), dict) for a in aliases):
                issue("missing_impl_for_target", "high", path, op, f"impl {node.get('name')} has no {t} implementation")
        elif op == "impl_use":
            name = str(node.get("name", ""))
            if name in program.impls:
                impl = program.impls[name].implementation_for(t)
                if impl is None:
                    issue("unresolved_impl_use", "high", path, op, f"impl_use {name} has no {t} implementation")
            elif name.startswith("preferred."):
                status = preferred_capability_status(name, t)
                sev = preferred_capability_severity(status)
                if sev == "high":
                    issue("preferred_refused", "high", path, op, f"preferred capability {name} is {status} for {t}")
                elif sev == "medium":
                    issue("preferred_degraded", "medium", path, op, f"preferred capability {name} is {status} for {t}")
                elif sev == "low":
                    issue("preferred_runtime_or_fallback", "low", path, op, f"preferred capability {name} is {status} for {t}")
            elif name.startswith("wik."):
                if t not in {"python3"}:
                    issue("runtime_unresolved", "high", path, op, f"wik helper {name} is implemented only by Python runtime in this drop")
            elif name not in program.routines:
                issue("runtime_unresolved", "high", path, op, f"impl_use {name} is not known as impl or routine")
        elif t == "python3":
            if op and op not in PYTHON_NATIVE_OPS:
                issue("unsupported_op", "medium", path, op, "Python backend will preserve or no-op unsupported node")
        elif t == "bash":
            # dev10: refusals come from a dry compile of the Bash backend
            # (below), which knows exactly which nodes it cannot carry
            if op == "try" and not node_list(node.get("catches")):
                issue("emulated_statement", "medium", path, op, "bash: a raise inside try stops the script before finally runs")
        elif t == "classicrexx":
            if op in STATEMENT_OPS and op not in CLASSIC_REXX_NATIVE_STATEMENTS and op != "impl":
                issue("refused_statement", "high", path, op, "Classic REXX backend has no form for this statement (loud refusal emitted)")
            elif op in EXPRESSION_OPS and op not in CLASSIC_REXX_NATIVE_EXPRS:
                issue("degraded_expression", "medium", path, op, "Classic REXX backend cannot natively carry this expression")
        elif t == "oorexx":
            if op in STATEMENT_OPS and op not in OOREXX_NATIVE_STATEMENTS and op != "impl":
                # dev9: the backend emits a loud unresolved call for these, so
                # the program cannot run correctly: high, not degraded
                issue("refused_statement", "high", path, op, "ooRexx backend has no form for this statement (loud refusal emitted)")
            elif op in EXPRESSION_OPS and op not in OOREXX_NATIVE_EXPRS:
                issue("degraded_expression", "medium", path, op, "ooRexx backend cannot natively carry this expression")
        elif t == "rust":
            if op in STATEMENT_OPS and op not in RUST_NATIVE_STATEMENTS and op != "impl":
                issue("degraded_statement", "medium", path, op, "Rust scaffold preserves this statement without native semantics")
            elif op in EXPRESSION_OPS and op not in RUST_NATIVE_EXPRS:
                issue("degraded_expression", "medium", path, op, "Rust scaffold cannot natively carry this expression yet")
        elif t == "c":
            if op in STATEMENT_OPS and op not in C_NATIVE_STATEMENTS and op != "impl":
                issue("degraded_statement", "medium", path, op, "C backend preserves this statement without native semantics")
            elif op in EXPRESSION_OPS and op not in C_NATIVE_EXPRS:
                issue("degraded_expression", "medium", path, op, "C backend cannot natively carry this expression safely yet")
        else:
            issue("backend_not_ready", "high", path, op, f"{t} backend is registered but not implemented")

    if t == "c":
        # dev10: the C backend reports what it refused while compiling
        try:
            dry = CBackend(program)
            dry.compile()
            for op_name, what in getattr(dry, "refusals", []):
                issue("refused", "high", "$", op_name, f"c: {what} (loud refusal emitted)")
        except Exception as exc:
            issue("refused", "high", "$", "compile", f"c backend failed: {exc}")
    if t == "bash":
        # dev10: the Bash backend reports what it refused while compiling
        try:
            dry = BashBackend(program)
            dry.compile()
            for op_name, what in dry.refusals:
                issue("refused", "high", "$", op_name, f"bash: {what} (loud refusal emitted)")
        except Exception as exc:  # a crash is itself a refusal
            issue("refused", "high", "$", "compile", f"bash backend failed: {exc}")

    # dev28: python3 and the Rexx targets emit a loud failure for a node they
    # have no form for in that position (an expression node used as a
    # statement, such as a top-level invoke); dev27 judged ops alone, so such a
    # spec was native while its program failed when it ran.
    if t in ("python3", "oorexx", "classicrexx"):
        try:
            dry = backend_for(t, program)
            dry.compile()
            for w in dry.diagnostics.warnings:
                if "emitted as a loud failure" in w or "emitted as loud failure" in w or "emitted a loud unresolved call" in w:
                    issue("refused", "high", "$", w.rsplit(" ", 1)[-1].rstrip(";"), f"{t}: {w}")
        except Exception as exc:
            issue("refused", "high", "$", "compile", f"{t} backend failed: {exc}")
    # dev27: a spec that fails --validate is not deliverable on any target.
    # dev26 and earlier judged only what the backend could carry, so a spec
    # with a field the node does not have (invoke with "routine" for
    # "callee") was "native" while its lowering raised NotImplementedError.
    vr = validate_vocabulary(program.spec)
    if not vr.get("valid", True):
        parts = []
        for key, one, many in (("unknown_ops", "unknown op", "unknown ops"),
                               ("field_problems", "field problem", "field problems"),
                               ("label_problems", "node newer than the spec label", "nodes newer than the spec label"),
                               ("unknown_capabilities", "unknown capability", "unknown capabilities")):
            n = len(vr.get(key) or [])
            if n:
                parts.append(f"{n} {one if n == 1 else many}")
        issue("invalid_spec", "high", "$", "spec",
              "the spec fails --validate: " + (", ".join(parts) or "see --validate"))
    high = any(i["severity"] == "high" for i in issues)
    medium = any(i["severity"] == "medium" for i in issues)
    if high:
        status = "runtime_unresolved"
    elif any(i["kind"] == "embedded_source" for i in issues):
        status = "emulated"     # dev9: runs, but as embedded source, not Plan42
    elif medium:
        status = "degraded_but_reversible"
    else:
        status = "native"
    return {
        "target": display_target,
        "status": status,
        # dev12: the Plan42 contract's vocabulary (ChatGPT, REQ-00012469):
        # native/scaffold/emulated/unsupported; see CONTRACT_STATUS
        "contract_status": contract_status(status, t),
        "deliverable": contract_status(status, t) in {"native", "emulated"},
        "issues": issues,
        "by_kind": by_kind,
        "unresolved_impls": sum(1 for i in issues if "impl" in i["kind"] or i["kind"] == "runtime_unresolved"),
        "unsupported_nodes": sum(1 for i in issues if i["kind"].startswith("unsupported") or i["kind"].startswith("degraded")),
    }


# dev12: plan42c compatibility status -> Plan42 contract status.  Only
# native and emulated output may be delivered; scaffold is source that does not
# carry the plan's full meaning; unsupported fails closed at run time.
CONTRACT_STATUS = {
    "native": "native",
    "emulated": "emulated",                    # runs; parts are embedded source
    "degraded_but_reversible": "scaffold",     # runs; some nodes approximated
    "runtime_unresolved": "unsupported",       # refuses loudly when reached
}


def contract_status(status: str, target: str) -> str:
    if normalise_target(target) == "rust" and status != "runtime_unresolved":
        return "scaffold"                      # the Rust backend is a scaffold
    return CONTRACT_STATUS.get(status, "unsupported")


def compatibility_report(program: Plan42Program, targets: list[str]) -> dict[str, Any]:
    results = [target_compatibility(program, target) for target in targets]
    preferreds = plan42_preferred_declarations(program.spec)
    return {
        "schema": "plan42.compatibility_report.v1",
        "module": program.spec.get("module"),
        "preferreds": preferreds,
        "summary": {r["target"]: {
            "status": r["status"],
            "contract_status": r["contract_status"],
            "deliverable": r["deliverable"],
            "issues": len(r["issues"]),
            "unresolved_impls": r["unresolved_impls"],
            "unsupported_nodes": r["unsupported_nodes"],
        } for r in results},
        "results": results,
    }


# ---------------------------------------------------------------------------
# Backend factory and command actions
# ---------------------------------------------------------------------------


def backend_for(target: str, program: Plan42Program, *, include_runtime: str = "auto") -> Backend:
    t = normalise_target(target)
    if t == "python3":
        return PythonBackend(program, include_runtime=include_runtime)
    # dev22 (1.7): NEG and POS as 0 - x and x where operands are numbers
    program = Plan42Program(v14.numeric_unary(program.spec))
    if t == "rust":
        return RustBackend(program, include_runtime=include_runtime)
    if t == "oorexx":
        return OORexxBackend(program, include_runtime=include_runtime)
    if t == "classicrexx":
        return ClassicRexxBackend(program, include_runtime=include_runtime)
    if t == "c":
        return CBackend(program, include_runtime=include_runtime)
    if t == "cpp":
        return CppBackend(program, include_runtime=include_runtime)
    if t == "java":
        return JavaBackend(program, include_runtime=include_runtime)
    if t == "bash":
        return BashBackend(program, include_runtime=include_runtime)
    raise ValueError(f"unknown target backend: {target}")


def compile_plan42(input_path: Path, output_path: Optional[Path], *, target: str, include_runtime: str, diagnostics_path: Optional[Path] = None, compatibility_path: Optional[Path] = None, fail_on_incompatible: bool = False) -> int:
    spec = read_json(input_path)
    if spec.get("spec") == "1.3-candidate":
        import plan42_extended as extended
        try:
            extended.validate(spec)
            if normalise_target(target) != "oorexx":
                raise ValueError("ooRexx source profile has no qualified backend for " + target)
            if fail_on_incompatible:
                raise ValueError("source-specific profile is not native portable Plan42")
            data = extended.lower(spec)
        except (ValueError, KeyError, TypeError) as exc:
            print(f"plan42c: {exc}", file=sys.stderr)
            return 5
        report = {"schema": "plan42.oorexx.compatibility/1",
                  "target": "oorexx", "status": "source-specific", "contract_status": "emulated",
                  "deliverable": False,
                  "source_evidence_verified": True,
                  "semantic_qualification": "not-run"}
        if compatibility_path:
            write_text(compatibility_path, json.dumps(report, indent=2) + "\n")
        if diagnostics_path:
            write_text(diagnostics_path, json.dumps(report, indent=2) + "\n")
        if output_path:
            output_path.write_bytes(data)
        else:
            sys.stdout.buffer.write(data)
        return 0
    program = Plan42Program(spec)
    compat = target_compatibility(program, target)
    if compatibility_path:
        write_text(compatibility_path, json.dumps(compat, indent=2, ensure_ascii=False) + "\n")
    if fail_on_incompatible and compat.get("status") != "native":
        print(f"plan42c: target {normalise_target(target)} is not natively compatible: {compat.get('status')}", file=sys.stderr)
        return 5
    backend = backend_for(target, program, include_runtime=include_runtime)
    try:
        text = backend.compile()
    except NotImplementedError as exc:
        print(f"plan42c: {exc}", file=sys.stderr)
        return 3
    write_text(output_path, text)
    if diagnostics_path:
        write_text(diagnostics_path, json.dumps(backend.diagnostics.as_dict(), indent=2, ensure_ascii=False) + "\n")
    return 0


def py_compile_check(path: Path) -> tuple[bool, str]:
    proc = subprocess.run([sys.executable, "-m", "py_compile", str(path)], text=True, capture_output=True)
    return proc.returncode == 0, (proc.stderr or proc.stdout)


def run_py2plan42(py2plan42: Path, source: Path, out_spec: Path, module: str) -> None:
    proc = subprocess.run(
        [sys.executable, str(py2plan42), str(source), "--module", module, "-o", str(out_spec)],
        text=True,
        capture_output=True,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"py2plan42 failed rc={proc.returncode}\nSTDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}")


def run_ouroboros(source_py: Path, *, py2plan42: Path, workdir: Path, include_runtime: str) -> dict[str, Any]:
    workdir.mkdir(parents=True, exist_ok=True)
    spec1_path = workdir / "round1.plan42.json"
    gen_py_path = workdir / "round2.generated.py"
    spec2_path = workdir / "round3.plan42.json"
    diag_path = workdir / "round2.diagnostics.json"

    module = py_name(source_py.stem, fallback="OuroborosModule")
    run_py2plan42(py2plan42, source_py, spec1_path, module)
    rc = compile_plan42(spec1_path, gen_py_path, target="python3", include_runtime=include_runtime, diagnostics_path=diag_path)
    if rc != 0:
        raise RuntimeError(f"plan42 compile failed rc={rc}")
    py_ok, py_msg = py_compile_check(gen_py_path)
    # Feed the generated Python back into py2plan42.  This deliberately tests
    # whether the compiler emits parseable Python that can re-enter the loop.
    if py_ok:
        run_py2plan42(py2plan42, gen_py_path, spec2_path, module + "RoundTrip")

    spec1 = Plan42Program(read_json(spec1_path))
    spec2 = Plan42Program(read_json(spec2_path)) if spec2_path.exists() else None
    report = {
        "status": "pass" if py_ok and spec2 is not None else "fail",
        "source": str(source_py),
        "workdir": str(workdir),
        "artifacts": {
            "round1_spec": str(spec1_path),
            "round2_python": str(gen_py_path),
            "round2_diagnostics": str(diag_path),
            "round3_spec": str(spec2_path) if spec2_path.exists() else None,
        },
        "python_compile": {"ok": py_ok, "message": py_msg},
        "round1": spec1.feature_summary(),
        "round3": spec2.feature_summary() if spec2 is not None else None,
        "semantic_checks": {},
    }
    if spec2 is not None:
        r1 = spec1.feature_summary()
        r3 = spec2.feature_summary()
        for key in ("routines", "classes", "constants"):
            missing = sorted(set(r1[key]) - set(r3[key]))
            report["semantic_checks"][key + "_missing_after_roundtrip"] = missing
        report["semantic_checks"]["roundtrip_node_count_delta"] = int(r3["node_count"]) - int(r1["node_count"])
        if any(report["semantic_checks"][k] for k in report["semantic_checks"] if k.endswith("missing_after_roundtrip")):
            report["status"] = "fail"
    return report


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------


def main(argv: Optional[list[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="Compile Plan42 JSON specs to target source code. Current full backend: Python3; Rust is scaffold/static.")
    parser.add_argument("input", nargs="?", help="Plan42 JSON input file")
    parser.add_argument("-o", "--output", help="Generated source output path. Defaults to stdout.")
    parser.add_argument("--target", default="python3", help="Target backend: python3, bash, classicrexx, oorexx, c ready/static; rust scaffold/static; cpp/java registered.")
    parser.add_argument("--runtime", choices=["auto", "always", "never"], default="auto", help="Include generated Python runtime helpers.")
    parser.add_argument("--diagnostics", help="Write compiler diagnostics JSON.")
    parser.add_argument("--compatibility", help="Write target compatibility preflight JSON.")
    parser.add_argument("--fail-on-incompatible", action="store_true", help="Return rc=5 before emission when target compatibility is not native.")
    parser.add_argument("--list-targets", action="store_true", help="List registered targets and exit.")
    parser.add_argument("--ouroboros", metavar="SOURCE.py", help="Run Python -> Plan42 -> Python -> Plan42 round-trip check.")
    parser.add_argument("--py2plan42", default="py2plan42.py", help="Path to py2plan42.py for --ouroboros.")
    parser.add_argument("--workdir", default=".plan42_ouroboros", help="Work directory for --ouroboros artifacts.")
    parser.add_argument("--stats", action="store_true", help="Print diagnostics/report JSON to stderr.")
    parser.add_argument("--validate", action="store_true", help="Check every node against the Plan42 vocabulary; print a JSON report; rc 0 valid, 4 invalid. No code is generated.")
    args = parser.parse_args(argv)

    if args.list_targets:
        for target in sorted(KNOWN_TARGETS):
            normal = normalise_target(target)
            if normal in {"python3", "bash", "classicrexx", "oorexx", "c"}:
                marker = "ready"
            elif normal == "rust":
                marker = "scaffold"
            else:
                marker = "registered"
            print(f"{target}\t{marker}")
        return 0

    if args.ouroboros:
        try:
            report = run_ouroboros(Path(args.ouroboros), py2plan42=Path(args.py2plan42), workdir=Path(args.workdir), include_runtime=args.runtime)
        except Exception as exc:
            print(f"plan42c ouroboros failed: {exc}", file=sys.stderr)
            return 2
        text = json.dumps(report, indent=2, ensure_ascii=False) + "\n"
        if args.output:
            write_text(Path(args.output), text)
        else:
            sys.stdout.write(text)
        return 0 if report.get("status") == "pass" else 1

    if not args.input:
        parser.error("input Plan42 JSON file is required unless --ouroboros or --list-targets is used")

    if args.validate:
        try:
            spec = read_json(Path(args.input))
            if spec.get("spec") == "1.3-candidate":
                import plan42_extended as extended
                unit = extended.validate(spec)
                report = {"schema": "plan42.oorexx.validate/1", "valid": True,
                          "segments": len(unit["segments"]), "source_specific": True}
            else:
                Plan42Program(spec)
                report = validate_vocabulary(spec)
        except Exception as exc:
            report = {"schema": "plan42.validate/1", "valid": False, "error": str(exc), "unknown_ops": []}
        text = json.dumps(report, indent=2, ensure_ascii=False) + "\n"
        if args.output:
            write_text(Path(args.output), text)
        else:
            sys.stdout.write(text)
        return 0 if report.get("valid") else 4

    return compile_plan42(
        Path(args.input),
        Path(args.output) if args.output else None,
        target=args.target,
        include_runtime=args.runtime,
        diagnostics_path=Path(args.diagnostics) if args.diagnostics else None,
        compatibility_path=Path(args.compatibility) if args.compatibility else None,
        fail_on_incompatible=args.fail_on_incompatible,
    )


if __name__ == "__main__":
    raise SystemExit(main())
