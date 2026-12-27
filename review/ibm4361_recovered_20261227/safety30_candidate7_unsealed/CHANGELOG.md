## Safety30 candidate7 — completed-status checkpoint continuity

- Upgrades `IBM4361_CHECKPOINT/1` to backward-compatible `IBM4361_CHECKPOINT/2`.
- Fixes candidate6 state loss when a checkpoint lands after channel completion but before guest `TIO`.
- Adds explicit completed-status serialization/restoration and fail-closed validation.
- Adds candidate6-v1 compatibility fixture/test.
- Does not implement or synthesize asynchronous I/O interruption delivery.

# Changelog

## Safety22

- Added only the IBM-documented System/370 primary X'02' unassigned-opcode classification to the generic operation-exception seam; no `OP02` exists.
- Added exact X'02' permanent, pre-promotion live-journal, and live-to-permanent equivalence regressions.
- Retained recovered exact guest proof: PGMOLD `0004000160000070`, PGMNEW `00040000000002CA`, then 4,506 instructions to untouched `70 @ 000082 / 539172`.
- Added IBM manual-navigation metadata that distinguishes printed page numbers from physical PDF pages.
- Fresh qualification: 152 sources compile / 81 runtime tests pass under supplied ooRexx 5.3.0 r13196.

## Safety21

- Added only the guest-proven System/370 primary X'65' operation-exception classification to the generic architectural classifier; no `OP65` exists.
- Preserved exact recovered MVT evidence: old PSW `00040001A000006A`, complete new PSW `00040000000002CA`, then 1,703 successful instructions to untouched X'02' at `00006E / 534665`.
- Added direct, live-journal and live-to-permanent X'65' microstate regressions.
- Requalified the complete package at 147 compiled sources / 78 runtime tests on ooRexx 5.3.0 r13196.
- Used the supplied Crypto v0.8.3 Foreign Runtime/OpenSSL provider during qualification to avoid the intentionally slow portable SHA-512 fallback; emulator semantics are unchanged.
- Kept the assistant-authored `s370mvs` sphere separate and referenced its exact v0.2-dev1 digest as recovered project evidence.

## Safety20

- Added guest-proven System/370 X'D1' `MVN` / Move Numerics.
- Preserved true left-to-right destructive overlap, 24-bit address wrapping and
  unchanged condition-code semantics.
- Added exact MVT live journal retry, live-to-permanent equivalence, and a fresh
  whole-trajectory permanent-source replay.
- Advanced the real MVT frontier 1,565 successful instructions to unimplemented
  X'65' at `000066 / 532961`; no `OP65` was added.
- Made `run_tests.sh` discover standard ooRexx classes beside the selected
  runtime executable, including r13196 `json.cls` required by current Alchemy
  Objects v0.8.
- Added LLM Gopher v0.18-dev1 / `s370mvs` sphere dogfood and provenance notes.

Earlier project history remains in `CHANGES_SINCE_JOURNAL1.txt` and the
checkpoint-specific handovers.

## Safety23

- Added architecture-level specification preflight for X'70'/STE when R1 is not one of FPR 0/2/4/6; normal STE remains unimplemented and `OP70` remains absent.
- Added exact journal/live candidate proof and same-state promotion regressions at the real MVT `70E0 @ 000082 / ICOUNT 539172` frontier.
- Exposed the next causal boundary as already-implemented X'44'/EX targeting another invalid-R1 STE; Safety24 is EX-target architectural-exception propagation, not an opcode-coverage addition.
- Bounded source edit validated through LLM Gopher v0.21-dev1 against ooRexx 5.3.0 r13196.

## Safety24

- Repaired EX target architectural-exception propagation without adding OP44 or OP70.
- Proved that the exact invalid-R1 STE target of EX at `0004B6` raises specification exception attributed with EX's ILC/address, producing PGMOLD `00040006800004BA` and PGMNEW `00040000000002CA`.
- Added permanent, pre-promotion live-journal, and live-to-permanent same-state regressions for the EX-target path.
- Independent permanent whole-MVT replay advances 102,530 instructions beyond the repaired EX and reaches genuine missing X'4B' SH at `FFB5A8 / ICOUNT 641735`.
- Fresh qualification: 162 sources compile / 87 runtime tests pass under supplied ooRexx 5.3.0 r13196.

## Safety25

