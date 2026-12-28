numeric digits 40
checks=0
contract=.LibraryContract~new("fixture","1")
opt=.directory~new; opt["bits"]=64; opt["signed"]=0
n=.ParamContract~new("n","INT",opt)
opt=.directory~new; opt["lengthParam"]="n"
src=.ParamContract~new("src","BYTES_IN",opt)
opt=.directory~new; opt["count"]=4; opt["exact"]=1
dst=.ParamContract~new("dst","BYTES_OUT",opt)
opt=.directory~new; opt["argument"]="dst"
ret=.ParamContract~new("ret","RETURN_ARG",opt)
contract~addFunction(.FunctionContract~new("transform",.array~of(src,n,dst),ret))
opt=.directory~new; opt["bits"]=32; opt["signed"]=1
contract~addFunction(.FunctionContract~new("number",.array~of(.ParamContract~new("x","INT",opt),.ParamContract~new("y","INT_OUT",opt)),.ParamContract~new("rc","INT",opt)))
p=.FixtureProvider~new("fixture","MODELLED","linux-x86_64-le")
lib=.CConnectorLibrary~new(contract,p)
e=.CEngine~new; e~addLibrary(lib)
source='unsigned char *transform(const unsigned char *s, unsigned long n, unsigned char *d); int main(){unsigned char s[4]={0,255,171,18};unsigned char d[4];unsigned char *r=transform(s,4,d);return r==d && d[0]==0 && d[1]==255 && d[2]==171 && d[3]==18;}'
call value e,source,1,"Linux C binary buffer and returned pointer"
j=e~foreignJournal
call check j~items=1 & j[1]["status"]=="OK" & j[1]["replayable"]==1,"completed connector journal"
call check j[1]["writes"]~items=4,"four actual guest writes linked"
do id over j[1]["writes"]; call check e~auditEvents[id][3]=="WRITE","write event verified"; end
call check j[1]["inputs"][1]["data"]=="00FFAB12"x,"source bytes unchanged"
aix=.CEngine~new; aix~dialect=.CDialectAix~new; aix~addLibrary(.CConnectorLibrary~new(contract,p))
call value aix,source,1,"AIX64 source uses independent Linux provider"
a=aix~foreignJournal
call check a[1]["guestAbi"]["byteOrder"]=="BE" & a[1]["providerAbi"]=="linux-x86_64-le","distinct ABI descriptors"
call check a[1]["outputs"][1]["data"]=="00FFAB12"x,"opaque bytes not swapped"
opts=.directory~new; opts["MODE"]="32"
aix32=.CEngine~new; aix32~dialect=.CDialectAix~new(opts); aix32~addLibrary(.CConnectorLibrary~new(contract,p))
call value aix32,source,1,"AIX32 size argument widens canonically"
call check aix32~foreignJournal[1]["guestAbi"]["pointerBits"]==32,"AIX32 pointer profile"
num='int number(int x,int *y); int main(){int y; int rc=number(305419896,&y);unsigned char *b=(unsigned char*)&y;return rc==0 && y==305419896 && b[0]=='
call value e,num||'120;}',1,"Linux INT_OUT typed result little endian"
call value aix,num||'18;}',1,"AIX INT_OUT typed result big endian"
re=.CEngine~new; re~addLibrary(.CConnectorLibrary~replay(contract,j))
call value re,source,1,"offline replay without original provider"
call value re,source,1,"new execution resets replay cursor"
call refuse re,changestr("171",source,"172"),"CONNECTOR_REPLAY","diverging replay"
call refuse e,'unsigned char *transform(const unsigned char *s,unsigned long n,unsigned char *d);int main(){unsigned char s[4]={1,2,3,4};unsigned char d[3];transform(s,4,d);return 0;}',"UB_BOUNDS","undersized output"
call check p~calls==5,"invalid output rejected before provider"
call refuse e,'unsigned char *transform(const unsigned char *s,unsigned long n,unsigned char *d);int main(){unsigned char a[4]={1,2,3,4};transform(a,4,a);return 0;}',"UB_OVERLAP","overlap before provider"
call refuse e,'unsigned char *transform(const unsigned char *s,unsigned long n,unsigned char *d);int main(){unsigned char a[4];unsigned char d[4];transform(a,4,d);return 0;}',"UB_UNINITIALIZED","uninitialized input"
call refuse e,'unsigned char *transform(const unsigned char *s,unsigned long n,unsigned char *d);int main(){unsigned char a[4]={1,2,3,4};transform(a,4,(unsigned char*)"xxxx");return 0;}',"UB_READONLY","read-only output"
call refuse e,'int number(int x,int *y);int main(){short y;return number(3,(int*)&y);}',"UB_EFFECTIVE_TYPE","wrong integer output"
call refuse e,'int main(){return number(1,0);}',"CONNECTOR_TYPE","explicit prototype required"
call value e,'int number(int x,int *y){return 42;}int main(){int y;return number(0,&y);}',42,"guest function overrides registration"
e~registerDummy("number",2,7)
call value e,'int number(int x,int *y);int main(){int y;return number(1,&y);}',7,"existing dummy override wins"
m=.CEngine~new; m~addLibrary(.CConnectorLibrary~new(contract,p))
call value m,'unsigned char *transform(const unsigned char *s,unsigned long n,unsigned char *d);int main(){unsigned char a[4]={1,2,3,4};unsigned char *d=malloc(4);transform(a,4,d);int v=d[2];free(d);return v;}',3,"heap byte destination"
call refuse m,'unsigned char *transform(const unsigned char *s,unsigned long n,const unsigned char *d);int main(){unsigned char a[4]={1,2,3,4},d[4];transform(a,4,d);return 0;}',"TYPE_CONST","const output prototype refused"
call refuse m,'unsigned char *transform(const unsigned char *s,unsigned long n,unsigned char *d);int main(){unsigned char a[4]={1,2,3,4};unsigned char *d=malloc(4);free(d);transform(a,4,d);return 0;}',"UB_DANGLING","freed output refused"
call refuse m,'unsigned char *transform(const unsigned char *s,unsigned long n,unsigned char *d);int main(){unsigned char a[4]={1,2,3,4};unsigned char d[4];transform(a,-1,d);return 0;}',"LIMIT_COPY","oversized unsigned length refused"
m~input="Z"; m~registerSink("consume",1,"external"); m~registerDummy("consume",1,0)
call refuse m,'unsigned char *transform(const unsigned char *s,unsigned long n,unsigned char *d);int main(){unsigned char a[4]={0,2,3,4},d[4];a[0]=getchar();transform(a,4,d);return consume(d[0]);}',"SEC_TAINT","input taint propagated through bytes"
bad=.CConnectorLibrary~new(contract,.BadProvider~new("bad","DUMMY","canonical"))
b=.CEngine~new; b~addLibrary(bad)
call refuse b,source,"output exceeds capacity","bad provider output refused"
jj=b~foreignJournal
call check jj[1]["status"]=="FAULT" & jj[1]["writes"]~items=0,"provider failed before guest writes"
d=.CDebugSession~new(source,re); re~journalTracing=1
call check d~finish=="RETURN" & d~result==1,"recorded execution in debug session"
call check d~capture["foreignJournal"][1]["writes"]~items=4,"capture links connector write evidence"
call check d~rewind(1)=="PAUSE","rewind with recorded connector"
call check d~finish=="RETURN" & d~result==1,"forward after rewind exact result"
say checks "C connector integration assertions"
exit 0
value: procedure expose checks
use arg e,s,want,label
v=e~run(s)
if v\=want then do; say "FAIL" label "got" v "want" want; exit 1; end
checks+=1; say "PASS" label
return
check: procedure expose checks
use arg ok,label
if \ok then do; say "FAIL" label; exit 1; end
checks+=1; say "PASS" label
return
refuse: procedure expose checks
use arg e,s,want,label
signal on syntax name rejected
v=e~run(s)
say "FAIL" label "returned" v; exit 1
rejected:
msg=condition("O")~message
if pos(want,msg)=0 then do; say "FAIL" label "wanted" want "got" msg; exit 1; end
checks+=1; say "PASS" label
return
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
::requires "src/CConnectorLibrary.cls"
::class FixtureProvider subclass LibraryProvider
::method init
  expose calls
  use strict arg id,kind,abi
  self~init:super(id,kind,abi); calls=0
::attribute calls get
::method invoke
  expose calls
  use strict arg name,values
  calls+=1; o=.directory~new
  if name=="number" then do
    o["y"]=values["x"]; return .ConnectorResult~new(0,o)
  end
  o["dst"]=values["src"]; return .ConnectorResult~new("dst",o)

::class BadProvider subclass LibraryProvider
::method invoke
  use strict arg name,values
  o=.directory~new; o["dst"]="012345"
  return .ConnectorResult~new("dst",o)
