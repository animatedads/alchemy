"""Fixture for the Plan42 1.4 nodes the Python front end lifts (dev19).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 22 Dec 2026.

Every statement here must lift without a raw fallback, and the lowered
python3 and ooRexx programs must print exactly what this file prints.
"""


class Shape:
    def __init__(self, name):
        self.name = name
        self.sides = 0

    def describe(self):
        return self.name + " with " + str(self.sides) + " sides"


class Square(Shape):
    def __init__(self, size):
        super().__init__("square")
        self.sides = 4
        self.size = size

    def area(self):
        return self.size * self.size


def double(n):
    return n * 2


def make_adder(n):
    return double


def flags_demo():
    flags = 5
    flags |= 8
    flags &= 12
    print(flags)
    print(flags ^ 3)
    print(1 << 10)
    print(-17 >> 2)
    print(~flags)


def text_demo(raw):
    line = "  Alpha,beta,,Gamma  "
    parts = line.strip().split(",")
    print(len(parts))
    print("-".join(parts))
    words = []
    for part in parts:
        if part.lower().startswith("a"):
            words.append(part.upper())
    words.append("end")
    words.insert(0, "start")
    print(words)
    print(raw.strip())


def collection_demo():
    scores = {"ann": 3, "bob": 5}
    scores["cy"] = 4
    total = 0
    for name, score in scores.items():
        total += score
    print(total)
    print(scores.get("bob"))
    print(scores.get("dan", 0))
    print(sorted(scores.keys()))
    nums = [4, 1, 3]
    nums.sort()
    print(nums)
    print(max(nums), min(2, 9), sum(nums), abs(-7))
    for position, value in enumerate(nums):
        print(position, value)
    first, second, third = nums
    first, second = second, first
    print(first, second, third)
    nums[0] += 10
    print(nums[0])
    last = nums.pop()
    print(last)


def object_demo():
    sq = Square(3)
    print(sq.describe())
    print(sq.area())
    if isinstance(sq, Shape):
        print("a shape")
    if not isinstance(sq.name, Square):
        print("name is not a square")
    if hasattr(sq, "size"):
        print(getattr(sq, "size"))
    print(getattr(sq, "colour", "none"))
    setattr(sq, "size", 5)
    sq.size += 1
    print(sq.area())
    if type(sq) is Square:
        print("exactly a square")
    print(make_adder(1)(21))


def main():
    flags_demo()
    text_demo("  padded  ")
    collection_demo()
    object_demo()


if __name__ == "__main__":
    main()
