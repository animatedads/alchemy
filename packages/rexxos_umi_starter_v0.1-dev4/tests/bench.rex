/* bench.rex WORK -- the Cornerman Bench, unchanged, with its µMIs started by a starter that is another process.
   Architecture: Tom Dyer.  Bench: Claude (Opus 5.6), lane cornerman-bench.  This check: Claude (Opus 5.6), grid chat, 24 Dec 2026.
   Needs the Bench's src and its engines on REXX_PATH.  Each answer is compared with the same call answered in this process. */
parse arg work zone .
places=umiPlacesFrom(charin(work"/places.conf", 1, chars(work"/places.conf")))
list=.array~new; do i=1 to 2; h=.UmiRemoteHost~new("bench"i, places, "UKEU"); ignore=h~start; h~provide(.UmiProvision~new~heap(64)); list~append(.BenchUmiPlace~new("umi"i, "UKEU", h)); end
log=.BenchLog~new(.BenchLogFile~new("f", work"/bench.log"))
engines=.array~of(.BenchCEngine~new, .BenchCppEngine~new)
there=.BenchService~new(engines, .BenchStore~new(work"/u"), .BenchQueue~new(list, log), "UKEU", log)
here=.BenchService~new(engines, .BenchStore~new(work"/h"), .BenchQueue~new(.array~of(.BenchHerePlace~new("here", "UKEU"), .BenchHerePlace~new("here2", "UKEU")), log), "UKEU", log)
c="#include <stdio.h>"||"0a"x||"#include <stdlib.h>"||"0a"x||"int f(int n){ if(n==0) return 0; return n+f(n-1); }"||"0a"x||"int main(){ int i; int s=0; int *p=malloc(40); for(i=0;i<10;i++){ p[i]=f(i); s=s+p[i]; } printf(""%d\n"",s); free(p); return s; }"
cpp="int f(int n){ if(n==0) return 0; int r=f(n-1); return r+n; }"||"0a"x||"int main(){ int a=f(6); std::cout<<a; return a; }"
bad=0; n=0
do s over .array~of(.array~of("c", c), .array~of("cpp", cpp))
  t=time("E"); r=both("open", "engine", s[1], "source", s[2]); id=r["session"]; q=both("run", "session", id, "count", 20000); top=q["step"]
  do k=0 to top by max(1, top%8); x=both("state", "session", id, "step", k); end
  say "  " s[1] top "steps, value" q["value"]"," format(time("E")-t,,1)"s"
end
if bad=0 then say "PASS the Bench over the starter:" n "answers, each the same as in this process"; else say "FAIL the Bench over the starter:" bad "of" n "answers differ"
places~close; exit bad>0
both:
  use arg tool
  a=.directory~new; do ii=2 to arg() by 2; a[arg(ii)]=arg(ii+1); end
  n+=1; p=.directory~new; p["tenant"]="t"; p["requestId"]="r"n; p["tool"]=tool; p["arguments"]=a
  one=there~call(p); two=here~call(p)
  if flat(one)\==flat(two) | \one["ok"] then do; bad+=1; say "DIFFERENT" tool flat(one)~left(300) "HERE" flat(two)~left(300); end
  if one["ok"] then return one["result"]
  return .directory~new~~put(0, "step")~~put("", "session")
::routine flat
  use arg o
  if o~isA(.array) then do; t="["; do x over o; t=t||flat(x)","; end; return t"]"; end
  if o~isA(.directory) then do; t="{"; do k over o~allIndexes~sort; t=t||k"="flat(o[k])","; end; return t"}"; end
  return o~string
::requires "BenchSource.cls"
::requires "BenchService.cls"
::requires "BenchLog.cls"
::requires "UmiFabric.cls"
