"""Plan42 node specification 1.7 fixture (dev22, 24 Dec 2026).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
Each block is a fault the behaviour check found (sphere plan42-harvest, gap
G15); its python3 lowering must print what this program prints.
"""
import collections
import dataclasses
import datetime
import decimal
import itertools
from typing import ClassVar, Final


# 11.1 neg and pos (pyyaml; Counter and Decimal change under +)
def signs(d, x, c):
    return -d, +x, +c


# 11.2 bind: false beside __slots__ (click Exit)
class Exit(RuntimeError):
    __slots__ = ("exit_code",)
    exit_code: Final[int]

    def __init__(self, code=0):
        self.exit_code = code


# 11.2 annotation: a dataclass sees its fields through annotations
@dataclasses.dataclass
class Point:
    x: int
    y: int = 2
    count: ClassVar[int] = 7


# 11.3 raise message is an expression; raise f() keeps the call (click, tenacity)
def leave(code):
    raise Exit(code)


def make():
    return KeyError("made")


def raise_made():
    raise make()


def check(x, why):
    assert x, why


# 11.2 augmented: += extends the list a loop is walking (more-itertools factor)
def halve(n):
    todo = [n]
    out = []
    for k in todo:
        if k > 3:
            todo += (k // 2, 2)
        else:
            out.append(k)
    return out


# 11.3 the class body in source order (structlog)
class Adder:
    every = ("a", "b")

    def __init__(self, names=every):
        self.names = names

    alias = __init__


# 11.3 a raw elif (dateutil _parsetz)
def kind(items, i):
    if i >= len(items):
        pass
    elif (2 <= items.count(",") <= 3 and
          not [y for x in items[i:] if x != "," for y in x if y not in "0123456789"]):
        return "numbers"
    else:
        return "other"
    return "none"


decimal.getcontext().prec = 3
print(signs(datetime.timedelta(hours=1), decimal.Decimal("1.23456"), collections.Counter(a=2, b=-1)))
print(Exit(4).exit_code, Point(1), [f.name for f in dataclasses.fields(Point)], Point.count)
for call, arg in ((leave, 5), (raise_made, None), (check, "why")):
    try:
        call(arg) if call is leave else (call() if arg is None else call(0, arg))
    except Exit as e:
        print("Exit", e.exit_code)
    except KeyError as e:
        print("KeyError", e)
    except AssertionError as e:
        print("AssertionError", e)
print(halve(12))
s = {1}
s |= {2}
d = {"a": 1}
d["a"] += 4
v = 7
v //= 2
v **= 2
b = 6
b ^= 3
b <<= 1
print(sorted(s), d, v, b)
print(Adder().names, Adder.alias is Adder.__init__)
print(kind([], 0), kind(["1", ",", "2", ","], 0), kind(["a"], 0))
# 11.3 zip over an infinite iterator, enumerate, reversed, a dictionary view
print(list(zip(itertools.count(), "ab")), list(enumerate("xy", 1)), list(reversed([1, 2, 3])))
keys = d.keys()
d["z"] = 0
print(len(keys), list(d.items()))
