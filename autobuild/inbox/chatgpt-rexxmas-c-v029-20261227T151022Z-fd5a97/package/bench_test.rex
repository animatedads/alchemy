/* Source-only Bench intervention tests; no compiler or host program execution. */
count=0
e=.CEngine~new; e~tracing=1; e~variableTracing=1
src="int main() {"||"0a"x||" int x=3; int y=5;"||"0a"x||" return x+y;"||"0a"x||"}"
d=.CDebugSession~new(src,e)
call check d~finish=="RETURN" & d~result=8,"original return"
base=d~capture
call check base["variableTrace"]~items=e~steps,"one structured snapshot per step"
boundary=atLine(e,3,"stmt:return")
call check d~rewind(boundary)=="PAUSE","pause before return"
x=findVar(d,"x"); y=findVar(d,"y")
call check x[6]=3 & x[8]=1 & y[6]=5,"detached typed variables"
originalWriter=x[7]
id=d~edit(x[1],8)
call check d~status=="PAUSE" & findVar(d,"x")[6]=8,"edit immediately visible at pause"
call check e~editEvents~items=1,"one intervention event"
ev=e~editEvents[1]; writer=ev[6]
call check ev[1]=id & ev[7]=originalWriter & ev[3]==x[1],"prior writer link"
call check e~auditEvents[writer][3]=="WRITE" & pos("debugger:edit#",e~auditEvents[writer][5])>0,"ordinary memory journal names debugger"
call check d~finish=="RETURN" & d~result=13,"edited future return"
changed=d~capture
call check base["result"]=8 & base["edits"]~items=0 & changed["result"]=13 & changed["edits"]~items=1,"detached original and edited records"
call check changed["variableTrace"][boundary][5]~items>0,"edited boundary captured in structured trace"
r=0
do ev over e~auditEvents
  if ev[3]=="READ" & ev[4]==x[1] & ev[9]=writer then r=1
end
call check r,"read links to debugger write"
call check d~rewind(boundary-1)=="PAUSE" & e~editEvents~items=0,"rewind before edit removes intervention"
call check d~finish=="RETURN" & d~result=13,"re-execution repeats edited future"
call check d~rewind(boundary)=="PAUSE","rewind to edit boundary"
id2=d~edit(y[1],12)
call check d~finish=="RETURN" & d~result=20,"two edits same boundary"
call check d~removeEdit(id2)=1,"remove second edit"
call check d~finish=="RETURN" & d~result=13,"first edit still active"
call check d~removeEdit(id)=1,"remove original edit"
call check d~finish=="RETURN" & d~result=8,"baseline restored"

e=.CEngine~new; e~tracing=1
src="int main() {"||"0a"x||" const int k=2; unsigned char u=5; int x=7; int *p=&x;"||"0a"x||" return *p+k+u;"||"0a"x||"}"
d=.CDebugSession~new(src,e); call check d~finish=="RETURN" & d~result=14,"pointer baseline"
boundary=atLine(e,3,"stmt:return"); d~rewind(boundary)
k=findVar(d,"k"); u=findVar(d,"u"); p=findVar(d,"p")
call check k[8]=0,"const cell read-only in UI"
call check rejectEdit(d,k[1],8),"const edit refused"
call check rejectEdit(d,u[1],256),"out of range edit refused"
call check rejectEdit(d,p[1],1234),"fabricated pointer refused"
call check e~editPlan~items=0,"invalid plans do not mutate session"
id=d~edit(p[1],"NULL")
call check d~finish=="REFUSE" & pos("UB_NULL",d~result)>0,"edited pointer null raises source UB"
d~removeEdit(id)
call check d~finish=="RETURN" & d~result=14,"pointer baseline recovered"

e=.CEngine~new; e~tracing=1
src="struct P { int a[2]; };"||"0a"x||"int main() { struct P s; s.a[0]=3; s.a[1]=4;"||"0a"x||" return s.a[0]+s.a[1];"||"0a"x||"}"
d=.CDebugSession~new(src,e); call check d~finish=="RETURN" & d~result=7,"aggregate baseline"
d~rewind(atLine(e,3,"stmt:return"))
member=findVar(d,"s.a[1]")
call check member[6]=4 & member[8]=1,"aggregate member identity"
call check findVar(d,"s")[8]=0,"aggregate itself not assignable"
id=d~edit(member[1],9)
call check d~finish=="RETURN" & d~result=12,"aggregate element edited"

