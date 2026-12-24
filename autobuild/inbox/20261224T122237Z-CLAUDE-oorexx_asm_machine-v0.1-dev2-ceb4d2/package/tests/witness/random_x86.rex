/* random_x86.rex - random operands for every published x86-64 form, for native_x86.
 *   rexx random_x86.rex COUNT_PER_FORM SEED CASEFILE
 * Each case is assembled from text, run here, taken back and checked to be back exactly.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg per seed file .
.local~rndState=seed
signal on syntax name trouble
scratch=x2d("100000000"); code=x2d("200000000")
cpu=.AsmMachines~newCpu("x86-64"); cpu~checkAbi=.false
program=.X86_64Assembler~new(cpu)~assemble(.array~of("nop"))
program~segments=.array~of(.AsmSegment~new(code,4096,"rx","code",copies("CC"x,4096),copies("1",4096)))
program~entry=code; program~symbols=.directory~new
memory=.PagedMemory~new
m=.AsmMachine~new(cpu,memory,.LinuxEnvironment~new)~load(program)
memory~map(scratch,16384,"rw","scratch")
b=.mutablebuffer~new
do i=0 to 16383; b~append(d2c((i*167+(i%32)*13+7)//256)); end
memory~poke(scratch,b~string)
out=.stream~new(file); out~open("write replace")
regs=cpu~registerNames; masks="800 80 40 10 4 1"~makearray(" "); flags=cpu~flagNames
skip="SYSCALL INT3 HLT UD2 ENDBR64"
cases=0; wrongBack=0; wrongFlags=0
do name over cpu~mnemonics
  if wordpos(name,skip)>0 then iterate
  do f over cpu~formsFor(name)
    do per
      do until line~caselessPos("h,")+line~right(2)~caselessPos("h")=0 | \needsRex(line,f)
        line=caseText(name,f)                 /* AH and its family cannot go with REX */
      end
      asm=.X86_64Assembler~new(cpu)
      p=asm~assemble(.array~of(line))
      bytes=p~listing[1]~bytes
      if f~rel=1 then bytes=f~opcode||d2c(rnd(-60,-3)*(rnd(1,2)=1)+rnd(0,60),1)
      if f~rel=1 then if bytes~right(1)=="FE"x then bytes=f~opcode||"05"x        /* not onto itself */
      if f~rel=4 then bytes=f~opcode||d2c(rnd(-60000,60000),4)~reverse
      memory~poke(code,bytes||copies("CC"x,16))
      do r over regs; cpu~setRegister(r,pick(8)); end
      cpu~setRegister("RSP",scratch+8192+8*rnd(0,16))
      cpu~setRegister("RBX",scratch+8192+rnd(0,64)); cpu~setRegister("R13",scratch+8192+rnd(0,64))
      cpu~setRegister("R12",rnd(0,15))
      if f~strSize>0 | rnd(1,3)=1 then do
        cpu~setRegister("RSI",scratch+8192+rnd(0,99)); cpu~setRegister("RDI",scratch+8192+rnd(0,99))
        cpu~setRegister("RCX",rnd(0,9))
      end
      else if rnd(1,2)=1 then cpu~setRegister("RCX",rnd(0,70))
      if rnd(1,3)>1 then cpu~setRegister("RDX",rnd(0,3))
      if name="IDIV" then if rnd(1,2)=1 then do
        n=max(f~osz,1)
        cpu~setRegister("RAX",wrap(signed(pick(n),n),8))
        cpu~setRegister("RDX",(pow256(8)-1)*(cpu~at("RAX")%2**63))
      end
      if name="LEAVE" then cpu~setRegister("RBP",scratch+8192)
      do g over flags; cpu~set(g,rnd(0,1)); end
      cpu~set("DF",(f~strSize>0)*rnd(0,1)); cpu~set("PC",code)
      row=line~translate(" ","09"x)"09"x||c2x(bytes)"09"x||values()"09"x||d2x(flagBits()+1024*cpu~at("DF"))
      before=stateText(); flagsBefore=""
      do g over flags; flagsBefore=flagsBefore cpu~at(g); end
      m~step
      if cpu~pc>=2**47 & cpu~pc<2**64-2**47 then do                /* not a canonical address: the jump itself faults */
        row=row"09"x"SEGV"
        m~back
      end
      else if m~status="REFUSED" then do
        c=m~fault~code
        select
          when c~left(6)="DIVIDE" then v="DIVIDE"
          when c="UNMAPPED_ADDRESS" then v="SEGV"
          when c="UNDEFINED_RESULT" | c="ENDLESS_LOOP" then v="SKIP"
          otherwise v=c
        end
        row=row"09"x||v
        m~back
      end
      else do
        /* the published entry promises what happens to each flag */
          do i=1 to flags~items
            now=cpu~at(flags[i]); was=flagsBefore~word(i)
            select case cpu~instructionSet~published(name)~effects~subchar(i)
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
        known=""
        do r over regs
          k=cpu~at("K."r); z=""
          do i=8 to 1 by -1
            if k~subchar(i)="1" then z=z"FF"
            else z=z"00"
          end
          known=known z
        end
        mk=0
        do i=1 to 6
          if cpu~at(flags[i])\="?" then mk=mk+x2d(masks[i])
        end
        w=""
        c=m~tapeAt(m~steps)~changes
        do i=1 to c~items by 4
          if c[i]==memory then w=w||d2x(c[i+1])":"c2x(c[i+3]~left(c[i+3]~length%2))","
        end
        row=row"09"x"OK"||"09"x||values()"09"x||known~strip"09"x||d2x(flagBits())"09"x||d2x(mk)"09"x||d2x(cpu~pc)"09"x||w"-"
        m~back
      end
      if stateText()\==before then do
        wrongBack=wrongBack+1; say "NOT BACK:" line
      end
      if memory~peek(scratch,16384)\==b~string||copies("1",16384) then do
        wrongBack=wrongBack+1; say "MEMORY NOT BACK:" line; memory~poke(scratch,b~string)
      end
      out~lineout(row); cases=cases+1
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
flagBits: procedure expose cpu flags masks
  t=0
  do i=1 to 6
    if cpu~at(flags[i])==1 then t=t+x2d(masks[i])
  end
  return t
