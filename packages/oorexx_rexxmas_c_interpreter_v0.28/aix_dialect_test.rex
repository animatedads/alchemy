/* Manual-derived and metamorphic checks; no native AIX witness claimed. */
nl="0a"x
a=.CDialectAix~new
iso=.CDialect~new
call run a,'#if __open_xl__ && __open_xl_vrm__ == 0x11010200U && __clang_major__ == 17 && __64BIT__ && __TOS_AIX__ && __THW_BIG_ENDIAN__ && _ARCH_PWR8 && !defined(_ARCH_PWR9) && !defined(__cplusplus) && defined(__CHAR_UNSIGNED__) && defined(_CHAR_UNSIGNED_) && !defined(_CHAR_UNSIGNED) && !defined(_CHAR_SIGNED) && !defined(__CHAR_SIGNED__)'||nl||'int main(){return sizeof(__SIZE_TYPE__)==8;}'||nl||'#else'||nl||'int main(){return 0;}'||nl||'#endif',1,"manual compiler/platform macros"
call run iso,'#ifdef __TOS_AIX__'||nl||'int main(){return 0;}'||nl||'#else'||nl||'int main(){return 1;}'||nl||'#endif',1,"ISO macro isolation"
o=.directory~new; o["CPU"]="pwr10"; o["STD"]="c11"; o["PTF"]="5"
b=.CDialectAix~new(o)
call run b,'#if _ARCH_PWR7 && _ARCH_PWR8 && _ARCH_PWR9 && _ARCH_PWR10 && __open_xl_ptf_fix_level__ == 5 && __STDC_VERSION__ == 201112L && __STDC_NO_ATOMICS__ && __STDC_NO_THREADS__'||nl||'int main(){return 1;}'||nl||'#else'||nl||'int main(){return 0;}'||nl||'#endif',1,"manual CPU and language options"
o["PTF"]="9"; call ck b~options["PTF"]==5,"options copied"
o2=b~options; o2["CPU"]="pwr7"; call ck b~options["CPU"]=="pwr10","options read is detached"
source='int main(){unsigned int x=0x12345678U; unsigned char *p=(unsigned char*)&x; return p[0];}'
call run a,source,18,"big endian local scalar first byte"
call run iso,source,120,"little endian local scalar first byte"
call run a,'int main(){unsigned int x=0x12345678U;unsigned char *p=(unsigned char*)&x;return p[0]==0x12 && p[1]==0x34 && p[2]==0x56 && p[3]==0x78;}',1,"all scalar bytes in address order"
call run a,'int main(){unsigned int x=0;unsigned char *p=(unsigned char*)&x;p[0]=0xab;p[3]=0xcd;return x==0xab0000cdU;}',1,"local byte writes decode in target order"
call run a,'int main(){long long x=-2;unsigned char *p=(unsigned char*)&x;return p[0]==255 && p[7]==254 && x==-2;}',1,"signed 64 bit big endian"
call run a,'int main(){unsigned short x=0x1234;unsigned char *p=(unsigned char*)&x;return p[0]==0x12 && p[1]==0x34;}',1,"16 bit big endian"
call run a,'int main(){unsigned long x=0x0123456789abcdefUL;unsigned char *p=(unsigned char*)&x;return p[0]==1 && p[7]==239;}',1,"64 bit big endian"
lib='#include <stdlib.h>'||nl||'#include <string.h>'||nl
source=lib||'int main(){unsigned int *x=malloc(sizeof(unsigned int)); *x=0x12345678U;unsigned char *p=(unsigned char*)x;int n=p[0];free(x);return n;}'
call run a,source,18,"big endian heap scalar first byte"
call run iso,source,120,"little endian heap scalar first byte"
call run a,lib||'int main(){unsigned int *x=malloc(sizeof(unsigned int));*x=0;unsigned char *p=(unsigned char*)x;p[0]=0xab;p[3]=0xcd;int ok=*x==0xab0000cdU;free(x);return ok;}',1,"heap byte writes decode in target order"
call run a,lib||'int main(){unsigned int x=0x12345678U;unsigned int y=0;unsigned int *q=malloc(sizeof(unsigned int));memcpy(q,&x,sizeof x);memcpy(&y,q,sizeof y);free(q);return y==x;}',1,"local heap representation round trip"
call run a,lib||'int main(){int x=42;int *p=&x;int *q=0;memcpy(&q,&p,sizeof p);return *q;}',42,"big endian local pointer provenance preserved"
call run a,lib||'int main(){int x=42;int *p=&x;int **q=malloc(sizeof p);memcpy(q,&p,sizeof p);int z=**q;free(q);return z;}',42,"big endian heap pointer provenance preserved"
call reject a,lib||'int main(){int x=1;int *p=&x;unsigned char *q=(unsigned char*)&p;q[0]=255;return *p;}',"UB_POINTER_REPR","corrupted pointer provenance refused"
call reject a,'int main(){unsigned int x;unsigned char *p=(unsigned char*)&x;p[0]=1;return x;}',"UB_UNINITIALIZED","partly initialized big endian scalar refused"
call run a,'struct X {char a; int b; long c;}; int main(){struct X x; x.a=1;x.b=0x12345678;x.c=2;return sizeof(x)==16 && ((unsigned char*)&x.b)[0]==0x12;}',1,"basic LP64 struct and member representation"
r=.CWorkerRecipe~create(source,a)
c=.CWorkerRecipe~run(r,a)
call ck c["recipe"]["abi"]=="aix-power64-integer" & c["recipe"]["dialect"]=="aix-openxl","capture identifies endian profile"
frozen=.CRecordingEnvelope~freeze(c)
call ck .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(frozen)["recipe"],.CDialectAix~new))==frozen,"cold recording replay exact"
call ck fails(r),"untrusted AIX replay refused"
call ck fails(r,iso),"wrong target replay refused"
r["abi"]="linux-lp64"; call ck fails(r,a),"forged ABI refused"
o=.directory~new; o["MODE"]="16"; call ck bad(o),"unsupported mode refused"
o=.directory~new; o["CHAR"]="invalid"; call ck bad(o),"invalid plain char selection refused"
o=.directory~new; o["HOSTED"]="0"; call ck bad(o),"freestanding not claimed"
o=.directory~new; o["CPU"]="pwr11"; call ck bad(o),"unknown CPU refused"
say "AIX_FINGERPRINT" right(strip(frozen),64)
exit 0
::routine run
 use strict arg f,source,expected,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(source,f),f)
 if c["status"]\=="RETURN" | c["result"]\=expected then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="RETURN" & c["result"]=expected,msg
::routine reject
 use strict arg f,source,reason,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(source,f),f)
 if c["status"]\=="REFUSE" | pos(reason||":",c["result"])=0 then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="REFUSE" & pos(reason||":",c["result"])>0,msg
::routine fails
 use strict arg r,f=.nil
 signal on syntax name refused
 c=.CWorkerRecipe~run(r,f)
 return 0
 refused: return 1
::routine bad
 use strict arg o
 signal on syntax name refused
 f=.CDialectAix~new(o)
 return 0
 refused: return 1
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CDialectAix.cls"
