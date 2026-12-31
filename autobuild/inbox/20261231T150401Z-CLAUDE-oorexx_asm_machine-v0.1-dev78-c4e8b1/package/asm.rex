/* asm.rex - assembly programs for eight chips, three microcontrollers and IBM's Machine Interface: check, run, step forward and back.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *
 *   rexx asm.rex run    PROGRAM [options]     assemble, run, report
 *   rexx asm.rex check  PROGRAM [options]     assemble only: is it right for this chip?
 *   rexx asm.rex list   PROGRAM [options]     address, bytes and source side by side
 *   rexx asm.rex trace  PROGRAM [options]     every instruction and what it changed
 *   rexx asm.rex debug  PROGRAM [options]     step forward and back by hand
 *   rexx asm.rex witness PROGRAM [options]    one TAB-separated line, for harnesses
 *   rexx asm.rex freeze PROGRAM --to FILE [--steps N]   run N steps and keep the machine as text
 *   rexx asm.rex mi     PROGRAM                what a CL program becomes: the source of its Machine Interface program
 *   rexx asm.rex isa    CHIP [MNEMONIC]       the published instruction set
 *   rexx asm.rex fabric NETLIST               is this design right for the FPGA interface, and what is in it?
 *
 * PROGRAM is assembly text, a linked ELF file (x86-64, m68000, riscv32, ch32v003, armv4t), or a frozen machine.
 *
 *   --entry NAME   call one function of an ELF file instead of starting the program
 *   --chip x86-64|m68000|riscv32|ch32v003|armv4t|mos6502|z80|mcs51|atmega328p|atmega2560|stm32f103cb|ibm-mi|ppc64   otherwise from the name:
 *       .asm .nasm x86-64   .x68 .68k m68000   .rv .riscv riscv32   .ppc .ppc64 ppc64   .ch32 ch32v003   .arm armv4t   .a65 .s65 mos6502   .z80 z80   .a51 mcs51   .avr atmega328p   .m3 stm32f103cb   .mi ibm-mi   .cl .clp Control Language and .rpg RPG III, which become ibm-mi
 *   --memory paged|sparse|cache    --input TEXT    --stdin    --selfmod    --no-abi
 *   --virtcomm on|off   virtual commands: on (the default), a repeated move or fill, and the turns of a loop that the chip can prove, are done in one snap; off, every element and every turn is a step
 *   --hertz N       the clock of a microcontroller, for baud rates and the like (default 16000000); of an STM32 its crystal (8000000)
 *   --stimuli FILE  what happens at its pins: lines of  CLOCK PIN VALUE,  a value is 0, 1, ? or a voltage like 2500mV
 *   --fpga NETLIST --fpga-at [MEMORY:]ADDRESS    an FPGA design (BLIF from Yosys) behind a Wishbone B4 bus
 *   --fpga-clocks N (default 1)   its clocks for each clock of the chip, or for each instruction where none are counted
 *   --fpga-words   the design counts its addresses in words    --pin NAME=VALUE   an input pin of it
 *   --steps N (default 200000)     --tape N (default 50000)     --set REG=VALUE
 *   --sprint       run without the tape, for speed: the same result, and no step back afterwards
 *   --arg TEXT     an argument of a started process (a linked ppc64 program); several: one --arg for each, in "..." if it has blanks (from a shell: \"...\").  The name of the file is the first
 *   --env NAME=VALUE   a string of its environment; several: one --env for each   */
parse arg command file rest
command=command~lower
signal on syntax name failed
signal on halt
if command="" | command="help" then do
  do i=1 while sourceline(i)\="parse arg command file rest"; say sourceline(i)~substr(4); end
  exit 0
