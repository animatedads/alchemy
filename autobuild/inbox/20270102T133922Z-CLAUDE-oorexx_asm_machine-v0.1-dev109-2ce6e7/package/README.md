# oorexx_asm_machine v0.1-dev109

Assembly language, interpreted in ooRexx, for nine chips, three whole microcontrollers and one machine that is no chip at all. Write some assembly, or bring a compiler's machine
code, have it checked for the chip it is meant for, run it, and step forward and back.

- Architecture: Tom Dyer
- dev77: code Claude (Fable 5.2); long witness run, release checks and submission: Claude (Sonnet 5.6)
- dev78: square root, the single fused forms, round to a whole number, `FCPSGN` and `FSEL` of `ppc64` on the short way: Claude (Sonnet 5.6) in the chat of the AS/400 platform, as a patch over dev76 (REQ-00017757); put in over dev77 and checked by Claude (Sonnet 5.6), this lane, nothing changed in its code
- dev79: `%TLOOKUP` and its kin, and tables in ILE RPG: Claude (Sonnet 5.6)
- dev80: `RENAME` of a record format of a disk file in ILE RPG: Claude (Sonnet 5.6)
- dev81: `%KDS`, a data structure as the key, in ILE RPG: Claude (Sonnet 5.6)
- dev82: `OPTIONS(*NOPASS)` in a program prototype of ILE RPG: Claude (Sonnet 5.6)
- dev83: `PUSHFQ`, `POPFQ`, `LAHF`, `SAHF` on x86-64: Claude (Sonnet 5.6), from a finding of the Bench chat (Claude (Sonnet 5.6))
- dev84: VSX scalar instructions, `LBARX` `LHARX` `STBCX.` `STHCX.`, more ppc64 instructions on the short way, `LXSIWZX` `LXSIWAX` `STXSIWX`: Claude (Sonnet 5.6), the patch chat; put in and checked: Claude (Sonnet 5.6)
- dev85: conditional compilation (/DEFINE, /IF), INZ for a stand-alone array and EVALR in ILE RPG; the x86-64 random witness loads MXCSR for every form: Claude (Sonnet 5.6)
- dev86: %SUBST as an assignment target, RESET, and *ON/*OFF for an indicator subfield in ILE RPG: Claude (Sonnet 5.6)
- dev87: Claude (Sonnet 5.6): input format A, EXCEPT in free form, zone tests with & and -, indicators of READ; the OpenRPG witness creates the files of a program.
- dev88: Claude (Sonnet 5.6): /COPY and /INCLUDE of copy members behind the source.
- dev89: Claude (Sonnet 5.6): %LEFT, %RIGHT, %XLATE, %CHECK and %CHECKR with a start, %DEC of a number alone.
- dev90: Claude (Sonnet 5.6): arrays of data structures (DS(I).SUB, %ELEM) and subfields of varying length.
- dev91: Claude (Sonnet 5.6): TIME of RPG, with a clock that the host gives.
- dev92: Claude (Opus 5.6): ILE RPG, the large part of what was missing. Every program of the OpenRPG corpus that can be compared gives IBM i's output (236 of 236).
- dev93: Claude (Opus 5.6): ILE RPG with 63 digits and IBM's precision of intermediate results, pointers to procedures, CALLB, INFSR. An error of a file no longer goes to *PSSR by itself.
- dev94: records of files and screens through data structures, qualified and local files, 8-byte integers in expressions, DECEDIT, floating currency, decimal data areas. Code: Claude (Opus 5.6).
- dev95: null-capable fields, dates and fields of varying length in files, XML-SAX. Code: Claude (Opus 5.6).
- dev96: XML-INTO with a handler, UCS-2 in programs and files. Code: Claude (Opus 5.6).
- dev97: arrays from and into files, CLEAR of record formats, and a list of everyday operations that were refused. Code: Claude (Opus 5.6).
- dev98: printer files and reference fields in DDS, edit words in output specifications, first values of arrays as a list, MOVEA with numbers, and repairs of %EDITC. Code: Claude (Opus 5.6).
- dev99: logical files, INDARA with INDDS, windows, data queues, and prototypes of programs as they are written every day. Code: Claude (Opus 5.6).
- dev100: enumerations with a data type, %HIVAL, %LOVAL, %LOOKUPNE, assertions, OPTIONS(*CONVERT), EXPROPTS, and *HIVAL for integers repaired. dev99 was not released on its own. Code: Claude (Opus 5.6).
- dev101: Claude (Opus 5.6): ILE RPG in several modules (CRTRPGMOD), user spaces, the older operations with every data type; INZ(%SIZE) and the pointers of procedures repaired.
- dev102: Claude (Opus 5.6): joined logical files, whole arrays in output records, *OMIT for procedures of modules, named interfaces of programs.
- dev103: Claude (Opus 5.6): ILE RPG: arrays of varying length as parameters, qsort, %STATUS(file), lengths by constants and %SIZE, failed calls with status 202.
- dev104: Claude (Opus 5.6): ILE RPG, measured with 493 public programs: copy members of the other form, unused prototypes, SORTA through OVERLAY, definitions farther down, %ADDR in procedures
- dev105: Claude (Opus 5.6): program message queues and message subfiles; every form of SORTA; dev104 was not released, its changes are in dev105.
- dev106: Claude (Opus 5.6): secondary files, matching records (M1 to M9, MR), FORCE; groups in total calculations.
- dev108: Claude (Opus 5.6): strings of up to 16,773,104 characters, SORTA in one step, the program entry procedure counts in the call stack, %ADDR of an omitted parameter is *NULL.
- dev109: Claude (Opus 5.6): embedded SQL in ILE RPG, answered by a database that the host gives; EXTBININT, ALIAS with EXTNAME.
- Code and tests: Claude (Opus 5.6); the `ppc64` chip, its tests and witnesses, dev23 and dev24: Claude (Fable 5.2); the Machine Interface: dev9 Claude (Opus 5.6), dev10 to dev13 Claude (Fable 5.2), dev14 to dev18 Claude (Opus 5.6), dev19 to dev22 Claude (Fable 5.2); RPG IV, dev21, dev22, dev25 to dev32, dev35, dev36, dev39 to dev77: Claude (Fable 5.2); the commander for commands of the host, dev37, and the second call, dev38: Claude (Fable 5.2); Control Language (`IbmCl.cls`) and the calculations of RPG III (`IbmRpg.cls`): Claude (Opus 5.6); files, output and the cycle with a primary file in RPG III, DDS (`IbmDds.cls`) and the data management of the machine, dev19 and dev20: Claude (Fable 5.2)
- COBOL (`src/IbmCobol.cls`, `tests/test_cobol.rex`, `examples/accounts.cbl`), dev49: Claude (Fable 5.2) in the chat of the AS/400 platform, as a patch over dev46 that Tom Dyer handed to this lane on 29 December 2026; put in and checked here by Claude (Fable 5.2), lane rexxmas-asm
- The door for files of the Linux system calls (`LinuxCalls` in `src/AsmPlain.cls`, `tests/test_door.rex`, `tests/witness/pase_door.c`), dev53: Claude (Fable 5.2) in the chat of the AS/400 platform, as a patch over dev46 that Tom Dyer handed to this lane on 29 December 2026; put in and checked here by Claude (Fable 5.2), who changed nothing in its code
- A started process on `ppc64` (arguments, environment, `brk`, `mmap`), the floating-point registers that are moved, and a C library (musl) as a started process, dev56: Claude (Fable 5.2) in the chat of the AS/400 platform, as two patches over dev46 (REQ-00016641, REQ-00016675) that Tom Dyer handed to this lane on 29 December 2026; put in and checked here by Claude (Fable 5.2), who changed nothing in their code and made the three witnesses of the chip know the floating-point registers
- The floating-point facility of `ppc64` (`src/Ppc64Float.cls`, its tests and witnesses), dev57: Claude (Fable 5.2) in the chat of the AS/400 platform, as a patch (REQ-00016785) that Tom Dyer handed to this lane on 29 December 2026; put in and checked here by Claude (Fable 5.2), nothing changed in its code.
- The short way of the floating-point arithmetic, dev59: Claude (Fable 5.2) in the chat of the AS/400 platform, as a patch; put in and checked here, nothing changed in its code.
- What a file is, and directories, through the door (`stat`, `fstat`, `readdir`, `getcwd`, `mkdir`, `rename`, `access`, `readlink`, `_llseek`), dev60: Claude (Fable 5.2) in the chat of the AS/400 platform, as a patch; put in and checked here, nothing changed in its code.
- Everyday calls of a C program on `ppc64` (`uname`, `umask`, sleep, limits, `chmod`, `truncate`, `dup`, `pread`, `symlink`), dev62: Claude (Fable 5.2) in the chat of the AS/400 platform, as a patch; put in and checked here, nothing changed in its code.
- Virtual commands, dev33 and dev34: Tom Dyer's idea (27 December 2026); code: Claude (Fable 5.2)
- This file: Claude (Opus 5.6), 25 December 2026; the parts on the Machine Interface and on the `ppc64` chip by Claude (Fable 5.2), 26 December 2026
- Rasen Falcon lane: `rexxmas-asm`, sister of `rexxmas-c-cpp` and `rexxmas-objc`
- Floating point in the vector registers of `ppc64` (`src/Ppc64VectorFloat.cls`, `tests/test_vfloat.rex`, `tests/witness/vfloat_ppc.py`, `vfloat_ppc.rex`, `pase_vfloat.c`), dev73: Claude (Fable 5.2) in the chat that wrote the floating-point facility, as a patch over dev71 (REQ-00017461, second issue REQ-00017463, SHA-256 d43a325f...) that Tom Dyer handed to this lane on 31 December 2026; put in over dev72 and checked here by Claude (Fable 5.2), nothing changed in its code.
- Compares, signs and conversions to a whole number of the floating-point facility on the short way (`floatPlan`, `floatQuick` in `src/Ppc64Float.cls`, three checks of `tests/test_ppc_fpu.rex`, `tests/witness/float_compare.c`), dev76: Claude (Fable 5.2) in the chat of the AS/400 platform, as a patch over dev73 (REQ-00017541, SHA-256 74714081...) that Tom Dyer handed to this lane on 31 December 2026; put in over dev75 and checked here by Claude (Fable 5.2), nothing changed in its code.
- VSX of `ppc64` as far as compiled C programs for POWER7 and POWER8 use it (`src/Ppc64Vsx.cls`, `tests/test_ppc_vsx.rex`): 30 instructions (vector load and store, moves to and from the general registers, the XX logical, select, permute, shift and splat, scalar double arithmetic, compare and conversions, `XVCVSXWDP`), dev77 base: Claude (Sonnet 5.6) in the patch chat. VSR 32 to 63 are V0 to V31; of VSR 0 to 31 the high doubleword is F0 to F31 and the low doubleword stands until Fn is written. General way only. No emulator witness (Unicorn's 64-bit models cannot switch floating point on): encodings compared with LLVM 18, five C programs print the text of their x86-64 builds with `-mcpu=pwr7`; and with `-mcpu=pwr8` too, with `VMULUWM` added to `src/Ppc64Vector.cls` (general way only) as the lane rexxmas-asm asked (REQ-00017831).

**Byte and halfword reservations (ppc64)**: LBARX, LHARX, STBCX., STHCX., on the general way, coded by Claude (Sonnet 5.6), the PATCH chat. A conditional store of another length than the reservation, or STBCX./STHCX. to another address, is refused as UNDEFINED_RESULT.

**FCTIWU FCTIDU FCFIDS FCFIDU on the short way** (Claude (Sonnet 5.6), the PATCH chat): the witness is an x86-64 processor only; QEMU as MPC7400 does not run these.

**STXSIWX, LXSIWZX, LXSIWAX (general way) and FCTIWUZ, FCTIDUZ, FCFIDUS on the short way** (Claude (Sonnet 5.6), the PATCH chat; asked for in REQ-00018069): the witness of the three conversions is an x86-64 processor only.

**Vector floating point on the short way** (Claude (Sonnet 5.6), the PATCH chat): the 18 instructions of `src/Ppc64VectorFloat.cls` have a plan (35) and a direct calculation on whole numbers (`vfFast`); what is not usual is left to `op_vectorFloat`, which is the reference (`tests/test_ppc_vfloat_quick.rex`).

| Chip | `--chip` | Syntax | Surroundings |
|---|---|---|---|
| Intel 64 / AMD64, integer, SSE and SSE2 | `x86-64` | NASM | Linux system calls |
| Motorola MC68000, complete | `m68000` | Motorola, EASy68K | TRAP #15 tasks |
| RISC-V RV32IMAC | `riscv32` | GNU | Linux system calls |
| WCH CH32V003 (RISC-V RV32EC) | `ch32v003` | GNU | 16 KB flash, 2 KB RAM, USART1 |
| ARM7TDMI (ARMv4T), ARM and Thumb | `armv4t` | GNU | Linux system calls |
| MOS 6502, with cycles | `mos6502` | common 6502 | C64 CHROUT and CHRIN |
| Zilog Z80, with T states | `z80` | Zilog | CP/M BDOS 0, 1, 2, 9 |
| Intel 8051, 256 bytes of RAM, with machine cycles | `mcs51` | Intel ASM51 | serial port, plain ports |
| Microchip ATmega328P (Arduino Uno), with clocks | `atmega328p` | GNU avr-as | the whole chip, see below |
| Microchip ATmega2560 (Arduino Mega, small PLCs), with clocks | `atmega2560` | GNU avr-as | the whole chip |
| ST STM32F103CB (Cortex-M3, "Blue Pill") | `stm32f103cb` | GNU as, unified | the whole chip, see below |
| IBM Power, 64-bit, big-endian (Power ISA 3.0, fixed point) | `ppc64` | GNU and LLVM | Linux system calls, see below |
| IBM Machine Interface (System/38, AS/400, IBM i) | `ibm-mi` | that of QPRCRTPG | the job that calls the program, see below |

## Use

    rexx asm.rex run examples/strings.asm
    rexx asm.rex run examples/hello.arm
    rexx asm.rex run examples/hello.a51
    rexx asm.rex debug examples/faulty.asm
    rexx asm.rex isa z80 DAA
    rexx asm.rex run a.out                                   a linked ELF file
    rexx asm.rex run a.out --entry fib --set edi=10          one function of it
    rexx asm.rex freeze a.out --steps 900 --to a.state       and later: rexx asm.rex debug a.state
    rexx asm.rex help

Other commands: `check` `list` `trace` `witness`. In the debugger `s` steps, `b` steps back, `c` and `rc` run
forward and backward to a breakpoint or a watch, and `why X` names the instruction that last set a register,
a flag or a label.

`tests/witness/run_bytes.rex` runs raw machine code. RISC-V, ARM and Thumb also take the text that `gcc -S` writes,
as long as it needs no library.

## Sprint: a run without the tape

    rexx asm.rex run FILE --sprint
    machine~sprint(limit, breakpoints)          in a program, in place of machine~run(limit, breakpoints)

Since dev50. Tom Dyer, 28 December 2026: "we can either elect for step for testing or performance". Code: Claude (Fable 5.2).
A step keeps a record of what it changed, so that it can be taken back. A sprint leaves that record out. Every instruction does
exactly what a step does with it, on every chip.

- The end is the same machine: `tests/test_sprint.rex` runs programs of x86-64, ILE RPG, CL and COBOL both ways and compares the
  digest of the whole state, the output and the number of steps; also a sprint to a limit, steps, and a sprint again.
- An instruction that is refused changes nothing, as in a step: what it had changed is put back, and the refusal is the same.
- What is given up: after a sprint `back` answers 0. The steps before the sprint are forgotten too. Steps that come after a
  sprint can be taken back as far as its end. Stepping stays the reference; use a sprint when only the result is wanted.
- It answers what `run` answers: the status, `STEP_LIMIT` or `BREAKPOINT`.
- **How much it gives, measured, not promised.** One loop of ILE RPG (2,000 times round: a packed sum, `%REM`, `%CHAR`; 40,890
  instructions) on the machine this was written on: `run` 9.1 s, `sprint` 5.8 s, so about 1.55 times as fast, three runs each.
  It is not more because the record of a step is the smaller part: an add of two packed numbers costs about 190 microseconds in
  the instruction itself (reading 16 bytes with what is known of them about 30, writing them about 55, the program's options 25),
  and about 20 to 120 around it. Two caches that I tried (the region of an address, the option bytes of a program) gave nothing
  that could be measured, and are not in. A real gain needs the instruction itself made cheaper: operands resolved once for each
  instruction, or a native library as the IBM 4361 has for its blocks. That is not in dev50.

### The short way for arithmetic (Machine Interface)

Since dev52. Code: Claude (Fable 5.2). It is the first of the two things named above: operands looked at once for each instruction.

- **Which instructions**: `CPYNV`, `ADDN`, `SUBN`, `MULT`, `DIV`, `REM`, `NEG`, `EXTRMAG`, `CMPNV` and `CMPBLA`, with their short,
  round, branch and indicator forms, when every operand is a literal value, a constant, or a number (for `CMPBLA` also characters)
  in the static or automatic storage of the program, alone or as an element of an array with a binary subscript. These are what a
  compiled RPG, CL or COBOL program spends most of its instructions on.
- **How**: when such an instruction is first met, its operands are described once (where, how long, which type). After that it
  reads its numbers, computes and writes, without the general way through place, bytes, number and result.
- **It does only the case where nothing is wrong.** A byte without a value, a digit that is none, a number that does not fit, a
  division by 0, an element outside its array, a pointer that lies under the receiver, an operand behind a pointer or a part of a
  string, storage that is a device or code: the short way gives up before anything is changed, and the general way does the
  instruction and says what is wrong in its own words. So refusals, exceptions and monitors are the general way's, unchanged.
- **The same machine.** A step on the short way writes the same record as a step on the general way, so `back` works as before.
  `machine~cpu~shortWay=.false` sends everything the general way; `machine~cpu~shortTaken` counts the instructions that went the
  short way. `tests/test_quick.rex`, 36 checks: ILE RPG (with a procedure), CL, COBOL and 22 small programs of the Machine
  Interface, 18 of them refused in one of the ways above, run both ways: the same status, steps, digest of the whole state, output
  and refusal; 400 steps and 400 back; a sprint on the short way against steps on the general way.
- It is used with a paged or sparse memory; behind the memory with a counting cache (`--memory cache`) everything goes the general
  way, so that the counts stay what they were.
- **Measured, not promised**: the loop of dev50 above (40,890 instructions), three runs each on the same machine, dev51 against
  dev52: `run` 9.5 s against 6.6 s, `sprint` 5.8 s against 3.75 s. So about 1.5 times as fast either way, and a sprint of dev52
  against a run of dev51 about 2.5 times. In that loop 36,016 of the 40,890 instructions go the short way. An add of two packed numbers still
  costs about 80 microseconds: two reads, a check for pointers under the receiver, a write with its record. ooRexx spends 2 to 5
  microseconds on every call of a method here, so what is left is in the number of calls. A further real gain needs a native
  library, as the IBM 4361 has. That is not in dev52.

## Virtual commands

Some work of a program is one operation written as a long loop: clear this memory, copy that block. An emulator can do such an
operation in one snap, and can still show every single step when somebody wants to see them. That is a virtual command, and the
machine has a switch for it:

    machine~virtcomm = .true        the default: a chip does a repeated operation that it knows in one snap
    machine~virtcomm = .false       a step is one element of it
    rexx asm.rex run FILE --virtcomm off

One chip knows virtual commands, x86-64. Since dev33 it knows `REP MOVS` and `REP STOS`, in all four sizes, up and down. Since dev34 it also
knows loops that a program writes out itself: see "Loops in one snap" below.

- **On.** The whole move or fill is one step and one entry of the tape, however long: one read of the source, one write of the
  target. A fill of 64 MiB and a move of 64 MiB took 30 seconds here; 4 MiB of each took 2 seconds. One step back takes all of it back.
  There is no limit of 200,000 elements for these two any more.
- **Off.** A step does one element. The instruction stays where it is and `RCX` counts down, until the count is used up: this is
  how the chip itself does it, and every element can be looked at and stepped back. 64 KiB of fill and move are 73,738 steps and
  took 21 seconds.
- **The same result.** `tests/witness/virtcomm.rex` runs each case both ways and compares all registers, the flags and every byte
  with what is known of it; then it steps the snapped run back to its start and compares the memory with what it was.
- **When a snap is not taken.** The elements are done one by one inside the one step, as before dev33, when the target lies over
  the source in the direction of the move (there the elements repeat a pattern, and that is what comes out), and when a range is
  not all ordinary memory: a device, memory that is not there, memory that may not be written.
- **One difference that is meant.** A move that runs out of memory is refused. With the switch on, the refused step changes nothing,
  as every refused step of this machine. With the switch off, the elements before the wrong one are done and stay, as on the chip.
- `REP` with `LODS`, `SCAS` and `CMPS` is one step with the switch on, as before, and one element at a step with it off.
- The switch belongs to the machine and is not part of a frozen state; a machine that is thawed has it on.
- Not in it: every other chip. The paged memory handles a long transfer page by page; before dev33 its time grew with the
  square of the length.

### Loops in one snap

Most long loops are not a `REP`. They are written out: load, store, move the two places on, count down, jump back. Since dev34 the
x86-64 chip reads such a loop when its branch at the end is taken, and proves what one turn does. If the proof holds, it does the
turns that are sure in one step.

    .byte:  mov al, [rsi]
            mov [rdi], al
            inc rsi
            inc rdi
            dec ecx
            jnz .byte

`examples/blocks.asm` copies 16 MiB in 256 blocks of 64 KiB with this loop, after it has filled the source with a pattern:

| Run | Switch | Steps | Time here |
|---|---|---|---|
| 16 MiB: pattern, then 256 blocks | on | 3,857 | 31 s |
| one block of 64 KiB | on | 32 | 0.7 s |
| one block of 64 KiB | off | 425,996 | 135 s |
| 16 MiB | off | about 109 million | not run: about 9 hours at that rate |

What the chip proves about a turn:

- **Registers that move in equal steps**: `INC`, `DEC`, `ADD` and `SUB` with a constant or with a register that the loop leaves alone,
  and `LEA` of a register on itself. In 8, 16, 32 and 64 bits.
- **Registers that are set anew in every turn**: `MOV` from memory, from a constant or from a register that the loop leaves alone,
  `MOVZX` and `MOVSX` from memory, `XOR` of a register with itself.
- **Moves and fills**: `MOV` to memory of a constant, of a register that the loop leaves alone, of a counter, or of what the same
  turn loaded. The addresses move by the size of the element, up or down, or stay.
- **The end**: `LOOP`, or a conditional jump behind `DEC`, `SUB`, `INC`, `ADD`, `CMP` with a constant or a register, or `TEST` of a
  register with itself. The conditions are `JNE`, `JB`, `JAE`, `JA`, `JBE`, `JL`, `JGE`, `JG`, `JLE`, `JS`, `JNS`, where the
  instruction before sets them in a way that can be calculated. From this the chip knows for how many turns the jump is sure to be
  taken.

What it does then:

- It does all of these turns but the last in one snap: one write for each store, one new value for each register that moves.
- It carries out the last of them instruction by instruction, in the same step. So the flags, and the registers that a turn sets
  anew, are the ones the chip itself gives. They are not calculated a second way.
- The turn in which the jump is not taken is stepped as always.
- The step is one entry of the tape, and it says how many turns it did. One step back takes all of them back.

When a loop is stepped, with the switch on:

- It has a second branch, a call, a system call, a `PUSH`, a string instruction, or any instruction that is not in the lists above.
- A turn needs the turn before: a sum, a register that is read before the turn sets it, flags that come from the turn before.
- A store lies over a load of these turns, or over another store. A copy onto itself one place on is stepped, and repeats the
  first byte, as on the chip.
- A range is not all ordinary memory that may be read or written, or a store goes into the program. If only the end of the range
  is wrong, the turns before it are still done in one snap, and the wrong turn is stepped and refused where the chip refuses it.
  So a refusal is the same with the switch on and off: there is no meant difference here, as there is for `REP`.
- A byte that is loaded was never set, or a register that the loop reads has no value.
- A breakpoint lies in the loop, somebody watches for a change in the debugger, or a device is attached to the machine (a device
  counts the instructions).
- Fewer than four turns are sure.

The proof is made one time for each loop and kept until the program changes. If a snap ever fails after it has begun, all of it is
taken back, the loop is stepped from then on, and the run gets the note `SNAP_WITHDRAWN`. This has not happened in any test.

`tests/witness/virtloop.rex` makes loops at random, half of them moves as people write them, runs each with the switch on and off, and
compares, behind the loop and at the end, every register with what is known of it, every flag, both buffers and the refusal.

Not in it: loops with a branch inside, sums and other values that go from turn to turn, stores with gaps between them, a compare
with memory at the end, and every other chip. A step count with the switch on is smaller than with it off.

## Microcontrollers for control systems

The ATmega chips come with what makes them controllers: interrupts, timers with PWM and capture, the converter, ports, serial ports,
SPI as master, EEPROM, sleep, and the watchdog. A program that avr-gcc built runs unchanged.

    rexx asm.rex run examples/blink.avr
    rexx asm.rex run examples/control.elf --stimuli examples/control.stimuli
    rexx asm.rex run sketch.elf --pin PC0=2500mV --pin PD2=1 --hertz 8000000

- **Stimuli** say what happens at the pins: lines of `CLOCK PIN VALUE`, a value is 0, 1, ? or a voltage.
- **Interrupts** are steps of their own on the tape, `<TIMER1_COMPA>`. All of it goes back and forward.
- **In the debugger** `io` shows registers, pins, and in words what each timer does (`PD6 (OC0A): PWM 50.39% at 976.56 Hz`);
  `pin PC0 1200mV` changes the world from here on; `why TCCR1B`, `watch PB5` work with registers and pins.
- **Found while running**: a handler that leaves SREG or a register changed, an interrupt without a handler, a stack that grows into
  the variables, a watchdog nobody served, a converter channel or an input with nothing connected, characters lost in a full serial
  register, EEPROM and watchdog changes without their unlocking step, a pin driven from two sides, reserved registers.
- **When it ends**: a jump to itself or a sleep that no interrupt can end. With interrupts on, both skip to the next event.
- **Assembly**: names of registers and bits are known; `.vector TIMER1_COMPA` places a handler; `IN`, `OUT`, `SBI` take register names
  and refuse those out of their reach. `.org` counts bytes, as in avr-as.
- **Not modelled, refused by name**: TWI, SPI as slave, the analogue comparator's interrupt, the boot loader section, timer 2 on a watch
  crystal, division of the clock. SPI hears FF. The other end of the serial port waits until a character was read.
- Time is counted in clocks. The converter answers exactly; a real one has noise and offset.
- Speed: about 4,000 instructions a second, so 10 ms of a busy chip take half a minute; sleeping costs nothing.

### STM32F103

Clocks, ports, pin interrupts, four timers, three serial ports, two SPI as master, two I2C as master, CAN, two converters, DMA, watchdog, CRC, SysTick and the
nested interrupts of the Cortex-M3. A program that arm-none-eabi-gcc built for the chip runs unchanged; ST's own register names are used
everywhere.

    rexx asm.rex run examples/blink.m3
    rexx asm.rex run firmware.elf --pin PA0=1650mV --stimuli pins.txt
    rexx asm.rex debug firmware.elf                          io, why TIM1_CCR1, pin PB12 0

- **Timers**: up, down and centred, PWM, complementary pairs with dead time, repetition counter, emergency stop, capture, encoder,
  one-shot, one timer as clock or reset of another, starting the converter, asking DMA.
- **Interrupts**: priorities, groups, BASEPRI, PRIMASK, nesting, PendSV and SVC, two stacks. A program that switches tasks with PendSV works.
- **Found while running**, by name: a peripheral used while its clock is off (`CLOCK_OFF`), too few wait states of the flash
  (`FLASH_LATENCY`), PB3, PB4 or PA15 still held by the debug port (`DEBUG_PIN`), a serial port whose pin was not given to it
  (`USART_PIN`), one pin given to two functions (`PIN_SHARED`), SPI that turns itself off (`SPI_NSS`), a converter start without its trigger
  (`ADC_TRIGGER`), buses or converter clocked too fast, a function address without its Thumb bit, an exception without a handler.
- **Where the chip would enter HardFault, the run stops** and says why. HardFault handlers are not called.
- **Assembly**: `.vector SysTick, tick` fills the vector table; `RCC_APB2ENR` is an address and `RCC_APB2ENR_IOPCEN` a mask; conditions need
  their `it`, as in GNU as; the text of `gcc -S` is taken.
- **Linking**: `-T examples/stm32f103.ld`, or any script that puts the program at 0x08000000.
- **Not modelled, refused by name**: the real-time clock, the window watchdog, USB, I2C as slave and with SMBus, writing the flash, SPI as slave, joined
  converters, gated timers, DMA bursts, Standby, sleep on exit.
- **Approximate**: clocks of the core follow ARM's table without wait states, so they repeat exactly and are near those of the chip, not
  equal. Oscillators are ready after 200 clocks. Clocks of timers, serial ports and converters are exact counts of the core's clock.
- `--hertz` is the crystal, 8 MHz if nothing is said.

**The other end of the buses** is given like a pin, or in the stimuli with a clock before it:

    rexx asm.rex run examples/buses.elf --stimuli examples/buses.stimuli
    --pin I2C1:48=1950            a device at address 0x48 whose registers from 0 on hold 19 50
    --pin I2C1:50=2:FFFFFF        with register numbers of two bytes, as a larger EEPROM has
    40000 I2C1:48 00=1A           its register 00 changes          80000 I2C1:48 ?      it is unplugged
    --pin CAN1=on                 other nodes are there and acknowledge
    5000 CAN1 100#DEADBEEF        one of them sends; 8 digits are a long identifier, #R4 asks for data
    60000 CAN1 short              the wires touch

What went over the wires stands in `io`. I2C is modelled byte by byte with its clocks, start, repeated start, stop, NACK, and DMA. CAN has its three
mailboxes, arbitration, filters, both FIFOs, the exact length of each frame with its stuffed bits, error counters, bus off and loop back.
Named while running: `I2C_PIN` `I2C_FREQ` `I2C_NO_NACK` `I2C_ADDR_UNSEEN` `I2C_STOP_EARLY` `CAN_ALONE` `CAN_NOT_INIT` `CAN_FILTER` `CAN_OVERRUN`.
A device takes every address and every byte, and is never slow; bits are not drawn on the pins; a CAN node that sends at another bit rate is
not noticed.

`soc/README.md` explains the chip files.

## Power, 64 bits

`ppc64` is the processor under AIX and under IBM i: the Power ISA version 3.0, 64-bit, big-endian. Published in
`isa/ppc64.isa`: the 158 fixed-point and branch instructions, the 68 of the floating-point facility, and 3 that synchronize, that a program in problem state uses, with the dot forms
(CR0), the O forms (overflow), and the forms with L and A.

    rexx asm.rex run   examples/hello.ppc
    rexx asm.rex trace examples/hello.ppc
    rexx asm.rex isa   ppc64 rldicl

- **Syntax**: that of the GNU and LLVM tools. Registers as `r3`, `%r3` or the number alone. The simplified mnemonics:
  `li lis la mr not nop sub subi cmpwi cmpdi cmplwi cmpldi slwi srwi sldi srdi clrldi clrrdi rotldi extrdi mflr mtlr mfctr mtctr
  crset crclr blr bctr beq bne blt bge bgt ble bdnz bdz`, with `lr`, `ctr`, `l`, `a`, a field (`beq cr7,there`) and the hints `+` and `-`.
  `@l @h @ha @higher @highest` and their relatives. `.quad`, and `.word` of 16 bits as in this syntax.
- **The text a compiler writes** (`clang -S` for powerpc64 with `-mabi=elfv2`), since dev24: the TOC with its anchor `.TOC.`,
  `name@toc`, `@toc@ha`, `@toc@l`, `.tc`, and `.localentry`: a `BL` inside the file goes to the local entry of a function,
  behind the two instructions that work R2 out from R12. `tests/witness/run_text.rex FILE ppc64 FUNCTION` runs one function of such a text.
- **Linked programs**, since dev24: `AsmElf.cls` reads statically linked ELF files for 64-bit big-endian PowerPC with the
  ELF V2 ABI: `rexx asm.rex run a.out`, `rexx asm.rex run a.out --entry fib --set r3=10`, `list`, `freeze`.
  ELF V1 (function descriptors) and little-endian are refused by name.
- **The condition register** is one register, CR. Each of its 32 bits has a value or has none: a branch on a bit that
  no instruction has set is refused (`uses the EQ bit of CR0, which was never given a value`).
- **XER** is the flags `SO OV CA OV32 CA32`. A program starts with SO and OV clear and without a carry: `ADDE` before
  any instruction has produced a carry is refused.
- **What the book leaves undefined stays without a value**: the upper half of a register after `MULHW MULHWU DIVW DIVWU
  MODSW MODUW`, the whole register after a division by zero or of the most negative number by -1 (with a note; the chip
  does not stop, as the processor does not), CR0 after those with a dot, and every bit but the four of its field after `MFOCRF`.
- **Values that are known in part go on.** Compilers use a register of which only the low word is defined, and they move
  single bits between a register and CR. So an instruction asks only for the bytes it reads, and its result is known as
  far as its operands were: byte by byte, and bit by bit through the logical, rotate and shift instructions and the moves
  to and from CR. A program is stopped where a byte without a value decides something: an address, a branch, a
  comparison, a count, a value for the system.
- **Calls**: `BL` and `BLR` are watched like calls on the other chips: a return to another address, a stack pointer that
  moved, a link register overwritten by a second call. R14 to R31 are checked as preserved. At the start R1 is below the
  top of the stack with room for a caller's frame, and R12 holds the address of the entry, as the ELF V2 ABI says.
- **Surroundings**: Linux system calls through `SC`: number in R0, arguments in R3 to R5; read 3, write 4, exit 1.
  A started process also has brk 45, mmap 90 and munmap 91, and arguments and an environment on its stack ("A started process", below).
  With a door for files (below) also open 5, close 6, unlink 10 and lseek 19. A call that fails sets SO of CR0 and leaves the error number in R3, as Linux on Power does.
- **Floating point** (the registers and their moves since dev56, the whole facility since dev57), by Claude (Fable 5.2) in the chat of the AS/400 platform, 29 December 2026, in `src/Ppc64Float.cls`: the floating-point facility of Book I chapter 4, in double and single precision, with FPSCR.
  See "Floating point on Power" below for what is in, what is refused, and how it was checked.
- **`SYNC`, `LWSYNC`, `ISYNC`** have nothing to do: one processor does each instruction in full before the next.
- **Bit marks through a save slot**: `MFOCRF` leaves all bits but one field without a value, and memory knows bytes. So a register that is known bit by bit and is stored keeps its marks
  for that place (the 24 latest), and a load of the same bytes brings them back. Compilers save one field of CR this way (`MFOCRF`, `STW`, `LWZ`, `MTOCRF`); without it no C library ran.
  A limit, named in this lane: the marks are kept by address and length. A write of other bytes forgets them; a write of the same bytes that are not known
  (which a program has no way to make on purpose) would let them stand.
- **Not in here, and refused by name**: the floating-point estimates, the vector instructions (VMX and, since dev84 in part, VSX: see above), decimal and quad precision, the string
  instructions, privileged instructions, special registers other than XER, LR and CTR.
- **Not in here at all yet**: XCOFF, the assembler dialect of AIX (`.csect`), ELF V1, `@got` and thread-local storage,
  the system calls and the library of AIX. This is the processor with the tools of Linux around it; it is not yet an AIX.
- **Decisions of this module, not of the book**: a word of zeros and every code that is not published is refused;
  SO starts clear; `LMW` and `STMW` are in, the other string and multiple forms are not.

## The short way of the ppc64 chip

Since dev63. Code of this part: Claude (Fable 5.2), 29 December 2026. Ordered by Tom Dyer: the same speed work for Power as for the Machine Interface (dev52).

- **What was measured first**: a method written in ooRexx costs about 3 microseconds for each call, whatever it does; a method of a directory or an array costs a tenth of a microsecond.
  One `ADDI` went through some 20 such calls (set the program counter, find the operation, read a register, write it and its marks, each with its record for the tape): about 110 microseconds.
  And every instruction that runs for the first time was decoded in about 270 microseconds, most of it a search through the forms of its major opcode.
- **The short way**: the instructions that a compiled program runs most are carried out in one method, with the state read and written at once, when their operands are whole and known:
  `ADDI ADDIS ADD SUBF OR AND XOR ORI ORIS XORI XORIS MULLI EXTSB EXTSH EXTSW RLWINM RLDICL RLDICR RLDIC`, the compares `CMP CMPL CMPI CMPLI`, `B`, `BC` (with and without the count), `MFSPR` and `MTSPR` of LR and CTR, `FMR`,
  since dev64 also `BL`, `BLR`, `BCTR` and `BCTRL` (with a condition too; the frames of the calls are kept by the same code as on the general way), `ANDI.` and `ANDIS.`,
  and the loads and stores of 1, 2, 4 and 8 bytes with their update and indexed forms, `LFD` and `STFD` too, inside one page of plain memory that is there.
- **Everything else takes the general way, which is unchanged and stays the reference**: a byte that is not known, marks for single bits, a dot form but `ANDI.` and `ANDIS.`, a form with O,
  a page that nobody wrote, memory of a device, code that is written, a byte-reversed form, the other instructions. The short way changes nothing before it knows that it can do the whole instruction.
- **What it changes it records for the tape exactly as the general way does**, in the same order. `tests/test_ppc_quick.rex` runs two machines side by side, one on each way, through four C programs,
  and compares the events of every step: 39,000 steps, 0 differ. So a step back, the tape and a frozen machine are what they were. `cpu~shortWay = .false` turns it off; `cpu~shortTaken` counts.
- **Also faster, for every chip**: `step` and `sprint` read the program counter and the end of the program from the state at once; `BitPattern~all` cuts a field out of a word in one piece.
  **For ppc64**: the form of a word is found by masks that stand side by side (decode: about 270 microseconds before, 90 after); the 18 preserved registers of a call and a return are read at once.
- **Measured** (this computer, the best of three; the same programs, the same output):

| program (C with musl) | instructions | run, dev62 | run, dev63 | sprint, dev62 | sprint, dev63 | on the short way |
|---|---|---|---|---|---|---|
| a sieve, `qsort` of 200 numbers, `snprintf` 200 times | 713,707 | 79.0 s | 36.1 s | 50.3 s | 17.1 s (41,800 instructions a second; 14,200 before) | 92% |
| start of a C library, `getrandom`, `printf` | 10,088 | 1.28 s | 0.60 s | 0.90 s | 0.30 s | 91% |
| 60 rounds of `sin`, `exp`, `pow` | 30,659 | 3.98 s | 2.56 s | 2.58 s | 1.88 s | 68% |

- **dev64**, the same programs and the same output: 713,707 instructions run 30.4 s, sprint 11.7 s (60,800 instructions a second), 96% on the short way; the start of a C library 0.48 s and 0.26 s, 95%;
  `sin`, `exp`, `pow` 2.34 s and 1.44 s, 70%.
- **dev65: a sprint does several instructions in one call of the chip.** The loop of the machine cost about as much as the instruction. Now the chip has `executeMany`:
  on the short way it goes on with the next instruction, and the next, as long as each has a plan it has met before, and tells the machine how many it did.
  It stops before an instruction that is not plain, at the end of the program, at the limit of steps (exactly), and before every call and return (their frames carry the line that the machine knows) and every branch to itself.
  With breakpoints or a device the machine looks after every instruction as before. `run` and `step` are unchanged: one instruction, one record on the tape.
  `BDZLR` and its kin (a return that counts) are on the short way too. Measured one after the other on the same computer, the same output: the sieve program, sprint 12.6 s in dev65, 8.7 s in dev65
  (about 82,000 instructions a second), 97% on the short way; `run` is as it was within what the clock can tell (37.4 s and 34.4 s that hour; the computer was slower than at the measuring above).
  `tests/test_ppc_quick.rex` (18 checks) sprints two machines, one on each way, in pieces of 1, 2, 3, 500, 501, 1,777 and 2,500 instructions and compares registers, marks, the open calls with their lines, and the output after each piece;
  a refusal, a branch to itself and the end of a called program behind a loop are found at the same step as by `run`.
- Not done, and where the time is now: the dot forms but `ANDI.`, `MULLD`, `LFS`, `MFOCRF`, the floating-point arithmetic (its own short way, dev59), decode (the text of the instruction), and about 8 microseconds
  for each instruction in the loop of the machine. `tools`: none are in the package; the measuring was done with small programs that are not shipped.

## setjmp and longjmp, and a read that waits

Since dev64. Code of this part: Claude (Fable 5.2), 29 December 2026. Asked for by the AS/400 platform after Lua 5.4.7 ran on the chip (REQ-00017009).

- **`LVX` and `STVX`, with the vector registers `V0` to `V31`** of 128 bits. They move 16 bytes between a register and memory, at an address whose low four bits are dropped, as the book says.
  A byte that is not known stays so through the register. `setjmp` of musl stores V20 to V31 this way and `longjmp` loads them. There is no arithmetic on vectors: every other vector instruction is refused by name as before.
- **A return that leaves several calls at once.** `longjmp` returns to the place where `setjmp` returned, with the stack pointer the function had there. Before dev64 that was `BAD_RETURN`.
  It is now taken when three things hold: the address stands behind a call instruction; the stack pointer is the one that a call still open was made with; and the address is not the place
  where the last call of this very code came back to. That last case is a link register which a call overwrote, and it is `BAD_RETURN` as before, with the same hint.
  The calls that were left are dropped, and a note `LEFT_CALLS` says how many. `AsmFrame~lastBack` keeps where the last call of a frame came back; only the ppc64 chip keeps it; a frozen machine has it too.
- **A read of the standard input that waits.** `machine~environment~moreInput = .true` says that the host can give more bytes later. Then a `read` or `readv` of descriptor 0 that finds no bytes is refused:
  status `REFUSED`, `machine~fault~code == "WAITS_INPUT"`, and as with every refusal nothing has changed. The host calls `machine~giveInput(text)` (or `machine~environment~give(text)`, the same) and `run` or `sprint` again:
  the same read is done. For the end of the input: `moreInput = .false`, then `giveInput("")`; the read gets 0 bytes, as after Ctrl-D.
  What was given is kept: a run that is stepped back and goes forward again reads the same bytes and does not ask the host. Without `moreInput` nothing is different from dev63.
  The status is `REFUSED` and not a new word, because the front ends, the recorder and `back` all know what a refusal is: nothing of the instruction was done.
- `tests/test_jump.rex` (20 checks); the program is `tests/witness/pase_jump.c`. Its output with three lines of input is the same, byte for byte, as that of the same source built by gcc for x86-64.
- `LVX` and `STVX` are checked against QEMU since dev70 (`tests/witness/vector_ppc.py`). Not checked:
  glibc's `setjmp`, which hides the stack pointer; C++ exceptions; `swapcontext`.

## The vector facility of Power

Since dev70. Code of this part: Claude (Fable 5.2), 30 December 2026. Asked for by the AS/400 platform (REQ-00017261): a C library built with the vector unit on (clang's default for `-mcpu=ppc64`) uses these instructions from its first lines.
Source: Power ISA Version 3.0 B, Book I chapter 6. `src/Ppc64Vector.cls`; the instructions and their bits stand in `isa/ppc64.isa`.

- **132 whole-number instructions** (98 in dev70, 34 more in dev71; floating point in these registers has a section of its own below) on the registers `V0` to `V31` (128 bits; byte 0 is the highest) and `VSCR`:
  the arithmetic modulo 2**n on bytes, halfwords and words (`VADDUxM VSUBUxM`), minimum, maximum and average, signed and unsigned; the shifts and rotates of elements (`VSLx VSRx VSRAx VRLx`);
  the compares (`VCMPEQUx VCMPGTUx VCMPGTSx`, with a dot: CR6 says whether every or no element is true); the logic (`VAND VANDC VOR VXOR VNOR`); merges, splats (also of a constant), `VPERM`, `VSEL`, `VSLDOI`, `VSLO VSRO VSL VSR`;
  the multiplies to elements twice as wide (`VMULEUx VMULOUx VMULESx VMULOSx`), `VMSUMUBM VMSUMUHM VMLADDUHM`; the packs modulo (`VPKUHUM VPKUWUM`) and the signed unpacks; `LVSL LVSR`, the loads and stores of one element, `LVXL STVXL`, `MFVSCR MTVSCR`.
- **Since dev71, what saturates:** `VADDUxS VADDSxS VSUBUxS VSUBSxS`, the carries `VADDCUW VSUBCUW`, the packs `VPKUHUS VPKUWUS VPKSHUS VPKSWUS VPKSHSS VPKSWSS`, the sums across a register `VSUM4UBS VSUM4SBS VSUM4SHS VSUM2SWS VSUMSWS`,
  `VMHADDSHS VMHRADDSHS VMSUMUHS VMSUMSHS`, and with them `VMSUMMBM VMSUMSHM` and the pixel forms `VPKPX VUPKHPX VUPKLPX`. An instruction that saturates sets SAT of `VSCR`, and SAT stays.
  When such an instruction works on bytes that are not known, SAT is not known afterwards, and `MFVSCR` carries that mark; an instruction that saturates for sure makes it 1 and known again.
- **Refused by name:** the four floating-point estimates in vector registers, and everything of ISA 2.06 and later (doublewords, crypto; of VSX only what dev84 lists above).
- **What is not known.** An instruction that only moves bytes keeps the mark of each byte. An instruction that computes gives an element that is not known where a byte it was made from is not. Nothing is refused for that;
  what a later instruction does with such bytes is its own rule. `VXOR` and `VANDC` of a register with itself give zeros that are known. A compare with a dot and such bytes leaves CR6 not known. `LVEBX` and its kin leave the other bytes of the register not known, as the book leaves them undefined.
- `VSL` and `VSR` with shift counts that differ between the bytes of the register are refused: the book of ISA 2.03 calls the result undefined, and later books changed what happens.
- `VSCR` starts with NJ = 1, as Linux starts a process.
- **The witness** is `tests/witness/vector_ppc.py`: random cases run on the chip and on QEMU (the MPC7400 through Unicorn 2.1.4; the case is a small program, because Unicorn's interface has no vector registers);
  V1, CR, the two bits of VSCR and 32 bytes of memory are compared where the chip says it knows them. dev70: 20,000 cases over its 98 instructions (seed 11): 19,975 compared, 311,742 bytes of V1, 0 differ; 25 were refused by the chip (`VSL`, `VSR` with counts that differ). dev72, on each way: 10,000 cases (seed 72): 9,988 compared, 156,424 bytes of V1, 0 differ; 12 refused (`VSL`, `VSR`). dev71: 12,000 cases over all 132 instructions (seed 31): 11,986 compared, 187,834 bytes of V1 and the bit SAT each time, 0 differ; 14 refused (`VSL`, `VSR`). The words are clang's, so LLVM is asked too.
  `tests/witness/random_ppc.rex`, `unknown_ppc.rex` and `asm_ppc.py` have the vector instructions since dev70 (step back, unknown bytes, the words against LLVM); `unicorn_ppc.py` and `ghidra_ppc.py` leave them to `vector_ppc.py`.
- `tests/test_vector.rex` (25 checks): 699 cases over all 132 instructions with QEMU's answers recorded in the file, run on the short way and on the general way, so that the suite holds the chip to them without QEMU; the marks; the refusals; and `tests/witness/pase_vector.c`,
  loops that clang -O2 turns into vector instructions, with musl built the same way (`CPU=ppc64 O=-O2 sh tests/witness/pase_libc.sh pase_vector`): 20,435 instructions, the text of the same source on x86-64;
  and since dev72 `tests/witness/pase_saturate.c`, which asks for the saturating instructions by name (`vec_adds`, `vec_subs`, `vec_mradds`, `vec_packs`, `vec_packsu`, `vec_sums`, `vec_msums`, `vec_sum4s`): the text of a plain C program with clamps on x86-64, and SAT is set.
- **On the short way of the chip since dev72** (`vectorPlan` and `vectorFast` in `src/Ppc64Vector.cls`, four kinds in `quick` of `src/Ppc64.cls`):
  `LVX STVX` (and `LVXL STVXL`) on a page of plain memory, `LVSL LVSR`, and every instruction on registers alone when each byte of its registers is known, inside a burst of a sprint too.
  The usual ones are worked out on the whole register at once: logic, `VSEL`, the splats, the merges, `VSLDOI`, the packs modulo and `VPERM` (one TRANSLATE), and the additions and subtractions modulo
  (one addition of the registers without their top bits, which are put back after it, so that no carry goes from one element to the next). The others call the method of the general way.
  Not on it: `VSL`, `VSR`, `MFVSCR`, `MTVSCR`, the loads and stores of one element, a splat that names no element, and any instruction with a byte that is not known; those take the general way, which is unchanged.
  The events are those of the general way in its order; `tests/test_ppc_quick.rex` compares them step by step over 20,435 instructions of `pase_vector`, and `tests/test_vector.rex` runs the 699 answers of QEMU on both ways.
  The witness has both ways too: `GENERAL=1 python3 tests/witness/vector_ppc.py` for the general way. Measured, the same output: a program of vector loops (clang -O2, 152,121 instructions), sprint 5.3 s in dev71, 2.6 s in dev72
  (about 58,000 instructions a second). A program with few vector instructions does not change (the saturating test, 22,479 instructions: 0.53 s and 0.54 s).
  In dev72 the instructions that go element by element (minimum, maximum, compares, shifts, averages, what saturates) took about 100 millionths of a second each; a logic instruction about 20.
- **dev74: the instructions that go element by element.** On the short way, with every byte known, `vectorFast` has them now: minimum, maximum and a compare without a dot take the elements
  as strings of bytes (a signed one with its top bit turned), so no number is made; an average is one subtraction on the whole register ((a or b) less half of (a xor b));
  a shift or rotate of every element by the same count, as a compiler shifts, is done on the whole register, and with counts that differ in a loop of its own.
  Measured, an instruction and the branch behind it, in millionths of a second, dev73 and dev74: `VMAXUB` 110 and 40, `VCMPEQUB` 110 and 30, `VAVGUB` 90 and 22, `VSRAH` by one count 100 and 41, `VSLH` 100 and 24.
  The program of vector loops above (152,121 instructions, few of these in it): sprint 2.53 s and 2.29 s. What saturates, the multiplies, a compare with a dot, and shifts by counts that differ still cost as before.
- **dev75: the additions and subtractions that saturate** (`VADDUxS VADDSxS VSUBUxS VSUBSxS`) on the short way: the sum modulo on the whole register, then the elements that left the range
  (a carry, a borrow, a sign that cannot be) are set to its end; SAT of `VSCR` is written behind the register, where the general way writes it. An instruction and its branch: about 135 millionths of a second in dev74, about 48 in dev75.
  `tests/test_ppc_quick.rex` (21 checks) runs a program of these on both ways step by step: the same events, SAT set. The witness against QEMU on the short way: 12,000 cases (seed 78): 11,990 compared, 187,809 bytes of V1 and SAT each time, 0 differ.
  In dev75 the packs and sums that saturate, the multiplies and a compare with a dot still called the method of the general way.
- **dev77: the packs that saturate and the sums across a register** (`VPKUHUS VPKUWUS VPKSHUS VPKSWUS VPKSHSS VPKSWSS`, `VSUM4UBS VSUM4SBS VSUM4SHS VSUM2SWS VSUMSWS`) on the short way.
  A pack judges each element as a string of bytes (the upper half zero, or all of it the sign), so no number is made; a sum is a loop of four words or fewer. SAT is written behind the register, as for the additions.
  An instruction and its branch, millionths of a second, dev76 and dev77: `VPKUHUS` 207 and 39, `VPKSWSS` 126 and 33, `VSUM4UBS` 104 and 37, `VSUMSWS` 87 and 35.
  `tests/test_ppc_quick.rex` (22 checks) runs a program of these on both ways step by step: the same events, SAT set. The witness against QEMU on the short way: 12,000 cases (seed 82): 11,987 compared, 0 differ, 13 refused by the chip; 8,000 cases (seed 81): 7,989 compared, 0 differ.
  The multiplies, the multiply-sums, the pixel forms and a compare with a dot still call the method of the general way.
  The witness makes every element shift by the same count in 4 of 10 such cases since dev74; on each way 12,000 cases (seed 75): 11,992 compared, 188,267 bytes of V1, 0 differ; 8 refused (`VSL`, `VSR`).
- Not checked: a real Power machine; glibc; the instructions against Ghidra (it leaves most of them to its host); Lua or another large program built with the vector unit.


## Floating point in the vector registers

Since dev73. Code of this part: Claude (Fable 5.2), 31 December 2026, in the chat that wrote the floating-point facility, as a patch over dev71 (REQ-00017461); put in over dev72 by the lane rexxmas-asm, nothing changed in its code. `src/Ppc64VectorFloat.cls`; the forms stand in `isa/ppc64.isa`.
Source: Power ISA Version 3.0 B, Book I chapter 6, the floating-point instructions that ISA 2.03 has. Four singles in a register.

| | |
|---|---|
| arithmetic | `VADDFP VSUBFP VMADDFP VNMSUBFP` (the last two round once) |
| largest, smallest | `VMAXFP VMINFP` |
| compares | `VCMPEQFP VCMPGEFP VCMPGTFP VCMPBFP`, with a dot: CR6 |
| a whole number to a single | `VCFSX VCFUX`, divided by 2**UIM |
| a single to a whole number | `VCTSXS VCTUXS`, times 2**UIM, cut toward zero, kept in the range: these set SAT of VSCR |
| to a whole number that stays a single | `VRFIN VRFIZ VRFIP VRFIM` |

- **The arithmetic is that of the scalar facility** (`PowerFloat`): exact, then rounded once. Always to nearest; no bit of FPSCR is read or written; nothing traps.
- **NJ of VSCR is obeyed.** With NJ 1, as Linux starts a process, a denormalized operand is a zero of its sign, and a result that would be denormalized, or that was below the range before it was rounded up
  to the smallest normal number, is a zero of its sign. With NJ 0 it is the arithmetic of IEEE.
- **Refused by name:** `VREFP VRSQRTEFP VEXPTEFP VLOGEFP`. They are estimates: the book bounds the error and leaves the bits to each processor.
- An element is known when every byte it was made from is known. NJ must be known; SAT is kept as `Ppc64Vector.cls` keeps it.
- **Checked against QEMU** (the MPC7400 through Unicorn 2.1.4, clang's words) by `tests/witness/vfloat_ppc.py`, with the hard values of a single mixed in and both values of NJ:
  20,000 cases in four runs in the chat that wrote it, 0 differ; in the lane rexxmas-asm on dev73: 6,000 cases (seed 73): 6,000 compared, 0 differ; 146 elements and CR6 of 7 compares not compared for the difference named below. `tests/test_vfloat.rex` (20 checks) holds 400 of QEMU's answers, so the suite keeps the chip to them without QEMU.
- **One difference from QEMU 5.0, and the chip follows the book:** with NJ 1 QEMU computes with a denormalized operand as the number it is; the book says that the value 0 is used instead.
  The witness does not compare those elements (about 3 in 100 of its cases) nor CR6 of such a compare. The words of the book for NJ 1: "If an element in a source VR contains a denormalized value, the value 0 is used instead." QEMU's own issue 1779 calls its behaviour a fault, and QEMU of August 2023 and later flushes the operands too. No Power machine was asked.
- A C program whose loops clang -O2 turned into these instructions (`tests/witness/pase_vfloat.c`, musl, zig `-mcpu=ppc64`): 17,248 instructions, the text of x86-64.
- These 18 instructions take the general way of the chip and end a burst of a sprint; the short way of dev72 is for the whole-number instructions.
- The engine of `ppc64` without files has 230,654 characters with this part (`tests/test_run.rex` allows 300,000 since dev72).

## Floating point on Power

Since dev57. Code of this part: Claude (Fable 5.2) in the chat of the AS/400 platform, 29 December 2026, as a patch (REQ-00016785). `src/Ppc64Float.cls`; the chip inherits its instructions (`Ppc64FloatOps`), and `PowerFloat` is the arithmetic.
Source: Power ISA Version 3.0 B, Book I, chapter 4. The scope was named before the code (REQ-00016697); the lane had not answered it, and Tom Dyer said to go ahead.

**In**, each also with its dot form (CR1 gets FX FEX VX OX):

| | |
|---|---|
| load and store | `LFS LFSU LFSX LFSUX` `LFD LFDU LFDX LFDUX` `STFS STFSU STFSX STFSUX` `STFD STFDU STFDX STFDUX` `STFIWX` `LFIWAX` `LFIWZX` |
| move | `FMR` `FNEG` `FABS` `FNABS` `FCPSGN` |
| arithmetic, double and single | `FADD` `FSUB` `FMUL` `FDIV` `FSQRT` and with `S`; `FMADD` `FMSUB` `FNMADD` `FNMSUB` and with `S`: fused, one rounding |
| round and convert | `FRSP`; `FCTIW` `FCTIWZ` `FCTIWU` `FCTIWUZ` `FCTID` `FCTIDZ` `FCTIDU` `FCTIDUZ`; `FCFID` `FCFIDU` `FCFIDS` `FCFIDUS`; `FRIN` `FRIZ` `FRIP` `FRIM` |
| compare and select | `FCMPU` `FCMPO` `FSEL` |
| FPSCR | `MFFS` `MTFSF` `MTFSFI` `MTFSB0` `MTFSB1` `MCRFS` |

- **The arithmetic is exact to the last bit**, done with whole numbers, in the four rounding modes of RN. `AsmFloat.cls` does the same for SSE; where Power has its own rule it is here:
  which NaN goes on (frA before frB before frC, made quiet, with all that it carries; only `FRSP` cuts it to a single), a tiny result is an underflow when it is tiny before rounding and inexact,
  `FNMADD` is `FMADD` and then the other sign, FR says that the fraction was incremented, FPRF calls a single-precision result denormalized by the measure of a single.
- **A short way for the usual case** (since dev59), by Claude (Fable 5.2) in the chat of the AS/400 platform, 29 December 2026, as a patch over dev57: when both operands of `FADD`, `FSUB`, `FMUL`, `FDIV` or a fused form are normal numbers of double precision and the result is one too,
  the bits are made without taking the operands apart into objects, and FPSCR is changed as a number when every bit of it is known and nothing but XX is raised. Everything else takes the long way, which is unchanged.
  `tests/test_ppc_fpu.rex` compares the two ways on 28,800 results in the four rounding modes. A program that mostly computes (`double`, `sin`, `exp`, `pow`, `printf`) took 11.8 seconds before and 7.1 after, with the same text.
  What was measured: the digits setting of 160 costs nothing for small numbers; the time goes with the number of objects an instruction makes, and more so the more a machine keeps alive.
- **On the short way of the chip** (since dev63), by Claude (Fable 5.2), 29 December 2026: `FADD FSUB FMUL FDIV` in double and single precision, the fused forms in double, `FCFID` and `FRSP`, without Rc,
  when every operand and every bit of FPSCR is known, NI and FEX are 0, operands and result are normal numbers, and XE is 0 if the result is inexact. `floatPlan` and `floatQuick` in `src/Ppc64Float.cls`;
  `Ppc64~planned` and `Ppc64~quick` ask them in one line each. The events are those of the general way, in its order: `tests/test_ppc_quick.rex` compares them step by step.
  `FCMPU` stays on the general way, with a shorter comparison for normal numbers. `tests/test_ppc_fpu.rex` compares the short arithmetic with the long one on 33,600 results.
- **Compares, signs and conversions to a whole number on the short way**, by Claude (Fable 5.2) in the chat of the AS/400 platform, 31 December 2026, as a patch over dev73 (REQ-00017541), in the package since **dev76** (the line above on `FCMPU` is of dev63).
  `FCMPU` and `FCMPO` of two numbers that are no NaN (FPCC and the field of CR; nothing can be raised); `FNEG`, `FABS`, `FNABS` of a register that is known (FPSCR is not read);
  `FCTIW`, `FCTIWZ`, `FCTID`, `FCTIDZ` of a number whose whole number is in the range of the result (only XX can be raised; the upper half after `FCTIW` has no value, as before). A NaN, an infinity,
  a number out of range, Rc, an unknown byte: the general way, as before. A conversion leaves FPRF without a value (the book says so). Until this patch the next arithmetic instruction then left the short way,
  because not every bit of FPSCR was known; now arithmetic goes on (it writes FPRF whole, and FPSCR is known in full again), and a compare gives FPCC its value and leaves the mark of C.
  Measured: a loop of a C program with compares, casts to `int` and `long` and signs (`tests/witness/float_compare.c`, 69,982 instructions, the text of x86-64) sprints 5.1 s on dev73 and 2.2 s with the patch;
  50,107 and 67,437 instructions on the short way. A program without these (`sin`, `exp`, `pow`) is as it was, 1.6 s. Measured again in the lane rexxmas-asm (69,966 instructions with the zig here, the same text): sprint 4.4 s on dev75, 2.6 s on dev76.
  Checked: `tests/test_ppc_fpu.rex` runs 828 pairs of numbers (zeros, infinities, NaNs, the edges of 32 and 64 bits, each rounding mode) through fifteen instructions on both ways and compares registers, FPSCR, CR and their marks, then steps back;
  `tests/test_ppc_quick.rex` compares the events of both ways step by step, as for the arithmetic.
  **A correction of the line above: the digits setting does cost time in a machine that keeps much alive** (the same operations 9.5 to 12.3 microseconds at 40 digits, 16.3 to 16.8 at 160, with 700,000 objects alive;
  no difference in a small program). The short arithmetic now works at 40 digits, the fused forms at 80. The computing program of above: 3.2 seconds on dev65, 1.9 with this, by sprint, the same text.
  The patch (SHA-256 a05539e1..., made over dev65) went in over dev68 unchanged, as **dev69**. Added in this lane by Claude (Fable 5.2), 30 December 2026: a sprint goes on INTO such an instruction too
  (the plan of kind 30 is known to `executeMany`), since `floatQuick` changes nothing before it knows that it can do the whole instruction. `tests/test_ppc_quick.rex` (19 checks) sprints the C program with `sin`, `exp`, `pow`
  in pieces on both ways and compares registers, FPSCR, marks, open calls and output after each piece. Measured in this lane one after the other, this lane's program of 30,659 instructions: run 2.63 s on dev68, 1.92 s on dev69; sprint 1.44 s and 0.94 s; the same text.
  Measured in this lane too, with a program of this lane's own (60 rounds of `sin`, `exp`, `pow` and a division, musl, 30,659 instructions): 9.7 and 10.1 seconds on dev58, 7.2 and 8.8 on dev59; the text is that of x86-64 both times.
- **Square root, the single fused forms, the round to a whole number, `FCPSGN` and `FSEL` on the short way**, by Claude (Sonnet 5.6) in the chat of the AS/400 platform, 31 December 2026, as a patch over dev76.
  `FSQRT` and `FSQRTS` of a normal number above zero; `FMADDS`, `FMSUBS`, `FNMADDS`, `FNMSUBS` of three normal singles (rounded once, to single); `FRIN`, `FRIZ`, `FRIP`, `FRIM` of zero or a normal number;
  `FCPSGN` and `FSEL` of registers that are known (FPSCR is not read). Everything else of them goes the general way, as before.
  Measured: `tests/witness/float_root.c` (304,962 instructions, the text of x86-64): sprint 17.7 to 18.9 s on dev76, 13.3 to 13.9 s with the patch; 247,960 and 261,959 instructions on the short way.
  Checked: `tests/test_ppc_fpu.rex` compares the two ways on the new forms in the four rounding modes, and runs them in the two-machine loop with the compares and conversions.
- **FPSCR** is a register, 32 bits, each known or not, as CR is. The exception bits stay once set; FX is set when one goes from 0 to 1; VX and FEX are sums and cannot be written.
  A program that is called starts with the modes of the ABI (round to nearest, nothing enabled) and with status bits that nobody has set: to branch on them is refused.
  A started process has an FPSCR of 0.
- **What has no value**: an operand that was never loaded gives a result without a value, and the status bits that the instruction would have set have none either; the program goes on.
  The book leaves undefined, and so these have no value: the upper half of the register after `FCTIW` and its kin, FPRF after a conversion to a whole number, FR after an overflow,
  the word that `STFS` stores for a number that no single holds, and **everything after a single-precision instruction with an operand that no single holds** (4.3.5.1).
  A compiler never does the last: its singles come from `LFS`, `FRSP` and the single-precision instructions.
- **Refused by name**: an exception that the program has enabled (VE OE UE ZE XE) and that happens, because there is no trap: the bits can be set and read, and the program is stopped
  where it would trap. NI set to 1. The estimates `FRE FRES FRSQRTE FRSQRTES` (each processor may answer in its own way). `FTDIV FTSQRT`, the newer moves from FPSCR (`MFFSL` ...),
  decimal and quad precision. Vectors are in other files: VMX in `Ppc64Vector.cls`, and since dev84 the part of VSX listed above in `Ppc64Vsx.cls`;
  the rest of VSX is refused by name. The test programs of this file are built without them (`-mcpu=ppc64-altivec` with zig; `-mcpu=970 -mno-altivec` or older with gcc).

**How it was checked**

| what | against | result |
|---|---|---|
| `tests/test_ppc_fpu.rex`: answers and FPSCR bit by bit from the book's rules, refusals, what has no value, stepping back, freezing; since dev59 the short way against the long way; compares, signs and conversions on both ways | the book | 90 checks |
| `tests/witness/float_ppc.py 7000 3`: one instruction on random operands with the hard cases mixed in, FPSCR random, four rounding modes | QEMU through Unicorn 2.1.4, model MPC7400: target register, FPSCR and CR, each bit where the chip says it has a value | 5,682 compared, 0 differ |
| the same cases | this processor (x86-64, `float_native.c`): result and IEEE flags of arithmetic, conversions, roundings | 2,287 compared, 0 differ |
| `tests/test_libc_float.rex`: a C program with musl that computes with double and float and prints with `%f %e %g`, `strtod`, `fmod` | the text that the same source prints on x86-64 | 11 lines, the same |

The four lines above were run again in this lane on the files of dev57: the same numbers. In `tests/witness/random_ppc.rex` this lane keeps F0 to F31 in columns of their own, so that
`ghidra_ppc.py` still compares the moves of 64 bits and `LFS` with Ghidra's description; the rest of the facility it leaves to `float_ppc.py`. Since dev58 `unicorn_ppc.py` and `random_ppc.rex` are those of
the author's second patch (made over dev56): the 11 moves are compared with the model in Python again, the rest is left to `float_ppc.py`. No other file of that patch differs from dev57.

Unicorn refuses every floating-point instruction on its 64-bit Power models, so its 32-bit MPC7400 was used. That model has no `FCFID`, `FCTID`, `FCTIWU`, `FRIN` and their kin, no `FCPSGN`,
`LFIWAX`, `LFIWZX`: **for these QEMU was not asked here**; this processor was, for the results and flags that C defines. The guest witnesses of the lane run a whole QEMU and can ask it.

Where QEMU 5.0 (the code inside Unicorn 2.1.4) and the book differ, the chip follows the book. The script names each case and does not compare that bit:

1. QEMU never writes FR. 2. It sets FX whenever an exception bit is raised, not only when one goes from 0 to 1. 3. It cuts a NaN to what a single holds in every single-precision instruction.
4. It negates before it rounds in `FNMADD` and `FNMSUB` (wrong in the modes up and down; this processor agrees with the chip there). 5. It clears FI after a move to FPSCR.
6. It sets C of FPRF with VXVC in a compare. 7. It calls a denormalized single a normal number in FPRF. 8. `FCTIW` of a number that is too large answers 8000 0000, where the book has 7FFF FFFF.

## A door for files

Since dev53. Code of this part: Claude (Fable 5.2) in the chat of the AS/400 platform, 29 December 2026, as a patch over dev46. `LinuxCalls` (the Linux system calls of `ppc64`, `riscv32` and `armv4t`) has an attribute `door`.
It is `.nil`, and then nothing is different: a program reads standard input and writes standard output, and a call for a file is refused by name.
A host that has files sets it: the AS/400 platform does for PASE, where the files are those of its integrated file system.

    machine = .AsmMachines~machineFor(.AsmMachines~newCpu("ppc64"), .AsmElf~read(bytes, ""), input)
    machine~environment~door = aDoor
    how = machine~run(limit)                 /* EXITED: machine~environment~exitCode and ~output */

