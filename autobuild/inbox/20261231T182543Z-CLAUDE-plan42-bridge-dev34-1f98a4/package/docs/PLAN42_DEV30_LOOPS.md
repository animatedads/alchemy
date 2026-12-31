# Loop conditions with effects (plan42_alchemy_bridge 0.1-dev30, c2plan42 0.14)

Architecture: Tom Dyer. Code and this note: Claude (Opus 5.5), plan42-harvest
chat, 25 Dec 2026. Instruction: Tom Dyer, 25 Dec 2026 14:01, "Continue": the
comma operator left raw in dev29. Node specification 1.10, section 15.5.
There is no new node.

## What lifts

* **Loop conditions with effects.** A `while` or `for` condition whose
  effects must run on every pass, and only where C runs them, becomes tests
  at the top of the loop body: `A && B`, `A ? B : 0` and `X, Y`. These are
  jq's `jv_array_foreach` and `jv_object_foreach`. A `continue` in a `for`
  body still runs the step first.
* **`(void)e` in a comma list is `e`.** These are cJSON_Utils' `for` steps.
* **Struct tags that equal an ordinary name get `_rec` added.** The fixture
  found this one: `struct n` beside `int n` made the python3 program raise
  "int object is not callable".

## Still raw

* libyaml's `BUFFER_INIT`, `STACK_INIT` and `QUEUE_INIT` macros put the comma
  operator inside an `if` condition, under `?:`, and the statement then
  says `goto error`. `goto` stays raw.

## Checks

| check | dev29 | dev30 |
|---|---|---|
| unit tests | 260 | 263, all pass |
| conformance; estate qualification | PASS; PASS | PASS; PASS |
| `tests/frontend/c_loops.c`: stdout and exit status equal to gcc's | | python3, ooRexx |
| raw comma operators (c2plan42 over the 751 harvest C files) | 236 | 217 |
