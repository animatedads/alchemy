# Alchemy Secured Dispatch v0.1-dev6

Architecture: Tom Dyer. Implementation: CHATGPT. Stream: rasenfalcon-auth-roles.

## dev6 — current Memory Fabric candidate8 compatibility

The zonal gate now pins the exact candidate8 StorageZoneBook, including
positive UTC endpoint expiry, live suspension/quarantine, and mandatory
physical provider/workspace footprints separate from the node.
The actual MemoryZoneDataRef (sha256:hex) is accepted and tested through
the protected METHOD callback. This supersedes dev5's candidate7 contract;
do not use dev5 with candidate8. The application API remains unchanged.

## Zonal authorization — dev5

The same canonical application API now applies mandatory explicit domain,
role and role-binding country ceilings to trusted route and data evidence.
It consumes the exact shared StorageZoneBook and StorageZonePolicy
implementation already used in Memory Fabric candidate7. Data policies
intersect across all inputs, not just the method target. Query and the
actual protected METHOD callback revalidate current authority, route,
digest, workgroup/profile and role epoch; authorization cannot widen a
fabric zone. See [ZONAL_AUTHORIZATION.md](ZONAL_AUTHORIZATION.md).
Legacy unzoned configuration requires explicit opt-in and must not be used
for sovereign data. No production transport attestation deployment is
claimed.

## Canonical application integration — dev4

New applications use **ApplicationAuthorization.cls**: one trusted
AuthorizationConfiguration for role/entry/domain/method rules and semantic
route/argument configuration, one ApplicationAuthorization service per
fixed domain, and one sealed credential-bound SecuredIngress API
(`query`, `available`, `invoke`). See [APPLICATION_AUTHORIZATION.md](APPLICATION_AUTHORIZATION.md)
for the supported interface, example, trust boundaries and migration.
No application-written permission checks or transport-specific role
tables are required. The underlying native authority and checkpoint remain
unchanged. Legacy low-level APIs are retained for compatibility only.

Wire presents, the server executes: an action cannot name an arbitrary method.
This is the estate-native composition of Access Roles, Alchemy Objects,
Access Permissions and Security Effect, not a second permission engine.

```
verified server session / OAuth bearer
    -> AccessPrincipal + service-signed AuthenticationAssertion
    -> AlchemyAccessControlledDomain (signed Access Control ALLOW required)
    -> RoleAuthority -> sealed per-request PermissionPolicy
    -> fixed-source Routine under AlchemySecurityManager
    -> actual protected METHOD checkpoint
    -> AlchemyPermissionPolicyAdapter + real Security Effect + PermissionAuthority
    -> protected operation (no session/role branches in ordinary business code)
```

At boot SessionDispatcher requires a sealed ActionMap, sealed AccessControlPolicy,
trusted factories/key ring/authorities, and a nonempty list of actual gateway
packages. It observes METHOD semantics and package-level Security Manager
coverage then attaches a deny-all NO-SESSION manager to each gateway package.
A secured gateway's direct protected send is blocked; the approved dispatcher
has its own session-specific manager. Keep infrastructure in audited packages
and never allow broad gateway rights.

SecuredSurfaceRegistry admits only SECURE_READY AlchemyObject descendants,
rejects unprotected public business methods, pins the actual effective
Method objects, binds logical scope to actual Alchemy object ID and exposes
metadata only to the role compiler. Registry, ActionMap and role catalogue
are immutable once sealed. ActionMap accepts exact front-door names and maps
only to configured kind+method. The routine is constant source, uses
base Object~sendWith with **only the stored method name**, and the client
supplies only dense arrays of scalar data. A handler result is projected into
detached bounded data; privileged Rexx objects cannot escape.

SessionDispatcher authenticator contract: resolve(credential,fixedDomain)
returns Directory PRINCIPAL, APPLICATION and optional trusted ATTRIBUTES,
or .nil. Supply an existing OAuth/web session verifier or RFAuthentication.
Use one dispatcher per application scope, and host factories that create
or return isolated per-principal surface registries and real per-invocation
Security Effect resolvers. The dispatcher rechecks authentication, compiles
current bindings and enters Access Control on every call. No cached role
permission after revocation/expiry; epoch rechecked prior to invocation.
In-flight authorization is not a distributed transaction.

