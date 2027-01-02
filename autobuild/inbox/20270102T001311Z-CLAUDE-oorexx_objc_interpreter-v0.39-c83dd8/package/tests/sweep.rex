/* sweep.rex -- what the library makes, one expression at a time, in a pool of its own: nothing may be left at the end, nothing let go twice.
 *  tests/sweep/made.txt: 0 or 1 (does it have to be released?), a tab, an expression; failing.txt: initialisers that answer nil.
 *  Each is tried without ARC and with it.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse source . . me; here = me~left(me~lastPos("/")); n = 0; bad = 0; nl = "0a"x
do name over .array~of("made", "failing"); f = here"sweep/"name".txt"
  do while lines(f) > 0
    parse value linein(f) with r "09"x x; if x == "" then iterate
    do arc = 0 to 1; n = n + 1
      give = ""; if r = 1 & \arc then give = "[z release];"
      say2 = try(arc, x, give); if say2 \== "" then do; bad = bad + 1; say "WRONG" word("mrc arc", arc + 1) x":" say2~left(200); end
    end
  end
  call stream f, "c", "close"
end
say n - bad "of" n "things of the library are made and gone"; exit bad > 0
try: procedure expose nl
  use arg arc, x, give
  a = "// -fno-objc-arc" || nl; open = "NSAutoreleasePool *p = [NSAutoreleasePool new];"; close = "[l release]; [d release]; [s release]; [da release]; [o release]; [k release]; [p drain];"; if arc then do; a = ""; open = "@autoreleasepool {"; close = "}"; x = x~changeStr("autorelease]", "self]"); end
  src = a || "#import <Foundation/Foundation.h>" || nl || "int main(void) {" open "unichar u[2] = { 65, 66 }; NSString *o = [[NSMutableString alloc] initWithString:@""oo""], *k = [[NSMutableString alloc] initWithString:@""kk""]; id oo[2] = { o, o }; NSArray *l = [[NSArray alloc] initWithObjects:o, nil]; NSDictionary *d = [[NSDictionary alloc] initWithObjectsAndKeys:o, k, nil]; NSSet *s = [[NSSet alloc] initWithObjects:o, nil]; NSData *da = [[NSData alloc] initWithBytes:""ab"" length:2];" || nl || "{ id z =" x "; [z self];" give "}" || nl || close "return 0; }"
  e = .OcEngine~new; r = e~run(src); t = ""; if r["outcome"] \== "RETURN" then t = r["outcome"] r["code"] r["what"]
  do q over r["notes"]; if q[1]~pos("LEAK") + q[1]~pos("CYCLE") + q[1]~pos("LEFT") + q[1]~pos("RELEASE") > 0 then t = t q[1] q[2] q[3]; end
  return t
::requires "OcEngine.cls"
