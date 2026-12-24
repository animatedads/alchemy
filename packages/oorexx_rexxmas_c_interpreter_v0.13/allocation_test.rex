/* deterministic allocator faults: real C error handlers see NULL. */
e=.CEngine~new
src='#include <stdlib.h>'||"0a"x||'int main(){int *a=malloc(4);if(!a)return -1;*a=6;int *b=malloc(4);if(!b){free(a);return -2;}*b=9;int r=*a+*b;free(a);free(b);return r;}'
d=.CDebugSession~new(src,e)
call check d~finish=="RETURN","baseline finishes"
call check d~result=15,"baseline result"
call check e~allocationCalls~items=2,"two malloc attempts"
boundary=e~allocationCalls[2][3]
call check d~rewind(boundary)=="PAUSE","before second malloc"
call check e~allocationCalls~items=1,"only first allocation attempted"
e~injectAllocationFailure("malloc",2)
call check d~finish=="RETURN","injected NULL handled"
call check d~result=-2,"second allocation error path"
call check e~allocationCalls[2][5]=="injected-null","failure logged"
call check e~heapLeaks~items=0,"error path released first allocation"
call check d~rewind(boundary)=="PAUSE","rewind before failed malloc"
call check e~allocationCalls~items=1,"failure removed on rewind"
call check d~finish=="RETURN" & d~result=-2,"replay repeats fault"
e~clearAllocationFailures
call check d~finish=="RETURN" & d~result=15,"clearing fault restores baseline"
src='#include <stdlib.h>'||"0a"x||'int main(){int *p=malloc(4);*p=39;int *q=realloc(p,8);if(!q){int r=*p;free(p);return r;}int r=*q+1;free(q);return r;}'
d=.CDebugSession~new(src,e)
call check d~finish=="RETURN" & d~result=40,"realloc baseline"
e~injectAllocationFailure("realloc",1)
call check d~finish=="RETURN" & d~result=39,"failed realloc preserves old contents"
call check e~heapLeaks~items=0,"old allocation free after failure"
call check e~allocationCalls[2][5]=="injected-null","realloc failure logged"
src='#include <stdlib.h>'||"0a"x||'int main(){int *p=calloc(2,4);if(!p)return -1;int r=p[0]+p[1];free(p);return r;}'
d=.CDebugSession~new(src,e)
call check d~finish=="RETURN" & d~result=0,"calloc baseline zero"
e~injectAllocationFailure("calloc",1)
call check d~finish=="RETURN" & d~result=-1,"calloc fault"
call check e~allocationCalls[1][5]=="injected-null","calloc failure logged"
e~clearAllocationFailures
src='#include <stdlib.h>'||"0a"x||'int main(){void *p=calloc(18446744073709551615UL,2);return p==0;}'
d=.CDebugSession~new(src,e)
call check d~finish=="RETURN" & d~result=1,"calloc size overflow returns NULL"
call check e~allocationCalls[1][5]=="size-overflow","overflow distinct from injection"
say "22 allocation fault assertions, 0 failures"
exit 0
::routine check
  use strict arg ok,msg
  if \ok then do
    say "FAIL" msg
    exit 1
  end
  say "PASS" msg
::requires "src/CInterpreter.cls"
