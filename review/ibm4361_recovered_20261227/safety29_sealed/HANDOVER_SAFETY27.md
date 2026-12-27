# Safety27 handover — System/370 X'BD' CLM / Compare Logical Characters Under Mask

Safety27 is derived only from sealed `ibm_4361_oorexx_v0.3-recovery2-journal2-safety26.zip`.

- base SHA-256: `e0d07f01124f158e3fbea73b5ff603d357de71c175c01b358d0673f7cb5f49b3`
- supplied `MVTRES.350` SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- qualification runtime: ooRexx 5.3.0 r13196 from the supplied exact `.deb`
- language-rule qualification: LLM Gopher v0.21-dev1

## Architectural rule pinned before repair

IBM System/370 opcode X'BD' is CLM, RS format. M3 selects zero to four bytes of the R1 general register, left to right. Selected register bytes are treated as a contiguous first operand and compared left-to-right to an equally long contiguous storage field at D2(B2), ending at the first inequality. CC is 0 equal, 1 first operand low, 2 first operand high. A zero mask sets CC0 but still recognizes access exceptions for one storage byte.

## Exact real-MVT frontier

Permanent Safety26 reaches:

- IA `007154`
- ICOUNT `641844`
- PSW `00040000A0007154`
- bytes `BD2130514770`
- R1 field = 2; M3 = 1, selecting the rightmost byte of R2
- R2 = `00000002`, selected byte = `02`
- B2 = R3 = `00014070`; D2 = `051`; EA = `0140C1`
- storage byte = `03`
- pre-instruction CC = 2

The architectural result is therefore `02 < 03`, CC1, with register and storage contents unchanged.

## Live journal proof

`tests/probe_mvt_safety27_clm_journal_handoff.rex` reproduced the exact unsupported frontier, transferred the full machine/device/channel state to journalled RAM, proved the unsupported attempt was atomic, installed the bounded OPBD live method, deliberately dirtied GPR/RAM state, rewound the instruction, and retried. The retry produced IA `007158`, ICOUNT `641845`, CC1, unchanged R2 and unchanged storage byte.

## Permanent promotion

Permanent `IBM370Executor~OPBD` implements selected-byte ordering, contiguous storage comparison, first-inequality termination, zero-mask one-byte access, CC0/1/2 and 24-bit address wrap. Focused tests cover equal/low/high, sparse masks, rightmost-byte selection, zero mask, wrap and live/permanent equivalence.

## Independent whole-MVT replay

`tests/probe_mvt_safety27_clm_permanent_frontier.rex` contains no live CLM implementation. It independently reaches `007154 / 641844`, executes permanent CLM to `007158 / 641845 / CC1`, then executes one additional guest instruction. The next untouched boundary is:

- IA `0071D0`
- ICOUNT `641846`
- bytes `8C40000C5D40`
- PSW `00040000900071D0`
- X'8C' = SRDL / Shift Right Double Logical, RS format

Safety27 does not implement SRDL.

## Next task — Safety28 / X'8C' SRDL

Pin IBM SRDL semantics: even-odd R1 pair, bits 12-15 ignored, low six bits of the second-operand effective address as the shift count, all 64 bits shifted logically right with zero fill, CC unchanged, and odd R1 specification exception. Reproduce `0071D0 / 641846` exactly, use journal/live/rewind, then promote only after same-state permanent replay.

## Qualification

Fresh Safety27 qualification passes **177** `.cls`/`.rex` source compilation checks and **95/95** runtime tests under the supplied ooRexx 5.3.0 r13196 runtime. The supplied `MVTRES.350` fingerprint is reverified and the real IPL regression still loads PSW `0000000000000080` at CCHHR `0/0/4`. LLM Gopher v0.21-dev1 reports **0 breaches, 0 blockers, 0 advisories** on touched/new Safety27 ooRexx source.
