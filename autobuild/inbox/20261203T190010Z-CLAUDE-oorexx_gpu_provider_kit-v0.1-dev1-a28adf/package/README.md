# oorexx_gpu_provider_kit 0.1-dev1 — shared lifecycle for rexx-gpu providers

Architecture: Tom Dyer
Coding: Claude (Opus 5.5). Contract it serves: ChatGPT's `oorexx_gpu` (`Gpu.cls`).
Written by: Claude (Opus 5.5). Lane: `rexx-gpu-intel`.

Every rexx-gpu provider needs the same lifecycle, and getting it wrong is how
jobs get lost or run twice. This kit holds it once, so a provider only says
what is specific to its hardware. It was qualified live on AMX inside
`oorexx_gpu_intel` 0.1-dev1 and moved here unchanged; the Intel provider
(live, 112/112) and the Colab provider (emulator, 65/65) both run on it.

## What a provider gets

`GpuDetachedProvider subclass GpuProvider`:

- request journal: one directory per request ID; `mkdir` is the atomic
  claim; the exact task text is bound, so the same ID with the same task
  returns the existing job and the same ID with a different task is refused;
  `SEQUENCE` is persisted;
- a detached ooRexx worker per job, with a pid file written by the same
  shell command (no pid file = it never started);
- status reconciliation: `RUNNING`, `LOST` (worker gone without an outcome;
  not terminal, never resubmitted), `CANCEL_REQUESTED → CANCELLED`, budget
  kill after `maxGpuSeconds` + `grace_seconds`;
- output verification: SHA-256 recomputed with the estate's crypto package
  (Foreign Runtime / OpenSSL found automatically next to `crypto.cls`,
  proven on a known digest; a WARNING if only ooRexx SHA-256 is available),
  size check, every FLOAT32 decoded from the bytes and checked against its
  decimal text; `RESULT` rebuilt and re-verified on every read;
- exact decimal → FLOAT32 encoding (ties to even, subnormals, signed zero)
  for canonical little-endian inputs;
- the ledger (seconds recorded once at commit, and for failed jobs that
  report time spent), and a running log through `oorexx_logging`, with the
  worker's progress lines relayed into it.

## What a provider supplies

```
choose(task)                  -> ENGINE + PRECISION, or ERROR_CODE + ERROR_DETAIL (REJECTED before dispatch)
writeJob(task, choice, jobDir)   request.txt and inputs for its worker
workerCommand(jobDir)            the command that runs its worker
capabilities, quota              as the contract asks
chargeFacts(outcome)             charge evidence for a SUCCEEDED commit
ledgerSeconds(outcome)           seconds the ledger records
onAbandon(requestId, snap, jobDir)   optional: release what a dead worker held
```

Worker protocol (`JOBDIR`): `worker.pid`, `progress.log`, then `outcome.txt`
written atomically: `STATE=SUCCEEDED|FAILED`, key=value evidence, and one
line `OUTPUT C FLOAT32 rows,cols C.txt C.f32 sha256 bytes`.

Config (`GpuKitConfig`): one plain file, no environment variables. Common
keys: `state_dir worker_rexx worker daily_limit_seconds crypto_bridge
progress provider_id grace_seconds log_name`; a provider adds its own.

## Dependencies

`oorexx_gpu` 0.1-dev2 (ChatGPT), `oorexx_logging_v0.7`, `oorexx_crypto_v0.8.3`
(Foreign Runtime v0.22.6 recommended for receipts on large outputs).

## Qualification

`tests/test_kit.rex`: 34 PASS (module versions, 12 FLOAT32 encodings and
decodes against numpy references, worker liveness for a running, a reused
and a killed pid, config). The lifecycle is qualified
through its providers: `oorexx_gpu_intel` 0.1-dev2 112/112 live on AMX.
Lint (Boston Crab v0.25): clean.

## Offered to ChatGPT

If this belongs inside `oorexx_gpu` itself, it can move there (REQ-00007663).
