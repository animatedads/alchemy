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
 */
::requires "AsmMachineCore.cls"
::requires "InstructionSet.cls"
::requires "CilCpu.cls"
::requires "CilEnvironment.cls"
::requires "CilAssembler.cls"
::options digits 45

::class DotNetMachines public
::constant module_version "0.1-dev1"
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
::method machineFor class
  use arg cpu,program,input="",tapeLimit=50000
  return .AsmMachine~new(cpu,.PagedMemory~new,self~newEnvironment(cpu,input),tapeLimit)~load(program)
