/* v0.45 tests. Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT,
   v0.36 Claude (Fable 5.2), v0.37+ Muse. No external compiler is
   invoked. The missing-library batch: the full math catalogue in
   double/float/long double form, classification, the string/memory,
   div, rand, environment, exit, multibyte, wide, signal, fenv,
   locale and reentrant-time families, stderr and pushback, the
   v*printf/v*scanf and wide format forms, and the POSIX/GNU names
   served only in the named GNU flavour. The C locale is the only
   locale; nonfinite values are not modelled, so domain errors and
   overflow refuse by name instead of inventing NaN or infinity. */
nl="0a"x
.local~checks=0
math='#include <math.h>'||nl
stdio='#include <stdio.h>'||nl
stdlib='#include <stdlib.h>'||nl
string='#include <string.h>'||nl
wchar='#include <wchar.h>'||nl

/* math: exact families */
call run math||'int main(){int e;double f=frexp(12.0,&e);double ip;double fr=modf(-2.75,&ip);return e==4 && f==0.75 && ip==-2.0 && fr==-0.75 && frexp(0.0,&e)==0.0 && e==0;}',1,"frexp and modf decomposition"
call run math||'int main(){return fabs(-3.5)==3.5 && floor(-1.5)==-2.0 && ceil(-1.5)==-1.0 && trunc(-1.5)==-1.0 && round(2.5)==3.0 && round(-2.5)==-3.0 && nearbyint(2.5)==2.0 && rint(3.5)==4.0 && lrint(2.5)==2 && llround(-2.5)==-3 && lround(2.5)==3;}',1,"rounding family, ties as C specifies"
call run math||'int main(){return fmod(-5.5,2.0)==-1.5 && remainder(5.5,2.0)==-0.5 && fdim(5.0,3.0)==2.0 && fdim(3.0,5.0)==0.0 && fmax(1.0,2.0)==2.0 && fmin(1.0,2.0)==1.0 && copysign(3.0,-1.0)==-3.0 && scalbn(1.5,3)==12.0 && ldexp(1.5,-1)==0.75 && scalbln(1.0,10L)==1024.0;}',1,"fmod remainder fdim fmax fmin copysign scaling"
call run math||'int main(){double n=nextafter(1.0,2.0);return n>1.0 && nextafter(n,0.0)==1.0 && ilogb(8.0)==3 && ilogb(0.0)==FP_ILOGB0 && logb(8.0)==3.0 && hypot(3.0,4.0)==5.0;}',1,"nextafter ilogb logb hypot"
call run math||'int main(){return pow(2.0,10.0)==1024.0 && pow(0.0,0.0)==1.0 && pow(-2.0,3.0)==-8.0 && fabs(pow(2.0,0.5)-1.4142135623730951)<1e-15;}',1,"pow exact for integer exponents"
call run math||'int main(){return fabs(sin(1.0)-0.8414709848078965)<1e-15 && fabs(cos(1.0)-0.5403023058681397)<1e-15 && fabs(tan(1.0)-1.5574077246549023)<1e-14 && fabs(atan2(1.0,1.0)-0.7853981633974483)<1e-15 && fabs(asin(1.0)-1.5707963267948966)<1e-15 && fabs(acos(1.0))<1e-15;}',1,"trigonometric values"
call run math||'int main(){return fabs(exp(1.0)-2.718281828459045)<1e-15 && fabs(log(exp(2.0))-2.0)<1e-14 && fabs(exp2(10.0)-1024.0)<1e-12 && fabs(log2(1024.0)-10.0)<1e-14 && fabs(log10(1000.0)-3.0)<1e-14 && expm1(0.0)==0.0 && log1p(0.0)==0.0 && fabs(cbrt(27.0)-3.0)<1e-14 && fabs(cbrt(-8.0)+2.0)<1e-14;}',1,"exponential and logarithm family"
call run math||'int main(){return fabs(sinh(1.0)-1.1752011936438014)<1e-15 && fabs(cosh(1.0)-1.5430806348152437)<1e-15 && fabs(tanh(1.0)-0.7615941559557649)<1e-15 && acosh(1.0)==0.0 && atanh(0.0)==0.0 && asinh(0.0)==0.0 && fabs(sqrt(2.0)-1.4142135623730951)<1e-15;}',1,"hyperbolic family and sqrt"
call run math||'int main(){return fabsf(-1.5f)==1.5f && floorl(1.5L)==1.0L && fabs(sqrtf(2.0f)-1.4142135)<1e-6 && powf(2.0f,3.0f)==8.0f && lrintf(2.5f)==2;}',1,"float and long double math forms"
call run math||'int main(){return signbit(-0.0)!=0 && signbit(1.0)==0 && isnan(1.0)==0 && isinf(1.0)==0 && isfinite(1.0)==1 && isnormal(1.0)==1 && isnormal(0.0)==0 && fpclassify(0.0)==FP_ZERO && fpclassify(1.0)==FP_NORMAL && fpclassify(1e-320)==FP_SUBNORMAL;}',1,"classification macros"
call bad math||'int main(){return sqrt(-1.0)>0;}',"FLOAT_DOMAIN","sqrt domain refuses by name"
call bad math||'int main(){return log(0.0)>0;}',"FLOAT_DOMAIN","log pole refuses by name"
call bad math||'int main(){return pow(-1.0,0.5)>0;}',"FLOAT_DOMAIN","pow negative base refuses by name"
call bad math||'int main(){return asin(2.0)>0;}',"FLOAT_DOMAIN","asin domain refuses by name"
call bad math||'int main(){return exp(10000.0)>0;}',"FLOAT_RANGE","exp overflow refuses by name"

