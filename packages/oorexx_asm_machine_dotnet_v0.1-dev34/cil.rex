/* cil.rex - the .NET flavour of oorexx_asm_machine from the command line.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 *   rexx cil.rex run FILE [--input TEXT] [--trace] [--limit N] [--runtime 8|9|10|11] [--clock 2026-12-31T06:45:00] [-- ARGUMENT ...]
 *     --clock: what DateTime.Now gives first (it moves on a millisecond with every reading); without it, the clock of
 *     this computer, read once
 *     --runtime: the .NET runtime it is run as (a cast of a double that does not fit depends on it); without it,
 *     the runtime the assembly was made for, and .NET 8 for source
 *                                                                 run a source of ilasm, or a compiled assembly (.dll, .exe)
 *   rexx cil.rex list FILE                                        the methods with their addresses, bytes and instructions
 *   rexx cil.rex isa [INSTRUCTION]                                the published instruction set, or one entry of it
 *   rexx cil.rex modelled                                         which published instructions this release does
 * The exit code is that of the program, 1 for a refusal, 2 for wrong use.
 * REXX_PATH must name src of this package and src of oorexx_asm_machine. */
parse arg command rest
signal on syntax
select
  when command=="isa" then do
    set=.DotNetMachines~publishedSet
    if rest\="" then do l over set~describe(rest~strip); say l; end
    else do p over set~instructions
      say p~forms[1]~encoding~word(1)~left(3)||p~forms[1]~encoding~word(2)~left(3) (p~mnemonic p~forms[1]~operandText)~left(28) p~summary
    end
  end
  when command=="modelled" then do
    cpu=.DotNetMachines~newCpu; yes=0; t=""
    do p over cpu~instructionSet~instructions
      h=cpu~plan(p~mnemonic)[1]
      if h=="OP_NOT_MODELLED" | h=="OP_FLOAT" then t=t p~mnemonic
      else yes=yes+1
    end
    say yes "of" cpu~instructionSet~instructions~items "published instructions are modelled."
    say "Not modelled:" t~strip
    say "Surroundings:" .DotNetMachines~newEnvironment(cpu)~modelled
  end
  when command=="run" | command=="list" then do
    parse var rest file options
    if file=="" then signal usage
    input=""; trace=.false; limit=1000000; arguments=.array~new
    do while options\=""
      parse var options o options
      select
        when o=="--trace" then trace=.true
        when o=="--input" then do; parse var options input options; input=input~changestr("\n","0A"x); end
        when o=="--limit" then parse var options limit options
        when o=="--runtime" then do; parse var options r options; .DotNetMachines~runtime=r; end
        when o=="--clock" then do; parse var options c options; .DotNetMachines~clock=c; end
        when o=="--" then do; arguments=options~makearray(" "); options=""; end
        otherwise signal usage
      end
    end
    m=.DotNetMachines~load(file,input,50000,arguments)
    if command=="list" then do
      do meth over m~program~methodList
        if meth~job\==.nil then iterate                 /* a copy of a generic method: made when it is entered (dev23) */
        say meth~signature "  .maxstack" meth~maxStack
        a=meth~address
        do while a<meth~address+meth~codeSize
          i=m~cpu~instructionAt(a)
          say "  IL_"d2x(a-meth~address,4)":" i~bytes~c2x~left(22) i~text
          a=a+i~length
        end
      end
      exit 0
    end
    if trace then do n=1 to limit while m~status=="READY"
      i=m~cpu~instructionAt(m~cpu~pc)
      t=m~where(i~address)~left(34) i~text~left(44)
      if m~step then do
        v=""
        do x over m~cpu~stackValues; v=x~string"," v; end
        say t "["v~strip~strip("T",",")"]"
      end
    end
    else m~run(limit)
    call charout ,m~environment~output
    if m~status=="REFUSED" then do
      f=m~fault
      say "REFUSED at" m~where(f~address) "line" f~line":" f~source
      say " " f~string
      if f~hint\=="" then say " " f~hint
      exit 1
    end
    do f over m~notes; say "NOTE" f~string; end
    if m~status=="READY" then do; say "stopped after" m~steps "steps (--limit)"; exit 1; end
    if m~status=="EXITED" then exit m~environment~exitCode
    r=m~cpu~resultValue
    if r=="" then exit 0
    exit r
  end
  otherwise signal usage
end
exit 0
usage:
  say "rexx cil.rex run FILE [--input TEXT] [--trace] [--limit N] [--runtime 8|9|10|11] [--clock 2026-12-31T06:45:00] | list FILE | isa [INSTRUCTION] | modelled"
  exit 2
syntax:
  co=condition("O"); f=faultFrom(co)
  say f~string
  if f~line>0 then say "  line" f~line":" f~source
  if f~hint\=="" then say " " f~hint
  exit 1
::requires "DotNetMachines.cls"
::options digits 45
