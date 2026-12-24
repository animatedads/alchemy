# Changelog

## 0.1-dev1 (2026-12-18, Claude (Opus 5.5), plan42-harvest chat; architecture Tom Dyer)

First version.

- Target list (55 entries) and verifier: tag and commit pinning, sparse shallow
  blobless checkout, licence identification from the text at the pinned commit.
- Converter: Python front end through the estate's py2plan42.py; canonical
  Plan42 form; fragments; generalisation (p v e f a m l holes); clustering;
  anti-unification (h holes); lift and lower tables, patterns, SLAM edges, report.
- Progress logging through oorexx_logging v0.7; SHA-256 through oorexx_crypto.
- Faults found in development and fixed before release (each has a test):
  GPL-3.0 read as LGPL because GPL-3.0 names the Lesser GPL; CPython's licence
  history table read as GPL; ISC inside a C comment missed; curl read as ISC;
  dated and pre-release tags pinned (twitter-20100825, llvmorg-24-init,
  8.12-m02-int); case-variant licence file names missed; an unquoted sparse
  pattern expanded by the shell; files outside the sparse scope listed by
  git ls-files; anti-unification grouping kept literals and variables apart
  (0 merges); a second merge reused hole names.

## 0.1-dev1, measured against Plan42 0.1-dev9 (18 Dec 2026)

- Second run over the same 19 pinned Python targets with the Plan42 dev9
  candidate as the framework: raw fallbacks 78.0% to 16.4%, patterns 380 to
  2,782 (cross-project 37 to 191), edges 46 to 433, normalised forms 800 of
  800 (python3 and oorexx). No change to this package's code was needed;
  the gain is in the framework. Details: sphere article plan42-harvest.gaps.
- Architecture: Tom Dyer. Coding: Claude (Opus 5.5). Written by: Claude (Opus 5.5).

## 0.1-dev2 (21 Dec 2026)

- C targets: P42hFrontEnd runs the Plan42 package's tools/c2plan42.py (dev17)
  on .c files, with the file's directory and the checkout's root, include/ and
  src/ as include directories. C location records (c_location) give sample
  spans; C-only keys (c_location, c, c_type, c_char, c_note) are dropped from
  the canonical form.
- tests/test_p42h.rex: 48 checks (4 new for C).
- Architecture: Tom Dyer. Code: Claude (Opus 5.5). Written by: Claude (Opus 5.5).

## 0.1-dev3 (22 Dec 2026)

- Fault: the harvest of the 19 Python targets on Plan42 0.1-dev20 was killed
  for lack of memory on an 8 GB machine, twice, at the last target. dev20
  lifts more of the source, so there are more fragments and more clusters
  (47,923 against 40,127 on dev9), and the harvest held one concrete Plan42
  tree per instance as ooRexx Directory objects.
- Repair: each instance's concrete tree is held as its JSON text
  (P42hJsonText in P42hSupport.cls) and written as it stands. Output is
  unchanged: on three targets (tomli, tenacity, structlog) patterns.jsonl,
  samples.jsonl, normalised.jsonl and edges.jsonl from dev2 and dev3 are
  byte for byte the same. Peak memory there: 594 MB (dev2), 372 MB (dev3).
  Full Python harvest on dev20 with dev3: peak 4,010 MB, completed.
- report.json has a new field, framework: the name and version of the Plan42
  package that made the tables (from its integration.json; the directory
  name when there is none). Tables made before Plan42 0.1-dev20 hold wrong
  lifts of some loops and of variadic parameters; this field lets a consumer
  tell which release made a table. Tables from dev2 and earlier do not have it.
- Not done: the C include paths (gaps article, G11). The cluster trees are
  still objects, so memory still grows with the number of clusters.
- tests/test_p42h.rex: 52 checks (4 new).
- Architecture: Tom Dyer. Code: Claude (Fable 5.2), on dev2 by Claude (Opus 5.5).
  Written by: Claude (Fable 5.2).

