# NoSQLServer columnar v0.93-dev4: SQL executor compatibility, r13938 / Grid candidate

This **source-only** estate submission supersedes dev2/dev3 candidates for future qualification. It does NOT modify production database installations.

## Defect fixed

The canonical `NoSQLServerSQL~executeSelect` method invokes `self~engine~queryPatternLog~record(...)` after a successful predicate selection. The columnar engine had `queryLog` as an attribute but did not implement the required `queryPatternLog` method. This was a real engine-interface mismatch capable of producing the 10 December host `SQL status` failure. Dev4 adds the public method returning the selected engine's log. The new forcing smoke checks the method and records an event.

The fix is a source-level diagnosis; the historical SQL failure is not considered resolved until Autobuilder runs `tests/v093_columnar_smoke.rex` with the real NoSQLServer class and emits PASS.

## Functionality

- Single logical NoSQLServer table with ROW, COLUMN, AUTO layouts.
- Immutable versioned columnar generations and late projection of selected physical chunks.
- Adaptive plain, RLE and per-segment dictionary encoding, including NULL/octet fidelity and hostile-frame rejection.
- Existing SQL semantics remain in `NoSQLServerSQL`, not a second parser.
- Grid emulator JOB uses `NoSQLColumnarEngine~selectColumnar` on actual rows, then returns independently additive count/sum; 120-row fixture expectation 60 matches, 3660 sum. Emulator scenario requests UK-RESIDENT data, kills a live MI and checks no UK data on a US MI.

## Strict qualification

`sh run_tests.sh` requires `ALCHEMY_REPO_ROOT`, real `NoSQLServer.cls`, Alchemy Objects 0.8/Crypto 0.8.6, ooRexx interpreter/compiler, and Grid emulator v0.1-dev17. Runs source compilation, actual sparse/encoding/SQL tests, the new SQL engine compatibility forcing test, standalone JOB, then true emulator scenario with an induced failure. It does NOT insert stand-ins on REXX_PATH for real-stack tests.

Local supplied r13938: dev3 extension/codec/segment smoke PASS with test-only stubs; dev4 queryPatternLog forcing smoke PASS with the same interpreter. Real SQL, true emulator and SQLPort durability remain UNQUALIFIED until independently verified in the estate.

No persistent SQLPort WAL, concurrency, recovery, cost-based planner or benchmark certification from this increment.

Architecture: user. Coding: ChatGPT. Exact Autobuilder receipt is required for acceptance.
