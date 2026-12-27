# Safety28 opcode roundup — System/370 Chapter 7 general instructions

Safety28 changes the emulator development strategy from one-frontier-at-a-time opcode promotion to a bounded architectural roundup of the IBM System/370 Chapter 7 **General Instructions** operation-code surface.

Normative architecture reference: IBM *System/370 Principles of Operation*, GA22-7000-6, 7th edition (March 1980), Chapter 7 and Appendix B.

## Result

The Chapter 7 summary contains **90 distinct operation-code entries** (counting B205/STCK as its extended opcode). Safety28 has executable handlers for **90/90** of those entries.

This is an operation-code coverage statement, not a claim that every exceptional/optional/asynchronous subcase of every instruction is complete. The fail-closed boundaries below remain explicit.

### Added in the first Safety28 roundup batch

- X'4C' MH — Multiply Halfword
- X'4F' CVB — Convert to Binary, valid-data path
- X'5C' M — Multiply
- X'5D' D — Divide, valid-divide path
- X'86' BXH — Branch on Index High
- X'8C' SRDL — Shift Right Double Logical
- X'8E' SRDA — Shift Right Double
- X'8F' SLDA — Shift Left Double
- X'93' TS — Test and Set
- X'97' XI — Exclusive OR Immediate
- X'BE' STCM — Store Characters Under Mask
- X'D1' MVN — existing implementation promoted into the permanent advertised table
- X'D3' MVZ — Move Zones
- X'DC' TR — Translate
- X'DD' TRT — Translate and Test

The same batch repaired previously present BXLE, ICM, MVC, OC and XC edge semantics, especially aliasing/mask/left-to-right destructive-overlap behavior.

### Added in the completion batch

- X'0E' MVCL — Move Long
- X'0F' CLCL — Compare Logical Long
- X'BA' CS — Compare and Swap
- X'BB' CDS — Compare Double and Swap
- X'E8' MVCIN — Move Inverse
- X'F1' MVO — Move With Offset

The completion batch also extends specification preflight for even register-pair requirements and CS/CDS alignment rules so invalid encodings are recognized before storage mutation.

## Architectural notes for the completion batch

### MVCL / CLCL

R1 and R2 each designate an even-odd pair. Addresses and lengths use the low 24 bits; the high byte of R2+1 is the padding byte. Safety28 produces the architecturally defined completion register/CC state, including MVCL destructive-overlap CC3 and CLCL first-unequal positioning.

The real architecture permits MVCL/CLCL interruption between units of operation. The current emulator has no asynchronous mid-instruction dispatch path, so one executor step completes the operation. This remains an explicit future fidelity seam rather than being disguised as implemented interruptibility.

### CS / CDS

The single-CPU executor and synchronous channel model make one instruction dispatch the emulator's indivisible compare/swap boundary. CS enforces word alignment; CDS enforces doubleword alignment and even R1/R3 pairs. The conditional-swapping feature is currently treated as installed.

### MVCIN

D2 designates the **rightmost** source byte. The source is processed right-to-left while the destination is processed left-to-right, with 24-bit wrapping. The move-inverse feature is currently treated as installed.

### MVO

MVO is implemented as a right-to-left nibble-offset operation. The low nibble of the rightmost destination byte is preserved; each fetched source byte contributes its low nibble immediately and carries its high nibble to the next result byte. This preserves the specified overlap behavior that the carried source nibble is not refetched.

## Known fail-closed subpaths after the roundup

The opcode exists and valid/normal operation is implemented, but these guest-visible exception/event paths still intentionally fail closed rather than fabricating an unqualified program interruption:

- X'13' LCR — fixed-point overflow when enabled by the program mask.
- X'1D' DR — divide by zero / quotient overflow delivery.
- X'4B' SH — fixed-point overflow when enabled by the program mask.
- X'4F' CVB — invalid packed decimal data and fixed-point-divide overflow delivery.
- X'5D' D — divide by zero / quotient overflow delivery.
- X'8F' SLDA — fixed-point overflow when enabled by the program mask.
- X'AF' MC — monitor-event delivery.
- X'0E'/X'0F' MVCL/CLCL — architecturally interruptible execution is currently completed atomically within one emulator CPU step.
- X'BA'/X'BB' CS/CDS and X'E8' MVCIN — optional-feature absence is not yet modeled; these features are treated as present.

These are now **semantic subpath tasks**, not missing Chapter 7 operation codes.

## Known MVT execution position

The last independent sealed whole-MVT replay is Safety27:

- CLM at `007154 / ICOUNT 641844` executes successfully.
- one further guest instruction executes.
- the next untouched boundary is SRDL at `0071D0 / ICOUNT 641846`, bytes `8C40000C5D40`.

Safety28 proves SRDL and the immediately following D operation with focused architectural tests, and fills the rest of Chapter 7 proactively. A bounded whole-MVT replay attempt under the supplied debug ooRexx runtime reached only `ICOUNT 259336` before the host wall-time limit; this was a host HALT/timeout, **not a guest architectural failure**, so Safety28 does not invent a new post-D guest frontier.

## Next architectural roundups

Keep these separate from Chapter 7 so the semantic boundaries remain reviewable:

1. **Chapter 10 control/system instructions** — storage keys, masks, control registers, prefix/CPU identity/timers and related B2 family operations.
2. **Chapter 8 decimal arithmetic** — AP/CP/DP/MP/SP/SRP/ZAP with data/decimal-overflow/divide exception delivery.
3. **Chapter 9 floating point** — HFP arithmetic and exceptional-result behavior.
4. **Chapter 12 I/O control** — remaining channel/device control operations and model/facility behavior.

The Storage Fabric compatibility work remains an independent device/media seam and introduces no dependency into the CPU executor.
