# oorexx_asm_machine_dotnet v0.1-dev5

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
| `CilImage` | a compiled assembly (.dll, .exe) -> the same program (dev2) | makes an `AsmProgram` |
| `DotNetMachines` | the catalogue of this flavour | uses `AsmMachine` and `PagedMemory` |

It needs `src` of `oorexx_asm_machine` (0.1-dev68 was used) on `REXX_PATH`, and nothing else.

## Use

    REXX_PATH=$PWD/src:../oorexx_asm_machine_v0.1-dev68/src
    rexx cil.rex run examples/factorial.il
    rexx cil.rex run examples/guess.il --input '50\n75\n62\n'
    rexx cil.rex run examples/primes.il --trace
    rexx cil.rex run tests/assemblies/csharp2.dll --input 'tom\n'
    rexx cil.rex list tests/assemblies/csharp1.dll
    rexx cil.rex list examples/hello.il
    rexx cil.rex isa ldc.i4.s
    rexx cil.rex modelled

In ooRexx:

    machine=.DotNetMachines~build(source)      -- source: the lines of an .il file
    machine=.DotNetMachines~load(path)         -- a file: a compiled assembly (it begins with MZ) or a source
    machine~run                                -- RETURNED, EXITED or REFUSED
    say machine~environment~output
    machine~step; machine~back; machine~forward; machine~goTo(n)
    say machine~fault~string machine~fault~hint

## What dev5 adds

- **Exceptions.** `throw`, `rethrow`, `leave`, `endfinally`, `endfilter` and the exception clauses of a method: catch by
  class, filter, finally, fault. The two passes of ECMA-335 I.12.4.2: the search for the handler upward through the
  methods that are running (a filter is asked by running it), then the finally and fault blocks on the way, the
  innermost first, and the frames between are left. All of it is state on the tape: a step back from inside a handler
  is back before the throw.
- **What the chip itself throws is an object now**: division by zero, overflow, a null reference, an index out of range,
  a failed cast. A program catches it and reads its `Message`, which is the text of the .NET runtime.
- **The exception classes of the base library**: `Exception`, `SystemException`, `ArgumentException`,
  `ArgumentNullException`, `InvalidOperationException` and 15 more, with their constructors, `Message` and
  `InnerException`. A program's own exception classes come from them.
- **An exception that no handler takes** ends the run as before, and as on the runtime no finally block runs for it.
- **In source too:** `.try { } catch Type { } finally { }` in the assembler; `examples/safe.il`.
- `tests/assemblies/csharp5.cs`: 18 kinds of exception caught and their messages printed, nested try blocks, a filter
  (`when`), `throw;`, `finally` with `continue`, a class of its own. The chip prints what the .NET runtime prints.
- 188 of 219 instructions are modelled. The 31 that are not: floating point (13), value types and blocks of memory
  (`ldobj`, `stobj`, `cpobj`, `initobj`, `unbox`, `sizeof`, `cpblk`, `initblk`, `localloc`), pointers to methods
  (`ldftn`, `ldvirtftn`, `calli`, `jmp`), typed references and `arglist`.

## What dev4 adds

- **Objects of the classes of a program.** `newobj` and constructors, fields (`ldfld`, `stfld`, `ldflda`), static fields
  (`ldsfld`, `stsfld`, `ldsflda`), the initializer of a class (`.cctor`) run once before the first use, `callvirt` with the
  method of the class of the object (overrides, `newslot`, methods of an interface), `isinst` and `castclass`.
- **Boxes.** `box` and `unbox.any` of integers, bool and char.
- **Text from values**, as C# writes `"n = " + n`: `ToString()` of the integer types, bool, char and of any object;
  `String.Concat` of objects and of arrays; `Console.WriteLine(object)`. Where the surroundings make a text of an object
  of the program, its own `ToString` runs first, as a method of the program on the tape.
- **In source too.** The assembler reads `.class ... extends ... implements ...`, `.field`, virtual and abstract methods,
  `.ctor` and `.cctor`. `examples/shapes.il` runs here and on the .NET runtime with the same output.
- `tests/assemblies/csharp4.cs`: an interface, an abstract class, overrides, properties, static fields, a `foreach`,
  `is`, `as`, a cast, a box. The chip prints what the .NET runtime prints.
- 182 of 219 instructions are modelled.

## What dev3 adds

- **The chip is a processor of the Windows machines of Steel Cage.** `oorexx_steel_cage_machines` 0.1-dev25 gave them a
  program door. `src/SteelCageDotNet.cls` has `WinDotNetDoor`, which plugs in with one line:
  `machine~world~programs = .WinDotNetDoor~new`. Then `C:\tools\app.exe one two` typed at the virtual PowerShell runs a
  real .NET program: its output goes down the pipeline, what `Main` returns is `$LASTEXITCODE`, and an exception that no
  handler takes writes the runtime's first line to the error stream and ends with -532462766, as on Windows.
  A program that is not .NET, and a library, go on to the plain refusal of the machine.
- **Arguments.** `Main(string[] args)` gets them: `rexx cil.rex run p.dll -- one two`, or the last argument of `build`,
  `load` and `image`.
