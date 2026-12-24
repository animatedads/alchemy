/* random_chip.rex - random operands for every RISC-V, ARM or Thumb form, for unicorn_chip.
 *   rexx random_chip.rex riscv|ch32|arm|thumb COUNT_PER_FORM SEED CASEFILE
 * Each case is assembled from text, run here, taken back and checked to be back exactly.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg kind per seed file .
.local~rndState=seed
signal on syntax name trouble
chip="armv4t"; line="start"
if kind="riscv" then chip="riscv32"
if kind="ch32" then chip="ch32v003"
thumb=(kind="thumb"); rv=(kind="riscv" | kind="ch32")
scratch=x2d("20000000"); code=x2d("10000000"); mid=scratch+8192
cpu=.AsmMachines~newCpu(chip); cpu~checkAbi=.false; asm=.AsmMachines~newAssembler(cpu)
memory=.PagedMemory~new
p=.AsmProgram~new; p~segments~append(.AsmSegment~new(code,4096,"rx","code",copies("00"x,4096),copies("1",4096))); p~entry=code+thumb
board=.AsmMachines~newEnvironment(cpu)
if kind="ch32" then board=.AsmMachines~newEnvironment(.AsmMachines~newCpu("riscv32"))   /* the core alone, without its board */
m=.AsmMachine~new(cpu,memory,board)~load(p)
memory~map(scratch,16384,"rw","scratch")
b=.mutablebuffer~new
do i=0 to 16383; b~append(d2c((i*167+(i%32)*13+7)//256)); end
memory~poke(scratch,b~string)
out=.stream~new(file); out~open("write replace")
regs=cpu~registerNames; flags=cpu~flagNames
n=0; wrong=0; wrongFlags=0; skipped=0
do ins over cpu~instructionSet~instructions
  if wordpos(ins~mnemonic,"ECALL EBREAK C.EBREAK SWI MRS MSR")>0 then iterate
  do f over ins~forms
    if \rv then if (f~sizes[1]="Thumb")\=thumb then iterate
    do per
      if rv then line=riscvText(ins~mnemonic,f,kind="ch32")
      else if thumb then line=thumbText(ins~mnemonic,f)
      else line=armText(ins~mnemonic,f)
      src=.array~of(" .org" code," "line)
      if thumb then src=.array~of(" .thumb"," .org" code," "line)
      bytes=firstCode(asm~assemble(src))
      memory~poke(code,bytes||copies("00"x,8))
      do r over regs; if r\=="ZERO" then cpu~setRegister(r,pick()); end
      if rv then do; bases="SP S0 A3 T3"; small="A4 T5"; end
      if kind="ch32" then do; bases="SP S0 A3"; small="A4"; end
      else do; bases="SP R5 R6 R9"; small="R7 R3"; end
      step=4
      if line~upper~pos("LDRH")+line~upper~pos("STRH")+line~upper~pos("SH ")=99 then step=2
      do r over bases~makearray(" "); cpu~setRegister(r,mid+step*rnd(0,60)); end
      do r over small~makearray(" "); cpu~setRegister(r,4*rnd(0,15)); end
      cpu~set("PC",code); if \rv then cpu~set("T",thumb)
      if rv then cpu~set("RESERVED","")
      before=""; do g over flags; cpu~set(g,rnd(0,1)); before=before cpu~at(g); end
      row=line~translate(" ","09"x)"09"x||c2x(bytes)"09"x||values()"09"x||d2x(flagBits())
      state=wholeState()
      m~step
      if m~status="REFUSED" then do
        row=row"09"x||m~fault~code
        if wordpos(m~fault~code,"UNDEFINED_RESULT ADDRESS_ERROR UNMAPPED_ADDRESS PRIVILEGED ENDLESS_LOOP EXECUTE_DATA")=0 then say "UNEXPECTED" line m~fault~string
        skipped=skipped+1
      end
      else do
        i=0
        do g over flags
          i=i+1; e=ins~effects~subchar(i); now=cpu~at(g); was=before~word(i)
          if (e="-" & now\==was) | (e="0" & now\==0) | (e="u" & now\=="?") then do; wrongFlags=wrongFlags+1; say "NOT AS PUBLISHED:" line g was now; end
        end
        known=""; mk=0; i=0; w=""
        do r over regs; known=known known(cpu~at("K."r)); end
        do g over flags; if cpu~at(g)\="?" then mk=mk+2**(31-i); i=i+1; end
        c=m~tapeAt(m~steps)~changes
        do i=1 to c~items by 4
          if c[i]==memory then w=w||d2x(c[i+1])":"c2x(c[i+3]~left(c[i+3]~length%2))","
        end
        row=row"09"x"OK"||"09"x||values()"09"x||known~strip"09"x||d2x(flagBits())"09"x||d2x(mk)"09"x||d2x(cpu~pc)"09"x||w"-"
      end
      m~back
      if wholeState()\==state then do; wrong=wrong+1; say "NOT BACK:" line; end
      if memory~peek(scratch,16384)\==b~string||copies("1",16384) then do; wrong=wrong+1; say "MEMORY NOT BACK:" line; memory~poke(scratch,b~string); end
      out~lineout(row); n=n+1
    end
  end
end
out~close
say n kind "instructions run and taken back;" wrong "did not come back exactly;" wrongFlags "flags not as published;" skipped "refused"
exit wrong+wrongFlags>0
trouble:
  co=condition("O"); f=faultFrom(co); say "TROUBLE" line":" f~string f~hint sigl
  exit 2
firstCode: procedure
  use arg p
  do l over p~listing; if l~isCode then return l~bytes; end
values: procedure expose cpu regs
  t=""
  do r over regs; t=t d2x(cpu~at(r)); end
  return t~strip
known: procedure
  use arg k
  t=""
  do i=k~length to 1 by -1
    if k~subchar(i)=1 then t=t"FF"
    else t=t"00"
  end
  return t
flagBits: procedure expose cpu flags
  t=0; i=31
  do g over flags; if cpu~at(g)==1 then t=t+2**i; i=i-1; end
  return t
wholeState: procedure expose cpu regs flags
  t=cpu~pc cpu~at("T")
  do r over regs; t=t cpu~at(r) cpu~at("K."r); end
  do g over flags; t=t cpu~at(g); end
  return t
::requires "AsmMachines.cls"
::options digits 45
::routine rnd
  use arg low,high
  .local~rndState=(.local~rndState*25214903917+11)//281474976710656
  return low+.local~rndState%65536//(high-low+1)
::routine pick
  select case rnd(1,8)
    when 1 then return 0
    when 2 then return 4294967295
    when 3 then return 2147483648
    when 4 then return 2147483647
    when 5 then return rnd(0,300)
    when 6 then return 4294967295-rnd(0,300)
    otherwise return rnd(0,65535)*65536+rnd(0,65535)
  end
::routine riscvText
  use arg m,f,few
  if m~left(2)="C." then return shortText(m,f,few)
  rr="zero ra sp gp tp t0 t1 t2 s0 s1 a0 a1 a2 a3 a4 a5 a6 a7 s2 s3 t3 t4 t5 t6"
  t=""
  n=1
  if m~right(1)="W" | m~right(2)=".W" then n=4
  if m~pos("H")=2 then n=2
  if m="JALR" then n=4
  do o over f~operands
    base="sp s0 a3 t3"~word(rnd(1,4-few))
    select
      when wordpos(o,"rd rs1 rs2")>0 then x=rr~word(rnd(1,24-8*few))
      when o="imm" then x=rnd(-2048,2047)
      when o="shamt" then x=rnd(0,31)
      when o="uimm" then x=rnd(0,1048575)
      when o="label" then x=".+"rnd(1,500)*4
      when o="(rs1)" then x="("base")"
      otherwise x=rnd(-100,100)*n"("base")"
    end
    if t\=="" then t=t","
    t=t||x
  end
  return m t
/* A compressed form: any value its pattern can hold, read from the published pattern itself. */
::routine shortText
  use arg m,f,few
  rr="ra sp gp tp t0 t1 t2 s0 s1 a0 a1 a2 a3 a4 a5 a6 a7 s2 s3 t3 t4 t5 t6"; t=""; v=0
  if few then rr=rr~subword(1,15)
  do n over f~chip~fields~allIndexes
    if n~pos("imm")=0 then iterate
    low=99; high=0
    do c over f~chip~fields[n]; low=min(low,c[2]); high=max(high,c[2]); end
    if n~pos("u")>0 then v=2**low*rnd(0,2**(high+1-low)-1)
    else v=2**low*rnd(-(2**(high-low)),2**(high-low)-1)
    if v=0 then if n~left(2)="nz" then v=2**low
  end
  do o over f~operands
    select
      when o="rd'" | o="rs2'" then x="s0 s1 a0 a1 a2 a3 a4 a5"~word(rnd(1,8))
      when o="rs1'" then x="s0 a3 a4"~word(rnd(1,3))
      when o="rd" | o="rs1" | o="rs2" then x=rr~word(rnd(1,rr~words))
      when o="uimm(rs1')" then x=v"("||"s0 a3"~word(rnd(1,2))")"
      when o="uimm(sp)" then x=v"(sp)"
      when o="sp" then x="sp"
      when o="label" then do; if v=0 then v=2; x=".+"v; end
      when o="upper" then x=(v%4096+1048576)//1048576
      otherwise x=v
    end
    if m="C.LUI" & o="rd" & x="sp" then x="ra"
    if t\=="" then t=t","
    t=t||x
  end
  return m t
::routine armReg
  use arg top=14
  if rnd(1,8)>1 then top=min(top,10)
  return "r"rnd(0,top)
::routine armImm
  v=rnd(0,255); r=2*rnd(0,15)
  if rnd(1,2)=1 then r=0
  return (v*2**(32-r)//4294967296+v%2**r)//4294967296
::routine armText
  use arg m,f
  cond=""
  if rnd(1,4)=1 then cond=armConditions()[rnd(1,14)]
  base="sp r5 r6 r9"~word(rnd(1,4)); w=f~operands; o=f~operandText
  select
    when o~pos("op2")>0 then do
      s=""
      if wordpos(m,"TST TEQ CMP CMN")=0 then if rnd(1,2)=1 then s="S"
      t=armReg()
      if w~items=3 then t=t","armReg()
      select case rnd(1,4)
        when 1 then t=t",#"armImm()
        when 2 then t=t","armReg()
        when 3 then do
          ty="lsl lsr asr ror rrx"~word(rnd(1,5)); t=t","armReg()","ty
          if ty\="rrx" then t=t "#"rnd(1,31)
        end
        otherwise t=t","armReg()"," "lsl lsr asr ror"~word(rnd(1,4)) "r"rnd(0,10)
      end
      return m||s||cond t
    end
    when o~left(8)="Rd, addr" then do
      s=""; n=4
      if o="Rd, address" then do; if rnd(1,2)=1 then do; s="B"; n=1; end; end
      else do; n=1; if m~pos("H")>0 then n=2; end
      sign="-"~copies(rnd(0,1)); k=rnd(0,60)*n
      select case rnd(1,3)
        when 1 then a=",#"sign||k
        when 2 then a=","sign"r7"
        otherwise if o="Rd, address" then a=","sign"r3,lsl #"rnd(0,3)
          else a=",#"sign||k
      end
      if rnd(1,3)=1 then t="["base"]"a
      else t="["base||a"]"||"!"~copies(rnd(0,1))
      return m||s||cond armReg()","t
    end
    when m="LDM" | m="STM" then return m||"ia ib da db"~word(rnd(1,4))||cond base||"!"~copies(rnd(0,1))",{"armList(14)"}"
    when m="SWP" then return m||"B"~copies(rnd(0,1))||cond "r"rnd(0,4)",r"rnd(0,12)",["base"]"
    when m="B" | m="BL" then return m||cond ".+"rnd(2,900)*4
    when m="BX" then return m||cond "r"rnd(0,14)
    otherwise
      t=""
      do w~items; t=t",r"rnd(0,12); end
      s=""
      if rnd(1,2)=1 then s="S"
      return m||s||cond t~strip("L",",")
  end
::routine armList
  use arg top
  t=""
  do i=0 to top
    if i=13 then iterate
    if rnd(1,4)=1 then t=t",r"i
  end
  if t="" then t=",r1"
  return t~strip("L",",")
::routine thumbText
  use arg m,f
  o=f~operandText; t=""; e=f~encoding~space(0)
  if o="cond" then return m||armConditions()[rnd(1,14)] ".+"rnd(-60,120)*2+4
  if m="B" | m="BL" then return m ".+"rnd(-900,900)*2+4
  n=4
  if m~right(1)="H" then n=2
  if m~right(1)="B" then n=1
  if o~pos("[")>0 then w=.array~of("Rd","[")
  else w=f~operands
  do x over w
    select
      when x="Hd" then do; a="r"rnd(0,12); high=(a~substr(2)>7); end
      when x="Hs" then do
        a="r"rnd(0,14)
        if o="Hd, Hs" then if \high then a="r"rnd(8,14)
      end
      when x="Rb!" then a="r"rnd(5,6)"!"
      when x~length=2 & x~left(1)="R" then a="r"rnd(0,7)
      when x="imm" then do
        a=rnd(0,2**e~countstr("i")-1)
        if o~pos("SP")+o~pos("PC")>0 then a=a*4
        if m="LSR" | m="ASR" then a=max(a,1)
        a="#"a
      end
      when x="list" then do
        a=armList(7)
        if m="PUSH" then a=a",lr"
        if m="POP" & rnd(1,2)=1 then a=a",pc"
        a="{"a"}"
      end
      when x="[" then do
        bs="r"rnd(5,6)
        if o~pos("SP")>0 then a="[sp,#"rnd(0,200)*4"]"
        else if o~pos("Ro")>0 then a="["bs",r7]"
        else a="["bs",#"rnd(0,31)*n"]"
      end
      when x="pcrel" then a=".+"rnd(0,100)*4+4
      otherwise a=x
    end
    if t\=="" then t=t","
    t=t||a
  end
  s=""
  if wordpos(o,"SP, imm")+wordpos(o,"Rd, PC, imm")=0 & t~left(3)\="SP," & o~pos("SP")+o~pos("PC")+o~pos("[")+o~pos("list")+o~pos("Hd")+o~pos("Hs")=0 & wordpos(m,"TST CMP CMN LDR")=0 then s="S"
  return m||s t
