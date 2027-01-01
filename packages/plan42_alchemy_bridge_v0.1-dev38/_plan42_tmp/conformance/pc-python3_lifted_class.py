#!/usr/bin/env python3
"""
Generated from Plan42 module: PyCounter
Lifted-class conformance fixture (dev9, Claude (Opus 5.5)): attributes, constructor, defaults, dict assignment.

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/81Y23KjOBD9FZVeJqliPWAb37byNK9btfM+lSJCCJuNLLG6JHG5/O/bQmCwYxJf
# Zqb2DYS6+5zT3bRgi6kUL0zpQopEG2I0XmxxsS55knJJn+E2DLA2ylJjFeGJkBmDxWgaYCu0LUup
# DMsS9lYqpp0Xb9F95tyyNRPGP3olShRiCTc/HncBBndUFaUBU7zAfxU5mPxBOdEaAbRcqjURlKG8
# eAMADN1l7GUeoG+c2Azu/i6tRvEgvr9fIGKMKlJrmA6cqQctVYAylhPLDSxnBTUIXBdL4QANcIDX
# MrOcQejvm2/SCsMULNYsf2xx69ThDXBqdSGAaVJaVUrtDc1KCuQxP9VOnpAXFtggIxFB3zkR46Hf
# VcVlYJX5IKnMNtWFkxE8cpIy7mCQtQugGc8HzZosYcVTgLuyip1AqohXcAsJ5YnMc80MXswCzESW
# dJeGE7/GgYaQeDEO8P4S0mGIWrpt2yb4Pm76Tw1lD6KRBoPdC+G23b4L9lwg+8occaFOo1/AJW65
# xKe47OOex8VD332YdZ9G9JQkhShMkvTl3e9zic85WdbFVMNqbBswfq9ThCiyTprydUQ8JLioNvIC
# Ko247NSQw92utnIRGoZNCr3xY6O0c5MxKhWBLqkRKQZd5npYWM7BAjJDXN9BMICBGqR3znOAKscB
# qvw+hPdOu0+SOL4oiaOdK6Sj7thiznJzupQyp5oqliv3PN04QL+i7kZHkGct5NntdXcRwW6nvdvu
# s3lda8WHFOctxXm3RdqY5/VJatflNT3i7M7oD5Cktzmik80BFrd0hMNVd0O6eYiu7YF+tacf9cBh
# qRyMCJAYwrfV0qcKfnBF1GfTW1qUaHdtZPWeVK2PG2puPD9UIRq2MkTD9w3yf2J/XvXrlXy9pvqd
# 3enqb0v5lip2/qsqvrJ+P8xcVIlTM2nPWF5IdxzyXOA81sDzdzX0flLPbPMqlTtDbXeOoi4yC0fU
# ulceP2cSXsZkeLoV4W3vj3E9JbYqgIqTwJN9p4Fgr51BRZtlYMtBB3zV+2R0xGLSycekM6KqcPu2
# +ilM2om0d/j+NV4Nwoqq6HKua7vpyMrNNfxd1g74Tzv8p6cg9nGOd78f/HHyOseLaPaxvs2L4jyI
# 0prSmutAHvdJZ2RF8wOQp4Xd7tqaz35GzUfhIaJh2OncsFvzWbfme9F9TmHaYfDjy/OXx0uPlqdY
# jI9YRB0W0cHhEsw4o/WHs+ME78MPJt3zPu2FyNjbwYGzj19Xg9vD3Vxz0yNtuu/m4ScjOLeiAo+e
# 1qQQfUNYATxwMGg/WN3u/XnaP+3O3oMBRfRGULzICdcsuHQGu0B358zf8DJlorhSRkurKPO+mj8+
# /vRS/9pBrysGP1hANV2knP2JPAzkfgYhoMRTQp/rTYr9awvFXBXkBWe1VPCTxOivuZIwE0T2tdwk
# 1M+HQbmpPkPF0pKl2+ldj9oqgHGvNgk8VhleACSQT6/IMJ7A5jwi4ZRNGGXjeDTOw5CNaUrHk2hE
# o3lOCWERpTROJ1nKZnQ4Ymk6GWbTOE7JaEhmqZNUlwwSg6NBiHf/AVUMQEz0EgAA
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


class Counter(object):
    'Python class `Counter` converted to a Plan42 class.'
    def __init__(self, label, start = 0):
        'Python method `__init__` converted to a Plan42 method.'
        self.label = label
        self.count = start

    def bump(self, by = 1):
        'Python method `bump` converted to a Plan42 method.'
        self.count = (self.count + by)
        return self.count

    def show(self):
        'Python method `show` converted to a Plan42 method.'
        return str(str(self.label) + str('=')) + str(str(self.count))


def main():
    'Python function `main` converted to a Plan42 routine.'
    c = Counter('hits')
    c.bump()
    c.bump(5)
    print(c.show())
    d = {}
    d['k'] = 7
    print(d['k'])


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
