/* Cold recipe evidence for the new semantic paths. */
numeric digits 40
s='#include <stdio.h>'||"0a"x||'#include <wchar.h>'||"0a"x||,
'struct A{int a,b;};struct B{int x;struct A a;};int f(const int*p){return *p;}int (*factory(int x))(const int*){return f;}'||,
'int main(){int x=2;struct B b={1,x,3};const int *p=&b.a.a;wchar_t w[]=L"\u4F60";' ||,
'int(*write)(FILE*,const char*,...)=fprintf;write(stdout,"%d",factory(1)(p));return _Generic(p,const int*:w[0]==20320&&b.a.b==3,default:0);}'
r=.CWorkerRecipe~create(s)
c=.CWorkerRecipe~run(r)
if c["status"]\=="RETURN" | c["result"]\=1 then do; say "FAIL semantic recipe" c["status"] c["result"]; exit 1; end
say "PASS semantic worker recipe"
if .CRecordingEnvelope~freeze(c)\==.CRecordingEnvelope~freeze(.CWorkerRecipe~run(r)) then do; say "FAIL semantic cold replay"; exit 1; end
say "PASS semantic cold recording byte equality"
e=.CEngine~new
d=.CDebugSession~new(s,e)
if d~finish\=="RETURN" | d~result\=1 then do; say "FAIL semantic Bench"; exit 1; end
last=e~steps
if d~rewind(last-1)\=="PAUSE" then do; say "FAIL semantic rewind"; exit 1; end
if d~finish\=="RETURN" | d~result\=1 then do; say "FAIL semantic resume"; exit 1; end
say "PASS semantic Bench rewind and re-execution"
say "SEMANTIC_FINGERPRINT" .CBenchSHA256~digest(.CRecordingEnvelope~freeze(c))
exit 0
::requires "src/CInterpreter.cls"
