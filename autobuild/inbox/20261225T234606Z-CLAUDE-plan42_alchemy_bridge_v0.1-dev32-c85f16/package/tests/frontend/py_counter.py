"""Lifted-class conformance fixture (dev9, Claude (Opus 5.5)): attributes, constructor, defaults, dict assignment."""
class Counter:
    def __init__(self, label, start=0):
        self.label = label
        self.count = start

    def bump(self, by=1):
        self.count = self.count + by
        return self.count

    def show(self):
        return self.label + "=" + str(self.count)


def main():
    c = Counter("hits")
    c.bump()
    c.bump(5)
    print(c.show())
    d = {}
    d["k"] = 7
    print(d["k"])


if __name__ == "__main__":
    main()
