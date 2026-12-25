#!/usr/bin/env python3
"""Plan42 1.3 candidate ooRexx source profile, lift and native lowering."""
import argparse
import base64
import hashlib
import json
import re
import sys
from pathlib import Path

def mask_source(s):
    """Mask comments and quoted strings, retaining offsets and line endings."""
    out = list(s)
    i = 0
    while i < len(s):
        if s.startswith("/*", i):
            start, depth = i, 1
            i += 2
            while i < len(s) and depth:
                if s.startswith("/*", i):
                    depth += 1
                    i += 2
                elif s.startswith("*/", i):
                    depth -= 1
                    i += 2
                else:
                    i += 1
            for j in range(start, i):
                if s[j] not in "\r\n":
                    out[j] = " "
        elif s[i] in "'\"":
            start, q = i, s[i]
            i += 1
            while i < len(s):
                if s[i] == q:
                    if i + 1 < len(s) and s[i + 1] == q:
                        i += 2
                    else:
                        i += 1
                        break
                else:
                    i += 1
            for j in range(start, i):
                if s[j] not in "\r\n":
                    out[j] = "@"
        else:
            i += 1
    return "".join(out)


PROFILE = "plan42.oorexx/1"
OPS = {
    "|": (1, "or"), "&": (2, "and"),
    "=": (3, "eq"), "\\=": (3, "ne"), "==": (3, "strict_eq"),
    "\\==": (3, "strict_ne"), "<": (3, "lt"), ">": (3, "gt"),
    "<=": (3, "le"), ">=": (3, "ge"),
    "||": (4, "concat"), "+": (5, "add"), "-": (5, "sub"),
    "*": (6, "mul"), "/": (6, "div"), "%": (6, "integer_div"),
    "//": (6, "remainder"), "**": (7, "power")
}
TOK = re.compile(r"""\s*('(?:[^']|'')*'|"(?:[^"]|"")*"|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?|[A-Za-z_!?][A-Za-z_!?0-9.]*|\.[A-Za-z_!?][A-Za-z_!?0-9.]*|\\==|==|\\=|<=|>=|\|\||//|\*\*|[()+*/%~,=<>|&\\-])""")


def canonical(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=True).encode()


def sha(data):
    return hashlib.sha256(data).hexdigest()


def ref(name):
    if name.startswith("."):
        return {"op": "rexx_ref", "kind": "environment", "name": name.upper()}
    if name.endswith(".") and name.count(".") == 1:
        return {"op": "rexx_ref", "kind": "stem", "name": name.upper()}
    if "." in name:
        parts = name.upper().split(".")
        return {"op": "rexx_ref", "kind": "compound", "stem": parts[0] + ".",
                "tails": [{"kind": "literal", "value": p} if p.isdigit()
                          else {"kind": "symbol", "name": p} for p in parts[1:]]}
    return {"op": "rexx_ref", "kind": "symbol", "name": name.upper()}


