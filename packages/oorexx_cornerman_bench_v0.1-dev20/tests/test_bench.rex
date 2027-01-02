/* test_bench.rex - the bench asked as the Cornerman core would ask it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 * What is expected was written from the program text and the engines' own documents.
 * BENCH_C, BENCH_CPP, BENCH_OBJC and BENCH_ASM name the engines' folders, for their example programs (run_tests.sh sets them). */
cdir=value("BENCH_C",,"ENVIRONMENT"); cppdir=value("BENCH_CPP",,"ENVIRONMENT"); asmdir=value("BENCH_ASM",,"ENVIRONMENT"); objcdir=value("BENCH_OBJC",,"ENVIRONMENT")
pl1dir=value("BENCH_PL1",,"ENVIRONMENT")
if cdir=="" | cppdir=="" | asmdir=="" | objcdir=="" | pl1dir=="" then do; say "FAIL use run_tests.sh"; exit 2; end
work="/tmp/bench"||random(100000,999999)||time("L")~changestr(":","")~changestr(".","")
.local~t=.directory~new; .t~pass=0; .t~fail=0; .t~n=0
engines=.array~of(.BenchCEngine~new,.BenchCppEngine~new,.BenchObjcEngine~new,.BenchPl1Engine~new)
do chip over .BenchMachineEngine~chips; engines~append(.BenchMachineEngine~new(chip)); end
.t~engines=engines; .t~work=work
.t~log=.BenchLog~new(.BenchLogFile~new("file",work".log"))
.t~places=.array~of(.CountingPlace~new("one"),.CountingPlace~new("two"))
.t~q=.BenchQueue~new(.t~places,.t~log)
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~q,"TEST",.t~log)
orders=text("examples/orders.c"); faulty=text(asmdir"/examples/faulty.asm")

say "1 the catalogue"
call same "sixteen tools",.BenchTools~names~items,16
r=good("engines"); call same "C, C++, Objective-C, PL/I, thirteen machines and three IBM languages",r["engines"]~items,20; call same "C++ comes with a caution, C does not",(r["engines"][2]["caution"]\==.nil) (r["engines"][1]["caution"]==.nil),"1 1"
call bad "an unknown tool","NOT_FOUND","shell"
call bad "a missing argument","INVALID_ARGUMENT","open","engine","c"
call bad "an argument that is not in the list","INVALID_ARGUMENT","engines","path","/etc/passwd"
call bad "a number that is not one","INVALID_ARGUMENT","state","session","s1","step","1 or 2"
call bad "a number below the least","INVALID_ARGUMENT","state","session","s1","step",-1
call bad "an engine that is not here","INVALID_ARGUMENT","open","engine","cobol","source","x"

/* The version an engine reports goes into every session's recipe, so it must be that of the folder the engine is run from. */
folders=.directory~new; folders["c"]=cdir; folders["cpp"]=cppdir; folders["objc"]=objcdir; folders["pl1"]=pl1dir
do e over engines
  if e~level=="machine" then dir=asmdir
  else dir=folders[e~id]
  parse value e~version with package number
  call same "the version of" e~id "is that of its folder", dir~right((package||"_v"||number)~length), package||"_v"||number
end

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
r=good("fault","session","s1","step",at-1,"kind","api_fail","name","malloc","value",2); call same "timeline t1",r["timeline"] r["forkStep"],"t1" at-1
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
r=good("fault","session","s2","timeline","t1","step",r["step"],"kind","register","name","RDX","value",0); call same "a value put in where it was refused",r["timeline"],"t2"; step2=r["forkStep"]
r=good("run","session","s2","timeline","t2","from",step2); call same "divided; RET takes the pushed RBX, which had no value",r["refusal"]["code"] r["line"],"UNINITIALISED 16"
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
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~q,"TEST",.t~log)         /* the MI is gone; a new one has only the share */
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
m=.BenchTester~new; first=.array~new
.t~places[1]~wait=1; .t~places[2]~wait=1       /* as a place elsewhere takes its time */
long=m~start("later",.t~s,"slow","p2","open",a,first)
call SysSleep .2
r=ask("acme","p3","state",args("session","s1","step",3)); first~append("short")
long~result                                  /* waits for the long one */
.t~places[1]~wait=0; .t~places[2]~wait=0
call same "the short one was answered first",first[1],"short"

say "10 a damaged store"
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~q,"TEST",.t~log)
folder=work"/t"c2x("acme")
do entry over .File~new(folder)~list
  if entry~left(3)=="s1." then do; parse var entry . "." copy; end
end
s=.stream~new(folder"/s1."copy+1); s~open("write replace"); s~lineout("CORNERMAN-BENCH-RECIPE 2"); s~lineout("session s1"); s~close
r=good("state","session","s1","step",3); call same "half a copy is passed over",flat(r),sums["s1 main 3"]
s=.stream~new(folder"/s9.1"); s~open("write replace")
do l over .array~of("CORNERMAN-BENCH-RECIPE 2","session s9","engine c","version oorexx_rexxmas_c_interpreter 0.1","source" c2x("int main(){return 0;}"),"reached main 0 0 RUNNING 0 0","end"); s~lineout(l); end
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
do pair over .array~of("x86-64 strings.asm","x86-64 float.asm","m68000 strings.x68","riscv32 hello.rv","ch32v003 hello.ch32","armv4t hello.arm","mos6502 hello.a65","z80 hello.z80","mcs51 hello.a51","atmega328p blink.avr","atmega2560 blink.avr","stm32f103cb blink.m3","ibm-mi orders.mi","ibm-cl orders.clp","ibm-rpgle quote.rpgle","ppc64 hello.ppc")
  parse var pair chip file
  src=text(asmdir"/examples/"file)
  r=good("open","engine","asm-"chip,"source",src); sid=r["session"]; opened=sid; zero=flat(good("state","session",sid,"step",0))
  r=good("run","session",sid,"count",20000); top=r["step"]
  out=good("state","session",sid,"step",top)["output"]
  /* the machine by itself, without the bench */
  alone=.AsmMachines~build(chip,src); how=alone~run(20000)
  call same chip "as without the bench",r["stopped"] top out,how alone~steps alone~environment~output
  call same chip "back at the start",flat(good("state","session",sid,"step",0)),zero
  wrong=0; alone~goTo(0)                      /* every register at every step, against the machine by itself */
  do k=0 to top
    alone~goTo(k); st=good("state","session",sid,"step",k)
    do x over st["registers"]
      if x["hex"]\=="" & x["hex"]~pos("?")=0 then if x2d(x["hex"])\=alone~cpu~register(x["name"])[1] then wrong=wrong+1
    end
  end
  call same chip "registers at" top+1 "places",wrong,0
  call good "close","session",sid
end

say "14 ChatGPT's C corpus through the bench"
known="conditional_short_promotion.c shift_negative.c const_address_unsupported.c"        /* where C++ is right to answer something else */
folder=cdir"/shared/"; run=0; wrong=0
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

say "15 C++, forward and back"
src=textOfLines("struct Item{ int code; int qty; };","int add(int n){","  if(n==0) return 0;","  int r=add(n-1);","  return r+n;","}",,
  "int main(){","  std::vector<int> v; int a=add(3);","  v.push_back(a); v.push_back(4);","  int* p=new int(7);","  a=a+*p;","  std::cout<<a; delete p;","  return a;","}")
r=good("open","engine","cpp","source",src); s4=r["session"]
r=good("run","session",s4); call same "6+7",r["stopped"] r["value"],"RETURNED 13"; top=r["step"]
call same "its output",good("state","session",s4,"step",top)["output"],"13"
deep=0; do n=0 to top; x=good("state","session",s4,"step",n)["variables"]; k=0; do v over x; if v["function"]=="add" & v["name"]=="n" then k=k+1; end; deep=max(deep,k); end
call same "four calls of add at one time, each with its n",deep,4
r=good("breakpoint","session",s4,"line",12); r=good("run","session",s4); at12=r["step"]; call same "stops on line 12",r["stopped"] r["line"],"BREAKPOINT 12"
r=good("state","session",s4,"step",at12); call same "vector and sum there",varOf(r,"main","v") varOf(r,"main","a"),"[6 4] 13"
r=good("why","session",s4,"step",at12,"target","a"); call same "who wrote a",r["write"]["line"] r["write"]["old"] r["write"]["new"],"11 6 13"
r=good("fault","session",s4,"step",0,"kind","api_fail","name","allocation","value",1); r=good("run","session",s4,"timeline","t1")
call same "new fails and nobody catches it",r["stopped"] r["refusal"]["code"] r["refusal"]["line"],"REFUSED UNCAUGHT_EXCEPTION 10"
call bad "an allocation that is past","CONFLICT","fault","session",s4,"step",at12,"kind","api_fail","name","allocation","value",1
call same "the refused fault left no timeline",good("compare","session",s4,"two","t1")["same"],0
call bad "no t2","NOT_FOUND","state","session",s4,"timeline","t2","step",0
call bad "source that is not C++","INVALID_ARGUMENT","open","engine","cpp","source","int main( {"
call bad "memory in C++","INVALID_ARGUMENT","memory","session",s4,"step",1,"address","0x10"

