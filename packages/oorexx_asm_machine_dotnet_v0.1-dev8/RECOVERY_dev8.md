# Recovery notes, oorexx_asm_machine_dotnet 0.1-dev8

Architecture: Tom Dyer. Code and these notes: Claude (Fable 5.2). 31 December 2026.

## The order

Tom Dyer, 30 December 2026: a .NET CLR that runs CIL (ECMA-335). "Use the same technique as the ASM thread for this."
"A bit of both": CIL from source text and from compiled assemblies. "As ASM is under active dev, you keep your classes
along side. We plug them in as the .net flavour." "It's already designed with this in mind."
ooRexx: no CATCH and no FINALLY, because most installs do not have them.

So: a package of its own beside oorexx_asm_machine. Nothing in oorexx_asm_machine is changed and nothing is asked of its
lane (rexxmas-asm). The model is the toy chip at the end of tests/test_machine.rex of that package, at full size.

## Where it stands

dev1 (in git, commit 37faf640): the published set, the chip for integers, branches, calls, pointers to variables,
strings and arrays, the assembler for ilasm source, the surroundings with the console, the suite, three witnesses.

dev2: CilImage reads a compiled assembly and gives the same CilProgram. Two programs that the C# compiler wrote run and
print what the .NET runtime prints. Added for them: ldelema, ldtoken of a field with data, InitializeArray, get_Chars.
README.md has the numbers. In git: commit 0a16ea4c.

dev3: Tom Dyer passed on the update of the lane steel-cage-machines of 30 December 2026, 22:45 UTC: its Windows machines
have a program door, and a processor plugs in with one subclass (REQ-00017313, sent to rexxmas-asm; the .NET processor is
this lane, rexxmas-dotnet). src/SteelCageDotNet.cls is that subclass. Added for it: the arguments of a program,
runProgram for a host, the runtime's line for an unhandled exception, String.op_Equality.

In git: dev3 is commit 0cd30958. The lane steel-cage-machines was told (REQ-00017343).

dev4: objects of the classes of a program, static fields and class initializers, callvirt by the class of the object,
isinst, castclass, box, unbox.any, ToString and text joined with values; classes in the assembler. csharp4.cs runs.

In git: dev4 is commit 9d6d8c56. Tom Dyer said on 31 December 2026 that later versions of this package are pushed when
their checks pass, without asking again.

dev5: exceptions. throw, rethrow, leave, endfinally, endfilter; the clauses of a method from an assembly and from
.try blocks in source; the exception classes of the base library; what the chip throws is an object with the runtime's
Message. csharp5.cs runs.

In git: dev5 is commit bb1db81e.

dev6: structs and enums of a program; List<T> and Dictionary<K,V> in the surroundings (CilCollections.cls); texts
with holes and String.Format; structs in the assembler (examples/points.il). csharp6.cs and csharp7.cs run;
csharp8.cs has the cases at the edge.

In git: dev6 is commit e69202b7.

dev7: floating point (CilFloat.cls on AsmFloat.cls of oorexx_asm_machine), the numbers of the base library and the
formats (CilNumbers.cls), the names of enum values. csharp9.cs runs; csharp10.cs has the cases at the edge.

In git: dev7 is commit 05092ce3.

dev8: no refusal of what can be laid down. Four classes (Exact, Personality-dependent, Permitted variation,
Unimplemented); the runtime personality (.NET 8 to 11) for casts that do not fit; shifts modulo the width; the name
of an enum value that several names have. csharp11.cs and csharp12.cs.

## What to know before changing anything

1. Everything kept in the state of a module is immutable (CilValue, CilCell, CilFrame, CilObject). A change makes a new
   object and calls set(). The tape keeps the old object and puts it back. Never change an object that is in the state.
2. The heap is an AsmModule that the AsmMachine does not know. CilCpu overrides "event=" and hands the list of changes
   to the heap, so its changes are on the same tape. A new module of this flavour is joined the same way.
3. A frame gets a number that is never used twice (SERIAL). Arguments and local variables are the keys A.f.n and L.f.n.
   LIVE.f is there while the frame is. A managed pointer names module, key and frame; LIVE.f gone means DANGLING_POINTER.
4. The published set is the authority for opcodes and operands. CilCpu~plan says which method does an instruction.
   An instruction with no plan is OP_NOT_MODELLED: adding one is a line in plan and a method op_...
5. A string literal followed at once by x or b is a hexadecimal or binary literal in ooRexx. "FE"b cost one run here.
   Run tests/rexx_pitfalls.rex of Boston Crab on changed files BEFORE the first test run.
6. tests/answers.txt and tests/exceptions.txt are run by the suite and by the real runtime. A new instruction gets its
   lines there, so its numbers are checked against .NET and not only against this package.

7. CilImage counts offsets in the file from 0, as the standard does; u1, u2, u4 add the 1 that ooRexx needs. Places in
   a signature or a heap are counted from 1 (compressed and typeAt give back the place behind what they read).