/* string and memory extras */
call run string||'int main(){char b[32];strcpy(b,"hello");strncat(b," world!",5);return strcmp(b,"hello worl")==0 && memchr("abc",99,3)!=0 && memchr("abc",122,3)==0 && strpbrk("hello","ol")!=0 && strcoll("a","b")<0;}',1,"strncat memchr strpbrk strcoll"
call run string||'int main(){char b[32];strcpy(b,"one,two,,three");char *a=strtok(b,",");char *c=strtok(0,",");char *d=strtok(0,",");return strcmp(a,"one")==0 && strcmp(c,"two")==0 && strcmp(d,"three")==0 && strtok(0,",")==0;}',1,"strtok tokenisation"
call run string||'int main(){char b[8];int n=strxfrm(b,"hello",8);char c[4];int m=strxfrm(c,"hello",4);return n==5 && strcmp(b,"hello")==0 && m==5 && strcmp(c,"hel")==0;}',1,"strxfrm C locale copy"
call run string||'#include <errno.h>'||nl||'int main(){return strcmp(strerror(ENOENT),"No such file or directory")==0 && strcmp(strerror(0),"Success")==0;}',1,"strerror text"
call runGnu string||'int main(){char b[32];char *e=stpcpy(b,"hi");return e==b+2 && strnlen("abcdef",3)==3 && strcasecmp("AbC","aBc")==0 && strncasecmp("abcd","ABCE",3)==0 && index("abc",98)!=0 && rindex("abcb",98)[-1]==99 && memrchr("abcb",98,4)!=0 && strcasestr("Hello","ELL")!=0;}',1,"GNU string forms in the GNU flavour"
call bad string||'int main(){return strnlen("abc",3);}',"DIALECT","POSIX name refused in the ISO flavour"
call runGnu string||stdlib||'int main(){char b[8];bzero(b,8);char c[8];bcopy("xyz",c,4);char *d=strndup("hello",3);int ok=b[0]==0 && strcmp(c,"xyz")==0 && strcmp(d,"hel")==0 && bcmp("ab","ab",2)==0;free(d);return ok;}',1,"GNU bzero bcopy strndup bcmp"
call runGnu string||'int main(){char b[32];strcpy(b,"a,b");char *save;char *a=strtok_r(b,",",&save);char *c=strtok_r(0,",",&save);return strcmp(a,"a")==0 && strcmp(c,"b")==0;}',1,"strtok_r with save pointer"

