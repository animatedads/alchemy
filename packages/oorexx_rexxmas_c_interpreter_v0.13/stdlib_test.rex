/* Real C source, no native libc/host streams. */
lib='#include <stdlib.h>'||"0a"x||'#include <errno.h>'||"0a"x
io='#include <stdio.h>'||"0a"x
call run lib||'int main(){char *e; long n=strtol(" -0x1fZ",&e,0); return n==-31 && *e==90 && errno==0;}',"",1,"hex and sign, end pointer"
call run lib||'int main(){char *e; char s[]="  +x"; return strtol(s,&e,10)==0 && e==s;}',"",1,"no digits leaves end at original input"
call run lib||'int main(){char *e; return strtol("0778",&e,0)==63 && *e==56;}',"",1,"octal autodetection"
call run lib||'int main(){char *e; return strtol("0xq",&e,16)==0 && *e==120;}',"",1,"incomplete prefix"
call run lib||'int main(){return strtol("Zz",NULL,36)==1295;}',"",1,"base 36"
call run lib||'int main(){return strtol("9223372036854775807",0,10)==9223372036854775807L && errno==0;}',"",1,"LONG_MAX exact"
call run lib||'int main(){return strtol("-9223372036854775808",0,10)==(-9223372036854775807L-1L) && errno==0;}',"",1,"LONG_MIN exact"
call run lib||'int main(){char *e; long x=strtol("92233720368547758080x",&e,10); return x==9223372036854775807L && errno==ERANGE && *e==120;}',"",1,"positive saturation scans all digits"
call run lib||'int main(){long x=strtol("-9223372036854775809",0,10);return x==(-9223372036854775807L-1L) && errno==ERANGE;}',"",1,"negative saturation"
call run lib||'int main(){unsigned long x=strtoul("-1",0,10);return x==18446744073709551615UL && errno==0;}',"",1,"unsigned negative modular result"
call run lib||'int main(){unsigned long x=strtoul("-18446744073709551616",0,10);return x==18446744073709551615UL && errno==ERANGE;}',"",1,"unsigned overflow saturation"
call run lib||'int main(){return strtoll("123",0,10)==123LL && strtoull("ff",0,16)==255ULL && sizeof(strtoll("1",0,10))==8;}',"",1,"long long types and static sizeof"
call run lib||'int main(){errno=7; return atoi(" -42x")==-42 && atol("123")==123L && atoll("456")==456LL && errno==7;}',"",1,"simple conversions leave errno alone"
call reject lib||'int main(){return atoi("2147483648");}',"","UB_CONVERSION_RANGE","atoi out of range"
call reject lib||'int main(){return strtol("10",0,1);}',"","API_ARGUMENT","invalid base refused"
call reject lib||'int main(){char *p=0; return strtol(p,0,10);}',"","UB_NULL","null numeric source"
call reject lib||'int main(){char a[2]="12"; return atoi(a);}',"","UB_BOUNDS","unterminated numeric source"
call reject lib||'int main(){int n;return strtol("1",&n,10);}',"","TYPE","wrong end pointer type"
call run io||'int main(){char b[4]; return fgets(b,4,stdin)==b && b[0]==97 && b[1]==98 && b[2]==10 && b[3]==0 && getchar()==99;}',"ab"||"0a"x||"c",1,"fgets includes newline and shares stdin cursor"
call run io||'int main(){char b[3]; return fgets(b,3,stdin)!=0 && b[2]==0 && !feof(stdin) && getc(stdin)==99 && fgetc(stdin)==EOF && feof(stdin);}',"abc",1,"count limit and EOF on attempted read"
call run io||'int main(){char b[4]; return fgets(b,4,stdin)!=0 && b[1]==0 && feof(stdin) && fgets(b,4,stdin)==NULL && b[0]==120;}',"x",1,"partial EOF and unchanged destination"
call run io||'int main(){char b[2]; b[0]=77; return fgets(b,2,stdin)==NULL && b[0]==77 && feof(stdin);}',"",1,"initial EOF no overwrite"
call run io||'int main(){char b[1]; return fgets(b,1,stdin)==b && b[0]==0 && getchar()==97;}',"a",1,"size one writes NUL without input"
call run io||'int main(){return fgetc(stdin)==EOF && feof(stdin) && !ferror(stdin);}',"",1,"virtual stream status"
call run io||'int main(){getchar();clearerr(stdin);return !feof(stdin);}',"",1,"clearerr resets EOF"
call run io||'int main(){FILE *f=stdin; char b[4]; return fgets(b,4,f)==b && b[0]==0 && b[1]==65 && b[2]==0;}',"0041"x,1,"binary input NUL and FILE pointer"
call reject io||'int main(){char b[2];fgets(b,4,stdin);return 0;}',"abc","UB_BOUNDS","fgets actual overflow caught"
call reject io||'int main(){char *p="abc";fgets(p,4,stdin);return 0;}',"a","UB_READONLY","read-only destination refused"
call reject io||'int main(){char b[2];fgets(b,0,stdin);return 0;}',"a","API_ARGUMENT","zero size refused"
call reject io||'int main(){char b[2];fgets(b,2,NULL);return 0;}',"a","API_STREAM","foreign stream refused"
r=.CWorkerRecipe~create(io||lib||'int send(int n); int main(){char b[8]; fgets(b,8,stdin);return send(atoi(b));}')
r["input"]="42"||"0a"x
r["dummies"]=.array~of(.array~of("send",1,.array~of(.array~of(0,.array~new))))
r["sinks"]=.array~of(.array~of("send",1,"external"))
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("SEC_TAINT",c["result"])>0 & c["apiCalls"]~items=0,"fgets-to-atoi taint reaches numeric sink"
call ck c["stream"]["offset"]=3 & c["stream"]["eof"]=0,"stream offset captured"
idx=c["stream"]["writer"]; call ck c["audit"][idx][3]=="INPUT" & pos("builtin:fgets",c["audit"][idx][5])>0,"stream advance audit writer"
r["source"]=lib||'int send(long n);int main(int argc,char **argv){return send(strtol(argv[1],0,10));}'
r["argv"]=.array~of("app","17"); c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("argv:1",c["result"])>0,"argv conversion retains taint"
r=.CWorkerRecipe~create(io||'int main(){char b[3]; fgets(b,3,stdin); return getchar();}')
r["input"]="abc"; c=.CWorkerRecipe~run(r)
idx=c["stream"]["writer"]; prior=c["audit"][idx][9]
call ck prior>0 & c["audit"][prior][3]=="INPUT","consecutive stream operations link prior writer"
f=.CRecordingEnvelope~freeze(c)
say "STDLIB_FINGERPRINT" right(strip(f),64)
call ck .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(f)["recipe"]))==f,"cold stream replay identical"
say "Standard library checks complete"
exit 0
::routine run
 use strict arg src,input,expected,msg
 r=.CWorkerRecipe~create(src); r["input"]=input
 c=.CWorkerRecipe~run(r)
 if c["status"]\=="RETURN" | c["result"]\=expected then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="RETURN" & c["result"]=expected,msg
::routine reject
 use strict arg src,input,reason,msg
 r=.CWorkerRecipe~create(src); r["input"]=input
 c=.CWorkerRecipe~run(r)
 if c["status"]\=="REFUSE" | pos(reason||":",c["result"])=0 then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="REFUSE" & pos(reason||":",c["result"])>0,msg
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
