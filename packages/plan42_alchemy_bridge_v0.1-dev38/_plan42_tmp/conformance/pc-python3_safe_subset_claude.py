#!/usr/bin/env python3
"""
Generated from Plan42 module: SafeCSubsetDemo
Plan42 safe C11 backend smoke sample.

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/6VVTY/aMBD9K5HPaFW6Pa3UQ0V76KFSJXpbITQ4k8TCX7Ud1FWU/96ZQCAs2TR0
# DxDseZ733syYNCLHKIPySTkrnsRPDfbTxyxCgdlqucx2IPdo8ywat0faNl7jg1gI4/JaIx1YE3K1
# rncR01c0jkLWUUrx9NwIC4Yh3399+7GmgPO0kM7GRIv04jmmVbc6gK5p2RwxWiUMoN9CPQvQvgLa
# 2GHiRwnGgNi07aIRO5e/dOT4xwfOCKGM/DyKOYvqHidNBwgXrpiCoEzHSOGCgU4uknNIDKhQa5c1
# nKAVPdDVyddJsIITgXS1TT1DjlJDwAuLsjNsX4E+TNtTA29q1BhnmzSmPjdqtiOIUZV26EFjkQYi
# rtC3Qvo0eU6BoMoqzazDsm3bzUIUwZnZlbuY3gawJfchJvSzGWnfzQQ/tovOLXfhqmHnH/01SMrS
# AfZCi3ykgsRj3h7RUwB//7t+jD8LFLvLFKii03gzS0w8V8fkRNFvGir6vp0r8q3sHVeerzt9JN3z
# QTsRZCXOFWeho7dkTl20K5XMfMCI4YD5mOA3GjVv1MuEd476IxcXdcTtOwwVoPS4m+EI/BeBspnb
# T9VJOq1RHl8tcxu90lDnXKkvQVYElqnr+KuZnP777r1Z8WrSIZh4fRvv8UvzLSvMs5PEEeMeEmXg
# F+kZ806uHAuodZoks7XWvNHnv6dGHU+X7nTKgLL9qUBsynISDwHMls8PXqZ9oi7IdT3ubzhb9CgJ
# sXxYivYvcJZDHWUIAAA=
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


ITEMS = ['alpha', 'beta', 'gamma']
def main(name: str):
    print('hello {name}'.format(name=name))
    count: int = 0
    for i in range(0, 3, 1):
        print('i={i}'.format(i=i))
        count = (count + 1)
    for item in ['a', 'b', 'c']:
        if (item == 'b'):
            continue
        print('item={item}'.format(item=item))
    if (count >= 3):
        print('logic preserved')
    else:
        print('logic failed')
    if (name in ['Claude', 'Architect']):
        print('in ok')
    _p42_match_value = name
    if _p42_match_value == 'Claude':
        print('matched Claude')
    else:
        print('matched default')


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_parser.add_argument('--name', dest='name', required=False, default='')
    _p42_args = _p42_parser.parse_args()
    _p42_name = _p42_args.name
    main(_p42_name)
