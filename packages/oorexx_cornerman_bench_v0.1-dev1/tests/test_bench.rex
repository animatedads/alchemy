/* test_bench.rex - the bench asked as the Cornerman core would ask it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 * What is expected was written from the program text and the engines' own documents.
 * ALCHEMY_REPO_ROOT names a clone of the estate, for the engines' example programs.                  */
root=value("ALCHEMY_REPO_ROOT",,"ENVIRONMENT")
if root=="" then do; say "FAIL ALCHEMY_REPO_ROOT is not set"; exit 2; end
work="/tmp/bench"||random(100000,999999)||time("L")~changestr(":","")~changestr(".","")
.local~t=.directory~new; .t~pass=0; .t~fail=0; .t~n=0
engines=.array~of(.BenchCEngine~new)
do chip over .AsmMachines~chips; engines~append(.BenchMachineEngine~new(chip)); end
.t~engines=engines; .t~work=work
.t~log=.BenchLog~new(.BenchLogFile~new("file",work".log"))
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~log)
orders=text(root"/packages/oorexx_cornerman_bench_v0.1-dev1/examples/orders.c")
if orders=="" then orders=text("examples/orders.c")
faulty=text(root"/packages/oorexx_asm_machine_v0.1-dev2/examples/faulty.asm")

say "1 the catalogue"
call same "fourteen tools",.BenchTools~names~items,14
r=good("engines"); call same "C and six chips",r["engines"]~items,7
call bad "an unknown tool","NOT_FOUND","shell"
call bad "a missing argument","INVALID_ARGUMENT","open","engine","c"
call bad "an argument that is not in the list","INVALID_ARGUMENT","engines","path","/etc/passwd"
call bad "a number that is not one","INVALID_ARGUMENT","state","session","s1","step","1 or 2"
call bad "a number below the least","INVALID_ARGUMENT","state","session","s1","step",-1
call bad "an engine that is not here","INVALID_ARGUMENT","open","engine","cobol","source","x"

say "2 C source, forward and back"
r=good("open","engine","c","source",orders,"title","two orders"); call same "first session",r["session"],"s1"
r=good("run","session","s1"); call same "3+5",r["stopped"] r["value"],"RETURNED 8"
last=r["step"]
r=good("state","session","s1","step",last); call same "nothing is live after main",r["variables"]~items,0
r=good("breakpoint","session","s1","line",19)
r=good("run","session","s1"); call same "stops on return sum",r["stopped"] r["line"],"BREAKPOINT 19"
r=good("state","session","s1","step",r["step"]); call same "sum there",varOf(r,"total","sum") varOf(r,"total","p"),"8 NULL"
at18=r["step"]
r=good("breakpoint","session","s1","line",19,"action","clear"); call same "no breakpoint left",r["lines"]~items,0
call bad "clearing it again","NOT_FOUND","breakpoint","session","s1","line",19,"action","clear"
r=good("step","session","s1","from",at18,"count",-1,"unit","line"); call same "one line back is the loop",(r["line"]>=15 & r["line"]<=17),1
r=good("step","session","s1","from",0,"count",-5); call same "not before the start",r["step"],0
r=good("step","session","s1","from",last,"count",5); call same "not past the end",r["step"] r["ended"],last 1
call bad "a step after the end","NOT_FOUND","state","session","s1","step",last+1
r=good("why","session","s1","step",at18,"target","total.sum"); call same "who wrote sum",r["write"]["line"] r["write"]["old"] r["write"]["new"],"16 5 8"
r=good("memory","session","s1","step",at18,"address","heap2","count",8); call same "code 9 and qty 5 as bytes",cells(r),"9 0 0 0 5 0 0 0"
r=good("state","session","s1","step",last); call same "both blocks freed",r["heap"][1]["live"] r["heap"][2]["live"],"0 0"

say "3 a fault makes a timeline and changes nothing else"
before=good("compare","session","s1","two","main"); call same "main is itself",before["same"],1
at=0
do n=1 to last                               /* where the second malloc is */
  do c over good("changes","session","s1","first",n,"last",n)["steps"][1]["changes"]
    if c["action"]=="alloc" & c["where"]=="heap2" then at=n
  end
