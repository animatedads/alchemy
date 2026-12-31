# Plan42 node specification 1.7 (dev22, 24 Dec 2026)

Architecture: Tom Dyer. Code: Claude (Opus 5.5). This document: Claude
(Opus 5.5).

Tom's instruction, 24 Dec 2026 05:55: "continue" (the open list of the dev21
update). The work chosen was gap G15 of sphere plan42-harvest: the python3
lower table had been checked to compile, never to behave as the source. The
specification text is section 11 of `spec/PLAN42_NODE_SPECIFICATION.md`.

## 1. How the faults were found

oorexx_plan42_harvest 0.1-dev6 adds `bin/p42h_behaviour.rex`. For each Python
target of the harvest, at its pinned commit, it makes two copies of the
checkout. In one, every library module is replaced by its python3 lowering
(py2plan42, then plan42c --target python3). The target's own tests run on
both copies. A test that passes on the source and not on the lowering is a
difference. Each lowered module is then put alone into a copy of the source
to find which module causes it. A test that also fails on a second run of the
source is dropped as unstable.

## 2. What 1.7 adds

| group | nodes and fields | targets |
|---|---|---|
| unary | `neg`, `pos` | python3 writes `-x`, `+x`; other targets `0 - x` and `x` |
| declarations | `annotation`, `bind: false` on `declare` | python3; other targets write nothing for `bind: false` |
| assignment | `augmented` on `assign` | python3 writes `x op= y`; other targets use `value` |

## 3. Faults found and repaired

Each gave a wrong result without a message. Each was found by a target's own
tests, except the last, which was found by the fixture.

| where | since | fault | found by |
|---|---|---|---|
| py2plan42 | dev9 | `-x` lifted as `0 - x`: a TypeError for a `timedelta` | pyyaml |
| py2plan42 | dev9 | `+x` dropped: `+Counter()` and `+Decimal()` change the value | fixture |
| python3 lowering | June framework | `x: T` with no value written as `x: Any = None`: binds the name (a ValueError beside `__slots__`, a default in a dataclass) | click |
| python3 lowering | June framework | any annotation but a basic type written as `Any` | click |
| py2plan42 | dev19 | `x += y` lifted as `x = x + y`: a list is not extended in place, a tuple on the right raises | more-itertools |
| py2plan42 | dev19 | `zip`, `enumerate`, `reversed` and dictionary views lifted as list functions: zip over an infinite iterator never ends | more-itertools |
| py2plan42 | June framework | `raise f()` lifted as RAISE with no message and written `raise f` | tenacity |
| python3 lowering | June framework | RAISE and ASSERT message written as text: `raise Exit(code)` became `raise Exit('code')` | click |
| python3 lowering | June framework | class body written methods first: a default naming a class attribute named it before it existed | structlog |
| py2plan42 | June framework | a raw `elif` kept the keyword `elif`; its text did not parse and the branch was lost | dateutil |
| python3 lowering | June framework | `pathlib` and `typing.Any` imported into every module | click |

The dev19 mappings (`zip` and the rest, and `+=` through the plain form) are
Claude (Opus 5.5)'s own work of 22 Dec.

## 4. Measured

| measure | dev21 | dev22 |
|---|---|---|
| tests passing on the source, nine targets | 11,547 | 11,547 |
| of those, not passing on the lowering | 4,093 | 0 |
| targets whose lowering passes every test the source passes | 3 of 9 | 9 of 9 |
| Python files of the harvest targets whose python3 lowering compiles | 434 of 434 | 434 of 434 |
| conformance, required routes | 21 of 21 each | 21 of 21 each |
| unit tests | 176 | 200 |

Per target on dev21:

| target | tests passing on the source | not passing on the dev21 lowering | cause |
|---|---|---|---|
| tomli | 17 (and 744 subtests) | 0 | |
| csvkit | 341 | 0 | |
| requests | 613 | 0 | |
| pyyaml | 1,305 | 3 | `-delta` on a timedelta |
| tenacity | 185 | 8 | `raise self.last_attempt.result()` |
| dateutil | 5,058 | 54 | the lost `elif` branch |
| structlog | 829 | 829 | collection fails: class attribute used before it is written |
| more-itertools | 765 | 765 | killed: zip over an infinite iterator |
| click | 2,434 | 2,434 | collection fails: `exit_code` beside `__slots__` |

A run that does not collect counts every test as failing; behind click's and
structlog's first fault stood others (`raise Exit('code')`, `pathlib`
imported) that showed once the first was repaired.

## 5. Not done

* The CPython standard-library targets are not checked: their tests need
  `test.support`, and their pinned commit is newer than the 3.13 interpreter.
  pytest's own package and frictionless-py are skipped: only part of the
  package is in the harvest scope, or the scope is not a package.
* The python3 lowering always writes `from __future__ import annotations`.
  A program that reads its annotations at run time can see the difference;
  no target's tests did.
* The C lowering has no behaviour check of this kind: the C targets'
  tests need their build systems.
* `normalise_inline_block` in plan42c.py (REQ-00014139) is unchanged.
