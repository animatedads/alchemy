# Safety30 candidate5 — NIP timer / reset findings

Status: evidence note for the **UNSEALED** Safety30 continuation.

## Authority corpus

The guest remains the exact Jay Maynard February 2003 OS/360 MVT turnkey:

- archive: `TURNKEYMVTJAY1(5).zip`
- archive SHA-256: `f2e5a31c26267284c9d77d7b106c7a65d1f2d4f0767d5ca70f99ebff6a350d7d`
- IPL pack: `os360mvt/dasd/mvtres.350`
- MVTRES SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- NIP source authority: `os360/dlibs/Modgen2/IEAANIP.txt`
- Jay Hercules-oriented generation patch: `os360mvt/jcl/fixgenlb.jcl`

## FF7062 is not a livelock

Source mapping identifies the observed `FF7062` loop as the normal NIP interval-timer operability test (`IEATIMER` / `IEALOOP1`). The source performs:

1. stores a six-hour value into low-core location 80 (`MVC 80(4),IEAVALUE`);
2. loads `IEACOUNT`;
3. executes `BCT 1,IEALOOP1`;
4. executes `TCH 0` to force VM/370 dispatch;
5. compares low-core 80 against the original six-hour value;
6. branches to `TMRNOPR` only if the timer did not decrement.

Jay's `fixgenlb.jcl` changes `&TIMBCTC` to `100000`, exactly matching the observed 100,000-count loop.

The live run observed the interval timer change from `62E08000` to `62E06200` over that loop. `CLC` produced CC=1, so `BNL TMRNOPR` was not taken. MVT therefore classified the interval timer as operative. The `IEA100I TIMER IS NOT WORKING` path is not the path being taken.

## FF70A0 is also normal initialization

Immediately after the timer-good path, `IEAANIP` enters `IEASETK`, which clears the storage key for every 2K block through installed storage. The observed `FF70A0`-family tight loop maps to that source and terminates normally. The prior continuation observed the 16 MB sweep complete and NIP leave the `FF70xx` region.

Therefore neither the 100,000-count timer test nor the storage-key sweep should be patched, accelerated as a semantic workaround, or classified as a boot livelock.

## Initial CPU reset defect found in candidate4

Candidate4's `IBM370CPU~resetForIPL` cleared all sixteen control registers to zero. The S/370 initial CPU reset contract used by LOAD/IPL requires non-zero initial values for the reset-defined control registers. Candidate5-reset corrects only this state:

```text
CR0  = 000000E0
CR2  = FFFFFFFF
CR14 = C2000000
CR15 = 00000200
```

All other CRs remain zero. GPR/FPR/prefix/stopped/instruction-count reset behavior is unchanged.

No external-interrupt delivery, I/O-interrupt delivery, timer acceleration, operator response, or fabricated device behavior is added with this correction.

## Reset A/B result

Using the exact Jay seven-DASD corpus plus supported console/display/printer devices, candidate4 and candidate5 follow the same guest trajectory through the current bounded comparison despite their different CR state.

At the sampled checkpoints:

```text
IC       IA      PSW                 candidate4 CR0/2/14/15             candidate5 CR0/2/14/15
0        000080  0000000000000080    00000000/00000000/00000000/0      000000E0/FFFFFFFF/C2000000/00000200
234332   00046C  000000008000046C    all zero                           reset values retained
239332   000600  00000000A0000600    all zero                           reset values retained
244332   FFE0AE  00000000B0FFE0AE    all zero                           reset values retained
249332   FFE262  00000000A0FFE262    all zero                           reset values retained
```

At every checkpoint the IA, PSW, low-core interval-timer value, CPU timer, active-I/O count, and completed-status count match between candidate4 and candidate5. Thus the reset correction is architecturally required but has not yet produced a behavioral boot divergence.

Evidence:

- `evidence/safety30_candidate5_reset_ab_through_249332.txt` (candidate4 portion plus candidate5 beginning)
- `evidence/safety30_candidate5_reset_landmarks_4x5000.log` (complete candidate5 four-chunk run)
- `evidence/safety30_c4_reset_ab_1000.log`
- `evidence/safety30_c5_reset_ab_1000.log`

## Current boot diagnosis

The current evidence rules out several attractive but unsupported fixes at this stage:

- the NIP interval-timer operability loop is functioning;
- the post-timer storage-key sweep is normal and terminating;
- early IPL / DASD discovery remains synchronous and does not yet establish a missing asynchronous-I/O-interrupt dependency;
- the initial-reset CR bug is real but does not alter the observed trajectory through IC 249332.

The next useful architectural frontier is therefore later NIP / normal OS initialization after the expensive CCKD discovery path. A deterministic whole-machine checkpoint just after the expensive media-discovery region would materially improve iteration speed and should be created from a real run rather than reconstructed from logs.
