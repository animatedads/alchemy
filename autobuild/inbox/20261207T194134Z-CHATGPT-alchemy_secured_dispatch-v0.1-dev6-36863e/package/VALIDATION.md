# Local qualification — 7 December 2026

Pinned Alchemy main 2eae9e9b3c56c80630046fcbdb35366c272c015f.
ooRexx GitHub master 3b5febd72dc3d26b90051de411a1d1b30fbbb3cd,
Linux x86_64 source-built 5.3.0 r0. This is not r13196 or ED209.
`test_secured_dispatch.rex`: 46 successful assertions (including two
benchmark warmups). `test_source_admission.rex`: eight successful assertions.
End-to-end fixture composition uses the estate's actual Access Control,
Security Effect, PermissionAuthority and native Security Manager, with
a fixture authentication provider. It is not a live Cornerman deployment.

| ID | Local evidence | Remaining acceptance |
|---|---|---|
| RB01 | Wire/MCP drop denied; no effect | Run on actual Cornerman endpoints |
| RB02 | Allowed drop, role revoke, next request denied | Production role administration |
| RB03 | Other tenant refused | Actual inventory resolver |
| RB04 | MCP scope ceiling rejects user-only action | Bind actual channel definitions |
| RB05 | Public business method admission fails | Audit real inherited surfaces |
| RB06 | Dynamic send/interpret source flagged | Full inspector integration and closure, not proof of arbitrary dataflow |
| RB07 | Real package-level no-session guard rejects direct call with 98.948; no effect | Apply and verify all gateway packages |
| RB08 | Named surface references outside approved zone flagged | Full deployment closure and alias analysis |
| RB09 | Missing capability denied, cross-subject denied, once only, replay denied | Business method must consume before effects; qualify real confirmation flow |
| RB10 | Suspended account rejected; reference auth module invalidates sessions | Production directory and session lifecycle |
| RB11 | Availability matches fixture permitted/denied policy; posted denied action blocked | Actual Wire integration |
| RB12 | Authority branch flagged; ordinary validation accepted | Full business-code audit and inspector integration |
| RB13 | Mandatory runtime probe and sealed configuration; invalid credentials fail | Deployment fail-start matrix and transport 503 |
| RB14 | Principal/domain/object/class/method/decision/policy/epoch; no args | Durable logging/export |
| RB15 | Tenant ceiling tested generally | Protected ROLEBIND surface and company admin policy not implemented |
| RB16 | Canonical catalogue/policy identity and deterministic compile | Production signature/key lifecycle |
| RB17 | Access Roles detached snapshot/restore of bindings and epochs | Authenticated anti-rollback persistence and real spare re-admission |
| RB18 | Local full-request timing below | Isolated checkpoint timings on r13196, ED209 and production load |

Measured five sequential warmed full requests per configuration (RF_BENCH=1):
* No per-permission MAC: 1017.866 ms/call.
* Per-permission MAC: 1239.850 ms/call.

These include session resolution, domain entry, compilation/cache, method
checkpoint and audit; they are not isolated checkpoint/permission timings.
This result is not suitable evidence of production web throughput. No
performance target has been met. Profile the full request path before
introducing weaker checks; do not bypass the Security Manager to gain speed.

SourceAdmission flags nominated zones and validates SHA-256 for specified
files; it does not discover a complete dependency closure or prove absence
of reflection/unsafe authority flow. Enforce the real closure during
deployment. In-flight calls are not protected by a distributed transaction;
there is no production multi-node durability or audit export yet. Do not
expose arbitrary Rexx code inside the process. Production Cornerman
adaptation remains separate; no GitHub push, deployment or Autobuild
qualification was performed.

### dev3 qualification correction (7 December 2026)

Claude's REQ-00008315 identified incorrect default bridge paths in Crypto
v0.8.4; Crypto v0.8.5 corrects those paths. REQ-00008319 independently
identified that dev2 no longer exercised the native fallback. dev3 restores
the separate plain test, and the accelerated launcher verifies both
default bridge paths, known-answer startup, actual provider completion and
zero fallback. It does not alter the original secured dispatch or
source-admission fixture or business/security logic.

Local source-built ooRexx 5.3.0 r0, Foreign Runtime v0.22.6, system OpenSSL:
- Plain native fallback: all 44 assertions passed (plus suite banner).
- Accelerated secured dispatch: all existing assertions, including both
  warmup cases, passed; 52 SHA256 and 106 SipHash native completions over
  the full suite and benchmark, zero fallback.
