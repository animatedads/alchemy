/* unknown_x86.rex - is "this bit has a value" ever claimed wrongly?
 *   rexx unknown_x86.rex COUNT SEED
 * Each instruction runs twice from states that differ only in bits marked as having no value.  Every
 * register bit, memory byte and flag that is claimed to be known must come out the same both times.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg per seed .
.local~rndState=seed
cpu=.AsmMachines~newCpu("x86-64"); cpu~checkAbi=.false; memory=.PagedMemory~new
p=.AsmProgram~new; p~entry=4096; p~segments~append(.AsmSegment~new(4096,64,"rx","code",copies("90"x,64),copies("1",64)))
m=.AsmMachine~new(cpu,memory,.LinuxEnvironment~new)~load(p); memory~map(8192,64,"rw","data")
regs="RAX RCX RDX RSI"~makearray(" "); flags=cpu~flagNames; n=0; bad=0; refused=0; carried=0
ops="ADD OR ADC SBB AND SUB XOR CMP TEST MOV MOVZX MOVSX MOVSXD LEA INC DEC NEG NOT IMUL SHL SHR SAR ROL ROR XCHG CMOVE CMOVB PUSH CBW CWDE CDQE BSWAP SETB XADD"~makearray(" ")
do o over ops; do per
  z="1 2 4 8"~word(rnd(1,4)); a=reg(z); src=reg(z)
  select
    when wordpos(o,"MOVZX MOVSX")>0 then do; z=max(z,4); line=o reg(z)","reg(rnd(1,2)); end
    when o="MOVSXD" then line=o reg(8)","reg(4)
    when o="LEA" then do; z=max(z,2); line="LEA" reg(z)",["reg(8)||"+"reg(8)||"*"word("1 2 4 8",rnd(1,4))||"+"rnd(0,300)"]"; end
    when wordpos(o,"INC DEC NEG NOT")>0 then line=o a
    when o="BSWAP" then line=o reg(max(z,4))
    when o="SETB" then line=o reg(1)
    when o="PUSH" then line=o reg(8)
    when wordpos(o,"CBW CWDE CDQE")>0 then line=o
    when o="IMUL" then do; z=max(z,2); line=o reg(z)","reg(z); if rnd(1,2)=1 then line=line","rnd(-9,300); end
    when wordpos(o,"SHL SHR SAR ROL ROR")>0 then line=o a","rnd(0,8*z+1)
    when o~left(4)="CMOV" then do; z=max(z,2); line=o reg(z)","reg(z); end
    when o="MOV" then line=word("byte word . dword . . . qword",z)"[8192],"a
    when wordpos(o,"XCHG XADD")>0 then line=o a","src
    when rnd(1,3)=1 then line=o a","rnd(-128,127)
    otherwise line=o a","src
  end
  if o="MOV" then line="MOV" line
  bytes=.X86_64Assembler~new(cpu)~assemble(.array~of(line))~listing[1]~bytes
  memory~poke(4096,bytes||copies("90"x,16)); memory~poke(8192,copies("00"x,16))
  v.=0; u.=0; f.=0
  do r over regs
    v.r=rnd64()
    if rnd(1,4)=1 then v.r=rnd(0,3)
    select case rnd(1,4)
      when 1 then u.r=0
      when 2 then u.r=pow256(8)-pow256("1 2 4"~word(rnd(1,3)))
      when 3 then u.r=band(rnd64(),rnd64(),8)
      otherwise u.r=2**rnd(0,63)
    end
  end
  do g over flags; f.g=rnd(0,1); end
  one=result(.false); two=result(.true)
  n=n+1
  if one[1]="R" | two[1]="R" then do
    refused=refused+1
    if one[1]\==two[1] then do; bad=bad+1; say line": refused once and not the other time"; end
    iterate
  end
  if one[2]\==two[2] then do; bad=bad+1; say line": known registers or memory differ" one[2] "|" two[2]; end
  if one[3]\==two[3] then do; bad=bad+1; say line": known flags differ" one[3] "|" two[3]; end
  if one[4] then carried=carried+1
end; end
say n "instructions run twice with different junk:" bad "claimed to know something they did not;" carried "carried unknown bits," refused "refused"
exit bad>0
/* known parts of everything after one step; the junk is flipped in the second run */
result: procedure expose cpu m memory regs flags v. u. f.
  use arg other
  do r over regs
    x=v.r
    if other then x=bxor(x,band(rnd64(),u.r,8),8)
    k=""; do c over d2c(u.r,8)~reverse~makearray(""); k=k||(c=="00"x); end
    cpu~set(r,x); cpu~set("K."r,k); cpu~set("O."r,.nil)
    if u.r=0 then cpu~set("U."r,.nil)
    else cpu~set("U."r,u.r)
  end
  do g over flags; cpu~set(g,f.g); end
  cpu~set("TAINT",.nil); cpu~set("PC",4096)
  m~step
  if m~status="REFUSED" then do; m~back; return .array~of("R"); end
  t=""; carried=.false
  do r over regs
    w=cpu~unknownOf(r); carried=carried | w>0
    t=t d2x(band(cpu~at(r),pow256(8)-1-w,8)) d2x(w)
  end
  sp=cpu~at("RSP")
  do a over .array~of(8192,sp)
    d=memory~peek(a,8)
    do i=1 to 8
      if d~subchar(8+i)="1" then t=t c2x(d~subchar(i))
      else do; t=t "??"; carried=.true; end
    end
  end
  g_=""; do g over flags; g_=g_||cpu~at(g)~left(1); end
  m~back
  return .array~of("D",t,g_,carried)
::requires "AsmMachines.cls"
::options digits 45
::routine rnd
  use arg low,high
  .local~rndState=(.local~rndState*25214903917+11)//281474976710656
  return low+.local~rndState%65536//(high-low+1)
::routine rnd64
  v=0
  do 4; v=v*65536+rnd(0,65535); end
  return v
::routine reg
  use arg n
  return x86RegisterText("RAX RCX RDX RSI"~word(rnd(1,4)),n)