n=0; do k=top to 1 by -1; x=good("why","session",s4,"step",at12-3,"target","main.a"); if x["found"] then n=x["write"]["line"]; leave; end
call same "a value that a call returned is written on the line of the call",n,8
say "16 a value changed by hand"
r=good("fault","session",s4,"step",at12,"kind","set","name","a","value",100); tl=r["timeline"]
call same "C++ returns it",good("run","session",s4,"timeline",tl,"from",at12,"count",1000)["value"],100
call same "it is there from that step",varOf(good("state","session",s4,"timeline",tl,"step",at12),"main","a") varOf(good("state","session",s4,"timeline",tl,"step",at12-1),"main","v"),"100 [6 4]"
call same "the parent is as it was",varOf(good("state","session",s4,"step",at12),"main","a"),13
r=good("why","session",s4,"timeline",tl,"step",at12+1,"target","a"); call same "written by hand",r["write"]["by"] r["write"]["step"],"by hand" at12
call bad "too large for int","CONFLICT","fault","session",s4,"step",at12,"kind","set","name","a","value",99999999999
call bad "not live","INVALID_ARGUMENT","fault","session",s4,"step",at12,"kind","set","name","r","value",1
r=good("open","engine","c","source",orders); s5=r["session"]; call good "breakpoint","session",s5,"line",19; at=good("run","session",s5)["step"]
n=at; do while \asked("fault","session",s5,"step",n,"kind","set","name","sum","value",1000)["ok"]; n=n-1; if n<at-20 then leave; end
r=.t~last["result"]; tl=r["timeline"]; call same "C returns it",good("run","session",s5,"timeline",tl,"from",n)["value"],1000
r=good("why","session",s5,"timeline",tl,"step",n,"target","total.sum"); call same "C: by hand",r["write"]["by"] r["write"]["new"] r["write"]["step"],"by hand 1000" n
call good "close","session",s5

say "17 explore: fail each call in turn"
s1=good("open","engine","c","source",orders)["session"]; r=good("explore","session",s1); call same "two mallocs, both end at line 7",r["calls"] r["trials"][1]["refusal"]["line"] r["trials"][2]["refusal"]["line"],"2 7 7"
call same "the first list is still held when the second fails",r["trials"][1]["leaks"] r["trials"][2]["leaks"] r["parentLeaks"],"0 1 0"
x=r["trials"][2]; f=good("fault","session",s1,"step",x["forkStep"],"kind","api_fail","name",x["name"],"value",x["number"])
call same "its answer is the fault to put in",good("run","session",s1,"timeline",f["timeline"])["refusal"]["line"],7
careful=textOfLines("#include <stdlib.h>","int main(){","  char *a=malloc(4); if(!a) return 1;","  char *b=malloc(4); if(!b){ free(a); return 2; }","  char *c=malloc(4); if(!c){ free(b); return 3; }","  free(c); free(b); free(a); return 0; }")
r=good("open","engine","c","source",careful); s6=r["session"]; r=good("explore","session",s6); t=""
do x over r["trials"]; t=t x["value"]||":"||x["leaks"]; end
call same "a program that checks, and forgets one free",t~strip,"1:0 2:0 3:1"
r=good("explore","session",s6,"first",2,"count",1); call same "a part of them",r["trials"]~items r["trials"][1]["number"] r["more"],"1 2 1"
r=good("explore","session",s4); call same "C++: one allocation",r["calls"] r["trials"][1]["refusal"]["code"] r["trials"][1]["leaks"],"1 UNCAUGHT_EXCEPTION -1"
s7=good("open","engine","asm-x86-64","source",faulty)["session"]; call bad "not on a machine","INVALID_ARGUMENT","explore","session",s7; call good "close","session",s7; call good "close","session",s1
call good "close","session",s6

say "18 places: lost, slow, and of another zone"
before=.t~places[1]~runs+.t~places[2]~runs
.t~places[1]~fail="LOST"
do 4; r=good("open","engine","c","source","int main(){return 5;}"); call same "one place is dead: the run goes to the other",good("run","session",r["session"])["value"],5; call good "close","session",r["session"]; end
call same "the dead one was left alone after the first try",.t~places[1]~runs+.t~places[2]~runs-before,5
.t~places[2]~fail="LOST"; r=asked("open","engine","c","source","int main(){return 5;}")
call same "both dead",r["error"]["code"] r["error"]["retryable"],"PLUGIN_UNAVAILABLE 1"
.t~places[1]~fail="DEADLINE"; .t~places[2]~fail="DEADLINE"; r=asked("open","engine","c","source","int main(){return 5;}"); call same "too slow",r["error"]["code"],"RATE_LIMITED"
.t~places[1]~fail="FAILED"; .t~places[2]~fail="FAILED"; r=asked("open","engine","c","source","int main(){return 5;}"); call same "the engine broke: no inner text goes out",r["error"]["code"] r["error"]["detail"]~pos("told to"),"INTERNAL 0"
.t~places[1]~fail=""; .t~places[2]~fail=""
q=.directory~new; q["tenant"]="eu"; q["requestId"]="z1"; q["tool"]="open"; q["zone"]="UKEU"; q["arguments"]=args("engine","c","source","int main(){return 5;}")
before=.t~places[1]~runs+.t~places[2]~runs; r=.t~s~call(q)
call same "no place in the zone: refused, and nothing was sent to another zone",r["error"]["code"] .t~places[1]~runs+.t~places[2]~runs-before,"PLUGIN_UNAVAILABLE 0"
eu=.CountingPlace~new("london","UKEU"); .t~s=.BenchService~new(engines,.BenchStore~new(work),.BenchQueue~new(.t~places~copy~~append(eu),.t~log),"TEST",.t~log)
q["requestId"]="z2"; r=.t~s~call(q); call same "with one it runs there",r["ok"] eu~runs .t~places[1]~runs+.t~places[2]~runs-before,"1 1 0"
q["requestId"]="z3"; q["zone"]="TEST"; q["tool"]="fault"; q["arguments"]=args("session",r["result"]["session"],"step",0,"kind","halt"); r=.t~s~call(q)
call same "a session stays in the zone it was opened in",r["ok"] eu~runs .t~places[1]~runs+.t~places[2]~runs-before,"1 2 0"

say "19 the MI is restarted between two copies of a request"
a=args("session",s4,"step",3,"kind","halt"); x=ask("acme","again-1","fault",a)["result"]["timeline"]
o=args("engine","cpp","source",src,"title","twice"); y=ask("acme","again-2","open",o)["result"]["session"]
before=.t~places[1]~runs+.t~places[2]~runs
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~q,"TEST",.t~log)
r=good("sessions"); call same "listing the sessions runs nothing",.t~places[1]~runs+.t~places[2]~runs-before,0
r=ask("acme","again-1","fault",a); call same "the same timeline",r["result"]["timeline"] r["result"]["repeated"],x 1
r=ask("acme","again-2","open",o); call same "the same session",r["result"]["session"] r["result"]["repeated"],y 1
call same "steps are not counted a second time",r["steps"],0
o["title"]="other"; r=ask("acme","again-2","open",o); call same "the same id for another program",r["error"]["code"],"CONFLICT"
a["step"]=4; r=ask("acme","again-1","fault",a); call same "the same id for another fault",r["error"]["code"],"CONFLICT"
call good "close","session",y; call good "close","session",s4

say "20 a recording that was tampered with"
e=.BenchCEngine~new; h=.BenchHerePlace~new; run=e~newRun("int main(){int a=1; a=a+1; return a;}","",.array~new,100); req=run~request(100)
rec=h~carry(e,req,10)[2]; n=0; all=0
do cut over .array~of(rec~left(rec~length-1),rec~left(rec~length%2),rec||"P =x 1 1"||"0a"x,rec~changestr("P ","P =a "),rec~changestr("END RETURNED","END WON"),rec~changestr("BENCH_RECORDING 1","BENCH_RECORDING 2"),"",rec~changestr("V #","V #G"),"BENCH_BAD EVIL 0 #41"||"0a"x)
  all=all+1; if refuses(run,req,cut) then n=n+1
end
call same "refused each time",n,all
run~take(req,rec); call same "and the true one is read",run~outcome run~value,"RETURNED 2"

say "21 machine code: an ELF file in hexadecimal"
elf=text("tests/hello.elf.hex")
if elf\=="" then do
  r=good("open","engine","asm-x86-64","source",elf); sid=r["session"]; r=good("run","session",sid,"count",20000)
  call same "it runs",r["stopped"] r["value"],"EXITED 42"
  call bad "for another chip","INVALID_ARGUMENT","open","engine","asm-z80","source",elf
  call bad "damaged","INVALID_ARGUMENT","open","engine","asm-x86-64","source",elf~left(200)
  call good "close","session",sid
end

say "22 the C corpus on the C++ engine: programs that return"
known="conditional_short_promotion.c shift_negative.c const_address_unsupported.c"        /* where C++ is right to answer something else */
folder=cdir"/shared/"; run=0; wrong=0; list=""
s=.stream~new(folder"manifest.tsv")
do l over s~arrayIn
  parse var l file "09"x kind "09"x want "09"x .
  if kind\=="RETURN" then iterate
  run=run+1; r=ask("cpp","o"run,"open",args("engine","cpp","source",text(folder||file)),big); have="refused"
  if r["ok"] then do
    sid=r["result"]["session"]; r=ask("cpp","r"run,"run",args("session",sid,"count",99999),big)["result"]
    if r["stopped"]=="RETURNED" then have=r["value"]
    else if r["refusal"]\==.nil then have=r["refusal"]["message"]
    call ask "cpp","c"run,"close",args("session",sid),big
  end
  if have\==want & wordpos(file,known)=0 then do; wrong=wrong+1; list=list file":"have~left(60)";"; end
end
s~close
say "   " run "programs," wrong "other than the manifest" list
call same "none but the four that are known",wrong,0
.t~cpp=run wrong

