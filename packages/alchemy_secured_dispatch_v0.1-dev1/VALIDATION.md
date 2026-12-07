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

### Crypto v0.8.4 accelerated qualification (7 Dec 2026)

Pin accepted Crypto v0.8.4 (Autobuild receipt
20261207T163212Z-CHATGPT-oorexx_crypto-v0.8.4-014c7f).
Runtime Reference v0.4, Foreign Runtime v0.22.6 and system OpenSSL
are pinned for the accelerated fixture. The unaccelerated and
source-admission suites were re-run successfully. The accelerated
suite runs the same authorization and denial tests, then measures
100 warmed sequential full requests per mode and records actual
native SHA256 and SipHash provider completions. It asserts no fallback
and actual SipHash invocation, rather than accepting an installed
provider without evidence.

Observed local mean: 7.198 ms/call without per-permission MAC and
7.427 ms/call with per-permission MAC, using one warmup per mode.
100 SHA256 and 300 SipHash completions in the first mode; 100 SHA256
and 400 SipHash completions in the second mode. Zero fallback.
These fixture timings supersede the earlier unaccelerated results
for the accelerated deployment profile; remaining acceptance gaps
above are unchanged. The hosting process must install the trusted
in-process CryptoForeignRuntimeInstaller for acceleration.