- **For a host:** `.DotNetMachines~runProgram(bytes, arguments, input, limit)` gives status, output, exit code, and for an
  unhandled exception its name and the line the .NET runtime writes.
- `String.op_Equality` and `op_Inequality` (`a == "text"` in C#).

## What dev2 adds

- **Compiled assemblies.** `CilImage` reads a PE file as ECMA-335 Partition II describes it: the headers and sections,
  the CLI header, the metadata root and its streams, all 38 tables of II.22 with their index widths, signatures,
  method bodies with the tiny and the fat header, the signature of local variables, the #US heap, the data of fields.
  It gives the same program as the assembler. A method lies in memory at its relative virtual address.
- **Programs of the C# compiler run.** `tests/assemblies/csharp1.cs` and `csharp2.cs` were compiled by Microsoft's C#
  compiler; the chip prints what the .NET runtime prints for them and ends with the same exit code.
- **For that:** `ldelema` (a pointer to an element of an array, `ref v[j]`), `ldtoken` of a field with data and
  `RuntimeHelpers.InitializeArray` (`int[] v = { 9, 3, 7 }`), `String.get_Chars` (`s[i]`), `Object..ctor`.
- 171 of 219 instructions are modelled.

## What dev1 does

- **The published set.** All 219 instructions of Partition III are in `isa/cil.isa` with their opcode, the kind of
  their operand and what they take from and leave on the stack. The assembler writes from it and the chip reads from it.
- **Modelled when it runs** (169 of 219 in dev1, `rexx cil.rex modelled` lists the rest): constants, arguments and local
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

## Not yet

Floating point. Value types of a program (struct, enum), generics, delegates. An explicit implementation of an interface.
`string.Format` and interpolated text. Objects of classes of other assemblies (collections, exceptions). Exception blocks (`.try`, `throw`, `leave`, `endfinally`). `localloc` and
unmanaged pointers. `calli`, `ldftn`, `ldtoken` of a type or a method. What a C# program most often
needs next: `List<T>` and the other collections (generics), structs and enums, floating point.
The text of an exception as `ToString` gives it has its class and its message here; the runtime adds the lines of a
stack trace. A class whose initializer throws is not marked as failed (`TypeInitializationException`).
The assembler does not write a PE file. A garbage collector: an object stays. Freezing a machine (`AsmState`) with a heap.

## Evidence

`sh run_tests.sh [opcode.def [dotnet-root]]`

| what | against | result |
|---|---|---|
| `tests/test_cil.rex`: 230 checks | this package | 230 pass |
| `tests/test_image.rex`: 52 checks on 13 assemblies that ilasm and the C# compiler wrote | their output on the .NET runtime | 52 pass |
| `tests/test_door.rex`: 17 checks, the chip plugged into a Windows machine | `PsShell.cls` of oorexx_steel_cage_machines 0.1-dev28, as it is | 17 pass |
| `tests/witness/opcodes.rex`: name, opcode, kind of operand and stack use of all 219 instructions | `opcode.def` of the .NET runtime (dotnet/runtime, MIT) | 0 unexplained, 2 explained |
| `tests/witness/real_dotnet.rex` A: the 92 programs of `tests/answers.txt` | ilasm 8.0.0 and the .NET runtime 8.0.34 | 0 differences |
| B: the 22 programs of `tests/exceptions.txt` end with the same exception | the same | 0 differences |
| C: random operations on int32 and int64, 600 (seed 1), 2500 (seed 2), 2500 (seed 3) | the same | 0 differences |
| D: the bytes of every method of 8 programs as `CilAssembler` writes them | the files that ilasm writes | all found |
| E: the 8 assemblies that ilasm writes there, read by `CilImage` and run | what the runtime printed | 0 differences |
| `rexx_pitfalls.rex` of Boston Crab 0.94 (P1 to P5) on all 14 ooRexx files | | none |

The two explained differences of the table: `no.` (FE 19) is in ECMA-335 III.2.2 and the .NET runtime does not have it;
the alignment of `unaligned.` is an unsigned int8 and the witness has no name for that kind.

One place where the runtime and the standard part, and the chip stays with the standard: `box unsigned int8` of 300
followed at once by `unbox.any` gives 300 on the .NET runtime (its compiler takes the pair away) and 44 here (III.1.6).
No compiler of a language writes that without `conv.u1`, and then both give 44. `tests/answers.txt` says so.

The initializer of a class with `beforefieldinit` runs here at the first use of one of its static fields. The standard
lets a runtime run it earlier; a program whose initializer writes to the console can show the difference.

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

The C# compiler came from NuGet too: `Microsoft.Net.Compilers.Toolset` 4.8.0 (`tasks/netcore/bincore/csc.dll`, run
with `dotnet`) and the reference assemblies of `Microsoft.NETCore.App.Ref` 8.0.0:

    dotnet csc.dll -nologo -noconfig -nostdlib -optimize+ -r:System.Runtime.dll -r:System.Console.dll -out:p.dll p.cs

`RECOVERY_dev5.md` says where the work stands and what comes next. Requests go to the lane `rexxmas-dotnet`.
The sphere is `oorexx-asm-machine-dotnet`.
