#!/usr/bin/env python3
"""
Generated from Plan42 module: v16_blocks_loops
Plan42 1.6: a BREAK and a CONTINUE that go to a loop outside a BLOCK pass through it

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/8VVUU/CMBD+K02fiQGCPPCmhgeDEWP0yRhyrGVr6Hqzu6GG7L97nQMBmaJGfdrt
# +t31u9537VIqnUfeZGTQyYG8suB6XdE56g8EiNPr4clIgFNsn40vb84vb4eCEiARoyBkr0XMBBaU
# G6VDwMX4bCQyyHOGeSziRBiSLZmiKqzm/ItOfzK1GM3zSQjNec0hU5CDu6WconquDAdpABMSWEZg
# xj9KRxa85t8F2IKXl69+a0j7Clb722XZ2sj13qjCInRkHOPL+1b4USGh1TMK33p/s9p7AV6Wta0f
# 2OtNnFAzhU65QpuZ3GJTOadew/xXNu41blxnzleZrYbF7xTf3eVQ2SwJEztGEfhY00Z31+3cIbDV
# /U0SoNQBLWAZhOp2667E94+0XlnNPKYfKbhOOUM/8eDioHrC5oB+2aqohK6F0vRT5g+hzIObFVSF
# 1FD303FrOFX3wYm6H53m3llfFf652g/hwrfXV2R/yJC0/3hI9pa3OSC0MyDNF8PeI7L0ec3H65of
# E8OvwXeU+kY4BbNmwi8NX+ZBrBl4SMNrch+geaYjXubXTJYvKvsnC+oGAAA=
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


class _P42Leave(BaseException):
    """LEAVE of a BLOCK from inside a loop: carries the block's name."""


def main():
    total = 0
    for i in range(0, 6):
        try:  # block s
            if (i == 1):
                continue
            if (i == 4):
                break
            if (i == 2):
                raise _P42Leave("s")
            total = (total + 10)
        except _P42Leave as _p42_leave:
            if _p42_leave.args[0] != "s":
                raise
        total = (total + 1)
    print(total)
    n = 0
    while (n < 5):
        n = (n + 1)
        for _p42_once in (0,):  # block t
            if ((n % 2) == 0):
                break
            total = (total + n)
    print(total)


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
