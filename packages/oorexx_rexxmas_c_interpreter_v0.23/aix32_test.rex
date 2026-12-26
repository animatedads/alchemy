/* IBM Migration Guide GC28-3309-02, ch.4 pp.73-75; source-only. */
nl="0a"x
o=.directory~new; o["MODE"]="32"; a=.CDialectAix~new(o)
b=.CDialectAix~new
iso=.CDialect~new
headers='#include <stddef.h>'||nl||'#include <stdint.h>'||nl||'#include <limits.h>'||nl
lib='#include <stdlib.h>'||nl||'#include <string.h>'||nl||'#include <errno.h>'||nl
io='#include <stdio.h>'||nl
call run a,'#if defined(__64BIT__)'||nl||'int main(){return 0;}'||nl||'#else'||nl||'int main(){return sizeof(__SIZE_TYPE__)==4 && __TOS_AIX__ && __THW_BIG_ENDIAN__ && _ARCH_PPC64;}'||nl||'#endif',1,"manual 32-bit mode macros"
call run b,'#if __64BIT__ && __TOS_AIX__'||nl||'int main(){return sizeof(__SIZE_TYPE__)==8;}'||nl||'#endif',1,"64-bit mode macros unchanged"
call run a,headers||'int main(){return sizeof(int)==4 && sizeof(long)==4 && sizeof(long long)==8 && sizeof(void*)==4 && sizeof(size_t)==4 && sizeof(ptrdiff_t)==4;}',1,"manual scalar data widths"
call run b,headers||'int main(){return sizeof(int)==4 && sizeof(long)==8 && sizeof(long long)==8 && sizeof(void*)==8 && sizeof(size_t)==8 && sizeof(ptrdiff_t)==8;}',1,"LP64 data widths unchanged"
call run a,headers||'int main(){return LONG_MIN==(-2147483647L-1L) && LONG_MAX==2147483647L && ULONG_MAX==4294967295UL && SIZE_MAX==4294967295U && PTRDIFF_MAX==2147483647;}',1,"manual long and pointer-sized limits"
call run a,headers||'int main(){return sizeof(int64_t)==8 && sizeof(uint64_t)==8 && sizeof(intmax_t)==8 && sizeof(uintmax_t)==8 && sizeof(intptr_t)==4 && sizeof(uintptr_t)==4 && sizeof(int_fast16_t)==4 && sizeof(int_fast32_t)==4 && sizeof(int_fast64_t)==8;}',1,"modeled stdint widths"
call run a,headers||'int main(){return INT64_MAX==9223372036854775807LL && UINT64_MAX==18446744073709551615ULL && INTMAX_MIN==(-9223372036854775807LL-1LL) && UINTPTR_MAX==4294967295UL && INTPTR_MIN==(-2147483647L-1L);}',1,"modeled stdint limits"
call run a,'int main(){return sizeof(2147483648)==8 && sizeof(2147483648L)==8 && sizeof(0x80000000L)==4 && sizeof(0x100000000UL)==8 && sizeof(1L)==4;}',1,"literal selection by width and base"
call run b,'int main(){return sizeof(2147483648)==8 && sizeof(1L)==8 && sizeof(0x80000000L)==8;}',1,"64-bit literal selection unchanged"
call run a,'int main(){long a=-1;unsigned int b=1;return a>b && sizeof(a+b)==4;}',1,"same-width signed long/unsigned int conversion"
call run b,'int main(){long a=-1;unsigned int b=1;return a<b && sizeof(a+b)==8;}',1,"wider signed long can represent uint"
call run a,'int main(){long a=1;unsigned int b=4294967295U;return a+b==0 && sizeof(a+b)==4;}',1,"unsigned long wrap due to rank"
call run a,'int main(){long a=1;long long b=4294967295LL;return a+b==4294967296LL && sizeof(a+b)==8;}',1,"long long rank and width independent"
call run a,'int main(){unsigned long a=4294967295UL;return ++a==0 && sizeof(a)==4;}',1,"unsigned long increment wraps 32 bits"
call run a,'int main(){return (1? -1L:1U)>0 && sizeof(1? -1L:1U)==4;}',1,"ternary type follows ranks"
call run a,'enum { N=0xffffffffUL+2UL }; int main(){int x[N]; return sizeof(x)==4;}',1,"typed constant evaluation wraps target long"
call run a,'int main(){return (0xffffffffUL>>31)==1 && (0xffffffffUL<<1)==4294967294UL;}',1,"long32 bit operations"
call reject a,'int main(){long x=2147483647L;return x+1L;}','UB_OVERFLOW',"signed long overflow"
call reject a,'int main(){long x=(-2147483647L-1L);return x/(-1L);}','UB_OVERFLOW',"signed long division overflow"
call reject a,'int main(){unsigned long x=1;return x<<32;}','UB_SHIFT',"32-bit shift count refusal"
call run b,'int main(){unsigned long x=1;return (x<<32)==4294967296UL;}',1,"same shift valid in 64-bit"
call run a,'int main(){unsigned long x=0x12345678UL;unsigned char*p=(unsigned char*)&x;return p[0]==0x12 && p[3]==0x78;}',1,"big endian 32-bit scalar bytes"
call run a,'int main(){unsigned long x=0;unsigned char*p=(unsigned char*)&x;p[0]=0xab;p[3]=0xcd;return x==0xab0000cdUL;}',1,"32-bit byte writes reconstruct value"
call run a,lib||'int main(){unsigned long *p=malloc(sizeof *p);*p=0x12345678UL;unsigned char *q=(unsigned char*)p;int ok=q[0]==0x12 && q[3]==0x78;free(p);return ok;}',1,"heap 32-bit long representation"
call run a,'struct X{char a;long b;void *p;};int main(){return sizeof(struct X)==12;}',1,"manual simple aggregate layout"
call run b,'struct X{char a;long b;void *p;};int main(){return sizeof(struct X)==24;}',1,"64-bit simple aggregate layout"
call run a,'int main(){int x[3];return &x[2]-&x[0]==2 && sizeof(&x[2]-&x[0])==4;}',1,"pointer subtraction 32-bit result"
call run a,'int main(){long x;long *p=&x;return (p+1)-p==1 && sizeof((p+1)-p)==4;}',1,"scalar pointer subtraction"
call run a,lib||'int main(){int x=42;int *p=&x;int *q=0;memcpy(&q,&p,sizeof p);return sizeof(q)==4 && *q==42;}',1,"four-byte symbolic pointer copy"
call run a,lib||'int main(){int x=42;int **p=malloc(4);*p=&x;int *q=0;memcpy(&q,p,4);free(p);return *q;}',42,"heap pointer representation and provenance"
call reject a,'int main(){int x=42;int *p=&x;unsigned char *q=(unsigned char*)&p;q[0]=255;return *p;}','UB_POINTER_REPR',"modified 32-bit pointer refused"
call reject a,'int main(){long x=1;int *p=(int*)&x;return *p;}','UB_EFFECTIVE_TYPE',"int and long distinct despite equal size"
call reject a,lib||'int main(){char *p=malloc(4);long *q=(long*)(p+1);return *q;}','UB_ALIGNMENT',"32-bit unaligned long refused"
call reject a,lib||'int main(){long *p=malloc(4);return p[1];}','UB_BOUNDS',"32-bit heap extent checked"
call run a,lib||'int main(){void *p=calloc(65536U,65536U);return p==0;}',1,"32-bit calloc size multiplication overflow"
call run a,lib||'int main(){long x=strtol("2147483648",0,10);return x==2147483647L && errno==ERANGE;}',1,"strtol 32-bit range"
call run a,lib||'int main(){unsigned long x=strtoul("4294967296",0,10);return x==4294967295UL && errno==ERANGE;}',1,"strtoul 32-bit range"
call run a,lib||'int main(){return strtoll("2147483648",0,10)==2147483648LL && sizeof(strlen("abc"))==4 && sizeof(strtol("1",0,10))==4;}',1,"library return types"
call run a,io||'int main(){long x;return sscanf("2147483647","%ld",&x)==1 && x==2147483647L;}',1,"scanf long32"
call reject a,io||'int main(){long x;return sscanf("2147483648","%ld",&x);}','UB_CONVERSION_RANGE',"scanf long32 overflow"
call run a,io||'int main(){long x=123;return printf("%ld",x);}',3,"printf long32 type"
call reject a,io||'int main(){return printf("%lu",1U);}','UB_FORMAT',"printf preserves unsigned long versus uint identity"
call run a,io||'int main(){FILE *f=fopen("a","w+");char c=65;int ok=fwrite(&c,1,1,f)==1 && sizeof(fwrite(&c,1,1,f))==4 && ftell(f)==1 && sizeof(ftell(f))==4;fclose(f);return ok;}',1,"virtual file size and long position types"
call run a,lib||'int main(){char a[2]="a",b[2]="b";memcpy(a,b,4294967296ULL);memset(a,99,4294967296ULL);return a[0]==97;}',1,"32-bit size_t argument conversion"
call reject b,lib||'int main(){char a[2]="a",b[2]="b";memcpy(a,b,4294967296ULL);return 0;}','LIMIT_COPY',"64-bit size_t does not truncate copy length"
o["CHAR"]="unsigned"; au=.CDialectAix~new(o)
call run au,headers||'int main(){char x=255;return x==255 && CHAR_MAX==255 && LONG_MAX==2147483647L;}',1,"unsigned char composes with ILP32 headers"
r=.CWorkerRecipe~create('int main(int argc,char **argv){return sizeof(argv[0])==4 && argc==1 && argv[0][0]==65;}',a);r["argv"]=.array~of("A")
c=.CWorkerRecipe~run(r,a);call ck c["status"]=="RETURN" & c["result"]=1,"32-bit argv pointer vector"
freeze=.CRecordingEnvelope~freeze(c); call ck .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(freeze)["recipe"],a))==freeze,"cold replay retains ILP32"
call ck fails(r,b),"wrong mode recipe refused"
call ck fails(r),"untrusted AIX replay refused"
r["abi"]="linux-lp64";call ck fails(r,a),"forged ABI refused"
say "AIX32_FINGERPRINT" right(strip(freeze),64)
exit 0
::routine run
 use strict arg f,src,expected,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(src,f),f)
 if c["status"]\=="RETURN" | c["result"]\=expected then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="RETURN" & c["result"]=expected,msg
::routine reject
 use strict arg f,src,reason,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(src,f),f)
 if c["status"]\=="REFUSE" | pos(reason||":",c["result"])=0 then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="REFUSE" & pos(reason||":",c["result"])>0,msg
::routine fails
 use strict arg r,f=.nil
 signal on syntax name refused
 c=.CWorkerRecipe~run(r,f)
 return 0
 refused: return 1
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CDialectAix.cls"
