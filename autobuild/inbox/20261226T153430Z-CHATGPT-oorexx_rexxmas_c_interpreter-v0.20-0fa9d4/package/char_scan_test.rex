/* Direct-source witnesses for target char type and checked input. */
nl="0a"x
io='#include <stdio.h>'||nl
lib='#include <stdlib.h>'||nl
limits='#include <limits.h>'||nl
o=.directory~new; o["CHAR"]="unsigned"; a=.CDialectAix~new(o)
so=.directory~new; so["CHAR"]="signed"; signed=.CDialectAix~new(so); iso=.CDialect~new; ile=.CDialectIle~new
src=limits||'int main(){char c=255; unsigned char u=255; signed char s=255; return c==255 && u==255 && s==-1 && CHAR_MIN==0 && CHAR_MAX==255;}'
call run a,src,"",1,"AIX unsigned plain char and limits"
call run .CDialectAix~new,src,"",1,"AIX default unsigned char LP64"
mo=.directory~new; mo["MODE"]="32"; call run .CDialectAix~new(mo),src,"",1,"AIX default unsigned char ILP32"
call run signed,'#if defined(__CHAR_UNSIGNED__) || defined(_CHAR_UNSIGNED_) || defined(_CHAR_UNSIGNED) || defined(_CHAR_SIGNED) || defined(__CHAR_SIGNED__)'||nl||'int main(){return 0;}'||nl||'#else'||nl||'int main(){return 1;}'||nl||'#endif',"",1,"Open XL signed override unsigned macros absent"
call run ile,src,"",1,"ILE unsigned plain char and limits"
call run signed,limits||'int main(){char c=255;return c==-1 && CHAR_MIN==-128 && CHAR_MAX==127;}',"",1,"signed AIX plain char"
call run iso,limits||'int main(){char c=255;return c==-1 && CHAR_MIN==-128 && CHAR_MAX==127;}',"",1,"ISO unaffected"
call run a,'#if __CHAR_UNSIGNED__'||nl||'int main(){char a=255;return a+1;}'||nl||'#else'||nl||'int main(){return 0;}'||nl||'#endif',"",256,"AIX unsigned char macro and promotion"
call run a,'int main(){char a[]={255,128,0};char *p=a;return p[0]==255 && p[1]==128;}',"",1,"unsigned character array"
call run a,'int main(){char a[]="ab";char *p=a;p[1]=255;return a[1];}',"",255,"unsigned character string initializer"
call run a,'int main(){char *p="a";return sizeof(*p)==1 && p[0]==97;}',"",1,"unsigned plain string literal type"
call run a,lib||'int main(){char *p;return strtol("123x",&p,10)==123 && *p==120;}',"",1,"strtol char double pointer"
call run a,io||'int main(){char a[2];return fgets(a,2,stdin)==a && a[0]==255;}','ff'x,1,"fgets unsigned character result"
call run signed,io||'int main(){char a[2];return fgets(a,2,stdin)==a && a[0]==-1;}','ff'x,1,"fgets signed character result"
call run a,lib||'int main(){char *p=malloc(2);p[0]=255;int x=p[0];free(p);return x;}',"",255,"heap unsigned plain char representation"
call reject a,'int main(){unsigned char a=1;char *p=&a;return *p;}',"","TYPE","plain char distinct from unsigned char"
r=.CWorkerRecipe~create('int main(int argc,char **argv){return argc==1 && argv[0][0]==255;}',a);r["argv"]=.array~of("ff"x)
c=.CWorkerRecipe~run(r,a)
call ck c["status"]=="RETURN" & c["result"]=1,"argv target character type"
f=.CRecordingEnvelope~freeze(c); call ck .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(f)["recipe"],.CDialectAix~new(o)))==f,"unsigned char profile cold replay"
call run iso,io||'int main(){int x,y;return scanf("%d %d",&x,&y)==2 && x==-12 && y==34 && getchar()==33;}'," -12 34!",1,"scanf numeric and shared cursor"
call run iso,io||'int main(){int x=99;return scanf("%d",&x)==0 && x==99 && getchar()==120;}',"x",1,"matching failure leaves input and destination"
call run iso,io||'int main(){int x=99;return scanf("%d",&x)==EOF && x==99 && feof(stdin);}',"",1,"EOF before first assignment"
call run iso,io||'int main(){int x=0,y=99;return scanf("%d %d",&x,&y)==1 && x==7 && y==99 && feof(stdin);}',"7",1,"partial assignments survive EOF"
call run iso,io||'int main(){char s[4];return scanf("%3s",s)==1 && s[0]==97 && s[2]==99 && s[3]==0 && getchar()==100;}',"abcd",1,"bounded string terminator and remaining input"
call run iso,io||'int main(){char c[3];c[2]=99;return scanf("%2c",c)==1 && c[0]==32 && c[1]==97 && c[2]==99;}',' a',1,"character conversion no whitespace skip or terminator"
call run iso,io||'int main(){char c[3];return sscanf("abc","%3c",c)==1 && c[2]==99;}',"",1,"sscanf fixed byte count"
call run iso,io||'int main(){int a,b;return sscanf("071 0x2a","%i %i",&a,&b)==2 && a==57 && b==42;}',"",1,"autodetected octal and hexadecimal"
call run iso,io||'int main(){unsigned int a,b,c;return sscanf("ff 71 -1","%x %o %u",&a,&b,&c)==3 && a==255 && b==57 && c==4294967295U;}',"",1,"unsigned numeric conversions"
call run iso,io||'int main(){signed char a;unsigned short b;long c;long long d;return sscanf("-128 65535 -123 9223372036854775807","%hhd %hu %ld %lld",&a,&b,&c,&d)==4 && a==-128 && b==65535 && c==-123 && d==9223372036854775807LL;}',"",1,"length modifiers"
call run iso,io||'int main(){int a;return sscanf("skip:12%","%*4s:%2d%%",&a)==1 && a==12;}',"",1,"suppression width literal and percent"
call run iso,io||'int main(){int x;return sscanf("1234","%2d",&x)==1 && x==12;}',"",1,"numeric field width"
call run iso,io||'int main(){int x=99;return sscanf("x","%d",&x)==0 && x==99;}',"",1,"sscanf matching failure"
call run iso,io||'int main(){int x;return sscanf("","%d",&x)==EOF;}',"",1,"sscanf input failure"
call run a,io||'int main(){char c;return scanf("%c",&c)==1 && c==255;}','ff'x,1,"AIX unsigned character scan"
call reject iso,io||'int main(){char a[4];return scanf("%s",a);}',"abcdef","SEC_UNBOUNDED_INPUT","unbounded string refused"
call reject iso,io||'int main(){char a[2];return scanf("%3s",a);}',"abc","UB_BOUNDS","bounded format still checked against allocation"
call reject iso,io||'int main(){char *p="abc";return scanf("%2s",p);}',"ab","UB_READONLY","read-only scan destination"
call reject iso,io||'int main(){int x;return sscanf("1","%ld",&x);}',"","UB_FORMAT","wrong pointer type"
call reject iso,io||'int main(){return scanf("%d");}',"1","UB_FORMAT","missing pointer argument"
call reject iso,io||'int main(){int *p=0;return scanf("%d",p);}',"1","UB_NULL","NULL typed destination"
call reject iso,io||'int main(){int x;return sscanf("2147483648","%d",&x);}',"","UB_CONVERSION_RANGE","integer scan overflow"
call reject iso,io||'int main(){signed char x;return sscanf("-129","%hhd",&x);}',"","UB_CONVERSION_RANGE","narrow integer scan overflow"
call reject iso,io||'int main(){int x;return sscanf("","%n",&x);}',"","SEC_FORMAT_N","write count security policy"
call reject iso,io||'int main(){int x;return sscanf("1","%0d",&x);}',"","UB_FORMAT","zero field width"
call reject iso,io||'int main(){char f[4];int x;fgets(f,4,stdin);return sscanf("1",f,&x);}',"%d","SEC_TAINT","input-controlled format refused"
call run iso,io||'int main(){char a[5];return scanf("%4[a-z]",a)==1 && a[0]==97 && a[3]==0 && getchar()==49;}',"abc1",1,"scanset range and cursor"
call run iso,io||'int main(){char a[5];return sscanf(" a:b","%4[^:]",a)==1 && a[0]==32 && a[1]==97 && a[2]==0;}',"",1,"negated scanset does not skip whitespace"
call run iso,io||'int main(){char a[4];return sscanf("]x","%3[]x]",a)==1 && a[0]==93 && a[1]==120;}',"",1,"literal closing bracket in scanset"
call reject iso,io||'int main(){char a[4];return scanf("%[a-z]",a);}',"abc","SEC_UNBOUNDED_INPUT","unbounded scanset refused"
call reject iso,io||'int main(){char a[3];return scanf("%3[a-z]",a);}',"abc","UB_BOUNDS","scanset terminator checked"
call reject iso,io||'int main(){char a[4];return scanf("%3[a-z",a);}',"abc","UB_FORMAT","unterminated scanset refused"
call reject iso,io||'int main(){char a[4]="abc";return sscanf(a,"%3s",a);}',"","UB_OVERLAP","overlapping sscanf source and destination refused"
r=.CWorkerRecipe~create(io||'int send(int n);int main(){int x;scanf("%d",&x);return send(x);}')
r["input"]="42"
r["dummies"]=.array~of(.array~of("send",1,.array~of(.array~of(0,.array~new))))
r["sinks"]=.array~of(.array~of("send",1,"external"))
c=.CWorkerRecipe~run(r)
call ck c["status"]=="REFUSE" & pos("SEC_TAINT",c["result"])>0,"scanf taint reaches numeric sink"
call ck c["stream"]["offset"]=2,"scanf cursor captured"
f=.CRecordingEnvelope~freeze(c)
call ck .CRecordingEnvelope~freeze(.CWorkerRecipe~run(.CRecordingEnvelope~load(f)["recipe"]))==f,"scanf evidence cold replay"
say "CHAR_SCAN_FINGERPRINT" right(strip(f),64)
exit 0
::routine run
 use strict arg f,source,input,expected,msg
 r=.CWorkerRecipe~create(source,f);r["input"]=input;c=.CWorkerRecipe~run(r,f)
 if c["status"]\=="RETURN" | c["result"]\=expected then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="RETURN" & c["result"]=expected,msg
::routine reject
 use strict arg f,source,input,reason,msg
 r=.CWorkerRecipe~create(source,f);r["input"]=input;c=.CWorkerRecipe~run(r,f)
 if c["status"]\=="REFUSE" | pos(reason||":",c["result"])=0 then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="REFUSE" & pos(reason||":",c["result"])>0,msg
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CDialectAix.cls"
::requires "CDialectIle.cls"
