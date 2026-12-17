# Qualification ledger — RPC Invocation sphere v0.1

**Scope:** 2026-10-23 documentation candidate, not an executable RPC release.

## This turn — locally executable documentation checks

- Archive/member SHA-256 provenance computed from **the local exact source ZIP bytes**, stored in `SOURCE_ARCHIVES.json`.
- `python3 tests/verify_sphere.py`: structure, article reachability, required boundaries, JSON parse/schema consistency, provenance SHA shapes, manifest checksum coverage.
- `python3 tests/verify_sphere.py --archive-root /mnt/data`: optional deep hash verification for all five ZIP artifacts, including documented member digests.
- Gopher binary not available locally during authoring: do not call this Gopher VALID/CLEAN until independent LLM Gopher validation executes.

## Historical source evidence (NOT executed by this sphere)

| Component | Package-reported evidence | Limitation |
| --- | --- | --- |
| RPC Core dev1 | 27 registry tests + 5 shared-protocol tests under r13196 | No production concurrency or network authentication |
| JSON-RPC dev3 | 36 core + 18 selector + 20 framing + 6 TCP + 9 instrumentation tests | No externally authenticated production endpoint |
| SOAP dev2 | 40 SOAP + 6 serialization + 6 shared selector tests | No live SOAP HTTP/TLS or full WSDL/XSD support |
| gRPC dev3 | 15 native HTTP/2 streaming fixture tests | Native ooRexx stream bridge not qualified; inbound and bidi missing |

## GitHub source receipt gate

RPC Portfolio source candidate: `oorexx_rpc_portfolio_v0.1-dev1.zip`, SHA-256 `c07d87ebfdaf988ad9a4c2a4e52a8927da29b4e40365fbc7bd0fd544fa7a66fc`. Submitted Git commit: `93f34ef7b2781d9a7567fd730b0d9fafb58f9920`. An Autobuild receipt was **not** observed when this sphere was authored; promotion to `main` is unconfirmed. Do not convert branch presence into accepted runtime qualification.

## Remaining formal sphere gates

1. LLM Gopher `sphere validate` => VALID; `sphere lint` => CLEAN.
2. `context rpc-invocation --full` => OPENED; `search registration` => FOUND.
3. Autobuild integration tests PASS, source published to versioned path, matching receipt and accepted branch commit.

## HTTPS ingress source addition 2026-10-29
- Static source contract checks PASS 14; standards enforcer 0 errors / 0 warnings; eight named runtime test fixtures supplied but unexecuted.
- ooRexx runtime unavailable in packaging environment; LDAP dev22 authentication and HTTPS server dev8 live integration **PENDING**.
- No HTTPS/Rasen Falcon deployment or completed field test is asserted.

## 2026-12-12 r13938 source qualification
- ooRexx 5.3.0 r13938 supplied .deb runs in extracted root, without system installation.
- Gateway dev2 module import/registered-object regressions 38 PASS, RPC Core 27 PASS, JSON-RPC 36 PASS.
- Strict ooRexx coding standards: 0 errors/0 warnings.
- HTTPS API *fixture*, not authenticated network test. Live TLS/LDAP and estate emulator MI placement PENDING.

## 2026-12-12 Autobuild acceptance correction
- Earlier gateway v0.1-dev2 Autobuild run **FAIL** before executing ooRexx tests because runner had r13762 and package gate required r13938.
- Gateway v0.1-dev2r1 **PASS**: Autobuild run `20261212T115919Z-2355ce9a94e8-72d1c16d` returned both tests PASS, publishing to `packages/oorexx_rpc_https_gateway_v0.1-dev2r1`. This is a real r13762 compatibility execution, NOT proof that the host was upgraded.
- Local r13938 from user-supplied `.deb` executed 38 gateway checks, 27 RPC Core checks, 36 JSON-RPC checks; strict coding standards PASS 0 errors/warnings.
- Sphere v0.1.2 Autobuild PASS and published, this v0.1.3 corrects its source acceptance provenance.
- Real TLS/private-CA LDAP authority and actual estate emulator MI hosted test still pending.

## 2026-12-12 dev3 update

- Local user-supplied ooRexx 5.3.0 r13938: 51 gateway authorization/batch tests passed, including rejection of a three-operation batch before any dispatch with a two-operation limit; 27 Core and 36 JSON-RPC checks separately passed.
- Strict standards on the dev3 source ZIP: 0 errors / 0 warnings. Python static contract check: 20 invariants and regression-case presence.
- Source submitted on `autobuild-submit/20261212T133146Z-CHATGPT-rpc-https-gateway-dev3-2493cd2f`. No Autobuilder acceptance claimed until a PASS receipt exists.
- Gopher semantic VALID/CLEAN, live private-CA/LDAP and actual MI estate emulator hosted service remain pending.

## 2026-12-17 receipt reconciliation

Gateway dev3 PASS: 20261212T135025Z-1c1f960b7548-13a74c6e, r13762, 51 checks. Sphere 0.1.4 PASS: 20261212T140416Z-2d3cc241fa26-2f1b88bf. CODEX-PC independently ran 51 checks on r13938 (REQ-00011157). No approved MI worker or real private-CA HTTPS/LDAP wiring was available.
