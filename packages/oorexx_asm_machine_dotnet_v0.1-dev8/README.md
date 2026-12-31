# oorexx_asm_machine_dotnet v0.1-dev8

The .NET flavour of `oorexx_asm_machine`: the Common Intermediate Language (CIL, ECMA-335) as one more chip.

Architecture: Tom Dyer. Code: Claude (Fable 5.2). This text: Claude (Fable 5.2). 31 December 2026.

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
| `CilCollections` | `List<T>`, `Dictionary<K,V>`, texts with holes (dev6) | used by `CilConsole`; its state is in `CilHeap` |
| `CilFloat` | float32 and float64: what the CLI needs beyond arithmetic (dev7) | uses `AsmFloat` as it is, not copied |
| `CilNumbers` | `Math`, `Double`, `Convert`, `TryParse`, the formats F N D X (dev7) | used by `CilConsole` |
| `CilAssembler` | source in the notation of ilasm -> a program | makes an `AsmProgram` |
| `CilImage` | a compiled assembly (.dll, .exe) -> the same program (dev2) | makes an `AsmProgram` |
| `DotNetMachines` | the catalogue of this flavour | uses `AsmMachine` and `PagedMemory` |

It needs `src` of `oorexx_asm_machine` on `REXX_PATH` (0.1-dev71 was used; 0.1-dev68 works too), and nothing else.

## Use

    REXX_PATH=$PWD/src:../oorexx_asm_machine_v0.1-dev71/src
    rexx cil.rex run examples/factorial.il
    rexx cil.rex run examples/guess.il --input '50\n75\n62\n'
    rexx cil.rex run examples/primes.il --trace
    rexx cil.rex run tests/assemblies/csharp2.dll --input 'tom\n'
    rexx cil.rex run tests/assemblies/csharp6.dll
    rexx cil.rex run examples/points.il
    rexx cil.rex run examples/circle.il
    rexx cil.rex run tests/assemblies/csharp9.dll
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

## What dev8 adds: nothing that can be laid down is refused

Until dev7 the chip refused what ECMA-335 leaves open. That mixed up two things: "the standard does not say" and
"it cannot be said". From dev8 every behaviour is in one of four classes (after a note of ChatGPT that Tom Dyer
passed on, 31 December 2026):

| class | meaning | here |
|---|---|---|
| Exact | one answer; the chip must give what the reference runtime gives | arithmetic, text of numbers, exceptions, collections, shifts, the name of an enum value |
| Personality-dependent | each .NET runtime lays it down, and they differ; the chip gives what the runtime it is run as gives | a cast of a float to an integer that cannot hold it |
| Permitted variation | several answers are valid and the chip gives one, said in the documents | `Array.Empty<T>()` is a new array each time; `beforefieldinit` |
| Unimplemented | not written yet; refused by name (`NOT_MODELLED`) | `decimal`, `DateTime`, delegates, `Math.Pow` and the like, and the rest of "Not yet" |

- **The runtime personality.** A program is run as a .NET runtime: 8, 9, 10 or 11. Without a choice it is the runtime
  the assembly was made for (the version of `System.Runtime` it refers to); source is run as .NET 8.
  `rexx cil.rex run p.dll --runtime 11`, `.DotNetMachines~runtime = 11`, the last argument of `runProgram`, or
  `machine~program~runtime = 11`. `runProgram` says which it was: `r["runtime"]` is `net8-x64`, `net9`, `net10`, `net11`.
- **A cast of a `double` or `float` that does not fit** is what that runtime gives, measured on .NET 8.0.34, 9.0.23,
  10.0.16 and 11.0.1 (`tests/assemblies/csharp11.cs`, one file of results for each):

  | | `(int)3e9` | `(uint)-3.99` | `(byte)300.7` | `(int)NaN` |
  |---|---|---|---|---|
  | .NET 8 on x64: what the processor gives | -2147483648 | 4294967293 | 44 | -2147483648 |
  | .NET 9 and 10: int, uint, long, ulong stop at their ends | 2147483647 | 0 | 44 | 0 |
  | .NET 11: the small types stop at their ends too | 2147483647 | 0 | 255 | 0 |

  `conv.ovf` throws `OverflowException` on all of them, as before.
- **A shift by the width of the value or more** takes the amount modulo the width, as the runtime does (all four).
- **An enum value that several names have** is written with the name the runtime writes. That name looks arbitrary
  and is not: the runtime sorts the names by value with a sort that does not keep equal values in order, and then
  takes the first for up to 32 names, searches by halves for more, and takes the last for `[Flags]`.
  `CilProgram~enumSorted` does the same sort. 47 enums with 2 to 100 names print the same 54 lines on the chip and
  on all four runtimes (`csharp12.cs`).
