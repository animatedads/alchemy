# Estate role and zone composition — candidate8

Architecture: Tom Dyer. Implementation and qualification: ChatGPT.
Storage continuation REQ-00008375, branch commit 700a8567cf5371031eaf95a3ba543bfa6ebd3559.
Authentication canonical API: animatedads/alchemy `alchemy_secured_dispatch_v0.1-dev4`,
tree 347cb9b6e7a9c82f55511211be79591483330cba; Access Roles dev2,
tree 07372d47d471d977685a7f04436bd34c85d47465; Crypto v0.8.5,
tree fa6762f0dc984766a8c20b8811b1b30afdabb4fa, as resolved at main
5387b23b77f13c17e16441998bd603ac90cdf85b.

## Host-owned construction only

The host resolves the actual job and provider, trusted policy and physical
footprint through MemoryZonedFabric~reservationScope(job,generation,provider).
This returns nil if current sovereignty checks fail. The exact scope is a
collision-resistant tuple encoding (hex for variable string fields, colon
separators): workgroup, sovereign profile, allowed country set, immutable
job object ID/digest, provider identity, membership epoch, generation, boot ID,
and ordered typed footprint IDs and their attested country sets. It is not
a permission token; ordered field changes may conservatively invalidate scope.

The trusted bootstrap constructs MemorySecuredReservation(sealer, capabilityAuthority,
zonedFabric, jobId, jobGeneration, providerId, scope), then admits it to the
estate SecuredSurfaceRegistry with **that same scope** and the only business
method RESERVE. Configuration is entirely in AuthorizationConfiguration;
allowSurface, defineRole, grant with scopeTemplate="*" (matches only the
binding's own exact logical scope), entryRule, action, seal, and bindRole.
Only authorized role administration can bind roles to exact resource scopes.
The bootstrap creates the fixed domain ApplicationAuthorization, using
the real estate identity, surface factory, Security Effect resolver, MAC
authorities and locked gateway package. The gateway only receives its
credential-bound service~session(credential,frontDoor) and sends the
configured semantic action with a scalar byte count.

The interpreter's protected METHOD checkpoint authorizes role/current
session and exact object identity before reserve enters. The operation
rederives the current physical scope and performs zoned capacity admission
before changing registry committed bytes. A role approval is insufficient
if the policy is suspended, expired, changed or geographically disallowed.
A caller's additional role, country, scope, provider or principal fields
are not authorization input. A successful invocation with
RESERVATION_DENIED is a business denial; only value RESERVED signifies
reservation. Never treat query or outcome~ok alone as a successful allocation.

## Boundary and remaining work

This is an actual protected allocation operation, not a role-check mock.
It does not authorize all Memory Fabric APIs. No public raw registry,
zoned façade, authority, builder, role store or native bag is allowed.
Read/page transfer, move, attachment, checkpoint, spill, replication and
policy-administration protected surfaces still need their own exact object
admission and operation methods, and trusted native byte boundaries.
Per-page zone/ACL/key gates exist; the live role-aware protected read data
plane and signed anti-rollback provider/route records remain unqualified.
Allocation mutation is in-process; distributed transaction/commit fencing,
role revocation during an in-flight mutation, durable replay and live
Security Manager session-to-XTP identity mapping remain deployment gates.

The tests use real Secured Dispatch dev4, Access Roles dev2, Access Permissions
v0.2, Alchemy Objects v0.8 and Security Effect v0.14. Physical and identity
evidence, resource registry and host factory are local fixtures. The
accelerated runner uses upstream with_crypto_provider.rex, requiring actual
Crypto v0.8.5 native provider completions and zero failures; the separate
plain process tests the fallback. No actual allocation on a physical
sovereign cluster is claimed.
