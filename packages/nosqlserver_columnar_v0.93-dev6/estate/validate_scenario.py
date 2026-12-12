#!/usr/bin/env python3
"""Validate documented Grid JOB tokens, grants and residency audit before launch.

This structural check never substitutes for actual Grid execution.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

KNOWN_LABELS = {"UK-RESIDENT", "ANY"}
IDENT = re.compile(r"^[A-Za-z][A-Za-z0-9_]*$")
IMPORT = re.compile(r'^\s*::requires\s+["\x27]([^"\x27]+)["\x27]', re.I | re.M)


def validate_scenario(path: Path) -> tuple[int, int]:
    path = path.resolve()
    root = path.parent
    jobs = 0
    kills = 0
    lines = path.read_text(encoding="utf-8").splitlines()
    for n, text in enumerate(lines, 1):
        line = text.strip()
        if not line or line.startswith("#"):
            continue
        words = line.split()
        if words[0] == "JOB":
            jobs += 1
            if len(words) < 9:
                raise ValueError(f"line {n}: JOB requires id location classfile class datafile label parts rows")
            _, job, location, classfile, classname, datafile, label, parts, rows, *flags = words
            if not IDENT.fullmatch(job) or not IDENT.fullmatch(classname):
                raise ValueError(f"line {n}: invalid JOB id or class identifier")
            if label not in KNOWN_LABELS:
                raise ValueError(f"line {n}: bad label {label!r}; fields may be shifted")
            if not re.fullmatch(r"[1-9][0-9]*", parts) or not re.fullmatch(r"[1-9][0-9]*", rows):
                raise ValueError(f"line {n}: parts and rows must be positive integers")
            cls = root / classfile
            if cls.name != classfile or not cls.is_file():
                raise ValueError(f"line {n}: missing sibling classfile {classfile}")
            body = cls.read_text(encoding="utf-8")
            if not re.search(r"^\s*::class\s+" + re.escape(classname) + r"(?:\s|$)", body, re.I | re.M):
                raise ValueError(f"line {n}: class {classname} not declared in {classfile}")
            if datafile != "-":
                data = root / datafile
                if data.name != datafile or not data.is_file() or not data.read_bytes().strip():
                    raise ValueError(f"line {n}: missing or empty JOB datafile {datafile}")
            grants = set()
            for flag in flags:
                if flag.startswith("grant="):
                    if grants:
                        raise ValueError(f"line {n}: duplicate grant flag")
                    grants = {x for x in flag[6:].split(",") if x}
                elif flag == "noref" or flag.startswith("client="):
                    continue
                else:
                    raise ValueError(f"line {n}: unrecognized JOB flag {flag}")
            imports = {Path(x).name for x in IMPORT.findall(body)}
            if not imports.issubset(grants):
                raise ValueError(f"line {n}: missing explicit MI grant {sorted(imports - grants)}")
        elif words[0] == "AT" and "KILL" in words:
            kills += 1
    if jobs != 1 or kills == 0:
        raise ValueError(f"expected one JOB and an induced KILL; got {jobs} jobs, {kills} kills")
    if "EXPECT AUDIT UK-RESIDENT items on non-UK MIs: 0" not in lines:
        raise ValueError("missing UK-RESIDENT cross-zone audit")
    if "EXPECT-NOT FAIL" not in lines:
        raise ValueError("missing no-failure assertion")
    return jobs, kills


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print("usage: validate_scenario.py SCENARIO", file=sys.stderr)
        return 2
    try:
        jobs, kills = validate_scenario(Path(argv[1]))
    except (ValueError, OSError) as exc:
        print(f"FAIL Grid scenario preflight: {exc}", file=sys.stderr)
        return 1
    print(f"PASS Grid scenario preflight: {jobs} JOB, {kills} induced MI KILL, UK residency audit")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
