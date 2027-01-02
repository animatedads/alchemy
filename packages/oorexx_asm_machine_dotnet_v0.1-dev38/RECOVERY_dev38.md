# Recovery notes, oorexx_asm_machine_dotnet 0.1-dev38

Architecture: Tom Dyer. Code and these notes: Claude (Fable 5.2); from point 77: Claude (Sonnet 5.6). 31 December 2026.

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

In git: dev8 is commit 6afc79ab.

dev9: the functions of Math and MathF that have no exact result (Pow, Exp, Log, Sin and 15 more) as correctly rounded
results, in CilMath.cls, on the decimal arithmetic of Rexx. Class: permitted variation; the special cases are Exact.
Part G of the witness; tests/test_math.rex against mpmath and against the special cases of the four runtimes.
csharp13.cs.

In git: dev9 is commit bf61960c.

dev10: System.Decimal (CilDecimal.cls): the arithmetic on whole numbers of Rexx, the part of the base library that is
about decimal, part H of the witness, csharp14.cs. A second thing that depends on the runtime personality: decimal
and float.

In git: dev10 is commit 40eef554.

dev11: System.DateTime and System.TimeSpan (CilDateTime.cls), the clock of the machine, the enums DayOfWeek and
DateTimeKind of the base library, part I of the witness, csharp15.cs.

In git: dev11 is commit 8bf5b06f.

dev12: the methods of System.String, System.Char and System.Text.StringBuilder (CilStrings.cls), string.Join,
Array.Reverse, part J of the witness, csharp16.cs.

In git: dev12 is commit 3b143d43.

dev13: type objects (typeof, GetType), System.Type and System.Enum (CilTypes.cls), ldtoken of a type in the chip and
in the assembler, the formats of an enum in a hole, part K of the witness, csharp17.cs to csharp20.cs.
Also on 31 December 2026: the 39 steps of the lane mssql-front's trial.cs were run with both Microsoft clients on the
real .NET 8.0.34 against its mssqlshim 0.1-dev6 from main, unchanged: 38 pass with each (REQ-00017605).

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
32. (Until dev8: what the C library computes was refused by name. From dev9 see 40 to 45.)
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

40. CilMath~evaluate(name, a, b, bytes, runtime) gives the correctly rounded result of 19 functions. special() has
    what is laid down (C Annex F) and what is exact; value() works out a Rexx number with d good digits; cilMathRound
    rounds value less error and value plus error, and "" means: take 60 digits more. Start is 60 digits, never less:
    below that an argument near 1 is no longer exact in decimal, and 1 - x loses what the result needs.
41. A new function needs one question answered first: can its true value be half-way between two floats? If it can
    (Pow can), those cases must be worked out exactly before value(), or the loop runs to 1200 digits and faults.
    Pow: a whole power, and a square to a power with halves, are fractions of whole numbers (powSpecial).
42. Two witnesses, and they answer two questions. mpmath (tests/witness/math_reference.py, tests/math.txt): is the
    result correctly rounded? The .NET runtimes (part G, tests/math_laid.net8 and .net10): are the special cases
    what .NET gives? The runtime is NOT a witness for the last bit: on Linux it gives what glibc gives, and that is
    one float off in up to half the calls of Cbrt. Do not "fix" the chip toward it.
43. To make the laid files again: CIL_WITNESS_RECORD=file rexx tests/witness/real_dotnet.rex ROOT WORK 5 1 MAJOR.
    .NET 8 and 9 gave the same file, .NET 10 and 11 another (the NaN of MathF.Log and MathF.Log2 below zero).
44. Which NaN comes out when the argument is outside the domain was read from the runtimes: without the sign bit
    from Log, Log2, Log10, Asin, Acos, with it from the others. A NaN that goes in comes out as an addition gives it.
45. Atan2 of the smallest float and 2 is the hardest case found: half-way to zero but for 1 part in 10**648. It takes
    10 rounds of more digits. It is in tests/test_cil.rex and in the laid files.

