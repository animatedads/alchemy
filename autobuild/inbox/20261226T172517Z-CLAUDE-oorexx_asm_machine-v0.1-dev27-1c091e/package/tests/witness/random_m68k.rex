/* random_m68k.rex - random operands for every published MC68000 form, for qemu_m68k.
 *   rexx random_m68k.rex COUNT_PER_FORM_AND_SIZE SEED CASEFILE [SOURCEFILE]
 * Each case is assembled from text, run here, taken back and checked to be back exactly.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg per seed file src .
.local~rndState=seed
signal on syntax name trouble
scratch=131072; code=4096
cpu=.AsmMachines~newCpu("68000"); cpu~checkAbi=.false
asm=.M68000Assembler~new(cpu~instructionSet)
program=asm~assemble(.array~of(" nop"))
program~segments=.array~of(.AsmSegment~new(code,4096,"rx","code",copies("4E71"x,2048),copies("1",4096)))
program~entry=code; program~symbols=.directory~new
memory=.PagedMemory~new
m=.AsmMachine~new(cpu,memory,.Easy68kEnvironment~new)~load(program)
memory~map(scratch,16384,"rw","scratch")
b=.mutablebuffer~new
do i=0 to 16383; b~append(d2c((i*167+(i%32)*13+7)//256)); end
memory~poke(scratch,b~string)
out=.stream~new(file); out~open("write replace")
if src\="" then do; s=.stream~new(src); s~open("write replace"); end
regs=cpu~registerNames; flags=cpu~flagNames
skip="STOP RESET RTE TRAP TRAPV ILLEGAL"
cases=0; wrongBack=0; wrongFlags=0
do p over cpu~instructionSet~instructions
  if wordpos(p~mnemonic,skip)>0 then iterate
  names=.array~of(p~mnemonic)
  if p~mnemonic~right(2)=="cc" then do
    names=.array~new
    do c over "HI LS CC CS NE EQ VC VS PL MI GE LT GT LE T F"~makearray(" ")
      if p~mnemonic="Bcc" & c~length=1 then iterate
      names~append(p~mnemonic~left(p~mnemonic~length-2)||c)
    end
  end
  do f over p~forms
    if wordpos("SR",f~operandText~translate(" ",","))>0 | f~operandText~pos("USP")>0 then iterate
    zs=f~sizes
    if zs~items=0 then zs=.array~of("")
    do z over zs
      n=max(per,names~items*3)
      do t=1 to n
        name=names[rnd(1,names~items)]
        line=caseText(name,z,f)
        bytes=asm~assemble(.array~of(" org $1000"," "line))~listing[1]~bytes
        memory~poke(code,bytes||copies("4E71"x,12))
        do r over regs; cpu~setRegister(r,pick(4)); end
        do i=0 to 7
          if i=4 | i=6 then iterate
          odd=(z=".B" & i\=7 & wordpos(name,"MOVEM")=0)*rnd(0,1)
          cpu~setRegister("A"i,scratch+8192+2*rnd(0,300)+odd)
        end
        cpu~setRegister("D7",rnd(-20,20)*2)
        if rnd(1,2)=1 then cpu~setRegister("D"rnd(0,6),rnd(0,70))
        if name="DIVU" | name="DIVS" then if rnd(1,3)>1 then do i=0 to 6
          cpu~setRegister("D"i,rnd(-100000,100000))
        end
        if wordpos(name,"ABCD SBCD NBCD")>0 then do i=0 to 6; cpu~setRegister("D"i,x2d(rnd(0,9)rnd(0,9))); end
        do g over flags; cpu~set(g,rnd(0,1)); end
        cpu~set("PC",code)
        row=line~translate(" ","09"x)"09"x||c2x(bytes)"09"x||values()"09"x||d2x(flagBits())
        before=stateText(); flagsBefore=""
      do g over flags; flagsBefore=flagsBefore cpu~at(g); end
        m~step
        if m~status="REFUSED" then do
          c=m~fault~code
          if c="DIVIDE_BY_ZERO" | c="CHK_TRAP" then row=row"09"x"TRAP"
          else row=row"09"x||c
          if wordpos(c,"DIVIDE_BY_ZERO CHK_TRAP ADDRESS_ERROR UNMAPPED_ADDRESS NOT_DECIMAL ENDLESS_LOOP NOT_MODELLED")=0 then say "UNEXPECTED" line m~fault~string
          m~back
        end
        else do
        /* the published entry promises what happens to each flag */
          do i=1 to flags~items
            now=cpu~at(flags[i]); was=flagsBefore~word(i)
            select case p~effects~subchar(i)
              when "-","t" then ok=(now==was)
              when "0" then ok=(now==0)
              when "1" then ok=(now==1)
              when "u" then ok=(now=="?")
              when "m" then ok=(now\=="?")
              otherwise ok=.true
            end
            if \ok then do
              wrongFlags=wrongFlags+1; say "NOT AS PUBLISHED:" line":" flags[i] "was" was", is" now
            end
          end
          mk=0
          do i=1 to 5
            if cpu~at(flags[i])\="?" then mk=mk+2**(5-i)
          end
          w=""
          c=m~tapeAt(m~steps)~changes
          do i=1 to c~items by 4
            if c[i]==memory then w=w||d2x(c[i+1])":"c2x(c[i+3]~left(c[i+3]~length%2))","
          end
          row=row"09"x"OK"||"09"x||values()"09"x"-"||"09"x||d2x(flagBits())"09"x||d2x(mk)"09"x||d2x(cpu~pc)"09"x||w"-"
          m~back
        end
        if stateText()\==before | memory~peek(scratch,16384)\==b~string||copies("1",16384) then do
          wrongBack=wrongBack+1; say "NOT BACK:" line
        end
        out~lineout(row); cases=cases+1
        if src\="" then s~lineout(c2x(bytes)"09"x||line)
      end
    end
  end
