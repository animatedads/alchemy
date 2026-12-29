/* v0.39 struct tm: gmtime/localtime (UTC), mktime, asctime, ctime,
   strftime. Expected values checked against gcc with TZ=UTC. */
count=0; failures=0
nl="0a"x
src='#include <time.h>'||nl||'#include <stdio.h>'||nl||'int main(){time_t t=1798536458L;struct tm *g=gmtime(&t);printf("%d-%02d-%02d %02d:%02d:%02d %d %d",g->tm_year+1900,g->tm_mon+1,g->tm_mday,g->tm_hour,g->tm_min,g->tm_sec,g->tm_wday,g->tm_yday);return 0;}'
call out src,"2026-12-29 09:27:38 2 362","gmtime fields"
src='#include <time.h>'||nl||'#include <stdio.h>'||nl||'int main(){time_t t=0;printf("%s",asctime(gmtime(&t)));time_t n=-1;printf("%s",ctime(&n));return 0;}'
call out src,"Thu Jan  1 00:00:00 1970"||nl||"Wed Dec 31 23:59:59 1969"||nl,"asctime epoch and ctime negative"
src='#include <time.h>'||nl||'#include <stdio.h>'||nl||'#include <string.h>'||nl||'int main(){time_t t=951782400L;struct tm *g=localtime(&t);char b[64];size_t n=strftime(b,sizeof b,"%Y-%m-%d %A %j %G-W%V-%u",g);printf("%zu %s %d",n,b,(int)strlen(b));return 0;}'
call out src,"33 2000-02-29 Tuesday 060 2000-W09-2 33","leap day localtime strftime ISO week"
src='#include <time.h>'||nl||'#include <stdio.h>'||nl||'int main(){struct tm m={0};m.tm_year=126;m.tm_mon=11;m.tm_mday=29;m.tm_hour=9;m.tm_min=27;m.tm_sec=38;m.tm_isdst=-1;time_t t=mktime(&m);printf("%ld %d %d %d",(long)t,m.tm_wday,m.tm_yday,m.tm_isdst);return 0;}'
call out src,"1798536458 2 362 0","mktime round trip writes wday yday isdst"
src='#include <time.h>'||nl||'#include <stdio.h>'||nl||'int main(){struct tm m={0};m.tm_year=126;m.tm_mon=0;m.tm_mday=40;time_t t=mktime(&m);printf("%d-%02d-%02d %ld",m.tm_year+1900,m.tm_mon+1,m.tm_mday,(long)t);return 0;}'
call out src,"2026-02-09 1770595200","mktime normalises day overflow"
src='#include <time.h>'||nl||'#include <stdio.h>'||nl||'int main(){time_t a=0,b=86400;struct tm *g=gmtime(&a);int y=g->tm_year;g=gmtime(&b);printf("%d %d %d",y,g->tm_year,g->tm_mday);return 0;}'
call out src,"70 70 2","static tm overwritten by next call"
src='#include <time.h>'||nl||'#include <stdio.h>'||nl||'int main(){time_t t=1798536458L;char b[8];size_t n=strftime(b,sizeof b,"%Y-%m-%d",gmtime(&t));char c[64];strftime(c,sizeof c,"%-d %_d %e %p %I %s %z %Z %%",gmtime(&t));printf("%zu %s",n,c);return 0;}'
call out src,"0 29 29 29 AM 09 1798536458 +0000 UTC %","strftime too small returns 0, flags and epoch"
src='#include <time.h>'||nl||'int main(){time_t t=0;struct tm *g=gmtime(&t);g->tm_mon=12;char b[64];return (int)strftime(b,sizeof b,"%B",g);}'
call bad src,"RANGE:","strftime month out of range refused"
src='#include <time.h>'||nl||'int main(){return gmtime(0)!=0;}'
call bad src,"UB_NULL:","gmtime null refused"
src='int strlen(char *);int main(){char *p="hello";return (int)strlen(p)-5;}'
call val src,0,"declared strlen links to model (00025)"
src='int main(){void *r=(void*)1024;if(!r)return 1;char *c=(char*)1024;c+=2;return (int)((unsigned long)c-1026);}'
call val src,0,"integer-made pointer arithmetic and cast back"
src='int main(){int *p=(int*)1024;return *p;}'
call bad src,"UB_INTPTR:","dereference of integer-made pointer refused"
src='int main(){void *r=1024;return r!=0;}'
call bad src,"TYPE: pointer requires pointer or zero","implicit integer to pointer refused"
say count "checks," failures "failures"
exit (failures>0)
out: procedure expose count failures
 use strict arg src,want,label
 e=.CEngine~new
 signal on syntax name failed
 e~run(src)
 call check e~output,want,label
 return
val: procedure expose count failures
 use strict arg src,want,label
 e=.CEngine~new
 signal on syntax name failed
 call check e~run(src),want,label
 return
bad: procedure expose count failures
 use strict arg src,want,label
 e=.CEngine~new
 signal on syntax name refused
 e~run(src)
 count+=1; failures+=1; say "FAIL" label "accepted"
 return
refused:
 count+=1
 if pos(want,condition("O")~message)>0 then say "PASS" label
 else do; say "FAIL" label condition("O")~message; failures+=1; end
 return
failed:
 count+=1; failures+=1; say "FAIL" label condition("O")~message; return
check: procedure expose count failures
 use strict arg got,want,label
 count+=1
 if got==want then say "PASS" label
 else do; say "FAIL" label "got" got "want" want; failures+=1; end
 return
::requires "src/CInterpreter.cls"
