# Safety30 candidate6 checkpoint qualification

Status: **unsealed candidate**. Safety29 remains the sealed implementation head.

## Recovered authority

Candidate6 continues from the recovered `Safety30 candidate5-reset` handover,
not from a reconstructed candidate1 tree. Candidate5 already contains the
3215 REQUEST/read path, local 3270 and 1403 device models, structured `s370.*`
evidence through ooRexx Logging v0.7, exact Jay seven-3330 topology probes and
the S/370 initial-reset correction.

The dependency authority used here is the exact candidate5 rollup
`oorexxapis(20260916-015729).zip`, SHA-256
`bd12388cdb358fd8d318fcdee84f13d6b77eee81e8066b2e209a5ccb37018352`.
Qualification used the user-supplied ooRexx 5.3.0 r13196 debug Debian package.

## Candidate6 change

`IBM4361Checkpoint.cls` defines `IBM4361_CHECKPOINT/1` as a separate contract.
The existing `IBM4361State/2` format is intentionally unchanged.

The new codec preserves active channel CKD `fileMask`/`indexMark`, which the
legacy freeze format does not encode, and explicitly serializes the candidate5
3330, 3215, 3270 and 1403 device states.  3330 reconstruction requires an
explicit media resolver and verifies both media ID and digest before state is
restored.

## Qualification performed

- New checkpoint source compiles with ooRexx 5.3.0 r13196.
- Both exact-Jay capture/resume probes compile with r13196.
- `test_checkpoint_devices.rex`: PASS. Covers 3330 + 3215 + 3270 + 1403,
  active CKD channel state, file mask/index mark, and byte-identical refreeze.
- `test_checkpoint_media_fail_closed.rex`: PASS. Missing resolver and wrong
  media digest are rejected.
- Focused unchanged-seam regressions PASS:
  initial CPU reset, 3215 console, 3215 REQUEST attention, 3270 console,
  1403 printer, 3330 search-key semantics, Safety30 evidence seam, Logging v0.7
  adapter, and legacy IBM4361State/2 freeze/replay.

A broad `run_tests.sh` invocation was also started from the package root.  It
compiled 207 sources at that point and completed 67 runtime tests before the
execution window interrupted `test_freeze_replay` with a host HALT.  The same
freeze/replay test subsequently PASSed standalone in the focused qualification.
The first broad attempt's earlier CLM failure was reproduced in unchanged
candidate5 when launched from outside the package root and traced to that
legacy test reading a relative `evidence/...` source; it is not a candidate6
regression.  No claim of a completed all-tests broad sweep is made.

## Real-media boundary

The exact Jay Maynard turnkey archive/media is not available in this session.
Therefore `probe_mvt_safety30_checkpoint_capture.rex` and
`probe_mvt_safety30_checkpoint_resume.rex` are compile-qualified only here.
They must be run against the exact pinned Jay seven-volume corpus before this
checkpoint seam can become seal evidence.  The uploaded TK5 corpus is a later
MVS 3.8J qualification target and is not substituted for the Jay MVT corpus.

## Next experiment

Capture a checkpoint after the expensive real Jay NIP/device-discovery phase,
immediately reload and byte-refreeze it, then resume from that checkpoint to
locate the first dependency on synchronous TIO harvesting, asynchronous I/O
interruption, operator input, or CPU-timer external interruption.
