# Safety30 candidate5-reset — initial CPU reset correction handover

Status: **UNSEALED candidate**. Do not promote this archive as the Safety30 seal.

## What changed from candidate4

Candidate5-reset makes one bounded architectural correction: `IBM370CPU~resetForIPL` no longer leaves every control register zero after the initial CPU reset performed by LOAD/IPL.

The initial values are now:

```text
CR0  000000E0
CR2  FFFFFFFF
CR14 C2000000
CR15 00000200
```

All other CRs are reset to zero. GPRs, FPRs, PSW, prefix, stopped/check-stopped state and instruction count keep the existing reset behavior.

The ordinary CPU constructor remains zero-initialized. The non-zero values are applied specifically by `resetForIPL`, preserving the distinction between object construction and an architectural initial CPU reset.

No interrupt-delivery path was added with this change.

## Why this change is separate from the boot hypothesis

The prior continuation established that candidate4's all-zero IPL CR state is architecturally incorrect. Candidate5 corrects that defect without bundling a speculative external-interrupt or I/O-interrupt implementation into the same experiment.

That separation paid off: candidate4 and candidate5 still execute the same MVT path through `IC=249332` even though their reset control-register state differs throughout that window. The correction is therefore retained as architecture work, but it is **not** claimed as the MVT boot fix.

## Source-mapped NIP loops

The exact Jay turnkey source also resolves two previously suspicious loops:

- `FF7062` maps to `IEATIMER/IEALOOP1`, the interval-timer operability test. Jay's `fixgenlb.jcl` sets its loop count to exactly 100000. The live low-core timer decrements and the guest takes the timer-operative path.
- the following `FF70A0`-family loop maps to `IEASETK`, which zeros the storage key for each 2K block and terminates normally.

Do not patch either loop as a livelock. See `NIP_BOOT_FINDINGS_SAFETY30_CANDIDATE5.md`.

## Qualification

Using the supplied ooRexx 5.3.0 r13196 Internal Test Version and external dependencies from `oorexxapis(20260916-015729).zip`:

- 204 Rexx sources compile: PASS.
- 10 top-level shell runners pass `bash -n`.
- 112/112 runtime test programs have PASSed across the split qualification.
- `test_ipl_channel_replay.rex`, previously performance-bound in candidate4's 12-second run, PASSes candidate5 under a 20-second bound.
- exact Jay real-media test: PASS.
- exact Jay mechanical MVT IPL test: PASS (`PSW=0000000000000080`, CCHHR `0/0/4`).
- reset contract test: PASS through both direct CPU reset and the real machine IPL entry point.

See `QUALIFICATION_SAFETY30_CANDIDATE5_RESET.md`.

## Reset A/B evidence

At tick 1001, candidate4 and candidate5 are identical:

```text
IC=230332
IA=000382
PSW=0000000080000382
console=0
I/O attempts=75
```

The chunked comparison remains trajectory-identical through `IC=249332`:

```text
IC       IA      PSW
234332   00046C  000000008000046C
239332   000600  00000000A0000600
244332   FFE0AE  00000000B0FFE0AE
249332   FFE262  00000000A0FFE262
```

Candidate4 has zero CR0/2/14/15 at those points; candidate5 retains `E0 / FFFFFFFF / C2000000 / 00000200`. Timers and channel state also match.

## Current practical frontier

The next expensive boundary is CCKD decompression / broad DASD discovery. A diagnostic per-tick run reached only around IC 250K before the host execution window ended; that is a host-cost observation, not a guest stop.

The next continuation should create a deterministic whole-machine freeze **from a real run** after the expensive discovery/NIP region, then use that checkpoint for repeated architectural experiments. Do not synthesize that state from logs.

Once resumed later in boot, continue to distinguish:

1. synchronous TIO-harvested device work;
2. the first real completion that requires asynchronous I/O interruption;
3. the first real MVT 3270/3215 console CCW or attention dependency;
4. external timer/interrupt eligibility only where the guest PSW/CR state actually requests it.

## Non-claims

Candidate5-reset does not:

- solve or seal Safety30;
- claim MVT is waiting for operator input;
- inject ENTER or write guest memory behind the device/channel path;
- implement asynchronous I/O interruption delivery;
- implement CPU-timer external interruption delivery;
- change 3330, 3215, 3270, printer, tape, or unit-record semantics beyond candidate4.

## Authority identities

- `TURNKEYMVTJAY1(5).zip`: `f2e5a31c26267284c9d77d7b106c7a65d1f2d4f0767d5ca70f99ebff6a350d7d`
- MVTRES.350: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- `oorexxapis(20260916-015729).zip`: `bd12388cdb358fd8d318fcdee84f13d6b77eee81e8066b2e209a5ccb37018352`
- candidate4 handover ZIP: `501efc55d9236dab3f0434febb1a38b9ab8b1f8655f20ff57777fe655fd13378`
