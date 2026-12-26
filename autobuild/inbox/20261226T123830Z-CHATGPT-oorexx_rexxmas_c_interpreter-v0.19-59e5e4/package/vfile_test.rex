io='#include <stdio.h>'||"0a"x||'#include <errno.h>'||"0a"x
r=.CWorkerRecipe~create(io||'int main(){FILE *f=fopen("in","rb");char b[4];int n=fread(b,2,2,f);return n==1 && b[2]==99 && feof(f) && ftell(f)==3 && fclose(f)==0;}')
r["files"]=.array~of(.array~of("in","abc"))
c=.CWorkerRecipe~run(r); call ck c["status"]=="RETURN" & c["result"]=1,"partial final element and EOF"
call ck c["files"]["entries"][1][2]=="abc" & c["files"]["handles"][1][6]=0,"file bytes retained, handle closed"
r["source"]=io||'int main(){FILE *f=fopen("out","wb");char b[]="ABC";if(fwrite(b,1,3,f)!=3)return -1;fseek(f,1,SEEK_SET);fwrite("z",1,1,f);return fclose(f);}'
c=.CWorkerRecipe~run(r)
call ck c["status"]=="RETURN" & c["result"]=0 & c["files"]["entries"][2][2]=="AzC","create overwrite and seek"
last=c["files"]["entries"][2][3]; prev=c["audit"][last][9]
call ck prev>0 & pos("bytes=42",c["audit"][last][7])>0 & pos("bytes=7A",c["audit"][last][8])>0,"reversible old/new byte audit and previous writer"
r["source"]=io||'int main(){FILE *f=fopen("in","ab"); fseek(f,0,SEEK_SET); fwrite("d",1,1,f);return ftell(f);}'
c=.CWorkerRecipe~run(r)
call ck c["result"]=4 & c["files"]["entries"][1][2]=="abcd","append writes at end regardless of seek"
r["source"]=io||'int main(){FILE *f=fopen("in","r+");fseek(f,5,SEEK_SET);fwrite("x",1,1,f);rewind(f);char b[6];return fread(b,1,6,f)==6 && b[3]==0 && b[4]==0 && b[5]==120;}'
c=.CWorkerRecipe~run(r); call ck c["result"]=1 & c["files"]["entries"][1][2]=="abc"||"0000"x||"x","past-end seek and zero-filled hole"
r["source"]=io||'int main(){FILE *f=fopen("in","r");return fwrite("x",1,1,f)==0 && ferror(f) && errno==EACCES;}'
c=.CWorkerRecipe~run(r);call ck c["result"]=1,"read-only write fails with error"
r["source"]=io||'int main(){return fopen("/etc/passwd","r")==NULL && errno==ENOENT;}'
c=.CWorkerRecipe~run(r);call ck c["result"]=1,"unregistered host-looking path never opened"
r["source"]=io||'int main(){FILE *f=fopen("in","r");fclose(f);return ftell(f);}'
c=.CWorkerRecipe~run(r);call ck c["status"]=="REFUSE" & pos("UB_STREAM_CLOSED",c["result"])>0,"use after close refused"
r["source"]=io||'int main(){FILE *f=fopen("in","r");char b[1];fread(b,1,3,f);return 0;}'
c=.CWorkerRecipe~run(r);call ck c["status"]=="REFUSE" & pos("UB_BOUNDS",c["result"])>0,"fread buffer overflow"
r["source"]=io||'int main(){FILE *f=fopen("in","w");char b[1];fwrite(b,1,1,f);return 0;}'
c=.CWorkerRecipe~run(r);call ck c["status"]=="REFUSE" & pos("UB_UNINITIALIZED",c["result"])>0,"fwrite uninitialized disclosure refused"
r["source"]=io||'int main(){FILE *f=fopen("in","r");if(!f)return 9;char b[4];int n=fread(b,1,3,f);if(ferror(f)){clearerr(f);return n+10;}return n;}'
base=.CWorkerRecipe~run(r)
call ck base["result"]=3 & base["faultCoordinates"]~items=2,"baseline I/O fault coordinates"
a=base["faultCoordinates"][1];b=base["faultCoordinates"][2]
r["faultPlan"]=.array~of(.array~of(a[1],a[2],a[3],a[5],a[6],"error",0,.array~new,a[7]))
c=.CWorkerRecipe~run(r)
call ck c["result"]=9 & c["pendingFaults"]=0,"injected fopen failure reaches recovery"
r["faultPlan"]=.array~of(.array~of(b[1],b[2],b[3],b[5],b[6],"short",1,.array~new,b[7]))
c=.CWorkerRecipe~run(r)
call ck c["result"]=11 & c["pendingFaults"]=0 & c["files"]["handles"][1][4]=1,"short read, error recovery, exact cursor"
f=.CRecordingEnvelope~freeze(c);say "VFILE_FINGERPRINT" right(strip(f),64)
call ck .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(f)["recipe"]))==f,"cold I/O branch replay identical"
r["faultPlan"][1][4]=999;c=.CWorkerRecipe~run(r)
call ck c["result"]=3 & c["pendingFaults"]=1,"stale fault coordinate not retargeted"
r["faultPlan"]=.array~new
r["source"]=io||'int main(){FILE *f=fopen("out","w");int n=fwrite("abc",1,3,f);return n+10*ferror(f);}'
base=.CWorkerRecipe~run(r);b=base["faultCoordinates"][2]
r["faultPlan"]=.array~of(.array~of(b[1],b[2],b[3],b[5],b[6],"short",2,.array~new,b[7]))
c=.CWorkerRecipe~run(r)
call ck c["result"]=12 & c["files"]["entries"][2][2]=="ab","short write commits only actual bytes"
r["faultPlan"]=.array~new
r["source"]=io||'int main(){FILE *f=fopen("in","r");return fclose(f);}'
base=.CWorkerRecipe~run(r);b=base["faultCoordinates"][2]
r["faultPlan"]=.array~of(.array~of(b[1],b[2],b[3],b[5],b[6],"error",0,.array~new,b[7]))
c=.CWorkerRecipe~run(r)
call ck c["result"]=-1 & c["files"]["handles"][1][6]=0,"close error still closes handle"
r["faultPlan"]=.array~new
r["source"]=io||'int send(int x);int main(){FILE *f=fopen("in","r");char b[2];fread(b,1,1,f);return send(b[0]);}'
r["dummies"]=.array~of(.array~of("send",1,.array~of(.array~of(0,.array~new))))
r["sinks"]=.array~of(.array~of("send",1,"external"))
c=.CWorkerRecipe~run(r); call ck c["status"]=="REFUSE" & pos("SEC_TAINT",c["result"])>0,"file input taint reaches sink"
r["files"]=.array~of(.array~of("x","a"),.array~of("x","b"))
call ck rejects(r),"duplicate guest paths refused"
say "Virtual file checks complete"
exit 0
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::routine rejects
 use strict arg r
 signal on syntax name failed
 c=.CWorkerRecipe~run(r)
 return 0
 failed:
 return 1
::requires "CInterpreter.cls"
