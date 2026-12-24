/* AsmMachines.cls - the catalogue: which chips exist and how to put a machine together.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A new chip is one more line in chips(), one .isa file and one class file. */
::requires "AsmMachineCore.cls"
::requires "AsmEnvironment.cls"
::requires "M68000.cls"
::requires "X86_64.cls"
::options digits 45

::class AsmMachines public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::method chips class
  return .array~of("x86-64","m68000")
::method realChip class
  use arg name
  n=name~lower~translate("-","_")
  if wordpos(n,"x86-64 x64 amd64 intel64 x86")>0 then return "x86-64"
  if wordpos(n,"m68000 68000 68k m68k mc68000")>0 then return "m68000"
  call fault "UNKNOWN_CHIP","there is no chip module for" name,"Chips:" self~chips~toString("L",", ")
::method isaDirectory class
  s=.context~package~name
  s=s~left(s~lastPos("/")-1)
  return s"/../isa/"
::method publishedSet class
  use arg name
  return .instructionSet~new(self~isaDirectory||self~realChip(name)".isa")
::method newCpu class
  use arg name
  n=self~realChip(name)
  if n="m68000" then return .M68000~new(self~publishedSet(n))
  return .X86_64~new(self~publishedSet(n))
::method newAssembler class
  use arg cpu
  if cpu~isA(.M68000) then return .M68000Assembler~new(cpu~instructionSet)
  return .X86_64Assembler~new(cpu)
::method newEnvironment class
  use arg cpu,input=""
  if cpu~isA(.M68000) then return .Easy68kEnvironment~new(input)
  return .LinuxEnvironment~new(input)
::method newMemory class
  use arg name="paged"
  select
    when name="paged" then return .PagedMemory~new
    when name="sparse" then return .SparseMemory~new
    when name="cache" then return .CacheMemory~new(.PagedMemory~new)
    otherwise call fault "UNKNOWN_MEMORY","there is no memory module" name,"Memories: paged, sparse, cache"
  end
/* source text -> a loaded machine, ready for its first step */
::method build class
  use arg chip,source,input="",memory="paged",selfModify=.false,tapeLimit=50000
  cpu=self~newCpu(chip)
  program=self~newAssembler(cpu)~assemble(source)
  if selfModify then do s over program~segments; s~perm="rwx"; end
  if memory~isA(.String) then memory=self~newMemory(memory)
  return .AsmMachine~new(cpu,memory,self~newEnvironment(cpu,input),tapeLimit)~load(program)
