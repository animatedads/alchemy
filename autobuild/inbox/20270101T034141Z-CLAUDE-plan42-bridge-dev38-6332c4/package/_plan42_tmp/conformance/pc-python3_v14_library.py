#!/usr/bin/env python3
"""
Generated from Plan42 module: v14_library
Plan42 1.4: the library table (text, list, dictionary, number) through impl_use, and the same functions reached by METHOD nodes

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/81abW/iOBD+K1Y+3UksKrTbXvut0q20H3Zv78NJd1JbVU48EHeNHdkOpUX893MC
# FKjiiQmGrSoV8Ns8M+OXecaeJwxMpnlhuZLJTfK3oPJiSAb9ixticyCCp5rqF2JpKoD8ZmFme67Q
# uP+MZ1UnV9sjspykoH93XbQqxznhk0I8lgZ6hEpWD2ToBMiolHUfQzTQLAdG0hfy/cs/X3/8SaRy
# SJJeMlGsFOCgTAcXjyvxrnhZfXM3T1LFXuov0g3p2lWdVOG+MMgE1eB+TqkoXdV8WS64BU3Fpjwh
# 5CsIoXrkX6UFIyRZLHrzBGaFrjpRPTb15+ZHg7Qp1cniobcuLzSMQGtgfWM1l+P6o1g3XtujErQs
# GSk9odbVW3B11FZj3M3p4iFZt1ClLUqbxEcmPi40fTxod97ZMJvlfDaru/hadPF0d0Df+X/AcBeq
# Z9CnFVkWRVyR+Zdv336gIjNacEsFf4WYcmkv7fUyzN093N2F6xETECH2WRFCnpVmhtxbkoMGcloM
# SsK9dDDutfvINbhf7QAEl2BiovhUt3bFE9yDmPNSrDKrlVpVGouq+KS4jKlcSqX7w9BRidXe/oVv
# neA2xAxOi1hSfJqMuGSnRTT7YHhaDJSpUgYt5LeoZw3NI89Yqq0hz9zmJK0n1O5QDkumnBGiKJe2
# aLcEU2HxqshHe6kHkq2Uk8dWrm1uV1B8qoEw8BiqE1NgXPhriRsR1a2LwRgfc2sOsdTwbHiJGoKb
# WkgsFwuwruggyDTNBi2QqShyerDrKq8pKV4IAnrbBsEH4cUQmZqXmGqvIy7E/nvc+8jda1kE1wUa
# sj6VpnGOpBHk+ldxHz80m0G10o27eXoY57hFYblAMOIpdX2FnkB5UFS/6u6IPsa320K3z35Pnfur
# BmfvorZG5RsQ1nTTP2yjWSoJferIDhIp1LJjgfBWXfnxcWlA23B8Xljtc8rX1YvNKG2h2/ztJOtj
# WkHD1J0H8DHBFaqI6h/vFD6LhuEI5gmgmufYftXOJGtFXcr0RHvJFTYdJ2r6a2cjbknfPsdgdpqp
# iqAIJmlBydA9drdy0h4w7T3qpDmtkR04Kp3tF0e5MIq4KIrMs0WQQ1uzQgWg/k1ui0IA1mDEx0no
# oj7gkGtTBIkIhhG2o9XBxGImHah0N0S6hCDO1qb/GeKiNvIRYgAHNhZVpULE03twbL2baeHefBdT
# etuIKxQMoQsgHQdZXev9hBfM0pW0lmu9Qc0L8HHSgHGGizdVqjtOnG6wsNOlUqDJM5WA/hjsIWdc
# KITXVzTd5a4A4mGMgbUTlozWhN6qOheqj2HHbO8ookZtwDIY0VKcxNkYyOvro6HE4XqlukXbcJF0
# jNO3I8DacieCGHFnOZDo7QHBXznGN5bYEMPPlNeQs+Dy/WHgVaQsWBXZtlKsVW+rLBV7P105W+zE
# J3UjagwfVzG9u22ptsbN2G+DCRjZLVq3I3ub11FW2VPzcb7dfLrTtDaI4xA3nRfTMhLyGcqRhcfq
# dVCNX1fjJz+r78lDA0H1anJgovvT50b4jsXkfZqarnns806JwKEfSxCZ2x/LAJF4VKIX6J1hH/HP
# SCilu3po2Ed0z4CLruYeIORt8Idf5jhjUe29krKzBpFMfkDiPeQmfpNQT5+2lu8Oiu3lOwGbKxaQ
# JPMIf/mFwjEC+7yNa5PFj4zLO9BG9vp1y1Ky/yFUs2j/wbyR8PZGCRVBSUpItr8cjOFtMKyYwo55
# WYBpO8iVqoDATHhEVF7rv/l+bykC5EGvKbftv0k7x5nhbf23UhGrphO6OSHd22Trnqy5nwXVdLm9
# VU1NAW4HT9yj52TxPy70PH4RLQAA
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


def main():
    s = '  Hello, World  '
    print('[{a}]'.format(a=(s).strip()))
    print('[{a}]'.format(a=(s).lstrip()))
    print('[{a}]'.format(a=(s).rstrip()))
    print(('xxhixx').strip('x'))
    print(('MiXed').lower())
    print(('MiXed').upper())
    print(('hELLO').capitalize())
    print(('a,b,,c').split(','))
    print(('  two   words \t here ').split())
    print(('one\ntwo\r\nthree\n').splitlines())
    print(('-').join(['a', 'b', 'c']))
    print(('banana').replace('an', 'AN'))
    print(('banana').find('nan'))
    print(('banana').find('x'))
    print(('banana').count('an'))
    if ('banana').startswith('ban'):
        print('starts with ban')
    if ('banana').endswith('nan'):
        print('ends with nan')
    else:
        print('does not end with nan')
    if ('2026').isdigit():
        print('digits')
    if ('abc1').isalpha():
        print('letters')
    else:
        print('not only letters')
    print(('-42').zfill(6))
    print('[{a}][{b}]'.format(a=('ab').ljust(4), b=('ab').rjust(4, '.')))
    print(ord('A'))
    print(chr(97))
    nums = [5, 3, 10]
    (nums).append(1)
    (nums).insert(1, 7)
    print(nums)
    print(sorted(nums))
    (nums).sort()
    print(nums)
    (nums).reverse()
    print(nums)
    print((nums).pop())
    print((nums).pop(0))
    print(nums)
    (nums).extend([3, 3])
    (nums).remove(7)
    print(nums)
    print((nums).index(3))
    print((nums).count(3))
    print('{a} {b} {c}'.format(a=sum(nums), b=min(nums), c=max(nums)))
    print(sorted(['pear', 'Apple', 'fig']))
    print(list(reversed([1, 2, 3])))
    if any([0, '', 4]):
        print('any true')
    if all([1, '', 4]):
        print('all true')
    else:
        print('not all true')
    d = {'a': 1, 'b': 2}
    print((d).get('a'))
    print((d).get('zz', 'none'))
    print(str((d).get('zz')))
    print((d).setdefault('c', 3))
    print((d).setdefault('c', 99))
    print(sorted(list((d).keys())))
    print(sorted(list((d).values())))
    print((d).pop('a'))
    print((d).pop('a', 'gone'))
    (d).update({'z': 26})
    total = 0
    for k, v in [list(_p) for _p in (d).items()]:
        total = (total + v)
    print(total)
    print('{a} {b} {c}'.format(a=abs(-5), b=min(3, 1, 2), c=max(3, 11)))
    print('{a} {b} {c}'.format(a=__import__('math').floor(-2.5), b=__import__('math').ceil(2.1), c=__import__('math').gcd(12, 18)))
    items = []
    items.append('x')
    items.append('y')
    items.insert(0, 'w')
    print(','.join(items))
    print('a b  c'.split())
    print(d.get('b'))
    print(d.get('nope', 0))
    print(len(d.items()))
    items.remove('x')
    print(items)


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
