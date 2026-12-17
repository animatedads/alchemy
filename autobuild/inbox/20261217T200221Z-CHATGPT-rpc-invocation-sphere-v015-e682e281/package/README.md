# RPC Invocation — LLM Gopher engineering sphere v0.1.4

This sphere documents the **RPC invocation authority** shared by the Alchemy ooRexx RPC Service Core, JSON-RPC Fabric, SOAP RPC Binding and gRPC RPC Binding. It is documentation/continuity, **not a replacement implementation** and not a claim of full gRPC support.

The source baseline is the RPC portfolio v0.1-dev1 submitted to GitHub Autobuild on 23 October 2026. Its Git submission branch carries 84 package files and a final ready marker, but **receiver acceptance has not been established**. Package-specific version labels are retained. The `SOURCE_ARCHIVES.json` ledger pins locally examined ZIP bytes and representative class members; it does not confer runtime acceptance.

## Four independent authorities

1. **Connect Selector** selects and authorizes direct, remote RPC or Queue Fabric invocation. Routing never originates in a protocol envelope or serializer.
2. **Serialisation Selector** selects schema-bound codecs, including protobuf where the installed provider supports it. No shadow protobuf implementation inside gRPC.
3. **RPC Service Core** owns service registration and invocation: an exact published service/operation maps to an explicit local object/method or callback method.
4. **Protocol bindings** own their individual envelopes, framing and fault/status translations: JSON-RPC 2.0, SOAP 1.1/1.2, gRPC HTTP/2.

Local direct calls and Queue Fabric remain genuine alternatives, not disguised JSON-RPC transports. Different durability/ordering/notification semantics must remain visible.

## Start / navigation

- `gopher --profile rpc-invocation context rpc-invocation --full`
- `gopher --profile rpc-invocation search registerMethod --sphere rpc-invocation`
- `gopher --profile rpc-invocation search streaming --sphere rpc-invocation`

Documentation nodes: `rpc.start`, `rpc.registry`, `rpc.boundaries`, `rpc.callbacks`, `rpc.grpc`, `rpc.json`, `rpc.soap`, `rpc.security`, `rpc.qualification`, `rpc.continuation`.

## What has and has not been qualified

- **Package historical qualification:** RPC Core, SOAP and JSON-RPC had ooRexx r13196 test evidence in their source deliveries. gRPC dev3 has native HTTP/2 streaming fixture evidence. See `qualification/QUALIFICATION.md` for the exact breakdown.
- **This sphere:** JSON integrity, structural relationships, source archive member hashes and negative architecture assertions are checked locally. This is **not** a full Gopher validate/lint execution unless separately recorded.
- **Not yet qualified:** inbound gRPC HTTP/2 service hosting, client/bidirectional streaming, target-runtime gRPC observer callback bridge, production TLS/identity, end-to-end backpressure, live SOAP authentication/WSDL/WS-Security.

## Source and publication

This sphere is a standalone package for Alchemy Autobuild, with a root `integration.json` and versioned publication target `spheres/oorexx_rpc_gopher_sphere_v0.1`. `tests/verify_sphere.py` is its self-contained structural/contract check. Gopher semantic acceptance remains an external gate. Do not claim acceptance of the earlier RPC source submission until the Autobuild receipt exists.

## 2026-10-29 addendum — RPC HTTPS gateway
Added `rpc.https-ingress` article. The new source package `packages/oorexx_rpc_https_gateway_v0.1-dev1` exposes an allowlisted JSON-RPC POST route for the owned HTTPS server and a trusted LDAP/session policy seam, but requires live qualification before activation.

## 2026-12-12 addendum — actual r13938 execution
Gateway dev1 failed at JsonRpcCodec~new due to package-scope imports. Gateway dev2 explicitly requires its real dependencies and passes 38 isolated ooRexx r13938 checks; the upstream RPC Core and JSON-RPC package regressions pass 27 and 36 checks. HTTPS fixtures are NOT TLS qualification; no LDAP, private-CA or estate emulator MI session test is claimed.

## 2026-12-12 Autobuild acceptance reconciliation (v0.1.3)
Gateway `oorexx_rpc_https_gateway_v0.1-dev2r1` is now an accepted source package on `main`, after two Autobuild checks passed on its current r13762 host. The same implementation passed a real local r13938 runtime qualification; neither replaces the pending actual estate emulator MI and private-CA/LDAP tests. The previous gateway dev2 submission failed its too-strict interpreter-version gate before running the tests. `SOURCE_ARCHIVES.json` pins both the historical failed candidate and the accepted dev2r1 source precisely.

## December 2026 RPC HTTPS ingress development

The RPC HTTPS Gateway dev2r2 source and this sphere's v0.1.3 antecedent were accepted by Alchemy Autobuilder. Gateway dev3 implements an authenticated JSON-RPC top-level batch ceiling. Local ooRexx r13938 qualification: 51 gateway checks, RPC Core 27, JSON-RPC 36; strict coding standards 0 errors/warnings. The new dev3 submission's Autobuilder receipt must be checked separately; the sphere does not assert acceptance prematurely.

The public security claim stops at explicit registered-method dispatch, request/session attestation checks supplied by an injected authority, and operation-count admission. No live HTTPS Foreign Runtime+private CA+LDAP or managed MI emulator worker was exercised by the isolated tests.

## 2026-12-17 receipt reconciliation

Gateway dev3 and sphere 0.1.4 passed Autobuild. Gateway ran 51 checks on r13762; CODEX-PC independently passed 51 on r13938. Real HTTPS/LDAP and MI placement remain unqualified. See the qualification ledger.
