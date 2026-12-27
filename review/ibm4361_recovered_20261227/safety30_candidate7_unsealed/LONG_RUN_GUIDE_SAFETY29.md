# Safety29 — long real-MVT run guide

Safety29 adds a purpose-built long-duration integration harness so the next
execution environment can run the real guest until it reaches a genuine new
architectural boundary, a quiescent wait, or the host's wall-time limit.

## Pinned historical guest — CODEX MUST USE THIS ONE

The long run is **not** against a generic OS/360 image.  It is pinned to the
Jay Maynard February 2003 turnkey OS/360 MVT corpus supplied in this project as:

- source archive: `TURNKEYMVTJAY1(1).zip`
- exact archive member: `os360mvt/dasd/mvtres.350`
- extracted filename used by the emulator: `MVTRES.350`
- byte length: `7107490`
- SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- MD5 recorded by the supplied archive: `4546e62e4f77663d29d2c5fd641fb8d1`
- IPL device: X'0350', emulated as IBM 3330-family DASD
- console used by the harness: X'001F' (3215)

The archive member was re-hashed directly during the Safety29 seal and matches
the SHA-256 above.  **Do not substitute `OS360RICK1.zip`, another MVT pack, or
one of the other OS/360 variants.**  Those are separate guest corpora.

`run_mvt_long.sh` verifies this SHA-256 before starting.  A different OS/360
variant is never silently treated as the same guest.  To run another corpus,
set both:

```sh
ALLOW_OTHER_MEDIA=1
MVT_MEDIA_ID=<distinct-variant-id>
```

and pass that image explicitly.

## Recommended Codex invocation

After setting the same external dependencies used by `run_tests.sh`:

```sh
export REXX=/path/to/rexx
export ALCHEMY_OBJECTS_ROOT=/path/to/alchemy_objects_v0.8
export OOREXX_CRYPTO_ROOT=/path/to/oorexx_crypto_v0.8.3
export MSQLSHIM_ROOT=/path/to/msqlshim_v0.21.2

./run_mvt_long.sh \
  /path/to/MVTRES.350 \
  evidence/codex_mvt_long_run.log \
  12h \
  0 \
  100000 \
  1000
```

Arguments are:

1. media path;
2. log path;
3. outer wall-time (`0` means no wrapper timeout; GNU `timeout` durations such
   as `12h` are accepted);
4. maximum emulator ticks (`0` means unlimited);
5. progress interval in guest instructions;
6. number of consecutive wait ticks without active I/O before declaring a
   `QUIESCENT_WAIT` boundary.

## What is recorded

The ooRexx probe flushes evidence continuously, rather than waiting for normal
termination:

- exact media identity and SHA-256;
- post-IPL PSW and DASD CCHHR;
- every first-observed opcode, with B2 and I/O extended opcodes distinguished;
- guest-instruction progress records;
- all newly produced 3215 console output records as exact hex plus command code;
- current active/completed I/O counts;
- CPU timer progress;
- a circular final 128-instruction pre-execution trace;
- GPR and CR state at a controlled stop;
- opcode counts and first-use ledger;
- host syntax boundary, if one occurs.

If GNU `timeout` terminates the process, the wrapper appends
`HOST_TIMEOUT_OR_TERMINATION`.  The last already-flushed `PROGRESS` / `FIRST`
records are then the durable evidence; no guest failure should be inferred from
wrapper RC124 alone.

## Stop meanings

- `UNSUPPORTED` — genuine current implementation coverage boundary.
- `HOST_SYNTAX` — host ooRexx failure while executing a guest operation; this is
  an emulator defect/boundary, not a guest stop.
- `STOPPED` — CPU entered stopped state.
- `QUIESCENT_WAIT` — CPU is waiting with no active channel program for the
  configured number of ticks.  Inspect pending completion/timer/interrupt state;
  this may expose the next interrupt-delivery seam.
- `LIMIT` — requested emulator tick cap reached normally.
- `HOST_TIMEOUT_OR_TERMINATION` — outer process limit, not a guest verdict.

## Checkpoint limitation

The current general freeze codec does not reconstruct a live real-3330 device,
so this harness does **not** claim a resumable whole-machine checkpoint for the
MVT run.  It intentionally produces forensic progress evidence instead.

A future 3330/media freeze contract should identify the mounted medium by stable
media identity/digest (and ultimately the Storage Fabric compatibility seam),
not embed or silently substitute a multi-megabyte disk image.
