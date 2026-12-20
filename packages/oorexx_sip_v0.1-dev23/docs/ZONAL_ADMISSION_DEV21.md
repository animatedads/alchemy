# SIP v0.1-dev21 — central authorization and zone admission

Architecture: Tom Dyer; implementation: ChatGPT.

## Authority and sequencing

This is the supported estate listener, not a second policy engine. It consumes
the accepted alchemy_secured_dispatch v0.1-dev6 ApplicationAuthorization API,
Access Roles dev3, Access Permissions v0.2, Security Effect v0.14 and the
candidate8 shared StorageZoning implementation. The trusted host administers
configuration, binding epochs and zone evidence outside the SIP wire layer.

1. A fresh valid transaction carrying an Authorization header asks the
   Identity Directory for the unique active principal and in-time
   SIP_DIGEST_SECRET credential. The Secret Broker lease is materialized and
   retired, and only temporary native Digest material remains.
2. The native engine checks algorithm, user, realm, nonce, endpoint, method, URI,
   qop, nonce count and constant-time response, then consumes the challenge.
   A failure remains 401, never a policy invocation.
3. Native code calls the installed credential/admission provider synchronously
   after successful proof and before registration or dialog state mutation.
   No provider selection or authorization decision comes from a packet.
4. The provider consumes the pending exact principal/user/method once and
   activates a random server-only credential (144-bit token using selected
   SIP crypto backend). The same directory is resolved again for active state
   and current alias. The fixed application domain and fixed "sip" front door
   are supplied by trusted boot. The shared sealed ingress invokes the fixed
   register or invite action. It performs the existing zone, access,
   role-compilation and actual interpreter METHOD checkpoints.
5. Only an affirmative result with the scalar SIP_ADMITTED from the protected
   method permits native mutation. False, error, absent evidence or invalid
   reply yields generic 403; no role/zone reason is returned to the wire.
   Session credential is retired and temporary native credential removed.
   Since the protected admission is synchronous, this is an authorization
   checkpoint immediately preceding native mutation, not a distributed
   atomic transaction. The protected method must not itself allocate a call
   or registration, nor perform its own role/policy evaluation.

Exact same-transaction UDP replay returns its cached 200/401/403 etc. and does
not acquire a lease or reenter policy. A new transaction must authenticate and
invoke again. Thus role/zone revocation prevents fresh admission and renewals;
it does not revoke the cached response or tear down existing dialogs/bindings
mid-transaction. BYE/ACK continue to use existing dialog/endpoint checks;
OPTIONS remains an anonymous capability query.

## Trusted bootstrap contract

    SIP_CRYPTO_BACKEND=crypto rexx examples/estate_registrar.rex bootstrap.rex 127.0.0.1 5060 realm

Set the exact ooRexx and native library paths described by the integration
gate. SIP's native, direct Foreign Runtime, and shared Crypto modes remain
available. All three estate variants install the shared native Crypto
provider, with known-answer/provider-evidence startup preflight for SHA-256
and HMAC-SHA-512 used by the estate. The shared Crypto library's own runtime
fallback contract remains owned by that library; SIP's dev20 strict per-call
SIP provider contract is unchanged. No STIR/SHAKEN signing is implied.

The bootstrap Routine returns a Directory:

| Key | Trusted server dependency |
|---|---|
| DIRECTORY | IdentityDirectory (deployment-owned source) |
| BROKER | SecretBroker (deployment-owned secret provider) |
| CONFIG | sealed SipZonalAuthorizationConfiguration |
| DOMAIN | exact canonical fixed application domain, e.g. SIP.PROD |
| SURFACE_FACTORY | admitted protected surface registry factory for principal/domain |
| RESOLVER_FACTORY | shared Security Effect resolver factory |
| AUTH_RING | real CryptoMacKeyRing for authentication attribution |
| ACCESS_AUTHORITY | AccessControlAuthority backed by approved signer/verifier |
| PERMISSION_AUTHORITY | actual PermissionAuthority |
| GATEWAY_PACKAGES | all applicable gateway packages to lock/probe |
| LOG_SINK, SOCKET_PROVIDER | optional trusted injected adapters |

SipZonalAuthorizationConfiguration inherits the shared configuration API.
Its constructor requires the shared zone authority; no legacyUnzoned option
is accepted. The host uses the normal defineDomain/allowSurface/defineRole/
grant/entryRule/bindRole/revokeRole/seal methods. No default grant is created
by SIP. The provider creates its own authenticator bound to DIRECTORY and
starts the canonical service from CONFIG; an arbitrary externally constructed
un-zoned service cannot be passed to it. The server auto-installs this
provider's enforced admission callback and rejects replacement/disable after
boot. Trusted code can still use the explicit local or historical provider
for the separate compatibility fixtures; do not use those profiles for the
estate launcher.

The host must admit protected methods under the exact action mappings
register and invite on front door sip, with scalar fields in the order
expected by the host's protected method. Both require data zone evidence
by default:

    fields = .array~of("uri","to","contact","peerAddress","peerPort","mediaPort")
    cfg~action(domain,"sip","register","SIP","REGISTER",fields)
    cfg~action(domain,"sip","invite","SIP","INVITE",fields)

These are admission methods, not implementations of SIP transport. They may
validate business invariants/tenant destinations, and return exactly the
scalar "SIP_ADMITTED" on success. A protected method must never return this
marker without satisfying its ordinary business invariants. The shared
authorities enforce the permission and zone rules, not the business surface.
REGISTER covers both positive bindings and deregistration. Client URI, To,
Contact and offered SDP media port remain untrusted content; peerAddress and
peerPort are observed UDP endpoint coordinates, not sovereign evidence.
RTP is currently addressed to the observed peer IP and offered audio port.
The deployment zone authority must resolve these exact values to verified,
current ingress/execution endpoints, forward/reverse control and media
routes, providers/workspaces and all authoritative data references/policies.
Do not infer country from a header, username, IP label, or realm. There is
no location inference or unzoned fallback in the supported boot path.

tests/zonal_fixture.cls shows the exact object construction and has deliberately
fabricated loopback-only attestations. **Never deploy those fixture keys or
attestations.** Neither a production LDAP directory, sovereign route/data
attestation service, durable role store, nor operational keys are provided
by SIP. Trusted closure includes all local bootstrap source and native
libraries; untrusted code must not receive provider/identity/engine/service
references or invoke the native callback directly. The control/admission
objects are single-listener, single-poll-activity, not shared across servers.

## Qualification and remaining scope

Real UDP test uses canonical protected METHOD calls, real shared zoning book
and Identity/Secret Broker objects. Valid identity without a role, foreign
route, missing data, expired endpoint and changed evidence at METHOD all
fail closed; wrong password and replay do not enter the protected method.
The independent BSF4ooRexx/NIST JAIN-SIP peer exercises normal and packet-loss
scenarios against both local and zonal server fixtures. The actual estate
launcher is separately booted and authenticated from independent Python.

Still not an Internet-ready SIP proxy/PBX: no production attestation or LDAP,
TLS/SRTP, STIR/SHAKEN, broad independent COTS certification, NAT traversal,
full proxy routing, full registrar multi-contact semantics, CANCEL pending
call, re-INVITE/UPDATE, or same-listener concurrent call load qualification.
