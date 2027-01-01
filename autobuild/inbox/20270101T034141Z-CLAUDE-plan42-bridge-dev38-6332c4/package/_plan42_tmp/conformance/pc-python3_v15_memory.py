#!/usr/bin/env python3
"""
Generated from Plan42 module: v15_memory
Plan42 1.5: ALLOC of records and of numbers, a linked list built and walked through pointers, FREE (also of nil)

This file was emitted by plan42c.py.  Do not hand-edit generated output
unless you are deliberately breaking the Ouroboros loop.
"""

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/71XS4/TMBD+K5FPIFWIXXaF6A2h5bQCxBWtVk48aQ2ObWxnH6ry3xk7SesmTtIu
# glMde17ffDNjd0cY2MJw7biSZE2+CSqvLrOLN9fr7OPt7ddPmSozA4UyzGZUMv8p6yoHY1cZzQSX
# v4Dhj3VZXnPhgswjFX7XbY2qN9tMKy5dUPj8/eYme0WFVcEOF6/JilSK1QLQ98PF9X0FlTLPuCsV
# BkbWP3ak5CBYu5S0CoJU1IAy7ln7T7ROmtX+VMKTOxxqZ0hzt+oPv6BZPFQa19aZumhVc8WeYw+y
# l2FQCGq8Sut0vSOFqtEhLoKA4AiNioPARdOpUiFUcQgkeG68s/bUWr7xbhw1Gwj2BuhU/nPvhYGB
# Evc8mvU4ygdqvOnOsnOG57VDb1HUQ+OR2mJEXUb/SUBboGwUDzzpabPd2oCrjYy51bXd9pJYeY5L
# j1RTQytfPr2rNoK7FO1xMAnmwz5WbRvkXjmdvWN3qI37dspZC2xHBJRx4nkKeFX7ajN8s52rwreN
# z0w4LLASvUaXki5R4bw0qjqhlEtl7g2Vm9B0alrhKhBsQuRRRzrlgtRsXkfG3jaRCT2jPldJSyT1
# oe2NDRg4Cj1mgTIWs3B27+qlVplpzKA8hH9yky57xsIolGSJdOhUKiT8HhVk1yXtx+OWCyBxY7e9
# gL8Lqc5flNtEJYxBHkq7ouG+gEoL6rz+jjbZLm/2ALFxdH10xxQghH35HXE1cUeEm2xuIKdAq7K0
# MOPssneG8ved8DBjR3jalDWLDfq+maR0hpyEq47n/wnu7+gX1Lq5ebYQ9LuXMnJeYSSC7fO9wOyH
# I2YHM2BkLwLDeFkmxmKS82Fuh5exgdkknzv2ThsKnYnSAJxi4eTLP4GpNTE9a8fvg7PH7TSWFCNJ
# +Yk3T18b6fpBnAKoBTbqofPhLqHlZfwGrCiXM2/AOy9qNRR4jP9xSPMHNT09JwANAAA=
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


def _p42_alloc(make, count):
    """count zero values of one type as a fresh list; a pointer to the first."""
    if count < 0:
        raise ValueError("Plan42 alloc of a negative count")
    return _P42Ptr("elem", [make() for _ in range(count)], 0)


def _p42_free(ptr):
    """Release what alloc gave.  The list is emptied, so a later read or
    store through any pointer into it raises IndexError."""
    if ptr is None:
        return
    if not (isinstance(ptr, _P42Ptr) and ptr.kind == "elem" and ptr.key == 0):
        raise TypeError("Plan42 free of a pointer that alloc did not give")
    del ptr.block[:]


class Node(_P42Record):
    _p42_fields = ("value", "next", )

    def __init__(self, value=None, next=None):
        self.value = 0 if value is None else value
        self.next = None if next is None else next
def push(head, value):
    n = _p42_alloc(Node, 1)
    _p42_deref(n).value = value
    _p42_deref(n).next = head
    return n

def main():
    head = None
    for i in range(1, 4):
        head = push(head, (i * 10))
    total = 0
    p = head
    while (p != None):
        total = (total + _p42_deref(p).value)
        p = _p42_deref(p).next
    print('{a} {b}'.format(a=total, b=_p42_deref(head).value))
    cells = _p42_alloc(int, 4)
    _p42_store(_p42_ptr_offset(cells, 2), 7)
    print('{a} {b}'.format(a=_p42_deref(cells), b=_p42_deref(_p42_ptr_offset(cells, 2))))
    last = _p42_ptr_offset(cells, 3)
    _p42_store(last, 9)
    print(_p42_ptr_diff(last, cells))
    while (head != None):
        rest = _p42_deref(head).next
        _p42_free(head)
        head = rest
    _p42_free(cells)
    _p42_free(None)
    if (head == None):
        print('released')


if __name__ == "__main__":
    import argparse as _p42_argparse
    _p42_parser = _p42_argparse.ArgumentParser()
    _p42_args = _p42_parser.parse_args()
    main()