end
call same "second malloc found",at>0,1
r=good("fault","session","s1","step",at-1,"kind","api_fail","name","malloc","value",2); call same "timeline t1",r["timeline"] r["steps"],"t1" at-1
r=good("run","session","s1","timeline","t1","from",at-1); call same "stops at p->code",r["stopped"] r["refusal"]["code"] r["refusal"]["line"],"REFUSED UB_NULL 7"
r=good("why","session","s1","timeline","t1","step",r["step"],"target","p"); call same "p was written by the failed call",r["write"]["line"] r["write"]["new"] r["write"]["by"],"6 NULL add()"
r=good("compare","session","s1","two","t1"); call same "they part at the malloc",r["firstDifference"],at
r=good("run","session","s1","from",0,"count",20000); call same "main still returns 8",r["value"],8
call bad "a call that is past","CONFLICT","fault","session","s1","step",at,"kind","api_fail","name","malloc","value",2
call bad "a register in C source","INVALID_ARGUMENT","fault","session","s1","step",5,"kind","register","name","RAX"
r=good("fault","session","s1","step",20,"kind","halt"); r=good("run","session","s1","timeline",r["timeline"],"from",20)
call same "halt",r["stopped"] r["refusal"]["code"] r["step"],"REFUSED HALTED 20"
r=good("rollback","session","s1","timeline","t1","step",20); tl=r["timeline"]
r=good("run","session","s1","timeline",tl,"from",20); call same "rolled back before the fault: it is gone",r["stopped"] r["value"],"RETURNED 8"
r=good("rollback","session","s1","timeline","t1","step",at+1); r=good("run","session","s1","timeline",r["timeline"],"from",at+1)
call same "rolled back after the fault: it is still there",r["refusal"]["code"],"UB_NULL"

say "4 assembly: refused, put right by hand, on to the next mistake"
r=good("open","engine","asm-x86-64","source",faulty); call same "second session",r["session"],"s2"
r=good("run","session","s2"); call same "first refusal is on DIV or before",r["stopped"] (r["line"]>0),"REFUSED 1"
end1=r["step"]
r=good("fault","session","s2","step",1,"kind","register","name","RBX","value",0)
r=good("run","session","s2","timeline","t1","from",1); call same "EBX known: EDX is next",r["refusal"]["code"] r["line"],"UNINITIALISED 15"
r=good("fault","session","s2","timeline","t1","step",r["step"],"kind","register","name","RDX","value",0); call same "a value put in where it was refused",r["timeline"],"t2"
r=good("run","session","s2","timeline","t2","from",r["steps"]); call same "divided; RET takes the pushed RBX, which had no value",r["refusal"]["code"] r["line"],"UNINITIALISED 16"
r=good("state","session","s2","timeline","t2","step",r["step"]); call same "100/4 = 25",hex(r,"RAX"),"0000000000000019"
r=good("why","session","s2","timeline","t2","step",r["step"],"target","RDX"); call same "RDX last written by DIV",r["write"]["by"]~word(1),"div"
r=good("memory","session","s2","step",0,"address","0x"||d2x(addressOf("numbers")),"count",8); call same "10 and 20",r["bytes"],"0A00000014000000"
call bad "no such register","INVALID_ARGUMENT","fault","session","s2","step",1,"kind","register","name","EBX"
call bad "too large","INVALID_ARGUMENT","fault","session","s2","step",1,"kind","register","name","RBX","value",2**64
call bad "a bit that is not there","INVALID_ARGUMENT","fault","session","s2","step",1,"kind","flip_bit","name","RSP","value",64
call bad "a bit of a register without a value","CONFLICT","fault","session","s2","step",1,"kind","flip_bit","name","RBX","value",0
call bad "source that is not assembly","INVALID_ARGUMENT","open","engine","asm-z80","source","main() { }"
call bad "source that is not C","INVALID_ARGUMENT","open","engine","c","source","this is not C"

