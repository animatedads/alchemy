# RexxOS DNS — v0.1-dev10
**Minimal authoritative, memory-resident DNS responder. Not a resolver.**  
Architecture: Tom Dyer. Implementation: ChatGPT. Documentation: ChatGPT.
Lane: `rexxos-dns`. Qualification: isolated development container, 8 Dec 2026.

## dev10 increment — end-to-end regional reply evidence

- Extended the real geo-generation process test to send IPv4 UK and IPv6 US
  queries through `DnsGuardedUdpResponder`, `DnsActiveView~answerFrom`, compiled
  regional views and the production UDP policy class. It checks distinct exact
  A answers and confirms both passed the guard without truncation.

## dev9 increment — geo-aware guarded UDP path

- The listener-facing responder now passes transport-observed source family and
  address to `DnsActiveView~answerFrom`, preserving compiled source-location
  routing before applying UDP amplification and rate guards. IPv4 and IPv6
  source propagation are covered by the responder contract assertions.
- This still defines the adapter seam; accepted estate socket-provider wiring
  and source-address provenance remain deployment gates.

## dev8 increment — guarded UDP listener seam

- Added `DnsGuardedUdpResponder` as the listener-facing UDP call: it obtains
  one active-view answer and always passes it through the worker-local guard.
  Transport adapters provide the source family/address and monotonic time from
  the receive path. The responder is an adapter seam; no production listener,
  SocketProvider closure, or live ingress is claimed.
- The existing compiler audit reports the zone's conservative maximum
  response/query payload ratio for UDP512, EDNS UDP1232 and TCP. The guard
  caps UDP amplification with TC fallback and per-prefix plus aggregate budgets.
- Benchmark figures remain explicitly labelled as in-process or loopback;
  none is a production socket throughput claim.

## dev7 increment — source-policy DNS and rapid repoint

- Single compiled IPv4/IPv6 longest-prefix interval table; BLOCK overrides
  any nested allow. Explicit DEFAULT, source address only, no ECS or recursion.
- Complete immutable regional deployment views; route-only switch reuses
  compiled material and prevalidated DNSSEC signatures (NSEC or NSEC3).
- Fenced repoint command, credential-bound client and optional protected
  estate surface; actual CAS/quorum/nudge remain host responsibilities.
- New A/AAAA/CNAME targets can be prepared off-path and handed to dev6
  signing and preflight. Actual peer-selected UDP/TCP4/6 lab witness.
- See [GEO_REPOINT](docs/GEO_REPOINT.md), tests and evidence.

## dev6 increment — Estate Jobs signing preparation

- Signed generation job kernel is off-path and lease/digest-bound; no
  signer, scheduler, Queue Fabric or LDAP on serving path.
- Separate public-key-only result preflight verifies exact ordinary RR
  equality, the pinned key, signature window, current base and current lease.
  Validly signed but unauthorized data is refused.
- Per-generation expiry tickets prevent delayed timers withdrawing a newer
  active view; uncertain time on a matching view fails closed.
- Accepted Estate Jobs dev3 and draft stage 3 contract reviewed at main
  06faac695e159e1d4560da9b034db00e869a5e2a. Queue Fabric dev6 transport
  defects and not-yet-accepted EstateApp API remain integration gates.
  No shadow scheduler or unqualified framework substitute.
- See [Estate Jobs](docs/ESTATE_JOBS.md) and validation evidence.

## dev5 increment — offline signing, NSEC and NSEC3

- Optional signed leaf-zone compiler and immutable serving snapshot. Ordinary
  positive and DO-clear queries perform exact lookup; signed positive answers
  are prebuilt; no query-time signature generation or verification.
- NSEC: flat ordered predecessor/closest-encloser index and prebuilt proofs.
  NSEC3: SHA-1, no salt, zero extra iterations, no opt-out; known-name proofs
  are prebuilt, unknown-name proof selection uses at most two hashes.
- Incremental signing through a separate opaque signing capability; all
  affected RRsets and denial-chain changes signed before publication, unchanged
  signatures reused only after cryptographic verification. Workers receive
  public material only and independently check all RRsets against a pinned key.
- Isolated Unbound 1.26.2 validation of both independent and ooRexx-generated
  signed zones over IPv4/IPv6 UDP/TCP. Signed profile deliberately restricted
  to the RR types and single ECDSA P-256 CSK in [DNSSEC](docs/DNSSEC.md).
- Signed generation compiler plugs into the existing durable-before-memory
  active view, exports an expiry horizon, refuses unsigned downgrade. Real
  authority, time service, expiry scheduling, key management and accepted
  crypto provider still require estate integration. No production private
  key or new production native dependency.

## dev4 increment — bounded TCP and IPv4 receive-path diagnosis

- ED209M independently qualified the unchanged dev2 baseline in REQ-00008335:
  5,000 UDP4, 19,975 TCP4, 19,974 UDP6 and 19,958 TCP6 completed queries/s
  at the reported 120-second targets. UDP6 lost 0.032%; other transports
  at those targets lost none. UDP4 escalation recorded 540 kernel receive
  buffer errors. This is historical loopback evidence, not dev4 throughput.
