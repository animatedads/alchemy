# Effects inside expressions (plan42_alchemy_bridge 0.1-dev29, c2plan42 0.13)

Architecture: Tom Dyer. Code and this note: Claude (Opus 5.5), plan42-harvest
chat, 24 Dec 2026. Instruction: Tom Dyer, 24 Dec 2026 23:46, "Continue",
accepting the dev29 proposal. Node specification 1.10; section 15.4 records
these rules.

## 1. A fault found first

c2plan42 0.12 and earlier moved an assignment or `++` on a local variable out
of the expression it was in. When the variable was a block-scope one renamed
because it shadows an outer one (`x__2`), the expression then read the
variable by its C spelling, `x`, which is the outer one.

`{ int x = 5; int y = x++ + 10; }` gave `y = 11`, where C gives 15, with no
message. 0.13 reads the variable under its name in the spec.

## 2. What lifts now

* **Assignment or `++`/`--` inside an expression to a place that is not a
  local scalar** (`p->v`, `a[i]`, `*p`, a file-scope variable).
  * Lifted when the place is computed without effects and no call runs beside
    it in the expression. A call inside the assigned value is allowed,
    because it runs with that assignment.
  * The expression uses the place read again after the store, which is the
    value C gives the assignment.
  * Examples: `return o->v = x;`, `a.next = b.prev = NULL;`,
    `q = p->next = make(...)`, `old = p->count++;`, `now = ++p->count;`,
    `x = arr[i]++ * 2;`, `t = g++ + 1;`.
* **Comparison with `nil` on Rexx:** identity (`==`, `\==`), not a run-time
  call.

## 3. What stays raw, and why

* `f(p->n++)`: C finishes the increment before the call, and `f` may read
  `p->n`.
* The comma operator in a value (236 fragments in the C harvest). Nearly all
  are jq's `jv_array_foreach` and `jv_object_foreach` macros. They put an
  assignment under `&&` inside a `for` condition, and that must run on every
  pass. They need a loop form that evaluates statements before each test, a
  new node, so they are not in dev29.

## 4. Checks

| check | dev28 | dev29 |
|---|---|---|
| unit tests | 256 | 260, all pass |
| conformance; estate qualification | PASS; PASS | PASS; PASS |
| `tests/frontend/c_effects.c`: stdout and exit status equal to gcc's | | python3, ooRexx |
