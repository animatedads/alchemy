# ooRexx Access Roles v0.1-dev1

Architecture: Tom Dyer. Implementation: CHATGPT. Stream: rasenfalcon-auth-roles.

A role is a policy template, **not** an independent authority. RoleAuthority
compiles an attributed, sealed AccessPrincipal, active server-owned bindings,
a sealed role catalogue, a domain ceiling and a finite set of admitted
RoleSurface descriptors to an actual sealed ooRexx Access Permissions v0.2
PermissionPolicy. Only the existing PermissionAuthority / Security Effect
engine decides execution. Default DENY. Priority and equal-priority DENY are
the existing PermissionAuthority semantics.

RoleGrant, RoleDefinition, RoleCatalogue, RoleBinding, RoleBindingStore,
ScopeCeiling, RoleSurface, RoleAuthority and RoleCompilation are implemented.
The catalogue and compiled policies have deterministic SHA-256 identities;
RoleCatalogue~sign uses the existing AccessPermissionsSigner. Catalogue and
ceiling are immutable after boot. Scope templates are expanded exclusively
from the binding's exact TENANT/COMPANY scope; a '*' means that same binding
scope, not every tenant. Class/method patterns are expanded over known exact
surface methods; no wildcard in a generated principal, object, class or
method rule. Unbound, expired, revoked, unknown, cross-tenant and outside
ceiling grants cannot widen policy. The identity identifier space uses
Access Permissions' case-canonical uppercase convention.

Example (trusted host only):

```rexx
g = .RoleGrant~new("READ",100,"ALLOW","NOTESSURFACE","READ","TENANT:{TENANT}")~seal
role = .RoleDefinition~new("VIEWER","1","Read notes")~addGrant(g)~seal
catalogue = .RoleCatalogue~new("NOTES","1")~addRole(role)~seal
bindings = .RoleBindingStore~new
bindings~bind(.RoleBinding~new("B1","ALICE","VIEWER","TENANT:T123",.DateTime~new,.nil,"SERVICE")~seal)
ceiling = .ScopeCeiling~new("NOTES.WEB")~allow("NOTESSURFACE","READ")~seal
authority = .RoleAuthority~new(catalogue,bindings,.array~of(ceiling))
/* actual surface IDs are supplied by SecuredSurfaceRegistry */
surface = .RoleSurface~new("ACTUAL-OBJECT-ID","NOTESSURFACE","READ","TENANT:T123")
compiled = authority~compile(principal,"NOTES.WEB",.DateTime~new,.array~of(surface))
```

BindingStore is a guarded in-memory reference with monotone per-principal
epochs, no binding-ID reuse and detached serializable snapshot/restore.
Host supplies authenticated, atomic durable snapshot storage and anti-rollback/
single-authority replication; this package does not yet provide a production
database persistence or multi-node transaction implementation. Revalidate per request (including temporal binding validity), not just on an
epoch change. Bounded compilation caching uses exact current active binding
content, epoch, principal/domain, and finite surface identities; expiry or
replacement cannot reuse an old policy.
A changed catalogue or ceiling requires replacement of the trusted authority
and dispatcher configuration. Policy identity is stable for identical
catalogue, ceiling, bindings, epoch and actual object identities; restoring a
different object identity intentionally changes authorization.

The trust boundary is the host: no request-derived RoleSurface descriptors,
role grants, bindings or attributes. A role administration protected surface
must enforce the administrator's own exact resource scope before changing a
binding; such application-specific implementation is not yet supplied.


## v0.1-dev2 (packaging, 7 Dec 2026)

Architecture: Tom Dyer. Implementation: ChatGPT (v0.1-dev1, unchanged). Packaging for dev2: Claude (Opus 5.5).

- Dependency moved from Crypto v0.8.3 to **Crypto v0.8.4**, which runs SHA-256, HMAC-SHA-512 and SipHash-2-4-128 in OpenSSL 3 through **Foreign Runtime v0.22.6** and Runtime Reference v0.4.
- Every test runs through `tests/with_crypto_provider.rex`, which installs the provider first. If the bridge is missing the run fails, so a qualification without the provider can't pass silently.
- No source file, test assertion or security check is changed. Measured locally with the provider (Linux x86_64, ooRexx 5.3.0 r0, five warmed full requests): 4.479 ms/call without per-permission MAC, 5.066 ms/call with it. Without the provider, ChatGPT measured 1017.866 and 1239.850 ms/call.

## v0.1-dev3 — role zoning

RoleDefinition and RoleBinding now accept optional trailing zoneCountries
metadata (legacy nil). The catalogue and binding canonical identities
include the explicit zone; detached snapshots retain it. RoleAuthority
compile accepts optional trusted zoneAdmission; ALLOW is emitted only
for an eligible binding and role. An explicit zoned binding or role
cannot fall back to legacy unzoned compilation. When a zonal admission
is supplied, absent zone on either role or binding denies ALLOW.
An applicable DENY is never removed by zonal exclusion.
The eligibility vector is part of the cache key. The trusted admission
implementation must use the shared StorageZoneBook country and data
policy (see Alchemy Secured Dispatch); this is not an independent zone
authority. Do not accept a zoneAdmission object from application or
transport code. The existing legacy compiler API remains supported
only for wholly legacy unzoned policies. No data movement is admitted
by the role compiler alone.
Crypto is repinned to v0.8.5, with actual provider-evidence qualification.