8. A new way to test: write C#, compile it with the C# compiler from NuGet (README.md), run it on the runtime and on
   the chip, compare. What the chip refuses names the next thing a real program needs. That is how ldelema, ldtoken and
   get_Chars came into dev2.
9. tests/assemblies/answers.dll is made from tests/answers.txt by ilasm. After a new line in answers.txt run
   tests/witness/real_dotnet.rex with a work folder and copy answers.dll from it.

10. SteelCageDotNet.cls is the only file that needs another package than oorexx_asm_machine (PsShell.cls of
    oorexx_steel_cage_machines). Nothing else here requires it. Its test is skipped, and says so, when that package is
    not beside this one.
11. The door has no standard input and one stream out. An unhandled exception goes to shell~fail, which is the error
    stream of the virtual PowerShell. The lines of a stack trace are not written.
12. The Linux, Apple and AIX machines have the same kind of door (ShellProgramDoor, binary(exec, argv, io, node, kind)).
    A .NET program started there as "dotnet app.dll" is a tool, not a file by its path: machine~addTool("dotnet", tool).
    Not done.

13. An object is a CilObject of type "class Name"; its fields are the heap keys F.n.Class::name, with the class that
    declares the field, so an object has the fields of every class it comes from. A static field is S.Class::name.
14. Two things make the chip enter a method that no call instruction named, and come back to do an instruction again:
    the initializer of a class (initClass: INIT.name is set first, the frame returns to the instruction that needed it),
    and ToString of an object of the program inside a call of the surroundings (PENDING keeps the call and its other
    arguments; the instruction runs again when the text is on the stack). Both are state, so both go back on the tape.
    An instruction that can start an initializer must do so before it takes anything from the stack.
15. A compiler writes one body for methods that are the same. They share an address; methodAt gives the first, and a
    frame knows its own method.
16. The runtime's compiler can differ from the standard where a program does what no language compiler writes (box of a
    value that does not fit). The witness shows it; the case is taken out of tests/answers.txt with the reason written.

17. An exception is handled in two passes that are state (I.12.4.2). search goes upward from the frame that threw and
    stops at the first clause that protects the place and takes the exception; a filter is run in its own frame while
    the frames above still exist (SEARCH), and endfilter goes on. unwindTo then runs the finally and fault blocks,
    the innermost first (FIN says why each runs: UNWIND or LEAVE), leaves the frames between and puts the exception on
    the stack of the handler (HANDLING, for rethrow). leave runs the finally blocks it goes out of in the same way.
18. An instruction that throws ends by a syntax condition that carries a CilThrown; CilCpu~execute takes it and the run
    goes on at the handler. A fault is still a fault. self~throw never comes back to the code that called it.
19. A frame knows the address of the instruction that called it (callSite): that address is asked against the try
    ranges of the caller, not the address behind the call.
20. The texts of the exceptions are in cilDefaultMessage and at the throw; every one was read from the output of the
    .NET runtime (csharp5.cs prints them). A new text is added the same way: let the runtime print it first.
21. ilasm has words that cannot be labels (out). The witness finds them; examples use other names.

22. A struct is a CilValue of kind S that holds a CilStruct (type name, fields by Class::name). It is immutable like
    everything in the state: with() gives a new one. There is no "address of a field": a CilPlace with a parent is a
    place inside a struct, and its put() stores a new struct in the parent (which may itself have a parent). All reads
    and stores through pointers go through CilPlace~get and ~put; nothing else may touch place~module.
23. newobj of a struct: the struct is made in a key of its own (TMP.n, never used twice), the constructor gets a
    pointer to it, and the stack has a value of kind T that names the key. pop turns T into the struct. So the
    constructor fills the value that is on the stack, without a second copy step. thisOfValue does the same for a
    struct that is on the stack or in a box when one of its methods is called.
24. An enum is kept as its integer type wherever a value is kept (signatures: CilImage~typeAt; arrays and initobj:
    CilProgram~storageOf). Only box keeps the name (box valuetype Colour), and a type argument of a generic
    (enumsByName), because there the name decides what the runtime prints.
