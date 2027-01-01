#!/usr/bin/env python3
"""
Generated from Plan42 module: v14_objects
Plan42 1.4: instance test, dynamic attributes, class of a value, call to the parent class's method, unpacking, for_each over several variables

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/61Y3Y6bPBB9Fcs3vUGRtt9eRepFpX2AqvruqhVyYEjcBRvZZuk24t07NjgYwl82
# kaIANp45c3w8HnOmKehE8dJwKeie/siZeP5KnnbPe8KFNkwkQAxoE5H0Q7CCJ4QZo/ihwsaIJDnT
# msiMMPLO8gqwheU5MZKYE5CSKRCmfemLJgWYk0wjUomSJW9cHCOSSRUDS05EvoMiGvCf5WhKcXbI
# QdOIFjKtckBk70/PsTz8hsTYZiERN93/OtPWant/kOmHu5EljkCv/CjwZcPUEQy2aMizHUYB2Ojw
# 0v2Zuuc97ZrdSARAm+Y18n1xzAU3cez7W5/4hBGywvp2pmk34LWJAizwp1TWjxuZc2ND7P3T3W5H
# m86uAlMpQQPPugT2tuZ22l8OmQmv3mLAQR9sd59IkTCDPYofT2YBNdHsQxMkaXYgcm4RToRy+D2C
# M4Wki7WZp6YV7gHW2enHfBe8cHG0oK0w2wGoU4fWMjmpKM9qF9a8bOZVo6sSVGwXyCVKZ9X6XBIs
# LrfkTU9I9tLxCNFG3txN6q2lzO6Xbz/gRR6nZyecvH6+fNsQsxeIt5QC2lKDRX+Zxpm4fsKffl6u
# ur9axC2+AWQBtVXsBUGZMy7uQPH/CbMkDZ0NBXzxN1Ln9CIZrLt0adF1j7IyZWXo5xwMYt/mZKvo
# UnkkXBMm8OfoGNuyhEmRWhPXxK3TwHXs976+LbsJYgvMoSQIdwvCTkfbSBxBhFxDfDs2Ic08vs+E
# LQXYasDUst31cY9ej/xXF7pfy58l4TOAT0yTLu8tAG2BzBoJDKyLCz3GtoS6B3GNaeEewP342/De
# JDMh53GGgXszK5hd9zbIuHcOKZ5IZClkrMrNIn7hHD6QyyVgj9SY9n6CvWba7n/N9RQEdcW6q8tp
# 4J6Ebj5KsPnoZTlT+kp2BHcSlzUZB7UJ12Fxel1ttNXTjRL3uG0efXlcFvVmv6/ubg9nZFhf3E3K
# fAQhL+6+PRVeil+3L2RcaXuo0OACfg3kjG6LpdrpaaV667rQ/GAFjA5LHsC17NN0gr0O54i98aq4
# L9x5V9EC7PmI24oOrythH7bFiSf6wh0EETBu3Ma+fmYNOR+aTRnCw+GBOz6CUgd99XYUHFHUzZQY
# sbwIq/E1bSFX8+pCokZs98VyqSADpSDd2Z4diKrAweZygOQINq50n0v99xFnXjmRWDLqmUOaJ0+E
# 3zUeQ55ovj2GvMWFGc3vU0NOow2z1O7f83mqlptn6i8vb5kj0c1Rb68ISliF5HEB4UHYvYqH5QS7
# 8dsbbf4B5PW4QJgTAAA=
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


class Animal(object):
    def __init__(self, name):
        self.name = name

    def speak(self):
        return '...'

    def describe(self):
        return str(str(self.name) + str(' says ')) + str(self.speak())


class Dog(Animal):
    def __init__(self, name, tricks):
        super().__init__(name)
        self.tricks = tricks

    def speak(self):
        return 'woof'


def main():
    d = Dog('Rex', 2)
    plain = Animal('Thing')
    print(d.describe())
    print(plain.describe())
    if isinstance(d, Animal):
        print('dog is an animal')
    if isinstance(plain, Dog):
        print('animal is a dog')
    else:
        print('animal is not a dog')
    if isinstance(plain, (Dog, Animal)):
        print('one of two classes')
    if hasattr(d, 'tricks'):
        print('has tricks')
    if hasattr(d, 'wings'):
        print('has wings')
    else:
        print('no wings')
    print(getattr(d, 'name'))
    print(getattr(d, 'wings', 'none'))
    setattr(d, 'tricks', 3)
    print(d.tricks)
    if (type(d) is Dog):
        print('type is Dog')
    else:
        print('type is not Dog')
    if (type(d) is Animal):
        print('type is Animal')
    else:
        print('type is not Animal')
    first, second = [1, 2]
    print((first + second))
    first, second = [second, first]
    print('{a} {b}'.format(a=first, b=second))
    for i, w in [list(_p) for _p in enumerate(['a', 'b'])]:
        print('{i} {w}'.format(i=i, w=w))
    for n, w in [list(_p) for _p in zip([1, 2, 3], ['one', 'two'])]:
        print('{n}={w}'.format(n=n, w=w))


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