- The text of `nint` and `nuint`.
- No `UNDEFINED_RESULT` is left in the chip.

Still to come from the same note, in this order: `Math.Pow`, `Sin`, `Log`, `Exp` as correctly rounded results (one
defined answer, computed in ooRexx's own arithmetic), with a count of how often the host runtime differs in the last
bit; `decimal` on Rexx decimal arithmetic; `DateTime` with the clock of the machine it runs in; `Enum.Parse`,
`HasFlag`, `GetType`.

## What dev7 adds

- **Floating point.** `float` and `double` of C#: the 14 instructions that waited (`ldc.r4`, `ldc.r8`, `conv.r4`,
  `conv.r8`, `conv.r.un`, `ckfinite`, `ldind`, `stind`, `ldelem` and `stelem` of r4 and r8), and floats in `add`,
  `sub`, `mul`, `div`, `rem`, `neg`, every comparison and branch, `conv` to the integers, `box`, arrays, fields.
  A float is its IEEE 754 bit pattern. The arithmetic is `AsmFloat.cls` of `oorexx_asm_machine`, required as it is
  and not copied; `CilFloat.cls` adds what the CLI needs beyond it. Exact to the last bit: 10,000 random operations
  on bit patterns (NaN, infinities, zeros, denormals among them) print the same on the chip and on the .NET runtime.
- **What was measured on the runtime first, and is not what the standard alone says:**
  two `float32` are added as `float32` (16777216f + 1f is 16777216); `ckfinite` throws `OverflowException`;
  the text of a float is the shortest that gives it back, written plain when at most 17 digits (float32: 9) stand
  before the point and at most 3 zeros behind it, else as `1.5E+17`; of two shortest texts that are as near, the one
  with the even last digit; `-0` is written `-0`; the `F` format rounds the exact value, a tie to the even digit
  (`0.125.ToString("F2")` is `0.12`, `2.5.ToString("F0")` is `2`).
- **`conv` of a float that does not fit the integer** was `UNDEFINED_RESULT` in dev7; from dev8 it is what the
  runtime it is run as gives (see above). `conv.ovf` throws `OverflowException`, as the runtime does.
- **The base library for numbers** (`CilNumbers.cls`): `Math.Sqrt`, `Abs`, `Floor`, `Ceiling`, `Truncate`, `Round`,
  `Max`, `Min`, `Sign`; `double.Parse`, `TryParse`, `IsNaN`, `IsInfinity`, `Equals`; `int.TryParse`, `long.Parse`,
  `long.TryParse`; `Convert.ToInt32(double)`, `ToDouble`, `ToInt32(string)`; `ToString("F2")`, `"N2"`, `"D5"`, `"X4"`;
  in a hole a width and a format: `{x,8:F2}`, also in `String.Format`. Lists of floats sort as `Double.CompareTo` says.
- **Refused by name, on purpose:** `Math.Pow`, `Sin`, `Cos`, `Log`, `Exp` and the like. The runtime takes them from
  the C library of the machine, and their last bit is laid down nowhere; a result here would be a guess.
- **The names of enum values.** `Console.WriteLine(Colour.Green)` writes `Green`: the names and values are read from
  the Constant table of the assembly, `[Flags]` from its attributes. A value without a name is its number; a
  `[Flags]` value is its names (`Read, Exec`). Enums as keys of a dictionary. One case is refused by name: a value
  that two names have, because the runtime does not lay down which it writes. (From dev8 it is written as the
  runtime writes it.)
- **In source too:** `ldc.r8 2.5`, `float64`, `float32`; `examples/circle.il`.
- `tests/assemblies/csharp9.cs`: 138 lines of output, the same on the chip and on the .NET runtime.
  `csharp10.cs` runs one case at the edge per argument: 18 are refused by name, 2 give what the runtime gives.
- 206 of 219 instructions are modelled. The 13 that are not: `unbox`, `sizeof`, `cpblk`, `initblk`, `localloc`,
  pointers to methods (`ldftn`, `ldvirtftn`, `calli`, `jmp`), typed references and `arglist`.

Numbers are written as the culture without a country writes them (a point, `Infinity`, `NaN`). A Windows machine set
to another culture would write `0,5`; the chip has one culture.

## What dev6 adds