- Added guest-proven System/370 X'4B' `SH` / Subtract Halfword.
- Exact MVT journal/live retry at `FFB5A8 / ICOUNT 641735` proves R8 `+10` minus signed halfword `+9` -> R8 `+1`, CC2, operand unchanged.
- Added positive/zero/negative/sign-extension, unmasked-overflow, masked-overflow fail-closed, live-candidate and live-to-permanent same-state regressions.
- Independent permanent replay advances 94 guest instructions to the next causal failure: existing B205/STCK at `007120 / ICOUNT 641830` exposes the pre-existing malformed S-format address decode; Safety25 does not repair it.
- Fresh qualification: 167 sources compile / 90 runtime tests pass under supplied ooRexx 5.3.0 r13196.

## Safety26

- Repaired the pre-existing B205/STCK S-format effective-address construction exposed by real MVT at `007120 / ICOUNT 641830`; the old synthetic six-digit fragment blank-padded D2 and caused host ooRexx RC93.
- Pinned STCK against IBM System/370 architecture and made the currently reachable reset/power-on TOD state explicit as `NOT_SET`, giving CC1 while retaining the deterministic guest-only clock.
- Kept durable `IBM370_CLOCK_STATE/1` unchanged; no speculative SET CLOCK transition/persistence model was introduced.
- Added exact live journal/rewind STCK proof, focused addressing/clock regressions, live-to-permanent equivalence, and independent permanent whole-MVT replay.
- Advanced real MVT 13 further successful instructions to untouched X'BD' `CLM` at `007154 / ICOUNT 641844`; CLM remains the Safety27 frontier.
- Added a first-observation IPL ledger so one-shot initialization instructions are not mistaken for steady-state frequency evidence.
- Fresh qualification: 171 sources compile / 92 runtime tests pass under supplied ooRexx 5.3.0 r13196; Gopher v0.21 rules clean on Safety26 touched/new source.

## Safety27

- Added System/370 X'BD' `CLM` / Compare Logical Characters Under Mask from the exact real-MVT frontier `007154 / ICOUNT 641844`.
- Journal handoff proves unsupported atomicity, live-method survival across rewind, exact retry, and live-to-permanent same-state equivalence.
- Permanent CLM implements sparse register-byte selection in left-to-right order, contiguous storage comparison, first-inequality CC0/1/2, zero-mask one-byte access semantics, and 24-bit address wrap.
- Exact guest case R2=`00000002`, M3=1, EA=`0140C1`, storage=`03` produces CC1 with operands unchanged and advances to `007158 / 641845`.
- Independent permanent replay executes one further guest instruction and exposes untouched X'8C' `SRDL` at `0071D0 / ICOUNT 641846 / bytes 8C40000C5D40`.
- Fresh qualification: 177 sources compile / 95 runtime tests pass under supplied ooRexx 5.3.0 r13196; Gopher v0.21 rules clean on touched/new Safety27 source.

## Safety28

- Changed from one-frontier-at-a-time opcode promotion to a bounded IBM Chapter 7 general-instruction opcode roundup.
- Completed the Chapter 7 operation-code surface: 90/90 distinct summary entries now have permanent handlers (B205/STCK counted as extended opcode).
- Added MVCL, CLCL, MH, CVB valid path, M, D valid path, BXH, SRDL, SRDA, SLDA, TS, XI, CS, CDS, STCM, MVZ, TR, TRT, MVCIN and MVO; advertised existing MVN.
- Repaired BXLE alias/original-compare semantics, ICM mask/fetch/CC semantics, and MVC/OC/XC destructive overlap.
- Added even-pair/alignment specification preflight for the new pair/atomic instructions.
- Added focused arithmetic, shift/branch, string/byte, long/atomic, inverse/offset and specification regressions.
- Fresh Safety28 qualification: 183 sources compile and 101/101 runtime tests pass via split debug-runtime qualification; exact MVT media and mechanical IPL regressions remain green.
- No new full-MVT post-D frontier is claimed: a bounded long replay hit host wall time at ICOUNT 259336, not a guest failure. Last sealed full trajectory remains Safety27 `0071D0 / 641846` SRDL.
- Added a documentation-only Storage Fabric compatibility seam; no Storage Fabric runtime dependency is introduced.

## Safety29

- Continued the opcode-roundup strategy into the complete 30-entry IBM
  System/370 Chapter 10 control-instruction summary; 19 entries are now
  executable in the current single-CPU nucleus and all 11 wider-state seams are
  explicitly classified rather than faked.
