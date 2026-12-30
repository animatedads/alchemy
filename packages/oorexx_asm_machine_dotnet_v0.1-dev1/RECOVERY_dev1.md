# Recovery notes, oorexx_asm_machine_dotnet 0.1-dev1

Architecture: Tom Dyer. Code and these notes: Claude (Fable 5.2). 30 December 2026.

## The order

Tom Dyer, 30 December 2026: a .NET CLR that runs CIL (ECMA-335). "Use the same technique as the ASM thread for this."
"A bit of both": CIL from source text and from compiled assemblies. "As ASM is under active dev, you keep your classes
along side. We plug them in as the .net flavour." "It's already designed with this in mind."
ooRexx: no CATCH and no FINALLY, because most installs do not have them.

So: a package of its own beside oorexx_asm_machine. Nothing in oorexx_asm_machine is changed and nothing is asked of its
lane (rexxmas-asm). The model is the toy chip at the end of tests/test_machine.rex of that package, at full size.

## Where it stands

dev1 is whole: the published set, the chip for integers, branches, calls, pointers to variables, strings and arrays, the
assembler for ilasm source, the surroundings with the console, the suite, three witnesses. README.md has the numbers.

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

## Next, in this order

- dev2: read a compiled assembly. PE/COFF headers, the CLI header, the metadata root, the streams #~ #Strings #US #Blob
  #GUID, the tables Module TypeRef TypeDef Field MethodDef Param MemberRef StandAloneSig AssemblyRef, method bodies with
  the tiny and the fat header, the signature of local variables (II.22 to II.25). It gives the same CilProgram as the
  assembler. Witness: assemble the examples with ilasm, load the .dll here, the run is the same as from the source.
  Then the strings get the tokens of the #US heap and the assembler can be compared with ilasm byte for byte.
- dev3: objects of the classes of a program: .field, newobj, ldfld, stfld, static fields, .ctor and .cctor, callvirt
  with the method table of the object, isinst, castclass.
- dev4: exception blocks: .try, catch, finally, fault, filter, throw, rethrow, leave, endfinally (I.12.4.2).
- then: value types and boxing; floating point (oorexx_asm_machine has AsmFloat.cls: ask before copying, use it);
  generics; delegates; more of the base library.

## Open points for Tom Dyer

- The name: package oorexx_asm_machine_dotnet, lane rexxmas-dotnet, sphere oorexx-asm-machine-dotnet. Chosen by Claude.
- oorexx_asm_machine could name this flavour in its own catalogue one day. That is for its lane to decide.