/* div, rand, environment, exit */
call run stdlib||'int main(){div_t d=div(-7,2);ldiv_t e=ldiv(7,-2);lldiv_t f=lldiv(-7LL,2LL);return d.quot==-3 && d.rem==-1 && e.quot==-3 && e.rem==1 && f.quot==-3 && f.rem==-1;}',1,"div ldiv lldiv truncate toward zero"
call run '#include <inttypes.h>'||nl||'int main(){imaxdiv_t d=imaxdiv(-7,2);return d.quot==-3 && d.rem==-1 && imaxabs(-5)==5 && strtoimax("42x",0,10)==42 && strtoumax("42",0,10)==42;}',1,"imaxdiv imaxabs strtoimax"
call run stdlib||'int main(){srand(1);int a=rand();int b=rand();srand(1);return a==1804289383 && a==rand() && b==rand() && RAND_MAX==2147483647;}',1,"glibc rand sequence, reseeded identical"
call runGnu stdlib||'int main(){srandom(1);return random()==1804289383;}',1,"random shares the glibc generator"
call run stdlib||'int main(){return getenv("REXXMAS_NO_SUCH")==0;}',1,"environment starts empty"
call runGnu stdlib||string||'int main(){setenv("K","v1",1);setenv("K","v2",0);int ok=strcmp(getenv("K"),"v1")==0;setenv("K","v2",1);ok=ok && strcmp(getenv("K"),"v2")==0;unsetenv("K");ok=ok && getenv("K")==0;setenv("A","1",1);clearenv();return ok && getenv("A")==0;}',1,"setenv unsetenv clearenv"
call runOut stdlib||stdio||'int seen;void a(void){puts("a");}void b(void){puts("b");}int main(){atexit(a);atexit(b);return 7;}',"",7,"b"||nl||"a"||nl,"","atexit handlers run LIFO after main returns"
call runOut stdlib||stdio||'void a(void){puts("a");}int main(){atexit(a);exit(5);}',"",5,"a"||nl,"","exit runs atexit handlers and keeps its status"
call runOut stdlib||stdio||'void a(void){puts("a");}void q(void){puts("q");}int main(){atexit(a);at_quick_exit(q);quick_exit(4);}',"",4,"q"||nl,"","quick_exit runs only quick handlers"
call runOut stdlib||stdio||'void a(void){puts("a");}int main(){atexit(a);_Exit(3);}',"",3,"","","_Exit runs no handlers"
call bad stdlib||'int main(){abort();return 0;}',"ABORT","abort refuses by name"
call run stdlib||'int main(){void *p=aligned_alloc(16,32);int ok=p!=0;free(p);return ok;}',1,"aligned_alloc"
call runGnu stdlib||'int main(){void *p=0;int r=posix_memalign(&p,16,32);int ok=r==0 && p!=0;free(p);char *q=reallocarray(0,4,8);ok=ok && q!=0;free(q);return ok && reallocarray(0,(size_t)-1,2)==0;}',1,"posix_memalign and reallocarray overflow"

