#!/usr/bin/env python3
"""
Generated from Plan42 module: RegressionCallInIf
Regression: call expression inside if condition must not emit # expr:CALL.

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/5VRy2rDMBD8FaFendCWnnwrOQVy6rWYotjrZEFaqXqEBON/70p1Eoe2hJ6k3R3N
# zI4G2UFoPbqIlmQt32DnIQQuatEqrQUc3dQQSAE7ENiL1lKH+YUwKURBNgowGMVDgder181mKStp
# bJc03LCumHNN656nZFla1u+D3NruVC7WMdhDTJ4YcFA68etBauhjPkmZzHbkWUEelJfjdDdJc9vj
# bl+gpacxglf6SvU8jmNTnXk6m7ZsbyLwNkWkXDrllfmIJ5ftDSxXS6SYlcoke+ZmM1Yz5zmRuVXl
# d9+7TVp047mZipxwdj1JXyydl4LP+zu98FKVBB2g6OUP+BtcFBdIC+xr0SvUFym24FK8WsP8RXEP
# 9F9Wp0L4yTqL3Siku6HTb6GTLDzBQcvjp+WjHL8A+TAnAcACAAA=
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


def double(x: int):
    return (x * 2)

def main(n: int):
    if (double(n) == 42):
        print('call-in-if: pass')
    else:
        print('call-in-if: fail')


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_parser.add_argument('--n', dest='n', type=int, required=False, default=0)
    _p42_args = _p42_parser.parse_args()
    _p42_n = _p42_args.n
    main(_p42_n)
