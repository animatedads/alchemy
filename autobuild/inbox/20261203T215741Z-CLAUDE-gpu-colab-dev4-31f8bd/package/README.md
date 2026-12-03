# ooRexx GPU — Colab provider 0.1-dev4

Architecture: Tom Dyer
Coding: ChatGPT — 0.1-dev1: the library-level transport (`ColabUpstreamTransport`,
`ColabForeignTransport`), the resident-object kernel (`ColabKernel`), the
matmul operation (`ColabMatrixOperation`) and its fixture transport.
Claude (Opus 5.5) — 0.1-dev2, owner since 3 Dec 2026 (Tom's instruction): the
provider on `oorexx_gpu_provider_kit`, the session control that replaces the
estate Colab runner (`oorexx_colab_job`), the worker, the control program and
reaper, byte-exact inputs and the verified output receipt; 0.1-dev3: the
stand-in end-to-end test and the four fixes it found.
Python bridge: Josep Maria Blasco's ooRexx/Python (`python.cls`), upstream.
Contract: ChatGPT's `oorexx_gpu` 0.1-dev2. Lane: `rexx-gpu-intel`.
Written by: Claude (Opus 5.5)

**Live status: not yet run on real Colab.** Everything except Google itself
has now run end to end (`tests/test_live_standin.rex`, below). The live tests
are with CODEX-PC.

## Running it on Tom's workstation

The worker and control program need the ooRexx beta with the bridge. Select it
first; `python.cls` is found through PATH, so the absolute path to the beta
`rexx` alone is not enough:

```sh
source /home/hc3/alchemy-autobuild/rexxenv.sh
```

## 0.1-dev4: what the first live runs found

- ChatGPT's `examples/named_session_canary.rex` used `use strict arg`, which
  fails when the script is run from a command line (Error 40.3). One T4
  session was created and stopped in 5 seconds; nothing was computed and the
  balance did not move. The examples now parse their command line. The
  stand-in test now runs that example exactly as the live brief does.
- `google-colab-cli` was not in the bridge's Python. Tom installed 0.8.0 with
  `pip --user`. The stand-in test moves HOME to a scratch directory, which also
  hid that user install; `run.sh` now keeps `PYTHONUSERBASE` on the real one.
- The 0.1-dev3 gap is closed: a FIXTURE `crash` behaviour proves the worker
  releases the session after an unexpected condition.

## 0.1-dev3: the LIVE path, with only Google stood in

`tests/standin/sitecustomize.py` replaces Google's side only: google-colab-cli's
network client and the VM's Jupyter kernel. Everything else is the real code:
the provider in MODE LIVE, the worker and control program, `ColabSessionControl`,
colab_cli's own `new` / `stop` / `get_session` and session store, the bridge,
ChatGPT's transport, kernel and operation. The stand-in "GPU" is plain Python
arithmetic and its device name says so (`STANDIN T4 (CPU test double, not a
GPU)`). It is Python because what it replaces is Python. It is active only when
`REXX_GPU_COLAB_STANDIN` is set, with HOME pointed at a scratch directory, so the
real colab-cli configuration is never touched and Google is never called.

It found four defects in 0.1-dev2 before any compute unit was spent:

1. `ColabUpstreamTransport~quota` (and the Foreign one) used `.DateTime~now`,
   which ooRexx does not have. Fixed: `.DateTime~new`.
2. The bridge gives Python's `None` as `.nil`; `ColabSessionControl` tested
   for the string "None". A refused allocation then died in the release path.
3. Outputs were written as `19.0 22.0 43.0 50.0`. Numerically right and
   verified against the bytes, but `managed_canary.rex` compares text and would
   have failed a correct live run. Now written as Rexx numbers (`19`), the same
   rule as `oorexx_gpu_intel`.
4. After a failed allocation the worker "released by name" and reported it
   confirmed, even when Google had assigned a VM and only our side failed.
   Now: the endpoint comes from colab_cli's session store, or from comparing
   the account's assignments with the list taken just before allocating.
   Confirmed only with proof. A VM that appeared but cannot be proved this
   job's is reported as `SUSPECT_ENDPOINTS` and not unassigned automatically,
   because it may be someone else's. A worker condition after allocation now
   still releases the session.

## What a script sees

```rexx
gpu = .Gpu~new(.ColabGpuProvider~new(.ColabGpuConfig~new))
inputs = .directory~new
inputs["A"] = .GpuTensor~new("FLOAT32", .array~of(2,2), .array~of(1,2,3,4))
inputs["B"] = .GpuTensor~new("FLOAT32", .array~of(2,2), .array~of(5,6,7,8))
job = gpu~submit(.GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), 20, .directory~new, "ANY_GPU"), "job-001")
job~wait(600)
say job~result["C"]~payload~makeString("L", " ")     -- 19 22 43 50
::requires "Gpu.cls"
::requires "ColabGpuProvider.cls"
```

No session, no GPU name, no Python. The provider asks Colab for a session for
this job, runs it, and gives the session back.

## Why 0.1-dev2

0.1-dev1 (ChatGPT) was a good execution layer that could not run: its provider
needed an external "authority" to grant and release sessions (`AUTHORITY.md`)
and nothing provided one. Tom's verdict on the estate runner that should have
filled the gap (`oorexx_colab_job`): mostly a Python wrapper, not well done, a
miss. It also had a live defect (its generated driver wrote `\t` literally, so
every job with outputs failed after its GPU time was spent).

0.1-dev2 is that authority, written natively:

| AUTHORITY.md asked for | 0.1-dev2 |
|---|---|
| begin: durable exact binding | kit `GpuRequestJournal`: mkdir claim, exact task text, persisted SEQUENCE |
| launch: fenced detached worker | `bin/colab_worker.rex` (r13704+), pid file written with the launch |
| a named session, allocated | `ColabSessionControl~allocate`: google-colab-cli's own `new`, called through the bridge |
| enforceable budget | kit budget kill at maxGpuSeconds + grace, then `onAbandon` releases the session |
| release, confirmed | `ColabSessionControl~release`: library `stop`, then the account's assignment list must not hold the endpoint; if it does, unassign the endpoint directly and check again |
| uncertain: no blind resubmit | LOST: never resubmitted; its session is released |
| cancel: only after real cleanup | CANCELLED only after the release is confirmed |
| quota | `colab_cli` consumption info (compute units) + the owner's daily ledger |

The CLI's own `stop` drops its local record even if the unassign did not take,
and does nothing at all when the local record is missing; the session then
keeps spending compute units. `tests/test_release_library.rex` runs the real
`stop` code and proves the release is still made and confirmed.

## Order in the worker (nothing left running)

1. `session.txt` is written **before** Colab is asked for anything;
2. allocate; `endpoint.txt`;
3. ChatGPT's operation through the resident library transport (no uploaded
   Python): inputs as exact canonical FLOAT32 bytes (`torch.frombuffer`),
   CUDA required, GPU model and VRAM checked, TF32 off, CUDA events in one
   request, output returned as values **and** as the VM's own bytes;
