# Remote Compute MU Gopher sphere v0.1-dev1

Operational knowledge for the RexxOS MU which coordinates external Colab, ZeroGPU and Windows targets without inheriting placement, policy, transport or migration authority from those backends.

This sphere records **implementation contracts and qualification state**, not permission to dispatch remote jobs. `packs/remote-compute-mu` holds the sphere descriptor, read-only access policy and typed corpus; `profiles/remote-compute-mu.json` is the Gopher profile. An LLM Gopher installation can load the sphere with its standard pack/profile rules.

**Source anchor:** `remote_compute_mu_v0.1-dev2`, code in `src/remote_mu.py` and `src/RemoteComputeMUFront.cls`; 2026-10-23. **Upstream anchors:** `packages/oorexx_colab_job_v0.3-dev1/README.md`, `packages/oorexx_managed_compute_increment_20260901_v6-dev2/README.md`, `packages/queuerexx_v0.1-dev12/README.md` in animatedads/alchemy. These are source claims, not an assertion of live provider capability.

To advance the sphere, amend its records only alongside verified upstream contracts and record exact new source hashes and test evidence. Preserve Colab-specific operational detail in the existing `google-colab` sphere rather than duplicating it here.

## 2026-10-29 native MU mesh ingress increment

`RemoteComputeMUMeshService.cls` implements a transport-neutral, injection-only MI→MU command receiver (`compute.remote/0.1`). It refuses all unauthenticated traffic, requires a trusted carrier context supplied separately from the job envelope, and rechecks external policy on DISPATCH, STATUS, CANCEL, and RECOVER. This is **not** live XTP/LDAP/provider integration. See `docs/MESH_INGRESS_DEV3.md`; native regression `tests/test_mesh.rex` passes on ooRexx r13196.

## dev4, 2026-12-12 — native MU and estate qualification

Source: `packages/remote_compute_mu_v0.1-dev4`. The native controller now exists in `src/RemoteComputeMUController.cls`: separate injected Job-to-Node/WLU checks, durable compare-and-write journal requirement, one-shot provider `dispatchKey`, uncertain submit reconciliation and read-only Storage Fabric output-commit reconciliation. `RemoteComputeMUMeshService` returns exact controller outcomes rather than blindly reporting acceptance. Required runtime: ooRexx 5.3.0 r13938. `tests/estate/remote_compute.scn` uses actual GridEmulator dev17 for a UK-RESIDENT MI probe and failover; this probe never submits a real provider job. The actual estate scenario is pending qualification on Autobuilder; local tests do not prove live provider binding. See `docs/NATIVE_CONTROLLER_DEV4.md`.
