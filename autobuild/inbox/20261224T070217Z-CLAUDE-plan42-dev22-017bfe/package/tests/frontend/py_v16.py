"""Plan42 node specification 1.6, Python front end: decorators, a static
method, a property, a dataclass, async and await, generators, f-string
formats, := and aliased imports.  The python3 lowering of this file must
print what the file prints.  Code: Claude (Fable 5.2), 23 Dec 2026."""
import functools
import asyncio

def twice(fn):
    @functools.wraps(fn)
    def inner(x):
        return fn(fn(x))
    return inner

@twice
def inc(x):
    return x + 1

class Box:
    def __init__(self, v):
        self._v = v

    @property
    def value(self):
        return self._v

    @staticmethod
    def make(v):
        return Box(v)

async def fetch(x):
    return x * 2

async def run():
    r = await fetch(4)
    return r

def gen(n):
    for i in range(n):
        yield i

print(inc(1))
print(Box.make(5).value)
print(asyncio.run(run()))
print(list(gen(3)))
import os.path as osp, sys as system
from collections import OrderedDict as OD, deque
from dataclasses import dataclass

@dataclass
class Point:
    x: int = 0
    y: int = 0

class Both(dict, OD.__mro__[1].__mro__[-1] if False else object):
    pass

def fmt(v, w):
    return f"[{v!r:>{w}}] {v:05.1f} {v!s}"

def walrus(xs):
    if (n := len(xs)) > 2:
        return n
    return 0

def chain():
    yield from gen(2)
    got = yield 9
    yield got

print(Point(1, 2), osp.basename("/a/b"), type(deque()).__name__, fmt(3.14159, 9), walrus([1, 2, 3]))
c = chain(); print(next(c), next(c), next(c), c.send("in"))
