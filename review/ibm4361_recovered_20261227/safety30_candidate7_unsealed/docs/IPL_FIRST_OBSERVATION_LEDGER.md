# Real MVT IPL first-observation ledger

This ledger records **first exposure as an emulator execution frontier**, not a
claim that the instruction is being executed for the first time anywhere in
MVT.  Historical frontier data is preserved when known.  Frequency conclusions
require observation after implementation; an initialization path may execute a
facility only once per IPL.

| Checkpoint | Opcode | Instruction | Format | Frontier IA | ICOUNT before | Bytes | Exact guest context / observed operands | Result / status | Observation status |
|---|---:|---|---|---:|---:|---|---|---|---|
| Safety25 → Safety26 | B205 | STCK / Store Clock | S | 007120 | 641830 | B205B0004730 | R11=0001E1C8; D2=000; EA=01E1C8; target=0000000000000000; TOD=000000009CB26000 | Safety26: stores exact TOD, CC1, IA=007124, ICOUNT=641831 | Permanently qualified; currently reachable clock state NOT_SET |
| Safety26 → Safety27 | BD | CLM / Compare Logical Characters Under Mask | RS | 007154 | 641844 | BD2130514770 | R2=00000002; M3=1 selects rightmost byte 02; R3(base)=00014070; D2=051; EA=0140C1; storage byte=03; pre-CC=2 | Safety27: 02 < 03 -> CC1; R2/storage unchanged; IA=007158; ICOUNT=641845 | Permanently qualified; one later instruction succeeds before next frontier |
| Safety27 → Safety28 | 8C | SRDL / Shift Right Double Logical | RS | 0071D0 | 641846 | 8C40000C5D40 | First exposed after permanent CLM plus one further successful guest instruction; R1=4 even pair; bits 12-15 ignored; D2=00C gives shift count 12 with B2=0 | UNSUPPORTED in Safety27; architecture pinned: logical 64-bit right shift, zero fill, CC unchanged | NEXT_FRONTIER; untouched in Safety27 |

## Interpretation rules

1. `ICOUNT before` is the guest instruction count immediately before attempting
   the frontier instruction.
2. A frontier is causal only after the previous checkpoint is replayed from
   permanent source and the newly exposed stop is reproduced.
3. Host exceptions are investigated separately from guest architectural
   exceptions.  Safety26 STCK, for example, was a host RC93 caused by malformed
   emulator address construction; it was not a guest program interruption.
4. A first observation is not evidence of steady-state frequency.  Subsequent
   checkpoints may add an occurrence count or context classification once the
   instruction can execute.
5. Historical OS/360 variants must retain separate media identities; results
   from one image/configuration are not silently attributed to another.

## Architectural references

- IBM System/370 Principles of Operation, GA22-7000-6: STCK, pp. 7-31–7-32.
- IBM System/370 Principles of Operation, GA22-7000-6: CLM, p. 7-12.
