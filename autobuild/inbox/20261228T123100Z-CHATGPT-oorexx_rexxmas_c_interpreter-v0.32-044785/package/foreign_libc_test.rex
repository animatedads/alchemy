/* Optional real Foreign Runtime qualification; never compile guest C. */
numeric digits 40
n=0; p=.CForeignLibc~new; e=.CEngine~new; e~foreignProvider=p
say "PROVIDER" p~identity
call value 'int main(){return abs(-8)+labs(-20L)+llabs(-30LL);}',58,3
call value 'int main(){return labs(-9223372036854775807L)==9223372036854775807L;}',1,1
call value 'int main(){return llabs(-9223372036854775807LL)==9223372036854775807LL;}',1,1
call value 'int main(){return strlen("abc")==3 && strcmp("A","B")<0;}',1,2
call value 'int main(){return memcmp("a\0b","a\0c",3)<0;}',1,1
call value 'int main(){unsigned char a[2]={255,0};unsigned char b[2]={1,0};return memcmp(a,b,2)>0;}',1,1
call value 'int main(){char a[1]={65};char b[1]={66};return strncmp(a,b,10)<0;}',1,1
call value 'int main(){return strncmp("a","abc",8)<0;}',1,1
call value 'int main(){return strspn("aabcc","ab")+strcspn("abcde","d");}',6,2
call value 'int main(){return strspn("a","")+strcspn("abc","");}',3,2
call value 'int main(){return memcmp("","",0)==0 && strncmp("","",0)==0;}',1,2
call value 'int abs(int x){return 42;} int main(){return abs(-8);}',42,0
call value 'int main(){int a=1;int b=2;return memcmp(&a,&b,sizeof(int))<0;}',1,1
call value 'int abs(int x); int main(){return abs(-3);}',3,1
call refuse 'int main(){return abs(-2147483647-1);}',"UB_OVERFLOW:",0
call refuse 'int main(){return labs(-9223372036854775807L-1L);}',"UB_OVERFLOW:",0
call refuse 'int main(){char a[1];return memcmp(a,"a",1);}',"UB_UNINITIALIZED:",0
call refuse 'int main(){return memcmp("a","b",5);}',"UB_BOUNDS:",0
call refuse 'int main(){return strspn(0,"a");}',"UB_NULL:",0
call refuse 'int main(){char a[1]={65};return strlen(a);}',"UB_BOUNDS:",0
call refuse 'int main(){return memcmp("a","b",-1);}',"LIMIT_COPY:",0
call refuse 'int main(){return abs();}',"TYPE:",0
call refuse 'long abs(int x); int main(){return abs(-3);}',"TYPE:",0
call refuse 'int main(){char *p=malloc(2); *p=1; free(p); return memcmp(p,"a",1);}',"UB_DANGLING:",0
call refuse 'int main(){return system("never");}',"SEC_UNREGISTERED:",0
e~auditEnabled=0
call refuse 'int main(){return abs(-1);}',"FOREIGN_AUDIT:",0
e~auditEnabled=1
e~dialect=.CDialectAix~new
call refuse 'int main(){return abs(-1);}',"FOREIGN_ABI:",0
e~dialect=.CDialect~new; e~input="Z"
e~registerSink("consume",1,"external"); e~registerDummy("consume",1,0)
call refuse 'int main(){return consume(abs(getchar()));}',"SEC_TAINT:",1
e=.CEngine~new; e~foreignProvider=p; e~registerDummy("abs",1,55)
call value 'int main(){return abs(-10);}',55,0
/* The observation journal can inspect a native-call run without calling provider. */
e=.CEngine~new; e~foreignProvider=p; e~journalTracing=1; e~variableTracing=1
d=.CDebugSession~new('int main(){int x=abs(-9); return x+strlen("abc");}',e)
if d~finish\=="RETURN" | d~result\=12 then exit 1
c=d~capture
j=.CRecordedJournal~fromPlain(c["recording"])
if j~count\=d~position then exit 1
call events 2
p~close
do i=j~count to 1 by -1
  point=j~atStep(i)
end
say "PASS native-call recording inspected after closing provider"
n+=1
replay=.CForeignReplay~new(c["audit"])
e=.CEngine~new; e~foreignProvider=replay
call value 'int main(){int x=abs(-9); return x+strlen("abc");}',12,2
if replay~consumed\=2 | replay~total\=2 then exit 1
rd=.CDebugSession~new('int main(){int x=abs(-9); return x+strlen("abc");}',e)
if rd~finish\=="RETURN" | rd~result\=12 then exit 1
if rd~rewind(1)\=="PAUSE" | replay~consumed\=0 then exit 1
if rd~finish\=="RETURN" | replay~consumed\=2 then exit 1
say "PASS replay rewind and forward without native library"
n+=1
signal on syntax name divergent
got=e~run('int main(){return abs(-10);}')
say "FAIL replay accepted divergent source" got
exit 1
divergent:
if pos("FOREIGN_REPLAY: divergent call",condition("O")~message)=0 then exit 1
say "PASS replay refuses changed argument"
n+=1
say n "real Foreign Runtime checks"
exit 0
value: procedure expose e n
 use arg source,want,count
 got=e~run(source)
 if got\=want then raise syntax 93.900 additional("FAIL expected" want "got" got source)
 call events count
 n+=1; say "PASS native value" n
 return
refuse: procedure expose e n
 use arg source,want,count
 signal on syntax name stopped
 got=e~run(source)
 signal off syntax
 say "FAIL expected" want "got" got
 exit 1
 stopped:
 msg=condition("O")~message
 if pos(want,msg)=0 then do; say "FAIL expected" want "got" msg; exit 1; end
 call events count
 n+=1; say "PASS native refusal" n want
 return
events: procedure expose e
 use arg want
 calls=0; results=0
 do ev over e~auditEvents
   if ev[3]=="FOREIGN_CALL" then calls+=1
   if ev[3]=="FOREIGN_RETURN" then do
     results+=1
     if ev[9]<1 | e~auditEvents[ev[9]][3]\=="FOREIGN_CALL" then exit 1
     if ev[6]<1 | pos("library:",ev[5])=0 then exit 1
   end
 end
 if calls\=want | results\=want then do; say "FAIL native event counts" calls results want; exit 1; end
 return
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
::requires "src/CForeignLibc.cls"