46. The random numbers of the witness come from its own routine pick (state in .local): RANDOM of ooRexx with a
    seed does not repeat a run, because every routine starts a generator of its own. Never call random() there.
47. A check that finds nothing proves nothing until it has been seen to find something: the "+0" line of
    run_tests.sh was dead from dev1 to dev8. After writing a check, plant what it looks for once.

48. A decimal is a CilValue of kind S with a CilStruct "System.Decimal" whose fields neg, coef and scale are plain
    Rexx values, not CilValues. No field at all is the zero of the type (what initobj and a new array give):
    CilDecimals~decimalOf reads every form (a struct, a pointer to one, a box). The arithmetic class .CilDecimal
    works on arrays (neg, coef, scale) and knows nothing of the chip; .nil is "does not fit", "ZERO" a division by 0.
49. System.Decimal is the first struct of the base library with constructors. Three places know it by name:
    CilImage~typeName (a token of it is "valuetype System.Decimal": a TypeRef does not say what is a value type),
    CilCpu~op_newobj (the surroundings make the value), CilCpu~op_ldsfld (Zero, One, MinusOne, MaxValue, MinValue).
    DateTime will need the same three; make a list of such types then, not a third copy.
50. CilConsole~serve sends every System.Decimal:: method to CilDecimals before its own ToString branch; Math and
    Convert of a decimal go there through has(), before CilNumbers.
51. The C# compiler works out constant decimal expressions itself. A test program must pass its literals through a
    method (V(1.10m)), or it tests the compiler and not the runtime. csharp14.cs does.
52. The rules of decimal division, of a zero product and of the remainder are those of the runtime's code paths, not
    of arithmetic. They were found by part H, after csharp14.cs passed. After any change to CilDecimal.cls run part H
    on .NET 8 and on .NET 11 with new seeds.
53. The conversion double -> decimal of .NET 8 to 10 is done with the float64 arithmetic of AsmFloat, step for step
    as the runtime does it (a multiplication by a power of ten that is itself a rounded float). Do not "simplify" it
    to exact arithmetic: that is what .NET 11 does, and it gives other digits.

54. The structs of the base library are a list now: cilBaseStruct in CilCore.cls (Decimal, DateTime, TimeSpan).
    CilImage~typeName, CilCpu~op_newobj, the box in a hole and the keys of a dictionary ask it. Their constants
    (DateTime.MinValue, TimeSpan.Zero) are CilConsole~baseConstant; ldsflda of one gives a pointer to a copy.
55. An enum of the base library whose names are known (cilBaseEnum: DayOfWeek, DateTimeKind) is a CilClass in every
    program read from an assembly, so box, constrained. and the text by name work as for an enum of the program.
    Where a value is kept it is int32 (CilImage~typeAt); in the signature of a method of the base library the name
    stays (baseEnumsByName), because DateTime has two constructors that differ only by DateTimeKind against int32.
56. The clock is the state key CLOCK of the surroundings. CilDates~now reads it and adds a millisecond with set(), so
    the tape puts it back. Nothing else may read the time of the computer while a program runs.
57. ooRexx does not tell T from t. Part I of the witness first had T for a type and t for ticks; ilasm found it.
    Boston Crab does not look for this. The ticks are tk and tk2 there now; keep one-letter names apart by more than case.
58. The 8 planted defects of dev11: the leap year rule of 100, the day of the week off by one, a month added without
    stopping at the end of the month, AddSeconds rounded and not cut, a NaN added on .NET 9 that throws, the clock not
    moved on, yy written with four digits, a TimeSpan text without its days.

59. A NaN added to a date (AddDays and its kin) depends on the runtime: the runtime casts it to a whole number, and
    that is the cast of point 36. .NET 8 throws, .NET 9 to 11 give the date back. csharp15.cs did not show it; part I
    of the witness did, on the .NET 9 run. Run part I on every runtime, not on one.

