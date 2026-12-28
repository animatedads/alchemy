numeric digits 40
checks=0
e=.CEngine~new
call result 'int main(){unsigned char c=200;printf("%02x %u %x",c,c,(int)c);return 0;}',0,"c8 200 c8","Claude promoted-byte digest case"
call result 'int main(){unsigned short c=65535;printf("%u %x",c,c);return 0;}',0,"65535 ffff","unsigned short promotion"
call result 'int main(){printf("%d %ld %lld",7U,8UL,9ULL);return 0;}',0,"7 8 9","representable unsigned counterpart"
call result 'int main(){printf("%u %lu %llu",7,8L,9LL);return 0;}',0,"7 8 9","representable signed counterpart"
call bad 'int main(){printf("%x",-1);return 0;}',"UB_FORMAT"
call bad 'int main(){printf("%d",2147483648U);return 0;}',"UB_FORMAT"
call bad 'int main(){printf("%ld",1);return 0;}',"UB_FORMAT"
call bad 'int main(){printf("%lu",1ULL);return 0;}',"UB_FORMAT"
call bad 'int main(){int a;printf("%d",&a);return 0;}',"UB_FORMAT"
call bad 'int main(){printf("%c",1L);return 0;}',"UB_FORMAT"
call result 'int main(){printf("%hhd %hhu %hd %hu %hhx %hx",255,257,65535,65537,255,65535);return 0;}',0,"-1 1 -1 1 ff ffff","short and char narrowing after promotions"
call bad 'int main(){printf("%hhu",1L);return 0;}',"UB_FORMAT"
call result '#include <stddef.h>'||"0a"x||'#include <stdint.h>'||"0a"x||'int main(){size_t n=sizeof(int);ptrdiff_t d=-2;intmax_t i=-3;uintmax_t u=4;printf("%zu %zd %td %tu %jd %ju",n,(long)-5,d,(unsigned long)6,i,u);return 0;}',0,"4 -5 -2 6 -3 4","LP64 z t j"
call result 'int main(){printf("%+d|% d|%+ d|%05d|%+05d|%-05d",7,7,7,-12,12,12);return 0;}',0,"+7| 7|+7|-0012|+0012|12   ","sign and padding flags"
call result 'int main(){printf("%#08x|%#08X|%#o|%#.0o|%#.0x",31U,31U,8U,0U,0U);return 0;}',0,"0x00001f|0X00001F|010|0|","alternate base prefixes"
call result 'int main(){printf("%.0d|%.4d|%07.4d|%+.0d|%.5o",-0,-12,12,0,7U);return 0;}',0,"|-0012|   0012|+|00007","integer precision"
call result 'int main(){printf("%*.*d|%*d|%.*d",7,3,12,-5,8,-1,9);return 0;}',0,"    012|8    |9","dynamic width and precision"
call bad 'int main(){printf("%*d",1U,2);return 0;}',"UB_FORMAT"
call bad 'int main(){printf("%*d",10001,2);return 0;}',"LIMIT_FORMAT"
call bad 'int main(){printf("%.*d",10001,2);return 0;}',"LIMIT_FORMAT"
call bad 'int main(){printf("%*d",2);return 0;}',"UB_FORMAT"
call result 'int main(){char b[2]={97,98};printf("%.*s|%5.1s|%-5.2s",2,b,b,b);return 0;}',0,"ab|    a|ab   ","bounded nonterminated array read"
call result 'int main(){char b[2];printf("%.0s",b);return 0;}',0,"","zero string precision reads no bytes"
call bad 'int main(){char b[2]={97,98};printf("%.3s",b);return 0;}',"UB_BOUNDS"
call bad 'int main(){char b[2]={97,98};printf("%s",b);return 0;}',"UB_BOUNDS"
call bad 'int main(){printf("%s",1);return 0;}',"UB_FORMAT"
call bad 'int main(){printf("%.1c",97);return 0;}',"UB_FORMAT"
call bad 'int main(){printf("%#d",1);return 0;}',"UB_FORMAT"
call result 'int main(){char b[5];int n=snprintf(b,5,"%08x",200);printf("%s",b);return n;}',8,"0000","snprintf formatted truncation"
call result 'int main(){return snprintf(0,0,"%#x",255);}',4,"","snprintf zero size"
call bad 'int main(){char b[2];sprintf(b,"%02x",200);return 0;}',"UB_BOUNDS"
call bad 'int main(){char b[8]="abc";sprintf(b,"%.2s",b);return 0;}',"UB_OVERLAP"
call result 'int main(){char b[8]="abc";sprintf(b+3,"%.2s",b);printf("%s",b);return 0;}',0,"abcab","bounded read overlap uses actual span"
call bad 'int main(){int n;printf("%hhn",&n);return 0;}',"SEC_FORMAT_N"
call bad 'int main(){printf("%");return 0;}',"UB_FORMAT"
call bad 'int main(){printf("%ld",1);return 0;}',"UB_FORMAT"
call result '#include <stddef.h>'||"0a"x||'#include <stdint.h>'||"0a"x||'int main(){size_t n;ptrdiff_t d;intmax_t i;uintmax_t u;return sscanf("4 -5 -6 7","%zu %td %jd %ju",&n,&d,&i,&u)==4 && n==4 && d==-5 && i==-6 && u==7;}',1,"","LP64 scanf z t j"
call bad 'int main(){unsigned int x;sscanf("1","%zu",&x);return 0;}',"UB_FORMAT"
call bad '#include <stddef.h>'||"0a"x||'int main(){size_t n;sscanf("18446744073709551616","%zu",&n);return 0;}',"UB_CONVERSION_RANGE"
mo=.directory~new; mo["MODE"]="32"; e~dialect=.CDialectAix~new(mo)
call result '#include <stddef.h>'||"0a"x||'#include <stdint.h>'||"0a"x||'int main(){size_t n=sizeof(int);ptrdiff_t d=-2;intmax_t i=-3;uintmax_t u=4;printf("%zu %zd %td %tu %jd %ju",n,-5,d,6U,i,u);return 0;}',0,"4 -5 -2 6 -3 4","AIX32 z t j ranks"
call result '#include <stddef.h>'||"0a"x||'#include <stdint.h>'||"0a"x||'int main(){size_t n;ptrdiff_t d;intmax_t i;uintmax_t u;return sscanf("4294967295 -2147483648 -6 7","%zu %td %jd %ju",&n,&d,&i,&u)==4 && n==4294967295U && d==(-2147483647-1) && i==-6 && u==7;}',1,"","AIX32 scanf z t j"
call bad 'int main(){printf("%lu",1U);return 0;}',"UB_FORMAT"
call bad 'int main(){printf("%zu",1UL);return 0;}',"UB_FORMAT"
e~dialect=.CDialect~new
r=.CWorkerRecipe~create('int main(){char b[5];char a[2];a[0]=getchar();a[1]=getchar();sprintf(b,"%.*s",2,a);printf(b);return 0;}')
r["input"]="ab"; c=.CWorkerRecipe~run(r)
if c["status"]\=="REFUSE" | pos("SEC_TAINT",c["result"])=0 then do; say "FAIL bounded string taint"; exit 1; end
checks+=1; say "PASS bounded string taint"
f=.CRecordingEnvelope~freeze(c)
if .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(f)["recipe"]))\==f then do; say "FAIL format replay"; exit 1; end
checks+=1; say "PASS byte-identical format replay"
say checks "format coverage assertions"
exit 0
result: procedure expose checks e
use arg source,want,out,label
signal on syntax name error
got=e~run(source)
if got\=want | e~output\==out then do; say "FAIL" label got want "["e~output"]" "["out"]"; exit 1; end
checks+=1; say "PASS" label
return
error:
say "FAIL" label condition("O")~message
exit 1
bad: procedure expose checks e
use arg source,want
signal on syntax name caught
v=e~run(source)
say "FAIL expected refusal" want; exit 1
caught:
if pos(want,condition("O")~message)=0 then do; say "FAIL wrong refusal" want condition("O")~message; exit 1; end
checks+=1; say "PASS refusal" want
return
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