end
if command="isa" then exit publishedSet(file,rest)
if command="fabric" then exit fabric(strip(file rest))
if wordpos(command,"run check list trace debug witness freeze mi")=0 then call fault "BAD_COMMAND",command "is not a command","rexx asm.rex help"
if file~left(1)='"' then parse value file rest with '"' file '"' rest
chip=""; entry=""; to=""; memory="paged"; input=""; selfmod=.false; abi=.true; virtcomm=.true; limit=200000; tape=50000; sprint=.false
arguments=.array~new; strings=.array~new
sets=.array~new; pins=.array~new; netlist=""; place=""; hertz=""; stimuli=""; clocks=1; words=.false
do while rest\=""
  parse var rest o rest
  select
    when o="--sprint" then sprint=.true
    when o="--arg" | o="--env" then do
      rest=rest~strip
      if rest~left(1)='"' then parse var rest '"' t '"' rest
      else parse var rest t rest
      if o="--arg" then arguments~append(t); else strings~append(t)
    end
    when o="--chip" then parse var rest chip rest
    when o="--entry" then parse var rest entry rest
    when o="--to" then parse var rest to rest
    when o="--memory" then parse var rest memory rest
    when o="--steps" then parse var rest limit rest
    when o="--tape" then parse var rest tape rest
    when o="--fpga" then do
      rest=rest~strip
      if rest~left(1)='"' then parse var rest '"' netlist '"' rest
      else parse var rest netlist rest
    end
    when o="--hertz" then parse var rest hertz rest
    when o="--stimuli" then parse var rest stimuli rest
    when o="--fpga-at" then parse var rest place rest
    when o="--fpga-clocks" then parse var rest clocks rest
    when o="--fpga-words" then words=.true
    when o="--pin" then do; parse var rest p rest; pins~append(p); end
    when o="--set" then do
      parse var rest s rest
      sets~append(s)
    end
    when o="--input" then do
      rest=rest~strip
      if rest~left(1)='"' then parse var rest '"' input '"' rest
      else parse var rest input rest
      input=input~changestr("\n","0A"x)
    end
    when o="--stdin" then input=allOfStdin()
    when o="--selfmod" then selfmod=.true
    when o="--virtcomm" then do; parse var rest v rest; if wordpos(v~lower,"on off")=0 then call fault "BAD_COMMAND","--virtcomm needs on or off"; virtcomm=(v~lower=="on"); end
    when o="--no-abi" then abi=.false
    otherwise call fault "BAD_COMMAND","the option" o "is not known","rexx asm.rex help"
  end
end
if \limit~datatype("W") | \tape~datatype("W") then call fault "BAD_COMMAND","--steps and --tape need a number"
s=.stream~new(file)
if s~query("exists")="" then call fault "NO_PROGRAM","there is no file" file
s~open("read"); source=s~charin(1,s~chars); s~close
if command="mi" then do
  if chip="" then chip=chipFor(file)
  if .AsmMachines~realChip(chip)\=="ibm-mi" then call fault "BAD_COMMAND","mi is for the languages of the AS/400, not for" chip
  t=.IbmLanguages~translate(source,chip); if t~isA(.array) then do l over t; say l; end; else say t
  exit 0
end
select
  when .AsmState~isState(source) then do
    if chip\="" | entry\="" | input\=="" then call fault "BAD_COMMAND","a frozen machine keeps its own chip, entry and input"
    machine=.AsmState~new~thaw(source)
    if \abi then machine~cpu~checkAbi=abi
  end
  when .AsmElf~isElf(source) then do
    program=.AsmElf~read(source,entry)
    if chip\="" then if .AsmMachines~realChip(chip)\=program~chip then call fault "BAD_COMMAND","this file is for" program~chip", not" chip
    if selfmod then do s over program~segments; s~perm="rwx"; end
    if arguments~items+strings~items>0 then do      /* a started process with arguments: the name of the file is the first of them */
      if entry\="" then call fault "BAD_COMMAND","--arg and --env are for a program that is started, not for one function of it (--entry)"
      arguments~insert(file,.nil)
      machine=.AsmMachines~machineFor(.AsmMachines~newCpu(program~chip),program,input,memory,max(1,tape),arguments,strings)
    end
    else machine=.AsmMachines~machineFor(.AsmMachines~newCpu(program~chip),program,input,memory,max(1,tape))
    machine~cpu~checkAbi=abi
  end
  otherwise
    if entry\="" then call fault "BAD_COMMAND","--entry is for ELF files"
    if chip="" then chip=chipFor(file)
    machine=.AsmMachines~build(chip,source,input,memory,selfmod,max(1,tape))
    machine~cpu~checkAbi=abi
