# NotNotes estate MI service — v0.1-dev15

Architecture: Tom Dyer. Implementation: ChatGPT, 10 December 2026.

This is a **consumer service package** for the accepted NotNotes core dev24, not a fork of the document engine. It uses the **new canonical ApplicationAuthorization dev6 interface** and a single trusted StorageZoneBook. Authenticated, server-side credentials are bound to an MI SecuredIngress; exact protected `NotNotesReadSurface` methods enforce roles, Security Effect, PermissionAuthority and current zone evidence at actual interpreter SecurityManager checkpoints. No application-specific permission evaluator is introduced.

Trusted bootstrap: `cfg=.NotNotesEstateService~configuration(zoneAuthority,"STORE:UK1","GB")`. The trusted role administrator calls `cfg~bindRole(...,"STORE:UK1",...,"GB")`. Then the host calls `service=.NotNotesEstateService~start(cfg,app,"STORE:UK1",authenticator,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages)`; it hands only `service~session(serverCredential,"mi")` to the gateway.

The action catalogue is strictly **list(start,count)** and **read(key)**. There is no approval, mutation, arbitrary method send, role administration route, bearer token from a message, or fallback to an unzoned session. The host must supply a verified `authenticator` (Rasen Falcon LDAP/session authority), real signed country/route/data evidence in `zoneAuthority`, a durable role-binding store, and proper long-lived auditing. The included fixture is **not** LDAP, network-session attestation, or a full production deployment.

`NotNotesGridServiceHost` demonstrates a named `NOTNOTES.READ` service on Grid dev2's threaded mailbox model, with UK-RESIDENT label and a fixed trusted origin-to-credential table. This **does not** claim Grid dev2 can host arbitrary resident services in independently isolated MI OS processes. In particular, message `from` in this model is *not cryptographically authenticated*; production XTP + Queue Fabric MUST supply verified peer/MI incarnation and route attestations. Nor does the emulator currently establish Storage/Memory Fabric failover for the NotNotes persistence engine. Do not run this fixture on public ingress.

The core's earlier dev22 candidate failed on a missing CryptoForeignRuntimeProvider.cls source dependency. That separate repair, native acceleration and strict no-fallback signing must still be qualified. The old `SIGN` workflow flag is not an Ed25519 signature. Stable document IDs across restart and atomic approval proof persistence remain release blockers.

Run: `rexx tests/with_provider.rex tests/test_estate_service.rex` in the Autobuild environment declared in integration.json. Requires ooRexx 5.3.0 and accepted estate source libraries. No live service, site or state is changed by this package.

## Dev2 fail-closed service boot

The fixed MI service is GB-only and refuses GLOBAL/US configuration. Before exposing any ingress, the trusted bootstrap requires actual completed `foreign.openssl.crypto` SHA-256 **and SipHash-128** operations with independent per-call evidence and fixed vectors. Missing broker, failure or interpreted fallback prevents service startup. The NotNotes application still does not expose signed mutation; signing remains separately qualified.

## Dev3 fixture export correction

Test-only helper classes are marked PUBLIC so a separately compiled `.Routine~newFile` script can resolve them through `::requires`. This corrects a test packaging error, not a service permission decision. No production business surface is made public.

## Dev6 package closure repair

Native dev4/dev5 isolated the AUTHORITY_ERROR to fixture resolver construction, before Security Effect assessment. The new host test imports `SecurityEffect.cls` explicitly: this module is not guaranteed to be transitively loaded by `ApplicationAuthorization.cls`. The production SecurityManager and zone code are untouched; do not turn an absent Security Effect into an allow. Native qualification is mandatory.

## Dev7 live Rasen Falcon session authority integration

Additional acceptance gate runs `IdentityDirectory`, `RFDirectoryRoles` and real `RFAuthentication` (current session issuance, expiry, audience, account state) through `ApplicationAuthorization` v6 and actual SecurityManager. A test-only bind verifier replaces external LDAP wire/Secret Broker; identity, session revocation, current account/group membership, store role binding, GB zoning and protected method checks are real estate objects. Tests prove newly authenticated session after suspension, role epoch revocation, forgery denied, and missing approval action; no live LDAP or production trust claim.

## Dev8 — independent MI processes, named service and Queue Fabric

Adds a **real Grid dev2 process-mode witness**, not merely the older
threaded mailbox test. Four separate MI OS processes (UK service MI-NOTES,
UK Alice, UK Bob, US client) execute the accepted `GridQf`/`GridProxy`
startup, native crypto bootstrap, MU/MI service registration, heartbeats and
Queue Fabric authenticated/encrypted inter-MU messages. The resident service
runs real NotNotes dev24 against a disposable fixture backend behind
ApplicationAuthorization dev6, exact method permission, authenticated session
binding in the server, StorageZoneBook GB constraints and Security Effect.
Tests require live UK Alice read, Bob without role denied, forged principal
and approval request denied, US origin rejected, four distinct PIDs and stale
service-publish epoch fencing. Test controller terminates only owned MI
processes after capturing logs.

