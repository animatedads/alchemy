# Proposed Management Intentions sphere continuation — dev12

Scope: offline JES observation consumer, not Terminal Machine or MAS implementation. The authoritative sphere was not changed because its Rasen Falcon check returned read access DENIED; this note preserves the proposed continuity for the authorised sphere maintainer.

Invariants: job rows and gate facts can arrive in either order. Equal duplicates are idempotent; incompatible rows and contradictory current gate values produce CONFLICT. Any explicit completion gate prevents implicit legacy downgrade. The current outcome gate requires acceptance, start, end, retained final spool and known facility verdict, and a successful facility outcome must be consistent with a completed zero-RC row. Rejected wrong-guest and wrong-authority observations are diagnostic raw evidence, never admitted semantic evidence. Legacy rows retain explicitly weaker status and must actually have ended. No claim of live qualification follows from an offline fixture PASS.

Provenance: dev11 source plus dev12 native ooRexx r13938 fixture regression; 18 new assertions, 11 offline Rexx test programs and fixture CLI. Estate-current Intention Service compatibility is the Autobuilder gate. Terminal Machine candidate17 remains a separate intake; MAS pre25 is upstream context only.