The door answers six messages. A result below zero is an error number of Linux with a minus (-2 no such file, -9 bad descriptor, -13, -17, -21, -22).

| message | result |
|---|---|
| `open(path, flags, mode)` | a descriptor from 3 |
| `close(fd)` | 0 |
| `read(fd, count)` | an array: the count, and the bytes |
| `write(fd, bytes)` | the count |
| `seek(fd, offset, origin)` | the new position |
| `remove(path)` | 0 |

Descriptors 0, 1 and 2 stay with the surroundings: input given beforehand, output kept as state. The numbers of the calls are given for `ppc64` only;
the other chips have the door and no numbers yet. `stat` and directories: see the next section. Not modelled: pipes, and every other call. **What went through the door is with the host: stepping back takes the output and the registers back, not a write to a file.**
Checked by `tests/test_door.rex` (10 checks) with a program in C built by clang and ld.lld (`tests/witness/pase_door.c`, `pase_door.sh`); its bytes stand in the test, so the test needs no compiler.

## What a file is, and directories

Since dev60. Code of this part: Claude (Fable 5.2) in the chat of the AS/400 platform, 29 December 2026, as a patch over dev59; put in and checked in this lane, nothing changed in its code. A C program asks what a name is before it opens it,
and reads directories; until now each of these calls was refused by name. They go through the same door for files. A host answers them by giving its door more methods;
**a method that the door does not have is refused by name, with the name of the method**, so a host of before goes on as it did.