60. A text of the heap is UTF-8; an index of the CLI counts UTF-16 code units. CilStrings~wide gives two bytes for
    every code unit and ~narrow goes back; all work on indexes is done between the two. A search in the wide form
    must begin at an odd byte: find and findLast see to it. Never use pos on the UTF-8 text for an index.
61. CilConsole~serve asks .CilStrings~has(o) early. has() leaves to the older code what that already does
    (Concat, Format, get_Length, get_Chars, op_Equality, ToString). A new method of String goes into CilStrings.
62. A StringBuilder is an object of class System.Text.StringBuilder whose text is the heap key SB.n. Its methods give
    the same object back, as on the runtime, so calls can be chained.
63. What the culture decides is refused unless every culture agrees: see the head of CilStrings.cls. Do not widen
    that from memory; ask the runtime with a culture set, and with another.
64. A literal followed at once by the variable b or x is a binary or hexadecimal literal (point 5). It happened again
    in dev12: 'and "'b'"'. Boston Crab did not report it; ooRexx did, at the first run. Name such variables other, not b.
65. Environment.NewLine is a line feed here (AppendLine, WriteLine), as on the Linux runtimes that were the witness.
    A Windows machine of Steel Cage would have carriage return and line feed. Not done; it is a setting to add.

66. CompareOrdinal (and Compare with Ordinal) gives the number the runtime's own walk gives, not a sign and not always
    the difference of two code units: see CilStrings~compared. A counted Split with RemoveEmptyEntries passes over
    empty entries before the last one. Both were found by part J on the final runs (seeds 122 and 123, one case in
    2500 each) after 4600 cases on .NET 8 had shown nothing. Before a push, run part J on all four runtimes.
    A third came on the next final run, on .NET 11 alone: it does not look past the end of the shorter text, so
    CompareOrdinal("abcd", "abc") is 1 there and 100 on .NET 8 to 10. The number CompareOrdinal gives is a detail of
    each runtime's code; a program should only use its sign, and most do.

67. A type object is an object of the heap: class System.RuntimeType, its text the type as this flavour names it.
    One object for a type: heap key TYPE.name. Every name goes through CilTypes~canonical first, so that
    "class System.Int32" of a source and int32 are one type. Never make a second type object for a type: programs
    compare them as references.
68. CilTypes~facts gives everything that is known of a type. The kinds "value?" and "class?" mean a type of another
    assembly that is not known here: its names are right, everything else is refused through CilTypes~known. Do not
    turn a refusal there into a guess (a TypeRef does not say whether its type is a class or a struct).
69. The FullName of a generic type names the version of the runtime: personality (program~runtime). With a type of
    the program as an argument it would name the program's own assembly: refused.
70. An array of an enum keeps integers (storageOf). What it was made as is the heap key ET.n, set by newarr and by
    Enum.GetValues; GetType reads it. The types table of an image names an enum inside a TypeSpec as its integer
    (program~types); program~declaredTypes has the same TypeSpec with the enum by its name, and typeof reads that one.
71. Enum.Parse and its kin: the rules are at CilTypes~parsed and in README.md. They were measured, and several are
    not what one would write from the documentation: only leading white space is dropped; a number is read as the
    enum's own type; IsDefined is strict about the type of an integer and GetName is not. Part K found no difference
    in 2500 cases on each runtime after csharp17 to csharp19 were right; run it before a push all the same.
72. A & of Rexx evaluates both sides. "when s==... & types~enumBox(args[1])" ran enumBox for every call, also for
    one with no argument, and failed there. Ask the cheap question in the when, the other inside.
73. Rexx compares with = and >= after dropping blanks AND tabs at both ends. A tab is "greater or equal 09x" only
    with the strict >>= and <<=. CilTypes~whiteAt had that wrong at first; csharp18 showed it.
74. A variable named x behind a literal, a third time (points 5 and 64): in the witness, "Def(typeof("e[1]"), "x");".
    Name no variable x or b in a file that builds text.
