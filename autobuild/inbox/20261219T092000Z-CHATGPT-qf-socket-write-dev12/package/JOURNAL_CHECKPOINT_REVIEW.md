# Journal checkpoint review (2026-12-10)
Architecture Tom Dyer; implementation and qualification ChatGPT.

## Candidate contract
QueueJournalCompactor~stage(store,destination) scans the strict unprotected MI journal twice using the existing streaming cursor. Destination must be a new .compact-candidate file. Exclusive stopped-store ownership is a precondition. It is not a live writer, not an atomic activation operation, and never modifies the input. Keep the original journal. No protected-store or legacy traffic migration.

The checkpoint retains final pending package rows in recovery order, latest retained publication rows, latest remote interest/revision, original queue/channel/topic definitions and ACLs, and all transfer and distributed publication receipt identities. Completed work is absent. An obsolete TRANSFERACCEPT becomes TRANSFERRECEIPT (transfer ID, package ID, destination queue, original acceptance time, source manager). QFSEQUENCE preserves the highest observed package sequence even when every package has been consumed. Nested committed operations remain in UOWCOMMIT when needed; no outstanding receipt is evicted. Expired newer topic state clears the prior value on recovery. Source writer now checks lineOut and close status.

**Format boundary:** TRANSFERRECEIPT and QFSEQUENCE are new replay tags. Older dev8 readers do not understand them. Do not place a candidate in a running or old-version store, do not copy over queue.journal, and do not deploy this review as dev8. Activation requires a new versioned release, exclusive host ownership, full original and candidate replay equivalence, durable Atomic File publication and no downgrade into a checkpointed root. The existing Atomic File dev1 only has whole-byte publication, not streaming writeWith. No automatic activation or crash-point qualification in this review. Receipt memory retirement and authenticated renewable XTP observation integration are still separate work.

## Exact local evidence
ooRexx 5.3.0 r13938, accepted dev8 base files recovered from Library and checked against Git; Alchemy Objects 0.8 blob b1f589f83aad5d646ee14a5c9d909c8ef2392fe2. All four actual Queue Fabric recovery consumers.
- Repeated 3000 retained UOW history: 14,002,203 -> 6,567 bytes in the earlier checkpoint increment; 0.68s, 26,264 KiB; replay passes.
- Actual distributed-topic restart and 300 more full publications: 1,579 assertions; B journal 3,543,930 -> 161,024 bytes, 301 transfer receipts and 301 publication receipts recovered, no consumed subscriber work restored, latest value preserved. 3.23s total, 34,840 KiB peak (multiple in-process managers, not per-MI).
- Edge fixture: 235 checks, 82,270 -> 14,956 bytes. Backout move, recovered inflight work, high-water sequence, repeat compaction, duplicate transfer, expiry, unknown tag and pre-existing destination refusal.
- Original distributed recovery suite: 66 assertions legacy, 66 strict MI.
- Existing monotonic XTP budget and receipt-gate mock fixtures rerun r13938: 20 + 13 pass. Not a new native XTP carrier qualification.

Existing grid dev25/26 records REQ-00009541/543/9723: 30,000 real XTP dev38 L2 requests acknowledged, 30 lost RESULTs deduplicated, sender stable; receiver memory growth is retained receipt state. No claim to fix receiver RSS, cross-MU H3 or 51-minute receipt capacity. Do not clear the receipts table or expire receipts by age.

Run new tests/test_journal_compaction_distributed.rex and tests/test_journal_compaction_edges.rex with a disposable root and exact accepted dependency closure. Re-run Estate Jobs unchanged idle workload and grid lost-result + compaction + restart, before any promotion.

## dev9 submission
The package identity is now 0.9-dev9; the checkpoint remains staged-only and must not be installed into a live root. Exact versioned manager rerun on r13938: 1,579 distributed assertions and 235 edge assertions passed. The local run used the library Crypto source for graph/queue operations; Autobuild's mandatory native provider test is separately required. Existing 31 gates are unchanged except the release identity expectation; checkpoint and latest-value tests are additional. This is a qualification submission, not production activation.
