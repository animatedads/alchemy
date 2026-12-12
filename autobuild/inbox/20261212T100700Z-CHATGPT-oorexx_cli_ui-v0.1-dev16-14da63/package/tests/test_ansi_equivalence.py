"""Compare actual PTY ANSI cells, caret and command trace with the same Headless fixture."""
import errno
import os
import pty
import re
import subprocess
import sys
import unicodedata as ud
from pathlib import Path

fixture = Path(__file__).with_suffix(".rex")
def put(row, start, value):
    col = start
    base = None
    for char in value:
        if ud.category(char) in ("Mn", "Me"):
            assert base is not None, char
            row[base] += char
            continue
        width = 2 if ud.east_asian_width(char) in ("W", "F") else 1
        assert 0 <= col and col + width <= len(row), (col, char)
        base = col
        row[col] = char
        if width == 2:
            row[col+1] = ""
        col += width
    return col

for scenario, rows, cols in ((scenario, rows, cols) for scenario in ("plain", "unicode")
                             for rows, cols in ((24, 80), (16, 48), (3, 10))):
    args = [sys.argv[1], str(fixture)]
    headless = subprocess.check_output(args + [f"headless {rows} {cols} {scenario}"], text=True)
    expected = [[" "] * cols for _ in range(rows)]
    head_cursor = None
    traces = []
    for line in headless.splitlines():
        if line.startswith("CELL|"):
            _, row, value = line.split("|", 2)
            put(expected[int(row)-1], 0, value)
        elif line.startswith("CURSOR|"):
            head_cursor = tuple(map(int, line.split("|")[1:]))
        elif line.startswith("TRACE|"):
            traces.append(line)
    master, slave = pty.openpty()
    proc = subprocess.Popen(args + [f"ansi {rows} {cols} {scenario}"], stdin=subprocess.PIPE,
                            stdout=slave, stderr=subprocess.PIPE)
    os.close(slave)
    proc.stdin.write(b"\x1b[B\r" + ("é" if scenario == "unicode" else "A").encode("utf-8") + b"q")
    proc.stdin.close()
    data = bytearray()
    while True:
        try:
            part = os.read(master, 8192)
        except OSError as error:
            if error.errno != errno.EIO:
                raise
            break
        if not part:
            break
        data += part
    os.close(master)
    assert proc.wait(timeout=10) == 0, proc.stderr.read().decode()
    raw = data.decode("utf-8")
    assert all(code not in raw for code in ("\x1b[?1049h", "\x1b[?1000h", "\x1b[?2004h"))
    frame, tail = raw.rsplit("\x1b[0m", 1)
    assert [x for x in tail.splitlines() if x.startswith("TRACE|")] == traces
    assert traces == ["TRACE|NEXT:PR-2", "TRACE|OPEN:PR-2", "TRACE|APPROVE:PR-2", "TRACE|RETURN:PR-2"]
    assert "PASS frame" in tail
    cells = [[" "] * cols for _ in range(rows)]
    r = c = 1
    cursor = None
    for token in re.findall(r"\x1b\[[0-?]*[ -/]*[@-~]|[^\x1b]+", frame):
        if token.startswith("\x1b["):
            if token.endswith("H"):
                pos = token[2:-1]
                r, c = map(int, pos.split(";")) if pos else (1, 1)
                assert 1 <= r <= rows and 1 <= c <= cols, (rows, cols, token)
            elif token == "\x1b[?25h":
                cursor = (r, c)
            elif token == "\x1b[2J" or token.endswith("m"):
                pass
            else:
                raise AssertionError(token)
        else:
            assert 1 <= r <= rows
            c = put(cells[r-1], c-1, token)+1
    actual = ["".join(row) for row in cells]
    expected = ["".join(row) for row in expected]
    assert actual == expected, (rows, cols, actual, expected)
    assert cursor == head_cursor, (cursor, head_cursor)
    status = "Returned PR-2"
    if len(status) > cols:
        status = status[:cols-1] + ">"
    assert actual[-2] == status.ljust(cols)
    print(f"PASS ANSI PTY / Headless cells, cursor, stable command trace {cols}x{rows} {scenario}")