75. The mutation helper must set the path of ooRexx itself and must first show that an unchanged copy passes. Run
    without the path it reported 15 of 15 defects as caught: the tests had not run at all. With it: 13 caught at
    once, one was no defect (the code it removed was not needed, and is gone), one needed a new line in csharp17
    (HasFlag of two bits on a value with one).
76. ilasm reads "out" as a keyword: a label of that name is refused by it and taken by CilAssembler. The tests use
    other names. CilAssembler is the more lenient of the two there.

77. foreach over a System.Array (dev14): CilCollections~arrayEnumerate and ~arrayEnumerator; the place is heap key
    AE.n. A compiler puts "isinst IDisposable; Dispose" behind the loop: the enumerator is not IDisposable and is
    ICloneable (CilCpu~isType). Current boxes an element; an enum array takes its type from ET.n.
78. One type against another: CilTypes~assignable and ~hasBase. Interfaces of the program come from program~isA.
    An interface IsSubclassOf(object) is true on all four runtimes, though its BaseType is null. A type object comes
    from RuntimeType, TypeInfo, Type, MemberInfo, object: written out in assignable. One array type against another
    is refused: int[] takes uint[] and int enum arrays, Animal[] takes Dog[]; to model it, measure the element rules.
79. Run tests/test_cil.rex as soon as a refusal becomes a feature, before any witness run. Here it was first run
    after the four witness runs, through the mutation control: a dev13 line expected IsAssignableFrom to be refused.
    Only that test line changed afterwards; src and the witness did not. The control of the mutation helper (an
    unchanged copy must pass) found it; without the control 11 of 11 would have counted as caught.
80. /tmp helpers of dev14: env14.sh, try15.sh (N=csharp21 sh /tmp/try15.sh 8 20), wh14.sh, mut14.sh, muts14.sh;
    copies in /home/claude/kit.

81. Delegates (dev15). The object is "class <delegate type>"; CilHeap key DG.n is the list of (object, token) and never
    changes. ldftn pushes a value of kind F (the token). newobj of a delegate type and callvirt Invoke are caught before
    the ordinary paths (CilCpu~makesDelegate, ~isInvoke).
82. A list of more than one method: callvirt calls one and comes back to itself; DCALL says how far it is (the same
    technique as PENDING). Handler entry empties the stack of a frame, so CilCpu~dropCalls runs there for PENDING and
    DCALL both. PENDING had the same hole since dev5 (a ToString that threw and was caught in the calling method).
83. Events need Interlocked::CompareExchange of references; it is in CilEnvironment.
84. Not done, in the order a C# program would miss them: List<T> with a delegate (needs the surroundings to call into the
    program: a new way of calling, ask on lane clarify first), Int32.CompareTo, LINQ.
85. Autobuild: the package is tested alone. integration.json sets ASM_MACHINE_SRC and STEEL_CAGE_MACHINES. Rehearse with a
    copy under another name and no REXX_PATH. dev14 was pushed by hand and would not pass there.
86. From 31 December 2026 (lane clarify, REQ-00017771): publish with tools/alchemy_submit.py, never by hand to main. Use a
    shallow sparse clone (/home/claude/sub); the full clone has 459,896 files.
87. sh build.sh NAME in /home/claude/cs14 runs the program: give it </dev/null when it reads input, or it waits for ever.

88. SqlClient (dev16). src/CilSqlClient.cls, loaded from CilEnvironment~sql by loadPackage. Calls are sent there by the
    type named in the call, and, for methods of base classes and interfaces (DbConnection::get_State, IDisposable), by
    the type of the object. Columns, rows and open state are fields of heap objects, so they are on the tape; the
    TSqlSession objects and the journal of answers are not.
