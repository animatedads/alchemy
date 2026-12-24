# The primitives of an FPGA, one file for each family

- Architecture: Tom Dyer
- Code: Claude (Opus 5.6)

A `.cells` file is the single authority for the primitives of a maker, as an `.isa` file is for a chip. The makers publish
names, ports and behaviour: Lattice in the iCE Technology Library, Gowin in SUG283. One line is one primitive.

| Line | Meaning |
|---|---|
| `LUT name out in0 in1 ... PARAM` | a look-up table; PARAM holds its bits, highest first |
| `TABLE name out in0 in1 ... bits` | fixed logic; the bits count from all inputs 0, the first input counts single |
| `WIRE name out in` | a buffer; a clock may pass through it |
| `FF name q edge clock d start options` | a flip-flop; edge is `rise` or `fall`, start its value after configuration |
| `RAM4K name edge readclock edge writeclock` | 4096 bits with the ports of SB_RAM40_4K |
| `REFUSE name why` | known, not modelled; the reason is shown |

Options of `FF`: `enable=PIN`, `sync0=PIN` `sync1=PIN` a reset or set at the clock, `async0=PIN` `async1=PIN` at once,
`enablefirst` when the enable also holds back the synchronous reset.

A new family of look-up tables and flip-flops is a new file here and its name in `fpgaPrimitives` of `src/AsmMachines.cls` and
`text` of `src/AsmEngine.cls`. `tests/witness/random_fpga.rex` then compares it with the maker's simulation models.