say "5 every step of every timeline, last to first, twice, and again in a new bench"
sums=.directory~new
do pair over .array~of("s1 main","s1 t1","s2 t2")
  parse var pair sid tid
  top=summary(sid,tid)["steps"]
  do n=top to 0 by -1; sums[pair n]=flat(good("state","session",sid,"timeline",tid,"step",n)); end
  wrong=0
  do n=0 to top
    if flat(good("state","session",sid,"timeline",tid,"step",n))\==sums[pair n] then wrong=wrong+1
  end
  call same pair "read again forward," top+1 "places",wrong,0
end
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~log)         /* the MI is gone; a new one has only the share */
do pair over .array~of("s1 main","s1 t1","s2 t2")
  parse var pair sid tid
  top=summary(sid,tid)["steps"]; wrong=0
  do n=0 to top
    if flat(good("state","session",sid,"timeline",tid,"step",n))\==sums[pair n] then wrong=wrong+1
  end
  call same pair "after the MI was lost",wrong,0
end

say "6 one tenant never sees another"
r=ask("globex","r-g1","sessions",.directory~new); call same "globex has nothing",r["result"]["sessions"]~items,0
a=.directory~new; a["session"]="s1"; a["step"]=0
r=ask("globex","r-g2","state",a); call same "globex asks for s1",r["error"]["code"],"NOT_FOUND"
do sid over .array~of("../s1","s1.1","t61636D65/s1","s","S1","last")
  a["session"]=sid; r=ask("globex","r-g"sid,"state",a); call same "session" sid,r["error"]["code"],"NOT_FOUND"
end
r=ask("","r-g9","sessions",.directory~new); call same "a call without a tenant",r["error"]["code"],"INTERNAL"

say "7 the same request twice runs once"
a=.directory~new; a["session"]="s1"; a["step"]=30; a["kind"]="halt"
x=ask("acme","same-1","fault",a); y=ask("acme","same-1","fault",a)
call same "the same timeline",x["result"]["timeline"],y["result"]["timeline"]
a2=a~copy; a2["step"]=31
x=ask("acme","same-1","fault",a2); call same "the same id for something else",x["error"]["code"],"CONFLICT"

say "8 limits"
lim=.directory~new; lim["steps"]=50; lim["sessions"]=1; lim["timelines"]=2
a=.directory~new; a["engine"]="c"; a["source"]="int main(){int i=0; while(1){i=i+1; if(i>1000) i=0;} return i;}"
r=ask("small","l1","open",a,lim); call same "one session",r["result"]["session"],"s1"
r=ask("small","l2","open",a,lim); call same "not two",r["error"]["code"] r["error"]["retryable"],"RATE_LIMITED 1"
b=.directory~new; b["session"]="s1"
r=ask("small","l3","run",b,lim); call same "a program without an end stops at the limit",r["result"]["stopped"] r["result"]["step"],"LIMIT 50"
b["step"]=51; r=ask("small","l4","state",b,lim); call same "no further",r["error"]["code"],"RATE_LIMITED"
b["step"]=10; b["kind"]="halt"; r=ask("small","l5","fault",b,lim); r=ask("small","l6","fault",b,lim); call same "two timelines at most",r["error"]["code"],"RATE_LIMITED"
b=.directory~new; b["session"]="s1"; r=ask("small","l7","close",b,lim); call same "closed",r["ok"],1
r=ask("small","l8","open",a,lim); call same "and room again, with a new number",r["result"]["session"],"s2"

say "9 a long run does not hold up another session"
a=.directory~new; a["engine"]="c"; a["source"]="int main(){int i; int s=0; for(i=0;i<3000;i++){ s=(s*3+i)%1000; } return s;}"
r=ask("slow","p1","open",a)
b=.directory~new; b["session"]="s1"; b["count"]=20000
m=.BenchTester~new; first=.array~new
long=m~start("later",.t~s,"slow","p2","run",b,first)
call SysSleep .02
r=ask("acme","p3","state",args("session","s1","step",3)); first~append("short")
long~result                                  /* waits for the long one */
call same "the short one was answered first",first[1],"short"

