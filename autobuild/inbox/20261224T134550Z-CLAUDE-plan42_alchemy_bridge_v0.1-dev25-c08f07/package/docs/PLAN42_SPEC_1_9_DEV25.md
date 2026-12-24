# Plan42 node specification 1.9 (plan42_alchemy_bridge 0.1-dev25)

Architecture: Tom Dyer. Code and this note: Claude (Opus 5.5), plan42-harvest
chat, 24 Dec 2026. Instruction: Tom Dyer, 24 Dec 2026 12:36, "Correct.
Continue", accepting the proposal made with dev24: a specification 1.9 so
that the C front end can lift `fprintf`, `putchar` and `exit` faithfully.
The undefined-behaviour policy (docs/PLAN42_DEV24_C_ROUTE.md, section 5)
is Tom's choice and is unchanged.

## 1. Why

c2plan42 0.9 (dev24) kept every C library call with no Plan42 form raw,
where 0.8 had written a call to a routine no target defines. In the C
harvest that raised the raw share of fragments from 20.5% to 37.8%, and
three well-defined calls made most of the rise: `fprintf` (2,653
fragments), `exit` (1,247) and `putchar` (620). Plan42 had no way to say
"standard error", "no line end" or "end the program with this status".

## 2. What is new

Specification section 14:

* OUTPUT gains `stream` (`"stdout"` or `"stderr"`) and `newline`
  (`false`: the text carries its own line ends).
* EXIT `{code?}` ends the program with that status.
* Lowering: python3 (`print(..., end='', file=sys.stderr)`,
  `sys.exit`), ooRexx (`.error~lineout`, `call charout`, and EXIT raised
  as SYNTAX 98.900 with `P42EXIT` because EXIT in a `::routine` only
  returns from it), Classic Rexx (`call charout`, `exit`; standard error
  refused), Rust (`print!`, `eprint!`, `eprintln!`,
  `std::process::exit`). C and Bash refuse.

c2plan42 0.10:

* `exit`, `putchar`, `fputc`, `putc`, `fputs`, `fprintf` to `stdout` or
  `stderr`, and `printf` of any line structure are lifted.
* String literals are read from libclang's spelling of the literal, as
  UTF-8 bytes (section 4 below).

## 3. Checks

| check | dev24 | dev25 |
|---|---|---|
| unit tests | 232 | 243, all pass |
| conformance, required routes | PASS | PASS |
| estate qualification | PASS | PASS |
| C witness (ChatGPT's Rexxmas corpus): faults in the 137 defined cases | 0 | 0 |
| C witness: same as gcc, python3 / ooRexx / Classic Rexx | 87 / 86 / 40 | 87 / 86 / 40 |
| Python behaviour check: tests passing on the source that fail on the lowering | 0 of 15,361 | 0 of 15,361 |
| `tests/frontend/c_v19.c`: stdout, stderr and exit status equal to gcc's | | python3, ooRexx; Classic Rexx refuses |

The witness numbers do not move because the corpus prints its result
through the wrapper's one-line `printf`, and none of its cases write to
standard error or call `exit`.

## 4. A fault found while measuring: macro string literals

Most of the remaining `fprintf` calls came from macros (jansson's test
`fail` and `check_error`). Tracing why they were not lifted showed that
c2plan42 read a string literal from the tokens of its cursor's extent.
When the literal comes from a macro, those tokens are not the literal:

* the macro defined in another file: no tokens. 0.9 lifted the literal
  as `""` without a message, so `puts(MSG)` printed an empty line;
* the macro defined in the same file: the tokens run from the `#define`
  to the use. 0.9 refused them only because some token did not start
  with `"`.

In the C files of the twelve harvest checkouts (751 files, parsed with
gcc's built-in headers only), 3,532 of 10,422 non-empty string literals
in the main file have no tokens, and 1,912 more are `__FILE__`. Each was
read as `""` wherever 0.9 lifted the statement around it.

0.10 lifts the literal libclang parsed (`clang_getCursorSpelling`, which
joins adjacent pieces and spells each byte that is not printable ASCII
as an octal escape), decodes it to bytes and then as UTF-8. A literal
whose bytes are not UTF-8 stays raw (0.9 turned `"\xff"` into the
character U+00FF, which python3 writes as two bytes). `__FILE__` stays
raw: its text depends on how the compiler is called. Test:
`tests/test_plan42_dev25.py`, `test_string_literals_from_macros`.

## 5. C harvest

Same targets and settings as dev24 (oorexx_plan42_harvest 0.1-dev8,
`languages=c maxTier=2`, 703 files, no front-end failures).

| | dev24 | dev25 |
|---|---|---|
| fragments | 63,850 | 63,842 |
| raw fragments | 24,122 (37.8%) | 18,356 (28.8%) |
| patterns (cross-project) | 1,943 (263) | 1,973 (263) |
| raw: `fprintf` / `exit` / `putchar` | 2,653 / 1,247 / 620 | 0 / 0 / 0 in the listed reasons |
| raw: macro string literal | 289 | 0 |
| raw: `__FILE__` | (lifted as `""`) | 1,292 |

Measured with 1.9 alone, before the literal repair: 21,321 raw (33.4%),
`fprintf` still 2,573, because its format strings came from macros.

## 6. Open, for Tom

* `__FILE__` (1,292 fragments, nearly all jansson's test macros) could be
  lifted as the file name given to the front end. That fixes a meaning
  the C standard leaves to the compiler call; I have left it raw.
* The undefined-behaviour options of dev24 are unchanged.