class Expr:
    def __init__(self, text):
        self.ts = []
        pos = 0
        while pos < len(text):
            m = TOK.match(text, pos)
            if not m:
                if text[pos:].strip():
                    raise ValueError("unrecognised expression")
                break
            self.ts.append(m[1])
            pos = m.end()
        self.i = 0

    def peek(self):
        return self.ts[self.i] if self.i < len(self.ts) else None

    def take(self):
        t = self.peek()
        if t is None:
            raise ValueError("incomplete expression")
        self.i += 1
        return t

    def args(self):
        if self.take() != "(":
            raise ValueError("expected arguments")
        result = []
        if self.peek() == ")":
            self.take()
            return result
        while True:
            if self.peek() in (",", ")"):
                result.append({"op": "omitted_arg"})
            else:
                result.append(self.parse())
            if self.peek() != ",":
                break
            self.take()
        if self.take() != ")":
            raise ValueError("expected closing parenthesis")
        return result

    def parse(self, minimum=0):
        t = self.take()
        if t == "(":
            left = self.parse()
            if self.take() != ")":
                raise ValueError("unclosed expression")
        elif t in ("\\", "+", "-"):
            left = {"op": "rexx_unary", "operator": t, "expr": self.parse(8)}
        elif t[0] in "'\"":
            left = {"op": "literal", "value": t[1:-1].replace(t[0]*2, t[0])}
        elif t[0].isdigit():
            # Retain the spelling, including precision and exponent.
            left = {"op": "rexx_number", "text": t}
        elif re.fullmatch(r"[A-Za-z_!?][A-Za-z_!?0-9.]*|\.[A-Za-z_!?][A-Za-z_!?0-9.]*", t):
            left = ref(t)
        else:
            raise ValueError("unsupported expression atom")
        while self.peek() in ("(", "~"):
            if self.peek() == "~":
                self.take()
                name = self.take()
                if not re.fullmatch(r"[A-Za-z_!?][A-Za-z_!?0-9]*", name):
                    raise ValueError("dynamic message")
                args = self.args() if self.peek() == "(" else None
                left = {"op": "rexx_send", "receiver": left, "message": name.upper(),
                        "args": args}
            else:
                if left.get("kind") != "symbol":
                    raise ValueError("unsupported callable")
                left = {"op": "rexx_call", "name": left["name"], "args": self.args()}
        while self.peek() in OPS and OPS[self.peek()][0] >= minimum:
            token = self.take()
            prec, op = OPS[token]
            right = self.parse(prec if token == "**" else prec + 1)
            left = {"op": "rexx_binary", "operator": op, "left": left, "right": right}
        return left


def expr(s):
    p = Expr(s)
    n = p.parse()
    if p.peek() is not None:
        raise ValueError("implicit concatenation or unsupported expression")
    return n


def template(s):
    # A comma separates templates for successive argument values. Quoted
    # commas remain patterns. Scan strictly so no characters are skipped.
    token = re.compile(r"""\s*('(?:[^']|'')*'|"(?:[^"]|"")*"|\([^()]*\)|[+-]\d+|=\d+|,|\.|[A-Za-z_!?][\w!?]*)""")
    result = []
    pos = 0
    while pos < len(s):
        m = token.match(s, pos)
        if not m:
            if not s[pos:].strip():
                break
            raise ValueError("unsupported parse template")
        t = m[1]
        pos = m.end()
        if (re.fullmatch(r"[A-Za-z_!?][\w!?]*", t) and pos < len(s)
                and s[pos] == "."):
            raise ValueError("compound parse target requires source extension")
        if t == ",":
            result.append({"kind": "next_source"})
        elif t == ".":
            result.append({"kind": "discard"})
        elif t[0] in "'\"" and t[-1] == t[0]:
            result.append({"kind": "pattern", "text": t[1:-1].replace(t[0]*2, t[0])})
        elif re.fullmatch(r"[+=-]\d+", t):
            result.append({"kind": "position", "notation": t})
        elif re.fullmatch(r"\([A-Za-z_!?][\w!?]*\)", t):
            result.append({"kind": "variable_pattern", "name": t[1:-1].upper()})
        elif re.fullmatch(r"[A-Za-z_!?][\w!?]*", t):
            result.append({"kind": "target", "name": t.upper()})
        else:
            raise ValueError("unsupported parse template")
    return result


def controlled_loop(s):
    m = re.fullmatch(r"do\s+([A-Za-z_!?][\w!?.]*)\s*=\s*(.+)", s, re.I)
    if not m:
        return None
    rest = m[2]
    # Keywords inside quoted strings and parentheses are expressions.
    masked = mask_source(rest)
    depth = 0
    boundaries = []
    for hit in re.finditer(r"[()]|(?<!\S)(to|by|for|while|until)(?!\S)", masked, re.I):
        if hit[0] == "(":
            depth += 1
        elif hit[0] == ")":
            depth -= 1
            if depth < 0:
                raise ValueError("unbalanced loop expression")
        elif depth == 0:
            boundaries.append((hit.start(), hit.end(), hit[1].lower()))
    if depth:
        raise ValueError("unbalanced loop expression")
    initial = rest[:boundaries[0][0]] if boundaries else rest
    clauses = []
    seen = set()
    for i, (_, end, key) in enumerate(boundaries):
        if key in seen or (key in ("while", "until") and seen.intersection(("while", "until"))):
            raise ValueError("duplicate loop control")
        seen.add(key)
        stop = boundaries[i+1][0] if i+1 < len(boundaries) else len(rest)
        clauses.append({"kind": key, "expr": expr(rest[end:stop].strip())})
    return {"op": "rexx_loop", "mode": "controlled", "target": ref(m[1]),
            "initial": expr(initial.strip()), "clauses": clauses}