say "10 a damaged store"
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~log)
folder=work"/t"c2x("acme")
do entry over .File~new(folder)~list
  if entry~left(3)=="s1." then do; parse var entry . "." copy; end
end
s=.stream~new(folder"/s1."copy+1); s~open("write replace"); s~lineout("CORNERMAN-BENCH-RECIPE 1"); s~lineout("session s1"); s~close
r=good("state","session","s1","step",3); call same "half a copy is passed over",flat(r),sums["s1 main 3"]
s=.stream~new(folder"/s9.1"); s~open("write replace")
do l over .array~of("CORNERMAN-BENCH-RECIPE 1","session s9","engine c","version oorexx_rexxmas_c_interpreter 0.1","source" c2x("int main(){return 0;}"),"reached main 0","end"); s~lineout(l); end
s~close
call bad "made with another engine version","CONFLICT","state","session","s9","step",0
r=good("sessions"); n=0
do x over r["sessions"]; if x["problem"]\==.nil then n=n+1; end
call same "it is listed, with the reason",r["sessions"]~items n,"3 1"

say "11 the log says what was done and nothing of the program"
s=.stream~new(work".log"); log=s~charin(1,s~chars); s~close
call same "calls are logged",log~countstr("tool run")>5,1
call same "no source, title or value",log~pos("struct") log~pos("two orders") log~pos("malloc"),"0 0 0"

say "12 leaving"
x=.t~s~exportTenant("acme"); call same "export has every session",x~items,3
.t~s~eraseTenant("acme"); call same "nothing is left",.File~new(folder)~exists,0
r=good("sessions"); call same "and none is listed",r["sessions"]~items,0

say "13 the example of each chip"
do pair over .array~of("x86-64 strings.asm","m68000 strings.x68","riscv32 hello.rv","armv4t hello.arm","mos6502 hello.a65","z80 hello.z80")
  parse var pair chip file
  src=text(root"/packages/oorexx_asm_machine_v0.1-dev2/examples/"file)
  r=good("open","engine","asm-"chip,"source",src); sid=r["session"]; zero=flat(good("state","session",sid,"step",0))
  r=good("run","session",sid,"count",20000); top=r["step"]
  out=good("state","session",sid,"step",top)["output"]
  /* the machine by itself, without the bench */
  alone=.AsmMachines~build(chip,src); how=alone~run(20000)
  call same chip "as without the bench",r["stopped"] top out,how alone~steps alone~environment~output
  call same chip "back at the start",flat(good("state","session",sid,"step",0)),zero
end

say "14 ChatGPT's C corpus through the bench"
folder=root"/packages/oorexx_rexxmas_c_interpreter_v0.6/shared/"; run=0; wrong=0
s=.stream~new(folder"manifest.tsv"); service=.t~s; big=.directory~new; big["steps"]=100000; big["sessions"]=5
do l over s~arrayIn
  parse var l file "09"x kind "09"x want "09"x .
  if kind\=="RETURN" & kind\=="REFUSE" then iterate
  run=run+1; a=args("engine","c","source",text(folder||file))
  r=ask("corpus","o"run,"open",a,big)
  if \r["ok"] then have="REFUSE" codeIn(r["error"]["detail"])
  else do
    sid=r["result"]["session"]
    r=ask("corpus","r"run,"run",args("session",sid,"count",99999),big)["result"]
    if r["stopped"]=="RETURNED" then have="RETURN" r["value"]
    else if r["refusal"]\==.nil then have="REFUSE" r["refusal"]["code"]
    else have=r["stopped"]
    if have=="STEP_LIMIT" then have="REFUSE LIMIT_STEPS"  /* the bench stops first; the meaning is the same */
    call ask "corpus","c"run,"close",args("session",sid),big
  end
  if have\==kind want then do; wrong=wrong+1; say "   " file "expected" kind want "got" have; end
end
s~close
call same run "programs, answers other than the manifest's",wrong,0
call same "the corpus was there",run>200,1