- **Structs.** A value type of a program is a value: `CilStruct`, which never changes. A copy is the same object until
  one of the two is changed, and a change stores a new struct where the old one was, so a struct in a struct, in an
  object, in an array, in a box or in a list goes back on the tape like an integer. Fields through pointers (`ldflda` on
  a pointer to a struct is a place inside it), `newobj` of a struct, methods that get a pointer to the value, a struct by
  value and by `ref`, `initobj`, `ldobj`, `stobj`, `cpobj`, `box`, `unbox.any`, `constrained.`, a struct that has an
  interface. In source too: `examples/points.il`.
- **Enums** of a compiled program, with the integer type they are kept as (`byte`, `int`, `long`): values, comparisons,
  `switch`, arrays, fields, casts.
- **`List<T>`**: `Add`, `Insert`, `RemoveAt`, `Remove`, `Clear`, `Contains`, `IndexOf`, `Count`, the indexer, `Sort` of
  integers and of plain texts, `Reverse`, `ToArray`, `foreach`. **`Dictionary<K,V>`** with keys that are integers, char,
  bool or string: `Add`, the indexer, `ContainsKey`, `TryGetValue`, `Remove`, `Clear`, `Count`, `foreach` over
  `KeyValuePair<K,V>`. They are kept by the surroundings, and what they hold is state of the heap on the tape.
  Read from the output of the .NET runtime, not assumed: the text of every exception, the order of a dictionary after
  `Remove` (the slot freed last is used first), and which changes end a running `foreach` (for a list every change, also
  `list[i] = v`, `Sort` and `Clear`; for a dictionary a new key, and not `Remove`, `Clear` or a new value for a key).
- **Texts with holes.** `$"{count} items"` of C# (`DefaultInterpolatedStringHandler`) and `String.Format` with `{0}`
  holes. `Array.Empty<T>()`.
