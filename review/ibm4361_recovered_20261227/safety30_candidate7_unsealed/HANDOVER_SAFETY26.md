# Safety26 handover — System/370 B205 STCK / Store Clock

Safety26 is derived only from sealed `ibm_4361_oorexx_v0.3-recovery2-journal2-safety25.zip`.

- base SHA-256: `d3d8ea10351e54fabe78e1bc1cdf0f17b8d6ae56c6356971fd3ac51087134c57`
- original supplied `MVTRES.350` SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- qualification runtime: ooRexx 5.3.0 r13196 from the supplied exact `.deb`
- language-rule qualification: LLM Gopher v0.21-dev1

## Architectural rule pinned before repair

IBM System/370 `B205` is `STCK — Store Clock`, S format.  The complete four-byte
instruction carries `D2(B2)`.  STCK stores an eight-byte time-of-day-clock value
and sets the condition code according to the TOD clock state.  It is a
serializing instruction.

The currently implemented machine cannot execute `SCK` / SET CLOCK and has no
implemented path that can move the TOD clock away from the power-on/reset
`NOT_SET` state.  Therefore Safety26 makes that presently reachable state
explicit and reports STCK condition code 1.  It does **not** invent a mutable
clock-state transition model or widen the durable freeze schema before SET CLOCK
itself is qualified.

The guest clock remains deterministic and detached from host wall time.  One
completed guest instruction advances the current model by 4096 TOD units.

## Exact Safety25 failure and root cause

Real MVT reaches:

- IA `007120`
- ICOUNT `641830`
- PSW `0004000090007120`
- bytes `B205B0004730`
- R11 `0001E1C8`
- S-format effective address `01E1C8`
- target eight-byte field `0000000000000000`
- deterministic pre-instruction TOD `000000009CB26000`

The old `OPB2` did not pass the fetched instruction to `eaS()`.  It built a
synthetic six-hex-digit fragment from `"00" || i~substr(5,4)`.  `eaS()` expects
the complete eight-hex-digit S-format instruction; its D2 extraction therefore
received a blank-padded hex string and `x2d()` raised host ooRexx RC93.  This
was a host implementation defect, not a guest MVT stop.

Safety26 repairs only that bounded defect by passing the original fetched
instruction to `eaS(i)`.

## Exact live journal proof

`tests/probe_mvt_safety26_stck_journal_handoff.rex` recreates the real MVT
frontier, deliberately exercises the permanent pre-Safety26 RC93 path, migrates
the exact machine to journalled RAM, installs the bounded live OPB2 candidate,
dirties GPR/RAM state, rewinds, and retries the same instruction.

The retry proves:

- store address `01E1C8`
- stored value `000000009CB26000`
- condition code `1`
- IA `007124`
- ICOUNT `641831`
- post-instruction deterministic TOD `000000009CB27000`

Evidence: `evidence/mvt_safety26_stck_journal_handoff.log`.

## Permanent source and same-state qualification

Permanent `IBM370Executor~OPB2` accepts only the already-supported extended
opcode `05` under primary `B2`, computes the S-format address from the original
instruction, stores the pre-instruction guest TOD and sets the condition code
from `IBM370Clock~storeClockConditionCode`.

Focused regressions prove normal base/displacement addressing, an unaligned
STCK target, 24-bit effective-address wrap and live-candidate/permanent
same-state equivalence.  Existing deterministic-clock and durable-freeze tests
also pass unchanged.

No new clock-state member was added to the durable `IBM370_CLOCK_STATE/1`
contract.  That is deliberate: future `SCK` qualification is the correct point
to design and prove guest clock-state transitions and their persistence.

## Independent permanent whole-MVT replay

`tests/probe_mvt_safety26_stck_permanent_frontier.rex` contains no live STCK
implementation.  It independently reaches the exact Safety25 frontier and
executes permanent source:

- before: `007120 / 641830`, EA=`01E1C8`, memory all zero,
  TOD=`000000009CB26000`, state=`NOT_SET`
- after: IA=`007124`, ICOUNT=`641831`, CC1,
  memory=`000000009CB26000`, TOD=`000000009CB27000`

MVT then executes **13 additional successful instructions**.  The next attempt
is the untouched opcode:

- IA `007154`
- ICOUNT `641844`
- bytes `BD2130514770`
- PSW `00040000A0007154`
- primary opcode `BD`

IBM identifies `BD` as `CLM — Compare Logical Characters Under Mask`, RS
format.  Safety26 does **not** implement CLM.  It is the Safety27 frontier.

This is also the first checkpoint using the project first-observation ledger to
separate a newly exposed initialization instruction from an assumption that it
must be common in steady-state MVT execution.

## Qualification

- **171** `.cls/.rex` sources compile under ooRexx 5.3.0 r13196
- **92/92** runtime tests pass through package `run_tests.sh`
- original supplied `MVTRES.350` media test passes
- real MVT IPL passes with `PSW=0000000000000080`, CCHHR `0/0/4`
- Gopher v0.21-dev1 language rules: 0 breaches / 0 blockers / 0 advisories on
  all Safety26 touched/new source

## Current IPL progress

The mechanical IPL channel/load and transfer into real MVT are complete.  The
emulator is executing substantial real MVT initialization and now reaches
ICOUNT `641844`.  There is still no claimed completed/operator-visible MVT
bring-up.  A percentage is intentionally not assigned because there is no
trusted fixed instruction count between IPL entry and a usable console state.

## Next task — Safety27 / X'BD' CLM

Start only from sealed Safety26.  Pin IBM System/370 CLM semantics first:
register/mask fields, selected-byte order, storage access count/addressing,
condition-code equal/low/high behavior, zero-mask behavior and access
exceptions.  Reproduce `007154 / 641844` exactly, use the established
journal/live/rewind pattern, then promote only if same-state permanent replay
matches.  Do not infer CLM frequency from this first observation.