89. Measuring needs their server: rexx mssql_server.rex ROOT PORT of the mssqlshim package, one fresh ROOT per run. The
    real client's assemblies came from NuGet (/home/claude/sqlclient/pk). test_sql.rex needs five packages; run_tests.sh
    takes them from MSSQLSHIM_PACKAGE and its four siblings, or from beside this package.
90. Ganger 0.1-dev11 answers 102 to RAISERROR and THROW, so a batch with two errors could not be made to test the
    joining of messages.

## Next, in this order

- done in dev4: objects of the classes of a program.
- done in dev5: exception blocks.
- done in dev6: List<T> and Dictionary<K,V> as a model in the surroundings; structs and enums; texts with holes.
- done in dev7: floating point; the names of enum values; formats and widths in holes.
- done in dev8: the four classes; the runtime personality; shifts; enum names with several names.
- done in dev9: Math.Pow, Sin, Cos, Tan, Log, Log10, Exp and their kin as correctly rounded results.
- done in dev10: System.Decimal.
- done in dev11: System.DateTime and TimeSpan as ticks, with the clock of the machine.
- done in dev12: the methods of string and char, string.Join, StringBuilder.
- done in dev13: type objects (typeof, GetType, the names and kinds of a type), System.Enum.
- done in dev14: foreach over System.Array; GetHashCode of an int16 enum; IsAssignableFrom, IsSubclassOf,
  IsInstanceOfType.
- done in dev15: delegates and lambdas (ldftn, ldvirtftn), events.
- done in dev16: the first slice of SqlClient.
- done in dev17: Parameters.Add with a SqlDbType, NextResult, transactions of the client (measured, csharp27).
- done in dev18: Guid, Assembly.GetName, GetFieldType, new SqlParameter (csharp28, csharp29); trial to step 25.
- done in dev19: the seam connectionFor (REQ-00018109, REQ-00018129), connection strings (csharp30).
  Lane virtual-ad builds its side after the PASS; their programs must then give the same lines.
- done in dev20: the members their programs need (csharp32, csharp33, vad_*). How it was measured: the programs on real .NET
  against a Ganger whose house was filled with the payroll of tests/test_sql.rex.
- done in dev21: DataTable, SqlDataAdapter, Load, GetSchemaTable, Prepare, stored procedures (csharp35, 37, 38).
- done in dev22: Task and async (csharp36, 39 to 42); the trial of mssql-front passes, 39 of 39.
  Never name a variable RESULT in these classes: every message instruction sets or drops it.
- done in dev23: generic classes and methods of the program (csharp43 to 49). CilGenerics~run resolves what the program names
  without a type parameter; a copy has its signature at once and its instructions from CilGenerics~body when CilCpu~enterWith
  meets it (method~job is .nil after that). The first try made everything at once and had no end for Chain<T>.Wrap().
  Tokens of copies begin at 0x800000 of their table; their addresses lie above the last segment; CilCpu~codeAt reads them.
  CilProgram~implementation finds the method of an interface; ~overridesOf makes generic overrides when they are called.
  The C# compiler puts equal bodies at one address (all empty constructors), so an address does not name one method.
- done in dev24: LINQ and the collections in guest/ (csharp50 to 60), as the plan below says. CilGenerics~guest reads it: tokens plus
  0x400000, addresses plus 0x08000000, the code stays with the method (method~code). ~provides and ~templateOf decide what is taken from
  it, ~standIn finds what stands in for a member of List, Array, String; the lists TYPES, LISTMORE, LISTOWN, ARRAYMORE are
  checked by test_linq.rex. Reading it in the middle of ~ensure can make the class that was asked for: look again after ~templateOf.
  Dictionary lies under "+System.Collections.Generic.Dictionary`2"; ~plainKeys says when the one of the surroundings does.
  guest.dll must be built with that file name: the compiler writes it into the module.
  A new file in guest/ needs its name in guest/build.sh.
- done in dev25: Nullable<T> (CilCpu~nullableOf, ~boxOf; every box of a T that can be a Nullable goes through boxOf), the sorted collections.
  Lesson of dev24: a text of an exception was written from memory and was wrong in four classes. Measure every argument check.
