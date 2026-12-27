# Safety30 candidate5-reset qualification record

Status: **UNSEALED reset-correctness continuation candidate**.

Runtime: Open Object Rexx 5.3.0 r13196 - Internal Test Version.

## Change under qualification

Only `IBM370CPU~resetForIPL` changes guest-visible architectural state. LOAD/IPL initial CPU reset now initializes:

- CR0 = `000000E0`
- CR2 = `FFFFFFFF`
- CR14 = `C2000000`
- CR15 = `00000200`

All remaining CRs remain zero. No external-interrupt delivery, I/O-interrupt delivery, timer, channel, device, or operator semantics are added or changed intentionally.

`tests/test_initial_cpu_reset.rex` verifies both direct CPU reset and the real `IBM4361Machine~beginInitialProgramLoad` entry point.

## Static / compile

- 204 `.cls` / `.rex` sources compile successfully under r13196.
- 10 top-level shell runners pass `bash -n`.
- No Alchemy Objects, Crypto, msqlshim, Journal Pointed State, or Logging source is vendored.

Evidence:

- `evidence/safety30_candidate5_fast_qualification.log`
- `evidence/safety30_candidate5_shell_syntax.log`

## Runtime regressions

The 112-test runtime set was completed in split qualification because one outer batch reached the execution-tool wall-clock bound after 109 tests had started. No test failure was recorded.

The remaining tail was then executed directly, and the previously bounded `test_ipl_channel_replay.rex` was rerun separately. Final qualification accounting:

- 112/112 test programs: PASS at least once under the supplied r13196 runtime.
- `test_ipl_channel_replay.rex`: PASS under a 20-second bound (`evidence/safety30_candidate5_ipl_channel_replay_bounded.log`).
- exact `test_real_media.rex` against Jay `mvtres.350`: PASS.
- exact `test_real_mvt_ipl.rex` against Jay `mvtres.350`: PASS, IPL PSW `0000000000000080`, CCHHR `0/0/4`.

The main split log contains 111 PASS lines because the two real-media tests first self-skipped without an explicit media argument and were subsequently rerun with the exact pinned Jay image; the slow replay PASS is recorded in its separate bounded log. Together those runs cover all 112 test programs successfully.

## Focused reset / control qualification

PASS:

- `test_initial_cpu_reset.rex`
- `test_cpu_control_roundup_registers.rex`
- `test_ipl_first24.rex`
- `test_ipl_completion.rex`
- `test_cpu_tch.rex`
- `test_safety30_evidence_seam.rex`
- `test_safety30_logging_adapter.rex`

The candidate4 structured evidence and Logging v0.7 boundaries therefore remain intact.

## Exact Jay reset A/B

Archive SHA-256:
`f2e5a31c26267284c9d77d7b106c7a65d1f2d4f0767d5ca70f99ebff6a350d7d`

MVTRES SHA-256:
`095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`

Candidate4 and candidate5 are exactly identical at the 1001-tick short boundary:

- `IC=230332`
- `IA=000382`
- `PSW=0000000080000382`
- console output `0`
- control-I/O attempts `75`
- same four SIO/TIO condition-code variants

The runTicks landmark comparison continues the same result through `IC=249332`. Candidate4 retains zero CR0/2/14/15; candidate5 retains the corrected reset values, while IA/PSW/timers/channel state remain identical.

Evidence:

- `evidence/safety30_c4_reset_ab_1000.log`
- `evidence/safety30_c5_reset_ab_1000.log`
- `evidence/safety30_candidate5_reset_landmarks_4x5000.log`
- `evidence/safety30_candidate5_reset_ab_through_249332.txt`

## NIP findings retained

Source mapping against the exact turnkey `IEAANIP.txt` and `fixgenlb.jcl` establishes that the observed 100,000-count `FF7062` loop is the timer-operability test and the following `FF70A0` loop is the normal 2K storage-key sweep. The live timer comparison takes the timer-operative path. See `NIP_BOOT_FINDINGS_SAFETY30_CANDIDATE5.md`.

## Non-claims

Candidate5-reset does not claim that correcting reset CRs fixes the OS/360 MVT boot. It has not produced a trajectory divergence through the qualified bounded region.

It also does not claim or add:

- asynchronous I/O-interruption presentation;
- CPU-timer external-interruption presentation;
- an operator autopilot or injected ENTER;
- fabricated 2501/3525/3420 semantics;
- a Safety30 seal.

The candidate remains unsealed while the boot investigation advances beyond the expensive CCKD/device-discovery region.
