# Geographic DNS and deployment switch (dev7)

Architecture: Tom Dyer. Implementation and documentation: ChatGPT.

## Two planes, one policy table

The control plane builds an immutable, validated set of complete zone views,
and compiles IPv4/IPv6 CIDRs into a single ordered interval table. Longest
prefix wins, except an explicit BLOCK always overrides nested allow prefixes.
Duplicate conflicting classifications fail compilation (a duplicate BLOCK wins).
Unknown addresses use an explicit DEFAULT view. IPv4-mapped IPv6 uses IPv4.
Invalid peer identity fails closed. The actual socket source is the key;
EDNS Client Subnet is neither trusted nor used. This normally classifies the
recursive resolver, not the browser; geography is an approximation (RFC 7871
section 1). No public geo database, remote service, LDAP, signer, health check,
recursive lookup or mutable cache is consulted per packet.

Binary floor lookup in the flattened boundaries is O(log n), independent of
CIDR nesting depth. The selected policy key maps to an immutable snapshot.
Raw socket address bytes can go straight to `answerRaw`; text peer adapters
use `answerFrom`. TCP uses DnsPeerView bound to the accepted socket peer and
takes the current active snapshot per framed query. Do not fall back to the
listener address if the peer cannot be obtained. Existing UDP response budget
and bounded TCP admission/deadlines still apply. Regional routing applies to
all RR types and both transport families; each deployment view is a complete
validated leaf-zone snapshot. No reduced trust for DNSSEC.

## Envelope extension

The estate committed envelope/verifier must bind both fields exactly (plus the
existing zone, epoch, holder, revision, digest and quorum receipt):
* geoMaterial: immutable LF-delimited DNSGEO1 bytes (up to existing 16 MiB
  envelope cap; maximum 256 views); sorted input is not required.
* geoRoutes: detached directory of every effective non-block policy, including
  DEFAULT, to a view ID. No extra, unknown or missing keys. BLOCK is not routable.

Example (abbreviated; complete SOA/NS and leaf-zone records are required):

    DNSGEO1
    PREFIX 4 192.0.2.0/24 UK
    PREFIX 4 198.51.100.0/24 US
    PREFIX 4 203.0.113.0/24 BLOCK
    PREFIX 6 2001:db8:1::/48 UK
    PREFIX 6 2001:db8:2::/48 US
    VIEW UK_PRIMARY
    ... complete wire-hex records ...
    END
    VIEW UK_STANDBY
    ... complete wire-hex records ...
    END
    VIEW US_PRIMARY
    ... complete wire-hex records ...
    END

Route bindings: DEFAULT=UK_PRIMARY, UK=UK_PRIMARY, US=US_PRIMARY.
DNSSEC mode is independently pinned (UNSIGNED, NSEC or NSEC3). Every signed
view must pass the existing pinned-public-key, complete proof chain, signature
and time checks. Retain earliest expiry across *all* views, including standby.
A route-only change reuses the off-path compiled table and signed view objects
only when the exact material bytes and canonical zone match and trusted
clock bounds still fit their validated window. No private operations required.
Changing the list, records or signatures recompiles before durable publication.
The emergency file must include exact authenticated material AND route
bindings/floor; do not treat a separately editable route file as authoritative.

Region map preparation: ingest approved versioned IP-country and cloud/ASN
prefix feeds offline, normalize IPv4/IPv6, review policy and convert to PREFIX
rows. CN/AWS/etc deny becomes BLOCK for the selected source prefixes. No
country or cloud list is bundled or inferred. Use explicit approved DEFAULT
and exclusions according to policy; ordinary allow rows do not override a
BLOCK. A BLOCK returns DNS REFUSED without AA, answer, denial proof or
recursion; do not synthesize an NXDOMAIN or sign a lie. Blocking a source
resolver can affect unrelated clients using it; a DNS source policy is not
a firewall, identity check or conclusive geographic access control. The
authoritative-only server already refuses out-of-zone questions including
unhosted .cn names. It does not filter the entire internet.

## Rapid monitor command

