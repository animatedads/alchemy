# BundySlam v0.2.2 — estate readiness, store dialect isolation, Autobuilder repairs

Authoritative architecture: Tom Dyer. This increment: ChatGPT, 12 December 2026.

## Why the previous submissions failed

- v0.2 receipt `20261031T001531Z-CHATGPT-bundyslam-v02-8ab4be` = ERROR, even though its test was PASS: `publish.tree.source must be a directory`. The directory had been unpacked in the test sandbox, not committed in the package root.
- v0.2.1 receipt `20261031T192100Z-CHATGPT-bundyslam-v021-cont-a3c81d` = FAIL, script aborted on `sed: ... unknown option to s` (unescaped slash inside a slash-delimited replacement).
- v0.2.2 commits **the complete unpacked source tree as the submitted package**. `integration.json` uses `publish.tree.source='.'` and does not mutate the package during tests. No unpack/sed/patch step is required by the receiver.

## Unique SLAM shape identity

The actual `SlamStore.shape` schema has `canon TEXT NOT NULL UNIQUE` and `shapeId(kind,family,canon)` uses canon for cache+lookup. Previously `BUNDY.CARD.CONTINUATION` had identical canonical text across MVS-3.8J and zOS-modern even when family differed, so the two dialects silently shared one learning node and one PRIOR edge. The bridge now uses `BUNDY.JCL.<dialect>.CARD.<kind>` and `BUNDY.JCL.<dialect>.STATEMENT.<OP>`, with distinct START/END markers per dialect, and refuses unsupported profiles. No migration of existing shape rows is attempted. Prior-only evidence remains prior-only. Ten new cross-dialect bridge assertions cover this; 19/19 local spy tests PASS.

## Estate grid emulator workload

`emulator/BundySlamGridJob.cls` implements the grid's standard non-durable partitioned job contract `init(data,rows)`, `steps`, `zero`, `add`, `compute(k)`, `report`. It is a **read-only** parser and contains no JES, file writes, external commands, socket traffic or destructive utility execution. `compute(k)` reconstructs the prefix from physical card one every time, rather than relying on a mutable in-memory cursor that may be lost during MI failover, and checks exact round-trip bytes and zero observed parser diagnostics. It returns the same integer on repeated calls. None of this is a JES correctness test.

`emulator/run_grid.sh` stages the scenario/job/deck into its own temporary directory and invokes the **existing** estate `rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator`. The scenario uses UK-resident placement, 3 voting MUs, 2 MIs, one live-MI kill at step 4, backup promotion, `EXPECT PASS`, split-brain audit zero, and foreign-zone data audit zero. It does not mutate the estate repository, send JCL to Hercules, or touch any real dataset. `BundySlam.cls` is granted as a dependency through the documented `grant=BundySlam.cls` interface. The test returns failure if the emulator is missing. Autobuilder may mark it FAIL if dependencies are absent; do not re-label this PASS.

## Local qualification / acceptance hold

Local test platform: uploaded `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb`, extracted into an isolated path. `REXX` and `LD_LIBRARY_PATH` explicitly pointed at that interpreter and its library. `sh run_qualification.sh`:

- 176/176 physical card and statement checks — PASS.
- 19/19 SLAM Store contract spy and dialect-isolation checks — PASS.
- 5/5 deterministic grid-job direct checks — PASS, 7 partitions from 32 physical cards.
- 7/7 corpus acquisition audit checks — PASS.
- Three user-supplied source decks read-only, no submitted jobs — unchanged.

The actual grid scenario has NOT been executed in this isolated workspace; its estate-backed acceptance must be decided by the second Autobuilder test. The real `SlamStore`/RexxSQL SQLite integration remains NOT_RUN, as does live JES/Hercules validation. No success claim is made for these gates until an exact run/receipt demonstrates it.
