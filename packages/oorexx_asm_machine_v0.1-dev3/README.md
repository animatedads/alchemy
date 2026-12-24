# oorexx_asm_machine v0.1-dev3

Assembly language, interpreted in ooRexx, for eight chips. Write some assembly, or bring a compiler's machine
code, have it checked for the chip it is meant for, run it, and step forward and back.

- Architecture: Tom Dyer
- Code and tests: Claude (Opus 5.6)
- This file: Claude (Opus 5.6), 24 December 2026
- Rasen Falcon lane: `rexxmas-asm`, sister of `rexxmas-c-cpp` and `rexxmas-objc`

| Chip | `--chip` | Syntax | Surroundings |
|---|---|---|---|
| Intel 64 / AMD64, integer | `x86-64` | NASM | Linux system calls |
| Motorola MC68000, complete | `m68000` | Motorola, EASy68K | TRAP #15 tasks |
| RISC-V RV32IMAC | `riscv32` | GNU | Linux system calls |
| WCH CH32V003 (RISC-V RV32EC) | `ch32v003` | GNU | 16 KB flash, 2 KB RAM, USART1 |
| ARM7TDMI (ARMv4T), ARM and Thumb | `armv4t` | GNU | Linux system calls |
| MOS 6502, with cycles | `mos6502` | common 6502 | C64 CHROUT and CHRIN |
| Zilog Z80, with T states | `z80` | Zilog | CP/M BDOS 0, 1, 2, 9 |
| Intel 8051, 256 bytes of RAM, with machine cycles | `mcs51` | Intel ASM51 | serial port, plain ports |

## Use

    rexx asm.rex run examples/strings.asm
    rexx asm.rex run examples/hello.arm
    rexx asm.rex run examples/hello.a51
    rexx asm.rex debug examples/faulty.asm
    rexx asm.rex isa z80 DAA
    rexx asm.rex help

Other commands: `check` `list` `trace` `witness`. In the debugger `s` steps, `b` steps back, `c` and `rc` run
forward and backward to a breakpoint or a watch, and `why X` names the instruction that last set a register,
a flag or a label.

`tests/witness/run_bytes.rex` runs raw machine code. RISC-V, ARM and Thumb also take the text that `gcc -S` writes,
as long as it needs no library.

## The modules

CPU, memory and environment are separate. Any chip runs on any memory (`PagedMemory`, `SparseMemory`, `CacheMemory`).
`AsmMachineCore.cls` contains no chip name.

    cpu=.AsmMachines~newCpu("riscv32")
    machine=.AsmMachine~new(cpu,.SparseMemory~new,.AsmMachines~newEnvironment(cpu))

A chip can have several memories. It names them, and the machine gets one memory module for each:

    cpu=.AsmMachines~newCpu("mcs51")              -- cpu~spaces is CODE, IRAM, SFR, XDATA
    machine=.AsmMachine~new(cpu,.AsmMachines~newMemories(cpu,"paged"),.AsmMachines~newEnvironment(cpu))
    machine~memoryNamed("XDATA")

A chip with one memory is built as before; `machine~memory` is always the one that holds the program.

Each chip has a published instruction set in `isa`, in the manufacturer's notation. The assembler encodes from that
file, the CPU decodes from it, and the tests hold each instruction to its published flag effects.

## What is checked

By the assembler, with the line: unknown instructions, operands the chip does not have, sizes, constants and branches
out of range, instructions of another model (`STZ is 65C02`, `MOVW is ARMv7`), other dialects, overlapping code.

While running, before the instruction takes effect: values never set, undefined flags and results, unmapped or
read-only memory, misaligned access, writes to code, running into data, division by zero, returns to a wrong address,
an overwritten link register, a jump to itself. A refused instruction changes nothing.

On a chip with several memories, reaching into the wrong one. The assembler refuses what it can see
(`buf is in XDATA ... Use MOV DPTR,#buf and MOVX`), the machine refuses the rest while running (`reads 1 byte(s) at XDATA 0x5,
where there is no memory. CODE has T at this address: MOVC reads program memory`). Every address in a trace, a refusal
or the debugger comes with its memory, and `why X` gives the instruction that last wrote it.

On the two microcontrollers also what the real chip does silently: a stack that grows into the variables, a program or
variables that do not fit, a register bank under the stack, a device register that is not modelled.

On x86-64, bits without a value travel through arithmetic and are refused where they decide something: a condition, an
address, a divisor, output. The refusal says where the missing value began. The other chips refuse at the arithmetic.

