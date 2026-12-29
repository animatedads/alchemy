/* v0.37 const pointers to structs, const struct objects, nested read-only. */
count=0; failures=0
H="struct S{int x;struct{int y;} in;int a[3];};"
call good H "int f(const struct S *p){return p->x+p->in.y+p->a[1];} int main(){const struct S s={3,{4},{5,6,7}};return f(&s);}",13,"const struct pointer and object"
call good 'int g(const char *const *v){return v[0][0];} int main(){const char *w="hi";return g(&w);}',104,"const char *const * parameter"
call bad H "int f(const struct S *p){p->x=9;return 0;} int main(){struct S m={1,{2},{3,4,5}};return f(&m);}","TYPE_CONST"
call bad H "int f(const struct S *p){p->in.y=9;return 0;} int main(){struct S m={1,{2},{3,4,5}};return f(&m);}","TYPE_CONST"
call bad H "int f(const struct S *p){p->a[1]=9;return 0;} int main(){struct S m={1,{2},{3,4,5}};return f(&m);}","TYPE_CONST"
call bad H "int f(const struct S *p){int *q=&p->x;*q=9;return 0;} int main(){struct S m={1,{2},{3,4,5}};return f(&m);}","TYPE_CONST"
call bad H "int main(){const struct S s={3,{4},{5,6,7}};s.in.y=9;return 0;}","TYPE_CONST"
call bad H "int main(){const struct S s={3,{4},{5,6,7}};s.a[0]=9;return 0;}","TYPE_CONST"
call bad "int g(const char *const *v){v[0][0]=65;return 0;} int main(){const char *w=""hi"";return g(&w);}","TYPE_CONST"
call bad "int g(const char *const *v){v[0]=0;return 0;} int main(){const char *w=""hi"";return g(&w);}","TYPE_CONST"
call good H "int f(const struct S s){return s.x+s.in.y;} int main(){struct S m={1,{2},{3,4,5}};return f(m);}",3,"const struct by value"
call bad H "int f(const struct S s){s.x=9;return 0;} int main(){struct S m={1,{2},{3,4,5}};return f(m);}","TYPE_CONST"
say count "checks," failures "failures"
exit (failures>0)
good: procedure expose count failures
 use strict arg src,want,label
 count+=1; e=.CEngine~new
 signal on syntax name failedGood
 got=e~run(src)
 if got=want then say "PASS" label
 else do; say "FAIL" label got; failures+=1; end
 return
failedGood:
 say "FAIL" label condition("O")~message; failures+=1; return
bad: procedure expose count failures
 use strict arg src,want
 count+=1; e=.CEngine~new
 signal on syntax name failedBad
 v=e~run(src); say "FAIL expected" want; failures+=1; return
failedBad:
 msg=condition("O")~message
 if pos(want,msg)>0 then say "PASS" want
 else do; say "FAIL expected" want "got" msg; failures+=1; end
 return
::requires "src/CInterpreter.cls"
