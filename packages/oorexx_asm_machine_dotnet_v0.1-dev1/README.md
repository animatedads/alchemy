# oorexx_asm_machine_dotnet v0.1-dev1

The .NET flavour of `oorexx_asm_machine`: the Common Intermediate Language (CIL, ECMA-335) as one more chip.

Architecture: Tom Dyer. Code: Claude (Fable 5.2). This text: Claude (Fable 5.2). 30 December 2026.

## What it is

`oorexx_asm_machine` joins one CPU module, one memory module and one environment module, and keeps a tape so that every
step can be taken back. Its core knows no chip. This package is a chip that stands **beside** that package and changes
nothing in it:

| here | is | of oorexx_asm_machine |
|---|---|---|
| `isa/cil.isa` | the published instruction set, 219 instructions | read by `InstructionSet` |
| `CilCpu` | the chip: decode from the published set, execute after ECMA-335 Partition III | an `AsmCpu` |
| `CilHeap` | the managed heap: objects by number | an `AsmModule`, on the same tape |
| `CilConsole` | the surroundings: a small part of the base class library | an `AsmEnvironment` |
| `CilAssembler` | source in the notation of ilasm -> a program | makes an `AsmProgram` |
| `DotNetMachines` | the catalogue of this flavour | uses `AsmMachine` and `PagedMemory` |

It needs `src` of `oorexx_asm_machine` (0.1-dev68 was used) on `REXX_PATH`, and nothing else.

## Use

    REXX_PATH=$PWD/src:../oorexx_asm_machine_v0.1-dev68/src
    rexx cil.rex run examples/factorial.il
    rexx cil.rex run examples/guess.il --input '50\n75\n62\n'
    rexx cil.rex run examples/primes.il --trace
    rexx cil.rex list examples/hello.il
    rexx cil.rex isa ldc.i4.s
    rexx cil.rex modelled

In ooRexx:

    machine=.DotNetMachines~build(source)      -- source: the lines of an .il file
    machine~run                                -- RETURNED, EXITED or REFUSED
    say machine~environment~output
    machine~step; machine~back; machine~forward; machine~goTo(n)
    say machine~fault~string machine~fault~hint

## What dev1 does

- **The published set.** All 219 instructions of Partition III are in `isa/cil.isa` with their opcode, the kind of
  their operand and what they take from and leave on the stack. The assembler writes from it and the chip reads from it.
- **Modelled when it runs** (169 of 219, `rexx cil.rex modelled` lists the rest): constants, arguments and local
  variables, the evaluation stack, all integer arithmetic on int32, int64 and native int with its unsigned and checked
  forms, shifts, conversions, comparisons, every branch and `switch`, `call` and `ret` between methods of the program,
  `tail.`, managed pointers to arguments and local variables (`ldloca`, `ldarga`, `ldind`, `stind`, a parameter of type
  `int32&`), `ldstr`, arrays of integers, of bool, of char and of references (`newarr`, `ldlen`, `ldelem`, `stelem`),
  `call` and `callvirt` of the methods of the base library that `CilConsole` has, the prefixes and where they may stand.
- **Taken back.** Everything is state of a module and changes through `set()`: the stack, the frames, the local
  variables, the objects of the heap, what was printed, a prefix that waits. A step back removes the object that the
  step made and the line that it wrote.
- **Refused by name, never guessed.** `NOT_MODELLED` for what is published and not done yet. `UNDEFINED_RESULT` where the
  standard leaves a result unspecified (a shift by 32 or more). `STACK_UNDERFLOW`, `STACK_OVERFLOW` (deeper than
  `.maxstack`), `BAD_RETURN`, `BAD_BRANCH` (out of the method, or into the middle of an instruction), `BAD_STACK_TYPES`,
  `UNINITIALISED` (a local variable without `.locals init`), `DANGLING_POINTER`, `BAD_PREFIX`, `FELL_OFF_METHOD`.
- **Exceptions of the CLI.** `System.DivideByZeroException`, `OverflowException`, `IndexOutOfRangeException`,
  `NullReferenceException`, `StackOverflowException` and those of the base library are thrown where the standard says.
  No handler is modelled yet, so each ends the run as `UNHANDLED_EXCEPTION` and names the exception.

## Not in dev1

