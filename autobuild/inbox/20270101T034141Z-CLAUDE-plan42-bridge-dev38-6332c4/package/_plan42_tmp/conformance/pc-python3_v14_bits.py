#!/usr/bin/env python3
"""
Generated from Plan42 module: v14_bits
Plan42 1.4: bitwise operators (unbounded and fixed width), wrap, C truncating division and remainder, exact whole numbers

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/71XwY7iMAz9lSinXams2k4pQ6/7A3MfIRQaA5FC0klSYIX67+t0obAMTAuFORHq
# 2O/Zr07cHeVgcyMKJ7SiGX2TTCUxiX4lGZkJtxEWiC7AMKeNJT9KNdOl4sAJU5zMxRZXG8Hd8mdA
# NoYVAflNnClVzpxQC8LFWlgMXO82sGICfU1AYMtyRzZLLYGocjUDY2lAV5qXEpDEOkqmCO6fKY38
# aPa+ozPN/9QL2BaGZjsqYe78ry7QRQqHJCV6rJksMUgUV8E/E0aaIj6ajFgsv3IJq4OPLl1ROloF
# 98Fp851o2/5wTSyl3dHnWqxhD+YHT7uU7aSTHjUaRKMjVocCxT2g0pvftXg4vEEPKxYKOM3mTFpo
# lSfEwHVT0uz17pziMLxJKi/sGc3eHKIeHPAU6kahG5UkHifjdBSPh4dQjHc5UhqR/elIr5XoJe5N
# 8FipcvYwXlHagde11g2P6p2B/KfNlxgtfdd0eH3nTPG6eW6fn+HhhfVUvHvSGzwOr1N6g4fUcy61
# Nt8n37OF631a3DERvCTDdPQ6blIsuxyYvkcvYCq2gloVtvBDWG3mkEtmoH06iPzNtjcy63sebY6Z
# BbiTmE2QQ16XMNfM0Otz1SMnjbSqqtNqt7E5KdanwfQygk+ApMSC+xRkEtBc49RwktMtVek0cKRJ
# I7SCj/b99XsBeBlMb8svl3ChTJP9fzGv1/us/PfAISmDW4Xyr1fBDFv5mX/it9oCcjTjBwmt/gKU
# iCwjrQwAAA==
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


def _p42_wrap(value, width, signed=True):
    value = int(value) & ((1 << width) - 1)
    if signed and value >= (1 << (width - 1)):
        value -= (1 << width)
    return value


def _p42_shift(value, count, left):
    if count < 0:
        raise ValueError("Plan42 shift by a negative count")
    return value << count if left else value >> count


def _p42_trunc_div(a, b):
    if b == 0:
        raise ZeroDivisionError("Plan42 trunc_div by zero")
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b >= 0) else -q


def _p42_trunc_mod(a, b):
    return a - b * _p42_trunc_div(a, b)


def main():
    print((12 & 10))
    print((12 | 10))
    print((12 ^ 10))
    print((~5))
    print(_p42_shift(1, 40, True))
    print(_p42_shift(-17, 2, False))
    print((-6 & 255))
    print(_p42_wrap((~0), 8, False))
    print(_p42_wrap(_p42_shift(200, 1, True), 8, False))
    print(_p42_wrap(_p42_shift(100, 1, True), 8, True))
    print(_p42_wrap((4294967295 + 1), 32, False))
    print(_p42_wrap((0 - 1), 16, False))
    print(_p42_wrap(40000, 16, True))
    print(_p42_trunc_div(-7, 2))
    print(_p42_trunc_mod(-7, 2))
    print(_p42_trunc_div(7, -2))
    print(_p42_trunc_mod(7, -2))
    print((-7 // 2))
    print((-7 % 2))
    print((4294967295 + 1))
    print((123456789 * 1000))
    flags = 15
    flags = (flags | _p42_shift(1, 6, True))
    print(flags)
    if ((flags & 64) != 0):
        print('bit 6 set')
    else:
        print('bit 6 clear')


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
