/* v0.38 clock: deterministic default, host real opt-in, replay start. */
count=0; failures=0
src='#include <time.h>'||"0a"x||'int main(){time_t t;time_t a=time(&t);time_t b=time(0);return (int)(a==t)+(int)(b-a)+(int)difftime(b,a);}'
/* default deterministic from 0: a=0,t=0,b=1 -> 1+1+1=3, twice identical */
call run src,3,"deterministic default"
call run src,3,"deterministic repeat identical"
/* host start value (replay): a=start */
src2='#include <time.h>'||"0a"x||'int main(){return (int)(time(0)-1798536458L);}'
e=.CEngine~new; e~setClock("deterministic",1798536458)
call check e~run(src2),0,"replay start value"
call check e~clockStart,1798536458,"clockStart reports replay start"
/* clock() deterministic */
src3='#include <time.h>'||"0a"x||'int main(){clock_t a=clock();clock_t b=clock();return (int)((b-a)==1000);}'
call run src3,1,"clock deterministic step"
/* real opt-in: near host epoch, start recorded for replay */
e=.CEngine~new; e~setClock("real")
before=.DateTime~new~ticks
got=e~run('#include <time.h>'||"0a"x||'int main(){return time(0)>0;}')
after=.DateTime~new~ticks
call check got,1,"real clock opt-in runs"
call check (e~clockStart>=before & e~clockStart<=after),1,"real start recorded"
/* replay that real start deterministically */
e2=.CEngine~new; e2~setClock("deterministic",e~clockStart)
call check e2~run('#include <time.h>'||"0a"x||'int main(){time_t a=time(0);time_t b=time(0);return (int)(b-a);}'),1,"replay of real start"
/* bad mode refused by name */
signal on syntax name badMode
e=.CEngine~new; e~setClock("wall")
say "FAIL bad mode accepted"; failures+=1; count+=1
signal off syntax
say count "checks," failures "failures"
exit (failures>0)
badMode:
 count+=1
 if pos("CLOCK:",condition("O")~message)>0 then say "PASS bad mode refused"
 else do; say "FAIL bad mode" condition("O")~message; failures+=1; end
 say count "checks," failures "failures"
 exit (failures>0)
run: procedure expose count failures
 use strict arg src,want,label
 e=.CEngine~new
 signal on syntax name failed
 got=e~run(src)
 call check got,want,label
 return
failed:
 count+=1; failures+=1; say "FAIL" label condition("O")~message; return
check: procedure expose count failures
 use strict arg got,want,label
 count+=1
 if got=want then say "PASS" label
 else do; say "FAIL" label "got" got "want" want; failures+=1; end
 return
::requires "src/CInterpreter.cls"
