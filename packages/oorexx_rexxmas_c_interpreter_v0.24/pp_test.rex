/* Direct source-only regression; no native compiler or third-party source. */
count=0; failures=0
nl="0a"x
call good "#define SUM(a,...) a+(__VA_ARGS__)"||nl||"int main(){return SUM(4,5);}",9,"","variadic macro"
call good "#define V(...) __VA_ARGS__"||nl||"int f(int a,int b){return a+b;} int main(){return f(V(3,4));}",7,"","variadic comma sequence"
call good "#define IGNORE(x) 7"||nl||"#define BAD BAD"||nl||"int main(){return IGNORE(BAD);}",7,"","unused macro argument not expanded"
call good "#define STR(x) #x"||nl||'int main(){puts(STR(a +  b));return 0;}',0,"a + b"||nl,"stringify whitespace"
call good "#define N 7"||nl||"#define S(x) #x"||nl||"#define X(x) S(x)"||nl||'int main(){puts(S(N));puts(X(N));return 0;}',0,"N"||nl||"7"||nl,"raw versus expanded stringify"
call good "#define CAT(a,b) a##b"||nl||"int main(){int ab=9;return CAT(a,b);}",9,"","paste identifier"
call good "#define CAT(a,b) a##b"||nl||"#define XCAT(a,b) CAT(a,b)"||nl||"#define A a"||nl||"int main(){int ab=7;return XCAT(A,b);}",7,"","paste after expansion"
call good "#define CAT(a,b) a##b"||nl||"#define XX(x) CAT(x,y)"||nl||"int main(){int zy=42;return CAT(X,X)(z);}",42,"","rescan callable pasted name"
call good "#define P(a,b) a##b"||nl||"int main(){int a=4;return P(a,)+P(,a);}",8,"","empty paste placemarkers"
call good "#define ADD(a,b) ((a)+\"||nl||"(b))"||nl||"int main(){return ADD(2,3);}",5,"","line splicing"
call good '#include <stdio.h> // comment'||nl||'int main(){puts("/* literal */");return 0;}',0,"/* literal */"||nl,"directive comments and literals"
call good "#if 0"||nl||"/* #endif"||nl||"*/"||nl||"#endif"||nl||"int main(){return 1;}",1,"","inactive comment not directive"
call good "#define N 100"||nl||"#line N"||nl||"#if __LINE__ != 100"||nl||"#error bad line"||nl||"#endif"||nl||"int main(){return __LINE__;}",103,"","logical line and physical source separation"
call good "#define M __LINE__"||nl||"int main(){return M;}",2,"","macro line at invocation"
call good '#define A 1'||nl||'#pragma push_macro("A")'||nl||'#undef A'||nl||'#define A 2'||nl||'#pragma pop_macro("A")'||nl||"int main(){return A;}",1,"","pragma macro stack"
call bad "#define P(a,b) a##b"||nl||"int main(){return P(1,+);}","PP: ##"
call bad "#define S(a) #b"||nl||"int main(){return S(1);}","PP: #"
call bad "#define A A"||nl||"int main(){return A;}","PP: recursive"
call bad "#error stop"||nl||"int main(){return 0;}","PP: #error"
call bad 'int main(){return 1 # 2;}',"LEX"
call good "#define S(x) #x"||nl||"#define F(x) S(a x)"||nl||'int main(){puts(F(b));return 0;}',0,"a b"||nl,"substitution retains whitespace boundary"
call good "#line 2147483647"||nl||"int main(){return __LINE__;}",2147483647,"","maximum modeled logical line"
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