Floating point. Objects of the classes of a program (`newobj`, fields, `callvirt` of a method of the program), static
fields, value types, boxing, generics. Exception blocks (`.try`, `throw`, `leave`, `endfinally`). `localloc` and
unmanaged pointers. `calli`, `ldftn`, `ldtoken`. Reading a compiled assembly (.dll, .exe): the PE file and its metadata
tables are the next release. A garbage collector: an object stays. Freezing a machine (`AsmState`) with a heap.

## Evidence

`sh run_tests.sh [opcode.def [dotnet-root]]`

| what | against | result |
|---|---|---|
| `tests/test_cil.rex`: 165 checks | this package | 165 pass |
| `tests/witness/opcodes.rex`: name, opcode, kind of operand and stack use of all 219 instructions | `opcode.def` of the .NET runtime (dotnet/runtime, MIT) | 0 unexplained, 2 explained |
| `tests/witness/real_dotnet.rex` A: the 67 programs of `tests/answers.txt` | ilasm 8.0.0 and the .NET runtime 8.0.34 | 0 differences |
| B: the 16 programs of `tests/exceptions.txt` end with the same exception | the same | 0 differences |
| C: random operations on int32 and int64, 600 (seed 1), 2500 (seed 2), 2500 (seed 3) | the same | 0 differences |
| D: the bytes of every method of 6 programs as `CilAssembler` writes them | the files that ilasm writes | all found |
| `rexx_pitfalls.rex` of Boston Crab 0.94 (P1 to P5) on all 10 ooRexx files | | none |

The two explained differences of the table: `no.` (FE 19) is in ECMA-335 III.2.2 and the .NET runtime does not have it;
the alignment of `unaligned.` is an unsigned int8 and the witness has no name for that kind.

One difference from the standard, taken from the runtime: the smallest integer divided by -1 is
`System.OverflowException`. ECMA-335 III.3.31 names `ArithmeticException`; an `OverflowException` is one.

The table was written from knowledge of ECMA-335 and held against the runtime's table. The text of the standard itself
was not read in this session.

Run on ooRexx 5.4.0 built from the GitHub mirror on 30 December 2026. Not run on 5.3.0 r13196 or r13762, and not in
Autobuild. `CATCH` and `FINALLY` are not used.

## The witnesses are not shipped

    curl -o opcode.def https://raw.githubusercontent.com/dotnet/runtime/main/src/coreclr/inc/opcode.def

A folder with ilasm and the runtime, from NuGet (no installer, no root):

    for p in runtime.linux-x64.microsoft.netcore.ilasm/8.0.0 runtime.linux-x64.microsoft.netcore.dotnethost/8.0.34 \
             runtime.linux-x64.microsoft.netcore.dotnethostresolver/8.0.34 runtime.linux-x64.microsoft.netcore.dotnethostpolicy/8.0.34 \
             microsoft.netcore.app.runtime.linux-x64/8.0.34; do
      n=${p%/*}; v=${p#*/}; curl -o $n.zip https://api.nuget.org/v3-flatcontainer/$n/$v/$n.$v.nupkg; mkdir $n; (cd $n; unzip -q ../$n.zip)
    done
    D=$PWD/dotnet; V=8.0.34; mkdir -p $D/host/fxr/$V $D/shared/Microsoft.NETCore.App/$V
    cp runtime.linux-x64.microsoft.netcore.dotnethost/runtimes/linux-x64/native/dotnet runtime.linux-x64.microsoft.netcore.ilasm/runtimes/linux-x64/native/ilasm $D/
    cp runtime.linux-x64.microsoft.netcore.dotnethostresolver/runtimes/linux-x64/native/libhostfxr.so $D/host/fxr/$V/
    cp runtime.linux-x64.microsoft.netcore.dotnethostpolicy/runtimes/linux-x64/native/libhostpolicy.so $D/shared/Microsoft.NETCore.App/$V/
    cp microsoft.netcore.app.runtime.linux-x64/runtimes/linux-x64/lib/net8.0/* microsoft.netcore.app.runtime.linux-x64/runtimes/linux-x64/native/* $D/shared/Microsoft.NETCore.App/$V/
    chmod +x $D/dotnet $D/ilasm
    sh run_tests.sh opcode.def $D

## How to go on

`RECOVERY_dev1.md` says where the work stands and what comes next. Requests go to the lane `rexxmas-dotnet`.
The sphere is `oorexx-asm-machine-dotnet`.