The monitor holds only a credential-bound SecuredIngress from
ApplicationAuthorization.session; executable class DnsRepointClient packages
the six string fields and invokes the exact action DNS.REPOINT. Example:

    client = .DnsRepointClient~new(boundIngress)
    reply = client~repoint("rasenfalcon.com.","UK","UK_STANDBY",epoch,revision,digest)

The protected wrapper DnsRepointSurface is supplied separately for estate
composition, with host-provided approved AlchemyObject metadata, sealer and
capability authority. Configure a distinct DNS.CONTROL domain/role in accepted
Secured Dispatch dev6, method REPOINT, surface kind DNSREPOINT, exact logical
scope for the allowed zone/deployment. Register it with SecuredSurfaceRegistry;
map the authorised front-door action in AuthorizationConfiguration:

    config~action("DNS.CONTROL",frontDoor,"DNS.REPOINT","DNSREPOINT","REPOINT", -
      .array~of("zone","policy","target","epoch","revision","digest"))

The trusted host sets the zone restrictions, grant/entry rules, registry,
resolved scope and actual data-zone evidence. No new credential, access-control
or scheduler implementation. Never give caller code the bare handler or the
commit authority. Method arguments are not authorization or role evidence.

The handler delegates to a trusted authority's commitRoute(zone,policy,target,
epoch,revision,digest). The authority MUST re-read current committed generation,
enforce the actual holder/lease/quorum and monitor's scoped permission, reject
stale fence/wrong zone/unapproved target, use DnsRepoint.planRoute as the pure
validation step, and atomically commit a new signed envelope/revision/digest
in LDAP using its existing CAS/durable commit mechanism. A route-only change
binds prevalidated variants; the authority must additionally limit which route
transitions a monitor can make, and validate its approved zone variants (e.g.
only the Cornerman RRset varies). Do not give DNS authority to elect Cornerman
or claim its role; DNS follows the existing role/epoch authority. The
planner returns only material, zone and new routes, not old authority proof.
It does not commit anything. The handler emits an authenticated Queue Fabric
nudge only once the adapter reports COMMITTED. The worker fetches and verifies
committed LDAP bytes and persists the envelope and floor before the snapshot
swap. Status COMMITTED_NUDGE_PENDING means commit happened but nudge needs
retry; COMMIT_STATUS_UNKNOWN means reconcile current authority before retry.
STALE means refresh fence, not force. UNCHANGED needs no new generation.
DnsActiveView guarantees that failure to persist leaves old serving view.
Previously open TCP connections see new generation on their next query.

Pre-stage primary/standby variants for immediate answer switches; configure
low TTL for only the deployment records (e.g. 30 seconds); cached responses
may be served until TTL and are outside the authoritative server's control.
Different source views may have different values and signatures; keep apex
DNSKEY and delegation consistent, retain compatible signatures through TTL,
and do not publish conflicting denial semantics for varying names. Avoid
reusing different zone content under the same transfer serial; this server
does not support AXFR/IXFR. Do not confuse internal generation revision with
SOA serial.

## New destination not pre-staged

DnsRecordRepoint.prepare(zone,ordinaryRecords,owner,"A"|"AAAA"|"CNAME",targets)
returns a new validated ordinary RRset/zone with existing TTL, incremented
SOA serial modulo 2^32 and all other records unchanged. It rejects absent
RRsets, invalid targets, CNAME multiplicity and invalid zones. It does not
touch installed records or signatures. Submit its output through the existing
Estate Jobs signing and independent result-preflight path (dev6), then
commit the rebuilt complete material and nudge. Never edit signed bytes;
new targets cannot be safely served instantly without signatures.

## Qualification boundary

The default runner exercises pure source-table and fenced route-switch
contracts, including actual A/AAAA/CNAME preparation. Optional signed tests
use ephemeral keys and local trusted-clock fixtures; optional socket tests
use 127.0.0.2, .3, .4, .1 and ::1 on isolated UDP/TCP4/6. None is a live
deployment. The protected Secured Dispatch wrapper and real estate authority,
LDAP CAS, queue delivery, GeoIP feed ingestion, accepted production IPv6
closure, aggregate multi-node convergence and ED209M dnsperf under large
realistic mixed IPv4/IPv6 prefixes remain production gates. The core generic
adapter tests are not authorization evidence. No live entry changed.
