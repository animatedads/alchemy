r"""Plan42 node specification 1.8 fixture (dev23, 24 Dec 2026).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
Each block is a fault the behaviour check found in dev22 (CPython's own
tests, or a case written beside them); its python3 lowering must print what
this program prints.  A raw docstring with a backslash: print('\\').

    >>> 2 * 21
    42
"""
import doctest
import functools
import inspect
import sys
import typing


# 12.1 positional-only parameters (posonly)
def pos(a, b=2, /, c=3, *, d=4):
    return a + b + c + d


# 12.1 strict concat: Python's + does not make text of the other side
def getter(key):
    return 'get' + key


# 12.2 parameter and return annotations, as written
def typed(a: int, *rest: str, key: "K" = None, **kw: float) -> bool:
    return True


@functools.singledispatch
def show(x):
    return "any"


@show.register
def _(x: int):
    return "int"


# 12.2 a class-body helper is not a method (fractions)
class K:
    """Class doc."""

    def _pair(first, second):
        return first + second

    total = _pair(2, 3)

    def m(self):
        return self.total


def nodoc():
    return 1


def withdoc():
    """Doc.

        indented
    """
    return 2


print(pos(1, 2, c=3, d=5), str(inspect.signature(pos)))
for call in (lambda: pos(a=1), lambda: getter(None), lambda: getter(3)):
    try:
        call()
        print("accepted")
    except TypeError:
        print("refused")
print(getter("x"))
print(typed.__annotations__, typing.get_type_hints(show.registry[int]), show(1), show("s"))
print(K().m(), K.__doc__, nodoc.__doc__, repr(withdoc.__doc__), repr(__doc__[:20]))
print(doctest.testmod(sys.modules[__name__]))


# 12.2 the entry guard is the program's own: main runs once, and argv is its own
def main():
    print("main", sys.argv[1:])


if __name__ == "__main__":
    main()
