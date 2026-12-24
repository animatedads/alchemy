# oorexx_asm_machine v0.1-dev1

Assembly language, interpreted in ooRexx, for Intel 64 / AMD64 and the Motorola MC68000. Write some
assembly, have it checked for the chip it is meant for, run it, and step forward and back.

- Architecture: Tom Dyer
- Code and tests: Claude (Opus 5.6)
- This file: Claude (Opus 5.6), 24 December 2026
- Rasen Falcon lane: `rexxmas-asm`, sister of `rexxmas-c-cpp` and `rexxmas-objc`

## Use

    rexx asm.rex run examples/strings.asm
    rexx asm.rex run examples/strings.x68
    rexx asm.rex debug examples/faulty.asm
    rexx asm.rex isa m68000 DIVU
    rexx asm.rex help

Other commands: `check` `list` `trace` `witness`. `witness` prints one line in the form that the C
interpreter uses: `RETURN`, value, output in hex; or `REFUSE`, category, line, output in hex, message in hex.

x86-64 is written as for NASM, the MC68000 as Motorola and EASy68K write it.

In the debugger `s` steps, `b` steps back, `c` and `rc` run forward and backward to a breakpoint or a
watch, and `why X` names the instruction that last set a register, a flag or a label.

## The modules

| Module | Classes | Knows |
|---|---|---|
| CPU | `X86_64`, `M68000` | registers, flags, byte order, its instruction set |
| Memory | `PagedMemory`, `SparseMemory`, `CacheMemory` | bytes, protection, which bytes ever got a value |
| Environment | `LinuxEnvironment`, `Easy68kEnvironment` | start, system calls, input and output |
| Machine | `AsmMachine` | the tape, breakpoints, refusals. No chip name appears in it |

Any CPU runs on any memory. `CacheMemory` wraps another memory and counts cache hits and misses.

    cpu=.AsmMachines~newCpu("m68000")
    machine=.AsmMachine~new(cpu,.SparseMemory~new,.Easy68kEnvironment~new)

## The published instruction set

`isa/x86-64.isa` and `isa/m68000.isa` hold every instruction in the manufacturer's own notation, for
example `r/m64, r64 | REX.W 01 /r` or `EA(data), D/x | 1000xxx011mmmnnn`, with its effect on each flag.
The assembler encodes from this file, the CPU decodes from it, and the tests hold each instruction to
its published flag effects. Change the file and all three change.

The MC68000 set is complete. The x86-64 set is the integer instructions of 64-bit mode. SSE, AVX and x87
are not modelled. They are refused by name.

## What is checked

By the assembler, with the line: unknown instructions (with a suggestion), operand combinations the chip
does not have, sizes that do not match, constants and branches out of range, instructions of another
model (`EXTB is 68020`, `DAA is not in 64-bit mode`), AT&T syntax, overlapping code.

While running, before the instruction takes effect: values never set, flags the manual leaves undefined,
unmapped or read-only memory, odd addresses on the MC68000, writes to code, running into data, division
by zero and overflow, returns to a wrong address (with the number of bytes left on the stack), calls that
lose a preserved register, a jump to itself.

A refused instruction changes nothing, so `b` and `why` work from there.

A program that rewrites its own code needs `--selfmod`. One that builds return addresses by hand needs `--no-abi`.

## Stepping back

Every module changes its state through one method, which writes old and new value to the tape. Going back
undoes, going forward replays; nothing is computed again. Printed output and consumed input go back too.

`oorexx_journal_pointed_state` was considered as the tape. Its moves walk to the root of the history, so
one step back costs as much as all steps so far, and it would have to hold all registers and memory.
`AsmMachine` answers the same four participant messages instead, so a `StateOfNationController` can
checkpoint and restore a machine together with other components. This was run with v0.1 of that package.

## Qualification

ooRexx 5.3.0 built from the GitHub mirror, 24 December 2026. **Not yet run on r13196 or r13762.**

| Test | Witness | Result |
|---|---|---|
| `tests/test_machine.rex` | expected answers and refusals | 99 of 99 |
| 32,460 random x86-64 instructions, every published form | this host's Intel Xeon, single-stepped | 0 differences |
| 32,100 random MC68000 instructions, every published form | QEMU's MC68000 in Unicorn 2.1.4 | 0 differences, see below |
| gcc output at -O0 -O1 -O2 -O3 -Os, up to 20,106 instructions | the same processor | same result, 5 of 5 |
| all 65,536 MC68000 operation words | GNU objdump | same legal set, see below |
| 19,731 assembled MC68000 lines | GNU as | 18,983 same bytes, 748 equivalent |
| 20,264 assembled x86-64 lines | NASM | 20,006 same bytes, 258 equivalent |

Each random instruction was also taken back, and the state compared. The seed was 2412; a seed repeats exactly.

About the witnesses:

- QEMU gets shifts of a memory word wrong: it takes "arithmetic or logical" from a bit that belongs to the
  address, and never sets V for ASL. 62 cases are counted apart for the first, and V is not compared for the second.
- QEMU in Unicorn 2.1.4 has no RTR. `test_machine.rex` covers it.
- 725 of the MC68000 cases were refused here, mostly odd addresses and invalid decimal digits, which QEMU accepts.
  490 x86-64 cases were refused on both sides or have an undefined result.
- GNU objdump also lists coprocessor instructions, its own `swbeg`, and SUBQ.B to an address register, which the
  manual excludes.

The defects that these witnesses found while the package was written were a 64-bit form decoded as 32-bit
(CQO, MOVSQ and others) and the N flag of DIVU. Both are fixed.

Speed: about 6,000 to 12,000 instructions a second.

    ./run_tests.sh             the suite and a short random run, about 20 seconds
    ./run_tests.sh witness     also the processor, and QEMU if UNICORN points to it

## Not in it

Floating point and vector instructions, supervisor state and exception vectors of the MC68000, cycle
counts, a linker, macros, NASM's preprocessor, threads.

## Another chip

One `.isa` file, one subclass of `AsmCpu` (`decode`, `execute`, the register names) and, for source text,
one subclass of `AsmAssembler`, then one line in `AsmMachines.cls`. The toy chip at the end of
`tests/test_machine.rex` is about 40 lines.
