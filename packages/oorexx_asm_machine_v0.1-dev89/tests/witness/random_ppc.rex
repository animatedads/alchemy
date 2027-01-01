/* random_ppc.rex - random operands for every published form of the ppc64 chip, for unicorn_ppc.py and asm_ppc.py.
 *   rexx random_ppc.rex COUNT_PER_FORM SEED CASEFILE
 * Each case is assembled from text, run here, taken back and checked to be back exactly.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
parse arg per seed file .
.local~rndState=seed
signal on syntax name trouble
line="start"
scratch=x2d("20000000"); code=x2d("10000000"); mid=scratch+8192
cpu=.AsmMachines~newCpu("ppc64"); cpu~checkAbi=.false; asm=.AsmMachines~newAssembler(cpu)
memory=.PagedMemory~new
p=.AsmProgram~new; p~segments~append(.AsmSegment~new(code,4096,"rx","code",copies("00"x,4096),copies("1",4096))); p~entry=code
m=.AsmMachine~new(cpu,memory,.AsmMachines~newEnvironment(cpu))~load(p)
memory~map(scratch,16384,"rw","scratch")
b=.mutablebuffer~new
do i=0 to 16383; b~append(d2c((i*167+(i%32)*13+7)//256)); end
memory~poke(scratch,b~string)
out=.stream~new(file); out~open("write replace")
all=cpu~registerNames; flags=cpu~flagNames
regs=.array~new; fregs=.array~new          /* the floating-point registers (dev56) stand in columns of their own, behind the others: before, after, what is known */
do r over all; if r=="FPSCR" then iterate; if r~left(1)=="F" then fregs~append(r); else regs~append(r); end      /* FPSCR is in no column: float_ppc.py is its witness */
n=0; wrong=0; wrongFlags=0; skipped=0
do ins over cpu~instructionSet~instructions
  if ins~mnemonic=="SC" then iterate
  do f over ins~forms
    do per
      line=ppcText(ins~mnemonic,f)
      bytes=firstCode(asm~assemble(.array~of(" .org" code," "line)))
      memory~poke(code,bytes||copies("00"x,8))
      do r over all; cpu~setRegister(r,pick()); end
      fb=x2b(d2x(rnd(0,65535),4))x2b(d2x(rnd(0,65535),4))      /* no exception enabled, NI 0: with them the chip refuses, and that is tested by itself */
      cpu~fpscrWrite(fb~overlay("000000",25),copies("1",32))
      do r over "R1 R9 R30"~makearray(" "); cpu~setRegister(r,mid+rnd(0,240)); end
      do r over "R7 R10"~makearray(" "); cpu~setRegister(r,rnd(0,60)); end
      if line~pos("arx")+line~pos("cx.")>0 then do r over "R1 R9 R30 R7 R10"~makearray(" "); cpu~setRegister(r,cpu~at(r)-cpu~at(r)//8); end
      cpu~crSet(0,32,rnd(0,65535)*65536+rnd(0,65535))
      cpu~set("PC",code); cpu~set("RESERVED","")
      before=""; do g over flags; cpu~set(g,rnd(0,1)); before=before cpu~at(g); end
      row=line"09"x||c2x(bytes)"09"x||values()"09"x||d2x(xer())
      state=wholeState(); fbefore=fvalues()
      m~step
      if m~status="REFUSED" then do
        row=row"09"x||m~fault~code
        enabled=(m~fault~code=="NOT_MODELLED" & line~word(1)~left(4)=="mtfs")      /* MTFSB1 or MTFSF enabled an exception whose bit the random FPSCR had set: that refusal is the chip's rule */
        if m~fault~code=="NOT_MODELLED" & wordpos(line~word(1),"vsl vsr")>0 then enabled=.true      /* shift counts that differ between the bytes: undefined by the book, refused by the chip (dev70) */
        if wordpos(m~fault~code,"TRAP INVALID_FORM UNMAPPED_ADDRESS")=0 & \enabled then say "UNEXPECTED" line m~fault~string
        skipped=skipped+1
      end
      else do
        i=0
        do g over flags
          i=i+1; e=ins~effects~subchar(i); now=cpu~at(g); was=before~word(i)
          if e="-" & now\==was then do; wrongFlags=wrongFlags+1; say "NOT AS PUBLISHED:" line g was now; end
        end
        known=""; w=""
        do r over regs; known=known known(cpu~at("K."r)); end
        c=m~tapeAt(m~steps)~changes
        do i=1 to c~items by 4
          if c[i]==memory then w=w||d2x(c[i+1])":"c2x(c[i+3]~left(c[i+3]~length%2))","
        end
        row=row"09"x"OK"||"09"x||values()"09"x||known~strip"09"x||d2x(xer())"09"x||d2x(xerKnown())"09"x||d2x(cpu~pc)"09"x||w"-"||"09"x||b2x(cpu~at("K.CR.BITS"))"09"x||fbefore"09"x||fvalues()"09"x||fknown()
      end
      m~back
      if wholeState()\==state then do; wrong=wrong+1; say "NOT BACK:" line; end
      if memory~peek(scratch,16384)\==b~string||copies("1",16384) then do; wrong=wrong+1; say "MEMORY NOT BACK:" line; memory~poke(scratch,b~string); end
      out~lineout(row); n=n+1
    end
  end
end
out~close
say n "ppc64 instructions run and taken back;" wrong "did not come back exactly;" wrongFlags "flags not as published;" skipped "refused"
exit wrong+wrongFlags>0
trouble:
  co=condition("O"); f=faultFrom(co); say "TROUBLE" line":" f~string f~hint sigl
  exit 2
firstCode: procedure
  use arg p
  do l over p~listing; if l~isCode then return l~bytes; end
fvalues: procedure expose cpu fregs
  t=""
  do r over fregs; t=t d2x(cpu~at(r)); end
  return t~strip
fknown: procedure expose cpu fregs
  t=""
  do r over fregs; t=t known(cpu~at("K."r)); end
  return t~strip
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
xer: procedure expose cpu
  t=0
  do i=1 to 5
    if cpu~at("SO OV CA OV32 CA32"~word(i))==1 then t=t+x2d("80000000 40000000 20000000 00080000 00040000"~word(i))
  end
  return t
xerKnown: procedure expose cpu
  t=0
  do i=1 to 5
    if cpu~at("SO OV CA OV32 CA32"~word(i))\=="?" then t=t+x2d("80000000 40000000 20000000 00080000 00040000"~word(i))
  end
  return t
wholeState: procedure expose cpu all flags
  t=cpu~pc cpu~at("K.CR.BITS") cpu~at("RESERVED")
  do r over all; t=t cpu~at(r) cpu~at("K."r); end
  t=t cpu~at("K.FPSCR.BITS")
  do g over flags; t=t cpu~at(g); end
  return t
::requires "AsmMachines.cls"
::options digits 45
::routine rnd
  use arg low,high
  .local~rndState=(.local~rndState*25214903917+11)//281474976710656
  return low+.local~rndState%65536//(high-low+1)
::routine word32
  select case rnd(1,8)
    when 1 then return 0
    when 2 then return 4294967295
    when 3 then return 2147483648
    when 4 then return 2147483647
    when 5 then return rnd(0,300)
    when 6 then return 4294967295-rnd(0,300)
    otherwise return rnd(0,65535)*65536+rnd(0,65535)
  end
::routine pick                              /* 64 bits, with the edges often */
  select case rnd(1,6)
    when 1 then return word32()
    when 2 then return 18446744069414584320+word32()
    when 3 then return 9223372036854775808+rnd(0,1)*word32()
    when 4 then return 9223372036854775807-rnd(0,300)
    otherwise return word32()*4294967296+word32()
  end
::routine ppcText
  use arg m,f
  memory=.Ppc64~new(.AsmMachines~publishedSet("ppc64"))~memoryKind(m,f~chip~has("RB"))
  based=(memory\==.nil) | wordpos(m,"LMW STMW LWARX LDARX STWCX. STDCX. LBARX LHARX STBCX. STHCX. LVX STVX LVXL STVXL LVSL LVSR LVEBX LVEHX LVEWX STVEBX STVEHX STVEWX")>0
  name=m
  if f~chip~has("OE") then if rnd(0,1) then name=name"O"
  if f~chip~has("Rc") then if rnd(0,1) then name=name"."
  if f~chip~has("LK") then if rnd(0,1) then name=name"L"
  aa=0
  if f~chip~has("AA") then if rnd(0,3)=0 then do; name=name"A"; aa=1; end
  t=""; first=""
  do o over f~operands
    select
      when o="RA" & based then do
        x="1 9 30"~word(rnd(1,3))
        if m="LMW" then x=1
      end
      when o="RB" & based then do
        x="7 10"~word(rnd(1,2))
      end
      when wordpos(o,"RT RS RA RB RC")>0 then do
        x=rnd(0,31)
        if based then do until wordpos(x,"1 9 30 7 10")=0; x=rnd(2,31); end
        if m="LMW" | m="STMW" then x=rnd(20,31)
      end
      when o="D(RA)" then x=rnd(-300,300)"("||"1 9 30"~word(rnd(1,3))")"
      when o="DS(RA)" then x=rnd(-75,75)*4"("||"1 9 30"~word(rnd(1,3))")"
      when o="SI" then do; x=rnd(-32768,32767); if rnd(1,4)=1 then x=rnd(-3,3); end
      when o="UI" then do; x=rnd(0,65535); if rnd(1,5)=1 then x=0; end
      when wordpos(o,"SH MB ME")>0 then x=rnd(0,31)
      when wordpos(o,"sh mb me")>0 then x=rnd(0,63)
      when o="BF" | o="BFA" then x=rnd(0,7)
      when o="L" then x=rnd(0,1)
      when o="BO" then do
        x=rnd(0,31)
        if m="BCCTR" then x=x-x//8+4+x//4
      end
      when wordpos(o,"BI BT BA BB BC TO")>0 then x=rnd(0,31)
      when o="BH" then x=0
      when o="FXM" then do
        x=rnd(0,255)
        if m~pos("OCRF")>0 then x=2**rnd(0,7)
      end
      when wordpos(o,"VRT VRS VRA VRB VRC")>0 then x=rnd(0,31)      /* the vector facility (dev70) */
      when wordpos(o,"XT XA XB XC")>0 then x=rnd(0,63)      /* VSX (Ppc64Vsx.cls) */
      when o="DM" | o="SHW" then x=rnd(0,3)
      when o="UIM" & m=="XXSPLTW" then x=rnd(0,3)
      when o="UIM" & wordpos(m,"VCFSX VCFUX VCTSXS VCTUXS")>0 then x=rnd(0,31)      /* a power of two, not an element (Ppc64VectorFloat.cls) */
      when o="UIM" then x=rnd(0,16/"1 2 4"~word(pos(m~right(1),"BHW"))-1)
      when o="SIM" then x=rnd(-16,15)
      when o="SHB" then x=rnd(0,15)
      when o="SPR" then x="1 8 9"~word(rnd(1,3))
      when o="target" then do
        if aa then x=rnd(1,500)*4
        else x=".+"rnd(1,500)*4
      end
      otherwise x=0
    end
    if t\=="" then t=t","
    t=t||x
  end
  return name~lower t
