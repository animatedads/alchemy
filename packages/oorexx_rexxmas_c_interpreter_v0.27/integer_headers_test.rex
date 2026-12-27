/* Source-only Boolean and LP64 header witnesses. */
nl="0a"x
b='#include <stdbool.h>'||nl
h='#include <stdint.h>'||nl||'#include <stddef.h>'||nl||'#include <limits.h>'||nl
call run 'int main(){_Bool a=256,b=-5,c=0;return a==1 && b==1 && c==0 && sizeof(a)==1;}',1,"Boolean truth normalization, width"
call run b||'int main(){bool a=true; bool b=false; return a+2==3 && !b && sizeof(a+a)==sizeof(int);}',1,"stdbool macros and promotions"
call run b||'int main(){int x; int *p=&x; bool a=p; p=0; bool b=p; return a && !b && (_Bool)&x;}',1,"pointer to Boolean"
call run b||'bool f(bool x){return x+8;} int main(){return f(0)==1 && f(7)==1;}',1,"Boolean argument and return"
call run b||'int main(){bool a=0; a++; a++; a+=255; return a==1;}',1,"Boolean increment and compound assignment"
call run b||'int main(){bool a[2]={0,256}; bool *p=a; return sizeof(a)==2 && p[1]==1;}',1,"Boolean arrays"
call run b||'struct S { bool flag; int n; }; int main(){struct S s; s.flag=4; s.n=3; return s.flag==1 && sizeof(s)==8;}',1,"Boolean structure layout"
call run b||'#include <stdlib.h>'||nl||'int main(){bool *p=malloc(sizeof(bool)); *p=256; int r=*p; free(p);return r;}',1,"Boolean heap cell"
call run b||'#include <string.h>'||nl||'int main(){bool a=1,b=0; memcpy(&b,&a,1);return b;}',1,"Boolean representation copy"
call reject b||'int main(){bool a=0; unsigned char *p=(unsigned char*)&a; *p=2; return a;}',"UB_BOOL_REPR","invalid declared Boolean representation"
call reject b||'#include <stdlib.h>'||nl||'int main(){bool *p=malloc(1); *p=0; unsigned char *q=(unsigned char*)p; *q=255; return *p;}',"UB_BOOL_REPR","invalid heap Boolean representation"
call reject b||'int main(){bool a; return a;}',"UB_UNINITIALIZED","uninitialized Boolean"
call reject b||'int main(){const bool a=1; a=0; return a;}',"TYPE_CONST","constant Boolean"
call run h||'int main(){return sizeof(int8_t)==1 && sizeof(uint16_t)==2 && sizeof(int32_t)==4 && sizeof(uint64_t)==8;}',1,"exact-width types"
call run h||'int main(){uint8_t a=UINT8_MAX; a++; int32_t b=INT32_MIN; return a==0 && b==(-2147483647-1);}',1,"fixed-width limits and narrowing"
call run h||'int main(){uint64_t a=UINT64_MAX; a++; int64_t b=INT64_MIN;return a==0 && b<0 && INT64_MAX==LONG_MAX;}',1,"64-bit exact extrema"
call run h||'int main(){return sizeof(int_least16_t)==2 && sizeof(int_fast16_t)==8 && sizeof(uint_fast8_t)==1 && INT_FAST16_MAX==LONG_MAX;}',1,"least and fast width profile"
call run h||'int main(){size_t n=sizeof(int);int a[3];ptrdiff_t d=&a[2]-a;return n==4 && d==2 && sizeof(size_t)==8 && SIZE_MAX==ULONG_MAX;}',1,"size_t ptrdiff_t and SIZE_MAX"
call run h||'int main(){return CHAR_BIT==8 && CHAR_MIN==-128 && CHAR_MAX==127 && UCHAR_MAX==255 && SHRT_MIN==-32768 && USHRT_MAX==65535;}',1,"character and short limits"
call run h||'int main(){return INT_MAX==2147483647 && UINT_MAX==4294967295U && LLONG_MAX==9223372036854775807LL && ULLONG_MAX==UINT64_MAX;}',1,"int and long long limits"
call run h||h||b||b||'int main(){uintptr_t n=UINTPTR_MAX; intmax_t m=INTMAX_MIN; bool a=n; return a && m<0 && sizeof(wchar_t)==4;}',1,"repeated includes and pointer-sized scalar types"
r=.CWorkerRecipe~create(b||'int sink(int n); int main(){bool v=getchar();return sink(v);}')
r["input"]="A"; r["dummies"]=.array~of(.array~of("sink",1,.array~of(.array~of(0,.array~new))))
r["sinks"]=.array~of(.array~of("sink",1,"external"))
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("SEC_TAINT",c["result"])>0,"Boolean conversion retains taint"
r=.CWorkerRecipe~create(b||'int main(){bool b=1; b=0; return b;}')
c=.CWorkerRecipe~run(r); f=.CRecordingEnvelope~freeze(c)
call ck .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(f)["recipe"]))==f,"Boolean cold evidence repeatable"
say "INTEGER_HEADERS_FINGERPRINT" right(strip(f),64)
exit 0
::routine run
 use strict arg source,expected,msg
 r=.CWorkerRecipe~create(source); c=.CWorkerRecipe~run(r)
 if c["status"]\=="RETURN" | c["result"]\=expected then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="RETURN" & c["result"]=expected,msg
::routine reject
 use strict arg source,reason,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(source))
 if c["status"]\=="REFUSE" | pos(reason||":",c["result"])=0 then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="REFUSE" & pos(reason||":",c["result"])>0,msg
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
