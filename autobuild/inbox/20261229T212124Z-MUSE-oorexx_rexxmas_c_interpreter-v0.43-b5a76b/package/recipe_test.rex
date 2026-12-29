/* Fresh worker tests: only CInterpreter.cls is required. */
src='#include <api.h>'||"0a"x||'#include <stdlib.h>'||"0a"x||'int main(){int x=0; int *p=malloc(sizeof(int)); if(!p){if(fetch(&x)) return -2; return x;} free(p); return 7;}'
r=.CWorkerRecipe~create(src)
r["headers"]~append(.array~of("api.h","int fetch(int *out);"))
r["dummies"]~append(.array~of("fetch",1,.array~of(.array~of(0,.array~of(.array~of(1,42))))))
a=.CWorkerRecipe~run(r)
call check a["status"]=="RETURN" & a["result"]=7,"baseline fresh worker"
coord=a["faultCoordinates"][1]
r["faultPlan"]~append(.array~of(coord[1],coord[2],coord[3],coord[5],coord[6],"NULL",0,.array~new,coord[7]))
b=.CWorkerRecipe~run(r)
call check b["status"]=="RETURN" & b["result"]=42 & b["pendingFaults"]=0,"allocation failure and dummy output across fresh worker"
coord=b["faultCoordinates"][1] /* dummy coordinates precede allocation */
call check coord[1]=="dummy","recovery coordinate exposed"
r["faultPlan"]~append(.array~of(coord[1],coord[2],coord[3],coord[5],coord[6],"error",-1,.array~new,coord[7]))
c=.CWorkerRecipe~run(r)
call check c["result"]=-2 & c["faultHits"]~items=2,"two independent guarded faults"
call check b["recipe"]["faultPlan"]~items=1 & a["recipe"]["faultPlan"]~items=0,"captures do not alias input"
f=.CRecordingEnvelope~freeze(c)
say "RECIPE_FINGERPRINT" right(strip(f),64)
g=.CRecordingEnvelope~load(f)
again=.CWorkerRecipe~run(g["recipe"])
call check .CRecordingEnvelope~freeze(again)==f,"fresh cold replay byte-for-byte identical"
r["faultPlan"][2][4]=999
stale=.CWorkerRecipe~run(r)
call check stale["result"]=42 & stale["pendingFaults"]=1,"stale fault coordinate explicitly not reached"
r2=.CWorkerRecipe~create('#include <stdio.h>'||"0a"x||'int main(){return getchar();}')
r2["input"]="A"; ca=.CWorkerRecipe~run(r2)
r2["input"]="B"; cb=.CWorkerRecipe~run(r2)
call check ca["result"]=65 & cb["result"]=66,"isolated stdin"
r3=.CWorkerRecipe~create("int main(){int x=3; x=x+1; return x;}")
e=.CEngine~new
d=.CDebugSession~new(r3["source"],e)
do bnd=1 to 100
 if d~runTo(bnd)\=="PAUSE" then leave
 if left(e~currentKind,5)\=="stmt:" then iterate
 target=""
 do row over d~variables
   if row[2]=="x" & row[6]=3 then target=row[1]
 end
 if target\=="" then leave
end
call check target\=="","found live variable edit boundary"
id=d~edit(target,9)
r3["editPlan"]=e~editPlan
x=.CWorkerRecipe~run(r3)
call check x["result"]=10 & x["edits"]~items=1 & x["pendingEdits"]=0,"guarded edit survives worker replacement"
r3["stopAt"]=bnd-1; y=.CWorkerRecipe~run(r3)
call check y["status"]=="PAUSE" & y["pendingEdits"]=1,"pause before intervention"
r3["stopAt"]=0; r3["editPlan"][1][8]="wrong"
z=.CWorkerRecipe~run(r3)
call check z["status"]=="REFUSE" & pos("DEBUG_EDIT_STALE",z["result"])>0,"stale edit refused"
bad=r2~copy; bad["engine"]="0.9"
call check rejects(bad),"different executable version refused"
bad=r2~copy; bad["bogus"]=1
call check rejects(bad),"unknown field refused"
bad=r2~copy; bad["stepLimit"]=4000001
call check rejects(bad),"step budget cannot be raised"
bad=r2~copy; bad["headers"]=.array~new; bad["headers"][3]=.array~of("a.h","")
call check rejects(bad),"sparse rows refused"
bad=r2~copy; bad["dummies"]=.array~of(.array~of("fake",0,.array~of(.array~of("FAIL",.array~of(.array~of(1,1))))))
call check rejects(bad),"invalid dummy write refused"
r2["journalLimit"]=1; t=.CWorkerRecipe~run(r2)
call check t["status"]=="REFUSE" & pos("LIMIT_JOURNAL",t["result"])>0,"journal limit observable"
p=.CWorkerRecipe~run(.CWorkerRecipe~create("int main( {"))
call check p["status"]=="REFUSE" & p["recording"]["count"]=0,"early parse refusal captured"
old=a["recording"]~copy; old["engine"]="0.9"
call check .CRecordedJournal~fromPlain(old)~count=a["recording"]["count"],"v0.9 evidence is readable"
say "Recipe checks complete"
exit 0
::routine check
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::routine rejects
 use strict arg r
 signal on syntax name refused
 c=.CWorkerRecipe~run(r)
 return 0
 refused:
 return 1
::requires "CInterpreter.cls"
