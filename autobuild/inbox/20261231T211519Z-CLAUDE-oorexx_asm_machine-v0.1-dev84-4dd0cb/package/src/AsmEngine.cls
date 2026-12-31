/* AsmEngine.cls - puts the parts that one chip needs into one source text without files and ::requires.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *   text=.AsmEngine~text("z80",.true)  the same with the FPGA interface
 *   text=.AsmEngine~text("z80")        entry asmRun(request, job, step), see AsmRun.cls */
::requires "AsmState.cls"
::requires "AsmRun.cls"
::options digits 45

::class AsmEngine public
::constant module_version "0.1-dev84"
::constant module_lastChanged "2026-12-31"
/* chip: its class, its environment, its files */
::method parts class
  use arg chip
  select case chip
    when "x86-64" then return .array~of("X86_64","LinuxEnvironment","AsmFloat X86_Sse X86_64")
    when "m68000" then return .array~of("M68000","Easy68kEnvironment","M68000")
    when "riscv32" then return .array~of("RiscV32","LinuxCalls","AsmPlain RiscV32")
    when "ch32v003" then return .array~of("Ch32V003","Ch32Board","AsmPlain RiscV32 Ch32V003")
    when "armv4t" then return .array~of("ArmV4T","LinuxCalls","AsmPlain ArmV4T")
    when "mos6502" then return .array~of("Mos6502","KernalEnvironment","AsmPlain Mos6502")
    when "z80" then return .array~of("Z80","CpmEnvironment","AsmPlain Z80")
    when "atmega328p", "atmega2560" then return .array~of("Avr","AvrBoard","AsmPlain SocDevice AvrParts Avr","AvrSoc","avr8")
    when "ibm-mi" then return .array~of("MiCpu","MiJob","AsmPlain IbmMi")
    when "ppc64" then return .array~of("Ppc64","LinuxCalls","AsmPlain Ppc64Float Ppc64Vector Ppc64VectorFloat Ppc64Vsx Ppc64")
    when "stm32f103cb" then return .array~of("CortexM","CortexBoard","AsmPlain SocDevice CortexParts Stm32Buses Stm32Parts CortexM","Stm32Soc","armv7m")
    otherwise return .array~of("Mcs51","Mcs51Board","AsmPlain Mcs51")
  end
