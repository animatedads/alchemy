/* test_umi.rex - the same bench with µMIs as its places.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *   rexx tests/test_umi.rex stand|native WIDTH
 * Not part of run_tests.sh: it needs rexxos_grid_emulator (UmiHost, UmiNativeHost) on REXX_PATH, and for native
 * the GRID_UMI_ variables of that package.  Each answer is compared with the same call answered in this process. */
parse arg kind width heap .; if heap=="" then heap=64
.UmiHost~nativeCrypto
work="/tmp/benchumi"||random(100000,999999); log=.BenchLog~new(.BenchLogFile~new("f",work".log"))
places=.array~new; call time "R"
do i=1 to width
  if kind=="native" then h=.UmiNativeHost~new("b"i,work"h"i,16)
  else h=.UmiHost~new("b"i,work"h"i,16)
  if kind=="native" then h~provide(.UmiProvision~new~heap(heap))   /* what the starter gives */
  h~start; places~append(.BenchUmiPlace~new("umi"i,"TEST",h,heap,.UmiProvision))
end
engines=.array~of(.BenchCEngine~new,.BenchCppEngine~new,.BenchObjcEngine~new,.BenchPl1Engine~new)
do c over .BenchMachineEngine~chips; engines~append(.BenchMachineEngine~new(c)); end
q=.BenchQueue~new(places,log)
.local~u=.BenchService~new(engines,.BenchStore~new(work"u"),q,"TEST",log)
.local~h=.BenchService~new(engines,.BenchStore~new(work"h"),.BenchQueue~new(.array~of(.BenchHerePlace~new,.BenchHerePlace~new)),"TEST")
.local~n=0; .local~bad=0; .local~done=0
say width kind "places ready" format(time("E"),,1)"s"
c=value("BENCH_ASM",,"ENVIRONMENT"); if c=="" then do; say "BENCH_ASM is not set: the folder of the assembly machine"; exit 1; end; c=c"/examples/"

orders=text("examples/orders.c")
box="#include <vector>"||"0a"x"#include <iostream>"||"0a"x"struct Box { int v; Box(int a):v(a){} virtual int twice(){ return 2*v; } };"||"0a"x"int main(){"||"0a"x"  std::vector<Box*> all;"||"0a"x"  for (int i=1;i<4;i++) all.push_back(new Box(i));"||"0a"x"  Box *p = all[1]; int t = p->twice();"||"0a"x"  for (Box *b : all) { t += b->v; delete b; }"||"0a"x"  std::cout << t; return t;"||"0a"x"}"||"0a"x
objc="#import <Foundation/Foundation.h>"||"0a"x||"@interface Box : NSObject"||"0a"x||"@property int n; @property (strong) Box *next;"||"0a"x||"@end"||"0a"x||"@implementation Box"||"0a"x||"@end"||"0a"x||"int main(){ @autoreleasepool { Box *b=[Box new]; Box *c=[Box new]; b.next=c; c.next=b; b.n=7;"||"0a"x||' printf("%d",b.n); return b.n; } }'
pl1=text("examples/wages.pli"); maths=" M: PROC OPTIONS(MAIN); DCL X FLOAT DEC(16) INIT(0.7); PUT LIST(SQRT(X),SIN(X),COS(X),TAN(X),ATAN(X),EXP(X),LOG(X),LOG10(X),ASIN(X),X**2.5); END;"
first=.array~of("c",orders,"cpp",box)
list=.array~of("pl1",pl1,"pl1",maths,"objc",objc,"asm-x86-64",text(c"strings.asm"),"asm-m68000",text(c"strings.x68"),"asm-riscv32",text(c"hello.rv"),"asm-ch32v003",text(c"hello.ch32"),"asm-armv4t",text(c"hello.arm"),"asm-mos6502",text(c"hello.a65"),"asm-z80",text(c"hello.z80"),"asm-mcs51",text(c"hello.a51"))
do k=1 to list~items; first~append(list[k]); end; list=first
need=.directory~new; do e over engines; need[e~id]=e~heap; end; first=.array~new        /* an engine that needs more than a place has is not asked */
do k=1 to list~items by 2; if heap>=need[list[k]] then do; first~append(list[k]); first~append(list[k+1]); end; end; list=first
do i=1 to list~items by 2
  call time "R"; r=both("open","engine",list[i],"source",list[i+1]); t=time("E")
  if \r~isA(.directory) then do; say "FAIL" list[i] "was not opened:" r; .local~bad=.bad+1; iterate; end
  sid=r["session"]; r=both("run","session",sid,"count",20000); top=r["step"]
  do k=0 to top by max(1,top%25); x=both("state","session",sid,"step",k); end
  say "  " list[i]~left(12) format(t,4,1)"s" top "steps" r["stopped"] r["value"]
  if i>1 then r=both("close","session",sid)