def clause(s):
    s = s.strip()
    if not s:
        return {"op": "noop"}
    m = re.fullmatch(r"::\s*([A-Za-z]+)(?:\s+(.*))?", s, re.S)
    if m:
        kind = m[1].lower()
        if kind not in ("class", "method", "routine", "requires", "attribute",
                        "constant", "options", "resource", "end", "annotation",
                        "extension"):
            raise ValueError("unknown directive")
        operands = re.findall(r"""'(?:[^']|'')*'|"(?:[^"]|"")*"|[^\s]+""", m[2] or "")
        return {"op": "rexx_directive", "kind": kind, "operands": operands}
    m = re.fullmatch(r"use\s+(strict\s+)?arg\s+(.+)", s, re.I)
    if m:
        args = []
        for item in m[2].split(","):
            item = item.strip()
            if not item or item == ".":
                args.append({"op": "omitted_arg"})
            elif re.fullmatch(r"[A-Za-z_!?][\w!?.]*", item):
                args.append(ref(item))
            else:
                raise ValueError("USE ARG default or complex target requires source extension")
        return {"op": "rexx_use_arg", "strict": bool(m[1]), "targets": args}
    m = re.fullmatch(r"arg(?:\s+(.*))?", s, re.I)
    if m:
        return {"op": "rexx_arg", "template": template(m[1] or "")}
    m = re.fullmatch(r"parse\s+(.+)", s, re.I | re.S)
    if m:
        rest = m[1]
        options = []
        while True:
            opt = re.match(r"(upper|lower|caseless)\s+", rest, re.I)
            if not opt:
                break
            options.append(opt[1].lower())
            rest = rest[opt.end():]
        src = re.fullmatch(r"(arg|pull|linein|source|version)(?:\s+(.*))?", rest, re.I | re.S)
        if src:
            return {"op": "rexx_parse", "source": src[1].lower(),
                    "options": options, "template": template(src[2] or "")}
        src = re.fullmatch(r"var\s+([A-Za-z_!?][\w!?.]*)(?:\s+(.*))?", rest, re.I | re.S)
        if src:
            return {"op": "rexx_parse", "source": "var", "value": ref(src[1]),
                    "options": options, "template": template(src[2] or "")}
        src = re.fullmatch(r"value\s+(.+?)\s+with(?:\s+(.*))?", rest, re.I | re.S)
        if src:
            return {"op": "rexx_parse", "source": "value", "value": expr(src[1]),
                    "options": options, "template": template(src[2] or "")}
        raise ValueError("unsupported parse source")
    m = re.fullmatch(r"if\s+(.+?)\s+then\s+do", s, re.I)
    if m:
        return {"op": "rexx_control", "kind": "if_then_do", "condition": expr(m[1])}
    m = re.fullmatch(r"(when|select)(?:\s+(.+?))?(?:\s+then)?", s, re.I)
    if m:
        kind = m[1].lower()
        return {"op": "rexx_control", "kind": kind,
                "condition": expr(m[2]) if m[2] else None}
    loop = controlled_loop(s)
    if loop is not None:
        return loop
    if s.lower() == "do forever":
        return {"op": "rexx_loop", "mode": "forever"}
    m = re.fullmatch(r"do\s+(.+)\s+over\s+(.+)", s, re.I)
    if m and re.fullmatch(r"[A-Za-z_!?][\w!?.]*", m[1]):
        return {"op": "rexx_loop", "mode": "over", "target": ref(m[1]),
                "collection": expr(m[2])}
    m = re.fullmatch(r"do\s+(while|until)\s+(.+)", s, re.I)
    if m:
        return {"op": "rexx_control", "kind": "do_" + m[1].lower(), "condition": expr(m[2])}
    if s.lower() in ("do", "end", "else do", "otherwise"):
        return {"op": "rexx_control", "kind": s.lower().replace(" ", "_"), "condition": None}
    m = re.fullmatch(r"(signal|call)\s+(on|off)\s+([A-Za-z]+)(?:\s+name\s+([A-Za-z_!?][\w!?]*))?", s, re.I)
    if m:
        return {"op": "rexx_handler", "transfer": m[1].lower(), "action": m[2].lower(),
                "condition": m[3].upper(), "label": (m[4] or "").upper()}
    m = re.fullmatch(r"call\s+([A-Za-z_!?][\w!?]*)(?:\s+(.+))?", s, re.I)
    if m:
        args = []
        if m[2]:
            parser = Expr(m[2])
            while True:
                if parser.peek() in (",", None):
                    args.append({"op": "omitted_arg"})
                else:
                    args.append(parser.parse())
                if parser.peek() != ",":
                    break
                parser.take()
            if parser.peek() is not None:
                raise ValueError("unsupported call arguments")
        return {"op": "rexx_invoke", "name": m[1].upper(), "args": args}
    m = re.fullmatch(r"([A-Za-z_!?][\w!?]*):", s)
    if m:
        return {"op": "rexx_label", "name": m[1].upper()}
    m = re.fullmatch(r"(expose|drop)\s+([A-Za-z_!?][\w!? .]*)", s, re.I)
    if m:
        names = m[2].split()
        return {"op": "rexx_scope", "action": m[1].lower(), "refs": [ref(n) for n in names]}
    m = re.fullmatch(r"(numeric\s+(digits|fuzz|form))\s+(.+)", s, re.I)
    if m:
        if m[2].lower() == "form" and m[3].lower() in ("scientific", "engineering"):
            value = {"op": "literal", "value": m[3].lower()}
        else:
            value = expr(m[3])
        return {"op": "rexx_numeric", "setting": m[2].lower(), "value": value}
    m = re.fullmatch(r"(return|exit|say|interpret|signal|leave|iterate)(?:\s+(.+))?", s, re.I)
    if m:
        kind = m[1].lower()
        if kind in ("signal", "leave", "iterate"):
            if m[2] and not re.fullmatch(r"[A-Za-z_!?][\w!?]*", m[2]):
                raise ValueError("dynamic transfer")
            return {"op": "rexx_transfer", "kind": kind, "label": (m[2] or "").upper()}
        return {"op": "rexx_" + kind, "value": expr(m[2]) if m[2] else None}
    m = re.fullmatch(r"([A-Za-z_!?][\w!?.]*)\s*=\s*(.+)", s, re.S)
    if m:
        return {"op": "rexx_assign", "target": ref(m[1]), "value": expr(m[2])}
    raise ValueError("clause has no structured representation")


