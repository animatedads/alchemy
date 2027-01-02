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
::constant module_version "0.1-dev33"
::constant module_lastChanged "2026-12-31"
::method chips class
  return .array~of("cil")
/* The .NET runtime every program is run as (dev8): its major version, 8 to 11; or .nil (the start): each program is
   run as the runtime its assembly was made for, and source as .NET 8.  What depends on it: CilProgram~castRule. */
::attribute runtime class set
::method runtime class
  expose runtime
  if \var("RUNTIME") then runtime=.nil
  return runtime
/* The database servers every machine made after this can reach (dev16): an object with houseFor(serverName) -> a
   .TSqlHouse of oorexx_mssqlshim, or .nil; or .nil (the start): there is no database server. */
::attribute sqlServers class set
::method sqlServers class
  expose sqlServers
  if \var("SQLSERVERS") then sqlServers=.nil
  return sqlServers
/* The clock every machine made after this starts with (dev11): ticks, or a text like 2026-12-31T06:45:00; or .nil (the
   start): the clock of this computer, read once, when the program first asks the time. */
::attribute clock class set
::method clock class
  expose clock
  if \var("CLOCK") then clock=.nil
  return clock
::method asRuntime class                   /* a machine whose program is run as the runtime that was chosen */
  use arg machine
  r=self~runtime
  if r\==.nil then machine~program~runtime=r
  if self~clock\==.nil then machine~environment~clock=self~clock
  if self~sqlServers\==.nil then machine~environment~sqlServers=self~sqlServers
  return machine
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
  use arg cpu,input="",arguments=(.array~new)
  return .CilConsole~new(input,arguments)
::method build class
  use arg source,input="",tapeLimit=50000,arguments=(.array~new)
  cpu=self~newCpu
  program=self~newAssembler(cpu)~assemble(source)
  return self~asRuntime(self~machineFor(cpu,program,input,tapeLimit,arguments))
/* A file: a compiled assembly begins with MZ, anything else is read as source of ilasm. */
::method load class
  use arg path,input="",tapeLimit=50000,arguments=(.array~new)
  s=.stream~new(path)
  if s~open("read")\="READY:" then call fault "NO_FILE","cannot read" path
  bytes=s~charin(1,s~chars); s~close
  if bytes~left(2)=="MZ" then return self~image(bytes,input,tapeLimit,path,arguments)
  return self~build(bytes~makearray,input,tapeLimit,arguments)
::method image class                       /* the bytes of a compiled assembly -> a loaded machine */
  use arg bytes,input="",tapeLimit=50000,path="(bytes)",arguments=(.array~new)
  return self~asRuntime(self~machineFor(self~newCpu,.CilImage~new(bytes,path)~read,input,tapeLimit,arguments))
/* For a host that has a program and wants what it does (dev3): the bytes of a compiled assembly, its arguments, its input.
 * It runs without the tape.  -> a Directory:
 *   status     RETURNED or EXITED: it ended.  REFUSED: see fault.  STEP_LIMIT: it was stopped after limit instructions.
 *   output     what it wrote
 *   exitCode   what Main returned or Environment.Exit was given; 0 for a Main that returns nothing; "" when it did not end
 *   exception  the name of the exception of the CLI that ended it, or ""
 *   stderr     for such an exception, the first line the .NET runtime writes: Unhandled exception. Name: text
 *   errors     what it wrote to Console.Error (dev32)
 *   fault      the AsmFault of a refusal, or .nil
 *   runtime    the personality it was run as: net8-x64, net9, net10, net11 (dev8).  runtime (the last argument): a
 *              major version to run it as; without it, what the assembly was made for
 * A file that cannot be read as an assembly is a fault raised to the caller, as from image. */
::method runProgram class
  use arg bytes,arguments=(.array~new),input="",limit=5000000,path="(bytes)",runtime=.nil,clock=.nil,sqlServers=.nil,culture=.nil,system=.nil,folder=.nil,variables=.nil
  m=self~image(bytes,input,1,path,arguments)
  if runtime\==.nil then m~program~runtime=runtime
  if clock\==.nil then m~environment~clock=clock          /* the time of the machine the program runs in (dev11) */
  if culture\==.nil then m~environment~culture=culture   /* dev24 */
  if sqlServers\==.nil then m~environment~sqlServers=sqlServers      /* dev16 */
  if system\==.nil then m~environment~system=system      /* "windows" or "linux" (dev32) */
  if folder\==.nil then m~environment~folder=folder      /* the current folder, for a path that needs one */
  if variables\==.nil then m~environment~variables=variables      /* a Directory of texts (dev33) */
  r=.directory~new; r["runtime"]=m~program~personality
  r["status"]=m~sprint(limit); r["output"]=m~environment~output; r["errors"]=m~environment~errors; r["exitCode"]=""; r["exception"]=""; r["stderr"]=""; r["fault"]=m~fault; r["steps"]=m~steps
  select
    when r["status"]=="EXITED" then r["exitCode"]=m~environment~exitCode
    when r["status"]=="RETURNED" then do
      r["exitCode"]=m~cpu~resultValue
      if r["exitCode"]=="" then r["exitCode"]=0
    end
    when r["status"]=="REFUSED" then if m~fault~code=="UNHANDLED_EXCEPTION" then do
      parse value m~fault~message with . "throws " name ": " text
      r["exception"]=name
      r["stderr"]="Unhandled exception." name":" text          /* the Message of the exception object, as the runtime writes it */
      if name~right(23)==".Data.SqlClient.SqlException" | name~right(22)==".Data.SqlClient.SqlException" then r["stderr"]="Unhandled exception." name "(0x80131904):" text      /* dev16 */
    end
    otherwise nop
  end
  return r
::method machineFor class
  use arg cpu,program,input="",tapeLimit=50000,arguments=(.array~new)
  return .AsmMachine~new(cpu,.PagedMemory~new,self~newEnvironment(cpu,input,arguments),tapeLimit)~load(program)