- Transport-independent ooRexx TCP session contract with absolute monotonic
  per-frame and whole-session deadlines, query count cap, bounded frame size,
  and deadline-aware complete writes. With DnsActiveView, each frame uses
  the current immutable generation, including withdrawal on an existing
  connection. No changes to packet engine or raw
  dev2/dev3 benchmark modes.
- Separate loopback-only Linux deadline bridge demonstrates the contract on
  actual TCP4/TCP6 provider-owned sockets; one accepted connection per worker,
  backlog 8. Not an accepted production provider or event-runtime pool.
- Controlled UDP4 comparison isolates provider select/method dispatch
  from the same stock RxSock receive/send path, and independently varies
  per-socket receive buffer with actual kernel drops and byte-exact replies.
  No edits to estate SocketProvider, system-wide socket limits or firewalls.
- See [transport qualification](docs/TRANSPORT_BOUNDS.md), validation and raw
  evidence. Production estate dependency closure and control integration
  still outstanding.

## dev3 increment — bounded UDP and generation convergence

- Snapshot compilation now reports conservative worst-case DNS payload
  amplification for 512-byte UDP, 1232-byte EDNS UDP and TCP; no additional
  scan or allocation in the query engine. The report is detached from the
  immutable snapshot and available on the active generation.
- Optional worker-local UDP response guard with fixed memory: IPv4 /24,
  IPv6 /64 (including mapped IPv4 normalization), per-prefix and aggregate
  weighted credit budgets, no collision eviction/reset, drop on exhaustion,
  TC=1 with empty answer/authority when a reply exceeds the configured
  amplification ratio. TCP remains available for the complete answer.
- Three independent local views and three concurrent real UDP4 loopback
  workers exercised CNAME flips, ACME TXT addition/removal, a failed durable
  install and retry, and 100 publish-to-last-actual-wire-answer trials.
  These are local controlled witnesses, **not live LDAP or estate MI latency**.
- New guarded dual-stack socket witness is ooRexx. The original Python
  fixture generator and independent socket clients remain test-only, to
  retain independent byte-level regression evidence; Python is not installed
  or invoked by any server, guard, compiler or control-plane path.
- Original dev2 remains frozen for independent DNS-OARC dnsperf request
  REQ-00008273 / REQ-00008305; results now recorded in REQ-00008335.
- See [amplification and UDP policy](docs/AMPLIFICATION.md) and
  [validation](VALIDATION.txt). Raw and guarded process-local benchmark
  numbers are not socket/production throughput.

## dev2 functionality retained

- Real IPv4 and IPv6, both UDP and TCP; no change to the packet engine for
  address family. Native IPv6 adapter provenance and lab dependency caveat
  are in [IPv6 qualification](docs/IPV6.md).
- 101 IANA named RR codes mapped, including deprecated and meta assignments
  so their disposition is explicit, rather than silently missing. See
  [complete RR inventory](docs/RR_TYPE_INVENTORY.tsv).
- RFC 3597 transparent uncompressed opaque RDATA for ordinary unknown or
  private-use data TYPEs; no new server code required for a future data RR.
  Reserved and meta/query type codes are deliberately refused.
- Structural verification of common types in the snapshot compiler and a
  typed control-plane encoder. TXT stores the complete sequence of counted
  octet strings (not a single field); MX preserves 16-bit preference and
  exchange; all RRsets support multiple RRs and consistent TTLs.
- A/AAAA/PTR, SOA/NS/CNAME, MX/TXT (SPF, DKIM, DMARC), SRV/NAPTR,
  CAA/TLSA/SMIMEA/SSHFP, SVCB/HTTPS, URI, HINFO, RP, MINFO, LOC, AFSDB, RT,
  KX, L32/L64/NID/LP/EUI, many additional names and type codes.
- Gated lab-only exact RR data qualification of records requiring
  additional DNS semantics (DNAME, DNSSEC signing/authenticated denial,
  delegation extensions). The default unsigned compiler continues to reject
  these semantics; dev5 has a separate, explicitly configured signed leaf-zone
  compiler. No DNAME-synthesis claim.
- Forward and reverse IPv4 and IPv6 zone fixtures and multi-record MX,
  multi-string TXT, and long DKIM test vectors.

## Serving policy — keep the anti-BIND design

A worker serves one immutable complete zone generation. A packet is parsed,
canonical QNAME checked against exactly one configured zone boundary, then
looked up by full wire name and numeric RR type. Negative answers use a
precomputed owner set, including empty non-terminals. RRsets and negative SOA
are compiled into wire bytes. Query processing does not read disk or LDAP,
contact peers, resolve any name, forward, traverse the DNS hierarchy, or
perform a live alias-target lookup. Memory scales with committed records,
not query history. The optional transport guard maintains a fixed-size
prefix-budget table and one last-peer derived-slot cache, not a DNS cache.

LDAP main/spare, central Auth and quorum, Queue Fabric/XTP nudges, verified
emergency files and a write-before-memory immutable switch are unchanged
from dev1. The live estate integration remains a separate qualification
gate; no mock quorum, fake Auth or live infrastructure changes.