def lift(data, filename):
    # One reversible byte per character makes source offsets unambiguous.
    s = data.decode("latin-1")
    masked = mask_source(s)
    physical_lines = r"[^\r\n]*(?:\r\n|\r|\n)|[^\r\n]+$"
    raw_lines = re.findall(physical_lines, s)
    masked_lines = re.findall(physical_lines, masked)
    segments, issues = [], []
    offset = 0
    continued = False
    for raw, visible in zip(raw_lines, masked_lines):
        # Continuations and mixed comments are kept as source-specific clauses.
        try:
            if continued:
                raise ValueError("continuation of an unstructured clause")
            if not visible.strip():
                n = {"op": "rexx_trivia"}
            elif ";" in visible or visible.rstrip().endswith(",") or "/*" in raw or "*/" in raw:
                raise ValueError("compound, continued or commented clause")
            else:
                n = clause(raw)
        except ValueError as exc:
            n = {"op": "language_extension", "profile": PROFILE, "reason": str(exc)}
            issues.append({"offset": offset, "reason": str(exc)})
        continued = visible.rstrip().endswith(",")
        segments.append({"offset": offset, "bytes": base64.b64encode(raw.encode("latin-1")).decode(),
                         "node": n, "node_sha256": sha(canonical(n))})
        offset += len(raw.encode("latin-1"))
    return {"spec": "1.3-candidate", "module": Path(filename).stem or "Module",
            "profiles": [PROFILE], "nodes": [{"op": "source_unit", "filename": filename,
            "sha256": sha(data), "segments": segments}],
            "conversion": {"source_bytes": len(data), "unresolved": issues}}