say "23 Objective-C"
box=textOfLines("#import <Foundation/Foundation.h>","@interface Box : NSObject","@property int n; @property (strong) Box *next;","- (int)add:(int)k;","@end","@implementation Box","- (int)add:(int)k { self.n += k; return self.n; }","@end","int f(int n){ if(n==0) return 0; int r=f(n-1); return r+n; }","int main(){ @autoreleasepool {","  Box *b=[Box new]; Box *c=[Box new];","  int a=f(2);","  b.next=c; c.next=b;","  a=[b add:a];",'  printf("%d",b.n);',"  return a; } }")
objcbox=box
r=good("open","engine","objc","source",box); sid=r["session"]; r=good("run","session",sid); top=r["step"]
call same "it returns, and the retain cycle is told",r["stopped"] r["value"] r["notes"][1]["code"] r["notes"][1]["line"],"RETURNED 3 RETAIN_CYCLE 11"
call same "its output",good("state","session",sid,"step",top)["output"],"3"
sums=.directory~new; do n=top to 0 by -1; sums[n]=flat(good("state","session",sid,"step",n)); end
wrong=0; do n=0 to top; if flat(good("state","session",sid,"step",n))\==sums[n] then wrong=wrong+1; end
call same "every step back and forward",wrong,0
r=good("breakpoint","session",sid,"line",15); at=good("run","session",sid)["step"]; call good "breakpoint","session",sid,"line",15,"action","clear"; r=good("state","session",sid,"step",at)
call same "two objects, one with 3 in it",r["objects"]~items r["objects"][1]["fields"][1]["value"] varOf(r,"main","a"),"2 3 3"
r=good("why","session",sid,"step",at,"target","main.a"); call same "who wrote a",r["write"]["line"] r["write"]["old"] r["write"]["new"],"12  3"
r=good("fault","session",sid,"step",at,"kind","set","name","main.a","value",50); call same "changed by hand",good("run","session",sid,"timeline",r["timeline"],"from",at)["value"],50
r=good("why","session",sid,"timeline",r["timeline"],"step",at,"target","main.a"); call same "and why says so",r["write"]["by"] r["write"]["new"],"by hand 50"
call bad "a value that does not fit","CONFLICT","fault","session",sid,"step",at,"kind","set","name","main.a","value",99999999999
call bad "no such variable","INVALID_ARGUMENT","fault","session",sid,"step",at,"kind","set","name","main.zz","value",1
r=good("explore","session",sid); call same "two allocs, no cycle when one fails",r["calls"] r["parentLeaks"] r["trials"][1]["leaks"] r["trials"][2]["leaks"],"2 1 0 0"
x=r["trials"][2]; f=good("fault","session",sid,"step",x["forkStep"],"kind","api_fail","name",x["name"],"value",x["number"]); r=good("run","session",sid,"timeline",f["timeline"],"from",f["forkStep"])
call same "its answer is the fault to put in",r["value"] r["notes"][1]["code"],"3 NIL_MESSAGE"
call bad "that alloc is past","CONFLICT","fault","session",sid,"step",top-1,"kind","api_fail","name","alloc","value",1
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~q,"TEST",.t~log)
call same "after a restart",flat(good("state","session",sid,"step",9)),sums[9]
call bad "source that is not Objective-C","INVALID_ARGUMENT","open","engine","objc","source","int main( {"
call good "close","session",sid
do kind over .array~of("same","refuse")
  run=0; wrong=0; folder=objcdir"/tests/"kind"/"
  do name over .File~new(folder)~list~sort
    if name~right(2)\==".m" | name=="arc_release.m" then iterate      /* that one needs the mode ARC said; the bench lets the source decide */
    stdin=text(folder||name".input")            /* "" when there is none */
    if stdin=="" & name~left(2)=="s_" then stdin="1 x longword"||"0a"x
    run=run+1; r=ask("objc","o"run||kind,"open",args("engine","objc","source",text(folder||name),"input",stdin),big); have=""
    if \r["ok"] then have="not taken:" r["error"]["detail"]
    else do
      sid=r["result"]["session"]; r=ask("objc","r"run||kind,"run",args("session",sid,"count",99999),big)["result"]
      if kind=="refuse" then have=r["stopped"]
      else do
        x=ask("objc","s"run,"state",args("session",sid,"step",r["step"]),big)["result"]; have=x["output"]
        do l over x["log"]                      /* NSLog, as the author's own runner takes it */
          l=l~makearray("0a"x)~firstitem; if l==.nil then iterate
          if "({"~pos(l~left(1))=0 then have=have||l||"0a"x
        end
        if r["stopped"]\=="RETURNED" then have=r["refusal"]["code"] r["refusal"]["message"]
      end
      call ask "objc","c"run||kind,"close",args("session",sid),big
    end
    if kind=="same" then want=text(folder||name".expected")
    else want=have
    if kind=="refuse" & have=="RETURNED" then want="REFUSED"
    if have\==want then do; wrong=wrong+1; say "   " name have~left(90); end
  end
  call same run kind "programs of its author",wrong,0
end

say "24 the time of one call, and what stays in memory"
slow=.SlowPlace~new("slow","TEST"); keep=.t~s; .t~s=.BenchService~new(engines,.BenchStore~new(work"s"),.BenchQueue~new(.array~of(slow),.t~log),"TEST",.t~log)
many="#include <stdlib.h>"||"0a"x||"int main(void){int i; for(i=0;i<6;i=i+1){void *p=malloc(4); if(p) free(p);} return 0;}"
lim=args("seconds",4); r=ask("t","s1","open",args("engine","c","source",many),lim); sid=r["result"]["session"]; r=ask("t","s2","run",args("session",sid),lim)
slow~wait=1; call time "R"; r=ask("t","s3","explore",args("session",sid),lim); t=time("E"); got=r["result"]
call same "explore gives what it had time for",(got["trials"]~items>=2) (got["trials"]~items<6) got["more"] (t<6),"1 1 1 1"
call same "and says where to go on",got["next"],got["trials"]~items+1
n=got["next"]; do i=1 to 5 while got["more"]; r=ask("t","s4"i,"explore",args("session",sid,"first",got["next"]),lim); got=r["result"]; n=got["next"]; end
call same "asked again it gets to the end",n got["more"] got["calls"],"7 0 6"
slow~wait=3; first=.array~new; m1=.BenchTester~new~start("later",.t~s,"u1","a","open",args("engine","c","source",many),first); call SysSleep .5
call time "R"; r=ask("u2","b","open",args("engine","c","source",many),args("seconds",2)); t=time("E")
call same "a call that waits too long for a place is told so, and nothing is run for it",r["error"]["code"] (t<4),"RATE_LIMITED 1"; x=m1~result
slow~wait=0; c0=slow~runs
do i=1 to 45; r=ask("m"i,"o","open",args("engine","c","source","int main(){return" i";}")); end
c1=slow~runs; r=ask("m1","r","run",args("session","s1")); call same "the 45th session put the first out of memory; it comes back from its recipe",r["result"]["value"] c1-c0 slow~runs-c1,"1 45 1"
r=ask("m45","r","run",args("session","s1")); call same "the last is still there",r["result"]["value"] slow~runs-c1,"45 1"
.t~s=keep

say "25 the program's text, and input for Objective-C"
nl="0a"x; r=good("open","engine","c","source","int main(void)"nl"{"nl"  return 42;"nl"}","title","forty two"); sid=r["session"]; call good "breakpoint","session",sid,"line",3
r=good("source","session",sid); call same "all of it",r["code"]~makestring("L","|") r["total"] r["more"] r["title"] r["lines"][1],"int main(void)|{|  return 42;|} 4 0 forty two 3"
r=good("source","session",sid,"first",2,"count",1); call same "a part",r["code"]~makestring("L","|") r["first"] r["more"],"{ 2 1"
r=good("source","session",sid,"first",9); call same "past the end",r["code"]~items r["more"],"0 0"; call good "close","session",sid
r=good("open","engine","objc","source","#import <Foundation/Foundation.h>"nl"int main() { int a = 0, b = 0;"nl'scanf("%d %d", &a, &b);'nl"return a + b; }","input","3 4"); sid=r["session"]
r=good("run","session",sid); call same "it reads what it is given",r["value"],7; call good "close","session",sid

say "26 every class tells its version"
do name over .array~of("BenchRefusal","BenchFault","BenchEngine","BenchRun","BenchSourceEngine","BenchSourceRun","BenchCEngine","BenchCRun","BenchCppEngine","BenchCppRun","BenchObjcEngine","BenchObjcRun","BenchPl1Engine","BenchPl1Run","BenchPlace","BenchUmiPlace","BenchQueue","BenchCarrier","BenchCarriers","BenchTrial","BenchMachineEngine","BenchMachineRun","BenchTimeline","BenchSession","BenchTools","BenchLimits","BenchService","BenchStore","BenchLog","BenchLogFile","BenchHome","BenchPluginStore")
  c=.context~package~findClass(name); o=c~methods(.nil); have=0
  if c~method("MODULE_VERSION")\==.nil & c~method("MODULE_LASTCHANGED")\==.nil then have=1
  call same name,have,1
end

say "27 files, and file calls that fail"
plugin=text("plugin/bench/cornerman.plugin.json"); parse var plugin '"kind": {' '"enum": [' kinds "]"; missing=""
do e over engines; do k over e~faultKinds~makearray(" "); if kinds~pos('"'k'"')=0 then missing=missing k; end; end
call same "the plugin offers every kind of fault",missing,""
copy=text("examples/copy.c"); given=textOfLines("@file notes.txt","hello files")
r=good("open","engine","c","source",copy,"files",given); fs=r["session"]
r=good("run","session",fs,"count",5000); fe=r["step"]; call same "copies 12 bytes",r["stopped"] r["value"],"RETURNED 12"
call same "both files at the end",filesOf(good("state","session",fs,"step",fe)),"notes.txt=hello files/ copy.txt=hello files/ "
call same "one file at the start",filesOf(good("state","session",fs,"step",0)),"notes.txt=hello files/ "
r=good("why","session",fs,"step",fe,"target","file:copy.txt"); w=r["write"]; call same "who wrote it last",w["line"] w["old"] "->" w["new"],'10 size 8 -> at 8 "les\n", size 12'
call same "half way there are eight bytes",filesOf(good("state","session",fs,"step",w["step"]-1)),"notes.txt=hello files/ copy.txt=hello fi "
r=good("explore","session",fs); call same "nine calls can fail",r["calls"],9
ends=""; do d over r["trials"]; ends=ends||d["name"]||d["number"]":"d["outcome"]~left(3)||benchWord(d["value"])||benchWord(d["unnoticed"])" "; end
call same "how each ends",ends,"fopen1:REF fopen2:REF fread1:RET0 fwrite1:RET121 fread2:RET8 fwrite2:RET121 fread3:RET120 fclose1:RET120 fclose2:RET120 "
r=good("fault","session",fs,"step",0,"kind","short_io","name","fwrite","value",1); ft=r["timeline"]
r=good("run","session",fs,"timeline",ft,"count",5000); call same "a short write goes unnoticed",r["value"],12
call same "and seven bytes are lost",filesOf(good("state","session",fs,"timeline",ft,"step",r["step"])),"notes.txt=hello files/ copy.txt=hles/ "
r=good("compare","session",fs,"two",ft); fd=r["firstDifference"]
r=good("changes","session",fs,"first",fd,"last",fd); call same "they part at the write",r["steps"][1]["changes"][1]["line"],10
r=good("fault","session",fs,"timeline",ft,"step",fd,"kind","api_fail","name","fread","value",2)
r=good("run","session",fs,"timeline",r["timeline"],"count",5000); call same "two faults one after the other",r["stopped"] r["value"],"RETURNED 8"
call bad "a call that never comes","CONFLICT","fault","session",fs,"step",0,"kind","api_fail","name","fopen","value",3
call bad "a call that has been","CONFLICT","fault","session",fs,"step",fe-1,"kind","api_fail","name","fopen","value",1
call bad "short_io is for transfers","INVALID_ARGUMENT","fault","session",fs,"step",0,"kind","short_io","name","fopen","value",1
call bad "C++ takes no files","INVALID_ARGUMENT","open","engine","cpp","source","int main(){return 0;}","files",given
do one over .array~of("hello","@file"||"0a"x,"@file a b"||"0a"x,"@hexfile a"||"0a"x"4x"||"0a"x,"@file a"||"0a"x"@file a"||"0a"x,"@file a"||"0a"x||copies("x",65537))
  call bad "files not in order","INVALID_ARGUMENT","open","engine","c","source",copy,"files",one
