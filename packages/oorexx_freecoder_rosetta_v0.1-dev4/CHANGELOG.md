# Changelog

## 0.1-dev4 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

- run.sh and tests/run_tests.sh set LD_LIBRARY_PATH to the Foreign Runtime build folder and
  crypto's native folder, as oorexx_crypto_v0.8.6's integration.json does. dev3 on Tom's PC
  hashed with native ooRexx ("Foreign Runtime not available: SYNTAX rc=98").
- The test now fails unless run.log shows hashing through the Foreign Runtime.

## 0.1-dev3 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

Faults found by Tom's local run of dev2's offline test, both Claude's:
- SysMkDirPath is not in Tom's ooRexx 5.3 (Error 43.1). Replaced by fcMkDirs, one SysMkDir per
  level; tested.
- The fence test compared stripped code with no newline, but extracted code deliberately ends in a
  newline (strip removes blanks, not newlines). The test now expects the newline.

## 0.1-dev2 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

- unittest stage (Tom): a second, separate bridge request writes a unittest file from the Plan42
  and the generated Python; stored, not run, marked as model-written and unverified.
- validate stage (advised by the plan42-harvest chat, REQ-00012509): plan42c.py --validate and
  --compatibility python3 recorded beside each spec, when plan42c= is given.
- dev1 was never qualified: its ALCHEMYTEST form left the estate packages out of "depends".

## 0.1-dev1 (2026-12-18, Claude (Opus 5.5), free-coder chat; architecture Tom Dyer)

First version. Rosetta Code task statements -> Plan42 (Claude Haiku 5.5, cached system prompt)
-> Python (local DeepSeek-Coder 1.3B on the OpenVINO bridge). Stores both; no grading.
Built on the estate Anthropic and OpenAI-compatible providers and the plan42-harvest support
classes. Offline test with fixture tasks and a fake curl.