def validate(spec):
    if spec.get("spec") != "1.3-candidate" or PROFILE not in spec.get("profiles", []):
        raise ValueError("unsupported specification or profile")
    nodes = spec.get("nodes")
    if not isinstance(nodes, list) or len(nodes) != 1 or nodes[0].get("op") != "source_unit":
        raise ValueError("expected one source unit")
    unit = nodes[0]
    offset = 0
    parts = []
    for seg in unit["segments"]:
        raw = base64.b64decode(seg["bytes"], validate=True)
        if seg["offset"] != offset or not raw:
            raise ValueError("invalid source spans")
        offset += len(raw)
        parts.append(raw)
        if not isinstance(seg.get("node"), dict) or "op" not in seg["node"]:
            raise ValueError("invalid segment node")
    data = b"".join(parts)
    if sha(data) != unit["sha256"]:
        raise ValueError("source evidence checksum mismatch")
    # Reconstruct the original segmentation in full context. The stored node
    # hashes are evidence, never authority for deciding what the source meant.
    baseline = lift(data, unit["filename"])["nodes"][0]["segments"]
    if len(baseline) != len(unit["segments"]):
        raise ValueError("source segmentation changed")
    for seg, original in zip(unit["segments"], baseline):
        for field in ("offset", "bytes", "node_sha256"):
            if seg[field] != original[field]:
                raise ValueError("source evidence or baseline hash changed")
        if seg["node"] != original["node"]:
            if original["node"]["op"] in ("language_extension", "rexx_trivia"):
                raise ValueError("editing unstructured or trivia spans requires a source rebuild")
            rendered = render_clause(seg["node"])
            if "\n" in rendered or "\r" in rendered:
                raise ValueError("multiline edits require a source-unit rebuild")
            if clause(rendered) != seg["node"]:
                raise ValueError("edited node is not representable by the ooRexx printer")
    return unit



REVERSE = {name: token for token, (_, name) in OPS.items()}


def quote(s):
    return "'" + s.replace("'", "''") + "'"


def render_ref(n):
    if n["kind"] == "compound":
        return n["stem"] + ".".join(t["value"] if t["kind"] == "literal" else t["name"] for t in n["tails"])
    if n["kind"] in ("symbol", "environment", "stem"):
        return n["name"]
    raise ValueError("unsupported reference")


def render_expr(n):
    if n is None:
        raise ValueError("missing expression")
    op = n["op"]
    if op == "literal" and isinstance(n["value"], str):
        return quote(n["value"])
    if op == "rexx_number":
        if not re.fullmatch(r"\d+(?:\.\d+)?(?:[eE][+-]?\d+)?", n["text"]):
            raise ValueError("invalid numeric literal")
        return n["text"]
    if op == "rexx_ref":
        return render_ref(n)
    if op == "rexx_binary":
        return "(" + render_expr(n["left"]) + " " + REVERSE[n["operator"]] + " " + render_expr(n["right"]) + ")"
    if op == "rexx_unary":
        return "(" + n["operator"] + render_expr(n["expr"]) + ")"
    if op in ("rexx_call", "rexx_send"):
        if op == "rexx_call":
            head = n["name"]
        else:
            head = render_expr(n["receiver"]) + "~" + n["message"]
            if n["args"] is None:
                return head
        return head + "(" + ", ".join("" if a["op"] == "omitted_arg" else render_expr(a) for a in n["args"]) + ")"
    raise ValueError("unsupported expression " + op)


def render_template(items):
    result = []
    for item in items:
        k = item["kind"]
        if k == "next_source":
            result.append(",")
        elif k == "target":
            result.append(item["name"])
        elif k == "discard":
            result.append(".")
        elif k == "pattern":
            result.append(quote(item["text"]))
        elif k == "position":
            result.append(item["notation"])
        elif k == "variable_pattern":
            result.append("(" + item["name"] + ")")
        else:
            raise ValueError("unsupported template element")
    return " ".join(result)


