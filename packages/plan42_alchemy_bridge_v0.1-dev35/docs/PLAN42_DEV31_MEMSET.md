# memset to zero and sizeof through macros (plan42_alchemy_bridge 0.1-dev31, c2plan42 0.15)

Architecture: Tom Dyer. Code and this note: Claude (Opus 5.5), plan42-harvest
chat, 25 Dec 2026. Instruction: Tom Dyer, 25 Dec 2026 20:39, "Continue". Node
specification 1.10, section 15.6. There is no new node.

This release takes the remaining C raw reasons that need no decision from
Tom. The reasons left after it (`__FILE__`, unions of numbers, pointer
casts that change the pointee type, long double, `goto`) need a design
decision, or a byte-level memory model, which is also a design decision.

## What lifts

* **`memset(&x, 0, sizeof x)` as a statement.** It becomes `x = ` the zero
  value of x's type. The destination may be `&x`, an array, or a pointer
  variable (meaning `*p`). The count must be the size of the whole object.
* **`sizeof` written by a macro in another file** (no tokens). It lifts as
  `sizeof` when the evaluator's value equals the operand's size.

## Counts

c2plan42 run on the 751 C files of the harvest checkouts:

| raw reason | dev30 | dev31 |
|---|---|---|
| C library function memset | 98 | 31 |
| alignof or an expression the parser could not resolve | 70 | 0 |
| C library function _setjmp | 2 | 2 |

`_setjmp` is 371 fragments in the harvest, but only 2 raw nodes: the Unity
test framework's `TEST_PROTECT`. It is not worth a node.

## Checks

| check | dev30 | dev31 |
|---|---|---|
| unit tests | 263 | 265, all pass |
| conformance; estate qualification | PASS; PASS | PASS; PASS |
| `tests/frontend/c_memset.c` (with `c_memset.h`): stdout and exit status equal to gcc's | | python3, ooRexx |
