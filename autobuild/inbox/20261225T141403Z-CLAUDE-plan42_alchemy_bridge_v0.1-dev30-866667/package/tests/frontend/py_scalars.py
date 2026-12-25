# Scalar programs every scalar backend must carry (Bash included).
# Architecture: Tom Dyer. Code: Claude (Opus 5.5), 18 Dec 2026. MIT.
calls = 0


def fib(n):
    if n < 2:
        return n
    return fib(n - 1) + fib(n - 2)


def noisy(x):
    print("noisy " + str(x))
    return x > 0


def grade(score):
    if score >= 90:
        return "A"
    elif score >= 75:
        return "B"
    elif noisy(score):
        return "C"
    return "F"


def countdown(n):
    while fib(n) > 2:
        n = n - 1
    return n


def main():
    print(fib(10))
    print(grade(95), grade(80), grade(5), grade(-3))
    if 0 > 1 and noisy(1):
        print("unreachable")
    if 1 > 0 or noisy(2):
        print("short circuit kept")
    word = "plan42"
    print(word[0] + word[-1] + word[1:4] + word[:-2])
    print(len(word))
    print(-7 // 2, -7 % 3, 7 // -2, 2 ** 5)
    print(countdown(9))
    label = "big" if fib(7) > 10 else "small"
    print(f"fib7 is {label} ({fib(7)})")
    for w in ["x", "y"]:
        if w in ["y", "z"]:
            print("found " + w)
    for i in range(10, 0, -3):
        print(i)


if __name__ == "__main__":     # dev23: the case runs main; as Python, so does the program
    main()
