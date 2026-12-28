/* A writer, a reader, and the exact object/line/event join. */
source='void set(int *p) {'||"0a"x||'  *p=7;'||"0a"x||'}'||"0a"x||'int main() {'||"0a"x||'  int x=1;'||"0a"x||'  set(&x);'||"0a"x||'  return x;'||"0a"x||'}'
e=.CEngine~new
d=.CDebugSession~new(source,e)
call check d~finish=="RETURN","normal execution"
call check d~result=7,"return from written cell"
writer=.nil; reader=.nil
do ev over e~auditEvents
  if ev[3]=="WRITE" & pos("set#",ev[5])=1 & ev[8]==7 then writer=ev
end
call check writer\==.nil,"set function write recorded"
call check writer[6]=2,"exact writer line"
do ev over e~auditEvents
  if ev[3]=="READ" & ev[4]==writer[4] & ev[9]==writer[1] then do
    if pos("main#",ev[5])=1 then reader=ev
  end
end
call check reader\==.nil,"main read joined to writer ID"
call check reader[6]=7,"exact reader line"
say "WRITE event" writer[1] writer[5] "line" writer[6] writer[4] writer[7]" -> "writer[8]
say "READ event" reader[1] reader[5] "line" reader[6] reader[4] "writer" reader[9]
boundary=reader[2]
call check d~rewind(boundary)=="PAUSE","rewind before reader"
call check e~auditEvents~items<reader[1],"read event absent after rewind"
call check d~finish=="RETURN","rerun"
call check e~auditEvents[reader[1]][9]==writer[1],"stable replay event ID"
source='#include <stdlib.h>'||"0a"x||'int main() {'||"0a"x||'char *p=malloc(1);'||"0a"x||'p[0]=7;'||"0a"x||'free(p);'||"0a"x||'return p[0];'||"0a"x||'}'
d=.CDebugSession~new(source,e)
call check d~finish=="REFUSE","use after free refused"
call check pos("UB_DANGLING:",d~result)>0,"use after free category"
fault=e~auditEvents[e~auditEvents~items]
call check fault[3]=="FAULT","fault journal exists"
freed=e~auditEvents[fault[9]]
call check freed[3]=="FREE","fault links to freeing event"
call check freed[6]=5,"free line"
call check fault[6]=6,"fault line"
say "FREE event" freed[1] freed[5] "line" freed[6] freed[4]
say "FAULT event" fault[1] fault[5] "line" fault[6] fault[4] fault[8] "previous" fault[9]
source='#include <stdlib.h>'||"0a"x||'int main(){char *p=malloc(4); p[0]=1; return 0;}'
d=.CDebugSession~new(source,e)
call check d~finish=="RETURN","leak is not language UB"
call check e~heapLeaks~items=1,"leak separately reported"
e~failOnLeak=1
call check d~finish=="REFUSE","optional fail-on-leak policy"
call check pos("SEC_LEAK:",d~result)>0,"security policy diagnostic"
e~failOnLeak=0
source='void patch(unsigned char *p){'||"0a"x||'p[1]=2;'||"0a"x||'}'||"0a"x||'int main(){'||"0a"x||'int x=1;'||"0a"x||'patch((unsigned char*)&x);'||"0a"x||'return x;'||"0a"x||'}'
d=.CDebugSession~new(source,e)
call check d~finish=="RETURN","byte-level write finishes"
call check d~result=513,"byte-level write changes scalar"
writer=.nil; reader=.nil; other=.nil
do ev over e~auditEvents
  if ev[3]=="WRITE" & pos("patch#",ev[5])=1 & pos(".byte[1]",ev[4])>0 then writer=ev
end
call check writer\==.nil,"byte-specific writer captured"
call check writer[6]=2,"byte writer exact source line"
do ev over e~auditEvents
  if ev[3]=="READ" & pos("main#",ev[5])=1 then do
    if ev[4]==writer[4] & ev[9]==writer[1] then reader=ev
    if pos(".byte[0]",ev[4])>0 then other=ev
  end
end
call check reader\==.nil,"scalar read joins changed byte to writer"
call check reader[6]=7,"scalar reader exact source line"
call check other\==.nil,"scalar read also identifies unchanged byte"
call check e~auditEvents[other[9]][6]=5,"unchanged byte links initial writer"
say "BYTE WRITE event" writer[1] writer[5] "line" writer[6] writer[4]
say "BYTE READ event" reader[1] reader[5] "line" reader[6] "writer" reader[9]
source='typedef int (*Op)(int);'||"0a"x||'int a(int x){return x+1;}'||"0a"x||'void set(Op *p){*p=a;}'||"0a"x||'int main(){Op f;set(&f);return f(7);}'
d=.CDebugSession~new(source,e)
call check d~finish=="RETURN","callback executes"
call check d~result=8,"callback result"
ce=.nil
do ev over e~auditEvents
  if ev[3]=="CALL" then ce=ev
end
call check ce\==.nil,"indirect call event recorded"
call check ce[4]=="&function:a","call identifies symbolic target"
call check ce[9]>0,"call identifies target read"
r=e~auditEvents[ce[9]]
call check r[3]=="READ","linked event is pointer read"
w=e~auditEvents[r[9]]
call check w[3]=="WRITE","pointer read links writer"
call check pos("set#",w[5])=1 & w[6]=3,"call target traces to setter invocation and line"
say "CALL event" ce[1] ce[4] "read" r[1] "writer" w[1] w[5] "line" w[6]
say "36 provenance assertions, 0 failures"
exit 0
::routine check
  use strict arg ok,msg
  if \ok then do
    say "FAIL" msg
    exit 1
  end
  say "PASS" msg
::requires "src/CInterpreter.cls"
