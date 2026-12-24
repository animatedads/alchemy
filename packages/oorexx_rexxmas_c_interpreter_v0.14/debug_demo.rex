/* deterministic replay, dummy API with return sequence and output pointers */
source='#include <fetch.h>' || '0a'x || 'int main() { int n=0; int total=0; for(int i=0;i<3;i++) { if(fetch(&n)!=0) return -1; total+=n; } return total; }'
e=.CEngine~new
e~tracing=1
e~registerHeader("fetch.h","int fetch(int *out);")
good=.CDummyResult~new(0,.array~of(.array~of(1,10)))
e~registerDummy("fetch",1,good)
d=.CDebugSession~new(source,e)
call check d~finish=="RETURN","baseline completion"
call check d~result=30,"baseline 30"
call check e~calls~items=3,"three recorded calls"
boundary=e~calls[2][3]
call check d~rewind(boundary)=="PAUSE","pause before second fetch"
call check e~calls~items=1,"only first call committed"
state=e~snapshot
say "PAUSE" d~position state
call check pos("total=10",state)>0,"snapshot first total"
call check d~step=="PAUSE","step once"
call check e~calls~items=2,"second call committed"
call check d~rewind(boundary)=="PAUSE","rewind again"
call check e~snapshot==state,"identical state on rewind"
call check e~calls~items=1,"second call undone by replay"
e~registerDummy("fetch",1,.array~of(good,-5,good))
call check d~finish=="RETURN","injected status handled in C"
call check d~result=-1,"program handled failure path"
call check e~calls~items=2,"no third call after error"
call check e~calls[2][5]=-5,"second call outcome logged"
say "injected return -5; C returns" d~result
e~registerDummy("fetch",1,.array~of(good,"FAIL"))
call check d~finish=="REFUSE","hard failure at API boundary"
call check pos("DUMMY_FAIL:",d~result)>0,"hard failure reason"
call check e~calls~items=2,"hard failure ordinal"
e~registerDummy("fetch",1,good)
e~injectFaultAt(boundary)
call check d~finish=="REFUSE","step fault"
call check pos("INJECTED:",d~result)>0,"step fault reason"
call check e~calls~items=1,"fault before second call"
e~injectFaultAt(0)
call check d~finish=="RETURN","repeat after clearing fault"
call check d~result=30,"replay baseline restored"
say "DEBUG 23 assertions, 0 failures"
exit 0
::routine check
  use strict arg ok,msg
  if \ok then do
    say "FAIL" msg
    exit 1
  end
  say "PASS" msg
::requires "src/CInterpreter.cls"