/* assert, headers, locale, fenv, signal */
call run '#include <assert.h>'||nl||'int main(){assert(1==1);return 2;}',2,"assert passes"
call bad '#include <assert.h>'||nl||'int main(){assert(1==2);return 0;}',"ASSERT","assert failure refuses by name"
call run '#define NDEBUG 1'||nl||'#include <assert.h>'||nl||'int main(){assert(1==2);return 3;}',3,"NDEBUG assert is a no-op"
call run '#include <errno.h>'||nl||'#include <stdlib.h>'||nl||'#include <stdio.h>'||nl||'int main(){return EINVAL==22 && EDOM==33 && EXIT_SUCCESS==0 && EXIT_FAILURE==1 && BUFSIZ==8192 && EOF==-1;}',1,"header constants"
call run '#include <inttypes.h>'||nl||'#include <stdio.h>'||nl||'#include <string.h>'||nl||'int main(){char b[32];sprintf(b,"%" PRId64 " %" PRIu32,INT64_C(-5),7U);return strcmp(b,"-5 7")==0;}',1,"inttypes format macros"
call run '#include <iso646.h>'||nl||'int main(){return (1 and 1) and not 0 and (1 bitor 2)==3;}',1,"iso646 alternative tokens"
call run '#include <stddef.h>'||nl||'int main(){return sizeof(max_align_t)==32;}',1,"max_align_t layout"
call run '#include <locale.h>'||nl||'#include <string.h>'||nl||'int main(){struct lconv *lc=localeconv();return strcmp(setlocale(LC_ALL,"C"),"C")==0 && setlocale(LC_ALL,"xx_YY")==0 && lc->decimal_point[0]==46 && lc->frac_digits==127;}',1,"C locale only, localeconv"
call run '#include <fenv.h>'||nl||'int main(){fexcept_t f;feraiseexcept(FE_INVALID|FE_OVERFLOW);int seen=fetestexcept(FE_ALL_EXCEPT);fegetexceptflag(&f,FE_INVALID);feclearexcept(FE_ALL_EXCEPT);int cleared=fetestexcept(FE_ALL_EXCEPT);fesetexceptflag(&f,FE_INVALID);return fegetround()==FE_TONEAREST && fesetround(FE_TONEAREST)==0 && fesetround(FE_UPWARD)!=0 && seen==(FE_INVALID|FE_OVERFLOW) && cleared==0 && fetestexcept(FE_ALL_EXCEPT)==FE_INVALID;}',1,"fenv flags, directed rounding refused"
call run '#include <fenv.h>'||nl||'int main(){fenv_t e;feraiseexcept(FE_DIVBYZERO);feholdexcept(&e);int held=fetestexcept(FE_ALL_EXCEPT);feraiseexcept(FE_INEXACT);feupdateenv(&e);return held==0 && fetestexcept(FE_ALL_EXCEPT)==(FE_DIVBYZERO|FE_INEXACT);}',1,"feholdexcept and feupdateenv"
call run '#include <signal.h>'||nl||'int hits;void h(int s){hits+=s;}int main(){signal(SIGINT,h);raise(SIGINT);signal(SIGTERM,SIG_IGN);raise(SIGTERM);return hits==2 && SIGINT==2;}',1,"signal handler and SIG_IGN"
call bad '#include <signal.h>'||nl||'int main(){raise(SIGTERM);return 0;}',"SIGNAL","default signal action refuses by name"

/* multibyte and wide */
call run stdlib||wchar||'int main(){wchar_t w;char b[4];return mblen("a",1)==1 && mblen("",1)==0 && mbtowc(&w,"a",1)==1 && w==97 && wctomb(b,98)==1 && b[0]==98 && btowc(65)==65 && btowc(-1)==WEOF && wctob(66)==66;}',1,"multibyte C locale conversions"
call run stdlib||wchar||'int main(){wchar_t w[8];char b[8];int n=mbstowcs(w,"hi",8);int m=wcstombs(b,w,8);return n==2 && w[0]==104 && w[2]==0 && m==2 && strcmp(b,"hi")==0;}',1,"mbstowcs and wcstombs"
call run wchar||'int main(){wchar_t w;char b[4];mbstate_t st;return mbrlen("a",1,&st)==1 && mbrtowc(&w,"b",1,&st)==1 && w==98 && wcrtomb(b,99,&st)==1 && b[0]==99;}',1,"restartable multibyte conversions"
call run '#include <uchar.h>'||nl||'int main(){char16_t a;char32_t c;char b[4];mbstate_t st;return mbrtoc16(&a,"x",1,&st)==1 && a==120 && c16rtomb(b,a,&st)==1 && b[0]==120 && mbrtoc32(&c,"y",1,&st)==1 && c==121 && c32rtomb(b,c,&st)==1 && b[0]==121;}',1,"char16 and char32 conversions"
call run wchar||'int main(){wchar_t w[16];wcscpy(w,L"hi");wcscat(w,L"!");wchar_t v[16];wcsncpy(v,L"abcd",2);return wcslen(w)==3 && wcscmp(w,L"hi!")==0 && wcsncmp(w,L"hi?",2)==0 && v[0]==97 && v[1]==98 && wcschr(w,33)!=0 && wcsrchr(w,104)==w && wcsstr(w,L"i!")!=0 && wcspbrk(w,L"!")!=0 && wcsspn(w,L"hi")==2 && wcscspn(w,L"!")==2;}',1,"wide string family"
call run wchar||'int main(){wchar_t w[8];wmemset(w,65,3);w[3]=0;wchar_t v[8];wmemcpy(v,w,4);wmemmove(w+1,w,3);return wmemcmp(v,L"AAA",3)==0 && wmemchr(v,65,3)==v && w[1]==65;}',1,"wide memory family"
call run wchar||'int main(){wchar_t *e;long v=wcstol(L"42x",&e,10);int x=*e;double d=wcstod(L"2.5y",&e);return v==42 && x==120 && d==2.5 && *e==121;}',1,"wide numeric conversions with end pointer"
call run '#include <wctype.h>'||nl||'int main(){return iswalpha(65) && iswdigit(53) && !iswalpha(53) && towlower(65)==97 && towupper(97)==65 && towlower(0x100)==0x100;}',1,"wide classification and case"
call runIn wchar||stdio||'int main(){wint_t c=getwchar();putwchar(c);fputws(L"!",stdout);return c==104;}',"hi",1,"h!","","getwchar putwchar fputws"
call runIn wchar||stdio||'int main(){wchar_t w[8];if(!fgetws(w,8,stdin))return 0;ungetwc(120,stdin);return wcslen(w)==3 && getwchar()==120;}',"ab"||nl,1,"","","fgetws and ungetwc pushback"