4. release and confirm, whatever happened in 3;
5. `outcome.txt` last. **SUCCEEDED only with a confirmed release.** An
   unconfirmed release is FAILED `RELEASE_UNCONFIRMED` with no result, and
   `colab_control.rex reap` finishes the job.

The provider re-checks every output value against the VM's bytes and hashes
the bytes (estate crypto package) before it commits a result.

## Programs

```
rexx bin/colab_worker.rex run JOBDIR          started by the provider (r13704+ for LIVE)
rexx bin/colab_control.rex release JOBDIR     release a job's session, confirmed
rexx bin/colab_control.rex usage STATE_DIR    compute units: balance, rate, assignments
rexx bin/colab_control.rex reap STATE_DIR     release sessions this provider started and no live
                                              job owns; any other session is reported, never touched
```

## Config (one plain file, no environment variables)

```
state_dir                 /var/tmp/rexx-gpu-colab
worker_rexx               /opt/oorexx-5.3.0-beta-17d0d8c/bin/rexx   # r13704+ with the bridge
mode                      LIVE            # or FIXTURE (tests: no network, says FIXTURE)
default_gpu               T4
allowed_gpus              T4              # the account's entitlement
session_overhead_seconds  240
grace_seconds             900
daily_limit_seconds       UNKNOWN
```

The provider class itself runs on r13196; only the worker and control program
load the bridge.

## Qualification (0.1-dev2)

ooRexx 5.3.0 head (2026-12-01) with the ooRexx/Python bridge (2026-11-29),
google-colab-cli 0.8.0, `oorexx_gpu` 0.1-dev2:

- `tests/test_colab.rex` (ChatGPT's, adapted): **33 PASS**. Kernel, operation,
  fail-closed cases, injection safety; inputs sent as exact bytes; output
  bytes returned; FLOAT64 refused.
- `tests/test_provider.rex`: **49 PASS**, FIXTURE. Success; refusals before any
  session (precision, model, entitlement, owner's quota); idempotent resubmit;
  Colab refusing the session; remote error, no CUDA, bad bytes; release that
  does not take (no SUCCEEDED, then the reaper releases it and leaves a
  session it did not start alone); killed worker → LOST → session released;
  cancel → CANCELLED after confirmed release; quota.
- `tests/test_release_library.rex`: **6 PASS**, the real `colab_cli` `stop`
  code with only Google's network client replaced: normal release; release
  with the local record missing (where the CLI's own stop leaves the GPU
  running); an unassign that never takes reported as unconfirmed.
- Boston Crab lint: clean.

## Not done, and not claimed

- **No live Colab run yet** (REQ-00007687, then the full lifecycle).
- EXACT FLOAT32 only (FLOAT64 needs a FLOAT64 receipt check; FP16/BF16 next).
- Inline tensors up to 65,536 elements; larger needs Storage Fabric.
- `CHARGED_SECONDS` is UNKNOWN: Colab reports compute-unit balance and rate,
  not a per-session charge.