SecuredAdapters.cls contains McpSecuredAdapter, WireUISecuredApplication
(real WireUIApplication subclass), SecuredIngress and WireSecuredVisibilityPolicy.
Bind the credential on the server's authenticated connection/session, map
specific detail fields to scalar arguments, and use available()/wouldAllow()
for advisory UI visibility. The query does not execute a method and the
actual request is separately re-admitted; time/argument dependent policy can
change between UI display and execution. Existing Wire session/AP/revision
validation remains intact.

Sensitive operations: registry~requireCapability(kind,method,purpose) marks
the operation; trusted CapabilityTicketBroker issues short-lived CSPRNG tickets
for exact subject/object/operation/purpose via AlchemyCapabilityAuthority.
The dispatcher resolves the final scalar ticket to a trusted capability,
the METHOD checkpoint requires Permission AND non-consuming capability
verification, and the sensitive method MUST consume the capability before
side effects. The ticket retires on an admitted attempt. Only trusted
user-channel code can mint tickets. Production Cornerman defines and maps
its own R6 methods; no generic ticket-minting public route.

Audit: bounded detached in-memory record contains principal, domain, object,
class, method, allowed, reason, policy and catalogue SHA-256, epoch and time;
no raw request args or credentials. Production logging/export, persistence,
multi-node expiry, trusted catalogue/closure signature verification and
deployment-wide source-inspector integration remain required for field qualification.
SourceAdmission.cls provides conservative source-zone flags and SHA-256 verification
of a nominated closure; it does not discover the closure, prove arbitrary Rexx
information-flow properties, or establish that a real deployment used the checks.
No claim that interpreter Security Manager is a general process sandbox:
unprotected public code, static ::requires and unconstrained trusted-package
calls are outside this checkpoint boundary. No arbitrary client code runs
inside the service. Business delegates must not be confused deputies;
review private and inherited base surfaces, return projections and deny
authority-changing instrumentation.

Current tests exercise real Access Control proofs, Security Effect,
PermissionAuthority, actual Wire/MCP adapters, RB01-RB05, RB07, RB09-RB11,
RB14 and RB16. Role snapshot tests live in Access Roles. See VALIDATION.md
for precise scope and remaining acceptance work.


## v0.1-dev2 (packaging, 7 Dec 2026)

Architecture: Tom Dyer. Implementation: ChatGPT (v0.1-dev1, unchanged). Packaging for dev2: Claude (Opus 5.5).

- Dependency moved from Crypto v0.8.3 to **Crypto v0.8.4**, which runs SHA-256, HMAC-SHA-512 and SipHash-2-4-128 in OpenSSL 3 through **Foreign Runtime v0.22.6** and Runtime Reference v0.4.
- Every test runs through `tests/with_crypto_provider.rex`, which installs the provider first. If the bridge is missing the run fails, so a qualification without the provider can't pass silently.
- No source file, test assertion or security check is changed. Measured locally with the provider (Linux x86_64, ooRexx 5.3.0 r0, five warmed full requests): 4.479 ms/call without per-permission MAC, 5.066 ms/call with it. Without the provider, ChatGPT measured 1017.866 and 1239.850 ms/call.


## v0.1-dev3 — regression and qualification correction

Based on Claude's dev2 packaging. Crypto v0.8.5 corrects the
installer's default bridge paths, so the launcher no longer reconstructs
them using string slicing. It verifies both paths through ordinary
ooRexx existence checks before default installation.

The native ooRexx fallback runs as a separate plain process, followed
by an accelerated run that records actual provider completions and
fails on provider fallback. The original fixture and production
dispatch sources remain unchanged. Access Roles remains pinned to
v0.1-dev2. The older dev2 test-only benchmark is preserved for the
accelerated run; no performance threshold is imposed.

Boston Crab P3 variable/class spelling pairs (e.g. actionMap/ActionMap
and securedIngress/SecuredIngress) are accepted here; ooRexx simple
variables and dot-prefixed class environment symbols occupy distinct
namespaces. No production source changes made for this lint warning.