end
out~close
say cases "instructions run and taken back;" wrongBack "did not come back exactly;" wrongFlags "flags not as published"
exit wrongBack+wrongFlags>0

trouble:
  f=faultFrom(condition("O"))
  say "TROUBLE" line":" f~string f~hint
  exit 2

values: procedure expose cpu regs
  t=""
  do r over regs; t=t d2x(cpu~at(r)); end
  return t~strip
flagBits: procedure expose cpu flags
  t=0
  do i=1 to 5
    if cpu~at(flags[i])==1 then t=t+2**(5-i)
  end
  return t
stateText: procedure expose cpu regs flags
  t=cpu~pc
  do r over regs; t=t cpu~at(r) cpu~at("K."r); end
  do f over flags; t=t cpu~at(f); end
  return t

::requires "AsmMachines.cls"
::options digits 45
::routine rnd                              /* repeatable from the seed; RANDOM is seeded anew in each routine */
  use arg low,high
  .local~rndState=(.local~rndState*25214903917+11)//281474976710656
  return low+.local~rndState%65536//(high-low+1)
::routine pick
  use arg n
  m=256**n
  select case rnd(1,8)
    when 1 then return 0
    when 2 then return m-1
    when 3 then return m%2
    when 4 then return m%2-1
    when 5 then return rnd(0,300)
    when 6 then return m-1-rnd(0,300)
    otherwise
      v=0
      do n; v=v*256+rnd(0,255); end
      return v
  end
::routine caseText
  use arg name,z,f
  ops=""
  n=pos(z~right(1),"BW L")
  if n=0 then n=4
  do w over f~operands
    parse var w t "/" .
    select
      when w~left(2)="EA" then do
        parse var w "(" class ")"
        ks=.array~of("DREG","DREG","AREG","IND","POST","PRE","DISP","INDEX","INDEX","ABSW","ABSL","PCDISP","PCINDEX","IMM")
        do until m68kAllowed(class,k) & \(k="AREG" & n=1); k=ks[rnd(1,ks~items)]; end
        a="A"||rnd(0,3); d=rnd(-50,50)*2; ix="D7.W D7.L"~word(rnd(1,2))
        select case k
          when "DREG" then o="D"rnd(0,7)
          when "AREG" then o="A"rnd(0,7)
          when "IND" then o="("a")"
          when "POST" then o="("a")+"
          when "PRE" then o="-("a")"
          when "DISP" then o=d"("a")"
          when "INDEX" then o=d"("a","ix")"
          when "ABSW" then o="$1080.W"
          when "ABSL" then o="$"d2x(131072+8192+d)".L"
          when "PCDISP" then o=abs(d)+20"(PC)"
          when "PCINDEX" then o=(abs(d)//50+64)"(PC,"ix")"
          otherwise o="#"signed(pick(n),n)
        end
        if k="ABSW" then if class\="all" then if class\="data" then if class\="ctl" then o="$20100.L"
      end
      when t="D" then o="D"rnd(0,7)
      when t="A" then o="A"rnd(0,3)
      when t="PD" then o="-(A"rnd(0,3)")"
      when t="PI" then o="(A"rnd(0,3)")+"
      when t="DISP" then o=rnd(-50,50)*2"(A"rnd(0,3)")"
      when t="IMM" then o="#"signed(pick(n),n)
      when t="IMM8" then o="#"rnd(0,8*n-1)
      when t="IMM16" then o="#"rnd(-100,100)*2
      when t="Q" then o="#"rnd(1,8)
      when t="Q8" then o="#"rnd(-128,127)
      when w~left(3)="REL" then do
        o="*+"rnd(1,60)*2+2
        if z=".W" then o="*+"rnd(1,3000)*2
      end
      when t="LIST" then do
        o=""
        do i=1 to rnd(1,5)
          if o\=="" then o=o"/"
          if rnd(1,3)=1 then o=o"D2-D"rnd(2,7)
          else o=o||"DA"~subchar(rnd(1,2))rnd(0,7)
        end
      end
      otherwise o=t
    end
    if ops\=="" then ops=ops","
    ops=ops||o
  end
  return (name||z ops)~strip
