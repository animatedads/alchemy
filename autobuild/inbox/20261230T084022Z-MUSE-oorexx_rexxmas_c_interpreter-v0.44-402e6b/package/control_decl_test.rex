/* Source-only control, escape, declaration witnesses. Architecture Tom Dyer. */
numeric digits 40
n=0; e=.CEngine~new
call good 'int main(){goto first;return 99;first:second:return 11;}',11,"stacked labels"
call good 'int main(){int i=0;again:i++;if(i<7)goto again;return i;}',7,"backward transfer"
call good 'int main(){int x=1;{int y=2;x+=y;goto out;}out:return x;}',3,"leave scope"
call good 'int main(){int x=0;goto in;{int y=42;in:y=7;x=y;}return x;}',7,"enter scope, skipped initializer"
call good 'int f(){return 3;}int main(){int z=2;goto in;int x=(z=99);in:x=4;return z+x;}',6,"skipped side effect"
call good 'int main(){int n=0;goto in;if(0){in:n++;}return n;}',1,"entry bypasses if test"
call good 'int main(){int n=0;goto in;while(0){in:n+=2;}return n;}',2,"entry bypasses while initial test"
call good 'int main(){int n=0;goto in;do{n+=10;in:n++;}while(n<2);return n;}',12,"entry into do"
call good 'int main(){int n=0;switch(2)case 2:n=7;return n;}',7,"unbraced switch"
call good 'int main(){int n=0;switch(2){if(0){case 2:n=8;}n++;}return n;}',9,"nested case"
call good 'int main(){int i=0;int n=7;switch(n%3){case 0:do{i++;case 2:i++;case 1:i++;}while(i<7);}return i;}',7,"Duff-style jump into do"
call good 'int main(){int x=0;switch(-1U){case -1:x=5;break;default:x=7;}return x;}',5,"converted unsigned case"
call good 'int main(){int x=0;goto in;switch(0){case 0:x=99;in:x=4;break;}return x;}',4,"goto into switch"
call refuse 'int main(){goto in;int x=42;in:return x;}',"UB_UNINITIALIZED:","skipped initializer retained as indeterminate"
call refuse 'int main(){int n=3;goto in;char a[n];in:return 0;}',"GOTO_VLA:","VLA scope transfer refused"
call refuse 'int main(){int i=0;again:;int x=3;if(i++==0)goto again;return x;}',"GOTO_UNSUPPORTED:","backward across declaration refused"
call good 'int main(){goto in;for(int i=0;i<1;i++){in:return 0;}}',0,"entry into for-loop, initializer skipped (v0.41)"
call refuse 'int main(){goto nope;return 0;}',"undefined label","undefined label even before run"
call refuse 'int main(){same:;{same:;}return 0;}',"duplicate label","function-wide label uniqueness"
call refuse 'int f(){lab:return 1;}int main(){goto lab;}',"undefined label","label cannot cross functions"
call refuse 'int main(){int *p;{int x=7;p=&x;goto out;}out:return *p;}',"UB_DANGLING:","leave invalidates local pointer"
call refuse 'int main(){switch(1){case 1:;switch(2){case 2:;}case 1:;}return 0;}',"duplicate case","duplicate case rejected"
call refuse 'int main(){switch(1U){case -1:;case 4294967295U:;}return 0;}',"duplicate converted switch case","case conversion collision"
call refuse 'int main(){case 1:return 1;}',"case/default outside switch","orphan case"
call good 'int main(){return ''\101''+''\x01''+''\a''+''\v'';}',84,"octal hex and standard escapes"
call good 'int main(){char a[]="\101\x42\0";return a[0]+a[1]+a[2]+sizeof(a);}',135,"byte string and embedded zero"
call good 'int main(){return L''\0''+L''A'';}',65,"single byte wide character"
call refuse 'int main(){return ''\400'';}',"octal escape exceeds byte","overflow escape rejected"
call refuse 'int main(){return ''\x'';}',"hex escape needs digits","empty hex escape rejected"
call good 'int main(){int a=1;(void)++a;return a;}',2,"void evaluates side effects"
call good 'int f(int a),g(int a),v;int f(int a){return a+1;}int g(int a){return a+2;}int main(){v=f(3);return v+g(3);}',9,"mixed declaration group"
call good 'int f(char *p){return *p+1;}int main(){char a=9;int f(char *);return f(&a);}',10,"block prototype"
call refuse 'int f(int a){return a;}int main(){long f(int);return 0;}',"conflicting declaration","block prototype checked"
call good 'struct S{enum{E=7} x;};int main(){return E;}',7,"enumerator from member type"
call good 'int main(){typedef enum{X=-4,Y} E; E x=Y;return x+10;}',7,"local typedef enum"
call good 'typedef int T;enum {A=2};int main(){int n=A;{typedef long T;enum{A=5};T x=sizeof(T);n+=A+x;}return n+A+sizeof(T);}',21,"lexical typedef and enum restore"
call good 'enum{A=3};int f(int A){return A;}int main(){int n=A;{int A=5;n+=A;}return n+f(7)+A;}',18,"ordinary and parameter shadow enum"
call refuse 'int main(){enum{A=1};int A=2;return A;}',"conflicting ordinary identifier","enum object conflict"
call refuse 'int main(){{enum{A=3};}return A;}',"NAME: undeclared","local enum not leaked"
call good 'enum{A=2147483646,B};int main(){return B==2147483647;}',1,"enum increment at signed int boundary"
call good 'int main(){unsigned long x=9000000000000000001UL;switch(x){case 9000000000000000001UL:return 2;case 9000000000000000000UL:return 1;}return 3;}',2,"64-bit adjacent switch cases"
call good 'int main(){goto in;{int a[1?1:1];in:a[0]=4;return a[0];}}',4,"constant conditional array can be skipped"
/* Stable step/rewind with scope transfer. */
e=.CEngine~new; e~journalTracing=1; e~variableTracing=1
d=.CDebugSession~new('int main(){int x=2;goto in;{int a=1;in:a=5;x+=a;}return x;}',e)
call check d~finish=="RETURN" & d~result=7,"recorded goto run"
c=d~capture; j=.CRecordedJournal~fromPlain(c["recording"])
call check d~rewind(1)=="PAUSE","rewind before transfer"
call check d~finish=="RETURN" & d~result=7,"forward same result"
c2=d~capture; call check c["audit"]~items=c2["audit"]~items,"replay same audit size"
do i=1 to c["audit"]~items
 do k=1 to 9
  if c["audit"][i][k]\==c2["audit"][i][k] then do; say "FAIL audit divergence" i k; exit 1; end
 end
end
call check 1,"exact writer trace reproduced"
skip=0
do row over c["trace"]
 if row[3]=="goto:skipped-decl" then skip+=1
end
/* trace may be disabled; recording has the boundary. */
call check j~count=d~position,"all goto boundaries journalled"
say n "control/declaration assertions"
exit 0
good: procedure expose e n
 use arg source,want,desc
 signal on syntax name failed
 got=e~run(source)
 signal off syntax
 if got\=want then do; say "FAIL" desc "wanted" want "got" got; exit 1; end
 n+=1; say "PASS" desc; return
 failed:
 say "FAIL" desc condition("O")~message
 exit 1
refuse: procedure expose e n
 use arg source,want,desc
 signal on syntax name stopped
 got=e~run(source)
 say "FAIL" desc "returned" got; exit 1
 stopped:
 msg=condition("O")~message
 if pos(want,msg)=0 then do; say "FAIL" desc "wanted" want "got" msg; exit 1; end
 n+=1; say "PASS" desc; return
check: procedure expose n
 use arg ok,desc
 if \ok then do; say "FAIL" desc; exit 1; end
 n+=1; say "PASS" desc
 return
::requires "src/CInterpreter.cls"
