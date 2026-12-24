/* Direct source startup model and provenance. No host process arguments. */
r=.CWorkerRecipe~create('int main(int argc,char *argv[]){return argc+argv[1][0]+(argv[argc]==0);}')
r["argv"]=.array~of("app","A")
c=.CWorkerRecipe~run(r)
call ck c["status"]=="RETURN" & c["result"]=68,"argc, argv and sentinel through array-declaration parameter"
r["source"]='int main(int argc,char **argv){return argc+argv[1][0]+(argv[argc]==0);}'
d=.CWorkerRecipe~run(r)
call ck d["result"]=68,"pointer-declaration form equivalent"
call ck d["recipe"]["argv"][2]=="A","recipe retains exact argument bytes"
r["argv"][2]="B"; b=.CWorkerRecipe~run(r)
call ck b["result"]=69 & d["recipe"]["argv"][2]=="A","fresh worker input isolation"
r["source"]='int main(int argc,char **argv){char *p=argv[1]; argv[1][0]=90; return *p;}'
m=.CWorkerRecipe~run(r)
call ck m["result"]=90,"writable argv bytes and aliases"
written=0; origin=0; read=0
do a over m["audit"]
 if a[4]\=="startup:arg1[0]" then iterate
 if a[3]=="WRITE" & pos("startup:argv",a[5])>0 then origin=a[1]
 if a[3]=="WRITE" & pos("main#",a[5])>0 then written=a[1]
 if a[3]=="READ" & a[9]=written & written>0 then read=1
end
call ck origin>0 & written>origin & read,"startup-to-guest write and read audit provenance"
j=.CRecordedJournal~fromPlain(m["recording"])
old=0; new=0
do a over j~atStep(1)["variables"]
 if a[1]=="startup:arg1[0]" & pos("66<char;taint=argv:1>",a[6])>0 then old=1
end
do a over j~atStep(j~count)["variables"]
 if a[1]=="startup:arg1[0]" & a[6]=="90<char>" then new=1
end
call ck old & new,"journal rewinds writable argument memory"
r["source"]='int main(int argc,char **argv){argv[1]=argv[0]; return argv[1][0];}'
call ck .CWorkerRecipe~run(r)["result"]=97,"writable argv pointer vector"
r["source"]='int main(int argc,char **argv){return argv[argc][0];}'
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("UB_NULL",c["result"])>0,"sentinel dereference refused"
r["source"]='int main(int argc,char **argv){return argv[argc+1][0];}'
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("UB_BOUNDS",c["result"])>0,"argument vector out of bounds refused"
r["source"]='int main(int argc,char **argv){return argv[1][2];}'
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("UB_BOUNDS",c["result"])>0,"argument string out of bounds refused"
r["source"]='#include <stdlib.h>'||"0a"x||'int main(int argc,char **argv){free(argv[1]);return 0;}'
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("UB_INVALID_FREE",c["result"])>0,"startup storage is not heap allocation"
r["source"]='#include <stdio.h>'||"0a"x||'int main(int argc,char **argv){printf(argv[1]);return 0;}'
r["argv"][2]="hi"
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("SEC_TAINT",c["result"])>0,"tainted argv format refused"
r["source"]='int send(char *p); int main(int argc,char **argv){return send(argv[1]);}'
r["dummies"]=.array~of(.array~of("send",1,.array~of(.array~of(0,.array~new))))
r["sinks"]=.array~of(.array~of("send",1,"external"))
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("argv:1",c["result"])>0 & c["apiCalls"]~items=0,"taint sink refuses before dummy executes"
r["dummies"]=.array~new; r["sinks"]=.array~new
r["source"]='int main(int argc,char **argv){return argc==0 && argv[0]==0;}'
r["argv"]=.array~new
call ck .CWorkerRecipe~run(r)["result"]=1,"explicit empty vector has zero argc and null sentinel"
r["source"]='int main(int argc,char **argv){return argv[0][0]==0;}'
r["argv"]=.array~of("")
call ck .CWorkerRecipe~run(r)["result"]=1,"empty argument remains separate string"
r["argv"]=.array~of("ff"x)
r["source"]='int main(int argc,char **argv){return (unsigned char)argv[0][0];}'
c=.CWorkerRecipe~run(r)
call ck c["result"]=255,"non-ASCII argument bytes retained"
f=.CRecordingEnvelope~freeze(c)
say "ARGV_FINGERPRINT" right(strip(f),64)
call ck .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(f)["recipe"]))==f,"argument recipe cold replay exact"
r["argv"]=.array~of("a"||"00"x)
call ck refused(r),"embedded NUL refused before guest runs"
r["argv"]=.array~of(copies("a",8192))
call ck refused(r),"argument byte budget"
r["argv"]=.array~new; r["argv"][2]="hole"
call ck refused(r),"sparse argument vector"
r["argv"]=.array~of("a"); r["source"]='int main(int argc,int **argv){return argc;}'
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("TYPE",c["result"])>0,"unsupported main signature explicit"
r["source"]='int sum(int a[][2]){return a[1][0];} int main(){int a[2][2]={{1,2},{3,4}};return sum(a);}'
c=.CWorkerRecipe~run(r)
call ck c["status"]=="RETURN" & c["result"]=3,"multidimensional parameter preserves inner extent"
r["source"]='int main(int argc,char **argv){return argv[0][0];}'; r["argv"]=.array~of("a")
e=.CEngine~new; e~setArguments(r["argv"]); e~journalTracing=1
ds=.CDebugSession~new(r["source"],e)
do i=2 to 30
 if ds~runTo(i)\=="PAUSE" then leave
 if left(e~currentKind,5)=="stmt:" then do
   id=ds~edit("startup:arg0[0]",66); leave
 end
end
call ck ds~finish=="RETURN" & ds~result=66,"historical debugger intervention targets startup byte"
r["editPlan"]=e~editPlan
c=.CWorkerRecipe~run(r)
call ck c["result"]=66 & c["pendingEdits"]=0,"startup edit replay across fresh worker"
say "Argument model checks complete"
exit 0
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::routine refused
 use strict arg r
 signal on syntax name no
 c=.CWorkerRecipe~run(r)
 return 0
 no:
 return 1
::requires "CInterpreter.cls"
