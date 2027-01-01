#!/usr/bin/env python3
"""
Generated from Plan42 module: v15_python
Plan42 1.5, python3 only: SPREAD in arguments and displays, parameters that take the rest of the arguments, SLICE_STEP, RAISE_VALUE with a cause

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/7VWyW7bMBD9FYLHVCniLC3iW9D6EDSHIG5zKQJhLI1j1jQpkFQSIdC/l6SWSIoo
# G11OojjbmzczJF9pijpRLDNMCjqntxzE+SmZfbyISFaYjRRnRApezMny9m5x9ZUwQUA95jsURhMQ
# KUmZzjgU2uqDgh0aVJqYDRhiYIt2hUShNkSu/bo1jsjy5vrLIl5+X9xG5O7qermI769ufizIMzMb
# AiSBXCON6E6mOUeL7Wl2EVeY7K6QFjid/3ylK5kWfiFsdKtmrFRmdpFiwkE5F0/AcytqVdZM6Vbt
# CRQty6jjyG+D1uzRRTIWMpraceuJ49p0PPa91WtIU7ut2OOmq/rSD1w+RJSJjtyxNeZtLVWMkGw8
# CuUdOdT4kql9QBSaXAnqQjVq0gBvVJXMDROOKF/CeMtEqp1PD8W7shw4b17uaG8p9CoPPfoaRA1F
# A6r8ZwRkIkUCZoQwjdmgViGDJvKAE+m7W48F5SjeAIDPyEgX03QCvaePwwqD9KW4hpwbz6DDPq87
# ijM7G571uovosY8xIL1BO6fbZ0d7VDmxf24Q+1WouWwYqgz71Wi6Tk+MhQW202+t/w7ozHkcF52G
# RWdh0XlYdBEWfXIVqEW2VGW3/S1Tutd97/Lull1nCiGlrb8EuIvTVLKZj0bdbme5oaPxAoydnHS1
# /4rgftKDDCbY/2/JUfDM+fbU3Sar+rBtq4D1h6pytc3RUdfE3gyK1Qf7FosJL1uXwJ5Qs7IlIWWJ
# 65ggJ9VET3Cyr4S9esvVr/09yFmC9XkTLv7B9b4c75ORTA4GF2vjC+o/B2AcibVWchc2PXeW/xbN
# sR2lSUpn5X5qQm2/SuzZ/oeoRqK2Z3T11Dlg8LYTR9Y3LBZKSc/aoYO8mmypz+Fg906jDVddg8A0
# xpWpM7R3c7IZvtHaaRIpvkwVadgYPpPh5ug7Aow9Qla5wXanCjYsgIVoimyQTPO2wjeijSq6V/8O
# mAjc/C7XB6eqM0ys2L6iafkbZUCll2ILAAA=
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


def total(first, *rest):
    t = first
    for x in rest:
        t = (t + x)
    return t

def label(name, *, sep = '-', **options):
    return str(str(name) + str(sep)) + str(str(len(options)))

def main():
    xs = [1, 2, 3, 4, 5, 6]
    print(total(*xs))
    print(total(100, *[1, 2], 3))
    print(label('a', sep='+', **{'k': 1}))
    print([0, *xs[:2], 9])
    print(xs[::2])
    print(xs[4:1:-1])
    print('abcdef'[::-1])
    try:
        raise ValueError('bad', 7) from KeyError('k')
    except ValueError as e:
        print(e.args[1])


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
