# Safety28 handover — System/370 Chapter 7 opcode roundup

Safety28 is derived only from sealed Safety27.

- Safety27 archive SHA-256: `5388337779d3f560e972ad9f17661a594f115389cf0235c8b6883ad4c4fbb02d`
- supplied `MVTRES.350` SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- qualification runtime: ooRexx 5.3.0 r13196 Internal Test Version
- normative instruction source: IBM GA22-7000-6, Chapter 7 / Appendix B

## Why Safety28 is a roundup rather than another one-opcode checkpoint

Safety27's independent MVT replay reaches `0071D0 / ICOUNT 641846`, where X'8C'
SRDL is the next unsupported instruction. The following instruction is X'5D' D.
At this depth MVT is increasingly likely to exercise specialized setup operations
only once. Instead of repeatedly paying a complete ~642K-instruction debug replay
for each known Chapter 7 opcode, Safety28 fills the documented general-instruction
surface in one bounded pass and tests the semantics directly.

## Chapter 7 result

IBM's Chapter 7 summary has 90 distinct opcode entries, counting B205/STCK as an
extended opcode. Safety28 now has permanent handlers for **90/90**.

Newly filled operations include:

`0E MVCL`, `0F CLCL`, `4C MH`, `4F CVB`, `5C M`, `5D D`, `86 BXH`, `8C SRDL`,
`8E SRDA`, `8F SLDA`, `93 TS`, `97 XI`, `BA CS`, `BB CDS`, `BE STCM`, `D3 MVZ`,
`DC TR`, `DD TRT`, `E8 MVCIN`, `F1 MVO`; existing `D1 MVN` is also advertised in
the permanent opcode table.

Existing edge semantics repaired in the same bounded area: BXLE alias/original
compare behavior; ICM selected-byte fetch and CC; MVC/OC/XC destructive overlap.

## Important residual boundaries

90/90 opcode coverage is not 100% architectural completion. Safety28 deliberately
keeps unqualified guest exception/event subpaths fail-closed (including divide,
CVB data/overflow, selected fixed-overflow and MC monitor-event delivery). MVCL and
CLCL complete within one CPU step because the current emulator has no mid-instruction
asynchronous dispatch. CS/CDS and MVCIN currently model their optional facilities as
installed.

See `OPCODE_ROUNDUP_SAFETY28.md` for the exact list.

## Qualification

- `183` `.cls/.rex` sources compile.
- `101/101` runtime tests pass using split qualification under the supplied debug
  runtime; see `VALIDATION_SAFETY28.txt` and its evidence index.
- exact MVTRES.350 media regression passes.
- real mechanical IPL regression passes: `PSW=0000000000000080`, CCHHR `0/0/4`.

A bounded whole-MVT replay attempt was stopped by host wall time at ICOUNT 259336.
That RC4/HALT is not a guest failure. No new frontier is claimed from it.

## Current real-MVT position

The last sealed complete trajectory remains Safety27:

- `007154 / 641844`: permanent CLM
- `007158 / 641845`: CLM completed, CC1
- `0071D0 / 641846`: X'8C' SRDL frontier, bytes `8C40000C5D40`

Safety28 proves SRDL and the immediately following X'5D' Divide architecture in
focused tests and proactively fills the remaining Chapter 7 operations. The next
full MVT replay should therefore be allowed to run until a **non-Chapter-7 semantic
subpath or a genuinely different architectural facility** becomes the next blocker.

## Storage Fabric compatibility seam

Safety28 introduces **no Storage Fabric runtime dependency**. The separately designed
compatibility path is preserved in `docs/STORAGE_FABRIC_COMPATIBILITY_v0.1.md`:
IBM device semantics -> IBM370CCKDMedia -> emulator-owned random-access image seam ->
local/materialized/range-backed Storage Fabric adapter. Storage Fabric remains an
adapter boundary, never the owner of CKD/CCW semantics.

## Next work

1. run a long real-MVT replay from original media when an execution window permits,
   now expecting Chapter 7 coverage not to stop the guest one opcode at a time;
2. round up Chapter 10 control/system instructions as a separate architectural batch;
3. then Chapter 8 decimal and Chapter 9 floating-point instruction families;
4. retain the Storage Fabric adapter as an independent device/media workstream.
