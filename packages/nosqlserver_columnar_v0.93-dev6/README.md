# NoSQLServer columnar v0.93-dev6: SQLPort completeness before publication

Source-only Autobuilder candidate. This is NoSQLServer columnar development, not a replacement for row authority and not a production migration.

The prior SQLPort published an active generation without independently checking whether every staged column segment was present and decoded to the expected row count. The new `NoSQLColumnarSQLPort~verifyStaged` re-reads all expected chunks through the physical port and checks decoded row counts, including the shorter final chunk. Missing chunks, truncated chunks, invalid codecs and duplicate case-insensitive physical column identifiers fail before the single manifest SQL statement. SQLPort versions, chunk ordinals and cardinality numbers are validated as bounded decimal integers before interpolation into SQL.

**Evidence:** on the supplied real ooRexx 5.3.0 r13938, the extension compiled, the existing segment/layout smoke passed and `v093_columnar_sqlport_stage_smoke.rex` passed. That forcing test calls the actual SQLPort publication method with a tiny fake SQL backend, and verifies missing/truncated/corrupt stages never reach its manifest. The *unmodified* SQLPort fails the same test at the deliberately missing chunk: this is a true negative control. This does **not** certify SQLite or another persistent backend.

The inherited strict `run_tests.sh` still compiles real NoSQLServer and executes the real SQL, codec, Grid JOB, explicit MI grants, UK residency, forced failover and scenario grammar tests. No stand-ins are included in the real stack's REXX_PATH. The publication tree is versioned `packages/nosqlserver_columnar_v0.93-dev6`, pending a PASS Autobuilder receipt.

Limits: no full SQLPort WAL/concurrency/crash-retry/GC qualification, no production deployment or timed benchmark, and no multiwriter snapshot guarantee. Orphaned failed generation staging requires a reader-aware cleanup/retry design.

Architecture: user. Coding/tests: ChatGPT. Git intake via Alchemy Autobuilder.