::method text class
  use arg chip,fpga=.false
  chip=.AsmMachines~realChip(chip); p=self~parts(chip); set=.AsmMachines~publishedSet(chip)
  here=.context~package~name; here=here~left(here~lastPos("/"))
  want="ASMENVIRONMENT ASMPLAINCPU BITPATTERN ASMSEGMENT ASMPROGRAM ASMLINE ASMRESERVE" p[2]
  leave="ASMEXPRESSION ASMASSEMBLER ASMPLAINASSEMBLER ASMPLACE CACHEMEMORY SPARSEMEMORY ASMFROZENSTATE" p[1]"ASSEMBLER RISCV32ASSEMBLER MIASSEMBLER MIDECLARED"
  others="LINUXENVIRONMENT EASY68KENVIRONMENT LINUXCALLS"
  do w over others~makearray(" "); if w\==p[2]~upper then leave=leave w; end
  out=.mutablebuffer~new; digits_=45
  if p[3]~pos("AsmFloat")>0 then digits_=60
  if p[3]~pos("Ppc64Float")>0 then digits_=160      /* its arithmetic holds a product of two doubles beside a third that lies far below */
  if p[3]~pos("IbmMi")>0 then digits_=70
  out~append("/* oorexx_asm_machine" self~module_version", the engine for" chip". Architecture: Tom Dyer. Code: Claude (Opus 5.6). */"||"0A"x)
  out~append("::options digits" digits_||"0A"x)
  if fpga then more="FpgaFabric FpgaDevice"
  else more=""
  do f over ("AsmMachineCore AsmEnvironment AsmAssembler InstructionSet" p[3] more "AsmState AsmRun")~space~makearray(" ")
    self~shorten(out,here||f".cls",leave~upper)
  end
  /* the catalogue, for this chip alone */
  env=".CHIP_ENV~new"
  if p[2]=="LinuxCalls" then do
    if chip="armv4t" then env=".LinuxCalls~new('Linux system calls',.array~of('R7','R0','R1','R2'),.array~of(3,4,1,248))"
    else if chip="ppc64" then env=".LinuxCalls~new('Linux system calls',.array~of('R0','R3','R4','R5'),.array~of(3,4,1,234))"
    else env=".LinuxCalls~new('Linux system calls',.array~of('A7','A0','A1','A2'),.array~of(63,64,93,94))"
  end
  soc=""; if p[4]\==.nil then soc=",.SocFile~new(asmSoc())"
  do l over .array~of("::class AsmMachines public","::method realChip class","return '"chip"'","::method newCpu class","use arg n","if n\=='"chip"' then call fault 'UNKNOWN_CHIP','this engine is for" chip", not' n",-
      "return ."p[1]"~new(.InstructionSet~new(asmIsa())"soc")","::method newEnvironment class",env~changestr(".CHIP_ENV","return ."p[2])~changestr(".LinuxCalls~","return .LinuxCalls~"),"::method newMemory class","return .PagedMemory~new","::method newDevice class")
    out~append(l||"0A"x)
  end
  if soc\=="" then out~append("use arg s_,o_; if s_=='"||.context~package~findClass(p[4])~stateSchemaName||"' then return ."p[4]"~new(.SocFile~new(asmSoc()),o_)"||"0A"x)
  if \fpga then out~append("return .nil"||"0A"x)
  else do
    do l over .array~of("use arg s,o","if s\=='"||.FpgaDevice~stateSchemaName||"' then return .nil","d=.FpgaDevice~new(o['text'],.FpgaCells~new(.array~of(fpgaPrimitives())),o['clocksPerUnit'],o['words'])","d~patience=o['patience']","return d","::routine fpgaPrimitives private","a=.array~new")
      out~append(l||"0A"x)
    end
    do name over .array~of("ice40","gowin")
      s=.stream~new(.AsmMachines~isaDirectory"../fpga/"name".cells"); s~open("read")
      do l over s~arrayin; if l\="" & l~left(1)\="#" & wordpos(l~word(1),"title: source:")=0 then out~append("a~append('"l~space~changestr("'","''")"')"||"0A"x); end
      s~close
    end
    out~append("return a"||"0A"x)
  end
  if soc\=="" then do
    out~append("::routine asmSoc private"||"0A"x||"a=.array~new"||"0A"x)
    s=.stream~new(.AsmMachines~isaDirectory"../soc/"chip".soc"); s~open("read")
    do l over s~arrayin; if l\=="" & l~left(1)\=="#" & l~word(1)\="source:" then out~append("a~append('"l~space"')"||"0A"x); end
    s~close; out~append("return a"||"0A"x)
  end
  do l over .array~of("::routine asmIsa private","a=.array~new"); out~append(l||"0A"x); end
  isa=chip; if soc\=="" then isa=p[5]
  s=.stream~new(.AsmMachines~isaDirectory||isa".isa"); s~open("read")
  do l over s~arrayin
    if l="" | l~left(1)="#" | l~left(1)="!" then iterate          /* refusals are the assembler's */
    if l~word(1)=="alias:" | l~word(1)=="generic:" then if chip\=="m68000" then iterate
    if l~word(1)=="=" then do; parse var l m "|" "|" e; l=m"||"e; end      /* the description stays at home */
    out~append("a~append('"l~changestr("'","''")"')"||"0A"x)
  end
  s~close
  out~append("return a"||"0A"x)
  return out~string
::method shorten class private             /* source without comments, indentation, unused classes and evidence constants */
  use arg out,path,leave
  s=.stream~new(path); s~open("read"); on=.true; comment=.false
  do l over s~arrayin
    l=l~strip
    if comment then do; if l~pos("*/")=0 then iterate; l=l~substr(l~pos("*/")+2)~strip; comment=.false; end
    k=0; q=""; cut=.false
    do i=1 to l~length                        /* a comment outside quotes */
      c=l~subchar(i)
      if q\=="" then do; if c==q then q=""; iterate; end
      if c=="'" | c=='"' then q=c
      else if c=="/" then if l~substr(i+1,1)=="*" then do; k=i; leave; end
    end
    if k>0 then do
      e=l~pos("*/",k+2)
      if e=0 then do; comment=.true; l=l~left(k-1)~strip; end
      else l=(l~left(k-1) l~substr(e+2))~strip
    end
    if l=="" then iterate
    parse upper var l w name .
    if w=="::REQUIRES" | w=="::OPTIONS" then iterate
    if w=="::CONSTANT" then if name~left(7)=="MODULE_" then iterate
    if w=="::CLASS" then on=(wordpos(name,leave)=0)
    if w=="::ROUTINE" then on=.true
    if on then out~append(l||"0A"x)
  end
  s~close