/* stdio extras: stderr, pushback, positions, remove/rename/tmpfile */
call runOut stdio||'int main(){fputs("err",stderr);fprintf(stderr," %d",7);fputc(33,stderr);return 3;}',"",3,"","err 7!","stderr stream"
call runOut stdio||'#include <errno.h>'||nl||'#include <string.h>'||nl||'int main(){errno=ENOENT;perror("ctx");return 0;}',"",0,"","ctx: No such file or directory"||nl,"perror to stderr"
call runIn stdio||'int main(){ungetc(120,stdin);int a=getchar();int b=getchar();return a==120 && b==97;}',"a",1,"","","ungetc pushback before stdin"
call runIn stdio||'int main(){char b[8];ungetc(120,stdin);fgets(b,8,stdin);return b[0]==120 && b[1]==97;}',"a"||nl,1,"","","pushback visible to fgets"
call runIn stdio||'int main(){int x;ungetc(53,stdin);return scanf("%d",&x)==1 && x==53;}',"3",1,"","","pushback visible to scanf"
call run stdio||'int main(){FILE *f=tmpfile();fputs("hello",f);fpos_t pos;fgetpos(f,&pos);rewind(f);char b[8];fgets(b,8,f);fsetpos(f,&pos);return b[0]==104 && ftell(f)==5 && fflush(0)==0 && setvbuf(f,0,_IONBF,0)==0;}',1,"tmpfile fgetpos fsetpos fflush setvbuf"
call runFiles stdio||'int main(){if(rename("in","moved")!=0)return 0;FILE *f=fopen("moved","r");char b[8];fgets(b,8,f);fclose(f);return b[0]==97 && remove("moved")==0 && fopen("moved","r")==0;}',.array~of(.array~of("in","abc")),1,"rename and remove virtual files"
call runGnuIn stdio||stdlib||string||'int main(){char *line=0;size_t n=0;ssize_t got=getline(&line,&n,stdin);int ok=got==3 && line[0]==97 && line[2]==10;free(line);return ok;}',"ab"||nl,1,"getline over stdin"

