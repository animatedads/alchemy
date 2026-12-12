# Remote Compute MU v0.1-dev4 — native controller and estate acceptance

Architecture: Tom Dyer. Implementation: ChatGPT GPT-6. Qualification date: 2026-12-12.

## Runtime and core authority

The **production path is ooRexx**, `src/RemoteComputeMUController.cls` behind the existing `RemoteComputeMUFront.cls` and `RemoteComputeMUMeshService.cls`. `src/remote_mu.py` remains a separately tested *historical reference* and is not a native bridge or accepted production executor. No existing Job-to-Node/WLU/Storage/Queue/crypto/LDAP code is copied here.

Caller must inject these objects (all `.nil` => `DEPENDENCY_NOT_BOUND`):

| Dependency | Required operation | Result contract |
| --- | --- | --- |
| Placement (Job-to-Node v0.6 network authority) | `check(lease, intent)` | `ALLOW` only for exact current lease, owner, generations, admission and capability; else deny |
| WLU | `check(entitlement, intent)` | `ALLOW` only for live, exact entitlement; else deny |
| Storage Fabric | `inputReady(ref)` | `READY` only after governed durable intake |
| Storage Fabric | `outputCommit(ref, digest, size, dispatchKey)` | Directory `outcome=COMMITTED` and same `dispatchKey`; ambiguous => held |
| Storage Fabric | `reconcileOutput(ref,dispatchKey)` | **read-only**, may return same exact COMMITTED receipt, otherwise leaves COMMITTING |
| Journal | `read(jobId)`; `compareAndWrite(jobId, expectedRevision, record)` | `DURABLE` only for *atomically* persisted and fenced CAS (must survive restart/site failure) |
| Identity | `fingerprint(intent)`; `dispatchKey(intent)` | **trusted** lowercase 64-character SHA-256 identity, exact intent digest and stable dispatch key |
| Provider adapter | `submit(intent,key)`, `reconcile(key)`, `poll(remoteId)`, `cancel(remoteId)` | exact dispatch-key/remote ID evidence; no duplicate external submit on ambiguous ACK |

These injected contracts are still *seams*: no production binding is certified. In particular a bare `ALLOW` from a test fake is not an estate placement lease; a local memory dictionary is not the required durable CAS journal. The caller must fence against expired MU ownership in the actual Job-to-Node/network and journal implementation, and must use the current LDAP/mesh context for transport admission. The front cannot mint rights, issue leases or infer a live backend from a provider name.

## Safe lifecycle

```
UNSEEN ->[separate placement/WLU checks; input READY]-> ACCEPTED
         ->[revalidate and CAS] SUBMITTING  (durable BEFORE side effect)
         -> SUBMITTED -> RUNNING -> COMMITTING -> SUCCEEDED
                     \-> CANCEL_REQUESTED -> CANCELLED (provider confirms)
         -> UNCERTAIN (unknown provider reply; never resubmit)
                         \-> RECOVER exact keyed receipt -> SUBMITTED
COMMITTING -> RECOVER read-only storage receipt -> SUCCEEDED
```

`SUBMITTING` and `UNCERTAIN` never perform an automatic second `submit`. A crash after storage `outputCommit` holds `COMMITTING`; recovery checks existing Storage Fabric evidence, never commits twice. CAS conflict or unavailable durability blocks new effects. No migration, WLU settlement or provider side-effect claim is inferred from status. `RemoteComputeMUMeshService` now projects native controller `outcome` rather than reporting `ACCEPTED` for failures or absent controller.

## Estate emulator

`tests/estate/remote_compute.scn` is an actual `rexxos_grid_emulator_v0.1-dev17` scenario, not another emulator implementation. It declares UK/US MUs and MIs, a UK-RESIDENT test service and UK/US access, a killed MI at request r10 after commit, and expects exact resident service results and zero split-brain/UK leakage. `RemoteComputeGridProbe.cls` runs on a test MI and deliberately denies all provider dispatches; the actual external backend manager remains an MU. The probe does **not** stand in for a production `compute.remote/0.1` dispatcher or substitute for the production gateway.

The scenario tests *platform routing, replication and fencing* with the accepted Grid code. Full live compute adapter launch remains untested. The estate test is a mandatory Autobuild test and fails rather than skips if the accepted emulator/dependencies are missing.

## Qualification evidence

- Local ooRexx r13938 from the user-supplied Ubuntu 24.04 `.deb`, extracted privately (no deployment of runtime binaries); native semantic front, authenticated mesh ingress, controller and Grid MI probe PASS.
- Historical Python reference controller 21 unit tests PASS, retained as regression, not a production runtime requirement.
- **Full GridEmulator dev17 scenario:** cannot run in this sandbox because the accepted estate dependency checkout and native Foreign Runtime/Storage Fabric installation are absent. It is declared as a *mandatory* Autobuilder test; do not claim that scenario PASS until its actual result receipt exists.
- No Colab/ZeroGPU/Windows provider allocation or networking performed. No LDAP/XTP registration or live node/MU commissioning verified.

## Versions and dependencies

- ooRexx exactly `5.3.0 r13938` for this qualification; older r13196 is no longer sufficient as evidence.
- Accepted `rexxos_grid_emulator_v0.1-dev17` and its `run_tests.sh` declared external estate closure.
- Accepted Colab Job v0.3-dev1; accepted HF Space Job; Windows VM/Windows-host container adapter remain separately owned providers.
- `job_node_allocator/0.6` with network authority, `work.load.units/0.12`, `storage.fabric/0.1`, Queue Fabric and the current XTP named-service gateway must be injected, not duplicated.
