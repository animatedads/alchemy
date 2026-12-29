numeric digits 40
checks=0
p=.CConnectorLibc~new; c=.CConnectorLibc~contract
e=.CEngine~new; live=.CConnectorLibrary~new(c,p); e~addLibrary(live)
source='int memcmp(const void *a,const void *b,unsigned long n); int main(){int a=256,b=1;return memcmp(&a,&b,4);}'
call value e,source,-1,"Linux representation compared by real libc"
aix=.CEngine~new; aix~dialect=.CDialectAix~new; aix~addLibrary(.CConnectorLibrary~new(c,p))
call value aix,source,1,"AIX big-endian representation compared by same real libc"
j=aix~foreignJournal
call check j[1]["inputs"][1]["data"]=="00000100"x,"AIX int bytes canonical copy"
call check j[1]["providerKind"]=="NATIVE" & j[1]["guestAbi"]["byteOrder"]=="BE","real native provider and BE guest identity"
call value aix,'unsigned long strlen(const char *s); int main(){return strlen("ab\0cd");}',2,"AIX strlen copied NUL terminated"
call value aix,'int strcmp(const char *a,const char *b);int main(){return strcmp("A","B");}',-1,"AIX strcmp same native library"
opt=.directory~new; opt["MODE"]="32"
small=.CEngine~new; small~dialect=.CDialectAix~new(opt); small~addLibrary(.CConnectorLibrary~new(c,p))
call value small,source,1,"AIX ILP32 guest over Linux LP64 provider"
live~seal
p~close
call value e,source,-1,"sealed original engine uses recording after library close"
r=.CEngine~new; r~dialect=.CDialectAix~new; r~addLibrary(.CConnectorLibrary~replay(c,j))
call value r,source,1,"cold replay after the native library closes"
d=.CDebugSession~new(source,r); r~journalTracing=1
call check d~finish=="RETURN" & d~result==1,"recorded execution under debugger"
cap=d~capture
call check cap["foreignJournal"]~items=1,"capture includes connector journal"
call check d~rewind(1)=="PAUSE","rewind with no native provider"
call check d~finish=="RETURN" & d~result==1,"forward with recorded provider"
unsealed=.CEngine~new; unsealed~addLibrary(.CConnectorLibrary~new(c,p))
ud=.CDebugSession~new(source,unsealed)
call check ud~step=="REFUSE" & pos("seal native recording",ud~result)>0,"live native stepping explicitly refused"
say checks "real shared Foreign Runtime checks"
exit 0
value: procedure expose checks
use arg e,s,want,label
v=e~run(s)
if v\=want then do; say "FAIL" label v want; exit 1; end
checks+=1; say "PASS" label
return
check: procedure expose checks
use arg ok,label
if \ok then do; say "FAIL" label; exit 1; end
checks+=1; say "PASS" label
return
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
::requires "src/CConnectorLibc.cls"
