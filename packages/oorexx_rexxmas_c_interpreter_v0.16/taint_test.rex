/* Input-dependent data reaches a fake sink; no command execution. */
e=.CEngine~new
e~input="A"
e~registerDummy("execute",1,0)
e~registerSink("execute",1,"command")
src='#include <stdio.h>'||"0a"x||'#include <string.h>'||"0a"x||'int execute(char *p); int main(){char a[2]; char b[2]; a[0]=getchar()+1; a[1]=0; memcpy(b,a,2); return execute(b);}'
d=.CDebugSession~new(src,e)
call check d~finish=="REFUSE","tainted copied buffer rejected"
call check pos("SEC_TAINT:",d~result)>0,"taint diagnostic"
call check e~calls~items=0,"dummy never invoked"
ev=e~auditEvents[e~auditEvents~items]
call check ev[3]=="SECURITY","sink finding journaled"
call check ev[7]=="stdin","origin stdin preserved"
say ev[4] ev[7] ev[8]
src='int execute(char *p); int main(){char a[]="safe"; return execute(a);}'
d=.CDebugSession~new(src,e)
call check d~finish=="RETURN","constant string accepted"
call check d~result=0,"dummy result"
call check e~calls~items=1,"dummy invoked once"
src='#include <stdio.h>'||"0a"x||'int main(){char a[2]; a[0]=getchar(); a[1]=0; printf(a); return 0;}'
d=.CDebugSession~new(src,e)
call check d~finish=="REFUSE","tainted printf format rejected"
call check pos("SEC_TAINT:",d~result)>0,"format taint diagnostic"
src='#include <stdio.h>'||"0a"x||'int main(){int n=0; printf("%n",&n); return n;}'
d=.CDebugSession~new(src,e)
call check d~finish=="REFUSE","percent n security policy"
call check pos("SEC_FORMAT_N:",d~result)>0,"explicit policy category"
src='#include <stdio.h>'||"0a"x||'int main(){char a[4]; gets(a); return 0;}'
d=.CDebugSession~new(src,e)
call check d~finish=="REFUSE","unbounded gets refused"
call check pos("SEC_UNBOUNDED_INPUT:",d~result)>0,"gets policy"
src='#include <stdlib.h>'||"0a"x||'int main(){return system("ignored");}'
d=.CDebugSession~new(src,e)
call check d~finish=="REFUSE","unregistered command refused"
call check pos("SEC_UNREGISTERED:",d~result)>0,"command policy"
src='#include <stdio.h>'||"0a"x||'int main(){char a[4]; scanf("%s",a); return 0;}'
d=.CDebugSession~new(src,e)
call check d~finish=="REFUSE","unbounded scanf refused"
call check pos("SEC_UNBOUNDED_INPUT:",d~result)>0,"scanf policy"
say "18 taint/security assertions, 0 failures"
exit 0
::routine check
  use strict arg ok,msg
  if \ok then do
    say "FAIL" msg
    exit 1
  end
  say "PASS" msg
::requires "src/CInterpreter.cls"