### DNS semantics

| Case | Result |
| --- | --- |
| Known owner/type | NOERROR, AA=1, complete RRset |
| Known CNAME, different data type | CNAME; no target walk |
| Known owner including empty nonterminal, missing type | NOERROR, AA=1, negative SOA |
| Unknown name within complete owned zone | NXDOMAIN, AA=1, negative SOA |
| Outside zone; non-IN; QTYPE/meta/reserved | REFUSED, AA=0 |
| Unsupported opcode (including UPDATE) | NOTIMP |
| Invalid query | FORMERR when safe, drop short/response packets |
| Oversize UDP reply | TC=1; omit whole RRset, TCP retry |
| EDNS version > 0 | BADVERS with EDNS(0) OPT |

RA=0; RD reflected, never performed. UDP 512 bytes without EDNS, capped
at 1232 with EDNS. Question echoed with original wire case. No output
compression in this cut. Positive RRsets are minimal answers, with no
optional glue synthesis. No wildcard, delegated subzone, recursion,
forwarding, DNS UPDATE, AXFR/IXFR or public ingress. DNSSEC is opt-in through
the signed profile; ordinary unsigned behavior is unchanged.
These are policy/semantic boundaries rather than omission of RR data types.
Wildcard/delegation remain future compiled-classification work; the signed
profile implements flat authenticated denial without recursive lookup.
Signing and signing-key custody must remain an estate control-plane concern.

## Record creation interface (ooRexx)

```rexx
records = .array~new
records~append(.DnsRdata~record("www.example.test.","A",300,.array~of("192.0.2.10")))
records~append(.DnsRdata~record("www.example.test.","AAAA",300,.array~of("2001:db8::10")))
records~append(.DnsRdata~record("example.test.","MX",300,.array~of(10,"mail.example.test.")))
records~append(.DnsRdata~record("example.test.","TXT",300,.array~of("v=spf1 -all")))
records~append(.DnsRdata~record("_dmarc.example.test.","TXT",300,.array~of("v=DMARC1; p=reject")))
records~append(.DnsRdata~record("example.test.","CAA",300,.array~of(0,"issue","example.test")))
/* Binary data or future type: exact uncompressed wire RDATA. */
wire = .DnsRdata~encodeOpaque("TYPE65280","0001AABB")
records~append(.DnsRdata~recordWire("lab.example.test.","TYPE65280",300,wire))
::requires "DnsRdata.cls"
```

A complete zone also requires its apex SOA and NS. Snapshot file format:
first line absolute zone name; each subsequent line
`owner type-or-mnemonic TTL hex-RDATA`, where '-' denotes zero-length
RDATA. All domain names are absolute; non-ASCII names should be converted
to IDNA A-labels by the control plane. Wire RDATA must be uncompressed.
This is not a BIND master-file parser. The typed API validates shapes
for the main record families; generic types are opaque and need validation
by the publisher against their own RFCs. See docs/RR_TYPE_INVENTORY.tsv.

## Package map

- DnsTypes.cls: registry names, numeric codes, policy classifications.
- DnsRdata.cls: typed record builder and opaque wire insertion.
- DnsWire.cls / DnsSnapshot.cls: DNS codec / immutable compiled index and compiler-only amplification audit.
- DnsUdpGuard.cls: bounded transport-side UDP response policy.
- dns_audit.rex: control-plane human-readable amplification bound report.
- DnsActiveView.cls / DnsControl.cls: generation and control boundaries;
  LDAP, nudges and emergency snapshots. Optional signed-generation compiler.
- DnsSecSnapshot.cls / DnsSecNames.cls: signed proof compiler and query path.
- DnsSecSigner.cls / DnsSecGenerationCompiler.cls: separate signer and
  verified-generation adapter; no private keys in serving workers.
- dns_lab.rex / dns_lab6.rex / DnsTcpSession.cls: local transport and framing.
- tests/ and fixtures/: byte-exact independent vectors, a registry
  inventory test, combined transport/dual-stack tests, authority/control
  contracts and malformed input.
- DnsBoundedTcpSession.cls: transport-neutral absolute monotonic deadline
  and query-count session contract.
- qualification/: isolated TCP and UDP4 diagnostic listeners and benchmark;
  native/ contains lab-only UDP6 and deadline-stream bridge sources.

## Protocol authorities

IANA DNS Parameters / RR TYPEs (2026-12-03 snapshot);
RFC 1034, 1035, 2308, 3596, 3597, 4033–4035, 5155, 6605, 6840, 6891, 7766, 9276, 9460, 9715.
See [IPv6 transport details](docs/IPV6.md), [estate integration](docs/ESTATE_INTEGRATION.md),
[validation evidence](VALIDATION.txt) and [dependency provenance](DEPENDENCIES.txt).

No public nameservers, records, firewalls, LDAP schema or live MIs were changed.
The default lab UDP mode intentionally remains the raw dev2-style baseline.
Choose UDP-GUARDED explicitly for policy qualification. Neither is approved
for external exposure.
