#!/usr/bin/env python3
"""
Generated from Plan42 module: v16_union
Plan42 1.6: a union -- zero-filled until stored to, one live member, copied with its live member, first member set by NEW, a pointer member

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/8VWy3LbIBT9FYa13KnTNm2977aTVbvodDJIunLIIGAAyQ+N/r0XISvY8ttNsjLc
# A/ec+0JuaA42M1w7riSd0QfB5Oc7Mv1wPyOMVBKtZDIhazBqUnAhIEej44JYpwxunEqIkkAEr4GU
# UKZgEpIpzRFbcPdEuLPbYMGNdf2OWHAkXZGfP34nSKcVlw6tAaQJLVVeCUBZ9fT+sRODRqlQMp39
# aWjBQeRhKVnpzzHE3Ur7JbqibTIg6Q7yN9kgD4x7LqVxbZ2psnBv7FyHg72X7lpEoF0E+k2EyYPk
# v5ioYIc9oSHUGW7Be0lVvoqF1JsLOWSCGX+/7vzMGsrM3ItGBoSs3aWQsKCt9wlLbfz5SKFKnyPL
# QFIzH0tYM+cMTysHg0VVTlchY+GEtXzexYtKwN1IMYTVQYJjdzDxEu6Xdwql74Sro+mLdCisu0HC
# CPrURpWNO3dUWAFFLJmN9F4ZxAFLWXmVhs+fYtb0tVj31Kz3tTgyHDudspcWH69VyOSJJnjFjJ5o
# ++nHrUqHbsLfy8UtrhCXvkUONqZCmZL5J9FBqQVz3lvDWtKkLT3cA9XpB/LkEH49PITfjg7hpU/v
# mTNSXTuZ4/Qsj6Rnf8TfzxmI8AW8VPU2M8tz86iKyD2qPUreB2LAX/ISbhN0xvRN91Vxuc/vOPXr
# ///pPrN/1rf2z8uflpJxufFmEObSi9TMsLILwB+1GjKE8Y8kbf8B3JGGfWUKAAA=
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


class _P42Union(_P42Record):
    """A C union: one member is live at a time.  Reading another member
    would read the live one's bytes as another type; Plan42 does not model
    bytes, so that read raises.  A union nothing was written to reads as
    zero-filled storage."""
    _p42_defaults = {}

    def __init__(self, *first):
        if first:
            setattr(self, self._p42_fields[0], first[0])

    def __getattr__(self, name):
        if name.startswith("_p42_") or name not in type(self)._p42_fields:
            raise AttributeError(name)
        live = self.__dict__.get("_p42_live")
        if live is None:
            self.__dict__["_p42_live"] = name
            self.__dict__["_p42_value"] = type(self)._p42_defaults[name]()
        elif live != name:
            raise TypeError("Plan42 union " + type(self).__name__ + ": member " + name + " read while " + live + " is the live member")
        return self.__dict__["_p42_value"]

    def __setattr__(self, name, value):
        if name not in type(self)._p42_fields:
            raise AttributeError(name)
        self.__dict__["_p42_live"] = name
        self.__dict__["_p42_value"] = value

    def __repr__(self):
        live = self.__dict__.get("_p42_live")
        return type(self).__name__ + "(" + ("" if live is None else live + "=" + repr(self.__dict__.get("_p42_value"))) + ")"


class Pair(_P42Record):
    _p42_fields = ("a", "b", )

    def __init__(self, a=None, b=None):
        self.a = 0 if a is None else a
        self.b = 0 if b is None else b
class Value(_P42Union):
    _p42_fields = ("pair", "ptr", "n", )
    _p42_defaults = {"pair": (lambda: Pair()), "ptr": (lambda: None), "n": (lambda: 0)}
def main():
    x = None
    def _p42_g_x():
        return x
    def _p42_s_x(_p42_v):
        nonlocal x
        x = _p42_v
    _p42_r_x = _P42Var(_p42_g_x, _p42_s_x)
    v = Value()
    print(v.n)
    v.n = 5
    print(v.n)
    v.pair = Pair(2, 3)
    print((v.pair.a * v.pair.b))
    w = _p42_copy(v)
    v.pair.a = 10
    print('{a} {b}'.format(a=w.pair.a, b=v.pair.a))
    u = Value(Pair(7, 8))
    print(u.pair.b)
    x = 9
    u.ptr = _P42Ptr('cell', _p42_r_x, 0)
    _p42_store(u.ptr, 11)
    print(x)
    z = Value()
    print(z.pair.b)


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
