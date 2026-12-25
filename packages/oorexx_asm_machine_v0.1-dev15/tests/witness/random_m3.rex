/* random_m3.rex N SEED FILE - every published form of ARMv7-M with random operands, alone and inside an IT block: run, taken back, and
 * written down for unicorn_m3.c.   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg n seed file .
if n="" then n=5
if seed="" then seed=1
call random 0,1,seed
out=.nil; if file\="" & file\="-" then do; out=.stream~new(file); out~open("write replace"); end
c=.CortexM~new(.AsmMachines~publishedSet("stm32f103cb"),.AsmMachines~chipFile("stm32f103cb"))
mem=.PagedMemory~new; env=.LinuxCalls~new("none",.array~of("R7","R0","R1","R2"),.array~of(3,4,1,248))
m=.AsmMachine~new(c,mem,env); c~checkAbi=.false
mem~map(x2d("08000000"),65536,"rx","flash"); mem~poke(x2d("08000000"),copies("00"x,8192)); mem~map(x2d("20000000"),20480,"rw","RAM")
code=x2d("08001000"); at=x2d("20000100"); done=0; wrong=0; refused=0; why=.directory~new
do p over c~instructionSet~instructions
  if wordpos(p~mnemonic,"BKPT SVC WFI WFE CPSIE CPSID MRS MSR IT")>0 then iterate
  do f over p~forms; do n; call one; end; end
end
if out\==.nil then out~close
t=""; do k over why~allIndexes~sort; t=t k why[k]; end
say done "instructions run and taken back;" wrong "did not come back exactly;" refused "refused:"t
exit wrong>0

one:
  bits=f~chip[1]; fs=bits~fields; v=.directory~new
  do k over fs; v[k]=random(0,2**min(16,fs[k]~items)-1); if fs[k]~items>16 then v[k]=random(0,65535); end
  narrow=(bits~size=16); base=p~mnemonic
  do k over "d n m t a s l h x"~makearray(" ")                    /* what the manual leaves undefined is left out */
    if v[k]==.nil then iterate
    if fs[k]~items>3 then v[k]=random(0,12)
  end
  if v["h"]\==.nil then if v["h"]=v["l"] then v["h"]=(v["l"]+1)//13
  if v["x"]\==.nil then if v["x"]=v["t"] then v["x"]=(v["t"]+1)//13
  if v["q"]\==.nil then v["q"]=v["m"]
  if v["c"]\==.nil then v["c"]=random(0,13)
  if v["w"]\==.nil & v["i"]\==.nil then do
    if base~left(3)="BFI" | base="BFC" then v["w"]=random(v["i"],31)
    if base="SBFX" | base="UBFX" then v["w"]=random(0,31-v["i"])
    if base~right(3)="SAT" then if v["y"]=1 & v["i"]=0 then v["i"]=1
  end
  regs=.array~new
  do i=0 to 12; x=x2d(d2x(random(65535),4)d2x(random(65535),4)); if random(6)=0 then x=x2d(word("0 1 7FFFFFFF 80000000 FFFFFFFF 20",random(1,6))); regs~append(x); end
  t=f~operandText; memory=t~pos("[")>0 | t~pos("!")>0 | base="PUSH" | base="POP"
  if memory & t~pos("[PC")=0 then do
    if v["n"]\==.nil then do
      do k over "t x d"~makearray(" "); if v[k]\==.nil then if v[k]=v["n"] then v[k]=(v["n"]+1)//(8+5*(fs[k]~items>3)); end
      if v["x"]\==.nil then if v["x"]=v["t"] | v["x"]=v["n"] then v["x"]=12-(v["n"]=12)-(v["t"]=12 | v["t"]=11 & v["n"]=12)
      if v["m"]\==.nil then if v["m"]=v["n"] then v["m"]=(v["n"]+1)//(8+5*(fs["m"]~items>3))
      regs[v["n"]+1]=at+100+4*random(0,4)
     
    end
    if v["m"]\==.nil & t~pos("Rm")>0 then regs[v["m"]+1]=random(0,12)*4
    if v["i"]\==.nil then v["i"]=random(0,min(24,2**fs["i"]~items-1))
    if v["P"]\==.nil then if v["P"]=0 then v["W"]=1
    if base~right(2)\="EX" & base~pos("EX")=0 then if base~pos("D")\=4 then if random(3)=0 then if v["i"]\==.nil then if t~pos("*4")=0 & v["n"]\==.nil then regs[v["n"]+1]=regs[v["n"]+1]+random(0,3)
  end
  if t~pos("[PC")>0 then do; if v["i"]\==.nil then if base\="ADR" then v["i"]=random(0,200)-0; end
  if base~left(2)="TB" then do; regs[v["n"]+1]=at; regs[v["m"]+1]=random(0,100); end
  if v["L"]\==.nil then do
    v["L"]=random(1,255); if fs["L"]~items>8 then v["L"]=random(1,8191)
    if fs["L"]~items>8 then if x2b(d2x(v["L"],4))~countstr("1")<2 then v["L"]=v["L"]//4096+3
    if v["R"]\==.nil & base="POP" then v["R"]=0
    if v["n"]\==.nil then do; b=2**v["n"]; if v["W"]\==.nil | base="STM" then if v["L"]%b//2=1 then v["L"]=v["L"]-b; if v["L"]=0 then v["L"]=2**((v["n"]+1)//8); end
    if fs["L"]~items>8 then if x2b(d2x(v["L"],4))~countstr("1")<2 then return
  end
  if base="BX" | base="BLX" then regs[v["m"]+1]=code+1+2*random(100,900)
  if base~left(3)="LDR" & t~pos("PUW")>0 then if v["P"]=1 & v["U"]=1 & v["W"]=0 then v["U"]=0          /* that code is LDRT */
  if base~left(3)="STR" & t~pos("PUW")>0 then if v["P"]=1 & v["U"]=1 & v["W"]=0 then v["U"]=0
  w=bits~put(v); b=w~substr(2,1)w~left(1); if w~length=4 then b=b||w~substr(4,1)w~substr(3,1)
  count=1; psr=random(0,31)
  if random(2)=0 & wordpos(base,"B BL BX BLX CBZ CBNZ TBB TBH")=0 then do; cc=random(0,13); b=d2c(8)d2c(191)b; b=d2c(cc*16+8)d2c(191)b~substr(3); count=2; end
  mem~poke(code,b||copies("00BF"x,16-b~length%2)); s=.mutablebuffer~new; do 256; s~append(d2c(random(255))); end; mem~poke(at,s~string)
  do i=0 to 12; c~put("R"i,regs[i+1]); end; sp=at+200-200//8; c~put("SP",sp); c~put("LR",x2d("08001801"))
  if base="POP" | base="PUSH" then c~put("SP",at+120)
  c~set("N",psr%16); c~set("Z",psr%8//2); c~set("C",psr%4//2); c~set("V",psr%2//2); c~set("Q",psr//2)
  c~set("PC",code); c~set("IT",0); c~set("IPSR",0); c~set("EXCL",""); c~set("FRAMES",.nil); c~set("CYCLES",0)
  head=base||"_"||narrow count c2x(b) all() d2x(psr*134217728,8) c2x(mem~peek(at,256)~left(256)); before=state()
  do count
    if \m~step then do
      refused=refused+1; k=m~fault~code; if why[k]==.nil then why[k]=0; why[k]=why[k]+1
      if wordpos(k,"UNDEFINED_RESULT ADDRESS_ERROR UNINITIALISED")=0 then if why[k]<4 then say base c2x(b) k m~fault~message
      m~back; return
    end
  end
  done=done+1; after=state()
  skip=(base~left(5)="STREX" | base="YIELD")                       /* alone, Unicorn does not carry these out; the suite tests them */
  do i=0 to 12; if c~at("K.R"i)~pos("0")>0 then skip=.true; end       /* a byte outside the window came in */
  if out\==.nil & \skip then out~lineout(head all() d2x(c~apsr,8) d2x(c~pc,8) c2x(mem~peek(at,256)~left(256)))
  do count; m~back; end; if state()\==before then do; wrong=wrong+1; say base "did not come back"; end
  do count; m~forward; end; if state()\==after then do; wrong=wrong+1; say base "did not go again"; end
  do count; m~back; end
  return
all: t_=""; do i=0 to 12; t_=t_||d2x(c~at("R"i),8); end; return t_||d2x(c~at("SP"),8)d2x(c~at("LR"),8)
state: return all() c~apsr c~pc c~at("IT") c~at("CYCLES") c2x(mem~peek(at,256))
::requires "AsmMachines.cls"
::requires "CortexM.cls"
::options digits 45