say "15 every class tells its version"
do name over .array~of("BenchRefusal","BenchFault","BenchEngine","BenchRun","BenchCEngine","BenchCRun","BenchMachineEngine","BenchMachineRun","BenchTimeline","BenchSession","BenchTools","BenchLimits","BenchService","BenchStore","BenchLog","BenchLogFile")
  c=.context~package~findClass(name); o=c~methods(.nil); have=0
  if c~method("MODULE_VERSION")\==.nil & c~method("MODULE_LASTCHANGED")\==.nil then have=1
  call same name,have,1
end

call SysFileDelete work".log"
say .t~pass "passed," .t~fail "failed"
exit (.t~fail>0)

::routine same
  use arg what,have,want
  if have==want then do; .t~pass=.t~pass+1; return; end
  .t~fail=.t~fail+1
  say "FAIL" what": expected ["want"] got ["have"]"
::routine args
  a=.directory~new
  do i=1 to arg() by 2; a[arg(i)]=arg(i+1); end
  return a
::routine ask
  use arg tenant,id,tool,a,limits=.nil
  r=.directory~new; r["tenant"]=tenant; r["requestId"]=id; r["tool"]=tool; r["arguments"]=a
  if limits\==.nil then r["limits"]=limits
  return .t~s~call(r)
::routine good                              /* tool, name, value, ... as tenant acme; must work */
  a=.directory~new
  do i=2 to arg() by 2; a[arg(i)]=arg(i+1); end
  .t~n=.t~n+1
  r=ask("acme","n".t~n,arg(1),a)
  if r["ok"] then return r["result"]
  say "FAIL" arg(1) "answered" r["error"]["code"] r["error"]["detail"]; .t~fail=.t~fail+1
  exit 1
::routine bad                               /* what, code, tool, name, value, ... */
  a=.directory~new
  do i=4 to arg() by 2; a[arg(i)]=arg(i+1); end
  .t~n=.t~n+1
  r=ask("acme","n".t~n,arg(3),a)
  if r["ok"] then call same arg(1),"it was done",arg(2)
  else call same arg(1),r["error"]["code"],arg(2)
::routine text
  use arg name
  s=.stream~new(name)
  if s~open("read")\=="READY:" then return ""
  t=s~charin(1,s~chars); s~close
  return t
::routine varOf
  use arg state,function,name
  do v over state["variables"]
    if v["function"]==function & v["name"]==name then return v["value"]
  end
  return "(not there)"
::routine hex
  use arg state,name
  do r over state["registers"]; if r["name"]==name then return r["hex"]; end
  return ""
::routine cells
  use arg m
  t=""
  do c over m["cells"]; t=t c["value"]~changestr("<uchar>",""); end
  return t~strip
::routine codeIn
  use arg detail
  parse var detail "source: " code ":"
  return code
::routine summary
  use arg sid,tid
  do s over good("sessions")["sessions"]
    if s["session"]==sid then do t over s["timelines"]; if t["timeline"]==tid then return t; end
  end
::routine addressOf                         /* a data label of faulty.asm, from the assembler itself */
  use arg name
  cpu=.AsmMachines~newCpu("x86-64")
  return .AsmMachines~newAssembler(cpu)~assemble(text(value("ALCHEMY_REPO_ROOT",,"ENVIRONMENT")"/packages/oorexx_asm_machine_v0.1-dev2/examples/faulty.asm"))~symbols[name]
::routine flat                              /* a whole answer as one text */
  use arg o
  if o~isA(.array) then do; t="["; do x over o; t=t||flat(x)","; end; return t"]"; end
  if o~isA(.directory) then do; t="{"; do k over o~allIndexes~sort; t=t||k"="flat(o[k])","; end; return t"}"; end
  return o~string
::class BenchTester
::method later unguarded
  use arg service,tenant,id,tool,a,first
  r=.directory~new; r["tenant"]=tenant; r["requestId"]=id; r["tool"]=tool; r["arguments"]=a
  x=service~call(r); first~append("long")
  return x
::requires "BenchService.cls"
::requires "BenchC.cls"
::requires "BenchMachine.cls"
::requires "BenchLog.cls"