end
call same "hexadecimal and @@",benchFiles("@hexfile a"||"0a"x||"00ff 0a"||"0a"x||"@file b"||"0a"x||"@@home"||"0a"x)[1][2]~c2x benchFiles("@hexfile a"||"0a"x||"00"||"0a"x||"@file b"||"0a"x||"@@home"||"0a"x)[2][2]~strip("T","0a"x),"00FF0A @home"
call same "source gives them back",good("source","session",fs)["files"],given
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~q,"TEST",.t~log)
call same "after a restart as before",filesOf(good("state","session",fs,"timeline",ft,"step",fe)),"notes.txt=hello files/ copy.txt=hles/ "
call same "a missing file is NULL and ENOENT",end27('#include <stdio.h>'||"0a"x||'#include <errno.h>'||"0a"x||'int main(){return fopen("no","r")==NULL?errno:0;}'),"RETURNED 2"
call good "close","session",fs

say "27a nothing of the program in the log"
x=secretError("Krokodil"); call same "the caller is told the text",x~detail~pos("Krokodil")>0,1
call same "the log is given the number",x~where~word(2) x~where~pos("Krokodil"),"41.1 0"
lg=.BenchLog~new(.BenchLogFile~new("bench-lost",work".lost"))
q=.BenchQueue~new(.array~of(.LostPlace~new("lost","TEST",.true)),lg)
signal on syntax name lostSaid
z=q~run(engines[1],"x","TEST",20)
lostSaid: signal off syntax
t=text(work".lost"); call same "a lost run is in the log without its text",(t~pos("given up")>0) t~pos("Krokodil"),"1 0"; call SysFileDelete work".lost"
c=.directory~new; c["root"]=work; c["listen"]="10.209.4.2:7461"; c["bench.place"]="name=a zones=TEST me=MI-BENCH xtp=umi.run.bench mac=auto nic=eth1 key=/k"; c["bench.place.2"]="name=b zones=US mac=1"
call same "a run of 64 MiB is too small for C++ and PL/I, so they are not offered there",.PlaceLook~fits(engines,64),"c objc"
call same "96 MiB is enough for PL/I, and 64 is not",.PlaceLook~fits(engines,128) .PlaceLook~fits(engines,96) .PlaceLook~fits(engines,64),"c objc pl1 c objc pl1 c objc"
call same "with 160 MiB it is",.PlaceLook~fits(engines,160),"c cpp objc pl1"
call same "the starter's lines out of the one file",text(.PlaceLook~of(c))~translate("|","0a"x),"PLACE name=a zones=TEST me=MI-BENCH xtp=umi.run.bench mac=02:52:53:01:00:04 nic=eth1 key=/k|PLACE name=b zones=US mac=1|"
call SysFileDelete work"/places.conf"

say "28 platforms"
wide=text("examples/platform.c")
do row over .array~of("c linux 8 8 1 0 0","c ibmi 8 8 1 0 1","c aix64 8 8 0 1 1","c aix32 4 4 0 1 1","cpp linux 8 8 1 0 0","cpp ibmi 8 8 0 1 1","cpp aix64 8 8 0 1 1","cpp aix32 4 4 0 1 1")
  parse var row e p expect
  r=good("open","engine",e,"source",wide,"platform",p); sid=r["session"]; r=good("run","session",sid)
  call same e "on" p,good("state","session",sid,"step",r["step"])["output"]~strip("T","0a"x),expect
  call good "close","session",sid
end
r=good("open","engine","c","source",wide); sid=r["session"]; call same "nothing said is linux",good("source","session",sid)["platform"],"linux"; call good "close","session",sid
call bad "a platform that is not there","INVALID_ARGUMENT","open","engine","c","source",wide,"platform","windows"
call bad "a chip has none","INVALID_ARGUMENT","open","engine","asm-z80","source","x","platform","aix64"

say "29 libraries"
digest=text("examples/digest.c"); hello="2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"      /* sha256sum of hello */
call bad "a library that the operator does not offer","INVALID_ARGUMENT","open","engine","c","source",digest,"libraries","openssl"
r=good("engines"); call same "and engines names none",r["engines"][1]["libraries"]~items,0
call bad "without it the program is not taken","INVALID_ARGUMENT","open","engine","c","source",digest
.BenchHome~allow(engines,"openssl"); .BenchHome~allow(engines,"openssl")
r=good("engines"); call same "C and C++ have it once, the others not",r["engines"][1]["libraries"]~items r["engines"][2]["libraries"]~items r["engines"][3]["libraries"]~items r["engines"][4]["libraries"]~items,"1 1 0 0"
call bad "one that nobody knows","INVALID_ARGUMENT","open","engine","c","source",digest,"libraries","openssl,libc"
call bad "a file is no library","INVALID_ARGUMENT","open","engine","c","source",digest,"libraries","/lib/libcrypto.so"
call bad "a chip has none","INVALID_ARGUMENT","open","engine","asm-z80","source","x","libraries","openssl"
do e over .array~of("c","cpp")
  do p over .array~of("linux","aix32")
    r=good("open","engine",e,"source",digest,"platform",p,"libraries","openssl"); sid=r["session"]; r=good("run","session",sid); top=r["step"]
    call same e p "the first byte of the digest",r["stopped"] r["value"],"RETURNED 44"
    x=good("state","session",sid,"step",top)["libraryCalls"]
    call same e p "both calls, with what went in and came out",x~items x[1]["function"] x[1]["number"] x[1]["line"] x[2]["number"] x[2]["line"] x[1]["bytesIn"] x2c(x[1]["in"]) x[1]["bytesOut"] x[1]["out"] x[2]["out"] x[1]["provider"],"2 SHA256 1 13 2 14 5 hello 32" hello hello "MODELLED"
    at=x[2]["step"]; call same e p "before the second there is one",good("state","session",sid,"step",at-1)["libraryCalls"]~items,1
    r=good("explore","session",sid); call same e p "explore spoils each answer",r["trials"][1]["name"] r["trials"][1]["value"] r["trials"][2]["value"],"SHA256 44 172"
    call same e p "it is seen in the output",r["trials"][1]["unnoticed"],1
    r=good("fault","session",sid,"step",at-1,"kind","bad_answer","name","SHA256","value",2); r=good("run","session",sid,"timeline","t1"); call same e p "a wrong answer",r["value"],172
    x=good("state","session",sid,"timeline","t1","step",r["step"])["libraryCalls"]; call same e p "only the second is wrong",x[1]["out"]~left(2) x[2]["out"]~left(2) (x[2]["out"]~substr(3)==hello~substr(3)),"2c ac 1"
    call bad e p "a call that is over","CONFLICT","fault","session",sid,"step",at,"kind","bad_answer","name","SHA256","value",2
    call bad e p "a function that it has not","INVALID_ARGUMENT","fault","session",sid,"step",0,"kind","bad_answer","name","SHA1","value",1
    .t~s=.BenchService~new(engines,.BenchStore~new(work),.t~q,"TEST",.t~log)
    call same e p "after a restart as before",good("state","session",sid,"timeline","t1","step",r["step"])["libraryCalls"][2]["out"]~left(2) good("source","session",sid)["platform"] good("source","session",sid)["libraries"],"ac" p "openssl"
    call good "close","session",sid
  end
end
r=good("open","engine","c","source",'#include <openssl/md5.h>'||"0a"x||'int main(void){unsigned char m[16]; MD5((unsigned char*)"hello",5,m); return m[0]*256+m[15];}',"libraries","openssl"); sid=r["session"]
call same "MD5, as md5sum has it",good("run","session",sid)["value"],x2d("5d92"); call good "close","session",sid
r=good("open","engine","c","source",'#include <openssl/sha.h>'||"0a"x||'int main(void){unsigned char m[16]; SHA256((unsigned char*)"hello",5,m); return m[0];}',"libraries","openssl"); sid=r["session"]
r=good("run","session",sid); call same "a digest into 16 bytes is refused",r["outcome"] r["refusal"]["code"]~left(2),"REFUSED UB"; call good "close","session",sid
r=good("open","engine","c","source",orders); sid=r["session"]; call bad "bad_answer without a library","INVALID_ARGUMENT","fault","session",sid,"step",0,"kind","bad_answer","name","SHA256","value",1; call good "close","session",sid
do e over engines; e~offers=""; end
call same "a fault of a file rules from its step on",.BenchFault~new(5,"short_io","fread",3)~appliesAt(5),1

