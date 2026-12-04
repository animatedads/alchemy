# Rexx GPU Storage Fabric sphere v0.1-dev2

Architecture: Tom Dyer; implementation: ChatGPT.

## scope
Provider decorator for matrix.matmul@1 rank-two FLOAT32, 65536 elements. Old GpuStorageProvider is output-only; opt-in pipeline accepts verified artifact inputs; no provider fork or binary remote transport.

## authority
Only an operator-designated SAFE/STABLE local replica; dedicated private exclusive writer roots; guard retained on hard crash. Register actual content, reload actual persisted authority, no independent GPU catalogue.

## receipt
Reconstruct canonical FLOAT32 bytes and require exact existing LOCAL-VERIFIED receipt digest and size. Content address, read-only request binding, physical readback, exact one configured safe replica and actual authority readback before SUCCEEDED.

## reconcile
Preflight before compute; after compute success storage failures hold COMMITTING, no result, same ID status retries storage only. Existing content/binding never overwritten; bound corruption fails closed. Existing Fabric binding forces base status, never submit; unreadable existing authority prevents dispatch.

## artifact
storedTensor(job) re-verifies committed object and returns native artifact-backed GpuTensor. GpuStoragePipelineProvider uses typed artifact shape and exact content identity; bare artifact invalid. No lost child journal recovery.

## qualification
Native managed HF fixture, placement dev2 and real local Storage Fabric, plus synthetic ambiguity; chained and mixed inputs, snapshot cancellation, replica refusal, integrity, exact finite FLOAT32 roundtrip and native/fallback SHA. No new real GPU or account access.

## input_verification
Reopen catalogue exact metadata and qualified SAFE/STABLE local replica; exact returned bytes hash, finite FLOAT32 decode including signed zero; bounded current matrix envelope.

## input_journal
Dedicated new stable input authority, atomic claim + guard; exact original and materialised task and raw verified input snapshot before dispatch. Deterministic separate child ID; repeat goes only to status; cancel/attach from retained snapshot even if original replica unavailable. No replay, no guard stealing or root recreation.

## digest
Use estate resident OpenSSL PURE exact-byte SHA256 after known-answer probes; no global switch; correct explicit estate fallback. Isolated local 256KiB digest matched: 0.003158s resident vs 189.838831s unaccelerated. No total GPU timing or zero-copy claim.
