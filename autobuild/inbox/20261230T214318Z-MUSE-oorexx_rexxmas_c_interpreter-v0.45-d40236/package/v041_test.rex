/* v0.41 tests. Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT,
   v0.36 Claude (Fable 5.2), v0.37+ Muse. No external compiler is invoked;
   expected values were checked against gcc 13.3 on x86-64 Linux while
   the tests were written. Statement expressions are GNU flavour only;
   the ISO flavour and a GNU flavour without the extension refuse them. */
nl="0a"x
iso=.CDialect~new; g=.CDialectGnu~new
/* jumps out of ({ .. }): return, break, continue, goto */
call run g,'int f(int x){return ({if(x)return 7;x;});}int main(){return f(1)*10+f(0);}',70,"return out of a statement expression"
call run g,'int main(){int n=0;while(1){n=({n=5;break;1;});n=9;}return n;}',5,"break out, rest of the expression and statement not run"
call run g,'int main(){int n=0;for(int i=0;i<5;i++)n+=({if(i==2)continue;1;});return n;}',4,"continue out of a statement expression in a for body"
call run g,'int main(){int x=3;x=({goto out;1;});x=9;out:return x;}',3,"goto out of a statement expression, assignment not done"
call run g,'int main(){int n=0;switch(2){case 2:n=({break;5;});n=9;break;default:n=7;}return n;}',0,"break out of a statement expression breaks the switch"
call run g,'int main(){int n=0;int x=0;while(n<3){n++;switch(n){case 2:x=({continue;1;});x=9;break;default:x=n;}}return x*10+n;}',33,"continue out through a switch reaches the loop"
call run g,'int g2(int a,int b){return a*10+b;}int main(){int n=0;while(1){n=g2(({break;1;}),9);n=9;}return n;}',0,"break out of a statement expression in a call argument"
call run g,'int main(){int n=0;while(1){int x=({break;1;});n=9;}return n;}',0,"break out of a statement expression in a declaration initializer"
/* a jump in a controlling expression belongs to the enclosing loop or
   switch, never to the one it controls (GCC rejects it with none) */