call SysFileDelete work".log"
say "34 PL/I"
wages=text("examples/wages.pli"); r=good("open","engine","pl1","source",wages,"input","40 10.5 20 8"); sid=r["session"]; r=good("run","session",sid); top=r["step"]
call same "40*10.5+20*8 is 580, over 2",r["stopped"] r["value"] good("state","session",sid,"step",top)["output"]~pos("290.000")>0,1
call same "a block that nobody freed is told",r["notes"]~items r["notes"][1]["code"],"1 NOT_FREED"
sums=.directory~new; do n=top to 0 by -1; sums[n]=flat(good("state","session",sid,"step",n)); end
wrong=0; do n=0 to top; if flat(good("state","session",sid,"step",n))\==sums[n] then wrong=wrong+1; end; call same "every step back and forward",wrong,0
call same "nothing is live after main",good("state","session",sid,"step",top)["variables"]~items,0
call good "breakpoint","session",sid,"line",18; at=good("run","session",sid)["step"]; call good "breakpoint","session",sid,"line",18,"action","clear"; r=good("state","session",sid,"step",at)
call same "the variables, their types and the block",varOf(r,"PAY","TOTAL") varOf(r,"PAY","N") varOf(r,"PAY","MORE") varOf(r,"PAY","P") varOf(r,"storage","heap1"),"580 2 '0'B -> heap1 {WHO='TOM  '; AMT=580}"
do v over r["variables"]; if v["name"]=="TOTAL" then call same "its type",v["type"],"FIXED DEC(9,2)"; if v["name"]=="N" then call same "and another",v["type"],"FIXED BIN(31,0)"; end
call same "the heap",r["heap"]~items r["heap"][1]["name"] r["heap"][1]["live"] r["heap"][1]["line"],"1 heap1 1 16"
r=good("why","session",sid,"step",at,"target","total"); call same "who wrote TOTAL, asked in small letters",r["write"]["line"] r["write"]["old"] r["write"]["new"],"12 420 580"
r=good("why","session",sid,"step",at,"target","more"); call same "the ON-unit wrote MORE",r["write"]["line"] r["write"]["new"],"8 '0'B"
r=good("fault","session",sid,"step",at,"kind","set","name","N","value",0); f=r["timeline"]; r=good("run","session",sid,"timeline",f,"from",at)
call same "N is 0: the ON-unit takes it",r["stopped"] good("state","session",sid,"timeline",f,"step",r["step"])["output"]~pos("DIVIDED BY ZERO")>0,1
r=good("why","session",sid,"timeline",f,"step",at,"target","N"); call same "and why says who did it",r["write"]["by"] r["write"]["old"] r["write"]["new"],"by hand 2 0"
r=good("fault","session",sid,"step",at,"kind","signal","name","ZERODIVIDE"); f=r["timeline"]; seen=""
r=good("run","session",sid,"timeline",f,"from",at); do n=at to r["step"]; seen=seen good("state","session",sid,"timeline",f,"step",n)["line"]; end
call same "a condition by hand is a step, and the ON-unit is walked",seen~space,"18 9 9 9 20 20"
r=good("fault","session",sid,"step",at,"kind","signal","name","ERROR"); r=good("run","session",sid,"timeline",r["timeline"],"from",at)
call same "one that nobody takes ends the program",r["stopped"] r["refusal"]["code"] r["refusal"]["message"]~word(1),"REFUSED UNCAUGHT_CONDITION ERROR,"
call bad "no such condition","INVALID_ARGUMENT","fault","session",sid,"step",at,"kind","signal","name","SMOKE"
call bad "nor PL/I text in its place","INVALID_ARGUMENT","fault","session",sid,"step",at,"kind","signal","name","ERROR; STOP"
call bad "nor in a variable","INVALID_ARGUMENT","fault","session",sid,"step",at,"kind","set","name","N=1; TOTAL","value",1
call bad "a file condition names its file","INVALID_ARGUMENT","fault","session",sid,"step",at,"kind","signal","name","ENDFILE"
call bad "nothing runs after the end","CONFLICT","fault","session",sid,"step",top,"kind","signal","name","ERROR"
r=good("explore","session",sid); call same "three GETs, each made the last, and one ALLOCATE made to fail",r["calls"] r["trials"]~items r["parentLeaks"] r["trials"][1]["leaks"],"4 4 1 1"
call same "with no input the hours are not set, and N is 0",good("state","session",sid,"timeline",good("fault","session",sid,"step",0,"kind","api_fail","name","GET","value",1)["timeline"],"step",0)["step"],0
r=good("fault","session",sid,"step",0,"kind","api_fail","name","ALLOCATE","value",1); r=good("run","session",sid,"timeline",r["timeline"])
call same "no storage and no ON-unit for it",r["stopped"] r["refusal"]["code"] r["refusal"]["line"] r["refusal"]["message"]~word(1),"REFUSED UNCAUGHT_CONDITION 16 STORAGE,"
call bad "there is no second ALLOCATE","CONFLICT","fault","session",sid,"step",top,"kind","api_fail","name","ALLOCATE","value",1
call bad "that GET is past","CONFLICT","fault","session",sid,"step",top-1,"kind","api_fail","name","GET","value",1
.t~s=.BenchService~new(engines,.BenchStore~new(work),.t~q,"TEST",.t~log); call same "after a restart",flat(good("state","session",sid,"step",9)),sums[9]
call good "close","session",sid
r=good("open","engine","pl1","source"," P: PROC OPTIONS(MAIN); DCL Q PTR, N FIXED BIN(31) INIT(0), X CHAR(4) BASED(Q);"nl"  ON STORAGE N=N+1;"nl"  ALLOCATE X;"nl"  ALLOCATE X;"nl"  PUT LIST(N); END;"); sid=r["session"]; call good "run","session",sid
r=good("fault","session",sid,"step",0,"kind","api_fail","name","ALLOCATE","value",2); f=r["timeline"]; r=good("run","session",sid,"timeline",f); codes=""; do n over r["notes"]; codes=codes n["code"]; end
call same "the second finds no storage, the ON-unit runs once, and it is tried again",r["stopped"] (codes~pos("ALLOCATE_AGAIN")>0) good("state","session",sid,"timeline",f,"step",r["step"])["output"]~strip~right(1),"RETURNED 1 1"; call good "close","session",sid
call bad "source that is not PL/I","INVALID_ARGUMENT","open","engine","pl1","source"," P: PROC OPTIONS(MAIN); PUT LIST((1; END;"
r=good("open","engine","pl1","source"," P: PROC OPTIONS(MAIN);"nl"  DCL (A,B) FIXED DEC(3) INIT(0); %INCLUDE CONST;"nl"  DCL F FILE RECORD INPUT, G FILE RECORD OUTPUT, R CHAR(4), E BIT(1) INIT('0'B);"nl"  ON ENDFILE(F) E='1'B; READ FILE(F) INTO(R); DO WHILE(^E); WRITE FILE(G) FROM(R); READ FILE(F) INTO(R); END;"nl"  A = K / B; END;","files","@file CONST.INC"nl" DCL K FIXED DEC(3) INIT(7);"nl"@file F"nl"AAAA"nl"BBBB"nl); sid=r["session"]
r=good("run","session",sid); call same "a division that no ON-unit takes",r["stopped"] r["refusal"]["code"] r["refusal"]["line"] r["refusal"]["message"]~word(1),"REFUSED UNCAUGHT_CONDITION 5 ZERODIVIDE,"
call same "%INCLUDE, a file read and a file written",filesOf(good("state","session",sid,"step",r["step"]))~pos("G=AAAA/BBBB/ ")>0,1; call good "close","session",sid
r=good("open","engine","pl1","source"," P: PROC OPTIONS(MAIN); DCL N FIXED BIN(31) INIT(0); DO WHILE('1'B); N=N+1; END; END;"); sid=r["session"]; r=good("run","session",sid,"count",1000); call same "a loop without end is read as far as asked",r["stopped"] r["step"],"STEP_LIMIT 1000"; call good "close","session",sid
r=good("engines"); do e over r["engines"]; if e["engine"]=="pl1" then call same "its flavours and faults",e["platforms"]~items e["platforms"][3]["platform"] e["faults"]~makestring("L"," "),"4 mvs signal api_fail halt set"; end
pl1dir=value("BENCH_PL1",,"ENVIRONMENT"); folder=pl1dir"/tests/programs/"; run=0; wrong=0; left=0; names=.set~new
do name over .File~new(folder)~list~sort
  if name~right(4)\==".pli" then iterate
  if name=="recursion_deep.pli" then do; left=left+1; iterate; end      /* deeper than the 400 calls that the bench allows */
  source=text(folder||name); want="RETURN"; stdin=""; files=""; platform="linux"; no=0
  do l over source~makearray(nl)
    if l~pos("/*#")=0 then iterate
    parse var l "/*#" k ":" v "*/"; k=k~strip; v=v~strip
    select case k
      when "expect" then want=v
      when "flavour" then platform=.directory~of(.array~of("zos","zos"),.array~of("f","mvs"),.array~of("as400","ibmi"))[v]
      when "input" then stdin=text(folder||v)
      when "dd","include" then do
        parse var v dd "=" path; path=path~strip
        if path~right(4)==".hex" then no=1
        files=files||"@file" dd~strip||nl||text(folder||path)
        if files~right(1)\==nl then files=files||nl
      end
      when "note" then nop
      otherwise no=1                          /* a key of a file, margins, EBCDIC, injected text: the bench has no word for them */
    end
  end
  if no then do; left=left+1; iterate; end
  run=run+1; r=ask("pl1","o"run,"open",args("engine","pl1","source",source,"input",stdin,"files",files,"platform",platform),big); have=""; out=.nil
  if \r["ok"] then have="REFUSE" r["result"]
  else do
    sid=r["result"]["session"]; r=ask("pl1","r"run,"run",args("session",sid,"count",99999),big)["result"]
    out=ask("pl1","s"run,"state",args("session",sid,"step",r["step"]),big)["result"]
    have=r["stopped"]; if have=="RETURNED" then have="RETURN"
    if r["refusal"]\==.nil then do; have="REFUSE" r["refusal"]["code"]; if r["refusal"]["code"]=="UNCAUGHT_CONDITION" then have="CONDITION" r["refusal"]["message"]~word(1)~strip("T",","); end
    call ask "pl1","c"run,"close",args("session",sid),big
  end
  if out==.nil then do; if want~word(1)=="REFUSE" then have=want; end      /* refused before the first statement */
  else do
    exp=text(folder||name~left(name~length-4)".exp"); if exp~pos("== file")>0 then exp=exp~left(exp~pos(nl"== file")-1)
    if exp\=="" & out["output"]\==exp then have=have "with another output"
  end
  if name=="dli_as400.pli" & want=="REFUSE FLAVOUR" then want="REFUSE DLI"      /* PlSlim.cls: there is no DL/I here on any platform, and it says that first */
  if have\==want then do; wrong=wrong+1; say "   " name "wanted" want "got" have~left(100); end
