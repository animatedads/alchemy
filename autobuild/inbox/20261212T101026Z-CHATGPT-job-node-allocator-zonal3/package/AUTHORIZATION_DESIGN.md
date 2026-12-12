# Role-protected zonal allocator candidate — 0.6-network1-zonal2
Architecture: Tom Dyer. Implementation: ChatGPT. 7 December 2026.
 
## Standard authorization path
This package consumes the published `ApplicationAuthorization.cls`
(Secured Dispatch 0.1-dev4), Access Roles 0.1-dev3 and Crypto 0.8.5.
It does not configure or evaluate independent application roles. Host
authorization administration uses AuthorizationConfiguration's defineDomain,
allowSurface, defineRole, grant, entryRule, action, seal, bindRole and
revokeRole. The gateway receives only a credential-bound sealed ingress:
query / available / invoke. The actual protected methods on
JobNodeRoleSurface are PLAN, ALLOCATE, CHECK, RENEW, RELEASE.
The trusted JobNodeRoleSurfaceFactory binds a principal, domain, method kind,
exact job ID and owner node to the service; scope is derived from the
service's configured authority. It returns sealed registries. The caller
does not supply the principal, scope, client ID, operation, clock or target.
 
Host configuration constructs:
- shared authoritative data/route authority, trusted clock, signature and
  ownership authorities as in zonal1;
- JobNodeScopedZoneAuthority(delegate, exactLogicalScope, allowedCountries),
  an immutable physical country ceiling on this resource scope. It intersects
  the data authority's requirements by separately checking every actual
  footprint; never changes the original manifest or digest. The delegate
  supplies the shared known-country catalogue. Exact scope membership is
  decided by the existing role compiler. Do not use a scope name as a claimed
  physical location. The ceiling and scope are host-reviewed configuration.
- JobNodeEligibilityPolicy(assessors, scopedAuthority), allocator, and
  JobNodeNetworkAllocatorService(..., trustedClock, privatePermit).
  The permit is an in-process identity object owned by composition (not
  a credential, role or portable access token). Raw handle and raw queue
  processing are disabled for this instance. No Queue Manager/response
  Fabric can be set on this mode. The compatibility transport gate may
  grant the one fixed host-surface client ID; never grant end users there.
- JobNodeRoleSurfaceFactory~bind for the actual principal, exact job, owner,
  service, permit, sealer and capability authority. Seal before starting
  ApplicationAuthorization. Register actual gateway packages as required
  by the estate dispatcher. Separate resource scopes and principals where
  authority differs; no client can create a surface or change bindings.
- Define five exact case-sensitive action names (e.g. plan/allocate/check/
  renew/release) mapped to the corresponding protected methods and one
  scalar field named body. Use only actions explicitly allowed by roles.
 
The body is a bounded QGRAPH1 detached primitive map, encoded using the
estate QueueGraphPayloadCodec with empty type registry; permitted fields:
requestId, placementRequest, lease, leaseDurationMs. Fixed job/owner checked
on both request and lease. Request IDs are namespaced by principal, scope,
owner and job before ledger lookup. Returned value contains stable service
status/code; outer WireUIResult~ok means the protected handler was admitted,
not that the placement succeeded. No arbitrary client objects or method names.
 
## Live constraints and execution
Roles and account state are re-resolved by the existing secured dispatcher
on every request including cached allocation and lease checks. The allocator
also rechecks all configured hard assessors in zoned mode after reservation,
at renewal and on lease verification; an unavailable assessment fails closed.
If the current country ceiling or data route fails, eligibility is denied
before capacity ranking (ROLE_SCOPE_ZONE_DENIED or existing data-zone reason).
 
The logical scope/country ceiling is an infrastructure integration against
the *published dev4* common ingress. The new Access Roles dev3 explicit
zoneCountries metadata cannot yield ALLOW via a legacy unzoned compilation.
Do not convert those bindings to unzoned roles to bypass that fail-closed
behaviour. The prospective zonal Admission configuration API in Secured
Dispatch has not yet been published/qualified here; its adapter is still
required for dynamic per-role/binding zone country policies. The demonstrated
exact scoped role uses the common current API and a fixed physical ceiling.
 
A worker must obtain successful current secured CHECK as well as the exact
signed lease before execution (or use a trusted current admission authority
via the hard-assessor seam). Raw local verifyLease is not a principal
authorization API. Never expose trusted raw allocator, policy, permit,
factory, or role configuration objects to a gateway. In-flight operations
are not a distributed role-revocation transaction. Durable role store,
revocation propagation, production Memory Fabric and Storage Fabric live
routing proof, cross-node worker credential, transport and GPU placement
integration remain field gates. The old unscoped network service is preserved
for compatibility only, not a new role-protected deployment.
