/* Direct source-only regression; no native compiler or third-party source. */
count=0; failures=0
call good "struct fields { int x; int y; }; struct fields v={2}; int main(){return v.x+v.y;}",2,"","aggregate partial zero fill"
call good "struct A { int a[2]; }; struct B { struct A a; int z; }; int main(){struct B b={{{3,4}},5}; return b.a.a[1]+b.z;}",9,"","nested aggregate"
call good "struct S {int a; int b;}; int main(){struct S v[2]={{2,3},{4}};return v[0].b+v[1].a+v[1].b;}",7,"","array of structs"
call bad "struct S{int a;}; int main(){struct S x={1,2};return 0;}","DECL: too many struct initializers"
call good 'int main(){char b[12]; int n=sprintf(b,"%04d %X %o",-7, (unsigned)15,(unsigned)8); puts(b);return n;}',9,"-007 F 10"||"0a"x,"integer field formats"
call good 'int main(){char b[4];int n=snprintf(b,4,"abcdef");puts(b);return n;}',6,"abc"||"0a"x,"snprintf truncation"
call good 'int main(){return snprintf(0,0,"abcdef");}',6,"","zero-size permits null"
call bad 'int main(){char b[3];sprintf(b,"abc");return 0;}',"UB_BOUNDS"
call bad 'int main(){char b[10]="abc";sprintf(b,"%s",b);return 0;}',"UB_OVERLAP"
call bad 'int main(){char b[8];int n; sprintf(b,"%n",&n);return 0;}',"SEC_FORMAT_N"
call bad 'int main(){sprintf("abc","a");return 0;}',"UB_READONLY"
call good "#"||"0a"x||"int main(){return 1;}",1,"","null directive"
call bad 'int main(){char b[8];sprintf(b,"%c",getchar());printf(b);return 0;}',"SEC_TAINT", "x"
say count "checks," failures "failures"
exit (failures>0)
good: procedure expose count failures
 use strict arg src,want,out,label
 count+=1; e=.CEngine~new
 signal on syntax name failedGood
 got=e~run(src)
 if got=want & e~output==out then say "PASS" label
 else do; say "FAIL" label got c2x(e~output); failures+=1; end
 return
failedGood:
 say "FAIL" label condition("O")~message
 failures+=1; return
bad: procedure expose count failures
 use strict arg src,want,input=""
 count+=1; e=.CEngine~new; e~input=input
 signal on syntax name failedBad
 v=e~run(src); say "FAIL expected" want; failures+=1; return
failedBad:
 msg=condition("O")~message
 if pos(want,msg)>0 then say "PASS" want
 else do; say "FAIL expected" want "got" msg; failures+=1; end
 return
::requires "src/CInterpreter.cls"