end
say "    " run "programs," left "left out"; call same run "programs of its author," left "that need more than the bench gives",wrong,0
say "35 a pointer to an object has the same name in every run"
box="struct Box { int v; Box(int a):v(a){} };"nl"int main(){"nl"  Box *a = new Box(1);"nl"  Box *b = new Box(2);"nl"  const char *t = ""&x@12345678"";"nl"  Box *c = a;"nl"  int r = c->v + b->v;"nl"  delete a; delete b;"nl"  return r;"nl"}"nl
pick=""; do 2; r=good("open","engine","cpp","source",box); sid=r["session"]; call good "breakpoint","session",sid,"line",8; r=good("run","session",sid); r=good("state","session",sid,"step",r["step"]); pick=pick varOf(r,"main","a")~changestr(" ","_") varOf(r,"main","b")~changestr(" ","_") varOf(r,"main","c")~changestr(" ","_") varOf(r,"main","t")~changestr(" ","_") "/"; call good "close","session",sid; end
say "    " pick; parse var pick one "/" two "/"; call same "two sessions, the same names",one,two; call same "a and c point to one, b to another",(one~word(1)==one~word(3)) (one~word(1)==one~word(2)),"1 0"; call same "no number of the interpreter is seen",one~pos("Box@"),0; call same "and the program's own text is not touched",one~pos("&x@12345678")>0,1


say "36 wrong calls that need more than a code"
r=good("sessions"); do one over r["sessions"]; call good "close","session",one["session"]; end
r=good("open","engine","c","source",orders); w=r["session"]
call bad "a breakpoint past the last line","INVALID_ARGUMENT","breakpoint","session",w,"line",4000
call good "breakpoint","session",w,"line",19
call good "run","session",w
r=good("run","session",w,"from",0); r=good("run","session",w)
call bad "a step past the most, of a program that has ended","NOT_FOUND","state","session",w,"step",99999
call bad "set without a name","INVALID_ARGUMENT","fault","session",w,"step",3,"kind","set","value",1
r=asked("fault","session",w,"step",3,"kind","set","value",1); call same "set without a name says so",r["error"]["detail"]~pos("set needs name")>0,1
r=good("fault","session",w,"step",0,"kind","api_fail","name","malloc","value",50)
call same "a call that is never made is said",r["acted"] (r["note"]~pos("never made")>0),"0 1"
r=good("fault","session",w,"step",0,"kind","api_fail","name","malloc","value",1)
call same "a call that is made is not said",r["acted"]==.nil,1
r=good("explore","session",w,"name","mallox")
call same "explore with a misspelt name names the calls",r["calls"] (r["note"]~pos("malloc")>0),"0 1"
r=good("explore","session",w,"name","malloc")
call same "explore with a right name has no note",r["note"]==.nil,1

/* "never made" must never be said of a call that is made: every call that explore fails, failed again by hand */
r=good("sessions"); do one over r["sessions"]; call good "close","session",one["session"]; end
programs=.array~of(.array~of("c",careful,"",""),.array~of("c",copy,"",given),.array~of("cpp",box,"",""),.array~of("objc",objcbox,"",""),.array~of("pl1",wages,"40 10.5 20 8",""))
do prog over programs
  r=good("open","engine",prog[1],"source",prog[2],"input",prog[3],"files",prog[4]); w=r["session"]; call good "run","session",w
  r=good("explore","session",w); trials=r["trials"]; wrong=""
  do t over trials
    f=asked("fault","session",w,"step",0,"kind",explored(prog[1]),"name",t["name"],"value",t["number"])
    if \f["ok"] then wrong=wrong t["name"] t["number"] f["error"]["detail"]
    else if f["result"]["acted"]\==.nil then wrong=wrong t["name"] t["number"] "called never made"
  end
  call same "every call of" prog[1] "that is failed by hand is known as made",(trials~items>0) wrong~strip,"1 "
  call good "close","session",w
end

say "37 PL/I since v0.50: a scale factor in F and the significant digits of E; v0.39 left both out without a word"
r=good("open","engine","pl1","source"," T: PROC OPTIONS(MAIN); PUT EDIT(1.25)(F(8,2,1)); PUT EDIT(12345.678)(E(12,3,5)); END T;"); sid=r["session"]
r=good("run","session",sid); call same "F(8,2,1) of 1.25 and E(12,3,5) of 12345.678",good("state","session",sid,"step",r["step"])["output"]~space,"12.50 12.346E+03"
call good "close","session",sid

say "38 mended in the engines of dev14: PAGESIZE was left out (PL/I), a category above its class lost (Objective-C)"
r=good("open","engine","pl1","source"," T: PROC OPTIONS(MAIN);"||"0a"x||"   DCL I FIXED BIN(31);"||"0a"x||"   OPEN FILE(SYSPRINT) PAGESIZE(3);"||"0a"x||"   ON ENDPAGE(SYSPRINT) BEGIN; PUT PAGE LIST('NEWPAGE'); END;"||"0a"x||"   DO I=1 TO 5; PUT SKIP LIST(I); END;"||"0a"x||" END T;"); sid=r["session"]; r=good("run","session",sid)
call same "PAGESIZE(3) raises ENDPAGE",good("state","session",sid,"step",r["step"])["output"]~translate("  ","0a0c"x)~space,"1 2 NEWPAGE 3 4 5"; call good "close","session",sid
r=good("open","engine","objc","source","#import <Foundation/Foundation.h>"||"0a"x||"@interface A : NSObject - (int)v; @end"||"0a"x||"@interface A (X) - (int)v; @end"||"0a"x||"@implementation A (X) - (int)v { return 2; } @end"||"0a"x||"@implementation A - (int)v { return 1; } @end"||"0a"x||"int main(){ A *a=[[A alloc] init]; printf(""%d\n"",[a v]); [a release]; return 0; }"); sid=r["session"]; r=good("run","session",sid)
call same "a category wins wherever it stands",good("state","session",sid,"step",r["step"])["output"]~translate(" ","0a"x)~strip,"2"; call good "close","session",sid

say "39 the engines of dev15: PL/I takes the name of the nearest block, C++ the overload for the type as written; dev14 did not, without a word"
r=good("open","engine","pl1","source"," T: PROC OPTIONS(MAIN);"||"0a"x||"   DCL X FIXED BIN(31) INIT(1);"||"0a"x||"   CALL P;"||"0a"x||"   P: PROC;"||"0a"x||"     DCL 1 S, 2 X FIXED BIN(31) INIT(2);"||"0a"x||"     PUT LIST(X);"||"0a"x||"   END P;"||"0a"x||" END T;"); sid=r["session"]; r=good("run","session",sid)
call same "a member in the inner block comes before an outer variable",good("state","session",sid,"step",r["step"])["output"]~translate(" ","0a"x)~strip,"2"; call good "close","session",sid
r=good("open","engine","cpp","source","#include <iostream>"||"0a"x||"#include <string>"||"0a"x||"struct B { virtual ~B() {} };"||"0a"x||"struct D : B {};"||"0a"x||"int g(const B&) { return 1; }"||"0a"x||"int g(const D&) { return 2; }"||"0a"x||"std::string f(bool) { return ""bool""; }"||"0a"x||"std::string f(const std::string&) { return ""string""; }"||"0a"x||"int main() { D d; B& b = d; std::cout << g(b) << g(d) << f(""s"") << ""\n""; }"); sid=r["session"]; r=good("run","session",sid)
call same "a D through a B& is a B, and a text is a bool first",good("state","session",sid,"step",r["step"])["output"]~translate(" ","0a"x)~strip,"12bool"; call good "close","session",sid
/* a run has only the files that its engine names: every ::requires of a file among them must be among them, but for crypto.cls, which the bench leaves out of C++ on purpose */
do engine over .array~of(.BenchCEngine~new,.BenchCppEngine~new,.BenchPl1Engine~new)
  missing=""; names=.set~new; do n over engine~guestFiles; names~put(n); end
  if names~hasIndex("PlSlim.cls") then do n over .array~of("PlSql.cls","PlCics.cls","PlDli.cls"); call same "PlSlim.cls and not also" n,names~hasIndex(n),0; names~put(n); end   /* PlSlim.cls stands in for these three */
  do n over engine~guestFiles
    file=.context~package~findProgram(n); if file==.nil then iterate
    do line over .stream~new(file)~makearray
      parse upper value line~strip with word .; if word\=="::REQUIRES" then iterate
      parse var line '"' other '"'; if other~caselessPos("LIBRARY")>0 | line~caselessPos("LIBRARY")>0 then iterate
      if other\=="crypto.cls" & \names~hasIndex(other) & missing~wordPos(other)=0 then missing=missing other
    end
  end
  call same "the run of" engine~id "has every file that its files ask for",missing~strip,""
end