- Source admission: eight assertions passed, three SHA256 completions.
- Five warmed full requests per mode: 6.950 ms without per-permission
  MAC and 8.165 ms with it. Informational fixture, not field qualification.

The dev2 P3 lint variable/class-name spelling warning is accepted and
documented; no substantive source edits for the warning. See the same
remaining Cornerman, persistence, source closure and operational
qualification limitations in the earlier matrix.

## dev4 — canonical application authorization API

The new ApplicationAuthorization integration suite exercises trusted
configuration, immutable route and field mappings, domain-bound service
and sealed session ingress; it does not manually construct role rules,
action maps, entry policies, dispatchers or ingress bindings. Its actual
authority stack is the same as the prior fixture. All 66 fixture assertions
pass on the local source-built interpreter with native ooRexx crypto, and
again with the Foreign Runtime OpenSSL provider. The accelerated run
records 182 completed native operations (69 SHA-256, 113 SipHash-2-4-128)
and zero provider fallback. The query path is advisory and does not execute
or consume a capability. An ALLOW query is not permission to bypass method
admission. Tests include explicit DENY, missing and suspended account
state, expired/revoked roles, forged transport identity and scope, mutable
input maps, denied direct gateway send, wire/mcp and a third front door.
The original dispatch regression passes in fallback and accelerated modes.
Source admission now also flags application policy construction in gateway
and surface zones while permitting the canonical ingress. All 13 source
admission assertions pass, with three native SHA-256 operations.

No production application migration, protected delegated role
administration surface, durable authority/audit storage or full closure
enforcement is claimed. The third front door is an SMTP-style semantic
fixture, not a real SMTP deployment. The package changes integration APIs
and review flags, not the native enforcement/crypto semantics.

## dev5 — zonal role authorization, 7 December 2026

Pinned shared StorageZoning.cls SHA-256
9a8aeae2be69ad8ec617edecc2b023dc838ce71ff296692f8d735d2a129e1e16
from accepted Memory Fabric XTP candidate7. Access Roles dev3 (accepted
Autobuild) persists explicit role and binding country constraints and
makes compilation cache eligibility sensitive. The source-built ooRexx
5.3.0 r0 environment and Crypto v0.8.5/Foreign Runtime v0.22.6 remain pinned.

All seven local dispatch suites passed, including native fallback for the
original dispatcher, canonical configuration and new zoning fixture.
Zonal suite: 60 assertions (excluding suite banner); accelerated run
184 completed provider operations, 117 SHA256 and 67 SipHash, zero fallback.
Additional source admission flags application-owned zone book/gate
construction. The zoning fixture uses the actual shared Storage book,
native ooRexx METHOD checkpoints, PermissionAuthority, real role compiler
and Security Effect. The authority evidence provider is a fixture:
live transport, node, route and immutable data identity attestation is an
integration requirement, not claimed here. See ZONAL_AUTHORIZATION.md.

Tests demonstrate separate UK and EU, explicit GLOBAL/known footprint,
scope/domain and role/binding AND data-set intersection, no cross-role
zone lending, no widening at assignment, no implicit unzoned config,
unknown/missing/mismatched data or fresh evidence rejection, multi-country
endpoint/foreign reverse route/foreign backing rejection, live policy
replacement after query, changed evidence at actual callback and after
permission evaluation, same capability semantics and exact body counts,
pre-method denial audit and zone evidence in checkpoint audit.
Existing nonzonal legacy paths are explicitly opt-in for migration only.

## dev6 — current candidate8 compatibility

Memory Fabric sphere v0.7 and accepted candidate8 published during this
work. Supersedes dev5's candidate7 pin. Exact shared StorageZoning source
SHA-256 2f16a6ce055505b1b55e59746a2119cdd54d5b2c54ea78b97b3b516ca7f94b87.
All seven local suites pass on source-built ooRexx 5.3.0 r0, including three
separate unaccelerated fallback suites. 70 zonal fixture assertions
(excluding suite banner); accelerated test uses 198 provider completions
(125 SHA256, 73 SipHash-2-4-128) and zero fallback. Real MemoryZoneDataRef
from candidate8 is used in the protected invocation test. Exact prefixed
digest is preserved for book lookup. Additional checks: exact known
provider and workspace footprint distinct from node, expired/undated
endpoint denial, live book suspension and quarantine even with no data.
Candidate8's existing protected reservation uses dev4; migration to
dev6 requires the trusted zone evidence provider contract and explicit
role zones. No live transport or sovereign cluster deployment claimed.