stateText: procedure expose cpu regs flags
  t=cpu~pc cpu~at("DF")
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
  use arg name,f
  ops=""
  do w over f~words
    n=""
    if w~left(3)="r/m" then n=w~substr(4)%8
    select
      when w~left(3)="r/m" & rnd(1,5)<3 then o=reg(n,name)
      when w~left(3)="r/m" | w="m" then do
        o=.array~of("[rbx]","[rbx+8]","[r13-16]","[rbx+r12*4]","[r13+r12*8+100]","[rsp+8]","[r13]","[rbx+r12-300]","[rsp+r12*2]")[rnd(1,9)]
        if n\=="" then o="byte word . dword . . . qword"~word(n) o
      end
      when w="CL" | w="1" then o=w
      when w~left(3)="acc" then o="al ax eax rax"~word(wordpos(w~substr(4),"8 16 32 64"))
      when w="imm8s" then o=rnd(-128,127)
      when w~left(3)="rel" then o="$"
      when w~left(3)="imm" then do
        n=f~imm; v=pick(n)
        if w="imm8" then v=rnd(0,70)*(rnd(1,2)=1)
        if w="imm64" & v<2147483648 then v=v+2**40
        if w~right(1)="s" then v=signed(v,n)
        o=v
      end
      otherwise o=reg(w~substr(2)%8,name)
    end
    if ops\=="" then ops=ops", "
    ops=ops||o
  end
  if f~strSize>0 then select case rnd(1,3)
    when 1 then name="REP" name
    when 2 then if wordpos(name~left(4),"CMPS SCAS")>0 then name="REPNE" name
    otherwise nop
  end
  return (name ops)~strip
::routine needsRex                         /* on the safe side */
  use arg line,f
  return f~osz=8 | line~caselessPos("r8")+line~caselessPos("r9")+line~caselessPos("r1")>0 | line~caselessPos("sil")+line~caselessPos("dil")+line~caselessPos("bpl")>0
::routine reg
  use arg n,name
  r="RAX RCX RDX RBX RBP RSI RDI R8 R9 R10 R11 R12 R14 R15"~word(rnd(1,14))
  if name="DIV" | name="IDIV" then if rnd(1,2)=1 then r="RCX"
  if n=1 then if rnd(1,4)=1 then return "ah ch dh bh"~word(rnd(1,4))
  return x86RegisterText(r,n)
