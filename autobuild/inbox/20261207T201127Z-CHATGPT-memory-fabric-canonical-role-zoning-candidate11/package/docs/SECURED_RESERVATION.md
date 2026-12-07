# Estate role and zone composition — candidate11

Architecture: Tom Dyer. Implementation and qualification: ChatGPT.

Supersedes the candidate8 dev4 exact-scope-only protected allocation.
See ROLE_ZONING.md for dependency pins and contextFor integration. The
trusted host constructs MemoryReservationAdmission(zonedFabric, jobId,
jobGeneration, providerId, canonicalPrincipal, actualTransportProof).
This derives and pins the exact current scope, book generation and expiry.
The job policy reference is the canonical MemoryZoneDataRef; the actual
job-manifest source must be attested at the selected ingress peer by the
trusted route resolver. Missing source evidence is a deny, not a local
default. All source, recipient, execution and bidirectional transport
footprints are checked. No raw manifest bytes are moved by reserve.

Create MemorySecuredReservation(sealer, capabilityAuthority, admission,
roleZoneAuthority, domain, door, action) in trusted bootstrap. Register
exact admission~scope and the sole RESERVE method in SecuredSurfaceRegistry;
seal registry and roleZoneAuthority; configure explicit domain/role/binding
countries via AuthorizationConfiguration. No caller supplies role, scope,
provider, principal, book or route: semantic ingress maps only byte count.

Actual Security Manager METHOD callback applies canonical authorization and
re-resolves the same session proof and physical scope. Protected reserve
revalidates the admission before registry mutation, including exact book
generation, expiry and current provider scope. Old admissions cannot be
revived after suspend/resume; trusted bootstrap must resolve fresh evidence,
register a fresh target and configure its exact scope. Capacity reservation
is a counter mutation, not proof of allocated physical pages or a Job-to-Node
lease; use reservationLeaseUntil and actual scheduler/commit mechanisms.

Local qualification uses real role compiler, Security Manager and native
Crypto, plus portable smoke. Fixture sources/identity are not live deployment
authority. See ROLE_ZONING.md for remaining gates.
