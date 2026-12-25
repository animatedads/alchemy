"""Front-end round-trip fixture (dev9, Claude (Opus 5.5)).

Every construct here must lift to Plan42 without a raw fallback, lower back
to Python through plan42c, and print exactly what this file prints.
"""
import json
from collections import OrderedDict


def clamp(x, lo=0, hi=10):
    return lo if x < lo else (hi if x > hi else x)


def describe(items, sep=", "):
    parts = [str(i * 2) for i in items if i % 2 == 1]
    return sep.join(parts)


class Box:
    def __init__(self, label):
        self.label = label
        self.items = []

    def add(self, item):
        self.items.append(item)
        return len(self.items)


def main():
    box = Box("tools")
    box.add("hammer")
    box.add("saw")
    print(f"{box.label}: {len(box.items)} items")
    print(describe([1, 2, 3, 4, 5]))
    print(describe([7, 9], sep="|"))
    print(clamp(15, hi=12))
    print(clamp(-3))
    print(2 ** 10)
    print(17 // 5)
    n = 5
    n **= 2
    n //= 3
    print(n)
    a = 3
    print(1 < a < 5)
    print(a is not None)
    print(None is None)
    word = "plan42"
    print(word[1:4])
    print(word[:4])
    print(word[4:])
    squares = {k: k * k for k in range(4)}
    print(json.dumps(squares, sort_keys=True))
    evens = {x for x in range(10) if x % 2 == 0}
    print(sorted(evens))
    total = sum(x for x in range(5))
    print(total)
    pair = (a, word)
    print(len(pair))
    flags = [a > 1, a > 9]
    print(flags)
    lookup = {"name": word, "size": a}
    print(lookup["name"])
    order = OrderedDict()
    order["x"] = 1
    print(list(order.keys()))
    inc = lambda v: v + 1
    pick = inc(a)
    print(pick)
    try:
        assert a == 3, "a must be three"
        print("assert ok")
    finally:
        print("finally ran")
    try:
        raise ValueError("bad value")
    except ValueError as err:
        print("caught", err)
    with open("/etc/hostname") as fh:
        first = fh.read()
    print(len(first) > 0)
    for i in range(3):
        if i == 1:
            pass
        else:
            print("i", i)
    data = [1, 2, 3]
    del data[0]
    print(data)


if __name__ == "__main__":
    main()