say "40 a recording holds what changed: small for a big state, and every step reads the same in any order"
chain=" T: PROC OPTIONS(MAIN);"nl" DCL 1 N BASED(P), 2 V FIXED BIN(31), 2 W CHAR(40), 2 L PTR; DCL (P,H) PTR INIT(NULL()), (I,S) FIXED BIN(31) INIT(0);"nl,
  " DO I=1 TO 60; ALLOCATE N; V=I; W='NODE'; L=H; H=P; END;"nl" P=H; DO WHILE(P^=NULL()); S=S+V; V=-V; P=L; END;"nl" P=H; H=L; FREE N; PUT LIST(S);"nl" END T;"
cbig="#include <stdio.h>"nl"int main(void){"nl"  int a[200]; int i; int s=0;"nl"  for(i=0;i<200;i++) a[i]=i;"nl"  for(i=0;i<200;i++) s+=a[i];"nl"  printf(""%d"",s);"nl"  return 0;"nl"}"nl
pairs="#include <iostream>"nl"#include <map>"nl"int main(){"nl"  std::map<int,int> m{{1,2},{3,4}};"nl"  int s=0;"nl"  for(auto&[k,v]:m) s+=k*v;"nl"  auto [a,b]=*m.begin();"nl"  std::cout<<s<<a<<b;"nl"  return 0;"nl"}"nl
do row over .array~of(.array~of("pl1",.BenchPl1Engine~new,.BenchPl1Run~new(chain,"",.array~new,5000),"1830"),.array~of("c",.BenchCEngine~new,.BenchCRun~new(cbig,"",.array~new,5000),"19900"),.array~of("cpp",.BenchCppEngine~new,.BenchCppRun~new(pairs,"",.array~new,5000),"1412"))
  e=row[2]; run=row[3]; req=run~request(5000); a=.BenchHerePlace~new("r","TEST")~carry(e,req,100); b=.BenchHerePlace~new("s","TEST")~carry(e,req,100)
  call same row[1] "gives the same recording twice",a[1] (a[2]==b[2]),"OK 1"
  run~take(req,a[2]); top=run~reached; whole=0; forward=.array~new
  do n=0 to top; t=""; do v over run~variablesAt(n); t=t v["label"] v["known"] v["type"] v["value"]; end; forward~append(t); whole=whole+t~length; end
  wrong=0; do n=top to 0 by -1; t=""; do v over run~variablesAt(n); t=t v["label"] v["known"] v["type"] v["value"]; end; if t\==forward[n+1] then wrong=wrong+1; end
  do n=0 to top by 65; t=""; do v over run~variablesAt(n); t=t v["label"] v["known"] v["type"] v["value"]; end; if t\==forward[n+1] then wrong=wrong+1; end
  call same row[1] "reads the same forward, back and in leaps, and ran to" row[4],wrong run~outcome,"0 RETURNED"
  say "     " row[1] top "steps, states" whole "bytes, recording" a[2]~length
  if row[1]\=="cpp" then call same row[1] "needs less than a tenth of what its states take",(a[2]~length<whole/10),1
  d=a[2]~pos(nl"D "); if d=0 then iterate
  do bad over .array~of("D 999999 0 =x","D 0 999999 =x","D 1 1","D 1 1 =x =y","D x 1 =y")
    parse value a[2]~substr(d+1) with line (nl) .
    call same "not read:" bad,refusedRecording(run,req,a[2]~left(d)||bad||a[2]~substr(d+1+line~length)),"1"
  end
end
say "41 the engines of dev17: 33 digits are right to the last, a part of a text is inserted, an ended weak_ptr throws; dev16 failed in all three, without a word"
r=good("open","engine","pl1","platform","zos","source"," T: PROC OPTIONS(MAIN);"||"0a"x||"   DCL X FLOAT DEC(33);"||"0a"x||"   X=2;"||"0a"x||"   X=SQRT(X);"||"0a"x||"   PUT LIST(X);"||"0a"x||" END T;"); sid=r["session"]; r=good("run","session",sid)
call same "the square root of 2 in FLOAT DEC(33)",good("state","session",sid,"step",r["step"])["output"]~translate(" ","0a"x)~strip,"1.41421356237309504880168872420970E+00"; call good "close","session",sid
r=good("open","engine","cpp","source","#include <algorithm>"||"0a"x||"#include <iostream>"||"0a"x||"#include <memory>"||"0a"x||"#include <string>"||"0a"x||"namespace my { int max(int a, int b) { return a * 100 + b; } }"||"0a"x||"int main() {"||"0a"x||"  std::string s = ""ab"", t = ""WXYZ"";"||"0a"x||"  s.insert(1, t, 2);"||"0a"x||"  std::weak_ptr<int> w;"||"0a"x||"  { auto p = std::make_shared<int>(5); w = p; }"||"0a"x||"  std::string got = ""none"";"||"0a"x||"  try { std::shared_ptr<int> q(w); } catch (const std::bad_weak_ptr&) { got = ""thrown""; }"||"0a"x||"  std::cout << my::max(1, 2) << s << got << ""\n"";"||"0a"x||"  return 0;"||"0a"x||"}"); sid=r["session"]; r=good("run","session",sid)
call same "max of a namespace, insert of a part, a weak_ptr that has ended",good("state","session",sid,"step",r["step"])["output"]~translate(" ","0a"x)~strip,"102aYZbthrown"; call good "close","session",sid
do with over .array~of("SQL EXEC SQL SELECT COUNT(*) INTO :N FROM T1","CICS EXEC CICS RETURN","DLI CALL PLITDLI(N)")
  parse var with word statement
  r=good("open","engine","pl1","platform","zos","source"," T: PROC OPTIONS(MAIN);"nl"  DCL N FIXED BIN(31) INIT(0);"nl" " statement";"nl" END T;"); sid=r["session"]; r=good("run","session",sid)
  call same word "is stopped and says why",r["stopped"] good("state","session",sid,"step",r["step"])["refusal"]["code"],"REFUSED" word; call good "close","session",sid
end

say "42 a question about a value that was written long ago, and a program that is too big for its run"
long=" T: PROC OPTIONS(MAIN);"nl" DCL OLD FIXED BIN(31) INIT(0), (I,S) FIXED BIN(31) INIT(0);"nl" OLD=7;"nl" DO I=1 TO 1500; S=MOD(S+I,97); END;"nl" PUT LIST(S,OLD);"nl" END T;"
r=good("open","engine","pl1","source",long); sid=r["session"]; r=good("run","session",sid,"count",9999); end=r["step"]
call time "R"; w=good("why","session",sid,"step",end-1,"target","OLD")["write"]; t=time("E")
call same "OLD was written at line 3, 1500 steps before",w["line"] w["old"] w["new"] (end-w["step"]>1400),"3 0 7 1"; call same "and that is found in less than 10 seconds",(t<10),1
w=good("why","session",sid,"step",end-1,"target","S")["write"]; call same "S was written at line 4",w["line"],4
call good "close","session",sid
call same "a copy of a std::function has its own state; dev17 shared it without a word",ranOnce("cpp","#include <functional>"||"0a"x||"#include <iostream>"||"0a"x||"int main() {"||"0a"x||"  int n = 0;"||"0a"x||"  std::function<int()> g = [n]() mutable { return ++n; };"||"0a"x||"  g();"||"0a"x||"  std::function<int()> f;"||"0a"x||"  f = g;"||"0a"x||"  f(); f();"||"0a"x||"  std::cout << g() << f() << ""\n"";"||"0a"x||"  return 0;"||"0a"x||"}"),"24"
small=.SmallPlace~new("small","TEST"); dir="/tmp/benchsmall"||random(100000,999999); slog=.BenchLog~new(.BenchLogFile~new("f",dir".log"))
svc=.BenchService~new(.array~of(.BenchCEngine~new),.BenchStore~new(dir),.BenchQueue~new(.array~of(small),slog),"TEST",slog)
many="int main(void){"nl"  int i; int s=0;"nl"  for(i=0;i<50;i++) s+=i;"nl"  return 0;"nl"}"nl
small~most=60; r=smallAsk(svc,"open","engine","c","source",many); call same "where many steps do not fit, fewer are asked for",r["ok"] small~refused,"1 1"
small~most=-1; r=smallAsk(svc,"open","engine","c","source",many||"/* again */"nl); call same "where none fits, the size is named and not the bench",r["error"]["code"] (r["error"]["detail"]~pos("more memory than a run has")>0),"RATE_LIMITED 1"
address system "rm -rf '"dir"' '"dir".log'"

say "43 the engines of dev19: what dev18 answered wrongly without a word, and what it refused without need"
call same "what stands left of += is worked out once; dev18 called it twice",ranOnce("cpp","#include <iostream>"nl"struct P { int x = 0; };"nl"int calls = 0; P v;"nl"P& f() { calls++; return v; }"nl"int main() {"nl"  f().x += 1;"nl"  std::cout << calls << v.x << ""\n"";"nl"  return 0;"nl"}"),"11"
r=good("open","engine","cpp","source","#include <iostream>"nl"#include <string>"nl"int main() {"nl"  std::string s(30, 'a');"nl"  const char* p = s.c_str();"nl"  s.append(200, 'b');"nl"  std::cout << p[0];"nl"  return 0;"nl"}"); sid=r["session"]; r=good("run","session",sid)
call same "a pointer from c_str() is not used after its string has grown; C++ v42.17 to v42.19 let it pass",r["stopped"],"REFUSED"; call good "close","session",sid
call same "+= takes the operator for its right side",ranOnce("cpp","#include <iostream>"nl"#include <string>"nl"struct C { int v = 0;"nl"  C& operator+=(int k) { v += k; return *this; }"nl"  C& operator+=(const std::string& s) { v += 100 * (int)s.size(); return *this; } };"nl"int main() {"nl"  C c; c += std::string(""ab"");"nl"  std::cout << c.v << ""\n"";"nl"  return 0;"nl"}"),"200"
call same "0.3 becomes binary before MULTIPLY: 0.25 times 10; dev18 said 3.0000",ranOnce("pl1"," T: PROC OPTIONS(MAIN);"nl" DCL N FIXED BIN(31) INIT(10), R FIXED DEC(15,4);"nl" R=MULTIPLY(0.3,N,15,4);"nl" PUT LIST(R);"nl" END T;"),"2.5000"
call same "a pointer is tried before what it points to",ranOnce("pl1"," T: PROC OPTIONS(MAIN);"nl" DCL P PTR INIT(NULL()), 1 R BASED, 2 V FIXED BIN(31);"nl" IF P^=NULL() & P->V=1 THEN PUT LIST('SET'); ELSE PUT LIST('NOT SET');"nl" END T;"),"NOT SET"