- Added ISK, STNSM, STOSM, STCTL, LCTL, STIDP, SCKC, STCKC, SPT, STPT, SPKA,
  IPK, PTLB, STPX, STAP and RRB; retained SSK, SSM and LPSW.
- Corrected SSK and its MVT boot-loop accelerator to use storage-key bits 24-30
  from the low byte of R1; added explicit PSW-key accessors and deterministic
  virtual 4361 CPU identity/address.
- Completed deterministic CPU-timer stepping at X'1000' per emulator-defined
  guest microsecond/instruction, including accelerated instruction ranges, and
  exposed the derived negative-timer interruption request without fabricating
  external-interruption delivery.
- Added `run_mvt_long.sh` / `probe_mvt_long_run.rex`: exact media pinning,
  separately identified alternate-media policy, flushed progress/first-use
  opcode/console evidence, 128-instruction tail, register dump and explicit
  host-timeout handling for the next long Codex run.
- Fresh qualification: 189 sources compile and 106/106 runtime tests pass via
  split debug-runtime qualification; exact media and mechanical MVT IPL remain
  green.  A bounded long-run harness smoke reaches ICOUNT 229632 but is not
  promoted as a new guest frontier.
- Last sealed complete whole-MVT trajectory remains Safety27 SRDL at
  `0071D0 / ICOUNT 641846`; Safety29 deliberately makes no synthetic post-D
  progress claim.
- Storage Fabric remains an optional device/media adapter seam with no runtime
  dependency introduced into the emulator core.

## Safety30 candidate4 (UNSEALED)

- Added a diagnostic-only structured evidence seam through channel, machine and operator boundaries; evidence sinks remain outside architectural/freeze state.
- Added an external ooRexx Logging v0.7 adapter (`IBM370LoggingEvidence.cls`) and explicitly rejected vendored Logging sources in `run_tests.sh`.
- Added structured IPL, SIO/TIO/TCH, CCW-completion, console read/write/operator-input and loop-landmark evidence with canonical hexadecimal address fields.
- Preserved real 3215 semantics: READ INQUIRY remains pending until operator input; repeated polling is de-duplicated only in evidence, not guest behavior.
- Added a sparse exact-Jay-topology Logging observer which counts all raw events but forwards first distinct I/O/CCW variants plus state transitions/landmarks/summaries to Logging.
- Proved short-run non-perturbation against candidate3: tick 1001 reaches identical `IC=230332 / IA=000382 / PSW=0000000080000382`, console count and 75-control-I/O distribution.
- Qualification under supplied ooRexx 5.3.0 r13196: 202 sources compile; 10 top-level shell runners pass `bash -n`; 110/111 runtime tests complete PASS after standalone reruns. The remaining bounded timeout (`test_ipl_channel_replay`) reproduces on untouched candidate3 in the existing portable SHA-512 digest path.
- Safety30 remains unsealed: no genuine MVT console CCW has yet been captured by the long trajectory and the structured observer has not yet reached the established `018AAA` / ~5.5M loop region.

## Safety30 candidate5-reset (UNSEALED)

- Corrected the System/370 initial CPU reset state used by LOAD/IPL: CR0=`000000E0`, CR2=`FFFFFFFF`, CR14=`C2000000`, CR15=`00000200`; all other CRs remain zero.
- Kept the ordinary CPU constructor zero-initialized; only the explicit `resetForIPL` architectural transition applies the non-zero reset values.
- Added `test_initial_cpu_reset.rex`, covering both direct CPU reset and `IBM4361Machine~beginInitialProgramLoad`.
- Preserved candidate4 evidence/Logging behavior and deliberately added no external-interrupt, I/O-interrupt, timer or operator-response implementation.
- Source-mapped the observed `FF7062` loop to `IEATIMER/IEALOOP1`; Jay's `fixgenlb.jcl` sets its count to 100000. The live interval timer decrements and MVT takes the timer-operative path.
- Source-mapped the following `FF70A0` loop to `IEASETK`, the normal 2K storage-key sweep; it is not a livelock.
- Exact Jay candidate4/candidate5 A/B remains execution-identical through `IC=249332` even though candidate4 CR0/2/14/15 are zero and candidate5 retains the corrected reset values.
- Fresh split qualification under supplied ooRexx 5.3.0 r13196: 204 sources compile, 10 top-level shell runners pass `bash -n`, and all 112 runtime test programs PASS at least once; exact Jay real-media and mechanical IPL tests PASS.
- Safety30 remains unsealed; the reset fix is architectural correctness, not claimed as the MVT boot solution.
