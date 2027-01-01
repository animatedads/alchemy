#!/usr/bin/env python3
"""
Generated from Plan42 module: v16_python
Plan42 1.6, python3 only: decorators on routines and methods (a static method takes no self), async and AWAIT, YIELD and YIELD_FROM, FORMAT_VALUE, WALRUS, IMPORT_FROM with an alias

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/91XXWvbMBT9K0JPG5jQNF3L8jDIWAuFlpasXRklGMWWHa2yZGQ5HwT/90my5diO
# P7L2bS+tLd2rc+7Vvec6e+jjxBMkloQzOIWPFLGLczAeXTog3skVZxPAGd1NgY89LpDkIlELQPBU
# EoYTgJgPIqwM/QR8QiCRSBKvWAESvSkTxkGCafDZASjZMc+4zF5mt08O+H17fffDLJgn92b+cO+A
# m4f5/ezJ/TW7e752wMvsbv780wG3948P8ydjAjZErpQbQJSgBDow4n5KseK/Hl+6OW+1yrgKDk5f
# 95DiNaZwelaxDFLmSc6pdmcoKgzVaVP4hnFcrKq3jUBxArOFA3msXkkUcyHdQPAIZs7+cKAJjnBY
# szMmS+7vzOnlA97GAk4VnAgLXPtQgG7tMWskDtgeolRtFMnXQbCBzWJPYJmK3PZwj63AATsN2eRI
# bxd+hDEsrKs1c2CMBIo0gIpooXNhI29zM4jHjAtTuSEe7kNQ1Be1dFssigNZwdy24SHf1/GRcGVM
# zRolEguk414jmirXcTaU0IJlNS/eCVkpOqheJDmvJCGhvhOpbgorblD30mh9IFXGta7FVcmc6xJG
# pOva/RytxkMfqo88LYMlhaM0RikdTuP5cBpjwWMs5K6Sydx5IIR2+s0iXzdr3KMqz+r9Oy+Lg+HN
# YPvAXO4KMgeqkdK9HqY6ywfjCmZOo18ymg3Udgs7gqlfvhkPDWg0q/NWzqx9wIUrEAt1CJJ3O0wy
# x6BqEppzwSjk0nJSyaJI4GqtWvrtRyo1VeaNMKqyYf8rx6h2pRXUPBPlTrugUZLIOpCV9EbSilM8
# njLZ18kfEZ/3d01AkSntfPpUStDn6ZLiE6Sns8DKpumgM+4eDgV4qa0bRCT8F/YiZT3UB5q8S7s7
# 6WqNtuzUYpzmY7vRaa6rH3IVXf6pzTCvdaJIKcgylfiEs0ttyw8eCOUiO5aaGqOKpNTKLJeikwja
# tupp5QGWV90Jz5up1tiHhm6KdXjaBwnD25z5f+PfIZGk9lWUYOYf3X/Ye/sfpNiqoC2l3fy27TxW
# N3t21Pu1gBrf1j1F3UlE/R+eP5PR+GL85WtlEkZIurY7kxh7PbNrdB7omoZLbeNxttbBqP2Bkbci
# 8H143y4NnDcc1tX7AM4mevrWffU3AY5iiqS2eN2jbAFe90vz18sWbfdwpNTFpb61Xaf10x9lXJV2
# ZYI2B1QHa7T0DuVAsfkR1ETcICrSpLQK5fD4nZSJIAGsCTDpn1ULm2eoflXD7C88xkqpcg8AAA==
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


from functools import wraps as keep
import asyncio
def twice(fn):
    @keep(fn)
    def inner(x):
        return fn(fn(x))
    return inner

@twice
def inc(x):
    return (x + 1)

class Box(object):
    def __init__(self, v):
        self.v = v

    @property
    def value(self):
        return (self.v * 2)

    @staticmethod
    def make(v):
        return Box(v)


def count(n):
    for i in range(0, 3):
        yield i
    got = (yield 'more')
    yield from [got, n]

async def double(x):
    return (x * 2)

async def run():
    return (await double(21))

def main():
    print(inc(1))
    print(inc.__name__)
    print(Box.make(4).value)
    g = count(7)
    print([next(g), next(g), next(g), next(g), g.send('in'), next(g)])
    print(asyncio.run(run()))
    print('[{a}] [{b}] [{c}]'.format(a=format(3.14159, '.2f'), b=format(repr('hi'), '>6'), c=format(7, '03d')))
    if ((k := len('abcd')) > 3):
        print(k)


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
