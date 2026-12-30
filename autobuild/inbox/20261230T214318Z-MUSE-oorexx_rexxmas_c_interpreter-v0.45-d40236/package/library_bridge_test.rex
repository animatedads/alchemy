/* Default source-only qualification, no foreign runtime installed. */
numeric digits 40
n=0
e=.CEngine~new
call value 'int main(){return abs(-8)+labs(-20L)+llabs(-30LL);}',58
call value 'int main(){return labs(-9223372036854775807L)==9223372036854775807L;}',1
call value 'int main(){return memcmp("a\0b","a\0c",3)<0;}',1
call value 'int main(){unsigned char a[2]={255,0};unsigned char b[2]={1,0};return memcmp(a,b,2)>0;}',1
call value 'int main(){char a[1]={65};char b[1]={66};return strncmp(a,b,10)<0;}',1
call value 'int main(){return strncmp("a","abc",8)<0;}',1
call value 'int main(){return strspn("aabcc","ab")+strcspn("abcde","d");}',6
call value 'int main(){return strspn("a","")+strcspn("abc","");}',3
call value 'int abs(int x){return 42;} int main(){return abs(-8);}',42
call value 'int main(){int a=1;int b=2;return memcmp(&a,&b,sizeof(int))<0;}',1
call refuse 'int main(){return abs(-2147483647-1);}',"UB_OVERFLOW:"
call refuse 'int main(){char a[1];return memcmp(a,"a",1);}',"UB_UNINITIALIZED:"
call refuse 'int main(){return memcmp("a","b",5);}',"UB_BOUNDS:"
call refuse 'int main(){return strspn(0,"a");}',"UB_NULL:"
call refuse 'int main(){char a[1]={65};return strcspn(a,"b");}',"UB_BOUNDS:"
call refuse 'int main(){return memcmp("a","b",-1);}',"LIMIT_COPY:"
call refuse 'int main(){return abs();}',"TYPE:"
e=.CEngine~new; e~registerSink("consume",1,"external")
e~registerDummy("consume",1,0); e~input="Z"
call refuse 'int main(){return consume(abs(getchar()));}',"SEC_TAINT:"
/* The interpreter can consume a historical native result without any native
   runtime in the process. This fixture is not evidence of native execution. */
rows=.array~of(.array~of(1,4,"FOREIGN_CALL","abs","main#1/library:abs",1,"fixture",.CForeignReplay~payloadKey(.array~of(-12)),0),.array~of(2,4,"FOREIGN_RETURN","abs","main#1/library:abs",1,"fixture",12,1))
rp=.CForeignReplay~new(rows); e=.CEngine~new; e~foreignProvider=rp
call value 'int main(){return abs(-12);}',12
call value 'int main(){return abs(-12);}',12
call refuse 'int main(){return abs(-13);}',"FOREIGN_REPLAY:"
call refuse 'int main(){return abs(-12)+abs(-12);}',"FOREIGN_REPLAY:"
say n "library contract checks"
exit 0
value: procedure expose e n
 use arg source,want
 got=e~run(source)
 if got\=want then raise syntax 93.900 additional("FAIL expected" want "got" got source)
 n+=1; say "PASS library value" n
 return
refuse: procedure expose e n
 use arg source,want
 signal on syntax name stopped
 got=e~run(source)
 signal off syntax
 say "FAIL expected" want "got" got
 exit 1
 stopped:
 msg=condition("O")~message
 if pos(want,msg)=0 then do; say "FAIL expected" want "got" msg; exit 1; end
 n+=1; say "PASS library refusal" n want
 return
::requires "src/CInterpreter.cls"