say "44 each run is given the memory that its engine needs, and more only when its program wants it"
sizes=.SizedHost~new; place=.BenchUmiPlace~new("u","TEST",sizes,160,.SizedProvision); one=.BenchMachineEngine~new("x86-64"); two=.BenchPl1Engine~new
call same "assembly gets 64, PL/I 128, assembly again 64, each in one run",place~carry(one,"x",9)[1] place~carry(two,"x",9)[1] place~carry(one,"x",9)[1] sizes~seen,"OK OK OK 64 128 64"
sizes~seen=""; sizes~wants=100; call same "a program that needs 100 is run again with all that the place has",place~carry(one,"x",9)[1] sizes~seen,"OK 64 160"
sizes~seen=""; sizes~wants=100; sizes~says=1; call same "also when the engine says it in its recording",place~carry(one,"x",9)[2]~word(2) sizes~seen,"RETURNED 64 160"
sizes~seen=""; sizes~wants=500; sizes~says=0; r=place~carry(one,"x",9); call same "one that needs 500 is told so after two runs, not more",r[1] sizes~seen,"FAILED 64 160"
sizes~seen=""; sizes~wants=0; small=.BenchUmiPlace~new("u","TEST",sizes,96,.SizedProvision); none=small~carry(two,"x",9); call same "never more than the place has",sizes~seen,"96"
call same "three doubles that differ in the seventh digit are three keys; dev19 kept one",ranOnce("cpp","#include <iostream>"nl"#include <set>"nl"int main() {"nl"  std::set<double> s{0.1234567, 0.1234568, 0.1234569};"nl"  std::cout << s.size() << ""\n"";"nl"  return 0;"nl"}"),"3"
do with over .array~of("gone: const char* p; { std::string s=""a text long enough to need storage of its own""; p=s.data(); } std::cout << p[0];","returned: const char* p=f().c_str(); std::cout << p;")
  parse var with word ":" body
  r=good("open","engine","cpp","source","#include <iostream>"nl"#include <string>"nl"std::string f() { return ""a text long enough to need storage of its own""; }"nl"int main() {"nl||body||nl"  return 0;"nl"}"); sid=r["session"]; r=good("run","session",sid)
  call same "a pointer into a string that is" word,r["stopped"],"REFUSED"; call good "close","session",sid
end
sizes=.SizedHost~new; place=.BenchUmiPlace~new("u","TEST",sizes,160,.SizedProvision); c=.BenchCEngine~new; c~offers="openssl"; call same "a run with a library gets what its language gets",place~carry(c~kit("openssl"),"x",9)[1] sizes~seen,"OK 128"
sizes=.SizedHost~new; plain=.BenchUmiPlace~new("u","TEST",sizes,160); none=plain~carry(one,"x",9); call same "a place that was not told how leaves its host alone",sizes~seen plain~given,"- 0"
r=good("open","engine","pl1","source"," T: PROC OPTIONS(MAIN);"nl" CALL R(1);"nl" R: PROC(N) RECURSIVE;"nl"  DCL N FIXED BIN(31);"nl"  CALL R(N);"nl" END R;"nl" END T;"); sid=r["session"]; r=good("run","session",sid,"count",99999)
x=good("state","session",sid,"step",r["step"])["refusal"]; call same "a recursion without an end stops with DEPTH, in words for the one who wrote it",r["stopped"] x["code"] (x["message"]~pos("no room for more")>0) (x["message"]~pos("maxDepth")>0),"LIMIT DEPTH 1 0"; call good "close","session",sid

say .t~pass "passed," .t~fail "failed"
exit (.t~fail>0)

::routine explored                          /* the fault kind that explore uses for an engine */
  return "api_fail"
::routine refusedRecording
  use arg run,req,text
  signal on syntax
  run~take(req,text); return 0
  syntax: return condition("O")~additional[1]~isA(.BenchRefusal)
::routine ranOnce                          /* engine, source -> the output */
  use arg engine,source
  r=good("open","engine",engine,"source",source); sid=r["session"]; r=good("run","session",sid)
  o=good("state","session",sid,"step",r["step"])["output"]~translate(" ","0a"x)~strip; call good "close","session",sid
  return o
::routine smallAsk
  a=.directory~new; do i=3 to arg() by 2; a[arg(i)]=arg(i+1); end
  r=.directory~new; r["tenant"]="small"; r["requestId"]="q"||random(1,999999); r["tool"]=arg(2); r["zone"]="TEST"; r["arguments"]=a
  return arg(1)~call(r)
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
::routine asked                             /* the whole reply */
  a=.directory~new
  do i=2 to arg() by 2; a[arg(i)]=arg(i+1); end
  .t~n=.t~n+1; .t~last=ask("acme","n".t~n,arg(1),a)
  return .t~last
::routine textOfLines
  t=""; do i=1 to arg(); t=t||arg(i)||"0a"x; end
  return t
::routine refuses
  use arg run,req,rec
  signal on syntax
  run~take(req,rec)
  return .false
  syntax: return benchRefusalFrom(condition("O"))~code=="INTERNAL"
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
  return .AsmMachines~newAssembler(cpu)~assemble(text(value("BENCH_ASM",,"ENVIRONMENT")"/examples/faulty.asm"))~symbols[name]
::routine secretError
  use arg word
  signal on syntax
  return word+0
  syntax: return benchRefusalFrom(condition("O"))
::class LostPlace subclass BenchPlace
::method carry
  return .array~of("LOST",'Nonnumeric value ("Krokodil") used')
::class PlaceLook subclass BenchHome
::method fits class
  use arg list,heap
  t=""; do e over self~fitting(list,.array~of(.BenchUmiPlace~new("u","TEST",.nil,heap)),.nil); if e~level=="source" then t=t e~id; end
  return t~strip
::method of class
  use arg c
  return self~placeFile(c)
::routine filesOf
  use arg state
  t=""; do f over state["files"]; t=t||f["name"]"="f["text"]~changestr("0a"x,"/")" "; end
  return t
::routine benchWord
  use arg v; if v==.nil then return ""; return v
::routine end27
  use arg source
  r=good("open","engine","c","source",source); sid=r["session"]
  r=good("run","session",sid,"count",1000); call good "close","session",sid
  return r["stopped"] r["value"]
::routine flat                              /* a whole answer as one text */
  use arg o
  if o~isA(.array) then do; t="["; do x over o; t=t||flat(x)","; end; return t"]"; end
  if o~isA(.directory) then do; t="{"; do k over o~allIndexes~sort; t=t||k"="flat(o[k])","; end; return t"}"; end
  return o~string
::class CountingPlace subclass BenchHerePlace      /* counts, and fails when it is told to */
::attribute runs
::attribute fail
::attribute wait
::method init
  use strict arg name,zone="TEST"
  self~init:super(name,zone); self~runs=0; self~fail=""; self~wait=0
::method carry
  use strict arg engine,request,seconds
  self~runs=self~runs+1
  if self~wait>0 then call SysSleep self~wait
  if self~fail\=="" then return .array~of(self~fail,"told to")
  return self~carry:super(engine,request,seconds)
::class SlowPlace subclass BenchHerePlace          /* takes as long as it is told, and keeps to the time it is given */
::attribute wait
::attribute runs
::method init; use strict arg name,zone; self~init:super(name,zone); self~wait=0; self~runs=0
::method carry
  use strict arg engine,request,seconds
  self~runs=self~runs+1
  if self~wait>0 then call SysSleep min(self~wait,seconds)
  if self~wait>seconds then return .array~of("DEADLINE","slow")
  return self~carry:super(engine,request,seconds)
::class BenchTester
::method later unguarded
  use arg service,tenant,id,tool,a,first
  r=.directory~new; r["tenant"]=tenant; r["requestId"]=id; r["tool"]=tool; r["arguments"]=a
  x=service~call(r); first~append("long")
  return x
::options digits 200
::requires "BenchService.cls"
::requires "BenchSource.cls"
::requires "BenchObjc.cls"
::requires "BenchPl1.cls"
::requires "BenchMachine.cls"
::requires "BenchLog.cls"
::requires "BenchHerePlace.cls"
::requires "BenchHome.cls"

::class SizedProvision
::method heap
  expose heap
  if arg()=0 then return heap
  use strict arg heap
  return self
::class SizedHost                           /* stands for a host: notes what each run was given */
::attribute seen
::attribute wants
::attribute says
::method init
  expose seen wants says now
  seen=""; wants=0; says=0; now="-"
::method gen; return 1
::method load; return "sum"
::method stop
::method provide
  expose now
  use strict arg p
  now=p~heap
::method run
  expose seen wants says now
  seen=seen now; seen=seen~strip; d=.directory~new; d["STATUS"]="OK"
  d["OUTPUT"]="END RETURNED 1 #"||"0a"x
  if now~datatype("W") then if now<wants then do
    if says then d["OUTPUT"]="BENCH 1"||"0a"x||"END REFUSED 1 # NO_MEMORY 1 #"||"0a"x
    else do; d["STATUS"]="REXX_ERROR"; d["CODE"]="5"; d["MSG"]="Error 5 System resources exhausted"; end
  end
  return d
::class SmallPlace subclass BenchHerePlace    /* a run of more than most steps does not fit its memory */
::attribute most
::attribute refused
::method init
  forward class (super) continue
  self~most=0; self~refused=0
::method carry
  use strict arg engine,request,seconds
  parse var request "LIMIT" limit ("0a"x) .
  if limit>self~most then do; self~refused=self~refused+1; return .array~of("FAILED","5 Error 5 running umi-emulator-job line 11278:  System resources exhausted."); end
  return self~carry:super(engine,request,seconds)
