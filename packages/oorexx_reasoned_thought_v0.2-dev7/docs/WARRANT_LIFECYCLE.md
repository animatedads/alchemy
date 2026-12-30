# Host-owned warrant lifecycle

Architecture: Tom Dyer. Coding: ChatGPT. Additive successor of accepted dev4 (tree c414adaecc44ee7dfdc34a5df70649dd24750079). Retains all judgment-anchor and Grid launcher tests.

WarrantLifecycle uses EvidenceAdmissionAudit unchanged. Its constructor accepts the ten-field grant inventory and a separate array of triples [warrant ID, exact proposition text, revision token]. Each warrant must have exactly one binding. The trusted host provides a live claim snapshot [target ID, exact proposition text, revision token] to consume. A revision token identifies the host's complete claim policy, including thresholds and accepted scope. It is not computed or authenticated here.

consume first matches the grants, then checks every bound claim and all lifecycle states. Only after the whole batch passes does it mark those records consumed and return detached approved grant records. A repeated use within this instance is refused. withdraw marks the warrant withdrawn without erasing its consumption history. inspect returns a detached state snapshot [warrant ID, claim text, revision token, consumed, withdrawn]. Reuse of a target ID with altered meaning or revision is not permitted through this path. The host must not reuse a revision token for a different policy.

This is a process-local, host-owned ledger, not a security sandbox or a durable authority service. No cross-instance or restart replay prevention is asserted; withdrawal is not a proof of falsity and does not automatically retract already-admitted grounds. Host must supply consistent snapshots, control concurrent mutation and raw API access, authenticate grants, and coordinate consumption with projection and durable state. If projection fails after consume, recover through a host-owned receipt/reconciliation mechanism, not blind replay. No ThoughtNetwork or consumer migration is included. Exact text comparison intentionally treats even editorial rewrites as requiring a new host binding unless a future reviewed equivalence mechanism is introduced.

Native unit qualification: 25/25 on r13196 and r13938; accepted EvidenceAdmissionAudit blob c301325e943f6d442771232446f64fad7a34cc02. Full estate regression remains separate, including the existing Grid launcher transport-only test (not an emulator scenario).

## Batch withdrawal

withdrawBatch accepts a nonempty dense array of distinct exact warrant IDs.
Unknown, duplicate or malformed IDs reject the whole batch without mutation.
Successful calls return ordered detached inspection snapshots. Previously
withdrawn warrants remain withdrawn and consumed flags are preserved. Repeating
a batch is idempotent within this instance. This operation does not retract
projected grounds or authenticate the caller. The host must reconcile affected
projections and persist changes under its own transaction and recovery rules.
