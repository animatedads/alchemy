"""csv_check: read a CSV, check it, report (dev9 acceptance fixture).

MIT licence.  Written by Claude (Opus 5.5), plan42-harvest chat, 18 Dec 2026,
after the free-coder chat's acceptance test (REQ-00012471), whose text this
chat could not read; same shape: a small checker with its own unittest suite,
module under test selected by CSV_CHECK_MODULE.
"""
import csv


class CheckError(Exception):
    pass


def read_rows(path, delimiter=","):
    rows = []
    with open(path, newline="") as fh:
        reader = csv.reader(fh, delimiter=delimiter)
        for row in reader:
            rows.append(row)
    return rows


def check(rows, required=None):
    if not rows:
        raise CheckError("empty file")
    header = rows[0]
    problems = []
    for i, row in enumerate(rows[1:], start=2):
        if len(row) != len(header):
            problems.append(f"line {i}: {len(row)} fields, header has {len(header)}")
    for name in required or []:
        if name not in header:
            problems.append(f"missing column {name}")
    return problems


def report(path, required=None):
    rows = read_rows(path)
    problems = check(rows, required)
    status = "OK" if not problems else "FAIL"
    lines = [f"{status} {path}: {len(rows) - 1} data rows"]
    for p in problems:
        lines.append("  " + p)
    return "\n".join(lines)