## 0.1-dev4 (23 Dec 2026)

- Fault: 408 of the 707 C files of the 12 pinned C targets gave parse
  errors (12,525) with the default include path: headers outside the
  harvested scope (musl's src/internal), and headers a target's build
  writes (musl's bits/alltypes.h, jansson's jansson_config.h). After an
  error the parser guesses types; Plan42 0.1-dev17 to dev20 lifted the
  guesses. Plan42 0.1-dev21 keeps them raw; this release gives the parser
  what it needs instead.
- data/c_support.json and src/P42hCSupport.cls: per target, paths to check
  out beside the scope (headers only; never harvested), include path,
  defines, C standard, parser arguments, and generated headers. A
  generated header is written by this package (recipes: text, version,
  musl-alltypes, musl-syscall); nothing from a target is run. musl-math:
  250 of 392 files with errors before, 35 after (inline assembly).
- Every record of patterns.jsonl, samples.jsonl and normalised.jsonl
  carries framework: the Plan42 release that made it (gap G13).
- report.json: c_support (the file used), c_support_targets,
  files_with_parse_errors, parse_errors.
- tests/test_p42h.rex: 67 checks (14 new).
- Architecture: Tom Dyer. Code: Claude (Fable 5.2); tests corrected and
  records by Claude (Opus 5.5). Written by: Claude (Opus 5.5).

## 0.1-dev5 (23 Dec 2026)

- Fault, in every release before this one: ooRexx's json.cls reads \uXXXX
  below 0100 as one Latin-1 byte (not UTF-8), and keeps \uXXXX from 0100 up
  as the six characters \uXXXX, which encode again as \\uXXXX. The front
  ends write JSON with ASCII escapes (Python's default), so every non-ASCII
  character of a harvested string was changed. In the first dev21 C harvest
  29 lines of samples.jsonl were not UTF-8 and 11 records held a literal
  \uXXXX; the dev20 and dev9 tables have 6 to 17 such records each.
- Repair: P42hJson~parse turns every \uXXXX from 0080 up, and surrogate
  pairs, into UTF-8 bytes before json.cls reads the text. A lone surrogate
  becomes U+FFFD; report.json counts them (json_lone_surrogates_replaced).
  json.cls is not changed: it ships with ooRexx.
- A sample whose source text is not UTF-8 is skipped and counted
  (samples_not_utf8): a JSONL line must be UTF-8. No target file today is.
- tests/test_p42h.rex: 76 checks (9 new, T9).
- Architecture: Tom Dyer. Code and writing: Claude (Opus 5.5).

## 0.1-dev6 (24 Dec 2026)

- Behaviour check (gap G15): P42hBehaviour.cls and bin/p42h_behaviour.rex.
  For each Python target it copies the pinned checkout twice, lowers every
  library module of one copy through py2plan42 and plan42c --target
  python3, runs the target's own tests (pytest, which also runs unittest
  cases) on both, and reports each test that passes on the source and not on
  the lowering. Attribution: each lowered module alone in a copy of the
  source, running only the differing tests. A test that fails again on a
  second run of the source is dropped as unstable. Failed subtests count; a
  parametrised id holding the copy's path is compared without it; compiled
  caches are not carried between copies.
- data/behaviour_support.json: click without its stress tests, csvkit with
  its examples checked out (test data), structlog with
  --import-mode=importlib; pytest and frictionless-py skipped (only part of
  the package is in the scope, or the scope is not a package).
- Found in Plan42 dev21 (python3 lowering, all silent): eleven faults, in
  sphere plan42-experiment BUG-022 to BUG-029; repaired in Plan42 dev22. On
  dev22 every test that passes on the source passes on the lowering in all
  nine third-party targets (tomli, tenacity, more-itertools, click,
  dateutil, requests, structlog, csvkit, pyyaml). The CPython stdlib targets
  are not checked: their tests need test.support, and their pinned commit is
  newer than the interpreter.
- Fault of this package found in development: a pytest message under 300
  characters was padded with blanks to 300 (left() pads).
- tests/test_p42h.rex: 89 checks (13 new, T9 behaviour).
- Architecture: Tom Dyer. Code and writing: Claude (Opus 5.5).

## 0.1-dev7 (24 Dec 2026)

- CPython runner for the behaviour check (P42hBehaviour~cpythonTarget,
  option cpython=): an interpreter built from the targets' pinned commit
  runs CPython's own tests with unittest -v. The two copies hold only the
  scope's library files at their paths in the tree, and Lib of a copy goes on
  PYTHONPATH, ahead of the standard library. The source run uses a copy as
  well, so the overlay is tested; a planted fault in the lowered textwrap.py
  fails 10 of its tests. The front end reads these modules with the same
  interpreter (3.15's lazy import: argparse.py and hashlib.py had never
  lifted).
- parseUnittest: results after a docstring line or printed output, skips,
  expected failures, failed subtests, and doctests ("Doctest: name"). A
  doctest cannot be named to unittest, so a recheck or an attribution that
  involves one runs the target's whole test modules.
- data/behaviour_support.json: the eight CPython targets, with their test
  modules (hashlib with test_hmac and test_base64; statistics with
  test_fractions).
- The command shown in the logs and the shared compare step (P42hBehaviour~
  compare) serve both runners.
- Found in Plan42 dev22 (python3 lowering, all silent): 467 of the 3,814
  CPython tests that pass on the source failed on the lowering; repaired in
  Plan42 dev23 (sphere plan42-experiment BUG-030 to BUG-037). On dev23, 0 of
  15,361 tests across all 17 checked targets.
- tests/test_p42h.rex: 100 checks (11 new, T10).
- Architecture: Tom Dyer. Code and writing: Claude (Opus 5.5).

## 0.1-dev8 (24 Dec 2026)

- C witness (P42hCWitness.cls, bin/p42h_cwitness.rex): a corpus in the
  format of ChatGPT's Rexxmas C interpreter (manifest.tsv: file, RETURN with
  the value main returns or REFUSE with a category) through Plan42's C
  route. Each case is wrapped as the interpreter's native_oracle.sh does it
  (main renamed by the macro, a main that prints the whole value); the host
  compiler builds and runs it; c2plan42 lifts it; each target runs its
  lowering; outcomes are same, refused, stopped with an error, WRONG, C does
  not compile, timeout (REFUSE cases: refused, stopped with an error, value,
  nothing printed). cinterp= adds the interpreter's own opinion. Progress
  through P42hLogging; cwitness.json; exit 1 on a fault in a defined case.
- Found in Plan42 dev23: 127 faults in the 137 defined cases across python3,
  ooRexx, Classic Rexx and C; repaired in Plan42 dev24 (none left).
- tests/test_p42h.rex: 115 checks (15 new, T11).
- Architecture: Tom Dyer. Code and writing: Claude (Opus 5.5). Corpus and
  its format: ChatGPT.

## 0.1-dev9 (2026-12-24, Claude (Opus 5.5), plan42-harvest chat; architecture Tom Dyer)

- P42hFrontEnd 0.1-dev9: `readSpec` reads a front end's JSON under SIGNAL ON
  SYNTAX. JSON the harvest cannot read is that file's front-end failure, with
  the parser's message; it no longer ends the run. Found on 24 Dec 2026: a
  c2plan42 0.11 candidate wrote `Infinity` for musl's `0x1p10000L`, and the C
  harvest stopped on file 125 of 703 (c2plan42 0.11 as released refuses that
  literal and writes JSON with allow_nan=False).
- Test T12 (4 checks): 119 checks in all.
- Architecture: Tom Dyer. Coding: Claude (Opus 5.5). Written by: Claude (Opus 5.5).
