#!/usr/bin/env python3
"""Recover embedded Plan42 specs from generated C source.

This is intentionally not a C parser.  The safe C backend embeds the canonical
Plan42 document in a gzip+base64 comment block.  This tool extracts that block so
Plan42 -> C -> Plan42 can be an exact reversible step while a real C decomposer
can be built later.
"""
from __future__ import annotations
import argparse, base64, gzip, json, re, sys
from pathlib import Path

BEGIN = "PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN"
END = "PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END"

def recover(text: str) -> dict:
    start = text.find(BEGIN)
    if start < 0:
        raise ValueError("no embedded Plan42 begin marker found")
    start += len(BEGIN)
    end = text.find(END, start)
    if end < 0:
        raise ValueError("no embedded Plan42 end marker found")
    body = text[start:end]
    # Accept payload inside C block comments, // comments, # comments, or bare lines.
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

def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="Recover embedded Plan42 JSON from generated C source")
    ap.add_argument("source")
    ap.add_argument("-o", "--output")
    ns = ap.parse_args(argv)
    data = recover(Path(ns.source).read_text(encoding="utf-8", errors="replace"))
    out = json.dumps(data, indent=2, sort_keys=True, ensure_ascii=False) + "\n"
    if ns.output:
        Path(ns.output).write_text(out, encoding="utf-8")
    else:
        sys.stdout.write(out)
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