- done in dev26: formats, providers, NumberStyles, Convert, StringBuilder, Lazy, Random, Stopwatch, TypeInitializationException (csharp67 to 78).
  A provider is taken out of the call in CilConsole~serve (CilCultures~without) and the culture is set for that call (~asked); CilCpu~callOutside
  calls ~fresh first, because an exception leaves it set. CilCpu~search stops at the frame of a .cctor and at a frame marked MADE.n;
  ~wrapped then throws the new exception from the caller. An initializer that failed: INIT.class holds the exception, not 1.
  Traps met: "CUL."b~v is a binary string for ooRexx (write "CUL."||b~v); a class loop CilDecimal, CilNumbers (what both need is in CilFormat, CilStyles);
  a second replace in a script that took the Insert of String for that of StringBuilder: compare with the version before.
- done in dev27: dates and time spans as texts, DateTimeOffset (csharp81 to 87; tests/witness/dates.cs COUNT SEED, always with TZ=UTC).
  CilDate (the arithmetic) is in CilDateText.cls now: two files that require each other do not load. An array from CilDateText is a failure, .nil is
  "not modelled". CilCpu~guestField links a static field of a class in guest.dll that is not generic. A struct of guest.dll must be named
  in CilImage~typeName and CilTypes, or its box is taken for a class.
- done in dev28: threads and time (csharp88 to 92, 96). A switch of threads puts the registers of one away in TH.n and takes those of another
  (CilThreads~KEYS); frames have numbers of their own, so arguments and locals need nothing. A new key of the CPU that belongs to one thread must go
  into KEYS. Everything a program waits for is C# over Kernel.Block and Kernel.Wake; nothing there needs a lock. A callback of a time goes to the pool,
  never to the thread that watches the times: a continuation that blocks there would stop all times. A struct of guest.dll that a program can name goes into
  cilGuestStruct (CilCore.cls), a class into TYPES (CilGenerics.cls). Guest code cannot use Dictionary with what the surroundings' one lacks (Keys, a
  comparer): that is decided by the program alone. Interlocked.CompareExchange<T> alone (an event) does not load guest.dll.
- done in dev29: DateOnly, TimeOnly, Math, texts with a comparison (csharp94, 95, 98, 99, 100). MATHMORE in CilGenerics.cls names the members of Math that
  stand in guest/Maths.cs; what the chip has itself stays with CilNumbers.cls. csharp100.dll COUNT SEED makes random values, on .NET and here the same.
- Routines of CilFloat.cls that are called often set numeric digits to what they need; the file has 2500.
- done in dev30: of guest.dll a method, a MemberRef, a MethodSpec and a TypeSpec are read when they are named: CilGenerics~methodOf, outsideOf, specOf,
  typeBehind; CilClass~methods and ~overrides ask CilImage~methodsOf. Code that looks a token of guest.dll up must go through these, not through p~methods.
  DotNetSession.cls: the table in ~members says what a host can call; a member is added there, with its types and what it gives.
- mail: a request to this lane can lie in the lane of its sender. List the lanes that use this package too (steel-cage-machines, virtual-ad, mssql-front).
- done in dev31: spans (guest/Spans.cs, src/CilBlocks.cls). A member of another class that takes or gives a span stands in Alchemy.SpanMore under the name
  Class_Member, the object first; CilGenerics~standIn finds it by that name, and Console with a format too. A ref field that is not set is a null pointer (kind I, 0).
  A ref struct of .NET 9 that is IDisposable cannot be written in C# 12: CilCpu~callOutside lets its Dispose pass.