| call of Linux on Power | number | message to the door | result |
|---|---|---|---|
| `stat`, `lstat`, `fstatat` from the working directory | 106, 107, 291 | `status(path, follow)` | an array, see below |
| `fstat`, `fstatat` with an empty path | 108, 291 | `statusOf(fd)` | the same array; descriptors 0, 1 and 2 are pipes and are not asked |
| `getdents64` (`readdir`) | 202 | `entries(fd)` | an array with one array for each name: name, kind, a number for the file |
| `getcwd` | 182 | `current` | the path |
| `chdir` | 12 | `change(path)` | 0 |
| `access` | 33 | `access(path, mode)` | 0 |
| `mkdir`, `rmdir` | 39, 40 | `makeDirectory(path, mode)`, `removeDirectory(path)` | 0 |
| `rename` | 38 | `rename(from, to)` | 0 |
| `readlink` | 85 | `link(path)` | the text; a door without the method: -22, no link |
| `_llseek` | 140 | `seek(fd, offset, origin)` | as `lseek`; the C library of Power seeks so |

- **The array of `status`**: kind (`f` file, `d` directory, `l` link, `p` pipe), bytes, the rights as a number (420 is 0644), user, group, seconds since 1970 of the last change,
  a number for the file, the count of its names. The surroundings write the record of the kernel for `ppc64` from it (144 bytes). A negative number is an error number, as with `open`.
- **A directory is opened with `open`** (the door decides; the flag O_DIRECTORY is 16384 on Power, not 65536). `entries` gives all names each time, without `.` and `..`: the surroundings
  add those two, cut the list into records that fit the buffer of the program, and **keep the place as state** (`DIR.` and the descriptor), so it goes back when the machine steps back, and `rewinddir` works.
  The order of the names is the door's. Linux promises none.
- Not modelled: `openat` and the other calls with a directory descriptor (but `fstatat` from the working directory, which the C library uses), `statx`, `chmod`, `chown`, `utime`, `symlink`, `link`, `truncate`, `dup`.
- Checked by `tests/test_dir.rex` (21 checks) with `tests/witness/pase_dir.c`, linked with musl. The same source printed the expected text on an x86-64 machine with Linux;
  two lines differ by intent: the name of the directory, and the order of the entries. The numbers of the calls and the layout of the record are from the headers of musl 1.2.5 for powerpc64;
  **no Power machine with Linux was asked.**

## Everyday calls of a C program

Since dev62. Code of this part: Claude (Fable 5.2) in the chat of the AS/400 platform, 29 December 2026, as a patch on top of "What a file is, and directories" (REQ-00016943); put in and checked in this lane, nothing changed in its code. The calls that a C program makes beside open and read.

**Without a host:**

| call | number | what it does here |
|---|---|---|
| `getppid` | 64 | 1 |
| `umask` | 60 | kept as state (`UMASK`, 022 at the start). **`open` and `mkdir` now take these rights away before the door is asked**: a file made with 0666 reaches the host as 0644 |
| `nanosleep`, `clock_nanosleep` | 162, 248 | **a sleep takes no time.** The nanoseconds are added to the state `SLEPT`, and `clock_gettime` adds them to its answer, with the clock of the host too |
| `uname` | 122 | Linux, localhost, 5.10.0, #1, ppc64; a door with the method `names` gives the first five (the AS/400 platform says OS400) |
| `getrlimit`, `ugetrlimit`, `prlimit64` | 76, 190, 325 | 1024 open files, a stack of 8 megabytes, no other limit; a limit cannot be set (EPERM) |

**Through the door**, each by a method that the host may have; without it the program is stopped and the method is named:

| call | number | message to the door |
|---|---|---|
| `chmod`, `fchmod` | 15, 94 | `rights(path, mode)`, `rightsOf(fd, mode)` |
| `truncate`, `ftruncate` | 92, 93 | `resize(path, length)`, `resizeOf(fd, length)` |
| `dup`, `dup2`, `dup3` | 41, 63, 316 | `duplicate(fd)` gives the lowest free number, `duplicate(fd, to)` that number; the two share the place |
| `symlink` | 83 | `makeLink(target, path)` |
| `pread64`, `pwrite64` | 179, 180 | no new method: `seek`, `read` or `write`, and `seek` back |
| `fsync`, `fdatasync` | 118, 148 | no new method: 0 for a descriptor that the door knows |
| `link` | 9 | the door is not asked: EPERM, a file has one name |

- **`dup` with descriptor 0, 1 or 2 is refused by name.** Those three stay with the surroundings, so a program cannot send its own output to a file this way.
- Checked by `tests/test_life.rex` (24 checks) with `tests/witness/pase_life.c`, linked with musl: 17 lines, and the same source printed the same text on an x86-64 machine with Linux, but for the name of the machine.
  The numbers of the calls are from the header of musl 1.2.5 for powerpc64. No Power machine with Linux was asked.

## A started process: arguments, environment, memory

Since dev56. Code of this part: Claude (Fable 5.2) in the chat of the AS/400 platform, 29 December 2026, as patches over dev46. For `ppc64`, a linked program that is started at its entry (not called as a function) gets what Linux gives a new process.

    machine = .AsmMachines~machineFor(cpu, program, input, "paged", 50000, .array~of("/home/x/prog", "one", "two"), .array~of("HOME=/home/x"))

- **The stack**: R1 points at the count of arguments, on a boundary of 16 bytes. Behind it stand the addresses of the arguments, a zero, the addresses of the environment, a zero,
  and an empty auxiliary vector; the texts stand above. Without arguments and environment the start is as it was before (32 bytes of zeros). More than half of the stack is refused.
- **`brk`**: the break begins behind the program on a page of 64 K. `brk(0)` reads it; a wish below the start or more than 64 MB above it leaves it where it was, as Linux does.
  New memory holds zeros. **`mmap`** gives memory without a file (`MAP_ANONYMOUS`), in whole pages from 40000000, up to 64 MB a call; a file gives ENODEV, `MAP_FIXED` is refused by name.
  **`munmap`** answers 0 and the memory stays. A program that was called as a function has no break: both calls are refused by name there.
- **Stepping back and freezing**: a page that was mapped stays mapped; how far it was filled is state. So a machine that steps back over `brk` and runs again finds zeros again,
  and a frozen machine goes on with its heap. Memory above the break but inside a mapped page can be read and written: a real kernel would refuse that only beyond the page as well.
- **A program with a C library runs.** Checked with musl, statically linked (`tests/witness/pase_libc.c`: printf, malloc, getenv, fopen, fgets, perror). For that:
  - the file may have thread-local storage (`PT_TLS`) on `ppc64`: the library finds it in the program headers and sets R13 itself;
  - the auxiliary vector has `AT_PHDR AT_PHENT AT_PHNUM AT_PAGESZ` (64 K) `AT_ENTRY AT_UID AT_EUID AT_GID AT_EGID AT_HWCAP` (0) `AT_SECURE` (0) and `AT_RANDOM` (16 bytes, the same in every run);
  - the registers are as the Linux kernel leaves them for a new process: the general and floating-point registers, CR, XER, LR and CTR are 0. The ABI promises R1 only; the kernel clears the rest
    (`start_thread`), and a library that saves and restores CR as it finds it needs that. A program that is called as a function still starts with registers without a value;
  - the calls around the program's own have one honest answer each: `set_tid_address getpid gettid` 4242, `getuid geteuid getgid getegid` 1000, `ioctl` ENOTTY (nothing is a terminal, so output is buffered whole),
    `mprotect madvise` 0, `rt_sigaction` and `rt_sigprocmask` (what the program sets is kept and told back; since dev58), `mremap` ENOMEM, `fcntl` 0 for the flag commands, `sched_getaffinity` one processor, `readv` and `writev`,
    `clock_gettime` (21 June 1988, and a microsecond for each instruction, so a run can be repeated), `getrandom` (bytes that are the same in every run).
- **What the host gives** (since dev58, asked for by the AS/400 platform, REQ-00016749). Without a host every run is the same, as above. A door may also answer:
  - `random(count)`: bytes, `count` or fewer. `getrandom` then has them, and `AT_RANDOM` has 16 of them if the door stands when the program is loaded.
  - `now`: an array of the seconds since 1970 and the nanoseconds. `clock_gettime` then has them.
  - `userId` and `processId`: taken when the program is loaded.
  - So that the door stands before the load: `machineFor(cpu, program, input, memory, tapeLimit, arguments, strings, door)`.
  - **A run stays repeatable.** What the door gave is kept in the surroundings (`environment~given`) in the order of the asking, and how many were asked is state (`GIVEN`).
    A run that is stepped back and goes forward again gets the same answers, and the door is not asked twice. A frozen machine carries them. The door itself is the host's and is not frozen.
- **Signals that the program sends to itself** (since dev58): `kill`, `tkill`, `tgkill`. With the default action the program ends with the status 128 + the signal, as a shell shows it: `abort()` gives 134,
  and what was written before stands. An ignored signal does nothing. A signal with a handler is refused by name: nothing is delivered. The mask is kept and not asked: a blocked signal ends the program too.
- **Refused by name** (since dev58): `fork`, `vfork`, `clone`, `execve`, `pipe`, `pipe2`: one process. `system()` and `popen()` of a C library end there.
- **Not here**: `futex` (one thread only), signals that arrive from outside, sockets, time zones, and every other call: refused by number.
  Arithmetic on float and double, and printf with `%f`, `%e` and `%g`, run: `tests/test_libc_float.rex`. glibc was not tried. Arguments and environment on the command line (since dev60, by Claude (Fable 5.2) in this lane): `rexx asm.rex run PROGRAM --arg one --arg \"two words\" --env HOME=/x`; the name of the file is the first argument.
- Checked by `tests/test_process.rex` (13 checks), `tests/test_ppc_float.rex` (22), `tests/test_libc.rex` (10) and `tests/test_host_gifts.rex` (15). The C library program was built with zig 0.17.1 (clang and the source of musl): `tests/witness/pase_libc.sh`.

## Control Language

    rexx asm.rex run   examples/orders.clp       a CL program that calls one in CL and one in Machine Interface
    rexx asm.rex mi    examples/orders.clp       what it becomes: the source of its Machine Interface programs
    rexx asm.rex trace examples/orders.clp       every step of the machine under the CL command it belongs to

A program in Control Language (`.cl`, `.clp`) becomes a program of the Machine Interface, as the compiler of the AS/400 made one, and runs there; so it goes back
and forward, freezes, and runs in a µMI guest like the others. The Machine Interface is this translator's, not IBM's.

- **Several programs in one file**, also in different languages: each after the first begins with `/* CRTCLPGM: NAME */`, or `/* QPRCRTPG: NAME */` for Machine Interface.
- **Commands**: `PGM` `DCL` `CHGVAR` `IF` `ELSE` `DO` `DOWHILE` `DOUNTIL` `DOFOR` `SELECT` `WHEN` `OTHERWISE` `LEAVE` `ITERATE` `GOTO` `CALL` `RETURN` `MONMSG` `SNDPGMMSG`
  `SUBR` `CALLSUBR` `RTNSUBR` and their ends; since dev17 `CRTPF` (with `RCDLEN`), `DLTF` and `CHKOBJ` for `*FILE` and `*PGM`. Any other command is refused by its name.
- **Variables**: `*DEC` `*CHAR` `*LGL` `*INT` `*UINT`. **Expressions**: + - * /, `*CAT` `*BCAT` `*TCAT`, the comparisons, `*AND` `*OR` `*NOT`, in words or signs, `%SST`, `%BIN` and,
  since dev17, `%CHAR`, which came with IBM i 7.2 and takes the leading zeros away: 0.50 becomes `.50`.
- **`CHGVAR`** converts as IBM's text says: a number in characters is right-aligned with leading zeros, its sign leftmost; characters that are no number send CPF0818.
- **`CALL`** passes variables themselves, numbers as decimal 15 5, and characters in at least 32 bytes.
- **`MONMSG`** stands behind `CHGVAR`, `CALL`, `CALLSUBR`, `SNDPGMMSG`, `CRTPF`, `DLTF` or `CHKOBJ`, or behind the declarations for the whole program. MCH1211 is division by 0 as on the machine. CPF9999 is
  the function check, which takes what nothing else took; CPF0000 includes it.
- **Files**, since dev17: a command of the system goes as text to the program `QCMDEXC`, which a Machine Interface program can call too. A file is its library, name and record length;
  records are not modelled yet, and the libraries are `QTEMP` and `QGPL`. Its escape messages are CPF2105, CPF7302 and CPF9801; the diagnostic CPF5813 before CPF7302 is not sent.

- **The job log behind a refusal**, since dev41 (asked for by the Cornerman chat, REQ-00016045). A program that a driver calls
  ends with RPG9001 whatever went wrong in it. The job keeps every exception of the machine and every escape message, in the order
  they came, with the program and the statement of its source; the 20 newest stay. When a run is refused, the hint of the refusal
  has them:

  ```
  Hint: An escape message RPG9001 from ORDERPRC that no monitor took. Before it in the job, oldest first:
      MCH1211 in ORDERPRC, statement 12 C EVAL B = 10 / A: divides by 0
  ```

  The number is the line of the source file. A host reads the same text with `machine~cpu~jobLog`. The log is state: a step back
  takes its entry away. An IBM i has more in its job log (RNQ0102 with its reply, the function check); this one has what the
  machine itself sent.
- **Commands with any byte in them**, since dev41 (asked for by the AS/400 platform, REQ-00016075). A commander that has the
  method `commandBytes` is called with it in place of `command`, and gets the command as it stands in storage, in EBCDIC, not
  translated. Its answer can have `BYTES`, a directory like `VALUES`: parameter and the bytes for the variable, which go into it
  as they are, 512 at the most. One parameter in both is refused. A call of a program that is not in the source does not go to
  the host yet.
- **COMIT and ROLBK**, since dev40 (asked for by the AS/400 platform, REQ-00016049). Commitment control is the host's.
  - `COMIT` in RPG III, `COMMIT` and `ROLBK` in RPG IV, fixed form and free form, give the commands `COMMIT` and `ROLLBACK` to
    `QCMDEXC`, and that gives them to the commander of the host. Without a commander the command is refused by name when it is
    reached.
  - What the host refuses is an error of the program, as IBM's ILE RPG Reference has it: status 804 for `COMMIT`, 805 for `ROLBK`.
    The indicator in 73 and 74 takes it, or a `MONITOR` group, or the run ends with the message. Status 802 and 803 are not
    given: the machine cannot tell them from the host's message.
  - Refused by name: a boundary in factor 1.
