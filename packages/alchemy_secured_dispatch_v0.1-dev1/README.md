# Alchemy Secured Dispatch v0.1-dev1

Architecture: Tom Dyer. Implementation: CHATGPT. Stream: rasenfalcon-auth-roles.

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

## Crypto v0.8.4 acceleration

For production-profile performance, the trusted host installs
CryptoForeignRuntimeInstaller before creating any key rings or dispatchers.
Pin Crypto v0.8.4, Runtime Reference v0.4 and Foreign Runtime v0.22.6.
The same protected METHOD checkpoint and MAC semantics remain in force.
The test manifest runs both the unaccelerated and accelerated fixtures,
including actual provider evidence and 100-request timing in both MAC
modes. Keep MAC operations on trusted in-process providers; never send
key material to a remote provider.
