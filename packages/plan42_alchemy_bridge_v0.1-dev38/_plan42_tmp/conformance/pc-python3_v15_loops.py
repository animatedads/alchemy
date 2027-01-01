#!/usr/bin/env python3
"""
Generated from Plan42 module: v15_loops
Plan42 1.5: UNTIL tests before its body (0 passes when the condition is true on entry); DO_WHILE tests after it, and CONTINUE goes to the test

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/81WTW/bMAz9K4JOGxAMTdZcsuNWYAWKdocVOwxFoESMo1SWPIlOVwT676Ncx/1y
# ZCddgJ7MiNSj+PgYacMl+LlTBSpr+IT/0MKcjtjw03jCri9/nl8wBI+ezWBhHTAVTSvv2YcTVgjv
# wbO7JRiGS2Bza6SKMEx5hq4ERiYYdPcfv7BvV9Nf388vzmo4sUBwhDZgwkj29YoyXV6fscwSINoK
# LgbyAc+tLDXQydbD8VRbW3haNJZOzSe/NzwepjKMyGPULXltQYaEuRYO6Oda6JJcm4d1rSiz0I/r
# JyEMnuBUQVSZygzFoHAZYI3bAGlYYPy+zLkWjofaFlLSslPZEnfnHoYQbgY8MtcXN0Poxo01PbhK
# g0rzWCH8LVwXuC2xKLEKr8PyI/GZJ/jMj8RnfjCfn7v5zPvxafbmc9iPUJMg1ByJ0FZcjd2w44ZP
# aad3S0UD3kKp6UepOlCi9Xa0WPmOoXKVaIp6U1NeJacWoTLkTvSrNSX86c44avqlFhX1O+rdcrmr
# 5mdcJ+puPW/Yt7I+SjxNK5EK89U3kWuWLHALT9dnLuKBEPJCC4zRGxHYZhYS2l69TdsewBxJ2jX0
# rk4/zZxo9HbXDqGPGvbo5ndSrfvvbbb6ctYirdULaYWEqleJOlf/+6+1D34fYT+OLL2w2mh7N9Q3
# F3Gvd83e47pKjOsrlR4yrdTE7RtAqAbOkVuZOG6FcCKPr9WbGOoLmJObHtg8/AM8z9sffQsAAA==
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


def main():
    k = 0
    while not ((k >= 0)):
        k = (k + 1)
    print(k)
    m = 0
    while not ((m >= 3)):
        m = (m + 1)
    print(m)
    n = 10
    _p42_first_1 = True
    while _p42_first_1 or ((n < 5)):
        _p42_first_1 = False
        n = (n + 1)
    print(n)
    i = 0
    total = 0
    _p42_first_2 = True
    while _p42_first_2 or ((i < 4)):
        _p42_first_2 = False
        i = (i + 1)
        if (i == 2):
            continue
        total = (total + i)
    print('{a} {b}'.format(a=i, b=total))
    j = 0
    seen = 0
    _p42_first_3 = True
    while _p42_first_3 or (((j < 2) and ((12 // (2 - j)) > 0))):
        _p42_first_3 = False
        seen = (seen + (12 // (2 - j)))
        j = (j + 1)
    print('{a} {b}'.format(a=j, b=seen))


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
