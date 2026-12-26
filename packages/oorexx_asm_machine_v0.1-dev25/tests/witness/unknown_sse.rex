/* unknown_sse.rex COUNT_PER_FORM SEED - unknown_x86.rex for the SSE and SSE2 forms: each instruction runs twice
 * from states that differ only in bits marked as having no value, in registers and in memory.  Whatever is
 * claimed to be known must come out the same both times.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg per seed .
.local~rndState=seed
cpu=.AsmMachines~newCpu("x86-64"); cpu~checkAbi=.false; memory=.PagedMemory~new
p=.AsmProgram~new; p~entry=4096; p~segments~append(.AsmSegment~new(4096,64,"rx","code",copies("90"x,64),copies("1",64)))
m=.AsmMachine~new(cpu,memory,.LinuxEnvironment~new)~load(p); memory~map(8192,64,"rw","data")
regs="XMM0 XMM1 RAX RCX"~makearray(" "); n=0; bad=0; refused=0; carried=0
do name over cpu~mnemonics; do f over cpu~formsFor(name)
  if \f~vector then iterate
  do per
    ops=""
    do w over f~words
      select
        when w~pos("m",4)>0 & rnd(1,2)=1 | w~left(1)="m" then o="byte word . dword . . . qword . . . . . . . oword"~word(w~substr(w~lastPos("m")+1)%8) "[8192]"
        when w~left(3)="xmm" then o="xmm"rnd(0,1)
        when w~left(3)="imm" then o=rnd(0,255-248*(name~left(3)="CMP"))
        when w~right(2)="64" then o="rax rcx"~word(rnd(1,2))
        otherwise o="eax ecx"~word(rnd(1,2))
      end
      ops=ops","o
    end
    line=name ops~substr(2)
    bytes=.X86_64Assembler~new(cpu)~assemble(.array~of(line))~listing[1]~bytes
    memory~poke(4096,bytes||copies("90"x,16))
    v.=0; u.=0
    do r over regs; size=cpu~registerSize(r); v.r=many(size); u.r=holes(size); end
    v.m=many(16); u.m=0
    do i=0 to 15; if rnd(1,6)=1 then u.m=u.m+255*256**i; end
    one=result(.false); two=result(.true); n=n+1
    if one[1]="R" | two[1]="R" then do
      refused=refused+1
      if one[1]\==two[1] then do; bad=bad+1; say line": refused once and not the other time"; end
      iterate
    end
    if one[2]\==two[2] then do; bad=bad+1; say line":" one[2] "|" two[2]; end
    if one[3] then carried=carried+1
  end
end; end
say n "SSE instructions run twice with different junk:" bad "claimed to know something they did not;" carried "carried unknown bits," refused "refused"
exit bad>0
result: procedure expose cpu m memory regs v. u.
  use arg other
  do r over regs
    size=cpu~registerSize(r); x=v.r
    if other then x=bxor(x,band(many(size),u.r,size),size)
    cpu~set(r,x); cpu~set("K."r,knownOf(u.r,size)); cpu~set("O."r,.nil)
    if u.r=0 then cpu~set("U."r,.nil)
    else cpu~set("U."r,u.r)
  end
  x=v.m
  if other then x=bxor(x,band(many(16),u.m,16),16)
  memory~poke(8192,d2c(x,16)~reverse,knownOf(u.m,16))
  do g over cpu~flagNames; cpu~set(g,0); end
  cpu~set("TAINT",.nil); cpu~set("PC",4096); cpu~set("MXCSR",8064)
  m~step
  if m~status="REFUSED" then do; m~back; return .array~of("R"); end
  t=d2x(cpu~at("MXCSR")); some=.false
  do r over regs
    size=cpu~registerSize(r); w=cpu~unknownOf(r); some=some | w>0
    t=t d2x(band(cpu~at(r),256**size-1-w,size)) d2x(w)
  end
  d=memory~peek(8192,16)
  do i=1 to 16
    if d~subchar(16+i)="1" then t=t c2x(d~subchar(i))
    else t=t "??"
  end
  do g over cpu~flagNames; t=t cpu~at(g)~left(1); end
  m~back
  return .array~of("D",t,some)
knownOf: procedure
  use arg u,size
  k=""; do c over d2c(u,size)~reverse~makearray(""); k=k||(c=="00"x); end
  return k
::requires "AsmMachines.cls"
::options digits 45
::routine rnd
  use arg low,high
  .local~rndState=(.local~rndState*25214903917+11)//281474976710656
  return low+.local~rndState%65536//(high-low+1)
::routine many                             /* half of them numbers near 1, so that calculations mean something */
  use arg size
  v=0
  do size%2; v=v*65536+rnd(0,65535); end
  if size=16 then select case rnd(1,3)
    when 1 then v=(1023*2**52+rnd(0,65535)*2**40)*2**64+1024*2**52+rnd(0,65535)*2**36
    when 2 then do; v=0; do 4; v=v*2**32+(126+rnd(0,3))*2**23+rnd(0,8388607); end; end
    otherwise nop
  end
  return v
::routine holes
  use arg size
  m=256**size
  select case rnd(1,5)
    when 1 then return 0
    when 2 then return m-256**(size%2)
    when 3 then return m-256**(size%4)
    when 4 then return 2**rnd(0,8*size-1)
    otherwise
      v=0
      do i=0 to size-1; if rnd(1,5)=1 then v=v+rnd(1,255)*256**i; end
      return v
  end
