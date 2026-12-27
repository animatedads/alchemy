# Safety30 candidate7 — completed-status checkpoint handover

Status: **UNSEALED candidate**. **Safety29 remains the sealed implementation head**.

## Why candidate7 exists

Candidate6 made the first useful deterministic whole-machine checkpoint seam, but continuation found one state-loss hole at exactly the architectural frontier we care about.

The channel subsystem already distinguishes:

1. an active channel program;
2. a completed program whose status is waiting for guest `TIO`;
3. future pending asynchronous interruption events.

Candidate6 encoded (1), rejected (3), but did not encode the rows behind (2). A checkpoint taken between CCW completion and guest `TIO` could therefore reload with `completedStatusCount=0`. That is architecturally incorrect even though ordinary candidate6 qualification did not hit that interstitial state.

## Candidate7 change

`IBM4361_CHECKPOINT/2` now records completed-but-unharvested channel status as explicit records:

```text
COMPLETION <device> <next-ccw-address> <unit-status> <channel-status> <residual>
```

`IBM370ChannelSubsystem` gains bounded checkpoint-facing accessors/restoration:

- `completedStatusNumbers`
- `completedStatus(number)`
- `restoreCompletedStatus(number,status)`

Restoration validates that the referenced device is attached, rejects duplicate completion status, and rejects a completed status for a device that simultaneously has an active channel program.

The guest-visible behaviour remains the existing channel contract: the restored status is presented by a real `TIO`, written into the real CSW at low core X'40', and consumed exactly once.

## Compatibility

The candidate7 loader accepts both:

- `IBM4361_CHECKPOINT/1` — candidate6 format, which has no completion rows and is interpreted as completion-count zero;
- `IBM4361_CHECKPOINT/2` — candidate7 format with explicit completed status.

A candidate6-generated v1 fixture is carried under `tests/fixtures/candidate6_checkpoint_v1_minimal.state` and the compatibility test proves v1 load followed by v2 refreeze.

The older `IBM4361State/2` freeze/replay contract is still untouched.

## Deliberate boundary

Candidate7 still refuses checkpoints containing `pendingInterruptCount != 0` because the emulator has not yet defined or delivered the asynchronous System/370 I/O-interruption event contract. It does **not** guess that structure merely to make serialization convenient.

This is intentional. Completed status available to `TIO` is already implemented architectural state; asynchronous interruption delivery is a separate next-stage machine feature.

## Qualification

Using the user-supplied ooRexx 5.3.0 r13196 debug runtime and the exact candidate5 dependency rollup `oorexxapis(20260916-015729).zip`:

- 211 Rexx/class sources compile with `rexxc`;
- 10 top-level shell runners pass `bash -n`;
- all 116 `tests/test_*.rex` programs were exercised in bounded batches;
- 114 PASS;
- 2 SKIP only because exact Jay media was not mounted (`test_real_media.rex`, `test_real_mvt_ipl.rex`);
- no runtime test failure remains.

Specific new proof:

- a real 3215 NOP is started by SIO and completed;
- checkpoint is taken **before TIO** with one completion pending;
- reload retains that status byte-for-byte;
- refreeze is byte-identical;
- guest TIO returns CC1, writes CSW `000001080C000000`, consumes the status once;
- the following TIO returns available/CC0.

Candidate6 checkpoint device/media tests, reset semantics, 3215, 3270, 1403, 3330, Logging v0.7 evidence, and legacy freeze/replay all remain passing.

## Next real-media move

With the exact Jay seven-volume corpus mounted:

1. capture a v2 checkpoint after the expensive NIP/device-discovery region;
2. prove immediate reload/refreeze identity;
3. resume repeatedly;
4. stop at the first completed I/O status that is not harvested synchronously by TIO, or at the first actual console read/attention dependency;
5. only then define the asynchronous I/O interruption-delivery contract if the guest state requires it.

Do not use TK5 as a substitute for this Jay MVT experiment. TK5 remains a later MVS 3.8J qualification corpus.