call run g,'int main(){int n=0;while(n<5){while(({break;1;}))n=99;n+=1;break;}return n;}',0,"break in a while test breaks the outer loop"
call run g,'int main(){int n=0;while(n<3){n++;while(({continue;1;}))n=99;}return n;}',3,"continue in a while test continues the outer loop"
call run g,'int main(){int n=0;while(1){for(int i=0;i<9;i+=({break;1;}))n++;n+=10;break;}return n;}',1,"break in a for increment breaks the outer loop"
call run g,'int main(){int n=0;while(1){for(int i=({break;0;});i<3;i++)n++;n=9;}return n;}',0,"break in a for initializer breaks the outer loop"
call run g,'int main(){int n=0;while(n<5){n++;switch(({if(n==2)break;n;})){case 1:break;default:n+=100;}}return n;}',2,"break in a switch test breaks the outer loop"
call reject g,'int main(){int n=0;while(({if(n>2)break;1;}))n++;return n;}',"PARSE: loop control","break in a while test with no enclosing loop refused"
call reject g,'int main(){int x=({break;1;});return x;}',"PARSE: loop control","break with no loop or switch refused"
/* goto within one, including into a loop in dead code (00213) */
call run g,'int main(){return ({int i=0;lab:i++;if(i<3)goto lab;i;});}',3,"goto backward within a statement expression"
call run g,'int main(){return ({goto lab;int x=99;lab:x=5;x;});}',5,"goto forward over a declaration within a statement expression"
call run g,'int main(){int n=0;int i=({int j=1;if(0){while(j--){n+=10;lab:n+=1;}}if(j>=0)goto lab;j;});return n;}',12,"goto into a while loop inside a statement expression (00213)"
call run g,'int main(){return ({int y=({goto lab;1;});y=9;lab:y=5;y;});}',5,"goto out of a nested statement expression to a label in the outer one"
call reject g,'int main(){int x=0;goto in;x=({in:x=5;6;});return x;}',"GNU_STATEMENT_EXPRESSION: jump into","jump into a statement expression refused by name"
call reject g,'int main(){int a=({goto in;1;});int b=({in:2;});return a+b;}',"GNU_STATEMENT_EXPRESSION: jump into","jump into a sibling statement expression refused by name"
call reject g,'int main(){return ({goto nope;1;});}',"undefined label","undefined label inside a statement expression"
call reject g,'int main(){lab:;return ({lab:1;});}',"duplicate label","label in a statement expression is function-wide"
call reject g,'int main(){int x=0;switch(1){x=({case 1:x=5;6;});}return x;}',"GNU_STATEMENT_EXPRESSION: case label","case label inside a statement expression refused by name"
call run g,'int main(){return ({int x=0;switch(1){case 1:x=5;break;}x;});}',5,"switch and case inside a statement expression"
/* value, declarations, nesting, side-effect order, type */
call run g,'int main(){int n=0;int x=({n=n*10+1;n=n*10+2;n;});return x*100+n;}',1212,"side effects in a statement expression in order"
call run g,'int main(){return ({int a=2;({int b=3;a*b;});});}',6,"nested statement expressions with declarations"
call run g,'int main(){int n=0;while(n<3)n+=({int i=0;while(1){i++;if(i>1)break;}i;});return n;}',4,"break of a loop inside a statement expression stays inside"
call run g,'int main(){return ({int y=3;lab:y;});}',3,"labelled last expression gives the value"
call run g,'struct S{int x;};int main(){struct S s=({struct S t;t.x=7;t;});return s.x;}',7,"struct value out of a statement expression"
call run g,'int main(){return sizeof(({int t=3;t*2;}))==4;}',1,"sizeof a statement expression that declares a name"
call run g,'int main(){long x=1;return sizeof(({int x=2;x;}))==4&&x==1;}',1,"declared name shadows in the type of a statement expression"
call run g,'int main(){return 1?({int t=3;t;}):0;}',3,"statement expression that declares a name in a conditional"
call run g,'int main(){return _Generic(({int t=1;t;}),int:7,default:9);}',7,"statement expression that declares a name in _Generic"
call run g,'int main(){return sizeof(({int b[3];b;}))==12;}',1,"array declared in a statement expression keeps its extent in sizeof"
call reject g,'int main(){int n=3;return sizeof(({int a[n];a;}));}',"GNU_STATEMENT_EXPRESSION: the type","sizeof a statement expression declaring a VLA refused by name"
call run g,'int f(int x){if(x)return 1;}int main(){({f(0);});return 7;}',7,"discarded statement expression, call value unused"
call run g,'int main(){int n=0;({n=5;});return n;}',5,"void statement expression as a statement"
call reject g,'int main(){int x=({;});return x;}',"TYPE: void value","void statement expression assigned refused"
call reject g,'int main(){int*p=({int x=3;&x;});return *p;}',"UB_DANGLING","pointer to a statement-expression local dangles"
/* lvalue form: only empty statements before the last expression */
call run g,'int main(){int x=1;({x;})=5;return x;}',5,"statement expression as an lvalue"
call run g,'int main(){int x=1;({;x;})++;return x;}',2,"empty statement before the lvalue expression"
call run g,'struct S{int x;};int main(){struct S s;s.x=1;({s;}).x=5;return s.x;}',5,"member of a statement-expression lvalue"
call run g,'int main(){int x=1;int*p=&({x;});*p=5;return x;}',5,"address of a statement-expression lvalue"
call reject g,'int main(){int x=1;({int t=2;x;})=5;return x;}',"TYPE: lvalue required","statement expression with a declaration is not an lvalue"
call reject g,'int main(){int x=1;({x=2;x;})=5;return x;}',"TYPE: lvalue required","statement expression with a statement is not an lvalue"
/* where GCC has no statement expression at all */
call reject iso,'int main(){return ({1;});}',"PARSE","ISO flavour refuses a statement expression"
call reject .CDialectGnu~new("c17","statement-expression"),'int main(){return ({1;});}',"PARSE","statement expression refused when the extension is left out"
call reject g,'int x=({1;});int main(){return x;}',"GNU_STATEMENT_EXPRESSION: ({ .. }) only inside a function","statement expression at file scope refused by name"
call reject g,'int f(void){static int x=({return 7;3;});return x;}int main(){return f();}',"GNU_STATEMENT_EXPRESSION: jump out","jump out of a statement expression in a static initializer refused by name"
call out g,'#include <stdio.h>'||nl||'int main(){int n=0;while(1){printf("a");n=({printf("b");break;1;});printf("c");}printf("d");return 0;}',"abd","output before a break out of a statement expression, none after"
/* goto into a for-loop body (00213); standard C, both flavours */
call run iso,'int main(){int n=0;int i=9;goto in;for(i=0;i<3;i++){n++;in:n+=10;}return n*10+i;}',110,"goto into a for body, then increment and test"
call run iso,'int main(){int n=0;int i=9;goto in;for(i=0;i<3;i++){n++;in:if(n==1)continue;n+=10;}return n*10+i;}',110,"continue after entry into a for body runs the increment"
call run iso,'int main(){int n=0;goto in;for(int i=0;i<3;i++){in:n=5;break;}return n;}',5,"break after entry into a for body"
call run iso,'int main(){int n=0;goto in;for(int i=0;i<3;i++){in:i=2;n++;}return n;}',1,"for declaration made uninitialized on entry, then assigned"
call reject iso,'int main(){goto in;for(int i=0;i<3;i++){in:return i;}}',"UB_UNINITIALIZED","skipped for initializer retained as indeterminate"
say "PASS v0.41 statement-expression jumps, type and lvalue, goto into for"
exit 0
::routine run
 use strict arg f,source,expected,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(source,f),f)
 if c["status"]\=="RETURN" | c["result"]\=expected then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="RETURN" & c["result"]=expected,msg
::routine reject
 use strict arg f,source,reason,msg
 c=.CWorkerRecipe~run(.CWorkerRecipe~create(source,f),f)
 if c["status"]\=="REFUSE" | pos(reason,c["result"])=0 then say "DETAIL" c["status"] c["result"]
 call ck c["status"]=="REFUSE" & pos(reason,c["result"])>0,msg
::routine out
 use strict arg f,source,expected,msg
 e=.CEngine~new; e~dialect=f
 signal on syntax name outbad
 e~run(source)
 call ck e~output==expected,msg
 return
outbad:
 c=condition("O"); say "DETAIL" c~message; call ck 0,msg
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CDialectGnu.cls"
