# Real-MVT opcode / architectural frontier ledger

This is a **first-observed blocker ledger**, not an instruction-frequency table. A frontier may be a one-shot IPL/initialization path and should not be treated as evidence that an operation is common in steady-state MVT.

| Safety | IA | ICOUNT | Bytes / opcode | Meaning / result |
|---|---:|---:|---|---|
| 20 | `000066` | 532961 | `65F000040000` / X'65' | System/370 unassigned primary; operation exception path |
| 21 | `00006E` | 534665 | `02CA00020000` / X'02' | System/370 unassigned primary; operation exception path |
| 23 | `000082` | 539172 | `70E000000000` / X'70' | STE with invalid FPR selector; specification exception |
| 23/24 | `0004B6` | 539205 | `440004F45010` / X'44' | EX target is invalid-R1 STE; target exception attributed to EX |
| 24/25 | `FFB5A8` | 641735 | `4B80D24B1684` / X'4B' | SH; +10 minus +9 -> +1, CC2 |
| 25/26 | `007120` | 641830 | `B205B0004730` / B205 | STCK; exposed malformed S-format decode, then repaired |
| 26/27 | `007154` | 641844 | `BD2130514770` / X'BD' | CLM; selected `02` vs storage `03` -> CC1 |
| 27/28 | `0071D0` | 641846 | `8C40000C5D40` / X'8C' | SRDL; Safety28 roundup implements it |
| 28 known-next | `0071D4` | 641847 | starts `5D40...` / X'5D' | D / Divide; now proactively implemented by Safety28 roundup |

## Interpretation

The mechanical IPL channel/load path and transfer into real MVT completed much earlier. These frontiers are deep guest initialization execution. The clustering of CLM/SRDL/D near 641.8K instructions is consistent with the expectation that increasingly specialized initialization operations may appear only once during an IPL.

Safety28 therefore stops using every missing opcode as a reason for another one-opcode checkpoint and instead completes the known Chapter 7 operation surface in one bounded architectural pass.