- two compilers: guest.dll and csharp1 to 107 are made with toolset 4.8.0 (C# 12) against the reference assemblies of .NET 8; csharp108 and 109 with toolset
  5.0.0 (C# 14) against microsoft.netcore.app.ref 10.0.0. Both are from NuGet. A compiler for .NET 9 or 10 takes other overloads: measure with both.
- diff without -a says "Binary files differ" for a text with a letter beyond ASCII, and a script that counts its lines then sees none.
- done in dev32: default and static methods of interfaces (CilProgram~defaultOf, staticOf; CilCpu~staticVirtual); int[,] is an object of Alchemy.Grid2<T> and so on,
  which CilImage~typeAt makes of the type in the file and cilRuntimeName turns back; Path and the readers and writers in C#.
  The system (CilConsole~system) was ruled by lane clarify, REQ-00018789: one setting for all that differs, Linux when nothing is said, the door sets Windows.
  guest/Numbers.cs is written by a script: change the pattern, not one type (the pattern can be read off any of its classes).
- the best way to find what is missing: write a program as people do, compile it for .NET 10, and run it. Two such programs found int[,] and interface methods with a body missing.
- done in dev33: guest/Immutable.cs, Channels.cs, Uris.cs; System.Version is an object of the guest everywhere (CilEnvironment~version makes one).
  A guess stood in cilDefaultMessage since dev26 and no test saw it: a text that was not measured must be refused, never written. csharp126 has them all now.
  Overloads that differ only in what they return: cilSameOperator in CilGenerics.cls; it matters again for BigInteger and Int128, which have many.
  The guest's ValueTask has the attribute AsyncMethodBuilder, without which a method of the guest cannot be async and give one.
- done in dev34: guest/Big.cs, guest/Wide.cs (written by mkwide.py from one pattern), src/CilBig.cls. Operators without a body in those two files are CilCpu~wide.
  The trap in CilBig.cls is NUMERIC DIGITS: it must be set before the first calculation with a long number, abs() included. Random values found two such places that the edges had not.
  A fact measured on two runtimes is a fact for two runtimes: dev33 had the text for a null message wrong on .NET 8.
- done in dev35: guest/Streams.cs; the encodings are in CilConvert.cls (ENCM: has a mark, ENCB: high byte first, ENCT: throws) and Alchemy.SpanMore (Encoding_...).
  A StreamReader keeps the bytes of a character that is cut apart beside its buffer, not in it: a Stream of the program sees how much it is asked for.
- done in dev36: src/CilRegex.cls (parser as in .NET, tree, steps, a matcher that goes back), guest/Regex.cs, src/CilUnicode.cls (written by a script), src/CilLetters.cls.
  Odd things of .NET that are kept: (?>c{1,3})* is one atomic loop; behind a condition (?(?=a) the next plain group is no capture; there (?i:b) is an error until .NET 11.
- done in dev37: src/CilJson.cls (scanner, strings, names), src/CilShape.cls (what a type is, from the metadata), guest/Json.cs (JsonForm: one object for each type and options).
  What needs the type of an element is a generic class made while the program runs (JsonMany, JsonBoth, JsonMember: Kernel.JsonHelper); a property is called through a delegate the chip makes (JsonBind),
  a constructor through CilCpu~jsonNew.
- done in dev38: guest/JsonMore.cs (reader, writer, options, converters, nodes). The reader works on the tokens of the scanner (JsonTake and Utf8JsonReader share them); its exceptions carry a mark
  (Kernel.JsonMark), because JsonSerializer puts them into a JsonException and leaves those of the program alone. Derived types: CilShape~derived. Types with types: CilTypes~open, ~split, ~parameters.
  A value that is no parameter of the constructor is read when the object is there (JsonTake.pin: the place its fault names). JsonException in a constructor: the class until .NET 10, the parameter from .NET 11.
- next: PLINQ, Barrier; SearchValues, MemoryMarshal.Cast.
- the plan of dev23 was: write them once in C#, compiled, as a second assembly that is read beside the program (as .NET itself has
  them), and let CilGenerics make the copies; the alternative, ooRexx code that is entered again after each callback, is
  what PENDING does for ToString and is hard to read for a sort.
