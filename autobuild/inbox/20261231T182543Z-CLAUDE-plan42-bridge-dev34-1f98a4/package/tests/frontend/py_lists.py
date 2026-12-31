# Lists the way a rewrite model emits them (comprehension -> loop + append).
# Architecture: Tom Dyer. Code: Claude (Opus 5.5), 18 Dec 2026. MIT.
def squares_of(n):
    squares = []
    for x in range(n):
        squares.append(x * x)
    return squares


def summary(items):
    first = items[0]
    last = items[-1]
    middle = items[1:-1]
    return f"{first}..{last} middle={middle} count={len(items)}"


def main():
    sq = squares_of(5)
    print(sq)
    print(summary(sq))
    words = ["alpha", "beta"]
    words[1] = "gamma"
    for w in words:
        print(w)
    print("amm" in "gamma")
    print("cat"[1:])


if __name__ == "__main__":     # dev23: the case runs main; as Python, so does the program
    main()
