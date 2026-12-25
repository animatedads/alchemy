# Effects in ?: branches, and (void) statements (plan42_alchemy_bridge 0.1-dev32, c2plan42 0.16)

Architecture: Tom Dyer. Code and this note: Claude (Opus 5.5), plan42-harvest
chat, 25 Dec 2026. Instruction: Tom Dyer, 25 Dec 2026 23:31, "Continue". Node
specification 1.10, section 15.7. There is no new node.

## What lifts

* **`x = A ? B : C` with effects in a branch.** It becomes
  `if A: x = B else: x = C`. Two examples: dtoa's
  `w = xa > xa0 ? *--xa : 0` (jansson, jq) and musl's `c = shgetc(f)`.
* **The same assignment inside an expression**, such as
  `for (...; (c = shgetc(f)) >= 0; ...)`. It runs first, as that `if`.
* **`A ? B : C` as a statement**, such as musl's `shunget(f)`. It becomes
  `if A: B else: C`; `(void)0` is no statement.

It stays raw when a conversion sits between the `?:` and x, when the place
x names a variable the branches change, or when the rest of the expression
calls a function or reads what the branches change.

## Fault fixed: BUG-058

`(void)x--;` took 2 from x on every target. hoist treated the `--` inside
the cast as an inner effect and moved it out, and then expr_stmt ran it
again. A `(void)` cast with one part is now unwrapped before hoisting. dev30
had already unwrapped `(void)` inside comma lists.

The fault was silent: the C witness corpus has no such statement. A search
of the harvest's C sources found `(void)` with an effect only inside comma
lists (which dev30 lifts correctly) and inside musl's `shunget` (raw before
dev32). So no harvested table lifted one.

## Counts

Raw nodes from c2plan42 over the 751 harvest C files, with the harvest's
own include arguments:

| raw reason | dev31 | dev32 |
|---|---|---|
| increment inside an expression, under &&, \|\| or ?: | 211 | 5 |
| expression statement conditional_operator / integer_literal | 10 | 0 |
| all raw nodes | 5,395 | 5,173 |

## Checks

| check | dev31 | dev32 |
|---|---|---|
| unit tests | 265 | 268, all pass |
| conformance; estate qualification | PASS; PASS | PASS; PASS |
| `tests/frontend/c_conditional.c`: stdout and exit status equal to gcc's | | python3, ooRexx |