- **The record state, as an interface**, since dev40 (asked for by the AS/400 platform, REQ-00016069). A host can lay records into
  the job before a run and read them after it. These names are state of the processor (`machine~cpu~at(name)`,
  `machine~cpu~set(name, value)`), they are on the tape and in a frozen machine, and they do not change without a word on the lane
  `as400-platform` first.
  - What the AS/400 platform leans on besides (its REQ-00016135), and what therefore stays: `WRITE` of a record format of a
    `WORKSTN` file goes to `environment~workstation~exchange` in a batch run too; all 99 indicators come in `out`; the indicators
    of the running program are `.INS`.
  - Bytes 49 and 50 of the control block of a display file, since dev44: the command key of the last answer, binary, 1 to 24,
    or 0 for Enter and the paging keys.
  - `FILES`: words, one for each physical file, `LIBRARY/NAME:length:n:keys:unique`. `n` is the number of the file, from 0.
    `keys` is `-`, or `place.bytes.type` for each key field with commas between; `unique` is `U` or `N`. Since dev43 a D
    behind the type says that this key goes down: `2.3.SD`.
  - `DBS`: how many files there are. `DBn`: the highest record number of file `n`. `DBn.r`: record `r` of file `n`, its bytes as
    hexadecimal digits; a deleted record has a minus sign before them and keeps its number.
  - The control block of a file in a program, 64 bytes: 1 the file, 11 the library, 21 the record where it stands (4 bytes
    binary), 25 where that is (`S` before all, `B` before that record, `A` behind it, `E` behind all, in EBCDIC), 26 open, 27 the
    record held for update (4 bytes), 31 key fields used, 33 the record length, 37 `I`, `U` or `O`, 42 the record number last
    used, 46 `K` by key. In an RPG program it is `.F.NAME`.
  - `.STATE` in every RPG program, one character: `N` before the first call, `R` after a return with LR off, `E` after LR or an
    error.
  - The objects of a program: `machine~cpu~objects(base)`, each with `name`, `kind`, `type`, `length`, `place`; the segments
    `the object table` and `the storage of the program`; `MiAssembler~static`.
  - Beside them, state of the job that is this package's own and may change: `DSPFS`, `SFL file/record`, `CMDVALUES`, `DATE`.
- **A second call**, since dev38 (asked for by the AS/400 platform, REQ-00015967 point 3). On the machine a job keeps the static
  storage of a program between two calls; an RPG program that returns with LR off goes on with its fields.
  - `machine~again` calls the first program once more in the same job. The machine must have returned (`RETURNED`); then
    `machine~run` runs the new call. A machine that was refused, or has not returned yet, refuses it (`BAD_COMMAND`).
  - Static storage stays as it is, and so does the state of the job: files, subfile records, the job date. Automatic storage is
    new, as for every invocation. The arguments are where they were.
  - RPG: after `RETURN` with LR off the fields, the open files and the place in them are kept, and the next call does not open
    them again. After LR on, the next call begins anew. Since dev38 this holds for the first program of a source too; before, only
    for a program that another one called. Every RPG program is three instructions longer for it.
  - CL: the variables of a program are new in every call, as on the machine.
  - The call is a step of its own on the tape: a step back goes over it, into the call before.
  - Between two calls the host can keep the job as text: freeze the machine that has returned, thaw it later, call `again`.
  - Other surroundings (Linux system calls and the like) do not model it and refuse it by name.
- **Programs of the host**, since dev46 (asked for by the AS/400 platform, REQ-00016075 and REQ-00016177). A program that is called
  and is in no source here can be a program of the host: `QUSCRTUS`, `QSNDDTAQ`, a program of the user's that the host keeps.
  - `machine~environment~programs = object`, with `knows(name)`, which answers 1 for a program it has, and `call(name, parameters)`.
    `parameters` is an array with the bytes of each parameter as they stand in the storage of the caller, EBCDIC and packed as
    they are, in the length that the caller declared.
  - It answers `.nil`, or a directory: `PARAMETERS`, an array in which an entry that is not `.nil` is the new bytes of that
    parameter (not more bytes than came); and for an escape message `ID`, `TEXT` and `DATA`, which the caller gets as from any
    program, so `MONMSG` and `MONITOR` take it.
  - From every language: `CALL PGM(X) PARM(...)` in CL, `CALL` and `PARM` in RPG, a prototype with `EXTPGM`, `CALLX` in the
    Machine Interface. A program of the source comes first, then the programs of the system that are modelled here, then the host.
  - Without such an object, or for a name it does not know, the call is refused as before: OBJECT_NOT_FOUND, MCH3401.
  - What the host does is outside of the machine: a step back does not undo it, and a run that is done again calls it again.
    The object is not frozen with the job; give it to a thawed machine again. The names are kept in the state key `HOSTPGMS`.
  - `tests/test_host_programs.rex`, 15 checks.
- **The layout of a program in storage**, since dev46. Each program has 16 MB (2 MB before): its instruction stream from
  `10000`, its object table from `100000` (13,105 objects; about 818 before), constants from `200000` (2 MB), storage from
  `400000` (4 MB), the first values of automatic storage from `800000` (1 MB). Automatic storage is 6 MB from `A00000`, and one
  source has up to 127 programs. A source that needs more is refused with DOES_NOT_FIT and the number; before dev46 a program
  with too many objects gave MAP_OVERLAP, which said nothing useful. Invocations go 4,096 deep at the most. Use the constants
  (`.MiCpu~stride`, `.MiAssembler~static`, `.MiJob~arguments`) and not the numbers.
- **Commands of the host**, since dev37 (asked for by the AS/400 platform, REQ-00015967). A command that this machine does not model
  can go to the host, as a screen goes to the workstation.
  - `machine~environment~commander = object`, with one method `command(text)`. It gets the command as text, with the values of the
    variables filled in. It answers a directory, or `.nil` when all went well: `ID`, empty or the identifier of an escape message,
    with `TEXT` and `DATA`; and `VALUES`, a directory, parameter to text, for a command that gives something back.
  - `QCMDEXC` gives every command but `CRTPF`, `DLTF`, `CHKOBJ` and `CHGJOB` to the commander, from any language. Without a commander
    such a command is refused by name, as before.
  - An escape message of the host is sent to the program that ran the command. `MONMSG` takes it as any other.
  - Since dev48 (AS/400 platform, REQ-00016497): `CRTPF` with a parameter other than `FILE`, `RCDLEN` and `TEXT`, as
    `CRTPF FILE(LIB/F) SRCFILE(LIB/QDDSSRC)`, goes to the commander, in CL with the line `/* HOSTCMD */` and through `QCMDEXC`.
    With the three parameters alone it is done here, as before. `CRTLF`, `CRTDSPF`, `CRTPRTF`, `CRTRPGMOD`, `CRTBNDRPG` and
    `CRTPGM` were never modelled here, so with `/* HOSTCMD */` they went to the commander already; a test now says so.
  - CL: with the line `/* HOSTCMD */` anywhere in the source file, a command that the translator does not know is no refusal: it
    becomes a call of `QCMDEXC`. Without the line it is refused when the program is translated, as before. The line is the switch,
    so that a wrong name is still found early where no host is meant.
  - A parameter that is one variable alone, as `RTNVAR(&X)`, can get a value back: after the command the program asks for the
    value of that parameter (the program `MICMDVAL`, the model's own) and puts it into the variable, as `CHGVAR` would. A
    parameter that the host gives no value for keeps what it had.
  - In the text a variable stands with its value, without the blanks at its end. A character variable longer than 10 that is
    a parameter alone goes in apostrophes: `TEXT('Two words')`. This rule is this translator's decision; apostrophes in the value
    are not doubled.
  - The values of the last command are state of the job (`CMDVALUES`), so a step back takes them back. What the host itself did is
    the host's: a step back does not take it back, and a step forward again on the tape does not ask the host again.
  - Corrected on the way: `QCMDEXC` with an unknown command ended in INTERNAL_ERROR since dev17; it is NOT_MODELLED by name now.

`tests/testcl.clp` is a CL program that Gemini wrote from memory, unchanged. It runs here. Its call with `FAIL` is meant to reach its own trap `ERRHANDLE`, and does not: `SNDPGMMSG` with
`MSGTYPE(*ESCAPE)` and no `TOPGMQ` sends to the caller and ends the program, and `MONMSG` sees only messages to the program itself. So the caller gets CPF9898, and `QTEMP/CLTESTF`
stays behind. With `TOPGMQ(*SAME)` the trap is reached; the file still stays, because `ERRHANDLE` does not delete it. Its line 18 has 89 characters, and the usual source member holds 80.

## RPG III

    rexx asm.rex run   examples/payroll.clp      a CL program that calls one in RPG
    rexx asm.rex mi    PROGRAM.rpg               what it becomes: the source of its Machine Interface program
    rexx asm.rex trace examples/payroll.clp      every step of the machine under the specification it belongs to

    rexx asm.rex run   examples/sales.clp        a file with a key, an RPG program that fills it, and a report with totals for each region

Since dev18; files since dev19. A program in RPG III, as RPG/400 has it, becomes a program of the Machine Interface like one in CL. The columns are IBM's. In a file with several
programs its name stands in `/* CRTRPGPGM: NAME */`.

- **Specifications**: `E` for arrays, also with their data behind `**` and with a partner array; `I` for data structures, with occurrences, first values, packed
  and binary subfields, and for named constants; `C` for calculations; since dev19 `F` for files, `I` for their records and `O` for output.
- **Operations**: `ADD` `SUB` `MULT` `DIV` `MVR` `Z-ADD` `Z-SUB` `SQRT` `XFOOT`, `MOVE` `MOVEL` `MOVEA` `MHHZO` `MHLZO` `MLHZO` `MLLZO`, `IFxx` `ANDxx` `ORxx` `ELSE`
  `DO` `DOUxx` `DOWxx` `ITER` `LEAVE` `SELEC` `WHxx` `OTHER` `CASxx` `CABxx` `GOTO` `TAG` and their ends, `EXSR` `BEGSR` `ENDSR`, `COMP` `SETON` `SETOF`,
  `CALL` `PARM` `PLIST` `RETRN`, `CAT` `SUBST` `SCAN` `CHECK` `CHEKR` `XLATE`, `TESTN` `TESTZ` `TESTB` `BITON` `BITOF`, `LOKUP` `SORTA`, `OCUR` `CLEAR` `DEFN *LIKE` `DSPLY`.
- **Indicators**: 01 to 99, H1 to H9, L1 to L9, LR and RT, as conditions with `AN` and `OR`, as resulting indicators, as `*IN05`, `*IN,X` and the array `*IN`.
- **The cycle** of a program without a primary file: total calculations from the second pass on or with LR, halt indicators, LR, RT. After `RETRN` a program
  keeps its fields for the next call; after LR it begins anew. A program that nothing can end is refused as `NO_END`.
- **Numbers that do not fit** lose digits at both ends without an error, as IBM says. Machine Interface has an exception there; the translator lets it be ignored.
- **Errors**: an indicator in columns 56 and 57, or `*PSSR`, or the program is given up and its caller gets RPG9001, as if somebody had answered the
  inquiry message with C. The first program of a run has no caller, so there the error is shown as it happens.
- **Files**, since dev19. A physical file is made from its DDS, which stands in the source file after `/* CRTPF: NAME */`: one record format, fields of the types
  A, S, P and B, key fields, `UNIQUE`. It is in QGPL, and empty, when the run begins. CL's `CRTPF` with `RCDLEN` makes a file without a key while the run goes on.
  - Since dev41 the DDS of a physical file is read by IBM's book (IBM i 7.2, Programming: DDS for physical and logical files,
    the positional entries). A line with nothing behind column 6 is a comment; column 6 has `A` or nothing; columns 8 to 16, 18
    and 39 to 44 can hold comment text. A name begins in column 19 and a length ends in column 34, or the line is refused.
    Keywords can stand on lines of their own behind what they belong to, several on a line, and go on in the next line with `+`
    or `-`. Type `H` is bytes, laid out and compared like `A`. Read and without effect on the record: `TEXT COLHDG ALIAS EDTCDE
    EDTWRD CHECK CHKMSGID CMP COMP RANGE VALUES REFSHIFT`; on a key field `SIGNED` for a number and `UNSIGNED` for characters,
    which is what happens anyway.
  - Since dev43 (asked for by the AS/400 platform, REQ-00016095): `DESCEND` on a key field. The key word in `FILES` gets a D
    behind its type, as `2.3.SD`, and every operation by key goes by it: the records come with that key going down, `SETLL` goes
    to the first record at or behind the key in the order of the file. Checked with IBM's values of page 71: 98, 0, -98, 97, 20,
    99 come as 99 98 97 20 0 -98.
  - Refused by name as not modelled: the types F, L, T, Z, 5 and the DBCS types; more
    than 31 digits (IBM: 63) and binary with more than 9 (IBM: 18) or with decimal positions; `ABSVAL`, `DIGIT`,
    `ZONE`, and `UNSIGNED` on a number; `FIFO`, `LIFO`, `FCFO`, `ALTSEQ`; `DFT`, `ALWNULL`, `VARLEN`, `CCSID` and the date
    keywords; a joined logical file (`JFILE`, J in column 17; see dev102); for the others see dev96 and dev99.
  - Not read against the book yet: the keyword pages (37 to 88), so a parameter of a keyword that is read without effect is not
    checked.
  - A file is described by its DDS (`E` in column 19) or by the program (`F`), with or without a key. One file can be the primary file (`P`); the others are full
    procedural (`F`) or output.
  - `READ` `READP` `READE` `CHAIN` `SETLL` `SETGT` `WRITE` `UPDAT` `DELET` `OPEN` `CLOSE` `EXCPT` `KLIST` `KFLD`; a key can be the first fields of the file's key.
  - Output records of the types H, D, T and E, to a file or to the printer files `QPRINT` and `QSYSPRT`, with conditions, `AND` and `OR` lines, constants, `B` in
    column 39, and the edit codes 1 to 4, A to D, J to M, Y and Z. Numbers that are keys sort by their value.
  - With a primary file the cycle reads a record on every pass, sets the control level indicators L1 to L9 when a control field changes, does total time
    before the fields of the new record are there, and sets LR on behind the last record. Records, the place in each file and the printed lines go back
    with the steps, like all else.
  - Since dev20: a file that the program describes can have several record types, told apart by record identification codes (C, Z, D, N, `AND` and
    `OR` lines), each with its indicator; fields can have indicators for plus, minus and zero or blank. A record of no type is RPG1011.
  - Since dev20: tables (`TABxxx`), with `LOKUP` and a second table in the result field.
  - Since dev20: pages. A printer has 66 lines on a page, and line 60 is the overflow line. Skipping to a line that is behind begins a page; the output has a
    form feed there. The overflow indicator of the file comes on when the overflow line is printed or passed. `PAGE` counts the pages.
  - Since dev20: `UDATE`, `UDAY`, `UMONTH`, `UYEAR`. A job begins on 21 June 1988, so that a run is the same every day; CL's `CHGJOB DATE('122686')` changes it.
  - An error on a file goes to the indicator in columns 56 and 57, to `*PSSR`, or ends the program. The messages have the numbers of RPG's file status: RPG1021
    a key twice, RPG1211 not open, RPG1221 no record read before, RPG1216 does not open. A file that is not there sends CPF4101.
  - **Not IBM's**: a program reaches its files through one program of this emulator, `MIFILEIO`; on the machine it goes through an open data path that the
    system builds. The texts of the RPG messages are this emulator's words.
- **Not in here**: `TIME`, `DSPLY` with an answer, the LR indicator of `CALL`, `MOVEA` with numbers, `RESET`. For files: display files, secondary files and
  matching records, logical files, renamed fields, edit words, fetch overflow, line counter specifications, locks between jobs, commitment control.
- **Where IBM's text leaves a question**, this translator does: `SQRT` without H cuts off; `DSPLY` shows no decimal point, 22.50 is `2250`; an output line under an overflow indicator is
  printed at overflow time, behind total time, and at no other time; `MOVEL` with P into a
  longer number makes it positive.

## COBOL

    rexx asm.rex run   examples/accounts.cbl      a file with a key and one without: written, read by key and in order, changed, deleted
    rexx asm.rex mi    PROGRAM.cbl                what it becomes: the source of its Machine Interface program

Since dev49 (`src/IbmCobol.cls`; Claude Fable 5.2, written as a patch over dev46 in the chat of the AS/400 platform). A program in COBOL as COBOL/400 has it, ANSI X3.23-1985, becomes a program of the Machine Interface like
one in CL or RPG. In a file with several programs its name stands in `/* CRTCBLPGM: NAME */`. Columns 1 to 6 and behind 72 are not read; `*`, `/` and `D` in column 7 make a comment.

