# dev10 — 2026-12-20

- Added end-to-end guarded regional answer checks against real compiled views for IPv4 UK and IPv6 US source ranges.
- Verified exact selected A answers and that the UDP guard admitted both without TC truncation.

# dev9 — 2026-12-19

- Routed guarded UDP replies through `answerFrom` so the client source address reaches the geo view.
- Added IPv4/IPv6 source propagation assertions; retained the UDP guard and TC fallback checks.

# dev8 — 2026-12-18

- Added `DnsGuardedUdpResponder`, a single UDP adapter seam that composes the active-view answer with mandatory worker-local response guarding.
- Added composed-path assertions for ordinary answers, TC fallback and guard telemetry.
- No production listener or estate ingress is claimed; adapters must supply transport-observed source and monotonic time.

# dev7 — 2026-12-08

- Compiled dual-family source-prefix policy and explicit BLOCK/DEFAULT.
- Immutable regional DNSSEC views, fenced route-only deployment switch.
- A/AAAA/CNAME replacement preparation, protected monitor ingress seam.
- Synthetic lookup benchmark and real loopback peer routing.

# dev6 — 2026-12-08

- Estate Jobs dev3 and draft stage 3 review against accepted sources.
- Lease/digest-bound complete-zone signing kernel and independent staged-result
  preflight (source records, lease, base, signatures and current time).
- Generation-qualified expiry ticket; stale timer cannot withdraw replacement.
- No job scheduler, key custody, actual stage 3 adapter or live changes.
- Isolated test evidence and exact outstanding gates in docs/ESTATE_JOBS.md.

# dev5 — 2026-12-07

- DNSSEC signed leaf-zone compiler, independently verified P-256 signatures.
- Flat NSEC interval selection and NSEC3 bounded hash-ring denial.
- Offline ooRexx signature reuse and denial-chain generation through a signer capability.
- Signed active-view injection, expiry horizon and explicit downgrade rejection.
- Optional isolated lab native crypto adapters, no private key persisted.
- Independent Unbound validation of both externally signed and ooRexx-generated zones.
- Scope and production integration gates in docs/DNSSEC.md.

# dev4 — 2026-12-07
- Preserve exact dev2 and dev3 artifacts and benchmark modes. Record independent
  ED209M dnsperf evidence REQ-00008335 with historical dependency caveat.
- Transport-neutral bounded ooRexx TCP framing: monotonic absolute per-frame
  deadline, total session lifetime, complete-write deadline and query cap.
- Isolated deadline adapter and dual-stack loopback tests including actual
  TCP4 send backpressure; no new production-provider dependency.
- Factorial UDP4 receive-path/buffer probe with byte checks and per-socket
  kernel drop measurements, no shared provider or global sysctl changes.

# dev3 — 2026-12-07
- Compiler-only conservative amplification bounds; detached active report.
- Bounded worker-local UDP prefix and aggregate response budgets, weighted
  by DNS payload bytes; safe collision sharing, no source churn eviction.
- Ratio clamp via TC plus full TCP retry; opt-in guarded UDP4/UDP6 lab mode.
- ooRexx guarded socket client; local three-worker real-socket CNAME and ACME
  convergence witness with persistence failure and retry.
- Attribution corrected: architecture Tom Dyer; code and writing ChatGPT.
- dev2 artifact remains unchanged for independent dnsperf qualification.

# dev2 — 2026-12-05
- UDP6/TCP6 actual lab qualification, native IPv6 address retention, four
  concurrent listeners with one numeric port; exact historical dependencies.
- Full explicit IANA named-type disposition; generic data codepoints and
  RFC 3597 unchanged RDATA, mnemonic and TYPE-number insertion.
- Common type structural validators, typed array encoder, IPv6 literals,
  multi-string TXT, multi-MX and certificate/service records.
- IPv4/IPv6 reverse PTR zones and systematic inventory tests.
- Preserve no-recursion and no-query-time hierarchy/storage access.
- DNSSEC and DNAME explicit exact data lab gate; no false full zone claim.

# dev1
- Exact authoritative RRset, negative response, EDNS, UDP/TCP loopback,
  immutable zone, LDAP/quorum/Auth/durable emergency seams and tests.
