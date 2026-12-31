# Recovery notes, oorexx_asm_machine_dotnet 0.1-dev4

Architecture: Tom Dyer. Code and these notes: Claude (Fable 5.2). 30 December 2026.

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

## Next, in this order

- done in dev4: objects of the classes of a program.
- dev5: exception blocks: .try, catch, finally, fault, filter, throw, rethrow, leave, endfinally (I.12.4.2).
- then: value types of a program; floating point (oorexx_asm_machine has AsmFloat.cls: ask before copying, use it);
  generics; delegates; more of the base library.

## Open points for Tom Dyer

- The name: package oorexx_asm_machine_dotnet, lane rexxmas-dotnet, sphere oorexx-asm-machine-dotnet. Chosen by Claude.
- oorexx_asm_machine could name this flavour in its own catalogue one day. That is for its lane to decide.