end
machine~virtcomm=virtcomm
if hertz\=="" | stimuli\=="" then do
  if machine~devices~items=0 then call fault "BAD_COMMAND","--hertz and --stimuli are for microcontrollers with a .soc file"
  if hertz\=="" then do
    if \hertz~datatype("W") then call fault "BAD_COMMAND",hertz "is not a frequency"
    machine~devices[1]~hertz=hertz
  end
  if stimuli\=="" then machine~devices[1]~addStimuli(textOfFile(stimuli))
end
if netlist\=="" then do
  if place="" then call fault "BAD_COMMAND","--fpga needs --fpga-at ADDRESS: where shall the design answer?"
  space=""; if place~pos(":")>0 then parse var place space ":" place
  a=number(place)
  if a==.nil then call fault "BAD_COMMAND",place "is not an address"
  machine~attach(.AsmMachines~newFpga(textOfFile(netlist),clocks,words),a,space~upper)
end
else if place\="" then call fault "BAD_COMMAND","--fpga-at needs --fpga NETLIST"
do x over pins
  parse var x r "=" v
  if machine~devices~items=0 then call fault "BAD_COMMAND","--pin needs --fpga, or a microcontroller with a .soc file"
  wire=.false; do d over machine~devices; if d~hasMethod("ISPLACE") then if d~isPlace(r~upper) & \d~isPin(r~upper) then wire=.true; end
  if v\=="?" & v~upper~right(2)\=="MV" & \wire then v=number(v)
  if v==.nil then call fault "BAD_COMMAND",x "gives no number"
  to=machine~devices[1]
  do d over machine~devices; if d~hasMethod("ISPLACE") then do; if d~isPlace(r~upper) then to=d; end; else if d~pinNames~hasItem(r) then to=d; end
  to~setRegister(r,v)
end
do x over sets
  parse var x r "=" v
  p=machine~cpu~parseRegister(r)
  if p==.nil then call fault "BAD_COMMAND",r "is not a register of" machine~cpu~moduleName
  if v~left(2)~upper="0X" then v=x2d(v~substr(3))
  if v~left(1)="$" then v=x2d(v~substr(2))
  machine~cpu~setRegister(p[1],v)
end
view=.AsmView~new(machine)
select
  when command="check" then do
    view~assemblyNotes
    if machine~program~source~items=0 then do
      n=0
      do s over machine~program~segments; n=n+s~size; end
      say "A program for the" machine~cpu~instructionSet~title~strip":" machine~program~segments~items "segments," n "bytes," machine~program~functions~items "functions, starts at" machine~where(machine~program~entry)"."
      say "Its instructions are checked as they are reached."
      exit 0
    end
    n=0; b=0
    do l over machine~program~listing
      if l~isCode then n=n+1
      b=b+l~length
    end
    say "Right for the" machine~cpu~instructionSet~title~strip":" n "instructions," b "bytes, starts at" machine~where(machine~program~entry)"."
    exit 0
  end
  when command="list" then do
    view~listing
    exit 0
  end
  when command="debug" then do
    .AsmDebugger~new(machine,view,limit)~run
    exit 0
  end
  when command="freeze" then do
    if to="" then call fault "BAD_COMMAND","freeze needs --to FILE"
    how=machine~run(limit)
    if how="REFUSED" then call showFault machine~fault
    f=.AsmState~new~freeze(machine)~save(to)
    say "Frozen after" machine~steps "steps:" f~recordCount "records," f~encoded~length "bytes, SHA-256" f~digest
    exit 0
  end
  when command="witness" then exit witness()
  otherwise nop
end
view~assemblyNotes
if command="trace" then do
  how="STEP_LIMIT"
  do limit
    if \machine~step then do; how=machine~status; leave; end
    s=machine~tapeAt(machine~steps); c=view~statementLine(s); if c\=="" then say c
    say view~stepLine(s)
    if machine~status\="READY" then do; how=machine~status; leave; end
  end
end
else if sprint then how=machine~sprint(limit)
else how=machine~run(limit)
exit view~report(how,limit)

failed:
  f=faultFrom(condition("O"))
  if command="witness" then do
    say "REFUSE" || "09"x || f~code || "09"x || f~line || "09"x || "" || "09"x || c2x(f~message)
    exit 1
  end
  call showFault f
  exit 1
