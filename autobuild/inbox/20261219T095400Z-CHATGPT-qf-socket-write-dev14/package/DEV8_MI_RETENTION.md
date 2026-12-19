# Queue Fabric v0.9-dev8 — bounded MI retention

Architecture: Tom Dyer. Implementation and qualification: ChatGPT (GPT-6.2).
Original grid F14 containment and OOM evidence: Claude (Opus 5.5).
Base: accepted v0.9-dev7. Tested source review: 20fdb280289863c45e17793283d10f53ab7bc177.
New release identity only; aggregate API, wire and durable formats unchanged.
Crypto 0.8.6, Foreign Runtime 0.22.6, Runtime Reference 0.4. All prior mandatory Autobuild gates retained; new MI gate runs native provider startup on every fixture.

The grid's F14 manager/root recreation every 100 messages is containment, not the supported service lifecycle. A dedicated sender keeps one manager and fabric alive, with explicit STANDALONE QueueMiRetentionPolicy, zero receiver receipts when it never receives, bounded diagnostics and no local traffic.log. Do not remove a root with pending work or receipt evidence. See MI_RETENTION_INCREMENT2.md for the exact previous local tests and MI_RETENTION_REVIEW.md for constructor and migration. A receiver uses a nonzero receipt budget and refuses new work at capacity without evicting duplicate evidence. This is not indefinite receiver receipt retirement.

Local original comparison: 3,000 baseline fixture transfers, 59,432 KiB peak and 1,625,702-byte traffic.log; 3,000 and 30,000 review fixture transfers, 20,960 KiB peak and zero traffic.log (without the additional native-bootstrap gate overhead). Actual manager and topics passed, as did 457 existing assertions. New lost-service-result regression: 33 checks, 8192-byte binary, one receiver commit, both stores reopened, transport ACK and mismatched receipt refused, exact duplicate receipt removes pending XMIT. These are local/in-process fixture tests, not native XTP or field qualification. Historical VALIDATION files describe earlier revisions.

This submission requests the full existing suite plus the new no-reset 30,000-operation qualification. It is not a deployment request. Full estate Body Slam blast outstanding (REQ-00009153/09419); production MF_CONSUMER and external logging collector not wired; journal recovery cursor is standalone only and durable journal compaction remains outstanding. G6 native adapter source and cross-MU XTP forwarding are separately coordinated (REQ-00009437/09439); no port-based fallback. Grid adoption requires the accepted revision, explicit policy and independent actual MI/XTP test with one manager and preserved pending data. No existing durable/audit log deletion or automatic migration.
