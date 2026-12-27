# Safety25 handover — System/370 X'4B' SH / Subtract Halfword

Safety25 is derived only from sealed `ibm_4361_oorexx_v0.3-recovery2-journal2-safety24.zip`.

- base SHA-256: `c9d9fb68aad6dda41c4347f1e9ab0b3ae14a30030ac491183e0fb16801ffe4c2`
- API roll-up: `oorexxapis(20260906-192237).zip`
- API roll-up SHA-256: `aa1709f24b4a8473fcfb99f36c11c4bb718b9ce0e30d7a4f439d5df8cbdfeafb`
- authored navigation sphere: `s370mvs_gopher_sphere_v0.4-dev1.zip`
- sphere SHA-256: `3e55bc5497ee6d266aec9e6396ed688d486b3b92e68105b88b7a318e215e113f`
- original supplied `MVTRES.350` SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- qualification runtime: ooRexx 5.3.0 r13196 from the supplied exact `.deb`

## Architectural rule

IBM System/370 X'4B' is `SH — Subtract Halfword`, RX format.  The second
operand is a signed 16-bit storage halfword sign-extended into the 32-bit fixed-
point arithmetic domain and subtracted from the signed 32-bit GPR first
operand.  The result is placed in R1, storage is unchanged, and CC is 0/1/2 for
zero/negative/positive or 3 on fixed-point overflow.

Safety25 deliberately does not fabricate the enabled fixed-point-overflow
program-interruption path.  If overflow occurs while the fixed-point-overflow
mask is enabled, OP4B fails closed before architectural mutation.  Unmasked
overflow stores the low 32-bit result and sets CC3.

## Exact real-MVT journal/live proof

`tests/probe_mvt_safety25_sh_journal_handoff.rex` recreates pre-Safety25
coverage while retaining the promoted package source, then uses the established
ordinary-RAM -> journalled-RAM handoff and live-method lifetime separation.

Exact frontier:

- IA `FFB5A8`
- ICOUNT `641735`
- PSW `00040000A0FFB5A8`
- bytes `4B80D24B1684`
- R8 `0000000A` (+10)
- R13 `00FFCDF9`
- effective address `FFD044`
- storage halfword `0009` (+9)
- CC2, program mask 0

Proof sequence:

1. a pre-Safety25 coverage view makes the exact X'4B' invocation return
   `UNSUPPORTED` atomically;
2. the complete machine/channel/device state is migrated to journalled RAM;
3. the same invocation again returns `UNSUPPORTED`;
4. live OP4B is installed and the temporary coverage view is withdrawn while
   an instruction journal point is active;
5. deliberate GPR/RAM dirt is applied, then the journal is aborted;
6. CPU/RAM/device state rewinds exactly while the executable hypothesis remains;
7. retry produces R8=`00000001`, CC2, IA=`FFB5AC`, ICOUNT `641736`, storage
   `FFD044` still `0009`;
8. the live OP4B is removed and execution continues on permanent source.

Evidence: `evidence/mvt_safety25_sh_journal_handoff.log`.

## Permanent source and same-state qualification

Permanent `IBM370Executor~OP4B` implements only the qualified fixed-point
semantics above.  Focused regressions cover positive, zero, negative, signed
halfword extension, both unmasked overflow directions, storage preservation,
masked-overflow fail-closed atomicity, live candidate semantics, and exact
recorded-MVT live-candidate -> rewind -> remove -> permanent equivalence.

LLM Gopher v0.21-dev1 reports the modified executor language rules clean with
0 breaches, 0 blockers and 0 advisories.

## Independent permanent whole-MVT replay

`tests/probe_mvt_safety25_sh_permanent_frontier.rex` contains no Safety25 live
instruction method.  It independently reproduces the exact guest state and
permanent SH result:

- before SH: `FFB5A8 / 641735`, R8=`0000000A`, operand=`0009`, CC2
- after SH: IA=`FFB5AC`, ICOUNT=`641736`, R8=`00000001`, CC2, operand unchanged

MVT then executes 94 further instructions.  The next causal failure is not an
unsupported opcode.  Existing extended opcode `B205` / STCK reaches:

- IA `007120`
- ICOUNT `641830`
- bytes `B205B0004730`
- PSW `0004000090007120`
- host syntax RC 93 while evaluating the current malformed S-format effective-
  address construction in `OPB2`

Safety25 does **not** repair STCK.  That defect is deliberately the Safety26
starting point so SH remains a single-purpose checkpoint.

## Qualification

- **167** `.cls/.rex` sources compile under ooRexx 5.3.0 r13196
- **90/90** runtime tests pass through the package `run_tests.sh`
- original supplied `MVTRES.350` test passes
- real MVT IPL passes with `PSW=0000000000000080`, CCHHR `0/0/4`
- Gopher v0.21 ooRexx language rules: 0 breaches / 0 blockers / 0 advisories

## Next task — Safety26 / B205 STCK

Start only from sealed Safety25.  Do not reduce B205 to the observed host error.
Pin System/370 STORE CLOCK semantics first: S-format effective address, eight-
byte TOD value, condition-code behavior, clock-state assumptions, access/
serialization rules.  Capture the exact `007120 / 641830` guest microstate and
prove a live correction with journal rewind before replacing permanent `OPB2`.
The current obvious address-construction bug is evidence, not by itself the
complete architectural specification.
