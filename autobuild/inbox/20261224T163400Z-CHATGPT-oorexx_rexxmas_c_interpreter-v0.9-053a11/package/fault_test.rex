/* Source-only dynamic fault exploration tests. */
n=0
e=.CEngine~new; e~tracing=1; e~variableTracing=1
e~registerHeader("api.h","int fetch(int *out); int recover(int *out);")
e~registerDummy("fetch",1,.CDummyResult~new(0,.array~of(.array~of(1,10))))
e~registerDummy("recover",1,.CDummyResult~new(0,.array~of(.array~of(1,42))))
src="#include <api.h>"||"0a"x||"int main() {"||"0a"x||" int x=0;"||"0a"x||" if(fetch(&x)!=0) {"||"0a"x||"   if(recover(&x)!=0) return -9;"||"0a"x||" }"||"0a"x||" return x;"||"0a"x||"}"
d=.CDebugSession~new(src,e)
cat=.array~of(.array~of("fetch","error",-5,.array~new),.array~of("recover","error",-7,.array~new),.array~of("fetch","short",0,.array~of(.array~of(1,3))))
r=d~exploreFaults(cat,12,2,0)
call check r["baseline"]["result"]=10,"baseline value"
call check r["baseline"]["apiCalls"]~items=1,"recovery API not in baseline"
call check r["scenarios"]~items=3,"two first-order branches and one reachable second-order"
call check r["limit"]=="","complete bounded search"
node=r["scenarios"][1]; br=node["capture"]
call check node["parent"]=0 & node["depth"]=1 & br["result"]=42,"first error reaches recovery"
call check br["apiCalls"]~items=2 & br["apiCalls"][2][1]=="recover","recovery captured"
call check br["faultHits"]~items=1 & node["allReached"],"exact fault hit"
call check br["faultHits"][1][8]>0 & br["audit"][br["faultHits"][1][8]][3]=="INJECT","fault provenance points to audit"
node=r["scenarios"][2]; br=node["capture"]
call check br["result"]=3,"partial output injected"
found=0
do ev over br["audit"]
 if ev[3]=="WRITE" & pos("dummy:fetch#1",ev[5])>0 then found=1
end
call check found,"dummy output writer in audit"
node=r["scenarios"][3]; br=node["capture"]
call check node["parent"]=1 & node["depth"]=2 & br["result"]=-9,"second order error returns handler status"
call check br["faultHits"]~items=2 & node["allReached"],"both injected failures reached"
call check d~result=10 & e~faultPlan~items=0,"original run restored"
e~setFaultPlan(br["faultPlan"]); d~finish
call check d~result=-9,"stored timeline is replayable"
b=e~faultHits[2][4]
call check d~rewind(b)=="PAUSE" & e~faultHits~items=1,"rewind before second injected failure"
call check d~step=="PAUSE" & e~faultHits~items=2,"step forward commits second injected failure"
call check d~finish=="RETURN" & d~result=-9,"finish same branch"
stale=br["faultPlan"]~copy; stale[2]=stale[2]~copy; stale[2][4]=999
e~setFaultPlan(stale); d~finish
call check d~result=42 & e~faultHits~items=1,"wrong line never silently retargeted"
call check br["faultPlan"][2][4]\=999,"prior capture retained after editing plan copy" /* see detached engine plan check below */
e~setFaultPlan(.array~new); d~finish
r=d~exploreFaults(cat,1,2,0)
call check r["attempted"]=1 & r["limit"]=="scenario-cap","scenario cap explicit"
call check d~result=10,"cap restores baseline"
r=d~exploreFaults(cat,12,2,0,1)
call check r["limit"]=="row-budget-baseline" & r["scenarios"]~items=0,"recording budget explicit"
e=.CEngine~new; e~tracing=1
e~registerHeader("api.h","int recover(int *out);")
e~registerDummy("recover",1,.CDummyResult~new(0,.array~of(.array~of(1,42))))
s="#include <stdlib.h>"||"0a"x||"#include <api.h>"||"0a"x||"int main() { int x=0; int *p=malloc(sizeof(int)); if(!p) { if(recover(&x)!=0) return -9; return x; } free(p); return 1; }"
d=.CDebugSession~new(s,e)
cat=.array~of(.array~of("recover","error",-1,.array~new))
r=d~exploreFaults(cat,8,2,1)
call check r["baseline"]["result"]=1 & r["scenarios"]~items=2,"allocation and dummy combinations"
call check r["scenarios"][1]["capture"]["result"]=42,"allocation fault opens recovery"
call check r["scenarios"][2]["capture"]["result"]=-9,"allocation plus recovery fault"
call check r["scenarios"][2]["capture"]["faultHits"]~items=2,"mixed fault provenance"
call check r["scenarios"][1]["capture"]["allocations"][1][5]=="injected-null","allocation injection explicit"
call check e~faultPlan~items=0 & d~result=1,"mixed search restores baseline"
e=.CEngine~new
e~registerHeader("api.h","int first(void); int second(int *out);")
e~registerDummy("first",0,0)
e~registerDummy("second",1,.CDummyResult~new(0,.array~of(.array~of(1,10))))
d=.CDebugSession~new('#include <api.h>'||"0a"x||'int main() { int x=0; if(first()) second(&x); else second(&x); return x; }',e)
cat=.array~of(.array~of("first","branch",1,.array~new),.array~of("second","change",0,.array~of(.array~of(1,99))))
r=d~exploreFaults(cat,12,2,0)
hit=0; miss=0; distinct=0
do node over r["scenarios"]
  c=node["capture"]
  if node["depth"]=2 then do
    if node["allReached"] & c["result"]=99 then hit=1
    if \node["allReached"] & c["result"]=10 then miss=1
    if c["apiCalls"][2][7]=r["baseline"]["apiCalls"][2][7] & c["apiCalls"][2][10]\=r["baseline"]["apiCalls"][2][10] then distinct=1
  end
end
call check hit & miss & distinct,"same-line alternative call sites never silently retarget"
say "Fault exploration tests complete"
exit 0
::routine check
 use strict arg ok,msg
 if \ok then do
   say "FAIL" msg
   raise syntax 93.900 additional(msg)
 end
 say "PASS" msg
::requires "src/CInterpreter.cls"
