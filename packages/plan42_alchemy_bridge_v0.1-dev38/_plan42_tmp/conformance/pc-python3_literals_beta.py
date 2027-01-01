#!/usr/bin/env python3
"""
Generated from Plan42 module: ConformanceLiterals
dev9 regression (Claude (Opus 5.5)): boolean literals (G4 crash in the in-process Python generator), line ends inside strings, embedded quotes, dict index, list membership, a call nested in a format argument.

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/61UTY8aMQz9K24uCxJFWqmrqkg97aGXSu0dUBUSw0w3k6SJBxah+e91wgDTMrPb
# RT3l69l+frF9EBqjCqWn0lkx49P2EwTcBIyRb2D0aGStEUbffB3hYfowHs9g5ZxBacGUhEGaCKMv
# H0AFGQsoLVCBvLz3wSl2At/3VLCjDVrGkgvjCdtZBLQ6Mi6W7D1SKO0mTgCrFWqNGn7VjpAvdKmI
# URqfk1kkqBIkxKL0E5CgpDFgMRKbcGgJaxcqSSDDpq7Q0lRMROV0bZBze3Q2P1uFX1vm/GwdKyBm
# 84NYOb3PG3z2QcwOwuCa0mpllewT2nnebGUQTbtXzipJ/BLKTTGMPsEDUh2saJaTE452pcITNria
# WBw+ehlklXixo2Uz6bBr7fZ4jqBRGRmSFe19eksfxKetNDUmShnV/tYQikKNTQrU+rfuv7pfs9pH
# /1cy95tzTVysRWIH7uksO+vka8o68g/oju4dXbr/VK7FzcEz91ei53vrqKvLlZJ/lELL6C1EcuM4
# iwubd7RzV5Te6DHKPSxE7ja9ECCthrvIvWjwrs91m5EeLI3Ur6+Xxt+op6RN6kVeP7JC3Sxy8/9r
# OscvWv3sqK97qyE77Unwpvo4zqSXqkM5Y1AdZ+yQzzTeLk7nQhpfSL5YIck0AgQbVJ3Edi4M5Ja2
# yCX746ZsuIhhOKO+0uVpG9NKl8N8mObJSZrdaW62I+80Cc/9cRzliSVW3kg6Qz4fqHnXx62NWEmW
# 4IWBmhktk0H0qBh0P70XzW+khtpTCgcAAA==
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


def twice(s):
    return str(s) + str(s)

def main(word):
    yes: bool = True
    no: bool = False
    if yes:
        print('true ok')
    if (not no):
        print('false ok')
    print('line one\nline two')
    print('say "quoted" and \'single\'')
    d: dict = {'k': 'v', 'n': '7'}
    print(d['k'])
    if (word in ['alpha', 'beta']):
        print('member')
    else:
        print('not member')
    print('twice={t}!'.format(t=twice(word)))


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_parser.add_argument('--word', dest='word', required=False, default='')
    _p42_args = _p42_parser.parse_args()
    _p42_word = _p42_args.word
    main(_p42_word)