end
r=both("fault","session","s1","step",40,"kind","api_fail","name","malloc","value",2); r=both("run","session","s1","timeline","t1"); say "   malloc 2 fails:" r["stopped"] r["refusal"]["code"] "line" r["refusal"]["line"]
r=both("fault","session","s1","step",45,"kind","set","name","code","value",77); if \r~isA(.directory) then say "   set:" r; else r=both("changes","session","s1","timeline",r["timeline"],"first",44,"last",47)
call time "R"; r=both("explore","session","s1"); say "   explore:" r["trials"]~items "runs" format(time("E"),,1)"s, leaks" r["trials"][1]["leaks"] r["trials"][2]["leaks"]
loop="int main(){int i=0; while(1){i=i+1; if(i>1000) i=0;} return i;}"
lim=.directory~new; lim["seconds"]=1; lim["steps"]=1000000
a=.directory~new; a["engine"]="c"; a["source"]=loop
qx=.directory~new; qx["tenant"]="slow"; qx["requestId"]="slow"; qx["tool"]="open"; qx["arguments"]=a; qx["limits"]=lim
r=.u~call(qx); say "   endless, 1 second allowed:" r["ok"]
if r["ok"] then do; b=.directory~new; b["session"]=r["result"]["session"]; b["count"]=1000000; qx=qx~copy; qx["requestId"]="slow2"; qx["tool"]="run"; qx["arguments"]=b; r=.u~call(qx); end
if \r["ok"] then say "     " r["error"]["code"] r["error"]["detail"]
r=both("open","engine","c","source","int main(){return 5;}"); r=both("run","session",r["session"]); say "   and the places work again:" r["value"]
say .done "answers compared," .bad "different"
q~close
exit (.bad>0)
both:
  use arg tool
  a=.directory~new; do ii=2 to arg() by 2; a[arg(ii)]=arg(ii+1); end
  .local~n=.n+1; p=.directory~new; p["tenant"]="t"; p["requestId"]="r"||.n; p["tool"]=tool; p["arguments"]=a
  one=.u~call(p); two=.h~call(p); .local~done=.done+1
  if flat(one)\==flat(two) then do; .local~bad=.bad+1; say "DIFFERENT" tool flat(one)~left(300) "HERE" flat(two)~left(300); end
  if one["ok"] then return one["result"]
  return one["error"]["code"]
::routine text
  use arg name
  s=.stream~new(name); s~open("read"); t=s~charin(1,s~chars); s~close
  return t
::routine flat
  use arg o
  if o~isA(.array) then do; t="["; do x over o; t=t||flat(x)","; end; return t"]"; end
  if o~isA(.directory) then do; t="{"; do k over o~allIndexes~sort; t=t||k"="flat(o[k])","; end; return t"}"; end
  return o~string
::requires "BenchSource.cls"
::requires "BenchObjc.cls"
::requires "BenchPl1.cls"
::requires "UmiProvision.cls"
::requires "BenchMachine.cls"
::requires "BenchService.cls"
::requires "BenchLog.cls"
::requires "BenchHerePlace.cls"
::requires "UmiNativeHost.cls"
::requires "UmiHost.cls"
