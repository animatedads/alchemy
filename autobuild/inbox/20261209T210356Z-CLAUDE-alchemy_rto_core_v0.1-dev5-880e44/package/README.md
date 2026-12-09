# alchemy_rto_core v0.1-dev5: replay envelopes between replicas, fenced by epoch

Architecture: Tom Dyer. Coding: the dev3 core and the ACTIVE/SPARE failover packages
(`rexxos_qemu_rto2_failover_v0.1-dev2`, `rexxos_qemu_rto2_wan_failover_v0.1-dev1`) are ChatGPT's;
dev4 and dev5 changes are by Claude (Opus 5.5), 24 Nov and 9 Dec 2026.

## Why dev5

dev4 checked `reconstruct`. The failover packages never called it: the ACTIVE sent raw state in DELTA and
BASELINE messages, and the SPARE applied it with `applyReplay` straight into `rtoImportState`, and took COMMIT
notices without looking at their epoch. So the replay path, the one that matters for failover, had no identity,
digest, seal or fencing check, and a deposed ACTIVE (older epoch) could still feed a rejoined SPARE. The grid
kit (`machine install candidate3`, `grid/rto2/`) still carried the dev3 core.

## What changed

- The envelope carries `epoch`, the activation epoch of the instance that made it, inside the digest
  (`alchemy.rto.digest/2`).
- `AlchemyRTO~captureReplay(app, state, sequence, committedSequence [, sealer])`: an image for the other
  replicas of one logical job. Root is `rtoReplayIdentity` (the logical job, e.g. RUN1, shared by ACTIVE and
  SPARE; `rtoIdentity` stays per instance).
- `AlchemyRTO~admitReplay(env, app [, verifier])`: `RTO_FENCED` when the envelope's epoch is older than the
  replica's, then the dev4 checks against the logical identity (schema, sequence, `RTO_WRONG_TARGET`,
  `RTO_STALE`, `RTO_DIGEST`, `RTO_SEAL`).
- `AlchemyClusteredApp~applyReplayEnvelope(env, committed [, verifier])` and `~acceptReplayCommitAt(sequence,
  epoch)` (a commit notice from an older epoch is refused).
- `AlchemyClusteredApp` now requires `AlchemyRTO.cls`.

## Tested

- `tests/run_tests.sh`: the dev4 two-process checks (20) unchanged, plus `tests/fence.rex` (9): epoch-1 image to
  an epoch-2 replica `RTO_FENCED`; another logical job `RTO_WRONG_TARGET`; changed state `RTO_DIGEST`; another
  key `RTO_SEAL`; older than committed `RTO_STALE`; replica untouched after each refusal; a current image over
  the wire applied; an epoch-1 commit notice refused, the epoch-2 one commits. ooRexx 5.3.0 r13196.
- ChatGPT's failover regressions, run with this core and the job sending sealed envelopes (seal key derived
  from the pair key for this one purpose): `run_local_rto2_failover.sh` (ACTIVE 1..5, kill -9, PROMOTE epoch 2,
  SPARE 6..10) PASS, and `run_local_rto2_reform_failover.sh` (A 1..5, B 6..10, A rejoins from a sealed
  baseline, A 11..15, two kills) PASS. Both test scripts needed the listener's seventh argument (the promotion
  host allowlist), which the dev1 listener requires and the scripts did not pass.

In deployment the crypto runs on Foreign Runtime (RexxOSFastCryptoProbe, required by every RTO2 participant);
these tests run the plain ooRexx crypto.

# alchemy_rto_core v0.1-dev4: RTO2's core, with the receiver's checks

Architecture: Tom Dyer. Coding: the dev3 core came from `rexxos_rto2_grid_v0.1-dev15`
(`rto2/`); the dev4 changes are by Claude (Opus 5.5), 24 Nov 2026. Crypto:
`oorexx_crypto_v0.8.3` (SHA-512, HMAC-SHA-512, Ed25519, plain ooRexx).

## Why

RTO2's core sends **state, never code**: the receiver supplies an object of its own
installed class, reconstruction is inert, and bind and activate are separate steps.
That is the right design (the older `oorexx_rto` ships method source and runs it on the
receiver; see the note at the end).

A two-process probe of dev3 showed `AlchemyRTO~reconstruct` checked nothing before it
called `rtoImportState`:

| attack | dev3 | dev4 |
|---|---|---|
| envelope for C1:MI-A applied to OTHER:MI-Z | accepted | `RTO_WRONG_TARGET` |
| schema `not.rto/9` | accepted | `RTO_SCHEMA` |
| state changed after capture | accepted | `RTO_DIGEST` |
| an older capture over newer committed state | accepted | `RTO_STALE` |
| state changed and digest recomputed | (no digest) | `RTO_SEAL` when a verifier is given |
| lifecycle after reconstruct | not recorded | `RECONSTRUCTED`, then `BOUND`, `ACTIVE` |

## What changed

- `capture(obj, sequence, committedSequence [, sealer])` adds a SHA-512 digest over a
  canonical form of the envelope (sorted keys, length-prefixed strings) and, with a
  sealer, a seal over that digest.
- `reconstruct(result, target [, verifier])` runs `admit` first: schema, sequences,
  root = `target~rtoIdentity`, not older than the target's `committedSequence`, digest,
  and (with a verifier) the seal.  Each failure raises SYNTAX 93.900 whose text starts
  with its code.  Nothing reaches the target unless every check passes.
- Wire form: `envelope~toWire` (JSON) and `.AlchemyRTOEnvelope~fromWire(text)`;
  `.AlchemyRTOCaptureResult~of(envelope)`.
- Sealers and verifiers:
  - `AlchemyRTOHmacSealer(keyId, keyHex)`: a shared key in one trust domain; it both
    seals and verifies.
  - `AlchemyRTOEd25519Sealer(keyId, privateHex)` on the sender and
    `AlchemyRTOEd25519Verifier~new~trustKey(keyId, publicHex)` on the receiver: the
    receiver can check a seal and never make one.
- `AlchemyClusteredApp~rtoLifecycle` records its state; `rtoLifecycleState` reads it.

A digest without a verifier detects damage, not an attacker (one who recomputes it gets
through; the tests say so).  Between nodes, pass a verifier.

Cost, ooRexx 5.2 in plain Rexx: SHA-512 is about 0.3 ms per byte for large states,
HMAC about 0.15 s, Ed25519 about 1 s per sign or verify.  The seal covers the 128-character
digest, so its cost does not grow with the state.

## Tests

```
bash tests/run_tests.sh
```
`send.rex` captures in one process; `recv.rex` reconstructs in another and tries every
attack above.  20 checks; pass on ooRexx 5.2.0 and 5.3.0.

## Not changed

`RTO2CountJob.cls` (the qualification job) is copied unchanged.  The grid's RPC, XTP and
queue paths are not touched or tested here.

## The older oorexx_rto

`packages/oorexx_rto` (RTOSerializer, RTOSecurityManager, wire label `oorexx.rto.v2`)
rebuilds classes from method source sent by the sender.  Probed on 24 Nov: shipped
`init`, leaf and superclass methods all ran `address system` on the receiver with
RTOSecurityManager supplied; no digest is checked.  Do not point it at an MU.  NotNotes
uses RTOSecurityManager and needs its own check.
