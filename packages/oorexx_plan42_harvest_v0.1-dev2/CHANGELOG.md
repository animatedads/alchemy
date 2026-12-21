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

