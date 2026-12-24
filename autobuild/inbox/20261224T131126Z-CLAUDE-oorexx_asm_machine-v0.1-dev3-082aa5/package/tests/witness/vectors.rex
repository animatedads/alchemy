/* vectors.rex - run hardware-derived single-step vectors on the 6502 or the Z80.
 *   rexx vectors.rex 6502|z80 FOLDER [CASES_PER_FILE]        folder as made by vectors.sh
 * Compared: every register, PC, every defined flag, every memory byte, the number of cycles.
 * Not compared on the Z80: bits 5 and 3 of F, WZ, Q, P, which the published manual does not define.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg chip folder per .
if per="" then per=50
signal on syntax name trouble
cpu=.AsmMachines~newCpu(chip); cpu~checkAbi=.false; z80=(cpu~isA(.Z80))
env=.PortEnvironment~new; memory=.PagedMemory~new
p=.AsmProgram~new; p~entry=0
memory~map(0,65536,"rwx","memory")
m=.AsmMachine~new(cpu,memory,env)~load(p)
call sysFileTree folder"/*.json","f.","FO"
n=0; bad=0; files=0; undocumented=0; short=0; shown=0
do i=1 to f.0
  s=.stream~new(f.i); s~open("read"); t=s~charin(1,s~chars); s~close
  t=t~changestr(" ",""); ran=0
  do while ran<per
    parse var t '{"name":"' name '","initial":' a ',"final":' b ',"cycles":[' c '{"name":' +0 t
    if t=="" then leave                       /* the last case of a partial file may be cut off */
    ran=ran+1
    v=one(a,b,c)
    if v="UNDOCUMENTED" then do; undocumented=undocumented+1; leave; end
    if v="SHORT" then do; short=short+1; iterate; end
    n=n+1
    if v\=="" then do
      bad=bad+1
      if shown<25 then do; shown=shown+1; say f.i~substr(f.i~lastPos("/")+1) name":" v; end
    end
  end
  if v\="UNDOCUMENTED" then files=files+1
end
say n "vectors for" files "opcodes on the" cpu~moduleName":" bad "differences," short "skipped at the end of memory;" undocumented "undocumented opcodes refused"
exit bad>0
trouble:
  f=faultFrom(condition("O")); say "TROUBLE" name f~string f~hint
  exit 2

one: procedure expose cpu memory m z80 env
  use arg a,b,c
  parse var a '"ram":[' ram ']]'
  used=.directory~new
  do while ram\==""
    parse var ram "[" at "," v "]" ram
    memory~poke(at,d2c(v)); used[at]=1
  end
  call set a
  if num(a,"pc")>65532 then return "SHORT"
  parse var c body ']]' ports
  env~feed(ports)
  start=cpu~at("CYCLES")
  m~step
  if m~status="REFUSED" then do
    x=m~fault~code
    r="refused" m~fault~string
    if x="ILLEGAL_INSTRUCTION" | x="HALTED" then r="UNDOCUMENTED"
    m~back
    return r
  end
  r=compare(b)
  k=body~countstr("[")
  if k\=cpu~at("CYCLES")-start then r=r "cycles" cpu~at("CYCLES")-start "not" k";"
  parse var b '"ram":[' ram ']]'
  do while ram\==""
    parse var ram "[" at "," v "]" ram
    x=c2d(memory~peek(at,1)~left(1))
    if x\=v then do
      if z80 then if m~tapeAt(m~steps)~instruction~text~upper="PUSH AF" then if band(x,215,1)=band(v,215,1) then iterate
      r=r "memory" at "is" x "not" v";"
    end
  end
  m~back
  return r
num: procedure
  use arg t,k
  p=t~pos('"'k'":')
  if p=0 then return ""
  parse value t~substr(p+k~length+3) with v "," 
  return v~strip("T","}")
flagsOf: procedure expose z80
  use arg v
  b=x2b(d2x(v,2))
  if z80 then return b~left(2)b~substr(4,1)b~right(3)
  return b~left(2)b~right(4)
set: procedure expose cpu z80
  use arg a
  if z80 then do
    do r over "A B C D E H L I R"~makearray(" "); cpu~put(r,num(a,r~lower)); end
    cpu~put("SP",num(a,"sp")); cpu~put("IX",num(a,"ix")); cpu~put("IY",num(a,"iy"))
    do r over "BC DE HL"~makearray(" "); cpu~put(r"'",num(a,r~lower"_")); end
    v=num(a,"af_"); cpu~put("A'",v%256); cpu~set("F'",flagsOf(v//256)); f=flagsOf(num(a,"f")); cpu~set("IFF",num(a,"iff2")); cpu~set("IM",num(a,"im"))
  end
  else do
    do r over "A X Y S"~makearray(" "); cpu~put(r,num(a,r~lower)); end
    f=flagsOf(num(a,"p"))
  end
  i=0
  do x over cpu~flagNames; i=i+1; cpu~set(x,f~subchar(i)); end
  cpu~set("PC",num(a,"pc"))
  return
compare: procedure expose cpu z80
  use arg b
  r=""
  if z80 then do
    do x over "A B C D E H L I R SP IX IY"~makearray(" "); if cpu~at(x)\=num(b,x~lower) then r=r x cpu~at(x) "not" num(b,x~lower)";"; end
    do x over "BC DE HL"~makearray(" "); if cpu~at(x"'")\=num(b,x~lower"_") then r=r x"';"; end
    v=num(b,"af_"); if cpu~at("A'")\=v%256 | cpu~at("F'")\==flagsOf(v//256) then r=r "AF';"
    if cpu~at("IFF")\=num(b,"iff2") | cpu~at("IM")\=num(b,"im") then r=r "interrupt state;"
    f=flagsOf(num(b,"f"))
  end
  else do
    do x over "A X Y S"~makearray(" "); if cpu~at(x)\=num(b,x~lower) then r=r x cpu~at(x) "not" num(b,x~lower)";"; end
    f=flagsOf(num(b,"p"))
  end
  i=0
  do x over cpu~flagNames
    i=i+1
    if cpu~at(x)\="?" then if cpu~at(x)\=f~subchar(i) then r=r "flag" x cpu~at(x) "not" f~subchar(i)";"
  end
  if cpu~pc\=num(b,"pc") then r=r "PC" cpu~pc "not" num(b,"pc")";"
  return r
::requires "AsmMachines.cls"
::options digits 45
::class PortEnvironment subclass AsmEnvironment
::method init
  expose in out
  self~init:super("test ports",0,-1); in=.array~new; out=.array~new
::method exitAdvice
  return "nothing"
::method prepare
  return
::method feed                               /* "ports":[[port,value,"r"]] */
  expose in
  use arg t
  in=.array~new
  parse var t '"ports":[' t
  do while t~pos("[")>0
    parse var t "[" p "," v ',"' k '"' t
    in~append(.array~of(p,v,k))
  end
::method portIn
  expose in
  use arg p
  if in[1]==.nil then return 0
  if in[1][1]\=p then call fault "PORT","reads port" p "not" in[1][1]
  return in[1][2]
::method portOut
  expose in
  use arg p,v
  if in[1][1]\=p | in[1][2]\=v then call fault "PORT","writes" v "to" p "not" in[1][2] "to" in[1][1]