- **Generic names are read** from an assembly: `List`1<int32>`, a `MethodSpec`, the type arguments. Generic classes and
  methods *of a program* are still refused by name.
- `tests/assemblies/csharp6.cs` and `csharp7.cs`: 55 lines of output, the same on the chip and on the .NET runtime.
  `csharp8.cs` runs one case at the edge per argument: 9 are refused by name, 2 give what the runtime gives.
- 192 of 219 instructions are modelled. The 27 that are not: floating point (14 with `ckfinite`), `unbox`, `sizeof`,
  `cpblk`, `initblk`, `localloc`, pointers to methods (`ldftn`, `ldvirtftn`, `calli`, `jmp`), typed references and
  `arglist`.

Limits of dev6, each refused by name when a program reaches it (the text of an enum value and a hole with a width
or a format came in dev7): `Sort` of texts with anything but a-z and 0-9 (the runtime sorts by the culture of the machine); a hole
with a width or a format (`{0,5}`, `{0:X}`); dictionary keys of other types; `Contains` on objects with their own
`Equals`; collections through their interfaces (`IEnumerable<T>`), `AddRange`, `Keys`, `Values`, LINQ; enums in source.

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

`decimal` and `DateTime`. Generic classes and methods of a program, delegates and lambdas, LINQ. An explicit
implementation of an interface. `Math.Pow` and the other functions of the C library. Formats other than F, N, D, X.
`Enum.Parse`, `HasFlag`, `GetType`. Collections other than `List<T>` and `Dictionary<K,V>`, and those two through
their interfaces. `localloc` and unmanaged pointers. `calli`, `ldftn`, `ldtoken` of a type or a method. What a C#
program most often needs next: `decimal` and `DateTime`, delegates, `StringBuilder`, more of `String`.
Asked for on 31 December 2026: `SqlConnection` and the other classes of SqlClient, against a T-SQL personality of
NoSQLServer (REQ-00017471); it comes after this release.
The text of an exception as `ToString` gives it has its class and its message here; the runtime adds the lines of a
stack trace. A class whose initializer throws is not marked as failed (`TypeInitializationException`).
The assembler does not write a PE file. A garbage collector: an object stays. Freezing a machine (`AsmState`) with a heap.

## Evidence

`sh run_tests.sh [opcode.def [dotnet-root]]`

| what | against | result |
|---|---|---|
| `tests/test_cil.rex`: 339 checks | this package | 339 pass |
| `tests/test_image.rex`: 105 checks on 22 assemblies that ilasm and the C# compiler wrote | their output on the .NET runtime | 105 pass |
| `tests/test_door.rex`: 23 checks, the chip plugged into a Windows machine | `PsShell.cls` of oorexx_steel_cage_machines 0.1-dev31, as it is | 23 pass |
| `tests/witness/opcodes.rex`: name, opcode, kind of operand and stack use of all 219 instructions | `opcode.def` of the .NET runtime (dotnet/runtime, MIT) | 0 unexplained, 2 explained |
| `tests/witness/real_dotnet.rex` A: the 153 programs of `tests/answers.txt` | ilasm 8.0.0 and the .NET runtimes 8.0.34, 9.0.23, 10.0.16, 11.0.1, each in turn | 0 differences |
| B: the 29 programs of `tests/exceptions.txt` end with the same exception | the same | 0 differences |
| C: random operations on int32 and int64, shifts beyond the width among them: 2500 on each of the four runtimes | the same | 0 differences |
| F: random operations on float32 and float64 given as bit patterns, casts to every integer type among them, in range or not: 2500 on each of the four runtimes | the same | 0 differences |
| D: the bytes of every method of 10 programs as `CilAssembler` writes them, and of the random programs | the files that ilasm writes | all found |
| E: the 10 assemblies that ilasm writes there, read by `CilImage` and run | what the runtime printed | 0 differences |
| mutation: 7 defects planted one at a time in the dev7 code (a tie in the text of a float, a tie in text to float, a tie in the F format, NaN in the .un comparisons, float32 kept as float64, the order of [Flags] names, Math.Max of the two zeros; one more was no defect) | the suite | each of the 7 caught |
| mutation: 4 defects planted one at a time in the dev6 code (slot order, a change that must end a foreach, a struct changed in place, a struct constructor that starts from an old value) | the suite | each caught |
| mutation: 6 defects planted one at a time in the dev8 code (the sort of enum names by signed values, the search by halves from 17 names, three names sorted by insertion, .NET 9 small casts, .NET 8 negative to ulong, a negative shift amount) | the suite | each of the 6 caught |
| `rexx_pitfalls.rex` of Boston Crab 0.94 (P1 to P5) on all 17 ooRexx files | | none |

The two explained differences of the table: `no.` (FE 19) is in ECMA-335 III.2.2 and the .NET runtime does not have it;
the alignment of `unaligned.` is an unsigned int8 and the witness has no name for that kind.

One place where the runtime and the standard part, and the chip stays with the standard: `box unsigned int8` of 300
followed at once by `unbox.any` gives 300 on the .NET runtime (its compiler takes the pair away) and 44 here (III.1.6).
No compiler of a language writes that without `conv.u1`, and then both give 44. `tests/answers.txt` says so.

The initializer of a class with `beforefieldinit` runs here at the first use of one of its static fields. The standard
lets a runtime run it earlier; a program whose initializer writes to the console can show the difference.

What part F of the witness found, and the fix: the chip wrote 460384.87 for a float32 that the runtime writes as
460384.88 (two shortest texts, as near as each other: the runtime takes the even digit); and ilasm writes the four
bytes of a signalling NaN after `ldc.r4` as a quiet NaN, which `CilAssembler` now does too.

The mutation that was no defect: float32 arithmetic done in float64 and cut to float32 afterwards. For + - * / that
gives the same bits as float32 arithmetic (a float64 has more than twice the bits), so no test can tell them apart.

One difference from the standard, taken from the runtime: the smallest integer divided by -1 is
`System.OverflowException`. ECMA-335 III.3.31 names `ArithmeticException`; an `OverflowException` is one.

The table was written from knowledge of ECMA-335 and held against the runtime's table. The text of the standard itself
was not read in this session.

`Array.Empty<T>()` gives a new array at each call here; the runtime gives the same one each time. A program that
compares two of them with `ReferenceEquals` can show the difference.

Run on ooRexx 5.4.0 built from the GitHub mirror on 30 December 2026. Not run on 5.3.0 r13196 or r13762, and not in
Autobuild. `CATCH` and `FINALLY` are not used.

## The witnesses are not shipped

    curl -o opcode.def https://raw.githubusercontent.com/dotnet/runtime/main/src/coreclr/inc/opcode.def

The comparison runs against one runtime at a time: `rexx tests/witness/real_dotnet.rex ROOT WORK COUNT SEED MAJOR`,
MAJOR 8 to 11. The runtimes 9, 10 and 11 are the packages `microsoft.netcore.app.runtime.linux-x64` 9.0.23, 10.0.16
and 11.0.1 from NuGet, each put in `shared/Microsoft.NETCore.App/VERSION` of a second root, with `libhostfxr.so` of
11.0.1 in `host/fxr/11.0.1` and the `dotnet` and `ilasm` of the first root.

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

(`-r:System.Collections.dll` too for `List<T>` and `Dictionary<K,V>`.)

`RECOVERY_dev8.md` says where the work stands and what comes next. Requests go to the lane `rexxmas-dotnet`.
The sphere is `oorexx-asm-machine-dotnet`.
