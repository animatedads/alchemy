# MI retention review increment 2

Architecture Tom Dyer; implementation and local testing ChatGPT. This remains
review-only, not an accepted release or deployment. Base review d9ababfa.

Recovered Library Queue Fabric dev6 and Alchemy Objects v0.8. Reconstructed
accepted dev7 manager bde6cbd1329f34c0bf49ce3252964695577c2602, review manager
24de0c8c8af6e98688dc0110270b2b46dbc82ff9 and accepted channel source
a5f25854b0a9d279e26d221771ed07276697d968, verifying exact Git blob identities.
AlchemyObject.cls matches b1f589f83aad5d646ee14a5c9d909c8ef2392fe2. Tests used
Linux ooRexx 5.3.0 r13196 and recovered Crypto 0.8.6, not the old 0.8.5 pin.
No native network transport or live host exercised.

Corrected prior regression command-line argument parsing and condition-message
inspection. Actual manager MI retention 3000 messages PASS: 9001 observed,
64 retained, zero residual depth, no traffic.log; durable receiver dedup after
restart, cap denial, no journal mutation on refusal, and archive migration
refusal pass. Peak RSS 21272 KiB in initial run.

Actual channel put/pump fixture with matching receiver receipt, 3000 baseline
messages: 59432 KiB RSS, 9001 events retained, traffic.log 1625702 bytes.
MI review 3000 and 30000 messages: 20960 KiB RSS at both sizes, 64 events
retained, no traffic.log; all transfers completed. Synthetic receipt provider
is not evidence of a remote durable acceptance or XTP qualification.

Increment 2 also bounds local topic and distributed-topic diagnostics; every
window has the configured count and weighted byte limits, not a physical
heap reservation. Each component has its own window, so budgets must include
all instantiated components. Durable store itself refuses appendTraffic when
MI traffic is disabled. Legacy protected logs remain unchanged; existing logs
cannot be silently discarded. Distributed publication receipt admission is
bounded independently of transfer receipt admission. Existing duplicates are
accepted at capacity; new work is released READY without application backout
or fan-out. Recovery refuses an oversized receipt index; no age-based purge.
The manager refuses to invent a receipt if its package could not be restored.

Existing channel, topic, distributed-topic, recovery and multihop suites PASS
85+135+84+66+87 = 457 assertions. New actual MI topic fixture 3000 local
publications plus 3000 direct diagnostic offers PASS, peak 25312 KiB, no
traffic.log, receipt ceiling/duplicate/READY invariants verified. The two
accepted distributed publication receipts occupy 618 bytes of queue.journal.

Standalone read-only strict journal cursor (under tests/mi-journal) has 23/23
assertions at 3000 and 300000 byte-exact 205-byte records, both 19948 KiB RSS;
61,500,000 bytes at the larger size. It is NOT wired into recovery yet. It
requires exclusive store ownership and cannot repair, authenticate or compact
journals. All four actual journal readers (manager, channels, topics,
distributed topics) need streaming adoption together. Writer record admission
and append-before-mutation must be reconciled before enabling a record-size
cap; a cap on append after mutation is unsafe. Protected journal recovery is
unchanged. No silent journal deletion or rotation.

Outstanding: actual MF host allocation/role/zone adapter (MF_CONSUMER still
refused), real Instrumentation Mesh collector, bounded durable journal and
checkpoint, physical heap/RAM filesystem accounting, finite authenticated
receipt retirement and XTP integration. Each receipt cap is containment only.
A permanent receipt cannot be retired by age or by a transport ACK; use an
authenticated stream epoch + monotonically sequenced transfer protocol, durable
sender XMIT acknowledgement, receiver-persisted monotonic retirement fence,
and bounded out-of-order gaps; old replay must not be accepted as new. No
wire or existing record format change in this review.

Do not remove Grid F14 workaround or activate live MI until qualified release
and service-specific adoption; no Autobuild submission in this increment.
