io='#include <stdio.h>'||"0a"x
s=io||'int main(){FILE *f=fopen("new","w+"); char a[2]; a[0]=getchar(); a[1]=66; fwrite(a,1,2,f); fseek(f,4,SEEK_SET); fwrite("Z",1,1,f); fseek(f,1,SEEK_SET); fwrite("Q",1,1,f); fclose(f); f=fopen("seed","w"); fclose(f); return 0;}'
r=.CWorkerRecipe~create(s);r["files"]=.array~of(.array~of("seed","old"));r["input"]="A"
c=.CWorkerRecipe~run(r)
call ck c["status"]=="RETURN" & c["result"]=0,"file history fixture completed"
j=.CFileRecordedView~fromCapture(c)
last=c["audit"]~items
full=j~atAudit(last)
call ck full["entries"][2][2]=="AQ"||"0000"x||"Z" & full["entries"][1][2]=="","final bytes and truncation reconstructed"
call ck full["handles"][1][6]=0 & full["handles"][2][6]=0,"closed handles reconstructed"
zero=j~atAudit(0)
call ck zero["entries"]~items=1 & zero["entries"][1][2]=="old" & zero["handles"]~items=0,"rewind deletes newly created file and restores seed"
call ck j~atAudit(last)["entries"][2][2]==full["entries"][2][2],"forward again yields identical bytes"
writes=.array~new
do ev over c["audit"]
 if ev[3]=="FILE_WRITE" & ev[4]=="vfile:"||c2x("new") then writes~append(ev[1])
end
call ck writes~items=4,"four exact file mutations"
x=j~atAudit(writes[2]);call ck x["entries"][2][2]=="AB","inspect before seek/write"
x=j~atAudit(writes[3]);call ck x["entries"][2][2]=="AB"||"0000"x||"Z","inspect zero-filled extension"
x=j~atAudit(writes[2]);call ck x["entries"][2][2]=="AB","reverse removes extension"
w=j~whyByte("new",0,last)
call ck w["writer"]=writes[2] & pos("stdin",w["origin"])>0 & w["byte"]=="A","origin and original byte writer survive later overwrites"
w=j~whyByte("new",1,last);call ck w["writer"]=writes[4] & w["byte"]=="Q" & pos("stdin",w["origin"])=0,"overwrite changes writer and origin"
w=j~whyByte("new",3,last);call ck w["writer"]=writes[3] & w["byte"]=="00"x,"zero-fill provenance"
w=j~whyByte("seed",0,0);call ck w["writer"]=0 & w["byte"]=="o","seed provenance"
do k over .array~of(1,12,25,40,60,80)
 if k>c["recording"]["count"] then iterate
 rr=r~copy;rr["stopAt"]=k
 actual=.CWorkerRecipe~run(rr)
 view=j~atStep(k)
 call same view,actual["files"]
end
call ck 1,"step-index history agrees with isolated source replay"
f=.CRecordingEnvelope~freeze(c);say "FILE_HISTORY_FINGERPRINT" right(strip(f),64)
reopened=.CFileRecordedView~fromCapture(.CRecordingEnvelope~load(f))
call ck reopened~atAudit(last)["entries"][2][2]==full["entries"][2][2],"cold file reader works without executing source"
r=.CWorkerRecipe~create(io||'int send(int x);int main(){FILE *f=fopen("x","w+");char a[1];a[0]=getchar();fwrite(a,1,1,f);rewind(f);fread(a,1,1,f);return send(a[0]);}')
r["input"]="K";r["dummies"]=.array~of(.array~of("send",1,.array~of(.array~of(0,.array~new))))
r["sinks"]=.array~of(.array~of("send",1,"external"))
z=.CWorkerRecipe~run(r)
call ck z["status"]=="REFUSE" & pos("stdin",z["result"])>0 & pos("file:78",z["result"])>0,"source taint remains through file roundtrip"
e=.CEngine~new; e~setFiles(.array~of(.array~of("a","A"),.array~of("b","B")))
d=.CDebugSession~new(io||'int main(){FILE*f=fopen("a","r");if(!f){f=fopen("b","r");if(!f)return 99;}char b[1]; if(fread(b,1,1,f)!=1)return 88;return b[0];}',e)
tree=d~exploreFaults(.array~new,12,2,0,250000,1)
call ck tree["baseline"]["result"]=65,"I/O exploration baseline"
found=0;second=0
do node over tree["scenarios"]
  if node["capture"]["result"]=66 & node["allReached"] then found=1
  if node["capture"]["result"]=99 & node["allReached"] & node["depth"]=2 then second=1
end
call ck found & second,"automatic I/O exploration discovers dependent fallback failure"
call ck d~result=65 & d~engine~faultPlan~items=0,"I/O exploration restores original run"
say "File history checks complete"
exit 0
::routine same
 use strict arg a,b
 if a["entries"]~items\=b["entries"]~items | a["handles"]~items\=b["handles"]~items then raise syntax 93.900 additional("history count mismatch")
 do k over .array~of("entries","handles")
   do i=1 to a[k]~items
     do n=1 to a[k][i]~items
       if a[k][i][n]\==b[k][i][n] then raise syntax 93.900 additional("history row mismatch" k i n)
     end
   end
 end
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
