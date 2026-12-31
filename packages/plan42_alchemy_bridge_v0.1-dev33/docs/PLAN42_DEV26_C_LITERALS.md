# C literals from macros (plan42_alchemy_bridge 0.1-dev26, c2plan42 0.11)

Architecture: Tom Dyer. Code and this note: Claude (Opus 5.5), plan42-harvest
chat, 24 Dec 2026. Instruction: Tom Dyer, 24 Dec 2026 15:11, "continue".
The node specification stays 1.9; section 14.3 gains one rule.

## 1. The fault

dev25 found that c2plan42 read a string literal from the tokens of its
cursor's extent, and that a literal supplied by a macro in another file
has no tokens there (BUG-045). The integer, floating and character
literals were read the same way, and dev25 did not check them.

* c2plan42 0.10 and earlier read an integer literal's first token. When there
  were no tokens, it used `"0"`. So `N` from a header, `INT_MAX` and
  `EXIT_FAILURE` were lifted as `0`, without a message. In a test program,
  a loop to `N` ran no times, and `exit(EXIT_FAILURE)` ended with status 0.
* A floating or character literal with no tokens was refused, so those
  values were never wrong.
* A character literal was read as its text, so `'\xff'` was 255. C gives
  -1 where `char` is signed, as it is for gcc on x86-64.

The C witness did not find this. ChatGPT's corpus defines its macros in
the same file. There, the extent's tokens happen to begin with the
literal.

## 2. How many

The count covers the C files of the twelve harvest checkouts: 751 files,
parsed with gcc's built-in headers only. It counts literals in each main
file.

| literal | count | with no tokens |
|---|---|---|
| integer | 46,440 | 10,471 (lifted as 0 wherever the statement was lifted) |
| floating | 3,453 | 52 (refused) |
| character | 3,535 | 106 (refused) |

For no literal that had tokens did the first token give a value different
from the evaluator's.

## 3. The repair

c2plan42 0.11 takes each integer, floating and character literal from
libclang's constant evaluator (`clang_Cursor_Evaluate`). That evaluator
already gave `sizeof` its bytes. An unsigned literal is read as unsigned. A
character literal is the int C gives it. `c_char` is kept only when the
token is the literal.

Two further rules came out of the first harvest run on 0.11. musl's
`hypotl.c` has `0x1p10000L`, and as a double that is infinity. The front
end wrote it as `Infinity`, which is not JSON, and the harvest stopped.

* A `long double` literal stays raw. It has more range and precision than
  a Plan42 number. Before 0.11 such literals were either refused (Python's
  `float()` cannot read hex floats) or lifted as their nearest double
  (`0.1L`).
* A floating literal that is not finite stays raw.
* The front end now writes JSON with `allow_nan=False`, so a non-finite
  number stops that file's lift, not the run that reads it.

Test: `tests/test_plan42_dev26.py`. The test program uses `N`, `F`, `CH`
and `BIG` from a header, `INT_MAX`, `EXIT_FAILURE`, `ULLONG_MAX` written
out, `'\xff'`, `'ab'` and an octal literal. python3, ooRexx and Classic
Rexx give gcc's standard output and exit status 1.

## 4. Checks

| check | dev25 | dev26 |
|---|---|---|
| unit tests | 243 | 246, all pass |
| conformance; estate qualification | PASS; PASS | PASS; PASS |
| C witness: faults in the 137 defined cases | 0 | 0 (no case uses a macro from a header) |
| Python | not touched (the C front end only) | |
| C harvest: raw fragments | 18,356 of 63,842 (28.8%) | 18,049 of 64,091 (28.2%) |
| C harvest: patterns (cross-project) | 1,973 (263) | 2,006 (266) |
| C harvest: raw as long double literal | | 219 |

## 5. Still read from tokens

* `sizeof`: its bytes come from the evaluator. Tokens decide only whether
  the expression is `sizeof` or `alignof`, and the type's text. A `sizeof`
  from a macro is refused (one source of the 205 "alignof or an expression
  the parser could not resolve").
* A `for` header's tokens decide which clauses are empty. In a macro from
  another file the header is refused unless all three clauses are present.
  In a macro from the same file, the tokens are those of the `#define`.
  They give the wrong answer only if a macro argument is empty.
* `source()`: the C text kept in a raw node, for reading. It has no effect
  on the meaning of any lift.
