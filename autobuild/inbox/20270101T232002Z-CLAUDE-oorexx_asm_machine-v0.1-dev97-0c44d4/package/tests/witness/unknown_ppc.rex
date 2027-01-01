/* unknown_ppc.rex - bytes without a value: never claimed to be known.
 *   rexx unknown_ppc.rex COUNT_PER_FORM SEED
 * Every form runs twice.  Some bytes of its registers are marked as not known, and the two runs differ
 * exactly in those bytes.  Whatever the chip then calls known - a byte of a register, a bit of CR, a flag,
 * a byte written to memory, the next address - must be the same in both runs, and a run that is refused
 * must be refused in both.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
parse arg per seed .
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
regs=cpu~registerNames; flags=cpu~flagNames
n=0; wrong=0; refused=0; partly=0
do ins over cpu~instructionSet~instructions
  if ins~mnemonic=="SC" then iterate
  do f over ins~forms
    do per
      line=ppcText(ins~mnemonic,f)
      bytes=firstCode(asm~assemble(.array~of(" .org" code," "line)))
      memory~poke(code,bytes||copies("00"x,8))
      /* one set of values and of marks, then two fillings of the unknown bytes */
      vals=.directory~new; marks=.directory~new
      do r over regs
        vals[r]=pick(); k=copies("1",cpu~registerSize(r))
        if r\=="CR" & r\=="FPSCR" then select case rnd(1,6)
          when 1 then k="11110000"
          when 2 then do; k=""; do 8; k=k||(rnd(1,4)>1); end; end
          when 3 then k="00000000"
          otherwise nop
        end
        if k~length<cpu~registerSize(r) then k=k||k      /* a vector register has 16 bytes */
        marks[r]=k
      end
      bitMarks=.directory~new                   /* some registers are marked bit by bit */
      do r over regs
        if r~left(1)\=="R" | rnd(1,5)>1 then iterate
        kb=""; do 64; kb=kb||(rnd(1,3)>1); end
        k=""; do i=8 to 1 by -1; k=k||(kb~substr(i*8-7,8)~pos("0")=0); end
        bitMarks[r]=kb; marks[r]=k
      end
      do r over "R1 R9 R30"~makearray(" "); vals[r]=mid+rnd(0,240); if rnd(1,5)>1 then marks[r]="11111111"; end
      do r over "R7 R10"~makearray(" "); vals[r]=rnd(0,60); if rnd(1,5)>1 then marks[r]="11111111"; end
      do r over "R1 R9 R30 R7 R10"~makearray(" "); if marks[r]=="11111111" then bitMarks~remove(r); end
      crv=rnd(0,65535)*65536+rnd(0,65535); crk=""; do 32; crk=crk||(rnd(1,5)>1); end
      /* FPSCR is marked bit by bit, as CR is.  Mostly no exception is enabled and NI is 0: with them the chip refuses, and that is tested by itself. */
      fpv=x2b(d2x(rnd(0,65535),4))x2b(d2x(rnd(0,65535),4)); fpk=""; do 32; fpk=fpk||(rnd(1,5)>1); end
      if rnd(1,8)>1 then do; fpv=fpv~overlay("000000",25); fpk=fpk~overlay("111111",25); end
      fl=""; do g over flags; fl=fl "0 1 ?"~word(rnd(1,3+(rnd(1,3)=1))//3+1); end
      seen=.array~new
      do run=1 to 2
        do r over regs
          v=vals[r]; k=marks[r]; size=cpu~registerSize(r)
          if bitMarks~hasIndex(r) then do
            kb=bitMarks[r]
            do j=1 to 64; if kb~subchar(j)=="0" then v=v-(v%2**(64-j)//2)*2**(64-j)+rnd(0,1)*2**(64-j); end
            cpu~set(r,v); cpu~set("K."r,k); cpu~set("K."r".BITS",kb)
            iterate
          end
          do j=1 to size
            if k~subchar(j)=="0" then v=v-(v%pow256(j-1)//256)*pow256(j-1)+rnd(0,255)*pow256(j-1)
          end
          cpu~set(r,v); cpu~set("K."r,k); if r~left(1)=="R" then cpu~set("K."r".BITS","")
        end
        fv=fpv
        do j=1 to 32; if fpk~subchar(j)=="0" then fv=fv~overlay(rnd(0,1),j); end
        cpu~fpscrWrite(fv,fpk)
        cv=crv
        do j=1 to 32; if crk~subchar(j)=="0" then cv=cv-(cv%2**(32-j)//2)*2**(32-j)+rnd(0,1)*2**(32-j); end
        cpu~crSet(0,32,cv,crk)
        cpu~set("PC",code); cpu~set("RESERVED","")
        i=0; do g over flags; i=i+1; v=fl~word(i); cpu~set(g,v); end
        m~step
        if m~status="REFUSED" then seen[run]="REFUSED" m~fault~code
        else do
          t=cpu~pc cpu~at("K.CR.BITS") cpu~at("K.CR")
          fb=cpu~fpscrBits; fk=cpu~at("K.FPSCR.BITS"); t=t "FPSCR "
          do j=1 to 32; if fk~subchar(j)=="1" then t=t||fb~subchar(j); else t=t"?"; end
          do r over regs
            if r=="CR" | r=="FPSCR" then iterate
            v=cpu~at(r); k=cpu~at("K."r); t=t k; kb=""
            if r~left(1)=="R" then kb=cpu~at("K."r".BITS")
            if kb\=="" then do
              if cpu~kBytesOf(kb)\==k then t=t "BYTES AND BITS DISAGREE"
              vb=x2b(d2x(v,16)); t=t kb":"
              do j=1 to 64; if kb~subchar(j)=="1" then t=t||vb~subchar(j); end
            end
            else do j=1 to k~length; if k~subchar(j)=="1" then t=t||"."v%pow256(j-1)//256; end
          end
          cb=x2b(d2x(cpu~at("CR"),8)); ck=cpu~at("K.CR.BITS")
          do j=1 to 32; if ck~subchar(j)=="1" then t=t||cb~subchar(j); else t=t"?"; end
          do g over flags; t=t cpu~at(g); end
          c=m~tapeAt(m~steps)~changes
          do i=1 to c~items by 4
            if c[i]==memory then do
              data=c[i+3]; h=data~length%2; kn=data~substr(h+1); t=t d2x(c[i+1])":"kn":"
              do j=1 to h; if kn~subchar(j)=="1" then t=t||c2x(data~subchar(j)); end
            end
          end
          seen[run]=t
          if t~pos("0")>0 then nop
        end
        m~back
        if memory~peek(scratch,16384)\==b~string||copies("1",16384) then memory~poke(scratch,b~string)
      end
      n=n+1
      if seen[1]~left(7)=="REFUSED" then refused=refused+1
      if seen[1]\==seen[2] then do
        wrong=wrong+1
        if wrong<=12 then do; say "CLAIMED KNOWN, BUT IT DEPENDS ON AN UNKNOWN BYTE:" line; say "  1:" seen[1]~left(300); say "  2:" seen[2]~left(300); end
      end
    end
  end
end
say n "ppc64 instructions run twice with different unknown bytes;" refused "refused both times or once;" wrong "claimed a value that the unknown bytes changed"
exit wrong>0
trouble:
  co=condition("O"); f=faultFrom(co); say "TROUBLE" line":" f~string f~hint sigl
  exit 2
firstCode: procedure
  use arg p
  do l over p~listing; if l~isCode then return l~bytes; end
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
  based=(memory\==.nil) | wordpos(m,"LMW STMW LWARX LDARX STWCX. STDCX. LBARX LHARX STBCX. STHCX.")>0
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
