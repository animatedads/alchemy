# Plan42 node specification 1.6 (dev21, 23 Dec 2026)

Architecture: Tom Dyer. Code: Claude (Fable 5.2), with the label check for
`yield`, `await` and `walrus` by Claude (Opus 5.5). This document: Claude
(Opus 5.5).

Tom's instructions, 23 Dec 2026: 00:07 "continue" (the work the dev20
update listed as not done); 00:58 "continue". The specification text is
section 10 of `spec/PLAN42_NODE_SPECIFICATION.md`.

## 1. What 1.6 adds

| group | nodes and fields | targets |
|---|---|---|
| jumps | `block`, `leave` | python3, ooRexx, Classic Rexx (not through a loop exit) |
| unions | `struct` with `"union": true` | python3, ooRexx |
| generators, formats | `yield_from`, `format_value`; `yield`, `await`, `walrus` documented | python3 |
| imports | `import_from` (relative, aliased, star); one `import` per module | python3 |
| constants | `bytes`, `ellipsis` | python3 |
| definitions | `decorators` on routine, method, class; `flags: ["async"]` on routine | python3 |

## 2. Faults found and repaired

Each gave a wrong result without a message.

| where | since | fault |
|---|---|---|
| c2plan42 | 0.4 (dev17) | after a parse error libclang guesses (`int f()` for an undeclared function, `int` for an unknown type) and the guesses were lifted |
| c2plan42 | 0.4 | errors after the first missing header were not reported |
| py2plan42 | dev9 | a tuple or set of constants was lifted as a list; `{1: v}` as `{"1": v}` |
| py2plan42 | dev9 | `b"x"` was lifted as the text `"x"`; `...` as `"Ellipsis"`; `4j` as `"4j"` |
| python3 lowering | June framework | decorators were dropped; a static method gained `self`; module-level `async def` became `def`; a class kept its first base only |
| python3 lowering | June framework | `from __future__` written after the helpers (does not compile); `_` and `__` parameters both renamed `_p42_value`; an empty set written `{}`; `return (yield)` written without parentheses |
| python3 lowering | dev9 | a raw statement of several lines kept the file's indentation on lines after the first |
| Classic Rexx, C, Bash | dev20 | a routine with a `*rest` parameter was written as if it took one argument |
| C backend | June framework | C that newer compilers reject: a number passed to `fputs`, `.len` on a `const char *`, a parameter compared with numbers typed as text |

## 3. Measured

| measure | dev20 | dev21 |
|---|---|---|
| Python files of the harvest targets whose python3 lowering compiles | 289 of 434 | 434 of 434 |
| Python census, raw statements (434 files) | 1,998 | 607 |
| C files with parse errors, default include path | not reported | 408 of 707 (12,525 errors) |
| musl-math files with parse errors, with harvest dev4's headers | 250 of 392 | 35 of 392 (inline assembly constraints) |
| conformance, required routes | 17 of 17 each | 21 of 21 each |
| conformance cases whose C fails to compile on Tom's host (newer gcc) | 5 of 17 | 0 of 21 here, with the same errors made fatal |
| unit tests | 146 | 176 |

`tests/frontend/c_v16.c`: gcc's program, the python3 lowering and the ooRexx
lowering print the same 20 lines.

## 4. Not done

* A backward goto, a goto into a block, a computed goto, a default before a
  case, and a union of numbers stay raw.
* `normalise_inline_block` in plan42c.py writes all but the first line of
  an inline impl as comments when no indentation parses; reported to
  ChatGPT (REQ-00014139), not changed.
* The compile check proves the python3 lowering is valid Python, not that it
  behaves as the source does; the fixtures and conformance cases test
  behaviour.
