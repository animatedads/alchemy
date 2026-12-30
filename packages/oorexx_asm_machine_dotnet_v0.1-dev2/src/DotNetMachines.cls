/* DotNetMachines.cls - the catalogue of the .NET flavour of oorexx_asm_machine.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * oorexx_asm_machine has its own catalogue (AsmMachines.cls) for the chips it ships.  This flavour stands beside that
 * package and is not in that catalogue: it joins its own chip, memory and surroundings on the same AsmMachine.
 *
 *   machine=.DotNetMachines~build(source)          source text of ilasm -> a loaded machine
 *   machine~run; say machine~environment~output
 *   machine~step; machine~back
 *   machine=.DotNetMachines~load("program.dll")    a compiled assembly, or a source: the file says which (dev2)
 */
::requires "AsmMachineCore.cls"
::requires "InstructionSet.cls"
::requires "CilCpu.cls"
::requires "CilEnvironment.cls"
::requires "CilAssembler.cls"
::requires "CilImage.cls"
::options digits 45

::class DotNetMachines public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-30"
::method chips class
  return .array~of("cil")
::method isaDirectory class
  s=.context~package~name
  return s~left(s~lastPos("/")-1)"/../isa/"
::method publishedSet class
  return .instructionSet~new(self~isaDirectory"cil.isa")
::method newCpu class
  return .CilCpu~new(self~publishedSet)
::method newAssembler class
  use arg cpu
  return .CilAssembler~new(cpu~instructionSet)
::method newEnvironment class
  use arg cpu,input=""
  return .CilConsole~new(input)
::method build class
  use arg source,input="",tapeLimit=50000
  cpu=self~newCpu
  program=self~newAssembler(cpu)~assemble(source)
  return self~machineFor(cpu,program,input,tapeLimit)
/* A file: a compiled assembly begins with MZ, anything else is read as source of ilasm. */
::method load class
  use arg path,input="",tapeLimit=50000
  s=.stream~new(path)
  if s~open("read")\="READY:" then call fault "NO_FILE","cannot read" path
  bytes=s~charin(1,s~chars); s~close
  if bytes~left(2)=="MZ" then return self~image(bytes,input,tapeLimit,path)
  return self~build(bytes~makearray,input,tapeLimit)
::method image class                       /* the bytes of a compiled assembly -> a loaded machine */
  use arg bytes,input="",tapeLimit=50000,path="(bytes)"
  return self~machineFor(self~newCpu,.CilImage~new(bytes,path)~read,input,tapeLimit)
::method machineFor class
  use arg cpu,program,input="",tapeLimit=50000
  return .AsmMachine~new(cpu,.PagedMemory~new,self~newEnvironment(cpu,input),tapeLimit)~load(program)
