# NotNotes estate MI service — v0.1-dev5

Architecture: Tom Dyer. Implementation: ChatGPT, 10 December 2026.

This is a **consumer service package** for the accepted NotNotes core dev21, not a fork of the document engine. It uses the **new canonical ApplicationAuthorization dev6 interface** and a single trusted StorageZoneBook. Authenticated, server-side credentials are bound to an MI SecuredIngress; exact protected `NotNotesReadSurface` methods enforce roles, Security Effect, PermissionAuthority and current zone evidence at actual interpreter SecurityManager checkpoints. No application-specific permission evaluator is introduced.

Trusted bootstrap: `cfg=.NotNotesEstateService~configuration(zoneAuthority,"STORE:UK1","GB")`. The trusted role administrator calls `cfg~bindRole(...,"STORE:UK1",...,"GB")`. Then the host calls `service=.NotNotesEstateService~start(cfg,app,"STORE:UK1",authenticator,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages)`; it hands only `service~session(serverCredential,"mi")` to the gateway.

The action catalogue is strictly **list(start,count)** and **read(key)**. There is no approval, mutation, arbitrary method send, role administration route, bearer token from a message, or fallback to an unzoned session. The host must supply a verified `authenticator` (Rasen Falcon LDAP/session authority), real signed country/route/data evidence in `zoneAuthority`, a durable role-binding store, and proper long-lived auditing. The included fixture is **not** LDAP, network-session attestation, or a full production deployment.

`NotNotesGridServiceHost` demonstrates a named `NOTNOTES.READ` service on Grid dev2's threaded mailbox model, with UK-RESIDENT label and a fixed trusted origin-to-credential table. This **does not** claim Grid dev2 can host arbitrary resident services in independently isolated MI OS processes. In particular, message `from` in this model is *not cryptographically authenticated*; production XTP + Queue Fabric MUST supply verified peer/MI incarnation and route attestations. Nor does the emulator currently establish Storage/Memory Fabric failover for the NotNotes persistence engine. Do not run this fixture on public ingress.

The core's earlier dev22 candidate failed on a missing CryptoForeignRuntimeProvider.cls source dependency. That separate repair, native acceleration and strict no-fallback signing must still be qualified. The old `SIGN` workflow flag is not an Ed25519 signature. Stable document IDs across restart and atomic approval proof persistence remain release blockers.

Run: `rexx tests/with_provider.rex tests/test_estate_service.rex` in the Autobuild environment declared in integration.json. Requires ooRexx 5.3.0 and accepted estate source libraries. No live service, site or state is changed by this package.

## Dev2 fail-closed service boot

The fixed MI service is GB-only and refuses GLOBAL/US configuration. Before exposing any ingress, the trusted bootstrap requires actual completed `foreign.openssl.crypto` SHA-256 **and SipHash-128** operations with independent per-call evidence and fixed vectors. Missing broker, failure or interpreted fallback prevents service startup. The NotNotes application still does not expose signed mutation; signing remains separately qualified.

## Dev3 fixture export correction

Test-only helper classes are marked PUBLIC so a separately compiled `.Routine~newFile` script can resolve them through `::requires`. This corrects a test packaging error, not a service permission decision. No production business surface is made public.

## Dev4 diagnostic fixture

After dev3 reached AUTHORITY_ERROR, test-only stage markers identify the failing authorization phase without modifying or bypassing the secured-dispatch implementation. This is a diagnostic candidate, not a deployment release.

## Dev5 isolated exception trace

Extra instrumentation tracks resolver factory construction after secured dispatch reaches the resolver. These diagnostics are fixture-only and must be removed for release.
