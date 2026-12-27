# Safety30 candidate4 — structured evidence continuation handover

Status: **UNSEALED candidate**. Do not promote this archive as a Safety30 seal.

## What candidate4 establishes

Candidate4 implements the Logging boundary requested by the candidate3 handover without changing intended guest behavior. `IBM370ChannelSubsystem` can emit structured diagnostic events to `IBM4361Machine`; the machine enriches them with instruction count, IA, PSW and timer context; `IBM370LoggingEvidenceSink` maps those records to genuine ooRexx Logging v0.7 `LogEvent` objects. The sink/logger are diagnostic-only and excluded from freeze/checkpoint state.

Implemented event families include `s370.ipl.phase`, `s370.io.attempt`, `s370.io.complete`, `s370.console.write`, `s370.console.read_request`, `s370.console.operator_input`, and observer-generated `s370.cpu.loop_landmark` / `s370.io.summary`. Canonical `0x....` fields preserve device and CCW leading zeroes in JSON-like projections.

The channel subsystem de-duplicates repeated observations of the same pending 3215 READ INQUIRY. This is evidence de-duplication only: the real channel program stays pending at the same CCW until an operator record is supplied, then completes through normal device/channel semantics.

## Exact Jay topology

Authoritative guest remains Jay Maynard February 2003 OS/360 MVT. The observer attaches only:

- X'001F' — 3215 console
- X'0150' — SYSRES / `sysres.150`
- X'0151' — WORK01 / `work01.151`
- X'0152' — HERC01 / `herc01.152`
- X'0153' — SPOOL1 / `spool1.153`
- X'0350' — MVTRES / `mvtres.350`
- X'0351' — DLIB01 / `dlib01.351`
- X'0352' — WORK02 / `work02.352`

It deliberately does not fabricate success for the configured-but-unimplemented 2501, 3525, 1403, 3420 or 3270 devices.

MVTRES.350 authority SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`. Exact hashes for all seven media members are recorded in `evidence/mvt_safety30_logging_smoke_1000.log.prepare`.

## Non-perturbation qualification

The 1000-tick candidate4 Logging run matches candidate3's topology smoke exactly at the boundary:

- candidate3: `tick=1001 IC=230332 IA=000382 PSW=0000000080000382 console=0 ioAttempts=75`
- candidate4: `tick=1001 IC=230332 IA=000382 PSW=0000000080000382 console=0`, with 75 `s370.io.attempt` events

Both have the same four control-I/O variants and counts: SIO 0350 CC0 = 6; TIO 0350 CC0 = 1; TIO 0350 CC1 = 6; TIO 0350 CC2 = 62. See `evidence/safety30_candidate4_ab_equivalence.txt`.

The candidate4 run additionally records 85 structured 3330 CCW-completion events while forwarding only first distinct variants plus summaries to Logging. This sparse adapter is intentional: observation must not become the emulator's clock.

## Qualification

Using the user-supplied ooRexx 5.3.0 r13196 Internal Test Version:

- 202 `.cls` / `.rex` sources compile: PASS.
- 10 top-level shell runners pass `bash -n`.
- focused Safety30 evidence test: PASS.
- focused ooRexx Logging v0.7 adapter test: PASS.
- legacy 3215/TCH/3330 focused tests: PASS.
- runtime test set: 110/111 complete PASS after standalone reruns.
- `test_ipl_channel_replay.rex` exceeds the 12-second bounded test window while computing the existing pure-ooRexx SHA-512 freeze digest. The same bounded timeout is reproduced against untouched candidate3, so this is recorded as a baseline performance limit rather than a candidate4 semantic regression.

The three first-pass `SENDWITH did not return a result` observations from the batched harness (`CLM live`, `CLM promotion`, `STCK promotion`) all PASS standalone in candidate4; STCK also PASSes candidate3 standalone. They are retained in raw regression evidence rather than silently removed.

## What the current evidence does *not* establish

Candidate3's deeper topology run remains the current evidence that MVT later performs a broad device scan and real I/O against additional Jay DASD units. Candidate4's structured observer has not yet been run to the established Safety29 `IA=018AAA` / ~5.5M macro-cycle in this bounded environment.

No genuine MVT 3215/3270 console WRITE or READ INQUIRY has yet been observed on that trajectory. Therefore do **not** claim MVT is waiting for operator input, and do not inject a boot answer or memory value.

CPU-timer/external-interrupt delivery also remains untouched. It becomes the next control-path investigation only if the long structured run reaches the old loop without exposing a relevant console/device wait.

## Next continuation

1. Run `run_mvt_logging_observe.sh` in a host environment where the pure ooRexx workload can reach the Safety29 loop region without an outer execution bound.
2. Compare structured I/O summaries between successive `018AAA` landmarks, especially the 1.2M and 4.3M legs.
3. Capture the first genuine `s370.console.write` or `s370.console.read_request` if one occurs. Drive operator input only through the real 3215 pending CCW/attention semantics.
4. If no console/device dependency explains the 5.5M recurrence, instrument CPU-timer negative transition, external-mask/CR0 eligibility, interruption priority, old/new PSWs and return path.
5. Keep Safety30 unsealed until that produces a reproducible behavioral advance.

## Supplied authority roll-ups

- candidate3 handover ZIP SHA-256: `bebaedc055d87b79e72998bcb741dfab00eb19ad1b64491ccd47c46ffcc45603`
- `oorexxapis(20260916-015729).zip`: `bd12388cdb358fd8d318fcdee84f13d6b77eee81e8066b2e209a5ccb37018352`
- ooRexx Logging v0.7 package within that roll-up: `df271691ec0bb497367feadacf9ee36cb7d2e70d7f2266599360cc89d36ab7cc`
- `TURNKEYMVTJAY1(5).zip`: `f2e5a31c26267284c9d77d7b106c7a65d1f2d4f0767d5ca70f99ebff6a350d7d`