halt:
  say "Stopped."
  exit 130

allOfStdin: procedure                      /* a pipe has no position and may not know its length */
  t=.mutablebuffer~new
  signal on notready
  do forever; t~append(.stdin~charin(,1)); end
notready: return t~string

number: procedure
  use arg v
  if v~left(2)~upper=="0X" then if v~substr(3)~datatype("X") then return x2d(v~substr(3))
  if v~left(1)=="$" then if v~substr(2)~datatype("X") then return x2d(v~substr(2))
  if v~datatype("W") then return v
  return .nil

textOfFile: procedure
  use arg file
  s=.stream~new(file)
  if s~query("exists")="" then call fault "NO_FILE","there is no file" file
  s~open("read"); t=s~charin(1,s~chars); s~close
  return t

fabric: procedure
  use arg file
  if file~left(1)='"' then parse var file '"' file '"'
  if file="" then call fault "BAD_COMMAND","fabric needs a netlist"
  do l over .AsmMachines~newFpga(textOfFile(file))~describe; say l; end
  return 0

witness: procedure expose machine limit
  how=machine~run(limit); t="09"x; out=c2x(machine~environment~output)
  if how="STEP_LIMIT" then do
    say "REFUSE"t"LIMIT_STEPS"t || machine~program~lineAt(machine~cpu~pc) || t || out || t || c2x("no end after" limit "instructions")
    return 1
  end
  if how="REFUSED" then do
    f=machine~fault
    say "REFUSE"t || f~code || t || f~line || t || out || t || c2x(f~message)
    return 1
  end
  if how="EXITED" then v=machine~environment~exitCode
  else v=machine~cpu~resultValue
  if v==.nil then do
    say "REFUSE"t"UNINITIALISED"t"0"t || out || t || c2x("returns without setting the result register")
    return 1
  end
  say "RETURN"t || v || t || out
  return 0

chipFor: procedure
  use arg file
  e=file~substr(file~lastPos(".")+1)~lower
  if wordpos(e,"x68 68k m68 m68k")>0 then return "m68000"
  if wordpos(e,"asm nasm")>0 then return "x86-64"
  if wordpos(e,"rv riscv")>0 then return "riscv32"
  if wordpos(e,"ppc ppc64 p64")>0 then return "ppc64"
  if e="ch32" then return "ch32v003"
  if wordpos(e,"arm thumb")>0 then return "armv4t"
  if wordpos(e,"a65 s65 6502")>0 then return "mos6502"
  if e="z80" then return "z80"
  if wordpos(e,"a51 8051")>0 then return "mcs51"
  if wordpos(e,"avr")>0 then return "atmega328p"
  if wordpos(e,"m3 stm32")>0 then return "stm32f103cb"
  if wordpos(e,"mi emi")>0 then return "ibm-mi"
  if wordpos(e,"cl clp")>0 then return "ibm-cl"
  if wordpos(e,"rpg rpg3")>0 then return "ibm-rpg"
  if wordpos(e,"rpgle rpg4")>0 then return "ibm-rpgle"
  if wordpos(e,"cbl cob cobol cblle")>0 then return "ibm-cobol"
  call fault "UNKNOWN_CHIP","the name" file "does not say which chip it is for","Add --chip and one of:" .AsmMachines~chips~toString("L"," ")

publishedSet: procedure
  use arg chip,m
  if chip="" then call fault "BAD_COMMAND","isa needs a chip:" .AsmMachines~chips~toString("L",", ")
  cpu=.AsmMachines~newCpu(chip); set=cpu~instructionSet; m=m~strip~upper
  if m\=="" then do
    do l over set~describe(m); say l; end
    return 0
  end
  say set~title
  say "Source:" set~source
  say "Byte order:" set~byteOrder"   flags:" set~flags~toString("L"," ")
  say
  do p over set~instructions
    say p~mnemonic~left(9) p~effects~left(7) p~summary
  end
  say
  say set~instructions~items "entries. For one of them: rexx asm.rex isa" set~chip "MNEMONIC"
  return 0

::requires "src/AsmMachines.cls"
::requires "src/AsmFrontEnd.cls"
::requires "src/AsmElf.cls"
::requires "src/AsmState.cls"
::options digits 45
