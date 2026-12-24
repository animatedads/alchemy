/* tools.rex -- stepping back, the ledger, dummies, faults and the hook.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
n = 0; bad = 0; nl = "0a"x
h = "#import <Foundation/Foundation.h>" || nl
s = h || "int main() { @autoreleasepool {" || nl || " int x = 1;" || nl || " x = 5;" || nl || " NSObject *o = [NSObject new];" || nl || " x = 7;" || nl || ' printf("%d\n", x); } return 0; }'
d = .OcSession~new(s)
r = d~goTo(4)
call check "stopped", r["outcome"] r["line"], "STOPPED 5"
call check "the value then", var(r, "x"), 5
r = d~step; r = d~step; call check "a step on", var(r, "x"), 7
call check "the object", var(r, "o")~word(1), "NSObject"
r = d~back; r = d~back; call check "and back", var(r, "x") d~position, "5 4"
r = d~goTo(1); r = d~toLine(7); call check "run to a line", r["line"] var(r, "x"), "7 7"
w = d~writes("x"); call check "who wrote x", w[1][3] w[1][5] w[1][6] w~items, "6 5 7 3"
r = d~finish; call check "the end", r["outcome"] r["output"], "RETURN 7" || nl
r = d~toLine(99); call check "a line never reached", r == .nil, 1
d = .OcSession~new(h || 'int main() { int a = 0, b = 0;' || nl || 'scanf("%d", &a);' || nl || 'scanf("%d", &b);' || nl || 'return a + b; }'); d~input = "3 4"
r = d~finish; r = d~goTo(1); r = d~toLine(4); call check "input, and back", var(r, "a") var(r, "b"), "3 0"
d~input = "8 9"; r = d~finish; call check "other input", r["value"], 17

s = h || "int fetch(void);" || nl || "@interface Net : NSObject" || nl || "- (NSString *)get:(int)k;" || nl || "@end" || nl || "@implementation Net" || nl || '- (NSString *)get:(int)k { return @"real"; }' || nl || "@end" || nl || 'int main() { @autoreleasepool { Net *t = [Net new]; for (int i = 0; i < 3; i++) printf("%d %s\n", fetch(), [[t get:i] UTF8String]); } return 0; }'
e = .OcEngine~new; r = e~run(s); call check "no dummy", r["code"], "UNDECLARED"
e = .OcEngine~new; e~dummy("fetch", 1, 2); e~dummy("-[Net get:]", "canned"); r = e~run(s)
call check "dummies", r["output"], "1 canned" || nl || "2 canned" || nl || "2 canned" || nl
e = .OcEngine~new; e~dummyThrows("fetch", "NetDown", "no line"); r = e~run(s); call check "a dummy that throws", r["outcome"] r["name"], "EXCEPTION NetDown"

s = h || 'int main() { @autoreleasepool { NSMutableArray *a = [[NSMutableArray alloc] init]; NSMutableArray *b = [[NSMutableArray alloc] init]; printf("%d %d\n", a != nil, b != nil); @try { [b addObject:@1]; [a addObject:@2]; } @catch (NSException *x) { printf("%s\n", [x.name UTF8String]); } printf("%d\n", (int)a.count); } return 0; }'
e = .OcEngine~new; e~failAlloc = 2; r = e~run(s); call check "alloc fails", r["output"], "1 0" || nl || "1" || nl
e = .OcEngine~new; e~throwAt = 7; r = e~run(s); call check "a fault put in", r["output"], "1 1" || nl || "InjectedFault" || nl || "0" || nl

e = .OcEngine~new; e~hook = .Guard~new("write", "x"); r = e~run(h || "int main() {" || nl || "int y = 1;" || nl || "int x = 2;" || nl || "return x; }")
call check "the hook stops a write", r["outcome"] r["code"] r["line"], "REFUSE STOPPED 4"
e = .OcEngine~new; r = e~run(h || "int main() { NSObject *o = [NSObject new];" || nl || "[o retain];" || nl || "[o release]; return 0; }")
call check "a leak and its history", r["notes"][1][3], "an NSObject made here is never freed (retain count 1); kept on line(s) 3; let go on line(s) 4"
say (n - bad) "of" n "tool checks right"
exit bad > 0
var: procedure
  use arg r, name
  do f over r["state"]; do v over f[2]; if v[1] == name then return v[2]; end; end
  return "not there"
check:
  n = n + 1
  if arg(2) \== arg(3) then do; bad = bad + 1; say "WRONG" arg(1) || ": wanted" arg(3) "and got" arg(2); end
  return
::requires "OcDebug.cls"
::class Guard
::method init
  expose k w
  use strict arg k, w
::method before
  expose k w
  use strict arg kind, line, what
  return \(kind == k & what == w)
