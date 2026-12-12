# NoSQLServer columnar virtual relation v0.93-dev2

**Source-only Autobuild candidate**, based on the latest v0.92-dev1 engine and the unmerged PR #141 columnar implementation. No deployment or production migration is implied by staging.

This package retains the actual NoSQLServerSQL interface, without a substitute parser. The relation is a single logical table over a columnar immutable generation; row authority remains selectable and owns mutation semantics. Source includes `NoSQLServer.cls` with the guarded `selectColumnar` hook and `NoSQLServerColumnar.cls` with ROW / COLUMN / AUTO, sparse late materialisation, a memory port with failure injection and a SQL physical port requiring qualified transactional DDL/DML.

`run_tests.sh` is the Autobuild integration gate. It compiles both real classes, exercises real-table smoke and SQL, tests column projection/layout and memory publication, then runs a genuine Grid emulator scenario using `ColumnarJob` with an induced MI KILL and UK-RESIDENT validation. The emulator job runs the same NoSQL column segment codec as the table.

**Do not substitute tests/standins for NoSQLServer.cls during real execution.** Those files remain only for a reproducible isolated smoke when the estate dependency chain is not present.

Environment is the Alchemy estate Git checkout (read-only) at `ALCHEMY_REPO_ROOT`, ooRexx 5.3.0, Alchemy Objects 0.8 and Crypto 0.8.6. Tests require no internet and create no production tables.

**Known blocker before this submission:** CODEX-PC's 2026-12-10 real-dependency check compiled all files and passed `v093_columnar_segment_layout_smoke.rex`, but `v093_columnar_smoke.rex` failed at SQL result status. This increment adds explicit status/error/message diagnostics and demands end-to-end Autobuild/estate qualification rather than silently treating the isolated test as acceptance. No SQLPort WAL or concurrent-writer certification is claimed.

Architecture: user (Alchemy). Implementation: ChatGPT based on PR #141. Qualification receipt is the authority for integrated PASS/ERROR; Git commit alone is SOURCE_PRESENT.