`--selfmod` allows a program to change its own code. `--no-abi` turns off the watch on returns and preserved registers.

## Qualification

Run on ooRexx 5.3.0 built from the GitHub mirror, 24 December 2026. dev1 and dev2 also passed in Autobuild.
Not run on r13196.

Random operands for every published form, seed 2412. Each instruction was also taken back and the state compared.

| Chip | Instructions | Witness | Differences |
|---|---|---|---|
| x86-64 | 16,410 | this host's Intel Xeon, single-stepped | 0 |
| MC68000 | 12,840 | QEMU | 0, see below |
| RISC-V, with compressed | 8,300 | QEMU | 0 |
| CH32V003, the core | 6,400 | QEMU | 0 |
| ARM | 5,780 | QEMU | 0 |
| Thumb | 10,030 | QEMU | 0 |
| 6502 | 4,530 | SingleStepTests, all 151 opcodes, with cycles | 0 |
| Z80 | 19,742 | SingleStepTests, 689 opcodes, with T states | 0 |
| 8051 | 22,000 | uCsim, registers, all of IRAM, SFRs, XDATA, cycles | 0, see below |

All of these were run on dev3. The counts include instructions that were refused here and so not compared: 1,600 of the
RISC-V cases (misaligned or unmapped addresses), 306 of the MC68000, at most 257 of the others.

All 49,152 possible 16-bit RISC-V codes were decoded. Compared with GNU objdump, every code published here has the same
meaning there, and each assembles back to itself. The rest is floating point, RV64, reserved, a hint that does nothing, or on the
CH32V003 a register above X15; these are refused.

Compiled C, the emulator's answer against this processor's (`tests/witness/compiled.sh`): gcc at -O0 -O1 -O2 -O3 -Os for
x86-64, RISC-V with and without compressed instructions, CH32V003, ARM and Thumb, cc65 at three settings, SDCC at two for
the Z80 and three for the 8051. 38 of 38 are the same. The CH32V003 runs compare the core and compiler, not its devices.

By others, on x86-64:

- ChatGPT's compiler witness on dev1: 765 ELF images, 761 agree, 4 refused, 0 wrong. Three of the four were gaps here,
  closed in dev2. The fourth uses SSE.
- oorexx_rexxmas_witness by the rexxmas-objc chat (Claude, Opus 5.6) on dev1: 1,000 runs, 943 agree, 57 refused without
  need, 0 wrong. Its 60 mixed-type programs run again on dev2, here, with that harness unchanged: 570 of 570 agree.

The assemblers were compared as text with GNU as, NASM, ca65, z80asm and SDCC's sdas8051 (2,664 lines, all the same). Every difference is an equivalent encoding.

Bits without a value: 13,600 x86-64 instructions run twice with different junk in those bits. No bit, byte or flag that
was claimed to be known differed.

About the witnesses:

- QEMU gets shifts of an MC68000 memory word wrong. Those cases are counted apart, and V is not compared for ASL there.
- For the Z80, bits 5 and 3 of F and the internal WZ and Q are not compared. The manual gives them no meaning.
- uCsim lets a program write the P bit of PSW. The manual ties P to the accumulator. Those cases are counted apart (105).
- No witness checks the devices: the serial ports of the CH32V003 and the 8051 follow the manuals and were tested by example.
- Undocumented 6502 and Z80 opcodes are refused, and so are HALT and the eight Z80 block port instructions.
- ARM and Thumb cases that the manual leaves undefined are refused here and not compared.

What the witnesses found: 64-bit forms decoded as 32-bit, N after DIVU, RRX taken for a plain move, and the high bit of a
Thumb register lost. The assembler and the decoder agreed with each other on the last one, so only compiled C showed it.

    ./run_tests.sh             suites and short random runs, under a minute
    ./run_tests.sh witness     also the witnesses that are installed: gcc and cross compilers, UNICORN, VECTORS

## Not in it

Floating point and vector instructions, privileged state and interrupts, timers, RISC-V CSRs, WCH's own XW
instructions, the 65C02, a linker, macros. The 6502 and Z80 count cycles but do not model each bus cycle.

## Another chip

One `.isa` file, one subclass of `AsmCpu` or `AsmPlainCpu`, one of `AsmPlainAssembler`, and its lines in
`AsmMachines.cls`. The RISC-V chip is about 500 lines with its assembler.