This is a **process-mode service hosting witness**, not production XTP:
Grid dev2 Queue Fabric control plane uses authenticated TCP and a test
process-wide PSK; it does not cryptographically bind a distinct per-user
XTP session to each MI origin. Secrets, credentials, replica locations,
Storage/Memory Fabric and zone attestations are fixture-commissioned.
A real deployment must use the accepted native XTP session/identity
route, independent signed per-MI provenance, authoritative LDAP/SecretBroker,
durable journalled indexed storage, live+spare service placement, non-stale
health leases, key rotation and site-level failover. No simulated
`from` claim should become a production credential.

Application and crypto dependencies now target accepted NotNotes dev24,
Crypto v0.8.6, Foreign Runtime v0.22.6, and Secured Dispatch dev6.

## Dev9 process-resident authentication improvement

The independent MI provider process now issues **real RFAuthentication tokens** bound to `NOTNOTES.MI`, using `RFDirectoryRoles` and `IdentityDirectory` to validate active accounts and current group membership. Only a fixture credential verifier and trusted host-origin mapping are mocked. The server stores those opaque session tokens in its own process; client messages never carry tokens, principals or roles. Secure transport identity remains pending native XTP per-MI evidence, not accepted merely because Queue Fabric control traffic is encrypted.

## Dev10 native integration repairs

The accepted estate native dev9 receipt failed after protected read checks because the service's response variable was literally `RESULT`, which ooRexx overwrote after routine calls. The reply now uses `replyEnvelope`, preserving payload and authorization code. The process-mode launcher/controller now import the accepted `crypto.cls` before `GridEmulator.cls` (and place Crypto 0.8.6 first in REXX_PATH), preventing an early `CryptoForeignSHA256Stream` class inheritance resolution against a partially loaded crypto module. No native provider, policy grant, impersonation or wire surface is changed. Both tests must pass the estate's Autobuild runner before qualification can be claimed.

## Dev11 actual Grid process-mode lifecycle

Native dev10 passed both authenticated secured-read and RFAuthentication gates, with 68 and 64 native provider completions, 0 failed/fallback. Its independent MI-process gate reached MI-NOTES startup, then failed the service-lookup wait because the host controller did not call Grid~ticker. This is an application harness obligation under Grid dev2; it propagates the service directory and pumps ordered inter-MU messages. Dev11 invokes the **existing** ticker before MI startup. It also corrects expression-style method calls in the fixture IdentityDirectory commissioning to assignments rather than CALL, without changing estate source or service policy. Process-mode qualification remains gated by the next native receipt.

## Dev12 native process test parser repair

Dev11 reached the separately launched MI-NOTES process and exposed two fixture parser errors: `CALL directory~createGroup(...)` and `CALL directory~addGroupMember(...)`. Both use ordinary ooRexx expression assignments in dev12. All fixture source files were scanned for the same invalid form. The previously passed secured Grid and RFAuth gates are retained unchanged; the independent-MI qualification must still run on the estate.

## Dev13 process-mode service registration boundary

Dev12's independent MI process constructed the real NotNotes authentication/authorization host and then hit a missing `GridProxy~resolve` message when sent from the cross-package service class. The process bootstrap had already consumed Grid's authoritative `NOTNOTES.READ` view and verified it maps to MI-NOTES; the threaded Grid host separately checks resolution when the method is available. The service class now checks resolution only when its injected Grid object exposes that method; this does not add a client route or relax SecurityManager or country policy. Pending native process test determines whether the GridProxy recv/send methods are usable across package scope.

## Dev14: MI namespace closure and UI consumer contract

The dev13 native receipt confirms secure/RFAuth/GB read model PASS but independent MI process FAIL: a dynamically loaded client routine and service class did not import `GridEmulator.cls`, so their method scope could not call `GridProxy~SEND/RECV` even though the trusted MI entrypoint resolved the service and its native provider started. Dev14 explicitly imports GridEmulator in both consumer packages, matching the working MI entrypoint and retaining its Grid v0.1-dev2 model pin for a controlled test. This is **not** a change to the Grid owner implementation.

UI choice and security constraints: see [docs/USER_INTERFACE.md](docs/USER_INTERFACE.md). ooDialog Designer v0.46 is accepted; reuse its generated ooDialog form for the read-only document client. The native MI service and authentication authority remain outside the renderer. No production deployment or actor-bound mutation is implied.

## Dev15: correct ooRexx dynamic Routine parameter semantics

Autobuild dev14 reproduced the same remote GridProxy symptoms even after explicit imports. The **root cause** is that `PARSE ARG name,proxy,work` in both dynamic `.Routine~newFile` scripts coerces the passed GridProxy object to its string representation `"a GRIDPROXY"`. Calling `~recv` on that string gives Error 97.1 missing RECV, and calling its inherited Object~send("MI-ALICE",...) tries to send a message called MI-ALICE to the string. This is **not** a GridProxy or SecurityManager defect. Both scripts now use `USE STRICT ARG name,proxy,work`, preserving the native object. A separate headless native regression `tests/test_process_arg_identity.rex` uses `.Routine~newFile` and an object with a method to make this exact failure impossible to overlook. Original secured read and four-MI acceptance gates remain unchanged; no auth or geographic controls are relaxed.
