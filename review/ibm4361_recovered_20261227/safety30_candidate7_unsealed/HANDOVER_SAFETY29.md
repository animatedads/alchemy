# Safety29 handover — control roundup + long-run MVT instrumentation

Safety29 is derived only from sealed Safety28.

- Safety28 archive SHA-256: `693f16b7459df79c5c447c4eaee68a2137f21206891d2e2cac5073f4eecdc0c0`
- supplied primary `MVTRES.350` SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- exact guest source: `TURNKEYMVTJAY1(1).zip` member `os360mvt/dasd/mvtres.350` (7,107,490 bytes; archive MD5 `4546e62e4f77663d29d2c5fd641fb8d1`)
- corpus identity: Jay Maynard February 2003 turnkey OS/360 MVT; **not** `OS360RICK1.zip` or another OS/360 variant
- qualification runtime: ooRexx 5.3.0 r13196 Internal Test Version
- normative architecture source: IBM GA22-7000-6

## What changed

Safety28 completed the Chapter 7 opcode roundup.  Safety29 continues the same
strategy into Chapter 10 rather than waiting for MVT to encounter each control
operation individually.

IBM's Chapter 10 summary contains 30 instruction entries.  Safety29 classifies
all 30 and now has executable handlers for the 19 entries whose required state
already exists in the current single-CPU machine nucleus.  The other 11 are
explicit wider-state seams rather than fabricated no-ops.  See
`CONTROL_ROUNDUP_SAFETY29.md` and its matrix regression.

New executable control operations:

`09 ISK`, `AC STNSM`, `AD STOSM`, `B6 STCTL`, `B7 LCTL`, `B202 STIDP`,
`B206 SCKC`, `B207 STCKC`, `B208 SPT`, `B209 STPT`, `B20A SPKA`, `B20B IPK`,
`B20D PTLB`, `B211 STPX`, `B212 STAP`, `B213 RRB`.

Already present Chapter-10 operations retained: `08 SSK`, `80 SSM`, `82 LPSW`.
B205/STCK remains from Safety26 but is a Chapter 7 instruction.

Safety29 also corrects SSK and the MVT storage-key-loop accelerator so both use
R1 bits 24-30 for the storage key.  The previous code accidentally selected a
high-order register byte.

## Timer semantics

SPT/STPT are backed by the existing durable `IBM370Clock` state.  The CPU timer
is now a bounded signed 64-bit counter and advances with the same deterministic
clock model already used by TOD: one guest instruction == one microsecond, so
X'1000' is subtracted per instruction.  Accelerated instruction ranges are
bit-for-bit equivalent.  A derived `cpuTimerInterruptPending` reports the
architectural request when the timer is negative.

External-interruption delivery for the CPU timer is **not** claimed by Safety29.

## Explicitly unimplemented Chapter-10 seams

Safety29 does not advertise:

- `B200 CONCS`, `B201 DISCS`, `AE SIGP` — multiprocessing/channel-set state;
- `83 DIAGNOSE` — model-dependent diagnostic contract;
- `B221 IPTE`, `B1 LRA`, `E501 TPROT` — complete DAT/protection/TLB machinery;
- `84 WRD`, `85 RDD` — direct-control facility;
- `B204 SCK` — writable durable TOD state transitions;
- `B210 SPX` — full global prefix transformation is not yet applied by ordinary
  storage accesses.

These are intentional architectural boundaries.  `test_cpu_control_roundup_matrix.rex`
prevents accidental advertisement of them.

## Long-run handoff for Codex

`run_mvt_long.sh` and `tests/probe_mvt_long_run.rex` are new.  They are intended
for the next execution environment to run the exact real MVT guest for hours if
necessary without losing the useful evidence when an outer timeout kills the
process.

The runner:

- hard-pins the known MVTRES.350 SHA-256;
- requires a distinct `MVT_MEDIA_ID` for any intentionally different OS/360
  variant;
- flushes progress records continuously;
- records every first-observed opcode (including B2 and I/O extended forms);
- records all 3215 output records;
- keeps a circular final 128-instruction trace;
- dumps registers/opcode counts on controlled stop;
- distinguishes guest/emulator stop from host timeout.

Recommended next run is documented verbatim in `LONG_RUN_GUIDE_SAFETY29.md`.
For Codex specifically, `CODEX_LONG_RUN_HANDOFF_SAFETY29.md` is the no-ambiguity handoff: it names `TURNKEYMVTJAY1(1).zip :: os360mvt/dasd/mvtres.350`, records both hashes, and explicitly forbids substituting `OS360RICK1.zip` or another OS/360 variant.

The current whole-machine freeze codec still cannot reconstruct the live real
3330 device, so the long runner is deliberately an evidence/progress harness,
not a resumable-MVT checkpoint mechanism.

## Qualification

Safety29 qualification on the supplied debug runtime:

- **189** `.cls/.rex` sources compile;
- **106/106** `test_*.rex` tests pass (split across fresh interpreter processes
  because the full debug-runtime suite exceeds one bounded host window);
- exact `MVTRES.350` media test passes;
- real mechanical IPL passes at `PSW=0000000000000080`, CCHHR `0/0/4`;
- long-run harness smoke test reaches ICOUNT 229632 with the correct pinned
  media and preserves a 128-entry circular tail; this is a harness test, **not**
  a newly promoted guest frontier.

## Real-MVT frontier discipline

No new full-trajectory frontier is claimed by Safety29.  The last sealed
independent whole-MVT trajectory remains Safety27 at X'8C'/SRDL:

- IA `0071D0`
- ICOUNT `641846`
- bytes `8C40000C5D40`

Safety28 already supplies permanent SRDL and normal Divide immediately after it.
Safety29 is intentionally prepared so the next long Codex run can move beyond
that point without repeatedly stopping on already-known deterministic control
instructions.

## Storage Fabric

No Storage Fabric runtime dependency has been introduced.  The compatibility
architecture remains a separate adapter seam in
`docs/STORAGE_FABRIC_COMPATIBILITY_v0.1.md`.
