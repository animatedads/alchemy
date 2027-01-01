#!/usr/bin/env python3
"""
Generated from Plan42 module: HelloMathRegina
Small Plan42 program used to smoke-test the Classic Rexx / Regina backend.

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/5VTwU7DMAz9lSjnMWDiNIkTQsABhIAbmpCbeG20NAlJOm2a+u843TIKrAMOU5b4
# vWf72d1wiUF45aKyhk/5cw1as0cN5mLCnLelh5o1ASWLloXaLvAkYogsVsiuNISgBHvC1Yqd0lEq
# A6wAsUAjx3zEaysbjaR6i1rbe4jVFkMhYykvn75uuIE6QW6erq9f7h5uKGYd3YU1IdJlCbpJ8SpJ
# 8Ha04YWV646JK+f5dMM1zmM6d0qrLLEET4Tt/7rR9OxVWXXQ7k2riB70Z5JJm+EeY+MNb2ejrCpt
# U1AvOW6bqEy6OiCHUieUd/alvB3RZI5EocEnTly7FFGm1+BgTedtUs29gi+P2rbteUiMsy6YK0tH
# nzf79F5A3HtHvbomdkyKyL7l38sxh/Vop5L7O9P2ZuYE+P77bC664aAO+GX2A31qW9JiFp721fzo
# I5el5mkWFSH+rOg8BvRLlD9FD67m3p8BVXqoL/szSQ//mQmFlRku+5Wnj62gn0jbuUXNrX9DEFUH
# 8zlpb9drUObYpnewWSIEh4JA5+Mz3n4Ah3Kl+ksEAAA=
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


GREETING = 'hello'
def double(x):
    return (x * 2)

def main(name):
    n: int = 21
    print(str(GREETING) + str(' ') + str(name))
    if (double(n) == 42):
        print('logic preserved')
    else:
        print('logic broken')
    for item in ['a', 'b', 'c']:
        print(str('item=') + str(item))


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_parser.add_argument('--name', dest='name', required=False, default='')
    _p42_args = _p42_parser.parse_args()
    _p42_name = _p42_args.name
    main(_p42_name)