- **Data**: WORKING-STORAGE, LINKAGE and FILE SECTION; levels 01 to 49, 77 and 88; `PIC` with X, A, 9, S and V; DISPLAY (zoned, the sign in the zone of the last digit),
  `COMP-3` and `PACKED-DECIMAL`, `COMP` `COMP-4` `BINARY` (2 bytes to 4 digits, 4 bytes to 9), `INDEX`; `VALUE` with literals, hexadecimal literals and figurative
  constants; `OCCURS` with a fixed number, tables in tables, `INDEXED BY`; `REDEFINES`, since dev67 also on level 01 and 77 of WORKING-STORAGE and LINKAGE (the two records are views of the same bytes, as IBM's symbolic maps `mapI` and `mapO` are; the redefining record may be shorter or, since dev68, longer in WORKING-STORAGE: the storage is that of the longest view, and the bytes behind the first record start as blanks; a longer one in LINKAGE is refused by name, because the bytes are the caller's; a VALUE in it is refused; asked for by the screen designer through the AS/400 platform, REQ-00017175; code: Claude (Fable 5.2); 11 checks in `tests/test_cobol.rex`, two of them in the LINKAGE SECTION since dev68; not checked against IBM's compiler); `FILLER`; names made the only one with `OF` and `IN`.
- **Edited numbers**: 9, Z, `*`, comma, point, B, 0, `/`, a fixed or floating `+`, `-` and `$`, `CR` and `DB`. Zeros are suppressed before the decimal point only.
- **Statements**: `MOVE`, `ADD` `SUBTRACT` `MULTIPLY` `DIVIDE` with `GIVING`, `ROUNDED`, `REMAINDER` and `ON SIZE ERROR`, `COMPUTE` with `+ - * /` and brackets, `IF` with
  `ELSE`, `END-IF` and `NEXT SENTENCE`, `EVALUATE` of a value or of `TRUE` with `THRU` and `OTHER`, `PERFORM` of paragraphs and sections with `THRU`, `TIMES`, `UNTIL`,
  `VARYING` and `WITH TEST AFTER`, and in line to `END-PERFORM`, `GO TO`, `CONTINUE`, `EXIT`, `EXIT PROGRAM`, `GOBACK`, `STOP RUN`, `DISPLAY`, `ACCEPT ... FROM DATE`,
  `CALL 'NAME' USING`, `INITIALIZE`, `SET` for condition names and indexes, `STRING`, `INSPECT` with `TALLYING`, `REPLACING` and `CONVERTING` for single characters.
- **Conditions**: relations in signs and in words, `NUMERIC` and `ALPHABETIC`, `POSITIVE` `NEGATIVE` `ZERO`, condition names with values and ranges, `AND` `OR` `NOT`,
  brackets, and the short forms `A > 5 AND < 20` and `B = 1 OR 2`. A part of an item is `NAME(from:length)`.
- **Files**: `SELECT name ASSIGN TO DATABASE-file`, sequential or `INDEXED`, `ACCESS` sequential, random or dynamic, `FILE STATUS`. `OPEN` (`OUTPUT` empties the file),
  `CLOSE`, `READ` by key and `NEXT`, `WRITE`, `REWRITE`, `DELETE`, `START` with `=`, `>`, `>=`, and `INVALID KEY`, `AT END` and their `NOT`. `COPY DDS-ALL-FORMATS OF file`
  gives the record its fields. The key is the one of the DDS. Status 00, 10, 22, 23, 39, 43, 47, 48, 49.
- **Ours, where the standard or IBM leaves a choice or we differ**: an item without VALUE begins as blanks or zero, where the machine gives no promise. A size error
  without `ON SIZE ERROR` cuts digits off at the left. A subscript that stands in a variable is not checked. `DISPLAY` shows a zoned number as its bytes, so a negative
  one ends in a letter; a packed or binary one as digits with a point and a minus. A file error that nothing in the program looks at ends it with CPF9898, not with
  IBM's own message number. `STOP RUN` in a called program returns to the caller. A paragraph must not be the end of two PERFORMs that are active at once.
  A job begins on 21 June 1988, as for RPG, and years below 40 are in this century.
- **Not in here, refused by name**: `COPY` of a member (a source file has no library; the AS/400 platform puts members in), `EXEC CICS` (the platform makes calls of it),
  `SORT` `MERGE` `SEARCH` `UNSTRING` `ALTER` `CANCEL`, the report writer, declaratives, `MOVE` and `ADD CORRESPONDING`, `OCCURS DEPENDING ON`, level 66, `SIGN`, `JUSTIFIED`,
  `BLANK WHEN ZERO`, `**`, floating point, `EVALUATE` with `ALSO`, `GO TO DEPENDING ON`, `CALL` of a name in an item and `BY CONTENT`, `ACCEPT` from a person, a literal
  that goes on in the next line, relative files, printer and display files.
- **A record that another job holds**, since dev51 (AS/400 platform, REQ-00016581; code: Claude Fable 5.2, lane rexxmas-asm). This emulator
  has one job. A host with more says which records of a file are held: the state key `DBn.HELD`, record numbers with blanks between
  them (`n` is the file's number in `FILES`). A file that is open for update cannot take such a record: the data management answers
  16, nothing is read, and the file stands where it stood. A file that is open for input reads it.
  COBOL: with `FILE STATUS` the item gets `9D` and the program goes on, so it can try again; without it the program ends with the
  escape CPF5027. For `READ`, `REWRITE` and `DELETE`. RPG: status 1218 (message RPG1218), to the error indicator of the operation
  when it has one. `tests/test_held.rex`, 15 checks. That COBOL/400 gives 9D is the platform chat's finding; I did not confirm it
  from a page of IBM's.
  Since dev55 (AS/400 platform, REQ-00016645): the operation extender N of RPG, `READ(N)`, `READE(N)`, `READP(N)`, `CHAIN(N)`, in
  the free form and in columns, reads without a lock. So it reads a record that another job holds, and it leaves no lock: an
  `UPDATE` or `DELETE` behind it is the error of an update without a record, as on the machine. Before dev55 the N was passed
  over, and the record was locked. The data management has the operations `READN`, `READEN`, `READPN`, `CHAINN` and, since dev61, `READPEN` for it.
- **Intermediate results of `COMPUTE`** (dev52; code: Claude (Fable 5.2) in this lane). IBM's table "Compiler Calculation of
  Intermediate Results" (ILE COBOL Reference for IBM i 7.4, appendix B; found by Muse, 29 December 2026) says for a division:
  the quotient has (d2 - d1) or dmax decimal places, whichever is greater. d2 are the decimal places of the dividend, d1 those of
  the divisor. A quotient is cut there, not rounded. So `COMPUTE Q = (B + 2) * 4 - 10 / 4` with `Q PIC 9(3)` and B = 3 gives
  018 now (10 / 4 is 2), where dev49 to dev51 gave 017; GnuCOBOL 3.1.2 with `-std=ibm` gives 018 too.
  - dmax here: the most decimal places of a receiver or of an operand of the statement that is not a divisor; a receiver with
    `ROUNDED` counts one place more. **This part is not read from IBM's page**: I could read the table only as an excerpt, and
    the definition of dmax is the one of IBM's COBOL for z/OS as I remember it and as GnuCOBOL does it. `COMPUTE Q ROUNDED = 10 / 4`
    gives 003 with it.
  - A sum or difference has the greater number of decimal places of its two operands, a product the sum of them; at most 9 are
    kept here (IBM keeps up to 30 or 63 digits in all, by its second table; that table is not modelled).
  - Only `COMPUTE`. An expression in a condition (`IF A / B > 2`) keeps 9 decimal places as before. `DIVIDE` has no intermediate
    result. `**` is refused as before.
  - An expression that divides is read twice by the translator, because dmax is known only at its end.
- Checked by `tests/test_cobol.rex`, 230 checks, against what the standard says for each statement. No COBOL compiler of IBM's was at hand: nothing was compared with COBOL/400.

## RPG IV

    rexx asm.rex run   examples/quote.rpgle      definitions, expressions and built-in functions
    rexx asm.rex run   examples/stock.clp        RPG IV with a keyed file, the cycle and a printed report
    rexx asm.rex run   examples/count.rpgle      integers, FOR, ELSEIF, += and %CHAR
    rexx asm.rex run   examples/free.rpgle       free form, a qualified data structure, characters of varying length
    rexx asm.rex run   examples/procs.rpgle      procedures: values and references, one that calls itself
    rexx asm.rex run   examples/guard.rpgle      MONITOR groups, %STATUS, an error that comes back from a procedure
    rexx asm.rex run   examples/dates.rpgle      dates: durations, the end of a month, %DIFF, a wrong date
    rexx asm.rex run   examples/order.rpgle --stdin < examples/order.in      a display file: EXFMT, command keys
    rexx asm.rex run   examples/picks.rpgle --stdin < examples/picks.in      a subfile: a list, typed into, read back with READC
    rexx asm.rex mi    examples/line.rpgle       CALL 'GDDM': a line and a key; it runs where the host gives graphics
    rexx asm.rex mi    examples/quote.rpgle      the Machine Interface program that it becomes

Since dev21. A file with the ending `.rpgle`, or a program after `/* CRTBNDRPG: NAME */`, is RPG IV in its fixed form: the columns of ILE RPG. It becomes
Machine Interface by the same translator as RPG III, and programs in RPG IV, RPG III, CL and Machine Interface call each other.

- **Definitions** (`D`): fields (`S`), constants (`C`), data structures (`DS`) with subfields by their places or by their length; the types A, N, P, S and B;
  the keywords `INZ` `DIM` `LIKE` `CTDATA` `PERRCD` `ASCEND` `DESCEND` `CONST` `OCCURS` `OVERLAY`. Names have up to 14 characters, and `_` is one of them.
- **Calculations** (`C`): all the operations of RPG III under their new names (`SETOFF`, `LOOKUP`, `RETURN`, `SELECT`, `WHENxx`, `DEFINE`, `OCCUR` ...), the
  extenders `(H)` and `(P)`, `ARR(I)` for an element, and `EVAL`, `IF`, `DOW`, `DOU` and `WHEN` with an expression, also over several lines.
- **Expressions**: `+ - * /`, brackets, `= <> < > <= >=`, `AND` `OR` `NOT` (the right side of `AND` and `OR` is not looked at when the left one settles
  it), `+` for characters, `*ON` `*OFF` `*BLANKS` `*ZEROS`, indicators, and `%TRIM` `%TRIML` `%TRIMR` `%SUBST` `%ABS` `%LEN` `%SIZE` `%ELEM` `%SCAN` `%EDITC`.
- **Precision**: a result between two operations has the digits and decimal places of IBM's table (Precision of Intermediate Results). **IBM has 63 digits
  at most there; this emulator has 30**, because its Machine Interface, like the Machine Interface of IBM's manual, has packed numbers of 31 digits. What does not fit behind the point
  is cut off. A number that is too large for the field of an `EVAL` is an error, RPG's status 103, and not cut off as in `ADD` or `MULT`.
- **Files**, since dev22 (`F`, `I`, `O`): what RPG III has here, in the columns of ILE RPG: files with and without a key, described by DDS or by the
  program, record types, control levels, the cycle with a primary file, output records with edit codes, pages. The keywords `OFLIND`, `USROPN` and
  `KEYLOC`. Example: `examples/stock.clp`.
- **Since dev25**: integers of 5 and 10 digits (type `I`, 2 and 4 bytes; a value that the bytes cannot hold is an error, status 103, in `EVAL`
  and in `ADD` alike); `FOR` with `TO`, `DOWNTO` and `BY`, and `ENDFOR`; `ELSEIF`; `+=` `-=` `*=` `/=`; `%CHAR` of a number or of characters;
  `INZ(*BLANKS)` and `INZ(*ZEROS)`.
- **Free form**, since dev26 (`src/IbmRpgFree.cls`): a source that begins with `**FREE`; the lines between `/FREE` and `/END-FREE`; and a line
  of a fixed source that has nothing in columns 1 to 7. A statement ends with a semicolon and can go over lines; `//` begins a comment.
  Each statement becomes one specification of the fixed form, so one translator decides what a program means.
  Statements: assignments (also `+=` `-=` `*=` `/=`), `IF` `ELSEIF` `ELSE` `ENDIF`, `DOW` `DOU` `ENDDO`, `FOR` `ENDFOR`,
  `SELECT` `WHEN` `OTHER` `ENDSL`, `LEAVE`, `ITER`, `BEGSR` `ENDSR` `EXSR`, `CLEAR`, `RETURN`, `EVAL`, and `DSPLY` of a field, a literal or
  an expression that makes characters. Definitions: `CTL-OPT`, `DCL-S`, `DCL-C`, `DCL-DS` to `END-DS`, and `DCL-PI *N` to `END-PI` for the
  parameters of the program, with the types `CHAR` `VARCHAR` `INT` `PACKED` `ZONED` `BINDEC` `IND` and `LIKE`.
  Since dev47, the rest of that order (REQ-00016375, parts B8 and C):
  - `VARCHAR(n) DIM(m)`: an array of characters of varying length that stands alone. Each element has its own length. In
    expressions, as the target of an assignment, with `+=`, `%LEN`. Not: in a procedure or a data structure, as a parameter,
    with first values, in an operation on the whole array other than `CLEAR`.
    Since dev54 (AS/400 platform, REQ-00016609): `%LOOKUP` in such an array, with a start and a number of elements; equal is
    as RPG compares characters, with blanks behind the shorter one. `CLEAR` of the whole array, or of one element: length 0.
    `tests/test_rpg4_flylo.rex`, 50 checks.
  - A procedure that is not in the source: `DCL-PR openIFS INT(10) EXTPROC('open')` with its parameters. A call of it, in an
    expression or alone, goes to the host: `machine~environment~programs` with `knowsProcedure(name)` and
    `callProcedure(name, parameters)`. The name is as the source writes it between the apostrophes (`open` is not `OPEN`).
    `parameters` is an array of bytes, as for a program of the host: first the value that comes back, 4 bytes binary, when the
    prototype has a type; then one for each parameter. `INT(10)` and `UNS(10)` with `VALUE` or `CONST` are 4 bytes binary.
    `POINTER VALUE` with `%ADDR(field)` is the bytes of the field, and the host can change them. `POINTER VALUE
    OPTIONS(*STRING)` with characters is a work field with the characters and X'00' behind them; it can be longer than the
    string, so read to the first X'00'. The answer is as for a program: `.nil`, or a directory with `PARAMETERS`, and `ID`,
    `TEXT`, `DATA` for an escape message.
  - `%ADDR(field)` is modelled only as such a parameter: of a field of characters of fixed length that stands alone, or a data
    structure. Pointers as values: since dev92.
  - Other parameters (by reference, `CHAR`, `PACKED`), another returned type than `INT(10)`, and `EXTPROC(*CWIDEN ...)` are
    refused by name. On IBM i a procedure that nothing has stops `CRTPGM`; here the call is refused when it runs, because the
    translator has no host. `tests/test_rpg4_flylo.rex`, now 47 checks.
  Since dev46, what still stopped the Flylo programs on dev45 (Tom Dyer's order through the AS/400 platform, REQ-00016375):
  - `SETLL *START file` and `SETLL *END file`.
  - `LEAVESR`, in free and in fixed form: to the `ENDSR` of the subroutine.
  - A key list takes literals and expressions: `CHAIN (flight : %TRIM(seat)) PAXL1`. A key without brackets can be an expression
    too. The value goes into the key field of the file as an assignment puts it there; characters for a key of numbers, or the
    other way, are refused.
  - `%PARMS`, and `OPTIONS(*NOPASS)` for a parameter in the `DCL-PI` of the program. Every parameter behind one with `*NOPASS`
    has it too, as IBM says. `%PARMS` in a procedure, and other `OPTIONS`, are refused by name.
  - `%LOOKUP(value : array : start : count)`: the index of the first equal element, or 0. An element outside of the array is
    status 121. Arrays of characters of varying length are searched since dev54 (see above); a table is searched with `%TLOOKUP`.
  - **dev79: tables, and `%TLOOKUP`, `%TLOOKUPLT`, `%TLOOKUPLE`, `%TLOOKUPGT`, `%TLOOKUPGE`** (`value : table : other table`).
    A standalone array whose name begins with `TAB` is a table, as IBM has it: its name stands for one element, the current
    one, which is the first until a search finds another; it has no index. Before dev79 ILE RPG here treated such an array as
    an ordinary one. A found element is the current one of the table and of the other table; when nothing is found both keep
    their places. Of several equal elements the first is taken. `LT` and `GT` take the nearest element on their side, and with
    `LE` and `GE` need `ASCEND` or `DESCEND`. Refused: an array that is no table, a table in a procedure, a name of more than 10
    characters, and another table with fewer elements than the one searched. The elements are looked at one after the other,
    not by halving, so a table that is not in the order it declares may answer otherwise than on an IBM i.
    `tests/test_rpg_tlookup.rex` (16 checks).
  - **dev80: `RENAME(format:name)`** on an externally described disk file, in `DCL-F` and in fixed form. The record format has
    the new name in the program: `READ`, `WRITE`, `UPDATE`, `DELETE`, `CHAIN`, `SETLL`, `%EOF` take it, and the old name is
    not known. Two files with the same format name can so be used together. Refused: a name that is not the file's format, a
    new name that is the file's name or that the program has already, `RENAME` for a display file, a program-described file, or
    twice for one file. `tests/test_rpg_rename.rex` (6 checks).
  - **dev81: `%KDS(data structure : number of keys)`** as the key of `CHAIN`, `SETLL`, `SETGT`, `READE`, `READPE` and
    `DELETE` in free form. The subfields are the parts of the key in the order of their declaration; a number of keys, a
    literal, takes the first so many. Refused: a number that is a variable, a structure with occurrences or a template, a
    subfield that is a structure or an array or stands over another one, more keys than subfields or than the file has, a
    type that is not the key field's. `tests/test_rpg_kds.rex` (7 checks).
  - **dev82: `OPTIONS(*NOPASS)` in a program prototype** (`DCL-PR ... EXTPGM`): a call can leave such a parameter out, with
    every one behind it, which must have it too. The program called asks `%PARMS` how many came, as since dev46. Not modelled
    still: parameters of a procedure that can be left out, `*OMIT`, `*VARSIZE`, `*STRING` for a program, `*TRIM`,
    `*RIGHTADJ`, and `VALUE` in a program prototype, which IBM does not have. `tests/test_rpg_nopass.rex` (4 checks).
  - **dev83: `PUSHFQ`, `POPFQ`, `LAHF`, `SAHF` on x86-64** (found missing by the Bench chat). RFLAGS is pushed as a user
    program sees it: IF and bit 1 set, the six status flags and DF. A flag that has no value makes its byte unknown, or AH
    unknown. `POPFQ` refuses TF, NT, AC and ID by name, and a word nothing wrote. Still not here, and refused:
    `ENTER`, `XLATB`, `MOVBE`, `CRC32`, `ANDN` and the other BMI forms, `CPUID`, `RDTSC`. `tests/test_x86_flags.rex`
    (64 checks, 60 of them numbers a real x86-64 processor gave).
  - Names of more than 14 characters. The columns of the fixed form hold 14, so the reader of the free form gives a longer name a
    short one: its first 10 characters, `#` and a number (`BUILDCANDI#1`). A refusal says the name as the source wrote it; a
    listing of the made program and the names in a frozen state show the short one. A field of a file can be longer than 10
    characters with its `PREFIX`. In fixed form a name still has 14 characters at the most.
  - `CTL-OPT NOMAIN`: a source of procedures only. It is made; called as a program it ends at once. A calculation outside of a
    procedure, parameters of a program, output records or a primary file are refused, because such a module has no cycle.
  - Sizes. A field of characters, fixed or varying, that stands alone has up to 32,767 bytes (256 before), the longest string of
    the machine; so has a string that an expression joins (1,024 before). A subfield of a data structure stays at 256.
    An array of more than 32,767 bytes stands alone in the program, begins with blanks or zeros, and is used element by element;
    an operation on the whole of it, first values for it, and such an array as a parameter, a subfield or in a procedure are
    refused by name. A program has 4 MB of storage (65,536 bytes before).
  - Not in dev46 (the first two came with dev47): `VARCHAR` with `DIM`; a prototype with `EXTPROC` of something outside of the source (stream files); `VALUE` and
    `OPTIONS` on a parameter of a called program; `RENAME`, `INFDS`, `%KDS` (`READPE` came with dev61; `(E)` on the operations of a disk file, and `READE` and `READPE` with `*KEY`, with dev66). Not checked against IBM's compiler.
    I did not have the Flylo sources: the tests are my programs of the same shape (`tests/test_rpg4_flylo.rex`, 35 checks).
  Since dev45, from the Flylo programs of 28 December 2026. Muse wrote one set on AlchemyOS4, with the machine to try them on,
  and another Muse wrote a set from a specification alone; the AS/400 platform compiled both (REQ-00016329, REQ-00016333).
  - One statement on a line. Behind the semicolon a line of free form is blank or has a comment that begins with `//`. A second
    statement there is refused, as IBM's compiler refuses it. The first set had such lines in four programs, and dev44 took them.
  - Without `**FREE` in line 1 the source is column-limited: free-form code stands in columns 8 to 80, columns 6 and 7 are
    blank, columns 1 to 5 can hold a sequence number, and what stands behind column 80 is a comment (IBM, ILE RPG Reference,
    Free-Form Statements). Between `/FREE` and `/END-FREE` too. Code in other columns is refused, and the refusal names `**FREE`.
  - Hexadecimal literals: `X'C2'` in an expression and as a first value, `INZ(X'00')`.
  - `PREFIX(AB)` and `PREFIX(AB : 2)` of a described disk file, on a file specification and on `DCL-F`.
  - A program called through its prototype: `DCL-PR NAME EXTPGM('PROGRAM')` with its parameters, called as `NAME(A : B)` or
    `CALLP NAME(A : B)`, is `CALL` with one `PARM` for each. A parameter with `CONST` takes any expression; without `CONST` a
    field stands there.
  - `DCL-PROC NAME EXPORT` with its prototype `DCL-PR NAME ... EXTPROC('NAME')` in the same source: so a host can lay the
    procedures of another module into the source that it hands over. A prototype of something that is not in the source is
    refused by name as before; so is a prototype under another name than its procedure.
  - CL: `X'00080F'` as `VALUE` of `DCL` and as a parameter of `CALL` is the bytes. `CHGJOB` with a parameter other than `DATE`
    goes to the commander of the host, when the source hands commands on.
  - Not checked against IBM's compiler; the rule of one statement on a line rests on IBM's reference as the AS/400 platform
    read it and on an entry in IBM's Ideas that asks for more than one statement on a line.
  Since dev44:
  - The command-key indicators `KA` to `KY` (no `KO`): `*INKC` is on when the answer of the workstation came with F3, and all
    the others are off, with or without a response indicator in the DDS. In the conditioning columns too. Asked for by the
    Cornerman chat (REQ-00016155): a model looked for F3 in three ways before it found the one that was modelled. The key
    stands in bytes 49 and 50 of the control block of the display file, 1 to 24, or 0.
  - A refusal of a line of DDS has the columns of the line in its hint, as IBM's editor heads them for a display file or for a
    physical file, and the line under them.
  - The estate bans `+0` behind a value: it reads as a cast and is none. The 71 uses in this package are gone. Where a number
    had to be made plain, `trunc` says so for a whole number and `format` for one with decimal positions; where the value was
    plain already, nothing stands. `sh run_tests.sh` fails when one comes back.
  Since dev43, from the replay of the 84 sources that Haiku and Sonnet wrote in the trial (Cornerman chat, REQ-00016129):
  - Nothing in the columns of a calculation is passed over. An operation that takes no result field and sets no indicator (`IFxx`,
    `DOWxx`, `DOUxx`, `WHENxx`, `IF`, `DOW`, `SELECT`, `ELSE`, the `END` family, `ITER`, `LEAVE`, `EXSR`, `BEGSR`, `ENDSR`, `GOTO`,
    `TAG`, `MONITOR`) refuses what stands there, and says how an indicator is tested. `SETON`, `SETOFF` and `COMP` keep their
    indicators. This holds for RPG III too, with its columns.
  - A refusal of a calculation in fixed form has the columns of the line in its hint, as IBM's editor heads them, and the line
    under them:

    ```
         CL0N01Factor1+++++++Opcode&ExtFactor2+++++++Result++++++++Len++D+HiLoEq
         C                   READ      STOCK                 90
    ```
  - `%DEC`, `%DECH`, `%INT` and `%INTH` of characters, by IBM's rules: blanks anywhere, a sign before or behind, one decimal
    point that is a period or a comma. Anything else, and blanks alone, is status 105; too many whole digits is status 103.
  - `tests/witness/cornerman_sources.rex DIRECTORY [expected]` runs the 84 sources of `oorexx_cornerman_rpg_sources` and says
    for each whether it is made, and whether it ends. `sh run_tests.sh` does it when `CORNERMAN_SOURCES` names the package.
    On dev43: 10 programs are made, 64 are refused, none runs for ever. More made is not better: most of the sources are wrong.
  Since dev42, ordered by Tom Dyer after the same trial ("Freeform next"): files in free form.
  - `DCL-F NAME` for a file that is described outside of the program: `DISK` or `WORKSTN`, with `(*EXT)` or without; `KEYED`;
    `USAGE(*INPUT : *OUTPUT : *UPDATE : *DELETE)`; `USROPN`; `SFILE(record : field)`. Without `USAGE` a disk file is read, and a
    display file is written and read.
  - `READ`, `READE`, `READP`, `CHAIN`, `SETLL`, `SETGT`, `WRITE`, `UPDATE`, `DELETE`, `OPEN`, `CLOSE`. A key is one field or
    literal, or a list `(A : B)` of fields. `(N)` is taken on the operations that read; no record is locked here, so it changes
    nothing. `%EOF`, `%FOUND` and, behind `SETLL`, `%EQUAL` say what happened, with or without the name of a file.
  - Refused by name: the extender `(E)` on anything but the operations of a disk file, `%KDS`, a literal or an expression inside a key list, a data structure as the target of
    a read, `UPDATE` with `%FIELDS`, a file that the program describes, a printer file by `DCL-F`, `RENAME`, `PREFIX`, `INFDS`,
    `EXTFILE`.
  - **`READPE` (since dev61)**, and `REDPE` in RPG III: the record before is read if its key is the search argument of factor 1 (one field, a part of the key, or a list). If the key
    is another, or the file stands at its beginning, the end is told (`%EOF`, or the indicator of 58 and 59, in ILE RPG 75 and 76), no record is read, and the place in the file stays.
    `READPE(N)` takes no lock. For a host that answers MIFILEIO itself: the operations `READPE` and `READPEN`, with the key in parameter 4 as `READE` has it; result 0 or 1.
    Source: IBM i 7.2, ILE RPG Reference, READPE; not checked against IBM's compiler.
  - **`READE` and `READPE` with no search argument (since dev66).** Code: Claude (Fable 5.2), 30 December 2026. In fixed form factor 1 is blank; in both forms `*KEY` may stand there (free form needs it).
    The record is read if its whole key is equal to that of the current record: the record that was read last, or the one a `SETLL` stands before. No current record (a file just opened, the end of the file): no record, `%EOF`.
    `READPE *KEY` behind `SETGT` finds nothing, as IBM's book warns. When the record has another key the place in the file stays.
    For a host that answers MIFILEIO itself: the new operations are `READEK`, `READPEK`, and with no lock `READEKN`, `READPEKN`; parameter 4 (the key) is not read. A host that does not know them must learn them before a program with `*KEY` runs on it.
    Source: IBM i 7.3, ILE RPG Reference, READE ("*KEY or (in traditional syntax only) no value") and READPE. What "current record" is behind SETLL, and with no record at all, the book does not say in so many words; the reading above is mine.
    RPG III takes the blank factor 1 by the same code; I have no test of it there. `tests/test_readpe.rex`, 18 checks.
  - **The extender `(E)` on the operations of a disk file, `%ERROR` and `%STATUS` (since dev66).** Code: Claude (Fable 5.2). `READ READE READP READPE CHAIN SETLL SETGT WRITE UPDATE DELETE OPEN CLOSE`, in free and in fixed form, also together with N (`CHAIN(EN)`).
    The operation sets `%ERROR` off and `%STATUS` to 0; an error of the data management sets `%ERROR` on and `%STATUS` to RPG's file status, and the program goes on with the next statement, with no record read.
    The statuses that can come here: 1021 a key that is in the file already, 1211 the file is not open, 1221 update or delete with no record read before, 1216 the file does not open, 1218 the record is held by another job (only on a host with more jobs), 1299 anything else.
    An operation without `(E)` leaves `%ERROR` as it was. `(E)` on any other operation, and on an operation of a display file, is refused by name. Not in RPG III, which has the error indicator.
    Source: IBM i 7.3, ILE RPG Reference, %ERROR and the file status codes; not checked against IBM's compiler. `tests/test_rpg_error.rex`, 13 checks; since dev68 they have `SETLL(E)`, `SETGT(E)` and `CLOSE(E)`, and `tests/test_rpg4.rex` has the refusal on a display file. Not tested here: 1216 and 1218, which this machine alone cannot make.
  Since dev42 ILE RPG is stricter where IBM's compiler is (asked for by the Cornerman chat, REQ-00016107 and REQ-00016113): a
  pass here said too much. The names that RPG III cut to five letters are refused in ILE RPG, each with its new name: `UPDAT
  DELET SETOF RETRN EXCPT REDPE UNLCK CHEKR BITOF DEFN LOKUP OCUR COMIT SELEC`. `UPDATE` and `WRITE` with the name of a file,
  for a file described outside of the program, are refused, and the refusal names the record format (IBM, ILE RPG Reference:
  a record format name is required). `DELETE` takes the file or the format, and with a key it needs no indicator. RPG III is as
  it was. The list of old names is from the two languages' lists of operations; it was not run against IBM's compiler.
  Since dev42, found by the Cornerman chat's replay on dev41: an operation on a file takes nothing in the result field, and what
  stands there is refused. In dev41 an indicator in the wrong columns, inside the result field, was passed over; the program was
  made, the end of the file was never signalled, and its loop did not end. `READ` and `CHAIN` into a data structure are refused
  by name.
  Since dev41, found by Tom Dyer's test with Haiku in Cornerman: a refusal of an ILE RPG source names the columns of ILE RPG
  (indicators in 71 to 76, the length in 64 to 68, the file designation in 18). Before, the calculations had the columns of
  RPG III in their refusals, and a refusal of `READ` sent the writer to 58 and 59. `READ`, `READE`, `READP` and `CHAIN` on a disk
  file need no indicator in ILE RPG; `%EOF` and `%FOUND` say what happened, for the last operation, or with the name of a file
  for that file. RPG III needs the indicators as before.
  Since dev41 (asked for by the Cornerman chat, REQ-00016045) the name of the program itself can stand in place of `*N`, with or
  without `EXTPGM('NAME')`, and the fixed form has the same: `D NAME PI` or `D PI` with the parameters on the lines behind it.
  Another name is refused, and the refusal says which name is right.
  Refused by name: a literal
  that goes on in the next line, and a name of more than 14 characters. A refusal names the line of the source.
- **Characters of varying length**, since dev26 (`VARYING`, `VARCHAR(n)`), for a field that stands alone: the field knows how many
  characters it holds. `+` adds no blanks between; `%LEN` is the number held; too many characters are cut; a comparison takes blanks
  behind the shorter one; `%SIZE` counts the 2 bytes of the length. Where: in the expressions of `EVAL` `IF` `ELSEIF` `DOW` `DOU` `WHEN`
  `FOR`, in `DSPLY` of the free form, and in `CLEAR`. In every other operation, as a subfield, as an array and as a parameter it is refused by name.
- **Qualified data structures**, since dev26 (`QUALIFIED`): a subfield is `STRUCTURE.SUBFIELD`, in expressions and in `CLEAR`, and its short
  name stays free for another field. Not with `OCCURS`.
- **Patterns and structures in structures**, since dev39.
  - `TEMPLATE` on a data structure makes it a pattern: its subfields are no fields of the program.
  - `LIKEDS(name)` on a data structure lays it out like another structure, a pattern or not: the same subfields at the same places,
    under its own name, as `HOME.CITY`. Such a structure is qualified and takes no subfields of its own. `INZ(*LIKEDS)` takes the
    first values of the other structure.
  - `LIKEDS(name)` on a subfield of a qualified structure makes the subfield a structure itself: `ORD.SHIP.CITY`. The subfield
    is also a field of its own, of the whole length, so one structure can be moved into another: `HOME = ORD.SHIP`.
  - `DIM(n)` on a subfield: an array inside a structure, its elements one behind the other, as `HOME.TAGS(2)`. Without `INZ` on
    the structure its elements begin as blanks, as every subfield does; with it, numbers begin as zeros.
  - In fixed form and in free form. `OVERLAY` in the pattern holds in every copy.
  - Refused by name: an array of data structures (`DIM` on a structure, or `DIM` with `LIKEDS` on a subfield), `LIKEDS` for a
    parameter, `LIKE` and `CTDATA` for a subfield, `DIM` on a subfield together with `OVERLAY`, places or `INZ`.
  - A limit: the pattern has storage of its own here, and a program that uses the pattern's own subfields (`ADDR_T.CITY`) is not
    refused, as the compiler of IBM refuses it.
  - Against the lines of a real IBM i (OpenRPG): three more programs are the same, 85 of 236; 0 differ.
- **Since dev26** also: `INZ(*ON)` and `INZ(*OFF)` for an indicator.
- **Display files**, since dev32, for RPG III and RPG IV (asked for by the screen designer, REQ-00015807). A program can use a screen;
  the screen itself is not in this package.
  - The file: `WORKSTN` in the file specification, combined (`C`), full procedural (`F`), externally described (`E`). Its DDS stands
    in the source behind `/* CRTDSPF: NAME */`, as the DDS of a physical file stands behind `/* CRTPF: NAME */`.
  - The DDS (`DdsDisplay` in `src/IbmDds.cls`): record formats, named fields with type `A`, `S` or `Y`, length, decimal positions and
    usage `I`, `O`, `B` or `H`, and the command keys `CAnn(ii)` and `CFnn(ii)` of the file and of a format; since dev43 also `CAnn` and `CFnn` without a
    response indicator, as IBM's DDS has them: the key is valid, control comes back, and no indicator says which key it was. Constants and every
    keyword that only changes how the screen looks are read past. The line and the position of a field are kept and given on.
    Refused by name: a key with a condition. Subfiles: see below.
  - The operations: `EXFMT format`, `WRITE format`, `READ format`, in fixed form and in free form. The output fields (`O`, `B`, `H`)
    and the 99 indicators go out; the input fields (`I`, `B`) and the indicators of the command keys come back. A `CA` key brings
    no data; a `CF` key and Enter do. When the workstation is gone it is status 1255.
  - In the Machine Interface the program calls `MIFILEIO` with `EXFMT`, `DSPWRITE` or `DSPREAD`, the record with the 99 indicators
    behind it, and the name of the format. This interface is the model's own, as for database files.
  - The workstation is an object that the host gives to the job: `machine~environment~workstation = object`, with one method
    `exchange(file, format, operation, out)`. `out` is a directory, field name to text and `IN01` to `IN99` to 1 for the indicators
    that are on. It answers a directory: field name to text, `AID` (`ENTER`, `F1` to `F24`), and `END` to 1 when it is gone.
  - Without a workstation the screen is text: what a format shows is a line of the output,
    `SCREEN CUSTSCR ORDER IN40 NAME=[Smith] QTY=[2]`, and an answer is a line of the input: `ENTER; NAME=Jones; QTY=5`, a key alone
    such as `F3`, or `*END`. The lines of the input are part of the state of the machine, so such a run can be frozen and gone back in.
  - Not grounded in IBM's text, and so refused by name and not guessed: letters in a numeric field from the workstation. A numeric
    input field that the answer leaves out is zero; a field for both ways that it leaves out keeps what was shown.
  - No line of a real IBM i tests any of this: the comparison programs have no display files, and no CRTDSPF has read this DDS.
- **Subfiles**, since dev35, for RPG III and RPG IV, by the contract with the screen designer (REQ-00015875): the records of a
  subfile are kept by the job, so the tape takes them back; the pages that are shown are the workstation's.
  - The DDS: `SFL` on the subfile record, `SFLCTL(record)`, `SFLSIZ(n)` and `SFLPAG(n)` on its control format, and `SFLCLR`,
    `SFLINZ`, `SFLDSP`, `SFLDSPCTL`, `SFLEND`, `SFLNXTCHG` with their conditions in columns 8 to 16. The keys `PAGEUP(ii)`,
    `PAGEDOWN(ii)`, `ROLLUP(ii)`, `ROLLDOWN(ii)`; `ROLLUP` is `PAGEDOWN`. Refused by name: `SFLDROP`, `SFLFOLD`, `SFLLIN`,
    `SFLMSG`, `SFLROLVAL`, `SFLSCROLL` and their sisters, a size that is a field, a condition over more than one line.
  - The file: `SFILE(record:field)` in RPG IV; in RPG III the continuation line with `K` in column 53, `SFILE` in 54 to 59, the
    subfile record in 60 to 67 and the field in 47 to 52. The field holds the relative record number.
  - The operations on the subfile record: `WRITE`, `CHAIN` with the number in factor 1, `UPDATE` (`UPDAT`) of the record read
    last, `READC` for the next record that was typed into, lowest number first. In free form also `%EOF` and `%FOUND`; these two
    are modelled for subfile records only. `READC` puts the number of the record into the field of `SFILE`.
  - Status, from IBM's ILE RPG Reference: a number that is there already is 01021, an error (the indicator in 73 and 74, or the
    run ends with the message). A full subfile is 00013 and no error: the indicator in 75 and 76 and `%EOF` say it. A subfile
    whose `SFLSIZ` is its `SFLPAG` is full behind its size; another one grows, up to 9999.
  - `SFLCLR` and `SFLINZ` are done when the control format is written and their condition holds, before the workstation is asked.
    `SFLNXTCHG`: a record written or updated while its condition holds is a changed record for `READC`.
  - `exchange` for a control format gets, beside what it got before, `out["SUBFILE"]`: a directory, relative record number to a
    directory of that record, field name to text and `IN01` to `IN99` to 1 for the indicators that were on when it was written.
    Its answer can hold `CHANGED`: a directory, number to a directory of the input fields that were typed, and the `AID` can be
    `PAGEUP` or `PAGEDOWN`. A key of the kind `CA` brings no data, and so no changed records.
  - In the Machine Interface: `MIFILEIO` with `SFLWRITE`, `SFLCHAIN`, `SFLUPDATE`, `SFLREADC`; the number stands behind the name
    of the format, in 4 bytes binary. The records are state of the job under the names `SFL file/record` and `SFL file/record n`.
  - Without a workstation: each record is a line behind the line of the control format, `  SFL 2 ITEM=[Item 2] QTY=[0]`, and an
    answer names a typed field with its record: `ENTER; 2:QTY=5; 4:QTY=1`.
  - Not known from IBM's text, and so refused in words: a relative record number below 1 or above 9999, and `UPDATE` with no
    record read before is given status 1221 as for a disk file. `SFLDSP` with no records is the workstation's to refuse.
  - No line of a real IBM i tests any of this. The other half is tested by the screen designer, against the same contract.
- **CALL 'GDDM'**, since dev36, by the contract with the screen designer (REQ-00015947). A program can
  draw; the pictures are not in this package. It is tested in RPG IV; RPG III goes through the same translator and is not tested.
  - The program, as IBM's GDDM Reference for the AS/400 (SC41-3718) has it: `CALL 'GDDM'` with `PARM`s. The first is a character
    field of 8 with the name of the routine, such as `GSLINE`; the others are the parameters of that routine. An integer is 4 bytes
    binary, a subfield of a data structure with `B` and 0 decimal positions. A number is a packed or zoned field of 1 to 15 digits
    and 0 to 9 decimal positions. Characters are a character field. An array is passed whole.
  - `GDDM` is a program of the system here, as `MIFILEIO` is. A called program gets addresses only, so the translator adds one
    parameter at the end, 256 characters: `GDDM1`, and a word for each parameter before it: `C8`, `B4`, `P7.2`, `Z5.0`, with `*10`
    behind it for an array of 10. This is the model's own; a Machine Interface program written by hand passes it too.
  - The host gives the job its graphics: `machine~environment~graphics = object`. `signature(name)` gives a word for each
    parameter: `I`, `F`, `C`, `IA`, `FA`, `CA` for arrays, and `O` behind it for output. `call(name, values)` gets the name without
    its blanks and an array: numbers as digits with point and minus sign, characters with their blanks, an array as an array. It
    gives the array back; what the signature marks as output is put into the fields of the program.
  - The kinds are checked before the call, and refused by name: an integer that is not 4 bytes binary, a number that is not packed
    or zoned, one field where an array is wanted, too few or too many parameters, a routine that the graphics do not have.
  - A routine that waits for a key raises SYNTAX 93.900 with `WAITING`, as `exchange` of a workstation does. The step is refused
    and nothing has changed; `machine~back` and a new step make the same call again. A refusal of the host with `GDDM NAME: why`
    in its text is a refusal of the step in those words.
  - Without graphics the call is refused by name. There is no text form of a picture.
  - Checked on the real thing: `tests/witness/gddm_designer.rex` runs `FSINIT GSCOL GSMOVE GSLINE ASREAD FSTERM` from RPG on the
    screen designer's `Gddm400` and a 5292 of the Terminal Machine. The picture is the same, pel for pel, as direct calls of the
    routines give, and the key comes back to the program. No real AS/400 has run it.
- **String functions**, since dev31. The lengths are found while the program runs, so they take characters of varying length.
  - `%REPLACE(new : source : place : length)`: with a length, that many places are replaced, 0 puts the new characters in between;
    without a length, as many places as the new characters have, and no more than there are. The place can be the one behind the end.
  - `%SCANRPL(look for : put there : source : place : length)`: every one inside of the part is replaced; what is found does not overlap.
  - `%SCANR(look for : source : place : length)` gives the last place; `%SCAN` takes a place and a length too now.
  - `%CONCAT(between : value : value ...)`, and `%XFOOT(array)` for the sum of an array of numbers.
  - Status 100: a place before the first or behind the last character, a part that goes past the end, and nothing to look for.
  - The result of `%SCANRPL` has room for the longest that can come out, up to 1,024 characters; longer is the error `ASM0002`,
    which is this translator's own and not IBM's.
- **Corrected in dev31**, in the assembler of the Machine Interface: a character literal that holds the two characters `->` was read
  as a pointer and a name, and the program was refused. A literal is a literal now. `%SCANRPL` with `'<->'` showed it.
- **Dates**, since dev30: the type `D` (`DATE` in free form) for a field that stands alone, in the form of `*ISO`, yyyy-mm-dd, which
  is also how the 10 bytes lie in storage. The first value is 0001-01-01, or `INZ(D'2024-03-15')`.
  - Literals `D'2024-01-31'`. A date and a duration: `date + %DAYS(n)`, `date - %MONTHS(n)`, `date + %YEARS(n)`. A month more ends on
    the same day, or on the last day of the month when that month is shorter: 2024-01-31 and one month is 2024-02-29.
  - `%DIFF(date : date : *DAYS | *MONTHS | *YEARS)`, `%SUBDT(date : *YEARS | *MONTHS | *DAYS)`, `%CHAR(date)`, `%DATE(characters)`
    and `%DATE(characters : *ISO)`, comparisons of two dates, `CLEAR`, `DSPLY` in free form.
  - Characters that are no date are status 112 when the program runs, also for a literal, as on the IBM i. A result outside of the
    years 1 to 9999 is status 113.
  - In the Machine Interface the days are counted through the centuries with whole-number arithmetic, in routines that stand once at
    the end of the program; the calendar is the Gregorian one for every year, as IBM's is.
  - `%DIFF` in months counts a month when its day is reached: from 2023-12-31 to 2024-03-15 is 2 months. This is my reading of IBM's
    text; the lines of the IBM i that are here have `%DIFF` in days only, in programs that also need times.
  - Refused by name: times and timestamps, every form but `*ISO` (`DATFMT`, `%DATE(x : *USA)`, `%CHAR(date : *EUR)`), the date of the
    system (`%DATE()`, `INZ(*SYS)`), `%DATE` of a number, dates as subfields, arrays, parameters or what a procedure returns, and
    dates in the operations of the fixed form (`MOVE`, `ADDDUR`, `SUBDUR`, `EXTRCT`, `TEST`).
- **Built-in functions**, since dev29:
  - `%DIV` and `%REM`: the quotient of two whole numbers without its decimal places, and what is left; the sign of what is left is
    the sign of the first number. A division by zero is status 102.
  - `%INT` cuts the decimal places, `%INTH` half adjusts. `%DEC(number : digits : decimal positions)` cuts, `%DECH` half adjusts; more
    whole digits than asked for is status 103. `%DECPOS` gives the decimal positions.
  - `%MAX` and `%MIN` of two or more numbers, or of two or more character values; characters compare in EBCDIC, with blanks behind
    the shorter one, so `b` is smaller than `B`.
  - `%CHECK(list : base)` gives the first place of the base whose character is not in the list, `%CHECKR` the last, 0 when there is none.
  - Refused by name: these functions of characters where IBM converts them to a number (`%INT('12')`, `%DEC` of characters or of a
    date), `%CHECK` and `%CHECKR` with a place to begin at, and every built-in function that is not in this list.
- **`MONITOR`**, since dev28, in free form and in fixed form: `MONITOR`, one or more `ON-ERROR`, `ENDMON`, and `%STATUS`.
  - `ON-ERROR` takes status codes as numbers (`ON-ERROR 102 : 103`), `*PROGRAM` (100 to 999), `*FILE` (1000 to 9999), `*ALL`, or
    nothing, which is every error. The first that fits runs. When none fits, the error goes on to the group outside.
  - The status: 100 a place or length outside of a string, 102 a division by zero, 103 a number too large for its field, 121 an
    array index outside of the array, 907 decimal data, the file errors with their own numbers, 202 an error of a called program,
    and 9999 for any other exception of the machine. In the Machine Interface a group is an exception monitor that is switched on
    at `MONITOR` and off behind the group; `RETEXCPD` says which exception it took.
  - An error in a procedure that no group there takes goes back to the caller, call by call, and the storage of each call is put
    back on the way; the group of the caller takes it. The same holds for `*PSSR` in a program with procedures.
  - `LEAVE`, `ITER` and `RETURN` can go out of a group. Refused by name: `GOTO` inside a group, `MONITOR` inside a subroutine,
    the extender `(E)` on an operation that is no operation of a disk file (for those see dev66 below).
  - A literal that is too large for the field of an `EVAL` is status 103 when the program runs, as on the IBM i; up to dev27 the
    translator refused such a program.
- **Corrected in dev28**: `%SUBST` of characters of varying length went by the longest the field can be, in dev26 and dev27. It
  goes by what the field holds now. A start behind the end is status 100, also with a length of 0. The lines of the IBM i showed it.
- **Procedures**, since dev27, in free form: `DCL-PROC NAME` to `END-PROC`, with `DCL-PI` for what the procedure returns and for its
  parameters, and `RETURN` with a value. A call stands in an expression, alone (`name(a : b);`) or behind `CALLP`. A prototype
  (`DCL-PR`) of a procedure of the same source says nothing new and is passed over. `EXPORT` changes nothing in a program of one source.
  - Parameters: `VALUE` and `CONST` take any expression, as an assignment does (a number too large is status 103). Without either,
    a parameter is by reference: the call gives a field of the same type and length. The field is copied in and copied back; that is
    the same as IBM's unless the procedure also uses that field by its own name, and such a call is refused by name.
  - The fields and constants of a procedure are its own: they come before the same names outside, and a field has its first value at
    every call. `STATIC` keeps the value. A procedure sees the fields outside of it.
  - A procedure can call itself, directly or through others. In the Machine Interface every call puts the storage of the call before
    aside (parameters, fields, work fields, the place to go back to) and takes it back at the end. A procedure that calls itself has
    room for up to 200 calls inside each other, fewer when one call needs much storage (the first values of a program's automatic storage have 1 MB here); one call
    more is the error `ASM0001`, which is this translator's own and not IBM's.
  - Returned: numbers, characters, characters of varying length, an indicator. A procedure that returns a value ends with `RETURN`
    as its last statement; one that could end without it is refused.
  - Refused by name: `OPTIONS` (`*NOPASS`, `*OMIT` and the others), `LIKEDS`, data structures, arrays and subroutines in a procedure,
    a prototype of something outside of the source (`EXTPGM`, `EXTPROC`), procedures in fixed form (`P` specifications).
- **Against a real IBM i**, since dev25: `tests/witness/openrpg.rex FOLDER [PATTERN]` runs the test programs of the OpenRPG project
  (github.com/danlong005/OpenRPG, MIT licence, Daniel Long) and compares what `DSPLY` shows with the lines that IBM's own compiler and
  system showed on PUB400, which that project recorded in `ibmi-execution-baseline.json`. Nothing of that project is in this package;
  the folder is read where it lies. The result is in the table of the qualification.
- **Since dev85**: `/DEFINE`, `/UNDEFINE`, `/IF`, `/ELSEIF`, `/ELSE`, `/ENDIF` and `/EOF`, with the conditions `DEFINED(name)` and
  `NOT DEFINED(name)`; any other condition, and the names that IBM's compiler defines itself, are refused. `INZ` for a stand-alone
  array of the main part. `EVALR` into characters of fixed length.
- **Since dev86**: `%SUBST(field : start : length) = value` on fields and elements (blanks behind a short value, a long one cut off);
  `RESET` of a field, array or data structure of the main part, not in a program with `*INZSR`; `INZ(*ON)` and `INZ(*OFF)` for an
  indicator subfield.
- **Since dev87**: data format `A` on an input field; `EXCEPT` in free form; a zone test with `&` also takes the zone of A to I,
  one with `-` that of J to R (a blank there is refused); a `READ` in the calculations turns no other record identifying
  indicator off.  The OpenRPG witness creates, empty, the physical files that a program describes, as OpenRPG's own setup does on IBM i.
- **Since dev88**: `/COPY` and `/INCLUDE` in ILE RPG.  A copy member stands in the source file behind a line
  `/* RPGCOPY: name */`, with the name as `/COPY` writes it (that line is this machine's own way: it has no source files).
  Members may copy members; `/EOF` ends a member; a fully free member may stand inside a column-limited source.
- **Since dev89**: `%LEFT`, `%RIGHT`, `%XLATE`, a start for `%CHECK` and `%CHECKR`, and `%DEC` of a number with no
  digits given (it keeps its own).
- **Since dev90**: arrays of data structures (`QUALIFIED DIM(n)`, used as `DS(I).SUB`, and `%ELEM`), and subfields
  of varying length. In both cases the structure is not one piece here, so using it whole is refused by name.
- **Since dev91**: `TIME` of RPG III and fixed-form ILE RPG (6, 12 or 14 digits). The machine has no clock of its own: the
  host gives `machine~environment~clock`, an object whose `now` returns `YYYYMMDDhhmmss`. Without one, `TIME` is refused.
- **Since dev92** (`src/IbmRpgRun.cls` and the runtime program `MIRPGRT`; checks: `tests/test_rpg_dev92.rex`, cases in `tests/rpg_dev92.txt`).
  Where this list and an older paragraph of this file differ, this list holds.
  - Types: integers of 3, 5, 10 and 20 digits with and without sign, floating point of 4 and 8 bytes, times and timestamps with every `DATFMT`
    and `TIMFMT`, pointers with `BASED`, `%ADDR`, `%ALLOC`, `%REALLOC` and `DEALLOC` (a heap of 32,752 bytes).
  - Data structures with their real layout: arrays in arrays, `LIKEDS` with `DIM`, structures inside of structures, `SAMEPOS`, `ALIGN`, `EXTNAME`,
    `LIKEREC`, `EXTFLD`, `PREFIX`, `PSDS`, `DTAARA`, `EVAL-CORR`. `DCL-ENUM`. `DIM(*VAR : n)` and `DIM(*AUTO : n)`.
  - Operations: `FOR-EACH`, `SELECT` with an operand and `WHEN-IS`, `WHEN-IN`, `IN` with `%LIST` and `%RANGE`, `**`, `ON-EXIT`, `ON-EXCP`, `SND-MSG`,
    `SORTA` down, of a part and by several fields, `XML-INTO`, `DSPLY` with an answer, `TEST`, `ADDDUR`, `SUBDUR`, `EXTRCT`, `IN`, `OUT`, `UNLOCK`.
  - Procedures in fixed form (`P`, `PR`, `PI`), subroutines and `*PSSR` in procedures, `OPTIONS` with `*NOPASS *OMIT *TRIM *RIGHTADJ *VARSIZE *STRING`,
    structures and arrays as parameters, `OVERLOAD`, `MAIN`.
  - Files: `INFDS`, `INDDS`, `EXTFILE`, `EXTDESC`, `BLOCK`, `FORMLEN`, `FORMOFL`. An `INFDS` can name `*FILE` 1-8, open 9, end 10, `*STATUS`, `*OPCODE`,
    the key of a display file (369) and the relative record number of a disk file (397-400); a subfield at another place is refused.
  - **An error that leaves a procedure is status 202 for its caller**, as on IBM i. Before dev92 the caller saw the status of the error itself.
  - Data areas of RPG are kept in the state of this machine; with the line `HOSTCMD`, `CRTDTAARA` and `DLTDTAARA` of CL go to the host as before.
- **Since dev93** (checks: `tests/test_rpg_dev93.rex`; a second model of the precision: `tests/witness/precision.py`)
  - Packed and zoned numbers of up to 63 digits, and **intermediate results of expressions with 63 digits**, as in IBM's table; before dev93 they had 30,
    so a chain of divisions and products of long numbers could end in other digits. `EVAL(R)` and `EXPROPTS(*RESDECPOS)` keep the decimal positions of the result.
    An intermediate result with more than 63 digits is status 103; before dev93 its first digits were lost in silence.
  - What `%CHAR`, `%EDITC`, `%EDITW`, `%LEN` and `%DECPOS` show of an expression follows `DECPREC` (30 when it is not given, 31 with a field of 31 digits).
    With a field of more than 31 digits in the expression, `DECPREC(63)` is needed: what IBM shows without it is not known here, and is refused.
  - For the machine: `DCL WIDE;` is this machine's own statement. A program with it has decimals of up to 63 digits; without it 31, as IBM's manual says.
  - Pointers to procedures: `POINTER(*PROC)`, `PROCPTR`, `%PADDR`, `EXTPROC(pointer)`, `CALLB`, for the procedures of the source. A pointer to nothing, or to
    a procedure with other parameters, is status 222.
  - `ALIGN(*FULL)`; an array of structures as a parameter of the program; `DEFINE *DTAARA` in fixed form, which ended in an internal error in dev92.
  - **An error of a file goes to `*PSSR` with `INFSR(*PSSR)` only**, in RPG III and ILE RPG, as IBM says; before dev93 it went there always. `INFSR` with a
    subroutine is there too, in RPG III as the continuation line `KINFSR`. `%STATUS` in `*PSSR` now has the number of the error of the program too.
- **Since dev94** (checks: `tests/test_rpg_dev94.rex`)
  - Records through a data structure in the result field: `READ`, `READP`, `READE`, `READPE`, `CHAIN`, `WRITE`, `UPDATE` of a disk file, and `EXFMT`, `WRITE`,
    `READ` of a display file. The structure comes from `LIKEREC` or `EXTNAME` of that format; for a display file `LIKEREC` gives the `*INPUT` fields when nothing
    is said, and `EXFMT` needs `*ALL`. `UPDATE format %FIELDS(a : b)` changes those fields alone.
  - Files: `QUALIFIED`, `TEMPLATE`, `LIKEFILE`, and files in procedures: open for one call, or with `STATIC` until the program ends.
    `EXTFILE('NAME')` is followed; dev92 and dev93 took it and ignored it.
  - **Integers in expressions**, as IBM states it: `+`, `-` and `*` of whole numbers give an integer when one side is an integer, otherwise an unsigned
    one, and whole literals are unsigned. Such a value has 8 bytes, and what does not fit is status 103. So `u - 10` is an error when the unsigned `u` is 3.
    Before dev94 it was -7. `INTPREC(10 | 20)` says with how many digits such a value is used. What `%LEN`, `%SCAN`, `%SIZE`, `%ELEM`, `%DIV` and
    `%REM` give is calculated as a packed number, as before.
    A value of more than 10 digits that is shown without `INTPREC(20)` is status 103 here; IBM's pages that are at hand do not say what happens then.
  - `DECEDIT('.' | ',' | '0.' | '0,')` for `%EDITC` and `O` lines; `%EDITW` with a currency sign that floats; data areas with `TYPE(*DEC)`. A field with other
    digits, or characters against a number, is status 411.
- **Since dev95** (checks: `tests/test_rpg_dev95.rex`)
  - DDS of a physical file: `ALWNULL`, `VARLEN`, and the types `L`, `T` and `Z` (date, time, timestamp) in the form `*ISO`. A null-capable field keeps one byte
    behind the record, so the file is that much longer than its fields. A key field with `ALWNULL` or `VARLEN` is refused, and such fields in COBOL and RPG III too
    (RPG III takes `ALWNULL`).
  - Null values in ILE RPG: `ALWNULL(*NO | *INPUTONLY | *USRCTL)`, `%NULLIND`, `NULLIND` with and without a name, `LIKEREC` and `EXTNAME` with `*NULL`,
    `EVAL-CORR`. Without `ALWNULL`, reading a record with a null value is status 1299. `CLEAR` and `RESET` leave the indicator as it is: IBM's pages that are at
    hand do not say so, and a published test on IBM i does (rpgpgm.com, July 2016).
  - `XML-SAX` with `%HANDLER` and `%XML`, the extender `(E)`, and the code of the parser in the PSDS. White space between elements is an event `*XML_CHARS`, as in
    the example of IBM's Programmer's Guide; a sentence in the Reference says that it is ignored. The numbers behind the names `*XML_...` are this machine's own.
  - `EVAL-CORR`, `XML-INTO`, `XML-SAX` and `SND-MSG` in fixed form. A `BASED` field of more than 32,767 characters can be used with `%SUBST`.
- **Since dev96** (checks: `tests/test_rpg_dev96.rex`; dev95 was not released on its own, and its changes are in dev96)
  - `XML-INTO %HANDLER(procedure : area) %XML(document : 'path=...')`: the procedure gets as many elements at a time as its array has. The whole document
    is read before the first call, so a document that is damaged behind some good elements gives an error and no call; on IBM i the calls before it happen.
  - UCS-2: `UCS2(n)`, `VARUCS2(n)`, type `C` in fixed form, `U'0061'`, `%UCS2`, `%CHAR`, DDS type `G` with `CCSID(13488)` or `CCSID(1200)`. In an expression the
    characters are those of CCSID 37: a character that is not in it is refused there, and can still be moved as it is in records, structures and by reference.
    `=` and `<>` work; `<` and `>` beside a UCS-2 value are refused, because the order in Unicode is another one. Arrays of UCS-2 are refused.
- **Since dev97** (checks: `tests/test_rpg_dev97.rex`)
  - Arrays that a file fills before the program begins and that go into one at its end: `FROMFILE`, `TOFILE`, `PERRCD`, `EXTFMT(S | P | B)`, `T` as the
    designation of the file, and the From and To names of the `E` line of RPG III. An array with `ASCEND` or `DESCEND` that is out of sequence is status 120.
  - **`ALT(array)`** loads two arrays in turns. dev92 to dev96 took the keyword and ignored it; dev91 and older refused it. Data behind `**` that goes against `ASCEND` or `DESCEND`
    is an error when the program is made; before, it was taken.
  - `CLEAR` and `RESET` of a record format, with `*ALL` and `*NOKEY`. Without `*ALL`, a format that the program never writes or updates stays as it is, as IBM says.
  - Keywords of a definition or of a file on lines of their own, in fixed form.
  - `CLOSE *ALL`; `UNLOCK` of a file; `RESET` in a program with `*INZSR` (the value behind `*INZSR`); `OFLIND(name)` and `OFLIND(*IN90)`; `WRITE` of a printer
    file with a data structure (one line, then a space); `%SPLIT` into an array with `DIM(*AUTO)`.
  - With `RTNPARM`, `%PARMS` and `%PARMNUM` are one higher, as IBM says.
  - `memcpy`, `memmove`, `memset`, `sleep` and `usleep` by `EXTPROC` are here without a host. This machine does not wait.
- **Since dev98** (checks: `tests/test_rpg_dev98.rex`)
  - **Printer files that DDS describes.** In a source file the DDS stands behind `/* CRTPRTF: NAME */`. Read: fields, constants and `DFT`, `DATE`, `TIME`, `PAGNBR`; line and position, `+n`;
    `SPACEA SPACEB SKIPA SKIPB` of the record and of a field; `EDTCDE` (with `*` and `$`), `EDTWRD`, `DLTEDT`; `REF`, `REFFLD`; option indicators of fields, of spacing
    and of `PAGNBR` (the page starts again at 1). Fonts, colors and `TEXT` are read past. In the program: `WRITE` of a record format with and without a data structure,
    `EXCEPT` and `EXCPT` with a field list or `*ALL`, `OFLIND`, `LIKEREC`, `EXTNAME`, `CLEAR`, `QUALIFIED`, and in RPG III `E` in column 19. `*INOA` to `*INOV` are refused, as IBM says.
  - A record without any spacing prints on the line where the printer stands. A line leaves this machine when the paper moves, so two such records share a line. This is how
    paper behaves; IBM's page does not spell it out.
  - A number without editing prints as its digits with leading zeros and no point; a negative one has its sign in the last digit. IBM's page on printer files does not show an
    example; a textbook of MC Press and another maker's documentation do.
  - **`REF` and `REFFLD` in database, display and printer files**, with `+n` and `-n` for the length. Editing comes along unless length, type or decimal positions are given; `ALWNULL` does not.
  - **Edit words** in output specifications, and `'*'` or the currency symbol with an edit code.
  - **Repaired: `%EDITC(n : 'X')`** of a negative number lost its sign in dev92 to dev97 (older versions refused the code `X`); it is in the zone of the last digit now (`-12.34` is `0123M`).
    **Repaired: `*ASTFILL`** with an edit code that prints no zero balance left a zero blank in dev92 to dev97; now the whole field is asterisks, as IBM says.
    **Repaired: `a = %SPLIT(b)`** with blanks around the `=` was refused; without them it was taken.
  - `INZ(*LIST : ...)`, `INZ(enumeration)` and `DIM(*INZ)` for arrays (IBM's enhancement of fall 2026). `INZ` for arrays of varying length and of dates. `RESET` of a date.
  - `FOR-EACH` in `%SUBARR`. `MOVEA` with numbers. `MAIN` with parameters that have `OPTIONS(*NOPASS)`.
  - `%CHAR` of `%SQRT` of a decimal number is refused now: it was shown as a float, and IBM makes it packed without saying how many positions.
- **Since dev99** (checks: `tests/test_rpg_dev99.rex`, `tests/test_dtaq.rex`)
  - **Logical files.** In a source file the DDS stands behind `/* CRTLF: NAME */`, after the one of its physical file. Modelled: one record format over one physical file (`PFILE`), other keys, `DESCEND`,
    `UNIQUE`, a list of fields in another order or fewer of them, `RENAME`, select and omit (`S`, `O`, further conditions with a blank in column 17, `COMP` or `CMP`, `RANGE`, `VALUES`, `ALL`), and `DYNSLT`.
    The records are those of the physical file, so a change through one file is seen through the other. `UNIQUE` of any file over the records has a say in every write. A field that the logical
    file leaves out is blank or zero in a new record and keeps its value in an update. Joins (`JFILE`, until dev102), several formats, `CONCAT`, `SST` and other types or lengths are refused.
  - In the key `FILES` of the state of the job a logical file has two parts more than a physical one: which records it has, and where its fields stand. The first five parts are as before.
  - `INDARA` in the DDS of a display file or a printer file, with `INDDS` in the program. `INDDS` for a file without `INDARA` is refused, as IBM has it; before, `INDARA` was refused and `INDDS` taken.
  - `WINDOW` in the DDS of a display file, with numbers, `*DFT` or the name of a format. The program sees no difference; the workstation reads the DDS for the place.
  - **Prototypes of programs** (`EXTPGM`): `OPTIONS` with `*VARSIZE`, `*TRIM`, `*RIGHTADJ` and `*OMIT` (a call that passes `*OMIT` is refused), and an element of an array as a parameter.
  - **Data queues**: the programs `QSNDDTAQ`, `QRCVDTAQ` and `QCLRDTAQ`, and the commands `CRTDTAQ` and `DLTDTAQ`, with `*FIFO`, `*LIFO` and `*KEYED` (`EQ GE GT`). One job is here: a wait with an
    end answers at once what it would answer after that time, and a wait without an end is refused.
    A host comes first: when `machine~environment~programs` knows the program, or a commander ran `CRTDTAQ`, the queue is the host's.
  - `strlen` without a host; procedures of the host can return `UNS(10)`.
- **Since dev100** (checks: `tests/test_rpg_dev100.rex`)
  - **Repaired: `*HIVAL` into an integer.** An unsigned field got the highest value of a signed one (`UNS(5)`: 32767 for 65535), and with 1 or 8 bytes the program ended with an error. In dev92 to dev98;
    dev91 and older refused the type or `*HIVAL`.
  - Enumerations with a data type (`DCL-ENUM name INT(10)`), `DFT`, and `LIKE(enumeration)` of a field that stands alone. Such a field takes the constants of its enumeration, a field of the same
    kind, `*HIVAL` and `*LOVAL`; a literal or an expression is refused even with the right value, as IBM says. `CLEAR` gives it the default. `LIKE(enumeration)` for a parameter or a subfield is refused.
  - `%HIVAL`, `%LOVAL`, `%LOOKUPNE`.
  - `ASSERT-T` and `ASSERT-F` with `%MSG(text)`, the extender `(A)`, and `ASSERT(*EXCP | *WARN | *NONE)`. Inside of `MONITOR` they are refused: IBM's pages at hand do not say which status
    `ON-ERROR` sees. `ASSERT(*CALL)` is refused.
  - `OPTIONS(*CONVERT)`; `EXPROPTS(*ALWBLANKNUM)` and `EXPROPTS(*USEDECEDIT)` for `%DEC`, `%DECH`, `%INT`, `%INTH`, `%UNS` and `%UNSH` (with `%FLOAT` refused); `EXTPROC(*DCLCASE)`.
  - `ON-EXCP` sees the identifier of every `CPF` message, and takes generic ones (`CPF9800`, `CPF0000`). Before, only `CPF9898` came with its name.
- **Since dev101** (checks: `tests/test_rpg_dev101.rex`)
  - **Repaired: `INZ(%SIZE(structure))` inside of that structure**, as in every error code structure: it gave 0. In dev92 to dev100; dev91 and older refused it. `%SIZE` and `%ELEM` of a later field work too.
  - **Repaired: the pointers of a procedure.** One that the procedure declares kept its value from the call before, and the calls of a procedure that calls itself shared it. Now each call has
    its own, and it begins with `*NULL`. In dev92 to dev100; dev91 and older refused such a pointer.
  - **Modules**: a source behind `/* CRTRPGMOD: NAME */` with `NOMAIN`. Its procedures with `EXPORT` are for every program and module of the file that has a prototype. A module without `NOMAIN`
    is a program. Names are compared as IBM's binder does: in capitals, unless `EXTPROC` says something else. How it is done stands at the top of `src/IbmRpgBind.cls`. Limits: a module is there
    once for all callers, as in a service program; its procedures cannot be entered again by way of another module while one of them runs; parameters by reference are copied in and back;
    `OPDESC`, `IMPORT` and exported fields are refused; numbers of different kinds in prototype and interface are an error.
  - **User spaces**: `QUSCRTUS`, `QUSPTRUS`, `QUSRTVUS`, `QUSCHGUS`, `QUSDLTUS`, in `QTEMP` and `QGPL`, with the error code structure (`CPF9801`, `CPF9870`). A host that has the program comes first.
  - The operations of the fixed form (`MOVE MOVEL CAT SUBST XLATE SCAN CHECK ADD SUB MULT DIV Z-ADD XFOOT COMP IFxx DOWxx CABxx CASxx DO CLEAR` and so on) take fields of varying length, integers of
    1 and 8 bytes, floating point, dates and times. A field of varying length counts with the length it has, and `MOVE MOVEL CAT SUBST XLATE` do not change that length, as IBM says.
    `MOVE` and `MOVEL` with an integer of 8 bytes are refused.
  - The extender `E` of `CALL CALLB CALLP SCAN CHECK CHECKR SUBST XLATE OCCUR ADDDUR SUBDUR EXTRCT`. `system('command')`: 0, or 1 when the command failed.
  - `ENDSR` with a literal in apostrophes, a constant or a field as its return point, for the subroutine of `INFSR` too. `FOR i = 1 BY 2 TO 9`. `DO *HIVAL`. `RETURN f(x)` in the fixed form.
  - An array inside of an array as a whole: `m.row(r).col` in assignments and in `%XFOOT %MAXARR %MINARR %LOOKUP %CONCATARR %ELEM`. `%CONCATARR` of `%SUBARR`. `INZ` for arrays of every kind.
    `OCCURS` with `QUALIFIED`, and `%ELEM` and `%SIZE(name:*ALL)` of it. Constants that are dates.
  - Embedded SQL (`EXEC SQL`) is refused.
- **Since dev102** (checks: `tests/test_rpg_dev102.rex`)
  - **Joined logical files**: `JFILE` over two physical files, `JOIN`, `JFLD` (one or more), `JREF`, `JDFTVAL`, with keys of the first file, `RENAME`, select and omit. They are for reading only.
    Records of the second file that fit the same one of the first come in the order in which they were written. `JDUPSEQ`, and joins of more than two files, are refused.
  - **A whole array in an output record**. With an edit code there are two blanks between the elements; with an edit word, or without editing, there are none.
  - `OPTIONS(*OMIT)` for procedures of modules, six parameters at the most. Prototype and interface must both have it.
  - `DCL-PI name` and `D name PI` for the program itself, when a prototype with `EXTPGM` has that name; `%PARMNUM` in the program.
  - Repaired: a program status structure of 170 bytes or more stopped the program (`UNINITIALISED`) when its first error was one of the machine.
- **Since dev103** (checks: `tests/test_rpg_dev103.rex`)
  - **Changed: a called program or an API that fails is status 202**, whatever message it sends. Before, a message that was not RPG's own gave 9999. An escape message that a program sends to itself with `SND-MSG` is still 9999, as on IBM i. The message identifier is in the program status
    structure (places 40 to 46), the text (places 91 to 170) is blank with 202, and `ON-EXCP` takes every identifier but those of RPG and of the machine.
  - **Now refused: a structure that is used as a whole and has a date or a time in another format than `*ISO`.** Dates lie in a structure in the form `*ISO` here, and IBM has them in their own format. In
    dev92 to dev102 such a structure showed the wrong characters. Its subfields can be used one by one in every format, and one such structure can be assigned to another one that is like it.
    `%SIZE` of a date goes by its format (8 bytes for `*YMD`, 6 for `*JUL`); before, it was always 10.
  - Lengths, decimal positions and dimensions can be a named constant, `%SIZE`, `%LEN`, `%ELEM`, or be calculated from these with `+ - *`.
  - Arrays of varying length, and arrays inside of arrays of structures, as parameters of procedures. `LIKEDS` of a structure inside of another one.
  - `qsort(%ADDR(array) : count : size : %PADDR(procedure))` of the C library. `%STATUS(file)`. `DOW '1'`.
  - Output specifications: places relative to the field before (`+2`, `-1`). `ARR(*) = value`. `*ZEROS` into characters.
- **Since dev104, which was not released; its changes come with dev105** (checks: `tests/test_rpg_dev104.rex`)
  - **A new measure**: 493 RPG programs from eight public repositories were given to the translator, each with the copy members, modules and DDS that its repository has. They were read only;
    none of them is in this package, and none was run. Without the two libraries for JSON and web services 193 are left: dev103 translated 56 of them, dev104 translates 101 and dev105 102. Of the other
    91, 44 have embedded SQL; most of the rest need a part that is not in the repository, or a procedure of the host.
  - **Repaired, and it was silent: `SORTA order.lines(*).qty`** could sort by the whole element instead of by the subfield, when the name was longer than 14 characters and was cut right behind `(*)`
    (dev92 to dev103). A name that does not fit is refused now.
  - **Repaired, and it was silent: `sds` in small letters** in columns 23 to 25 was no program status structure, and its fields stayed as they were (dev92 to dev103).
  - Repaired: behind a structure with a subfield without a name, `RETURN`, `SELECT`, `DELETE` and others with an old name in RPG III were refused (dev92 to dev103). An array of characters with
    a first value was refused when it was large. The name of a procedure in a literal made the procedure one that calls itself.
  - **Changed: a prototype or a pattern (`TEMPLATE`) that cannot be modelled is refused where something uses it**, and no longer where it stands.
  - A fully free copy member inside of a source in columns, with lines of any length, and the other way round. `//` from column 7 on. Columns 81 to 100 are a comment. `/COPY QSYSINC/QRPGLESRC,QUSEC`
    without the member: the error code of the APIs with IBM's names.
  - `LIKEDS` of a structure, and constants, that stand farther down. Subfields that are fields of characters of a file, without a type. `OVERLAY` of an array is an array, and `SORTA` of it sorts the array
    under it. Static data structures in procedures. `RECNO` of a file that is read, updated and deleted from (`WRITE` with it is refused).
  - `%ADDR` of the fields of a procedure that never calls itself; large fields of such a procedure. Pointers compared with `<` and `>`; in two different spaces the program stops.
  - Names for `*BLANK`, `*ZERO`, `*ON`, `*ALL'..'` and `X'..'` in every expression, `INZ(*ALLX'..')`, `%DATE`, `%TIME` and `%TIMESTAMP` without brackets, date literals in the form of `DATFMT` of the
    control specification. `DSPLY` of an element, of `%ELEM(..)` and of what a procedure returns. `CALLP` in columns over more than one line. `memcmp` of the C library.
  - DDS of displays: the usage `P`, the data type `D`, `PAGEUP` and `PAGEDOWN` without an indicator, lines without the `A`.
- **Since dev105** (checks: `tests/test_rpg_dev105.rex`)
  - **Repaired, and it was silent: `SORTA %SUBARR(ds(*).key : 1 : n)`** moved the key only; the other subfields stayed in their elements (dev92 to dev103). Whole elements move now.
  - **Repaired, and it was silent: `SORTA ds(*).part`**, when `part` lies over another subfield (`OVERLAY`), changed the bytes twice and left a mixture (dev92 to dev103).
  - New forms of `SORTA`: `%SUBARR(ds : start : count) %FIELDS(a : b)`, and one array inside of an element: `SORTA teams(i).emps(*).name`. Refused: structures with a pointer.
  - **Program message queues.** Each program has one. `QMHSNDPM` sends to `*`, `*PGMBDY`, `*EXT` and the name of a program; `QMHRMVPM` removes (`*ALL *BYKEY *NEW *OLD`); `QMHRCVPM` receives
    in the format `RCVM0100` (`*ANY *FIRST *LAST *NEXT *PRV *COMP *DIAG *INFO`). `SNDPGMMSG` of CL takes `TOPGMQ(*SAME (NAME))` and `TOPGMQ(*PRV (NAME))`. The messages go when their program ends.
  - **Message subfiles**: `SFLMSGRCD`, `SFLMSGKEY`, `SFLPGMQ`. With `SFLINZ` one `WRITE` of the control record shows all messages of the queue; without it each `WRITE` of the subfile record adds one
    by its key. The workstation gets the text as the field `MESSAGE` of each record.
  - Not confirmed: a counter of 1 from the main procedure goes to the calling program here. IBM counts ILE procedures as call stack entries, and no page at hand says whether the program entry procedure
    counts too. From an inner procedure a counter over 0 stops the program with ASM0007.
  - `OPDESC` is taken. `FOR-EACH item IN ds(*).sub`. `XFOOT` of an array with something between its elements. A blank before the bracket of a keyword (`LIKEDS (X)`).
- **Since dev106** (checks: `tests/test_rpg_dev106.rex`), in RPG III and ILE RPG
  - **Secondary files** (`S` in the file specification) and **matching records**: `M1` to `M9`, the indicator `MR`, `A` or `D` for the sequence, `E` for the end. One record of each file waits; the rules for which
    one goes first are IBM's. A value out of sequence is status 1031. Numbers are compared by their digits. Control levels go over all files.
  - `FORCE`: the next record comes from that file, with `MR` off.
  - Groups (`IF`, `DO`, `SELECT` and the others) in total calculations of a level (`L1` in columns 7 and 8).
  - `abs`, `toupper` and `tolower` of the C library.
  - Refused by name: binary matching fields.
- **Since dev108** (checks: `tests/test_rpg_dev108.rex`; dev107 was not released, and its changes are here)
  - **Changed: the call stack counter** of `QMHSNDPM`, `QMHRCVPM` and `QMHRMVPM` behind `*`. The program entry procedure counts, and so does every procedure: from the main procedure 1 is the entry procedure
    and 2 the caller. In dev105 and dev106 1 was the caller. `*PGMBDY` with 1 is the caller as before, and so is `*CTLBDY` with 1 in a program with `ACTGRP(*NEW)` or a named group. This comes from IBM's description
    of the call stack and one user's test. It is not measured on an IBM i. The entries of one program share one queue here. An escape message to the program itself this way is refused, and so is a counter that goes past the caller.
  - **Repaired: `LIKE(x : +n)` and `LIKE(x : -n)` of the free form.** dev105 and dev106 gave the length of `x`, without a message.
  - **Repaired: `%ADDR` of a parameter that `*OMIT` stands for is `*NULL`.** dev105 and dev106 gave its address, without a message.
  - **Strings of up to 16,773,104 characters** in ILE RPG: `CHAR`, `VARCHAR` (4 bytes for the length above 65,535, or when `VARCHAR(n:4)` says so), data structures and arrays. What a program owns has to fit into
    the storage that it has here, some megabytes.
  - `%REPLACE` and `%SCANRPL` no longer stop at 1,024 characters, and `%SCAN` is one instruction of the machine, whatever it looks for.
  - `SORTA` sorts in one step through the runtime (`MIRPGRT`, `SORT`): 400 structures took minutes and take a second. Elements with a byte without a value, or a number that is none, go the old way with the same result.
  - The list below, up to the next version, has its checks in `tests/test_rpg_dev107.rex`.
  - **Look-ahead fields** (`**` in the place of the record identifying indicator) of primary and secondary files. In a file for input they show the next record, in a file for update the one that is
    processed; behind the last record they are all 9.
  - **Field record relation**, and an `OR` line with an indicator of its own. The same field can stand at two places. A control field or a matching field with a relation is refused.
  - A record type without a file name belongs to the file in front of it.
  - Arrays of structures: a column with a second index (`%xfoot(t(i).in(*).k)`, `e(*).tags(2)`) in assignments, `IF`, `DSPLY` and `RETURN`; as it stands in a condition of a loop it is refused.
    `SORTA ds(i).arr`. `%LOOKUP` in dates. `EVAL-CORR` with arrays inside of an element. `READ FILE ds(i)` and its sisters. `LIKEREC` with `DIM`.
  - Refused by name: a pointer inside of an array of structures.
- **Since dev109: embedded SQL** (checks: `tests/test_rpg_dev109.rex`; `src/IbmRpgSql.cls`, `sqlServe` in `src/IbmMi.cls`)
  - `EXEC SQL ...;` in free form, `C/EXEC SQL`, `C+`, `C/END-EXEC` in fixed form. IBM's precompiler makes calls of a statement; here it stays one step, and the program asks a database that the host gives.
    **There is no database in this package.** `machine~environment~sqlHost = object`, and the object has one method: `sql(text, values, info)`. The head of `src/IbmRpgSql.cls` says what goes in and what comes back. It is
    the door of the PL/I interpreter (`PlSql.cls`), so its adapter for NoSQLServer serves RPG too. Values go as parameters and never as a part of the text. Without a database a program with SQL is
    translated, and it stops by name at the first statement that it reaches.
  - A source can begin with `/* CRTSQLRPGI: NAME */`; that is the same as `CRTBNDRPG` here, and `EXEC SQL` goes in both.
  - Modelled: `SELECT INTO`, `VALUES INTO`, `SET :a = ...`; `DECLARE CURSOR` (`SCROLL`, `WITH HOLD`), `OPEN`, `FETCH` (`NEXT PRIOR FIRST LAST BEFORE AFTER CURRENT RELATIVE`), `FETCH ... FOR n ROWS` into an array of structures or a
    structure with occurrences, `CLOSE`; `INSERT`, also `n ROWS VALUES(:structures)`, `UPDATE`, `DELETE`, `MERGE`, `WHERE CURRENT OF`; `PREPARE`, `EXECUTE`, `EXECUTE IMMEDIATE`, `OPEN ... USING`; `COMMIT` and `ROLLBACK`, with `HOLD`; `WHENEVER` with `GOTO`, `DO` and `DO EXSR`, which holds
    in the order of the source; `GET DIAGNOSTICS` (`ROW_COUNT`, `MESSAGE_TEXT`, `MESSAGE_LENGTH`, `RETURNED_SQLSTATE`, `DB2_RETURNED_SQLCODE`, `DB2_LAST_ROW`, `DB2_ROW_LENGTH`). `SET OPTION` says something to IBM's precompiler only; of it `SQLCA = *NO` is done.
    `CREATE`, `DROP`, `ALTER` and the like go to the database as they stand.
  - Host variables: fields and qualified subfields of every type but UCS-2, pointers and arrays; structures, as their subfields; indicator variables and indicator arrays. They can stand in procedures and on pointers.
  - The `SQLCA` has IBM's layout for ILE RPG (Embedded SQL programming, 7.5). `SQLERRMC` holds the text of the message; on an IBM i it holds the parts that are put into it.
  - The codes that the machine gives itself: 100, -225, -246, -303, -304, -305, -501, -502, -507, -508, -514, -811. All others come from the database.
  - A step back takes back the variables and the cursors, and not what the database did.
  - Refused by name: `CALL`, `DESCRIBE`, descriptors, `CONNECT`, `SQLTYPE`, an indicator structure with `FOR n ROWS`, `SET` with more than one assignment, `INCLUDE` of a member in the fixed form.
  - **Repaired: `BINDEC` with decimal positions** (`BINDEC(4:2)`, `4B 2`) lost them without a message, in every version with ILE RPG so far. It is refused by name now.
  - Tried with SQLite, whose answers stand in the tests, and with NoSQLServer 0.94-dev21 through the adapter of the PL/I package (`PlSqlNoSQLServer.cls`), which needed no change.
  - Also new: `EXTBININT(*YES)`, `ALIAS` with `EXTNAME`, `LIKE` of a field that stands farther down. In a source with copy members the number of a statement is that of its line in the source.
- **Refused by name**: the types `GRAPH` and `OBJECT`, arrays of UCS-2, `CCSID(*UTF8)`; numbers over 63 digits; `NULLIND` of a
  parameter; `DATA-INTO`, `DATA-GEN`; documents in files (`doc=file`); `IMPORT`; `%PADDR` and `CALLB` of procedures outside of the source; files as
  parameters, `COMMIT` of a file; `ACQ`, `REL`, `NEXT` and `POST`; `ALTSEQ(*SRC)`, `DECEDIT(*JOBRUN)`, and `%CHAR` of a number with
  decimal positions under another `DECEDIT` than `'.'`; `TRUNCNBR(*NO)`, `EXTBININT(*YES)`, `CHARCOUNT(*NATURAL)`;
  `%INFO`; `PRTCTL`, and the line and page in the `INFDS` of a printer file (IBM's pages at hand do not say whether the line is counted before or after spacing).

## IBM's Machine Interface

An instruction set above the hardware, published by IBM: no registers, objects with types, and pointers with a tag that ordinary data cannot
forge. `CPYNV` copies a packed number to a binary one; whoever writes over a pointer with `CPYBLA` has no pointer any more.

    rexx asm.rex run examples/orders.mi
    rexx asm.rex run examples/larger.mi --set ARG1=12.50 --set ARG2=7
    rexx asm.rex run examples/guarded.mi --set "ARG1=X'81828340'" --set ARG2=7      a return code instead of a refusal
    rexx asm.rex debug examples/orders.mi                    r shows all objects with their values; why SUM; set I 2

- **Declarations**: `DD` with BIN, PKD, ZND, CHAR, arrays, BAS, DEF, POS, INIT; `SPCPTR` `INSPTR` `PTR` `CON`; `OL` for the parameters.
- **Instructions**: 102 of the 225 in IBM's manual, with the short, round, branch and indicator forms, and `END`, which `PEND` makes: a program that runs into it
  returns, as on the machine. `rexx asm.rex isa ibm-mi CMPNV` shows one.
- **Refusals** name the message the machine sends: MCH1202 decimal data, MCH1210 size, MCH1211 division by 0, MCH3601 pointer not set.
- **Since dev11**: bytes from the right (`CPYBRA` `CPYBRAP` `CMPBRA` `CMPBRAP`), `CPYBOLA` `CPYBOLAP`, `TRIML`, `XLATE` `XLATEWT`, `TSTRPLC`,
  bits (`TSTBTS` `SETBTS` `CLRBTS` `CPYBTL` `CPYBTA` `CPYBBTL` `CPYBBTA` `CPYBTLLS` `CPYBTRLS` `CPYBTRAS`), `DIVREM`, `ADDLC` `SUBLC`,
  the four `CPYHEX`, and pointers with their spaces (`SETSPPFP` `SETSPPO` `STSPPO` `SUBSPPFO` `CMPPTRE` `CMPPTRT` `CMPSPAD` `CMPPSPAD`).
  A space is one piece of storage: the storage of the program, the constants, or one argument.
- **Relative targets**: `CMPBLA(B) A,'1' / EQ( =+2);` branches two instructions on, `=-1` one back.
- **Creation options** of QPRCRTPG stand in a comment, since a source file has no other place for them: `/* QPRCRTPG: *IGNDEC *IGNBIN */`.
  `*IGNDEC` takes a wrong digit as 0 and a wrong sign as plus. `*IGNBIN` reports no size error for a binary receiver. `*UNCON` lets an
  index leave its array. `*CLRPSSA` clears the storage of the program, so that a variable without INIT is zero. With `*NOSUBSCR` and
  `*NOSUBSTR` IBM calls a reference outside undefined; it is refused here as `UNDEFINED_RESULT`, which no monitor takes.
  Which of each pair IBM has as its default is not known here; without the comment everything is checked and nothing is cleared.
- **Size errors** leave the cut-off result in the receiver, as on the machine, before the exception goes to a monitor.
- **Since dev15, objects of the system**: `rexx asm.rex run examples/names.mi`. `CRTS` creates a space from a template and gives a system pointer
  to it; `SETSPPFP .P, S;` points to its first byte. A space has the size, the first value and the attributes of its template; with the
  attribute for it, a space of variable length extends itself when it is used behind its end, here to whole pages of 4096. `MODS` changes size and
  attributes, `MATS` reads them, `DESS` destroys. `CRTINX` creates an independent index; `INSINXEN` `FNDINXEN` `RMVINXEN` work on its
  entries by all eight search rules, with keys, with entries of any length, and with pointers in entries. The order is that of the bytes: in
  EBCDIC letters come before digits. `MATINXAT` counts, `DESINX` destroys. `MATPTR` says what a pointer points to, `SETSPFP` gives its object.
- **Spaces lie apart**: at 0x100000000 and every 16 MB from there. A pointer cannot be moved out of its space; what is used behind the end of
  a space is MCH0601, a destroyed object MCH3402, a wrong type of object MCH3603.
- **Text and numbers**: `EDIT` lays a number out as its mask says, `CVTEFN` reads one with sign, commas, point and currency symbol.
- **Arrays**: `SEARCH` finds elements. `SCAN`, `VERIFY` and `SEARCH` take a whole array as receiver and note as many finds as it has elements.
  `CAI` makes one subscript of two. `OVRPGATR` changes a creation option from its place in the source on; behind a pointer, subscripts
  without a limit (`OVRPGATR 1, 2`) reach any element, as programs in print do it, and in a variable of the program that is refused.
- **And** `TSTBUM` `CMPSW` `SETSPPD`, `SETALLEN` for lists with `ARG MIN(n)`, `MODASA` for more automatic storage.
- **Since dev14, several programs**: `rexx asm.rex run examples/calls.mi`. One source file holds them; each ends with `PEND;`, and each after
  the first begins with its name, `/* QPRCRTPG: PAYROLL *IGNDEC */`. The first one is run. `DCL SYSPTR .P INIT("PAYROLL", CTX("LIB"), TYPE(PGM));`
  points to a program (the library is read and not used), `RSLVSP` finds one by its name, `CALLX .P, ARGS, *;` calls it, `XCTL .P, ARGS;` goes
  there and does not come back. A parameter list can have `MIN(1)`, and `STPLLEN` tells how many arguments came.
- **Since dev16, programs of the system**: `DCL SPC PCO BASPCO; DCL SPCPTR P DIR;` leads to the process communication object, and its first
  pointer to the system entry point table. `CALLX .SEPT(4268), ...` calls `QMHSNDM` there, which sends a message: it is printed. `QMHSNDPM` is found
  by its name (`INIT("QMHSNDPM", TYPE(PGM))` or `RSLVSP`); with `*ESCAPE` it ends the program and goes to its caller as an exception with the
  number of the message, CPF9898 as H'9898', and the compare value CPF. The parameters are those of IBM's API manual; every other entry is refused by its number.
- **Since dev16, spaces in declarations**: `DCL SPC NAME BAS(.P);` and then `DIR`: each object lies behind the one before, `POS` sets the place, a pointer
  goes to the next multiple of 16. `DEF(NAME) POS(n)` works too. An operand list with neither `ARG` nor `PARM` is the list of a call.
- **Storage**: a variable is static, as IBM's default is, and keeps its value from call to call. With `AUTO` it is new in every invocation,
  so a program can call itself. Without INIT it then has no value, unless the program is created with `*CLRPASA`.
- **Exceptions between programs**: a monitor with `RSG` hands an exception to the program that called; if that one takes it, the called
  programs end. A handler can be a program, `EXT(.P)`; it ends with `RTNEXCP` to the invocation that failed, and can signal the exception
  again. `SIGEXCP` can signal to an earlier invocation. What no monitor takes ends the run: it does not go to the caller by itself.
- **Since dev13, routines with arguments**: `DCL DD X PKD(5,2) PARM;` declares a parameter, `DCL OL PL (X, Y) PARM INT;` the list of a
  routine, `ENTRY SUM (PL) INT;` the routine, and `DCL OL A1 (A, B) ARG;` with `CALLI SUM, A1, .RET;` the call. A scalar parameter is
  the storage of its argument; a pointer parameter gets the value of the pointer that is passed. The program itself can take scalars too:
  `DCL OL L (N, S) PARM EXT;`. A wrong count of arguments is MCH0802, a parameter that never got an argument MCH0801.
  `MODEXCPD M, X'2000', X'01';` switches a monitor off while the program runs, `X'A000'` on again.
- **Since dev12, exceptions as on the machine**: a handler can be a routine, `DCL EXCM E EXCID(H'0C02') INT(ERROR) IMD;` with
  `ENTRY ERROR INT;`. `RETEXCPD` gives it the data of the exception, with the number of the instruction that failed, and `RTNEXCP` ends it:
  do the instruction again (X'0000'), go on behind it (X'0100'), or go on behind `RTNEXCP` (X'0200'). `SIGEXCP` signals an exception of
  the program's own, with a compare value and data; `MATINVAT` gives the invocation pointer it needs. A monitor with `DFR` keeps the
  exception for `TESTEXCP`; one with `IGN` lets the program go on. `IGN` and `DFR` are also the conditions of `SIGEXCP`, and cannot be negated.
- For an exception of the machine, `IGN` and `DFR` are modelled for a size error only, where IBM says what the receiver holds.
- **Exception monitors**: `DCL EXCM NAME EXCID(H'0C02') BP(LABEL) IMD;` with `SKP`, `RSG` and `CV`, and up to 5 numbers in one `EXCID`. The first monitor that fits takes the
  exception, in the order of declaration; H'0C00' takes the whole class, H'0000' every exception. The two halves of the message number are
  written in hexadecimal: MCH1202 is H'0C02'. The register view shows which exception was handled and where it came from; a step back undoes it.
- What a monitor can take: MCH0601 0602 0603 0605 0801 0802 1201 1202 1203 1204 1205 1208 1210 1211 2203 2401 3401 3402 3601 3602 3603 4210 4401 4402 4429 5003 5401 5402 5601 5603. Refusals that only this emulator has, such as a
  variable without a value, go past every monitor. A compare value fits the machine's exceptions when it is `MCH` or up to four bytes of zero.
- `--set NAME=X'..'` gives a variable its bytes, also those that are no number.
- **Characters** are EBCDIC in memory, code page 37, and shown as text.
- **The caller** has storage for each parameter; `--set` fills it, and at the end it is shown.
- `CALLI` takes an internal entry point, `ENTRY NAME INT;`, as IBM's text says, and not a label. `RTX` takes `*` or a binary number;
  a number other than 0 asks for a return list that no caller gives here (MCH4402).
- `SCALE` shifts digits in a field like its source: powers of 10 for decimal, of 2 for binary. It has no round form.
- **Not modelled, refused by name**: system objects other than programs, spaces and indexes (queues, libraries, users and authorities), floating point, data pointers, lists of return points for `CALLX`. The object table in memory has a layout of its own, not IBM's.
- A variable without INIT has no value here, and reading it is refused.

## An FPGA beside the processor

A design for an FPGA answers at a window of addresses, for any of the eight chips. It is interpreted cell by cell and lies on
the same tape: step back, and its flip-flops go back too.

    rexx asm.rex run examples/multiply.a65 --fpga examples/multiply.blif --fpga-at $D000
    rexx asm.rex fabric examples/multiply.blif               what is in it, and is it right for the interface?

    fpga=.AsmMachines~newFpga(netlist)
    machine~attach(fpga,x2d("40000000"))                     -- for the 8051: attach(fpga,address,"XDATA")
    fpga~setRegister("switches",9)                           -- an input pin; on the tape with machine~poke(fpga,"switches",9)
    fpga~named("product")                                    -- a register, output or pin by the name the designer gave it

- **The design** is a flat netlist in BLIF. From Verilog: `yosys -p "read_verilog x.v; synth_ice40 -top x; write_blif -gates -param x.blif"`,
  or `synth_gowin -top x -noalu -nobram -nolutram -noiopads`. Plain BLIF with `.names` and `.latch` works too. This package does not
  read Verilog.
- **The bus** is Wishbone B4, classic cycles, 8 to 64 bits wide. Ports are found by their published names. Wide accesses of the
  chip become several transfers, the lowest address first; byte lanes follow the byte order of the chip.
- **Time**: one clock of the design for each clock of the chip (6502, Z80, 8051) or for each instruction (the others), changed with
  `--fpga-clocks N`. A transfer takes as many clocks as the design needs. This repeats exactly; it is not the timing of a real board.
- **In the debugger** `fpga` shows registers, pins and outputs, `pin NAME V` sets a pin, and `why`, `watch` and `rc` take register names.
- **Unknown stays unknown**: a pin nobody drives makes what depends on it unknown, and a program that uses it is refused.
- **Refused by name**: no answer (`BUS_TIMEOUT`), `err_o` (`BUS_ERROR`), partial writes without `sel_i`, two clocks or a clock made inside,
  logic that feeds itself, PLLs, multiplier blocks, pads, damaged files.
- **Not modelled**: signal delays, interrupts from the design to the chip, burst and pipelined cycles, bus masters in the design.
- Freezing, recordings and µMI runs carry the design. `.AsmEngine~text(chip,.true)` is the engine with the FPGA in it; a run can set pins
  on the way with the fault kind `pin`.
- Other devices fulfil the class `AsmDevice` in `src/AsmMachineCore.cls`: a window, reads, writes, time.
- Speed: about 1 ms for each clock of a design with 100 look-up tables, 3 ms with 240 and block RAM.

`fpga/README.md` explains the files of primitives.

## Linked programs

`AsmElf.cls` reads statically linked ELF files for `x86-64`, `m68000`, `riscv32`, `ch32v003`, `armv4t` and `ppc64` (ELF V2): segments with
their permissions, zeroed memory behind them, the entry, functions and data by name.

    program=.AsmElf~read(bytes)            -- or .AsmElf~read(bytes,"fib") for one function
    cpu=.AsmMachines~newCpu(program~chip)
    machine=.AsmMachines~machineFor(cpu,program)

The file may come from a stranger. Every offset, size and count is checked before use, at most 64 MB of file and 16 MB of
memory are taken, and nothing in it is run while reading. Refused by name: other chips, object files, dynamic linking,
thread-local storage (unless one function is started), damaged headers. A stripped file runs without names.

## Freezing a machine

`AsmState.cls` writes a machine as text, `ASM_MACHINE_STATE/1`, and makes a fresh machine from it. It follows KL10_STATE/1
and IBM4361_STATE/2 of this estate: a versioned contract with a SHA-256 digest, not an object dump.

    state=.AsmState~new
    state~freeze(machine)~save(path)
    other=state~load(path)
    twin=state~twin(machine)               -- a second future from the same moment

- Whatever could change how the program goes on is in it. A module or value without a codec makes `freeze` refuse.
- The tape, notes and earlier refusals are history and stay out. The same state gives the same bytes, however it was reached.
- A thawed machine keeps its step number and cannot go back further than the freeze.
- An own environment answers `stateSchema`, `frozenOptions` and `restoreOptions`, and is passed to `load` or `thaw`.
- The digest shows damage. It does not show who wrote the file.

## In a µMI

A run can be a pure function: text in, text out. The Machine Interface assembles, reads ELF files and keeps the recordings. The µMI holds one
program at a time and only runs it. If it hangs or breaks, the same request goes to a fresh one and gives the same answer.

    engine=.AsmEngine~text("z80")                          -- one source text, for UmiHost~load; or rexx engine.rex z80 FILE
    request=.AsmRecording~request(machine,20000,faults)    -- faults: array of (step, kind, name, value)
    answer                                                 -- UmiHost~run(sha,"asmRun",job,step,attempt,request,deadline)
    r=.AsmRecording~new(request,answer)
    r~machine~goTo(120)                                    -- also back, forward, tapeAt, lastChange, registers, memories
    r~outcome; r~steps; r~value; r~refusal

- `r~machine` is an `AsmMachine` with the whole tape. It shows and never runs: `step` and `poke` are refused (RECORDED_ONLY).
- Fault kinds are `register`, `flip_bit` and `memory` (an address, or `XDATA:0x10`). Each is a step of its own.
- The answer is taken as hostile. Every line is checked, and a wrong one is refused as BAD_RECORD.
- An engine carries one chip and no assembler, ELF reader or comments: 69 KB (6502) to 136 KB (x86-64) of source.
- `AsmRun.cls` describes both texts line by line.

Tried with rexxos_grid_emulator v0.1-dev65 (`tests/witness/umi_engines.rex`), one example program on each chip, two on x86-64.
Every state of every recording was compared with a direct run, in both directions:

| Guest | Result |
|---|---|
| native ooRexx µMI without QEMU, 64 MiB heap | all eight chips, 0 states differ, 0.1 to 0.6 s |
| QEMU, µMI BIOS 4, no KVM, 16 MiB heap as published | 6502 runs, 0 states differ. RISC-V and larger: resources exhausted |
| the same with a heap of 32 or 64 MiB in 256 MiB | all eight chips, 0 states differ, 2 to 12 s with boot |

The larger heaps were made for the test in a scratch copy of the guest and are not published. The heap's size and place are
compiled into the guest, so QEMU's `-m` alone does not change it. Two linked C programs of 6,588 and 6,128 steps gave the same
end: 3 to 5 s on the native guest, 64 to 81 s under QEMU without KVM. KVM has not been tried.

## Refusals

`machine~fault` is the refusal the machine stands at. `machine~lastRefusal` is the latest one, with its step and address, and
stays readable after `back` and `goTo`. In the debugger: `refusal`.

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
address, a divisor, output. The refusal says where the missing value began. This holds for the XMM registers too. On ppc64 bytes and bits without a value travel in the same way. The other chips refuse at the arithmetic.

Floating point is calculated from whole numbers, exact to the last bit, with the rounding modes, flush and denormal switches and
the flags of MXCSR. An exception that the program has unmasked is refused by name. A misaligned address is refused where the
processor would fault.

`--selfmod` allows a program to change its own code. `--no-abi` turns off the watch on returns and preserved registers.

## Qualification of the ppc64 chip

Run on dev24, 26 December 2026. Nothing was run on a Power processor.

| What | Witness | Result |
|---|---|---|
| the assembler: every published form with random operands, letters and hints (`tests/witness/asm_ppc.py`) | `llvm-mc` of LLVM 18 for powerpc64 | 3,140 instructions, 0 differ |
| the instructions that a 32-bit Power processor also has (`tests/witness/unicorn_ppc.py`) | QEMU through Unicorn 2.1.4: registers, CR, XER, the next address, memory, each where the chip says it is defined | 2,061 instructions, 0 differ |
| the instructions that Ghidra's description of the 64-bit PowerPC knows (`tests/witness/ghidra_ppc.py`, since dev24): its p-code for each instruction, executed | Ghidra's processor description as the package pypcode 4.1.0 carries it | 2,616 instructions, 0 differ; of the 1,018 that QEMU does not run, 606 are among them |
| the instructions that only a 64-bit processor has, and the 64-bit carry, overflow and CR0 | a second model in Python, written from the Power ISA book by the same author | 1,018 instructions and 915 further checks, 0 differ |
| no byte or bit without a value is ever called known (`tests/witness/unknown_ppc.rex`): each instruction twice, the two runs different exactly where the values are unknown | the chip against itself | 1,884 instructions, 0 claimed |
| C through clang for powerpc64, `-mcpu=pwr7` and `pwr9`, at -O0 -O1 -O2 -O3 -Os: `compiled.c` and `compiled64.c` (rotates, high products, counts, byte order, signed division, structures) | the answer of this x86-64 processor | 20 of 20 |
| the same 20, as the text that `clang -S` writes, through this chip's own assembler (the TOC, local entries, directives) | the answer of this x86-64 processor | 20 of 20 |
| a linked program (`program.c`: output, exit code, data, recursion) from clang and lld at -O0 -O2 -Os, frozen and thawed 8 times on the way (`tests/witness/elf.sh`) | the output and exit code on this processor | 3 of 3, 0 wrong after a freeze |
| 500 damaged copies of that ELF file | no defect of the reader | 0 defects |
| every instruction taken back, and the state compared | the state before | 0 did not come back |
| the engine in a native µMI and in the QEMU µMI with 32 MiB | the same run outside, in both directions | 0 states differ; engine 102,733 bytes |

What these witnesses are worth:

- Unicorn runs its 64-bit Power models in 32-bit mode only, and they refuse the instructions that exist only on a
  64-bit processor (`RLDICL SLD MULLD DIVD LD STD EXTSW`, a compare with L=1). So QEMU stands for about two thirds of the
  cases. For those, the carry and overflow that QEMU reports are the ones of bit 32, which the chip keeps as CA32 and OV32.
- The second model is the same author's second reading of the same book in another language. It finds slips. It does
  not find a misreading that both share. Since dev24 Ghidra's description stands beside it for about six in ten of those
  cases. Without a witness from someone else remain: `CMPB CNTTZW CNTTZD EXTSWSLI ISEL LDARX LDBRX STDBRX MADDHD MADDHDU
  MADDLD MODSW MODUW MODSD MODUD POPCNTB POPCNTW POPCNTD SETB`, of which the compiled C uses several.
- Ghidra's description departs from the book in three places, and there the book decides: `BCLR` and `BCCTR` keep the two
  low bits of LR and CTR; the divisions without O write OV and SO; `SRADI` with a dot does not record CR0. It keeps no
  reservation (`STWCX.`) and its XER is a register apart from the bits its instructions set, so those are not compared.
- The compiled C is the independent check of the 64-bit instructions: a real compiler's code, and an answer from other hardware.
  It found three things the random tests could not: `EXTSWSLI`, `SETB` and `MADDLD` were missing, and compilers go on
  with registers that are defined only in part.
- A planted defect (a carry that ignores an unknown low byte) was found by `unknown_ppc.rex` in the first run.

## Qualification

Run on ooRexx 5.3.0 built from the GitHub mirror, 24 December 2026. dev1 to dev6 also passed in Autobuild.
Not run on r13196.

Random operands for every published form, seed 2412. Each instruction was also taken back and the state compared.

| Chip | Instructions | Witness | Differences |
|---|---|---|---|
| x86-64, all forms | 22,230 | this host's Intel Xeon, single-stepped | 0 |
| SSE and SSE2 alone | 21,840 | the same Xeon, all XMM registers and MXCSR | 0 |
| MC68000 | 12,840 | QEMU | 0, see below |
| RISC-V, with compressed | 8,300 | QEMU | 0 |
| CH32V003, the core | 6,400 | QEMU | 0 |
| ARM | 5,780 | QEMU | 0 |
| Thumb | 10,030 | QEMU | 0 |
| 6502 | 4,530 | SingleStepTests, all 151 opcodes, with cycles | 0 |
| Z80 | 19,742 | SingleStepTests, 689 opcodes, with T states | 0 |
| 8051 | 22,000 | uCsim, registers, all of IRAM, SFRs, XDATA, cycles | 0, see below |

The x86-64, SSE, MC68000 and Z80 rows were run on dev4, and smaller samples of the others; the classes of
those changed in nothing but freezing. dev5 and dev6 changed no chip but for one check on the CH32V003; dev6 changed the core they share,
and smaller samples of all rows but the two of SingleStepTests were run again on it, 0 differences. The counts include instructions that were refused here and so not compared: 1,600 of the
RISC-V cases (misaligned or unmapped addresses), 306 of the MC68000, 510 of SSE (misaligned: the processor faults too), at most 421 of the others.

All 49,152 possible 16-bit RISC-V codes were decoded. Compared with GNU objdump, every code published here has the same
meaning there, and each assembles back to itself. The rest is floating point, RV64, reserved, a hint that does nothing, or on the
CH32V003 a register above X15; these are refused.

Compiled C, the emulator's answer against this processor's (`tests/witness/compiled.sh`): gcc at -O0 -O1 -O2 -O3 -Os for
x86-64, RISC-V with and without compressed instructions, CH32V003, ARM and Thumb, both ATmegas and the Cortex-M3, cc65 at three
settings, SDCC at two for the Z80 and three for the 8051. 63 of 63 are the same. For x86-64 that is integer code without SSE, the same program with SSE allowed, and floating point and vector code
(`compiledfp.c`). The CH32V003 runs compare the core and compiler, not its devices.

Linked programs (`tests/witness/elf.sh`): x86-64, RISC-V, ARM and Thumb at -O0 -O2 -Os give the output and exit code of the
native program. Each was frozen eight times on the way: the thawed machine freezes to the same bytes and ends in the same
state. 8,000 damaged ELF files: each was read or refused by name, none broke the reader.

The ATmega chips, on dev7:

| What | Witness | Result |
|---|---|---|
| every published instruction, random operands, both chips | simavr | 40,920 instructions, 0 differ, all clock counts the same |
| C through avr-gcc at -O0 -O1 -O2 -O3 -Os, both chips | this processor | 10 of 10 |
| pin interrupts, pin changes, capture | simavr | the same output |
| fast PWM of timers 1 and 2: width and period | simavr | the same to the clock |
| timer counts in four modes and four prescalers, converter, EEPROM, watchdog, serial timing | numbers worked out from the data sheets | the same |
| a controller in a µMI, with an emergency stop on the way | the same run outside, in both directions | 0 states differ |

simavr is no witness for some of these, and differs there: it has no up-and-down PWM, scales the converter to 1023 instead of 1024 steps,
sets the overflow flag in CTC mode, takes 11 bits for a character of 8N1, and reads a stopped counter as 0. The data sheets decide.
In the µMI: the native guest, and the QEMU guest with 64 MiB of heap; 32 MiB were too few for this example.
No program was compared with a real chip.

IBM's Machine Interface, on dev23 (unchanged since dev22):

| What | Witness | Result |
|---|---|---|
| the instruction stream of IBM's example MI01 | the listing of IBM's compiler in "Compiling a Machine Interface program", IBM i 7.3 | all 16 words the same, at the same offsets |
| a part of a string as operand, and the mark on the instruction after `CALLI` | the compiler listing in Leif Svalgaard's "MI Programming" | the same words |
| two programs of Leif Svalgaard's "MI Programming": a handler that repairs decimal errors, and a signal with data | the values his own run printed: 404040 00000F 99999F 99999F 99998F | the same |
| the Program Call Example of Leif Svalgaard's "MI Programming": two of three possible arguments | what his text says the programs do | the same |
| Svalgaard's MIHELLO with SHOWMSG as printed, which calls entry 4268 of the system entry point table | the message he shows | the same |
| IBM's two examples of `CHGVAR` and six of logical expressions in CL | the results that IBM's text gives | the same |
| the table of IBM's example for the arithmetic operations of RPG, and the examples of its text for `SCAN` `SUBST` `CHECK` `XLATE` `TESTN` `SORTA` | the results that IBM's text gives | the same |
| the 236 test programs of OpenRPG that have a result from a real IBM i, fixed form and free form (`tests/witness/openrpg.rex`; dev25: the 70 in fixed form; since dev26: all) | the lines IBM's compiler and system showed on PUB400, as that project recorded them on 27 October 2026 | since dev92: 236 show the same lines, 0 differ, 0 are refused; 12 more cannot be compared (dev30: 76; dev90: 122) |
| 600 random expressions with fields of up to 40 digits, default rules, `EVAL(R)` and `EVAL(H)` (`tests/witness/precision.py`, dev93) | IBM's table of the precision of intermediate results, in Python by Claude (Opus 5.6) | 0 differ |
| the four calculations of "Divide by 2 or multiply by 0.5?" (IBM Support, RPG Cafe) | the results that IBM's page shows | the same |
| 4,000 random expressions of RPG IV with up to seven operations (`tests/witness/rpg4_numbers.rex`) | IBM's table of the precision of intermediate results, read again in Python by the same author | 0 differ |
| 3,000 random numbers printed through the edit codes of RPG (`tests/witness/rpg_edit.rex`) | IBM's table of edit codes, read again in Python by the same author | 0 differ |
| 50,400 random calculations in RPG: arithmetic with and without H, `MVR`, `SQRT`, `COMP`, `MOVE` and `MOVEL` between all types, with and without P (`tests/witness/rpg_numbers.rex`) | a second reading of IBM's text in Python, by the same author | 0 differ |
| Svalgaard's masks for six COBOL pictures, and his program MIEDTNBR | what COBOL showed, and what his sample run shows | the same; his mask 6 takes 11 digits, and gives his result for a number of 11 digits, not for the 9 of his example |
| Svalgaard's Combsort MICMBSRT, which declares its table with one element, called with his random numbers | the same numbers sorted by ooRexx, both directions | the same |
| 28,658 pieces of random work on indexes and edit masks (`tests/witness/mi_index.rex`) | Python's lists, and a second reading of IBM's text in Python | 0 differ |
| 235 operation codes with their optional forms | the tables of IBM's manual "Machine Interface Instructions", V5R4 | 0 differ; the manual has no form that is missing here |
| 6,000 calculations with random types, with `SCALE`, half of the others rounded | Python's decimal module | bytes, condition and refusal the same, all taken back exactly; see below |
| virtual commands on x86-64 (`tests/test_virtcomm.rex`, 20 checks; `tests/witness/virtcomm.rex`) | the same program with the switch on and with it off | 300 random moves and fills: 0 differ; with a defect planted in the rule for ranges that lie over each other, 20 of 300 differed |
| loops in one snap on x86-64, dev34 (`tests/test_virtloop.rex`, 26 checks; `tests/witness/virtloop.rex`) | the same program with the switch on and with it off | 1,050 random loops (seeds 2, 3, 4 and 11): 0 differ, 576 of them in fewer steps, 83 ended in the same refusal; with three defects planted one at a time (one turn too many; no check that a store lies over a load; the direction of a move), 21 of 60, 12 of 80 and 30 of 80 differed |
| strings, pointers, conditions, refusals, exception monitors, creation options, handlers, signals and arguments: 300 checks; several programs: 50; objects, arrays, text: 249; Control Language: 209; RPG III: 348; RPG IV: 294 | worked out from IBM's descriptions | the same |
| `examples/orders.mi`, `guarded.mi`, `calls.mi`, `names.mi`, `orders.clp`, `payroll.clp`, `sales.clp`, `quote.rpgle`, `stock.clp` and `tests/testcl.clp` in a µMI, native and QEMU with 32 MiB; since dev31 also `procs.rpgle`, `guard.rpgle` and `dates.rpgle`, native and QEMU. Since dev32 the engine has 176,721 bytes, and the QEMU guest with a heap of 32 MiB answers "System resources exhausted" for it; with a heap of 64 MiB all 13 runs give 0 states differ | the same run outside | 0 states differ |

In dev18 the end of a conditioned calculation that was the last one of detail time led to the first instruction of what the source had next: total
calculations, or a subroutine. dev19 leads it to the end of detail time, and two tests look at it.

In dev16 and dev17 the `trace` command did not show the CL command above its steps, though this file said so. It does since dev18, and a test looks at it.

The Python side of the 6,000 calculations did not know the refusal MCH1203 until dev15. From dev11 to dev14 this file said "the same", and with that number of
calculations about 1 in 75 differed; the short run in `run_tests.sh` was too small to meet one. The rule is now in the Python program too, written from IBM's text, and
nothing differs. The emulator itself did not change here.

The search order and the general numbers of monitors are from IBM's text on SIGEXCP. No program was run on an IBM i.

What reading IBM's manual changed in dev10; dev9 had each of these wrong:

- `PEND` makes the instruction `END` (0260), and running into it returns. dev9 made no word and refused the run.
- The mark 2000 in the first word also stands on the instruction after `CALLI`.
- `SCALE`: no round form; a binary source is scaled by powers of 2; digits that leave the field of the source are a size error.
- `RTX` takes a binary number or `*`, not an operand list. `CALLI` takes an internal entry point.
- `CVTHC` and `CVTCH` take character operands only, fill a longer receiver with zeros, and refuse a source that is too long (MCH1208).
- `CVTNC` and `CVTCN` use the leftmost bytes of a longer operand; a blank at the end of a zoned source is a plus sign and 0.
- `CPYBWP` between places that do not lie alike in their 16 bytes is refused (MCH0602); with `*` it makes a pointer that is not set.
- A part of a string outside the string is MCH0603, and a monitor for it takes it. dev9 named a second message that does not apply.
- `EXCID` takes a list. `CV` is compared as the machine does.

What IBM's page "Arithmetic Operations", its text on QPRCRTPG and an article on the instruction stream settled in dev11:

- A size error writes the cut-off result. dev10 left the receiver as it was.
- Aligning a decimal operand to more than 31 digits is MCH1203. dev10 calculated on.
- Rounding is half up, signs B and D are minus and A C E F plus: as built.
- The order in a compound operand is base pointer, then index, or position and length; immediates are 3FFF for 8191, BFC9 for -55, 20C1 for
  'A' (Junlei Li, "Analyzing the Machine Interface Instruction Stream of an OPM Program", MC Press). As built; no compiler listing with a base was seen.
- The conditions belong to four groups (HI POS ZC, LO NEG NTZNTC, EQ ZER ZNTC, UNOR NAN NTZC UNEQ), as built, now with those of `ADDLC`.

Still open after the manual:

- Binary results are calculated exactly. IBM's text does binary operations in the length of the longer operand; whether a real machine
  reports a size error where the result still fits the receiver was not determined. Products and quotients of decimal numbers are not
  limited to 31 digits here.
- The unused half byte of a packed number with an even count of digits must be 0 here, except for `EDIT`, where IBM's text says that it is not looked at.
- The new instructions of dev11 are tested against results worked out by hand from IBM's text, not against a second program.
- A space pointer that `ADDSPP` moves out of its piece of storage belongs to whatever lies there; on the machine it stays in its space.
- The number that `TSTBUM` has for the condition ones in the word behind its operation code is not in the documents at hand; 2 is used here. The word `ONES`
  is from Svalgaard's quick reference.
- A space gets exactly the size that its template asks for; IBM says that the machine may give more. By how much a space extends itself is the
  machine's affair too.
- `FNDINXEN` compares as many bytes as the argument has, for the rules greater and less too; IBM's text says so for equal.
- An entry in the option list of `INSINXEN` whose length is not that of the index is refused as undefined; IBM's text leaves it open.
- The text of messages is known here for CPF9897 and CPF9898 only; others are shown with their number. A message goes to the output, whatever queue it is for.
- `DIR` lets the counter go on from each object, as Svalgaard's text says. In his example two halves of a time stamp stand behind it and seem to be meant to lie over it; by the text they do not.
- In CL: `*BCAT` puts its blank also behind a first text that is all blank, as the rule in the manual reads. How a decimal number goes into `*INT` with `CHGVAR` is cut off here;
  IBM's text says rounded for characters and is silent for numbers. A number too long for characters is MCH1210, or CPF0819 when only the sign has no place.
- An exception that a program does not monitor ends the run; on the machine a function check would go on to the caller.
- Objects are in no library, and temporary and permanent ones end with the run. There is no instruction to create a queue in the manual.
- The words for the two conditions of `TSTBTS` are taken to be `ZER` and `NZER`.
- A part of a string with length 0 is refused; IBM allows it for operands that are declared so.
- `ADDSPP` and `SUBSPP` refuse an address outside the space of an object, and not one outside the storage of the program; there the first use does.
- `IGN` and `DFR` for other machine exceptions than size stay refused: IBM's text does not say what the instruction leaves behind.
- IBM's text does not say whether `TESTEXCP` ends the deferred state; here the exception stays deferred.
- A pointer parameter gets a copy of the pointer that is passed; a routine that changes its parameter does not change the caller's pointer.
- `MODEXCPD` with option X'02', which changes the compare value, is not modelled.
- When `RSG` hands an exception to a caller whose handler is a routine, the called programs end before the handler runs. On the machine they
  end when the handler returns.
- A program that is called while it is running gets its external parameters back when the inner call ends; they have fixed places here.
- Whether the instruction after `CALLX` carries the mark 2000 in the stream is not known; it does not here. No compiler listing with `CALLX` was seen.
- `CVTHC` and `CVTCH` are documented with variables as their sources; constants are taken here too.
- The manual prints 104B for `MULTS`; every other short form has 01 more in the high byte, so 114B is used.
- `tests/witness/mi_opcodes.py` repeats the comparison of the operation codes for whoever has IBM's manual as text.
Gemini's program `examples/larger.mi` had the condition `GT`, which Machine Interface does not have; it is refused with a hint to `HI`.

The buses of the STM32F103, on dev9:

| What | Witness | Result |
|---|---|---|
| ST's own I2C driver (HAL), unmodified: reads of 1 to 5 bytes and writes, polled, by interrupt, by DMA | the contents of the devices | 25 lines, all right |
| ST's own CAN driver, unmodified: loop back, filters, arbitration, errors to bus off and back | worked out by hand | 16 lines, all right |
| the length of 3,000 random CAN frames with CRC and stuffed bits | other code, from ISO 11898-1 | the same |
| a controller on both buses in a µMI | the same run outside, in both directions | 0 states differ |

ST's driver by interrupt at 400 kHz on a core of 8 MHz lost an answer here: it reads SR2 before SR1, and RM0008 says that this can clear ADDR
unseen. At 100 kHz it does not happen. That was not tried on a real chip.
Since dev9 a run in a µMI forgets the steps it has already written out; 4,000 steps need 39 MB instead of 62.

The STM32F103, on dev8:

| What | Witness | Result |
|---|---|---|
| every published form of the instructions, random operands, half of them in an IT block | QEMU's Cortex-M3 (Unicorn) | 34,514 instructions, 0 differ in registers, flags, memory and PC |
| the same taken back and forward again | itself | all exact |
| random interrupts, priorities, groups, masks and pending bits | QEMU, board stm32vldiscovery | 6 programs of 400 rounds, the same hash of what every handler saw |
| two tasks changed by PendSV, with a system call | QEMU, same board | the same |
| the assembler, 9,147 texts | GNU as | the same bytes |
| the text of gcc -S at five levels | GNU as | 1,248 instructions, each at the same address and of the same length |
| C at -O0 -O1 -O2 -O3 -Os | this processor | 5 of 5 |
| pulses of six PWM outputs, dead time, capture, encoder, chained timers | numbers worked out from RM0008 | the same to the clock |
| converter, DMA, serial echo, SPI, CRC, Stop, watchdog | numbers worked out from RM0008 | the same |
| 12,000 damaged ELF files | | each read or refused by name |
| two tasks in a µMI | the same run outside, in both directions | 0 states differ |

There is no second witness for the timers, the converter and DMA: QEMU does not have those of this chip. They follow the manual as it was read.
The interrupt test agreed with QEMU at its first run. The timers had two mistakes that the test programs showed: a capture in reset mode
read 0, and a capture came one clock late when the program looked at the timer at the same moment.
With the guest of rexxos_micro_mi dev38, whose interpreter is optimized, the native run takes 2 seconds.
In the µMI: the native guest of dev37, 4 seconds, and the QEMU guest with 64 MiB of heap, 58 seconds.

The FPGA, on dev6:

| What | Witness | Result |
|---|---|---|
| every primitive of both families, in 460 random designs | Icarus Verilog with the simulation models in Yosys 0.33 | 2,709,760 net values, 0 differ |
| what is claimed to be known while inputs are not | the same designs with random values there | 7,406,586 claims, 0 false |
| the bus: 15 programs on eight chips, ports of 8 to 64 bits | the design as written in Verilog, with a Wishbone master written in Verilog | 187 transfers, every value and clock the same |
| three of these programs | the bitstream for an iCE40 HX8K from nextpnr, read back by IceStorm | 29 transfers, the same |
| 5,000 damaged netlists | | each read or refused by name |
| all eight chips with a design in a µMI | the same run outside, in both directions | 0 states differ |

The random designs found one defect before release: a flip-flop held in asynchronous reset took data at the edge that ended the reset.
In the µMI: the native guest ran all eight. The QEMU guest as published, with 16 MiB of heap, ran neither of the two that were
tried (6502, RISC-V); a test copy with 32 MiB ran all but x86-64, and one with 64 MiB ran that too.
No design was run on a real FPGA. The large RAM modes, clock enables and resets are covered by the random designs; PLLs, multipliers
and pads are not modelled.

Harnesses of other chats, run here on dev4 unchanged except for the version name. gcc got -U_FORTIFY_SOURCE, which Ubuntu turns on:

- ChatGPT's compiler witness: 765 of 765 images agree, among them the one that dev2 refused for SSE.
- ChatGPT's API witness 60 of 60 and I/O witness 158 of 158, and the same again with SSE allowed in the compiler.
- oorexx_rexxmas_witness v0.2 by the rexxmas-objc chat, new programs TYPED 261 to 275: 150 of 150 agree.

By others, on x86-64, earlier versions:

- ChatGPT's compiler witness on dev1: 765 ELF images, 761 agree, 4 refused, 0 wrong. Three of the four were gaps here,
  closed in dev2. The fourth uses SSE.
- oorexx_rexxmas_witness by the rexxmas-objc chat (Claude, Opus 5.6) on dev1: 1,000 runs, 943 agree, 57 refused without
  need, 0 wrong. Its 60 mixed-type programs run again on dev2, here, with that harness unchanged: 570 of 570 agree.

The assemblers were compared as text with GNU as, NASM (also 21,840 SSE lines), ca65, z80asm and SDCC's sdas8051 (2,664 lines, all the same). Every difference is an equivalent encoding.

Bits without a value: 13,600 x86-64 instructions run twice with different junk in those bits. No bit, byte or flag that
was claimed to be known differed. The same for SSE on dev4: 18,200 instructions, none differed. That test found one real fault
before release: values moved from XMM to general registers lost their marks.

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

x87, MMX, SSE3 and later, AVX, the approximations RCPSS and RSQRTSS (they differ between processors), thread-local storage,
source lines from DWARF, privileged state and interrupts, timers, RISC-V CSRs, WCH's own XW
instructions, the 65C02, a linker, macros. The 6502 and Z80 count cycles but do not model each bus cycle.

## Another chip

One `.isa` file, one subclass of `AsmCpu` or `AsmPlainCpu`, one of `AsmPlainAssembler`, and its lines in
`AsmMachines.cls`. The RISC-V chip is about 500 lines with its assembler.