25. A collection is an object of the heap whose content is the heap key C.n: an array that is never changed. CV.n is
    the version that ends a foreach, CF.n the free slots of a dictionary. An enumerator is a CilStruct that the
    surroundings fill (list or dictionary number, index, version, current); its fields are not values of the program.
    The surroundings know the element types from the name of the class: List`1<int32>.
26. Before a method of the collections is added: write the C# that uses it, also wrong (bad index, missing key, a
    change inside foreach), and let the runtime print. Three things here were not what one would write from memory:
    list[i] = v ends a foreach, Dictionary.Clear does not, and a new value for a key that is there does not.
27. A text the runtime makes by the culture of the machine is not guessed: Sort of texts is refused unless every
    culture agrees (a-z, 0-9).

28. A float is a CilValue of kind R4 or R8 whose v is the bit pattern as a whole number. The stack type F of the
    standard is one of the two: two R4 give an R4, an R4 with an R8 gives an R8. cilStore cuts or widens to the place.
    Never do arithmetic on v with Rexx numbers: go through .CilFloat (AsmFloat) or the routines of CilFloat.cls.
29. CilFloat.cls has ::options digits 2500: the exact value of a float64 has up to 767 digits, and the text and the
    remainder work on exact fractions. A caller needs only digits enough for 20-digit whole numbers (all files have 45).
30. AsmFloat.cls is required, not copied. It is of the lane rexxmas-asm; its NaN rules are those of SSE, which is what
    the .NET runtime runs on x64. If that file changes its public methods (add, subtract, multiply, divide,
    squareRoot, compare, convert), .CilFloat is the one place to follow it.
31. A text of the base library for a number is written only after the runtime printed it: csharp9.cs is the list.
    The witness has a part F: random operations on floats as bit patterns. Run it with other seeds after any change
    to CilFloat.cls: rexx tests/witness/real_dotnet.rex ROOT WORK 2500 SEED. It found two things no reading found.
32. What the C library computes (Pow, Sin, Log) is refused by name and stays refused: no bit of it is laid down.
33. The names of an enum: CilClass~enumNames, from the Constant table (II.22.9); enumFlags from the CustomAttribute
    table. CilProgram~enumText gives the text or .nil (two names for the value: refused by name).
    constrained. on an enum boxes the value first (the type of the prefix is kept in CONSTRAINED).
34. oorexx_steel_cage_machines 0.1-dev31 has .WinProgramDoor~standard = .WinDotNetDoor: one line for every Windows
    machine of the process. tests/test_door.rex checks it when the method is there.

35. "The standard leaves it open" is no reason to refuse. Ask first: do the runtimes agree? Then it is Exact: measure
    and do it. Do they differ? Then it is Personality-dependent: measure each and hang it on CilProgram~runtime.
    UNDEFINED_RESULT is not used any more. NOT_MODELLED means only "not written yet".
36. CilProgram~runtime is the major version of the .NET runtime the program is run as. CilImage sets it from the
    AssemblyRef of System.Runtime; .DotNetMachines~runtime (a class setting, .nil at the start) overrules it for
    every machine made after. One thing depends on it so far: castRule (X64, WIDE, ALL).
37. A second root with the runtimes 9, 10 and 11 is how the personalities were measured (README, "The witnesses are
    not shipped"). real_dotnet.rex takes the major version as its fifth argument and sets the chip to the same.
38. The name of an enum value with several names depends on the sort of the runtime (IntroSort: 2 and 3 by compare
    and swap, up to 16 by insertion, more by quicksort with the middle of three). CilProgram~introSort is that sort
    for keys with items. Its heap-sort fallback is not written: enumSorted gives .nil and the text is refused by name.
    No enum in the tests reaches it. The values are compared without a sign.
39. An unset class attribute of ooRexx gives its own name, not .nil. .DotNetMachines~runtime has a get method that
    sets .nil first; without it every program made from source was run as .NET 11. Found by the suite in dev8.

## Next, in this order

- done in dev4: objects of the classes of a program.
- done in dev5: exception blocks.
- done in dev6: List<T> and Dictionary<K,V> as a model in the surroundings; structs and enums; texts with holes.
- done in dev7: floating point; the names of enum values; formats and widths in holes.
- done in dev8: the four classes; the runtime personality; shifts; enum names with several names.
- dev9: Math.Pow, Sin, Cos, Tan, Log, Log10, Exp and their kin as correctly rounded results in ooRexx arithmetic
  (raise the digits until the rounding is certain; the exact cases first), with a part of the witness that counts
  how often each runtime differs in the last bit. Then System.Decimal on Rexx decimal arithmetic (96 bits, scale 0
  to 28, the rounding and overflow rules of .NET, measured first), System.DateTime as ticks with the clock of the
  machine, Enum.Parse, HasFlag, GetType.
- then: the classes of SqlClient (SqlConnection, SqlCommand, SqlParameter, SqlDataReader, SqlTransaction,
  SqlException) as a model in the surroundings, in a file of its own, against the call contract of REQ-00017471
  (sent to the lane nosqlserver on 31 December 2026; read the answer first). With a stand-in behind the contract
  until a T-SQL personality exists. System.Decimal and System.DateTime are needed for decimal, money and datetime
  columns: ask Tom Dyer which comes first if the answer to the request does not say.
- then: delegates and lambdas (ldftn, ldvirtftn); generic classes and methods of a program; StringBuilder, more of
  String, the collections through their interfaces.

## Open points for Tom Dyer

- The name: package oorexx_asm_machine_dotnet, lane rexxmas-dotnet, sphere oorexx-asm-machine-dotnet. Chosen by Claude.
- oorexx_asm_machine could name this flavour in its own catalogue one day. That is for its lane to decide.
