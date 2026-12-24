# Plan42 node specification 1.5 (dev20, 22 Dec 2026)

Architecture: Tom Dyer. Code and this document: Claude (Opus 5.5), on dev19.

Tom's instruction, 22 Dec 2026, 19:27: "continue". It accepted the work the
dev19 update listed as not done. The specification text is section 9 of
`spec/PLAN42_NODE_SPECIFICATION.md`.

## 1. What 1.5 adds

| group | nodes | targets |
|---|---|---|
| loops | `until` defined (tests before the body); `do_while` | until: all; do_while: python3, ooRexx, Classic Rexx |
| allocation | `alloc`, `free` | python3, ooRexx |
| arguments | `spread`; `"**"` keyword entry; `param_kinds` on routines | python3 |
| slices, raise | `slice_step`, `raise_value` | python3 |
| validation | `label_problems`: a node newer than the spec's label | plan42c --validate, schema 4 |

Front ends:

* c2plan42 0.7: switch without fall-through, for loops with several init or
  step expressions or an empty clause, `++`/`--`/assignment inside an
  expression moved out when that cannot change the result, malloc/calloc/
  free of typed objects, do-while as `do_while`.
* py2plan42: starred arguments and displays, variadic and keyword-only
  parameters, step slices, any `raise` expression and `raise ... from`.

## 2. Faults found and fixed

All of these produced a wrong result without a message.

| fault | since | effect | fix |
|---|---|---|---|
| `until` had no definition; python3, C and Bash tested before the body, the Rexx targets after | the 1.0 framework | a Rexx lowering ran the body once more when the condition was true on entry | defined as test-before; both Rexx backends changed |
| c2plan42 wrote C do-while as `until` | dev17 (mine) | on python3 a do-while whose condition is false at first did not run its body | `do_while` |
| c2plan42 wrote `for (i = 0; i < n; i++)` as `for_range` whatever the limit was | dev17 (mine) | a limit changed in the body, or read through a pointer, was read once instead of on every pass | `for_range` only for a limit that cannot change; else `while` |
| c2plan42 `for_range` left the loop variable one short | dev17 (mine) | `for (i = 0; i < n; i++) ...; if (i == n)` compared against n - 1 | C's final value is assigned after the loop, or the loop is `while` |
| py2plan42 flattened `*rest`, `**options` and keyword-only parameters into plain ones | before dev9 | `def f(*rest)` was lowered as `def f(rest)`; calls failed (loudly on python3) | `param_kinds`; ooRexx refuses such a routine |
| a spec labelled 1.2 could carry 1.4 nodes | dev19 (mine) | the label said less than the content | `label_problems` |

The three dev17 faults mean the C harvest of 21 Dec and the dev19 C harvest
of this morning both hold wrong lifts of those shapes. Both are replaced by
the dev20 run.

## 3. Measured

Raw fallbacks, same pinned files. C is given in source lines: dev20 lifts
the inside of switch statements, so one raw switch became several smaller
raw statements and statement counts no longer compare.

| | dev18 | dev19 | dev20 |
|---|---|---|---|
| Python, 434 files, raw statements | 4,155 | 2,942 | 1,998 |
| C, 707 files, raw source lines of 74,231 in routines | not measured | 24,243 (32.7%) | 17,262 (23.3%) |
| C, raw statements | 6,776 | 4,325 | 4,497 |

C loops, each counted once: for_range 107 (dev19: 254), while 702 (397),
do_while 965. dev19 wrote 947 do-while loops as `until`; most are the
`do { ... } while (0)` bodies of macros, which a python3 lowering skipped
altogether. The 147 counted loops that are no longer `for_range` are the
ones whose limit could change or whose variable was read afterwards. free
119, alloc 1: the harvested projects allocate through their own wrappers or
allocate bytes.

Still raw in C by source lines: expressions the parser could not resolve
3,874 (a header the harvest did not give the parser), union members 2,588,
switch with fall-through 1,482, labels and goto 2,003, designated
initialisers 959, pointer casts that change the pointee type 864.

Still raw in Python by statements: expression statements 668 (`yield`,
`await`), relative, aliased or star imports 616, assignment expressions 157.

## 4. Tests

* Conformance: 17 cases; required routes 17 of 17 each. New: v15_loops
  (python3, ooRexx, Classic Rexx), v15_memory (python3, ooRexx), v15_python
  (python3; the Rexx targets must refuse). Bash 3 pass, 14 refuse. C 2 pass,
  12 refuse, 3 fail to compile (no output).
* `tests/frontend/c_v15.c`: the program gcc builds, its python3 lowering and
  its ooRexx lowering print the same 20 lines.
* `tests/test_plan42_dev20.py` (11 tests), three new tests in
  `tests/test_plan42_c_frontend.py`. 146 unit tests in all.

## 5. Not done

* `yield` and `await` have no nodes (they need a model of generators).
* C: switch with fall-through, goto, unions, designated initialisers,
  `continue` in a for loop that is not a counted loop, realloc, allocation
  of bytes.
* ooRexx does not lower `spread`, `slice_step`, `raise_value` or variadic
  parameters.
* The harvest's C include paths (gap G11): 66 of the 99 files with a missing
  header are musl's math sources, whose internal header `libm.h` is outside
  the sparse checkout; `jansson_config.h` is generated by configure.
