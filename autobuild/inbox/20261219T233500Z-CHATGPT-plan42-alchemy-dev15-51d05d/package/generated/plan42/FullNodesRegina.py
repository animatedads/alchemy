#!/usr/bin/env python3
"""
Generated from Plan42 module: FullNodesRegina

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/6VWwY4aMQz9FZQzqkrb00p73K564YDa0wohz8Qw6WaSaZKhIDT/3jgkMLAzbNge
# 0ODE9rOfHScHVmveSmQP7Hsr5VxztAvcCAVsyhRJ7OHlwBTUpPK8eHr6+WP+7Pd04+VSK+u84PYN
# bVtnvLAF2XrpcFSRwqEBOaLEKpRSs66bHlih+T6A4a4xZC9x7egbwXcJdQuGdfF/3ZJrIzaVG4cU
# yp0hv3TJ1qBrjWLdcpoguG4Lz0Xa160TisQGDNQr8mYJZRd9dnGHOPKL3s/R5aqHe5FZhFEJgWMp
# weBIpHnpzAJ5I5xdF6xPnS9eCa7PXjLOKdzkhp+UJn36wCfmPbFNe8VNyiAHXOqNKCeNQYtmi5xd
# +/WV8FHxfk5gNnawBiGyZcoFZOinWPlTRyQA/HNnt30L7YbS4uo/Mi2MfkU1lGaQxZrdPEA5QOLx
# RkGTw8idGGwnOI4CHV13A9Guja4zifuczNfarAyoDbWSddhk2s+6YyxZyl+7aciFUrtg8vQnEePb
# whsMNVjixmE9RE9O51xWpDhTGAv8obr6eB7fP6tvwh6onlDjoFLYHp8vjK6Pwv9KtuwXEqGs2Ilr
# wqS80vQdHYtclBlz8Vqr0ZYOum7prP/VxpeLgWwqCJPoTKdQHHe5fAY/lFLxu0cfHyr50e/AzEvA
# qYVKLSWWTui7CSZyA42Z0UMvOBYHU3YnqUkB51nrdRWYPWlXqO5wol/Z0EUApraXZ+6eOVmDK6vh
# m6ABR7H6xcWv+cfvHI5raKW7iaD8E4oW7vF7DCq+ZiiLEOLIA6UGod59nkTdMIT7L5Sw/uaRstWC
# BwjbYOnl2acZ6/4BZN47mhcKAAA=
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END

from __future__ import annotations
from pathlib import Path
from typing import Any

GREETING = 'hello'
def double(x: int):
    return (x * 2)

def main(name: str):
    n: int = 21
    print(str(GREETING) + str(str(' ') + str(name)))
    if (double(n) == 42):
        print('logic preserved')
    else:
        print('logic broken')
    for i in range(0, 3, 1):
        print(str('i=') + str(str(i)))
    for item in ['a', 'b', 'c']:
        if (item == 'b'):
            continue
        print(str('item=') + str(item))
    d: dict = {'word': 'alpha', 'pos': 'noun'}
    print(d['word'])
    print(('in ok' if ('a' in ['a', 'b']) else 'in bad'))
    _p42_match_value = 'RUN'
    if _p42_match_value == 'RUN':
        print('matched')
    else:
        print('default')
    return


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_parser.add_argument('--name', dest='name', required=False, default='')
    _p42_args = _p42_parser.parse_args()
    _p42_name = _p42_args.name
    main(_p42_name)