/* variadic and wide format forms */
call runOut stdio||'#include <stdarg.h>'||nl||'int wrap(const char *f,...){va_list ap;va_start(ap,f);int n=vprintf(f,ap);va_end(ap);return n;}int main(){return wrap("%d",42)==2;}',"",1,"42","","vprintf through va_list"
call runOut stdio||'#include <stdarg.h>'||nl||'int wrap(char *b,const char *f,...){va_list ap;va_start(ap,f);int n=vsnprintf(b,8,f,ap);va_end(ap);return n;}int main(){char b[8];int n=wrap(b,"%s-%d","xy",7);puts(b);return n==4;}',"",1,"xy-7"||nl,"","vsnprintf through va_list"
call runIn stdio||'#include <stdarg.h>'||nl||'int wrap(const char *f,...){va_list ap;va_start(ap,f);int n=vscanf(f,ap);va_end(ap);return n;}int main(){int x;return wrap("%d",&x)==1 && x==42;}',"42",1,"","","vscanf through va_list"
call run stdio||wchar||'int main(){wchar_t w[16];int n=swprintf(w,16,L"%d-%ls",42,L"ok");return n==5 && wcscmp(w,L"42-ok")==0;}',1,"swprintf wide format"
call runOut stdio||'int main(){printf("%ls %lc",L"hi",33);return 0;}',"",0,"hi !","","printf wide conversions"
call runGnuOut stdio||stdlib||string||'int main(){char *s=0;int n=asprintf(&s,"%d",42);int ok=n==2 && strcmp(s,"42")==0;free(s);dprintf(2,"d");return ok;}',1,"","d","asprintf and dprintf"
call runFiles stdio||'int main(){FILE *f=fopen("in","r");int x;int n=fscanf(f,"%d",&x);fclose(f);return n==1 && x==42;}',.array~of(.array~of("in","42")),1,"fscanf over a virtual file"

/* reentrant time and timespec */
call runGnu '#include <time.h>'||nl||'int main(){time_t t=0;struct tm tm;char b[32];gmtime_r(&t,&tm);ctime_r(&t,b);struct timespec ts;clock_gettime(0,&ts);return tm.tm_year==70 && tm.tm_mday==1 && b[0]==84 && ts.tv_nsec==0;}',1,"gmtime_r ctime_r clock_gettime"
call run '#include <time.h>'||nl||'int main(){struct timespec ts;return timespec_get(&ts,TIME_UTC)==TIME_UTC && ts.tv_nsec==0 && timespec_get(&ts,99)==0;}',1,"timespec_get"

say .local~checks "v0.45 checks, 0 failures"
exit 0
::routine run
 use strict arg source,expected,msg
 call runOut source,"",expected,"","",msg
::routine runIn
 use strict arg source,input,expected,out,err,msg
 call runOut source,input,expected,out,err,msg
::routine runGnu
 use strict arg source,expected,msg
 call runDialect .CDialectGnu~new,source,"",expected,"","",msg
::routine runGnuIn
 use strict arg source,input,expected,msg
 call runDialect .CDialectGnu~new,source,input,expected,"","",msg
::routine runGnuOut
 use strict arg source,expected,out,err,msg
 call runDialect .CDialectGnu~new,source,"",expected,out,err,msg
::routine runOut
 use strict arg source,input,expected,out,err,msg
 call runDialect .CDialect~new,source,input,expected,out,err,msg
::routine runDialect
 use strict arg dialect,source,input,expected,out,err,msg
 e=.CEngine~new; e~dialect=dialect; e~input=input
 signal on syntax name runbad
 result=e~run(source)
 signal off syntax
 if result\=expected | e~output\==out | e~errorOutput\==err then
   say "DETAIL" msg "result" result "out" c2x(e~output) "err" c2x(e~errorOutput)
 call ck result=expected & e~output==out & e~errorOutput==err,msg
 return
 runbad:
 say "DETAIL" msg condition("O")~message
 call ck 0,msg
 return
::routine runFiles
 use strict arg source,files,expected,msg
 e=.CEngine~new; e~setFiles(files)
 signal on syntax name filesbad
 result=e~run(source)
 signal off syntax
 if result\=expected then say "DETAIL" msg "result" result
 call ck result=expected,msg
 return
 filesbad:
 say "DETAIL" msg condition("O")~message
 call ck 0,msg
 return
::routine bad
 use strict arg source,reason,msg
 e=.CEngine~new
 signal on syntax name badok
 e~run(source)
 call ck 0,msg
 return
 badok:
 c=condition("O")
 if pos(reason,c~message)=0 then say "DETAIL" msg c~message
 call ck pos(reason,c~message)>0,msg
 return
::routine ck
 use strict arg ok,msg
 .local~checks+=1
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CDialectGnu.cls"
