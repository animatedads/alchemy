# Plan42 node specification 1.8 (dev23, 24 Dec 2026)

Architecture: Tom Dyer. Code: Claude (Opus 5.5). This document: Claude
(Opus 5.5).

Tom's instruction, 24 Dec 2026 09:04: "continue" (the open list of the dev22
update). The specification text is section 12 of
`spec/PLAN42_NODE_SPECIFICATION.md`.

## 1. How the faults were found

dev22 left the CPython standard-library targets unchecked: their tests need
`test.support`, and the pinned commit (3c3c05ec04b6, 3.15.3) is newer than the
3.13 interpreter here. oorexx_plan42_harvest 0.1-dev7 builds CPython from that
commit (2 minutes 40 seconds on two cores) and adds a `cpython` runner to
`bin/p42h_behaviour.rex`:

* the two copies hold only the scope's library files, at their paths in the
  tree, and `Lib` of a copy goes on `PYTHONPATH`, ahead of the standard
  library; the source run uses a copy too, so the overlay itself is tested;
* CPython's own tests run with `unittest -v`, doctests included;
* the front end reads the modules with the same interpreter (3.15's `lazy
  import` is a syntax error to 3.13: argparse.py and hashlib.py had never
  lifted).

The overlay was proved by a planted fault: `dedent` made to return its input
in the lowered textwrap.py fails 10 of textwrap's tests.

## 2. What 1.8 adds

| group | nodes and fields | targets |
|---|---|---|
| parameters | `param_kinds` value `posonly` | python3 writes `/`; others ignore |
| text | `strict: true` on `concat` (Python's `+`) | python3 writes `a + b`; others coerce as before |
| imports | `lazy: true` on `import`, `import_from` | python3 (3.15) |
| program | `entry` on the spec: a routine name, or null | every target |

## 3. Faults found and repaired

Each gave a wrong result without a message.

| where | since | fault | found by |
|---|---|---|---|
| python3 lowering | June framework | a function in a class body gained `self`; fractions did not import | test_statistics, test_fractions |
| python3 lowering | June framework | a module's docstring replaced by the writer's header, with the source text pasted in unescaped | json doctests |
| py2plan42, python3 lowering | June framework | docstrings cleaned, and invented where there were none | json doctests; py_v18.py |
| python3 lowering | June framework | an argparse parser with no arguments in front of `main()`; a lifted guard ran `main` twice | test_json.test_tool |
| every backend | June framework | a Python module that defines `main` and never calls it: every target called it | conformance, once the python3 lowering followed the source |
| py2plan42 | dev9 | `'get' + key` lifted as coercing `concat`: `None` accepted | test_configparser |
| py2plan42 | dev20 | positional-only `/` dropped | py_v18.py, beside test_argparse |
| py2plan42 | dev21 | `lazy import` made eager | argparse, hashlib (3.15) |
| python3 lowering | June framework | parameter and return annotations dropped | py_v18.py |
| python3 lowering | June framework | `from __future__ import annotations` added to every module | py_v18.py |

## 4. Measured

| measure | dev22 | dev23 |
|---|---|---|
| CPython targets: tests passing on the source | 3,814 | 3,814 |
| of those, not passing on the lowering | 467 | 0 |
| CPython targets whose lowering passes every test the source passes | 4 of 8 | 8 of 8 |
| third-party targets: tests passing on the source | 11,547 | 11,547 |
| of those, not passing on the lowering | 0 | 0 |
| modules lowered and checked (17 targets) | | 154, none with an unresolved call |
| Python files of the harvest targets whose python3 lowering compiles | 434 of 434 | 434 of 434 |
| conformance, required routes | 21 of 21 each | 21 of 21 each |
| unit tests | 200 | 222 |

Per CPython target on dev22: csv 0 of 136; json 15 of 241 (json.tool run
twice; the package docstring); configparser 1 of 410; argparse 1 of 1,922;
logging 0 of 284; textwrap 0 of 68; hashlib, hmac and base64 0 of 303;
statistics and fractions 450 of 450 (fractions did not import).

Correction: the dev22 lane message (REQ-00014611) said 156 modules were
lowered in the nine third-party targets; it was 136.

## 5. Not done

* pytest and frictionless-py are still skipped (partial or non-package
  scope).
* The C lowering has no behaviour check: the C targets' tests need their
  build systems.
* `normalise_inline_block` in plan42c.py (REQ-00014139) is unchanged.