e=.CEngine~new; e~tracing=1
src="int f(int x) {"||"0a"x||" return x;"||"0a"x||"}"||"0a"x||"int main() { int x=5;"||"0a"x||" int y=f(3);"||"0a"x||" return x+y;"||"0a"x||"}"
d=.CDebugSession~new(src,e); call check d~finish=="RETURN" & d~result=8,"caller/callee baseline"
d~rewind(atLine(e,2,"stmt:return"))
caller=findVar(d,"x","main#"); callee=findVar(d,"x","f#")
call check caller[1]\==callee[1] & caller[6]=5 & callee[6]=3,"two frame identities"
id=d~edit(caller[1],30)
call check findVar(d,"x","f#")[6]=3,"callee unchanged"
call check d~finish=="RETURN" & d~result=33,"caller edit used later"

e=.CEngine~new; e~tracing=1
src="int main() {"||"0a"x||" int x=1;"||"0a"x||" x+=1;"||"0a"x||" return x;"||"0a"x||"}"
d=.CDebugSession~new(src,e); d~finish
a=atLine(e,3,"stmt:expr"); b=atLine(e,4,"stmt:return")
d~rewind(b); later=d~edit(findVar(d,"x")[1],20)
d~rewind(a); earlier=d~edit(findVar(d,"x")[1],7)
call check d~finish=="REFUSE" & pos("DEBUG_EDIT_STALE",d~result)>0,"stale later edit refused on different prior state"
d~clearEdits
call check d~finish=="RETURN" & d~result=2,"clear stale branch restores baseline"

e=.CEngine~new
src='#include <stdlib.h>'||"0a"x||'int main(){int *a=malloc(4);if(!a)return -1;*a=6;int *b=malloc(4);if(!b){free(a);return -2;}*b=9;int r=*a+*b;free(a);free(b);return r;}'
d=.CDebugSession~new(src,e)
z=d~exploreAllocations
call check z[1][1]=="RETURN" & z[1][2]=15,"explorer baseline"
call check z[3]=2 & z[4]=2,"both baseline allocation coordinates visited"
call check z[2][1][5]=-1 & z[2][2][5]=-2,"both error handlers executed"
call check z[2][1][7]~items=0 & z[2][2][7]~items=0,"no leaked allocations on either path"
call check z[2][1][8] & z[2][2][8],"actual injected ordinals observed"
call check d~status=="RETURN" & d~result=15,"explorer restores baseline policy"
z=d~exploreAllocations(1)
call check z[3]=2 & z[4]=1,"exploration cap explicit"

e=.CEngine~new
src='#include <stdlib.h>'||"0a"x||'int main(){int *p=malloc(4);*p=7;free(p);return 7;}'
d=.CDebugSession~new(src,e); z=d~exploreAllocations
call check z[1][2]=7 & z[2][1][4]=="REFUSE" & pos("UB_NULL",z[2][1][5])>0,"unchecked malloc detected"
call check z[2][1][8],"unchecked fault coordinate reached"

e=.CEngine~new; e~variableTracing=1; e~variableTraceLimit=3
d=.CDebugSession~new("int main(){int x=1;return x;}",e)
call check d~finish=="REFUSE" & pos("LIMIT_TRACE",d~result)>0,"recording budget refusal explicit"

e=.CEngine~new; d=.CDebugSession~new("int main(){return 0;}",e)
call check d~variables~items=0,"ready session has empty variable view"

say "Bench assertions complete, 0 failures"
exit 0
::routine atLine
  use strict arg e,line,kind
  do ev over e~trace
    if ev[4]=line & ev[3]==kind then return ev[1]
  end
  raise syntax 93.900 additional("FAIL missing boundary" line kind)
::routine findVar
  use strict arg d,n,frame=""
  do v over d~variables
    if v[2]==n & (frame=="" | left(v[3],length(frame))==frame) then return v
  end
  raise syntax 93.900 additional("FAIL missing variable" n frame)
::routine rejectEdit
  use strict arg d,label,value
  signal on syntax name rejected
  d~edit(label,value)
  return 0
  rejected:
  return pos("DEBUG_EDIT:",condition("O")~message)>0
::routine check
  use strict arg ok,msg
  if \ok then do; say "FAIL" msg; raise syntax 93.900 additional("Bench assertion failed:" msg); end
  say "PASS" msg
  /* Count kept outside this routine because ooRexx routines have independent variables. */
::requires "src/CInterpreter.cls"