def render_clause(n):
    op = n["op"]
    if op == "rexx_use_arg":
        args = ", ".join("." if t["op"] == "omitted_arg" else render_ref(t) for t in n["targets"])
        return "use " + ("strict " if n["strict"] else "") + "arg " + args
    if op == "rexx_arg":
        return "arg " + render_template(n["template"])
    if op == "rexx_loop":
        mode = n["mode"]
        if mode == "forever":
            return "do forever"
        if mode == "over":
            return "do " + render_ref(n["target"]) + " over " + render_expr(n["collection"])
        if mode == "controlled":
            return ("do " + render_ref(n["target"]) + " = " + render_expr(n["initial"])
                    + "".join(" " + c["kind"] + " " + render_expr(c["expr"]) for c in n["clauses"]))
        raise ValueError("unsupported loop mode")
    if op == "rexx_assign":
        return render_ref(n["target"]) + " = " + render_expr(n["value"])
    if op in ("rexx_return", "rexx_exit", "rexx_say", "rexx_interpret"):
        word = op[5:]
        return word + (" " + render_expr(n["value"]) if n.get("value") is not None else "")
    if op == "rexx_directive":
        return "::" + n["kind"] + (" " + " ".join(n["operands"]) if n.get("operands") else "")
    if op == "rexx_numeric":
        value = n["value"]
        v = value["value"] if n["setting"] == "form" and value["op"] == "literal" else render_expr(value)
        return "numeric " + n["setting"] + " " + v
    if op == "rexx_scope":
        return n["action"] + " " + " ".join(render_ref(r) for r in n["refs"])
    if op == "rexx_transfer":
        return n["kind"] + (" " + n["label"] if n.get("label") else "")
    if op == "rexx_parse":
        src = n["source"]
        if src == "var":
            src += " " + render_ref(n["value"])
        if src == "value":
            src += " " + render_expr(n["value"]) + " with"
        return "parse " + " ".join(n.get("options", []) + [src, render_template(n["template"])]).rstrip()
    if op == "rexx_control":
        kind = n["kind"]
        condition = n.get("condition")
        if kind == "if_then_do":
            return "if " + render_expr(condition) + " then do"
        if kind in ("do_while", "do_until"):
            return kind.replace("_", " ") + " " + render_expr(condition)
        if kind in ("when", "select"):
            return kind + (" " + render_expr(condition) + (" then" if kind == "when" else "") if condition else "")
        if kind in ("do", "end", "else_do", "otherwise") and condition is None:
            return kind.replace("_", " ")
        raise ValueError("unsupported control")
    if op == "rexx_handler":
        return " ".join([n["transfer"], n["action"], n["condition"]] +
                        (["name", n["label"]] if n["label"] else []))
    if op == "rexx_invoke":
        args = ", ".join("" if a["op"] == "omitted_arg" else render_expr(a) for a in n["args"])
        return "call " + n["name"] + (" " + args if args else "")
    if op == "rexx_label":
        return n["name"] + ":"
    if op == "noop":
        return "nop"
    raise ValueError("cannot render " + op)


def lower(spec):
    unit = validate(spec)
    out = []
    for seg in unit["segments"]:
        n = seg["node"]
        raw = base64.b64decode(seg["bytes"], validate=True)
        if sha(canonical(n)) == seg["node_sha256"]:
            out.append(raw)
        else:
            rendered = render_clause(n)
            # Restrict edited output to the reversible byte encoding.
            ending = (b"\r\n" if raw.endswith(b"\r\n") else b"\r" if raw.endswith(b"\r")
                      else b"\n" if raw.endswith(b"\n") else b"")
            out.append(rendered.encode("latin-1") + ending)
    return b"".join(out)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("command", choices=["lift", "lower", "validate"])
    p.add_argument("input", type=Path)
    p.add_argument("-o", "--output", type=Path)
    ns = p.parse_args()
    try:
        if ns.command == "lift":
            out = json.dumps(lift(ns.input.read_bytes(), ns.input.name), indent=2, sort_keys=True).encode() + b"\n"
        else:
            spec = json.loads(ns.input.read_text())
            if ns.command == "validate":
                validate(spec)
                print("valid", PROFILE)
                return 0
            out = lower(spec)
        if ns.output is None:
            p.error("--output is required for lift and lower")
        ns.output.write_bytes(out)
        return 0
    except (OSError, ValueError, KeyError, TypeError, UnicodeError) as exc:
        print("plan42_extended:", exc, file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
