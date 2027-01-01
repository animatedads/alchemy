# Plan42 node specification 1.10 (plan42_alchemy_bridge 0.1-dev28)

Architecture: Tom Dyer. Code and this note: Claude (Opus 5.5), plan42-harvest
chat, 24 Dec 2026. Instruction: Tom Dyer, 24 Dec 2026 21:21, "Continue",
accepting the proposal of 18:00 (strcmp, the comma operator and assignment
inside expressions). The work started with `strcmp`. `strcmp` needs C
strings, and checking C strings found the faults below. They come first.
The comma operator and assignment inside expressions are not in dev28.

## 1. Faults found, each giving wrong results without a message

| # | where | fault | since |
|---|---|---|---|
| 1 | Classic Rexx, ooRexx | `eq`, `neq`, `lt`, `lte`, `gt` and `gte` were Rexx `=` and `<`. Those compare number-like text as numbers and pad other text with blanks. So `" a" == "a"` and `"1.0" == "1"` were true, and `"10" < "9"` (two texts) was false. | first Rexx backend |
| 2 | c2plan42 | A string literal used as a pointer was Plan42 text. `s[0]` was the text `"c"`, where C gives 99, so `s[0] == 'c'` was false. | 0.1 |
| 3 | c2plan42 | `char a[8] = "ab"` was the text `"ab"`. `a[1] == 'b'` was false. Writing `a[0]` failed at run time. | 0.1 |
| 4 | c2plan42 | `puts(buf)`, `fputs(buf, f)` and `printf("%s", buf)` for a char array or char pointer printed Plan42's pointer object: `<__main__._P42Ptr object at ...>` on python3, `a P42PTR` on ooRexx. | 0.6 |
| 5 | Classic Rexx, ooRexx | A routine of the program named like a Rexx built-in function (a C `int length(const char *)`, a Python `def format`) replaced that function for the runtime too. The runtime's own `length(...)` called the program's routine. | first Rexx backend |
| 6 | plan42c `--compatibility` | A node with no statement form on the target, such as a top-level `invoke`, was `native`. On python3 and Rexx the program then failed when it ran. This is the second hole of the dev27 kind. | dev9 |

None of these showed in the C witness. ChatGPT's corpus returns integers and
uses no strings. The Python behaviour check runs only the python3 lowering.
So I wrote `tests/frontend/c_strings.c` to cover them.

## 2. What changed

* **Comparison on Rexx** (spec section 15.1):
  * A text literal on either side: strict operators.
  * A number literal on either side: Rexx's numeric comparison, as before.
  * Otherwise `p42_cmp` at run time: numbers by value, other strings
    strictly, any other object with its own class's operators.
  * One case is left: two variables that both hold number-like text
    (`"1.0"`, `"1"`) still compare as numbers, because Rexx cannot tell the
    text `"1"` from the number 1.
* **C strings** (section 15.2):
  * New library functions `preferred.c.bytes` (a C string literal used as a
    value) and `preferred.c.text` (the text a char pointer or char array
    points at).
  * A C string is a list of char codes ending in 0. The codes are signed,
    because `char` is signed for gcc on x86-64.
  * python3 and ooRexx carry both functions. Classic Rexx, C and Bash
    refuse them.
* **c2plan42 0.12** (section 15.3):
  * A string literal that becomes a pointer is `preferred.c.bytes`.
  * A char array initialised from a string literal is its char codes,
    padded with 0 to the array's size. This holds in declarations, arrays
    and structs.
  * `puts`, `fputs` and `%s` read their argument through
    `preferred.c.text`.
  * `strcmp(a, b)` compared with 0, either way round and with any of the six
    comparisons, compares the two texts. So do `!strcmp(...)` and
    `if (strcmp(...))`.
  * Any other use of `strcmp` stays raw, because C defines only the sign of
    its result.
* **Rexx names:** a name of the program that is a Rexx built-in function name
  gets `_` added, everywhere the program uses it.
* **`--compatibility`:** for python3, ooRexx and Classic Rexx, the target's
  own compile now runs, and a loud failure it emits makes the spec not
  deliverable.

## 3. Checks

| check | dev27 | dev28 |
|---|---|---|
| unit tests | 249 | 256, all pass |
| conformance; estate qualification | PASS; PASS | PASS; PASS |
| C witness: faults in the 137 defined cases | 0 | 0 |
| `c_strings.c` (strings, char arrays, `strcmp` six ways, struct char fields, UTF-8, a function named `length`): stdout and exit status equal to gcc's | python3 and ooRexx stopped on the first string | python3 and ooRexx equal to gcc; Classic Rexx refuses |
| Python behaviour check | unchanged: dev28 does not change the python3 lowering of a Python spec | |
| C harvest: raw fragments | 18,049 of 64,091 (28.2%) | 17,943 of 64,231 (27.9%) |
| C harvest: patterns (cross-project) | 2,006 (266) | 2,041 (267) |
| C harvest: raw as `strcmp` | 258 | 0 |
| C harvest: samples with a string literal used as a pointer (now `preferred.c.bytes`; text before) | | 1,736 of 8,024 (418 of 2,041 patterns) |

## 4. Not done

* The comma operator (236 raw) and assignment or `++` inside an expression
  to a place that is not a local scalar (225 and 148): proposed for dev29.
* The Rexx case of two number-like texts in variables (section 2).

