# Rexx GPU provider kit sphere v0.1-dev2

Architecture: Tom Dyer. Coding: Claude (Opus 5.5).

## scope
Shared lifecycle for rexx-gpu providers that run each job in a detached ooRexx worker. Extracted unchanged from oorexx_gpu_intel 0.1-dev1 (qualified live on AMX); used by the Intel and Colab providers.

## journal
One directory per request ID; mkdir is the atomic claim; exact canonical task text bound; same ID + same task returns the existing job; different task refused; SEQUENCE persisted.

## worker
Detached worker started by nohup with its pid file written by the same shell command. Outcome written atomically: STATE, key=value evidence, OUTPUT C FLOAT32 rows,cols C.txt C.f32 sha256 bytes. Progress lines relayed into the oorexx_logging run log.

## status
Worker gone without outcome = LOST (not terminal, never resubmitted). Cancel = SIGTERM, then CANCELLED. Budget kill after maxGpuSeconds + grace_seconds. onAbandon hook lets a remote provider release what a dead worker held (Colab stops its session).

## verification
SHA-256 recomputed with the crypto package (Foreign Runtime found next to crypto.cls, proven on a known digest), size checked, each FLOAT32 decoded and checked against its text; RESULT rebuilt and re-verified on every read. Inputs encoded exactly (ties to even).

## hooks
A provider supplies choose, writeJob, workerCommand, capabilities, quota, chargeFacts, ledgerSeconds and optionally onAbandon. Everything else is the kit's.

## files
GpuKitFiles~makeTree is native ooRexx: RexxUtil's SysMkDir makes one level and fails when the parent is missing (there is no SysMkDirPath), so makeTree walks the path from its root and calls SysMkDir for each missing level. A level made meanwhile by another process counts as made; a file in the way raises 88.900 naming the level and SysMkDir's code. No shell mkdir (0.1-dev2).

## crypto warning
When the Foreign Runtime bridge cannot be installed, the provider log names the bridge file it tried and shows LD_LIBRARY_PATH, which must reach libforeign_runtime.so; receipts then use the slow ooRexx SHA-256 (0.1-dev2).
