#!/usr/bin/env python3
"""
Generated from Plan42 module: v14_pointers
Plan42 1.4: pointers as places (variables, list items, record fields), pointer offset and difference, records with value copy, a routine as a value

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/8VZ246bOhT9FYunHimtJmk67cnj+YK+V6PIgMm4NcaxzYRMxL/X5hYDtoEkp30Y
# DeDL3mvtq51LECMRccwkzmiwC74TSLcbsP603QGWYSoRFwAKwAiMkAAf3iDHMCRIrADBQgIsUaqe
# OYoyHoMEIxKLf1btUpAliUASQBqDGCcJ4ohGqJ0uwAnLV/AGSY5AlLHzCkDAs1xiirRMWA8FqyDN
# 4pwgpd7bertv1VLfaaa0D3Y/LkEtuXqkMNVTCzUuz0w/qvlBuepGzoORl1U78l1vrUYzpl6E5HlU
# LxzvrvSniF83qlfquVGWq6fdpttUwoNwSvwvKyzywiw+m9I6nWIUEcg1JTU1u0v7naNEfWWS62/N
# MtguU1YLylLvXL1CIfCBap0gPyC5bJd5osOHiA6doofE1BOuvIoTZO1Y41J6d8hhqu1YgQqDlx7Z
# NyjInAoSlCxeXCsQx+o7x4fX63qiwoxDcjX7ujTBhnnqBcsGQFvyMlnt6fWskein0gglAoXXN6vw
# NyDTHuTmWbGyb2ZOUDTDXB2qkSVsqE01bMTPMpzHu6upFjpcVl3OiPKCKKOxBSizgSTSxGixYs8X
# T69YpV0NDxWMzyGRI5lzamY4kad7XSr8DqqmD5y0lThAZfWgNCfTMbMp3UrKE46QT0NqD6Ficfis
# y0ElWrZ8U5rWUF4mjFiIY+02vdw11LMx7/SK8yizVm8RJBXVDUVNom2JrfQaK6j+O3XRadgptXlJ
# Mp5C7UCq2VCNiNQzL7AEl7DsRCuFWN4r82yK3Pl8WTm3hpmTpypHT/D04E0dfDvoonkqPIxVjd7V
# 18Z+/dR51dhpPWOfPWPbpw56lUEW+j6mMSp8hUztHf40c4tBgUlWvVHpUdQTH236czN/vMVRJ8Ct
# F4O7sUU7+rvDsS+se1Z8NAwnyXxWm+JKutN1+ejOGB72uDXfGdo7qiB39VH6lGWp8McpOaOya2ci
# EGq/+jA44trSifwPxLbJ7mhBOWITEYH2c6G1B1Tpxld7WrKIMQawABrYDL58nRvtQ66/YXKlpNGr
# 2eN9Kqk0a+cDeddAqlWzgbzbgCzDAT04+iXAljzcjqeVVn2vGJ76KToFZosWeuQPCi20odX3GoE3
# uZplupfqQuspRUqOw1xW/jmRa/8tZ/ViPaFwUmh4l9J39nTwjqZuwXWI2Y7W8HzHQWg/yC+w1NfS
# 0ridbzCOi7fi3mZ4kR6+EzH0RFDoj6AZBZUVU5WuFVVMJxYjRxj3dF2GWBzQ3aXhIGSKeWZd4lBf
# vBou7rqaO8zb9O5aswmdv/XybrGZn3ntmtyRep2W2jzeVM9/xFSbx9rq8w2l5ZHuH/4580V/MWLi
# v+cCMwo1uETqL7YW7M41QqxN9O15/7z9SDDNi48Hmuvb97PUv91s218/8Duqy4/5m40reyee3GC7
# 0ktyGu11vfBcIdiOqroCqBM9MjdO7MfPt+yX9czQrEohpp4Lxhc9VTCknC1QP74F5W9nGlG6mRsA
# AA==
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END


class _P42Var:
    """One addressable variable: how to read it and how to write it."""
    __slots__ = ("get", "set")

    def __init__(self, get, set):
        self.get = get
        self.set = set


class _P42Ptr:
    """Plan42 pointer: a place.  kind cell = a variable (block is a _P42Var),
    elem = item key of list block, attr = field key of object block."""
    __slots__ = ("kind", "block", "key")

    def __init__(self, kind, block, key):
        self.kind = kind
        self.block = block
        self.key = key

    def load(self):
        if self.kind == "elem":
            if not 0 <= self.key < len(self.block):
                raise IndexError("Plan42 pointer outside its list")
            return self.block[self.key]
        if self.kind == "attr":
            return getattr(self.block, self.key)
        return self.block.get()

    def store(self, value):
        if self.kind == "elem":
            if not 0 <= self.key < len(self.block):
                raise IndexError("Plan42 pointer outside its list")
            self.block[self.key] = value
        elif self.kind == "attr":
            setattr(self.block, self.key, value)
        else:
            self.block.set(value)

    def _same_block(self, other):
        return isinstance(other, _P42Ptr) and self.kind == other.kind and self.block is other.block

    def __eq__(self, other):
        return self._same_block(other) and self.key == other.key

    def __ne__(self, other):
        return not self.__eq__(other)

    def __hash__(self):
        return hash((self.kind, id(self.block), self.key))

    def _order(self, other):
        if not (self._same_block(other) and self.kind == "elem"):
            raise TypeError("Plan42 pointers into different objects cannot be ordered")
        return self.key - other.key

    def __lt__(self, other):
        return self._order(other) < 0

    def __le__(self, other):
        return self._order(other) <= 0

    def __gt__(self, other):
        return self._order(other) > 0

    def __ge__(self, other):
        return self._order(other) >= 0


def _p42_deref(ptr):
    if ptr is None:
        raise ValueError("Plan42 dereference of nil")
    if not isinstance(ptr, _P42Ptr):
        raise TypeError("Plan42 dereference of a value that is not a pointer")
    return ptr.load()


def _p42_store(ptr, value):
    if ptr is None:
        raise ValueError("Plan42 store through nil")
    if not isinstance(ptr, _P42Ptr):
        raise TypeError("Plan42 store through a value that is not a pointer")
    ptr.store(value)


def _p42_ptr_offset(ptr, count):
    if ptr is None:
        raise ValueError("Plan42 offset of nil")
    if not isinstance(ptr, _P42Ptr):
        raise TypeError("Plan42 offset of a value that is not a pointer")
    if ptr.kind != "elem":
        if count == 0:
            return ptr
        raise TypeError("Plan42 pointer arithmetic needs a pointer into a list")
    return _P42Ptr("elem", ptr.block, ptr.key + count)


def _p42_ptr_diff(a, b):
    if not (isinstance(a, _P42Ptr) and a._same_block(b) and a.kind == "elem"):
        raise TypeError("Plan42 pointer difference needs two pointers into one list")
    return a.key - b.key


class _P42Record:
    """A STRUCT value: named fields; assignment copies it (see _p42_copy)."""
    _p42_fields = ()

    def __repr__(self):
        return type(self).__name__ + "(" + ", ".join(f + "=" + repr(getattr(self, f)) for f in self._p42_fields) + ")"


def _p42_copy(value):
    """Value copy: records and lists are copied with what they hold;
    pointers and other objects are shared."""
    if isinstance(value, _P42Record):
        new = type(value).__new__(type(value))
        if "_p42_live" in value.__dict__ or hasattr(type(value), "_p42_defaults"):   # a union: its live member only
            if value.__dict__.get("_p42_live") is not None:
                new.__dict__["_p42_live"] = value.__dict__["_p42_live"]
                new.__dict__["_p42_value"] = _p42_copy(value.__dict__.get("_p42_value"))
            return new
        for f in value._p42_fields:
            setattr(new, f, _p42_copy(getattr(value, f)))
        return new
    if isinstance(value, list):
        return [_p42_copy(v) for v in value]
    return value


def _p42_value_assign(old, value):
    """Assignment of a record value: the record already at the target keeps
    its identity (pointers to its fields stay valid) and takes the fields."""
    if isinstance(old, _P42Record) and isinstance(value, _P42Record) and type(old) is type(value) and old is not value:
        if hasattr(type(old), "_p42_defaults"):      # a union: its live member only
            old.__dict__.pop("_p42_live", None)
            old.__dict__.pop("_p42_value", None)
            if value.__dict__.get("_p42_live") is not None:
                old.__dict__["_p42_live"] = value.__dict__["_p42_live"]
                old.__dict__["_p42_value"] = _p42_copy(value.__dict__.get("_p42_value"))
            return old
        for f in old._p42_fields:
            setattr(old, f, _p42_copy(getattr(value, f)))
        return old
    return _p42_copy(value)


class Point(_P42Record):
    _p42_fields = ("x", "y", )

    def __init__(self, x=None, y=None):
        self.x = 0 if x is None else x
        self.y = 0 if y is None else y
class Box(_P42Record):
    _p42_fields = ("corner", "tags", )

    def __init__(self, corner=None, tags=None):
        self.corner = Point() if corner is None else corner
        self.tags = [0 for _ in range(2)] if tags is None else tags
def swap(a, b):
    t = _p42_deref(a)
    _p42_store(a, _p42_deref(b))
    _p42_store(b, t)

def bump(p):
    _p42_store(p, (_p42_deref(p) + 1))

def sum_list(p, n):
    total = 0
    last = _p42_ptr_offset(p, n)
    while (p < last):
        total = (total + _p42_deref(p))
        p = _p42_ptr_offset(p, 1)
    return total

def twice(n):
    return (n * 2)

def main():
    a = None
    def _p42_g_a():
        return a
    def _p42_s_a(_p42_v):
        nonlocal a
        a = _p42_v
    _p42_r_a = _P42Var(_p42_g_a, _p42_s_a)
    x = None
    def _p42_g_x():
        return x
    def _p42_s_x(_p42_v):
        nonlocal x
        x = _p42_v
    _p42_r_x = _P42Var(_p42_g_x, _p42_s_x)
    y = None
    def _p42_g_y():
        return y
    def _p42_s_y(_p42_v):
        nonlocal y
        y = _p42_v
    _p42_r_y = _P42Var(_p42_g_y, _p42_s_y)
    x = 1
    y = 2
    swap(_P42Ptr('cell', _p42_r_x, 0), _P42Ptr('cell', _p42_r_y, 0))
    print('{a} {b}'.format(a=x, b=y))
    p = _P42Ptr('cell', _p42_r_x, 0)
    bump(p)
    bump(p)
    print(x)
    nums = [10, 20, 30, 40]
    print(sum_list(_P42Ptr('elem', nums, 0), 4))
    q = _P42Ptr('elem', nums, 1)
    _p42_store(q, 21)
    print(nums[1])
    r = _p42_ptr_offset(q, 2)
    print(_p42_deref(r))
    print(_p42_ptr_diff(r, q))
    if (_p42_ptr_offset(q, 2) == r):
        print('same place')
    else:
        print('different place')
    if (p != None):
        print('p is set')
    z = None
    if (z == None):
        print('z is nil')
    a = Point(1, 2)
    b = _p42_copy(a)
    b.x = 9
    print('{a} {b}'.format(a=a.x, b=b.x))
    pa = _P42Ptr('cell', _p42_r_a, 0)
    _p42_deref(pa).y = 7
    print(a.y)
    px = _P42Ptr('attr', a, "x")
    a = _p42_value_assign(a, b)
    print(_p42_deref(px))
    bx = Box()
    bx.corner.x = 5
    bx.tags[1] = 8
    bx2 = _p42_copy(bx)
    bx2.corner.x = 6
    bx2.tags[1] = 3
    print('{a} {b} {c} {d}'.format(a=bx.corner.x, b=bx2.corner.x, c=bx.tags[1], d=bx2.tags[1]))
    print(4)
    f = twice
    print((f)(21))


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
