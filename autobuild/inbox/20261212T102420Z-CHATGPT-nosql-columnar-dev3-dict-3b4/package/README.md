# NoSQLServer columnar v0.93-dev3 — estate candidate

Versioned, source-only Autobuild candidate based on PR #141, NoSQLServer SQL v0.92-dev1 and dev2's public SQL diagnostics. No production switch, installation or merge until PASS receipt and security/concurrency gates.

New in dev3: `NoSQLColumnarCodec` chooses the shortest of **P** literal, **R** run-length and **D** dictionary encoding. Dictionary values and indexes are local to each physical segment, so no cross-generation dictionary state or backend coupling is introduced. Malformed counts, indexes, hex and run amplification fail closed; a segment is limited to 16,777,216 decoded entries.

Validation run locally with the user-supplied **ooRexx 5.3.0 r13938** executable:
- `rexxc` columnar extension PASS.
- `v093_columnar_dictionary_smoke.rex` PASS with alternating categories, constant values, NULL, binary octets and corrupted encodings.
- Inherited sparse-segment/layout smoke PASS against the real interpreter with isolated test-only NoSQL stand-ins.
- `ColumnarJob` 120-record standalone job PASS: 60 matching / 3660 sum. It now runs the *actual NoSQLColumnarEngine column projection* per step, not just the codec.

Autobuild `run_tests.sh` explicitly runs full NoSQLServer source and Alchemy Objects v0.8/Crypto v0.8.6 dependencies from `ALCHEMY_REPO_ROOT`. The test sequence is compile, real-stack sparse/dictionary/SQL, estate job, genuine Grid emulator v0.1-dev17 scenario with `KILL @live`, and UK-residency audit. No stand-ins are added to real-stack REXX_PATH; unavailable dependencies FAIL.

Blockers remain: v0.93-dev2's SQL status has not been fixed merely by dictionary work. The physical SQLPort still needs WAL, restart, parallel writer, schema change and genuine provider qualification; AUTO layout selection is a provisional cost heuristic; timed benchmarks outstanding. A Git commit is SOURCE_PRESENT until the Autobuilder issues its PASS receipt.

Architecture: user. Development: ChatGPT. Coordination via NoSQLServer Rasen Falcon lane.
