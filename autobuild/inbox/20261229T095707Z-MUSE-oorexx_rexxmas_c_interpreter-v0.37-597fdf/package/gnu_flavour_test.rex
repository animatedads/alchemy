/* v0.36 tests. Architecture: Tom Dyer. Implementation: Claude (Fable 5.2). No external compiler.
   Expected values were taken from gcc 13.3 on x86-64 Linux while the tests were written. */
nl="0a"x
iso=.CDialect~new; g=.CDialectGnu~new
/* a function that runs off its end: defined when the caller does not use the value */
call run iso,'int f(int x){ if (x) return 1; } int main(){ f(0); f(1); return 0; }',0,"value of a call not used: running off the end is defined"
call reject iso,'int f(int x){ if (x) return 1; } int main(){ int y = f(0); return y; }',"UB_RETURN","value used after running off the end is refused"
call reject iso,'int g(void){} int f(void){ return g(); } int main(){ f(); return 0; }',"UB_RETURN","value passed on by return is used"
/* enumerations on the Linux LP64 ABI */
call run iso,'enum E {A, B}; int main(){ enum E e = A; return (e - 1 < 0) + 2 * (A - 1 < 0) + 4 * (sizeof(e) == 4); }',6,"enum without negative values is unsigned int, its enumerators are int"
call run iso,'enum E {A=-1, B}; int main(){ enum E e = B; return e - 1 < 0; }',1,"enum with a negative value is int"
call run iso,'enum E {A=148, B}; struct S { enum E c : 8; int d : 8; unsigned u : 8; }; int main(){ struct S s; s.c = B; s.d = 149; s.u = 149; return (s.c == 149) + 2 * (s.d == -107) + 4 * (s.u == 149); }',7,"enum bit-field of 8 bits keeps 149"
call run iso,'typedef enum {R, G, B} C; C next(C c){ return (C)((c + 1) % 3); } int main(){ C c = B; switch (next(c)) { case R: return 10 + (c > -1); default: return 99; } }',10,"typedef of an enum, switch, comparison with -1 as unsigned"
/* the ISO flavour takes no GNU form */
call reject iso,'int main(){ return ({ 1; }); }',"PARSE","ISO flavour refuses a statement expression"
call reject iso,'enum E; int main(){ return 0; }',"PARSE","ISO flavour refuses an enum named before its definition"
call reject iso,'int f(void) __attribute__((unused)); int f(void){ return 0; } int main(){ return f(); }',"PARSE","ISO flavour refuses __attribute__"
/* the GNU flavour */
call ck g~name=="gnu" & g~abi=="linux-lp64","GNU flavour name and ABI"
call ck g~extension("statement-expression") & \iso~extension("statement-expression"),"extensions are asked by name"
call ck \.CDialectGnu~new("c17","attribute")~extension("attribute"),"one extension can be left out"
call run g,'int main(){ return __GNUC__ == 13 && __x86_64__ == 1 && __LP64__ == 1; }',1,"GNU predefined macros"
call run g,'int main(){ int a = ({ int t = 3; t * 2; }); int b = ({ 5; }) + ({ int k = a; k; }); return a * 10 + b; }',71,"statement expression value"
call run g,'int main(){ int a = 4; return 1 ? ({ a * 2; }) : 0; }',8,"statement expression in a conditional"
call reject g,'int f(int x){ return ({ if (x) return 7; x; }); } int main(){ return f(1); }',"GNU_STATEMENT_EXPRESSION","jump out of a statement expression is refused by name"
call run g,'int n; void v(void){ n += 2; } int k(void){ n += 1; return 0; } int main(){ int a = 1; a ? k() : v(); a = 0; a ? k() : v(); return n; }',3,"conditional with one void side"
call run g,'enum E; struct S { enum E *p; }; enum E { A, B }; int main(){ enum E x = B; struct S s; s.p = &x; return *s.p; }',1,"enum named before its definition"
call reject g,'enum E; enum E { A = -1 }; int main(){ return 0; }',"PARSE","forward enum that turns out signed is refused by name"
call run g,'__attribute__((noinline)) static int f(int e) __attribute__((unused)); static int f(int e){ return e + 1; } int main(){ __extension__ int z __attribute__((unused)) = f(1); return z; }',2,"harmless attributes and __extension__ are passed over"
call reject g,'struct __attribute__((packed)) P { char c; int i; }; int main(){ return sizeof(struct P); }',"PARSE","attribute packed changes layout and is refused by name"
call reject g,'int x __attribute__((aligned(16))); int main(){ return 0; }',"PARSE","attribute aligned is refused by name"
call run g,'int main(){ int a = 6; return __builtin_expect(a == 6, 1) + (sizeof(__builtin_expect(a, 0)) == 8); }',2,"__builtin_expect gives its first argument as long"
call reject g,'int main(){ int *p = 0; return ({ *p; }); }',"UB_NULL","undefined behaviour stays refused in the GNU flavour"
say "PASS GNU flavour and v0.36 semantics"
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
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CDialectGnu.cls"
