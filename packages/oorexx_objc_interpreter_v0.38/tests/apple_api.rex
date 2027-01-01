/* apple_api.rex DIR -- this interpreter against a proxy of Apple's API: surface.tsv, examples.tsv, raises.tsv.
 *  Architecture: Tom Dyer. The API files: Muse (lane apple-api-proxy). This reader: Claude (Opus 5.6), 2026-12-26.
 *  LACK   a class, method, property, function or constant of theirs that is not here
 *  DIFFER an example, constant or exception that comes out otherwise
 *  SUPER  a class that has another superclass there than here
 *  Whole classes that are not here (AppKit) are counted and not listed. */
parse arg dir .; numeric digits 30
e = .OcEngine~new; r = e~run("int main() { return 0; }", ""); known = .OcParse~foundation~makeArray(" ")
lack = 0; differ = 0; n = 0; away = .set~new; up = .directory~new; more = .directory~new; supers = .array~new
do l over text(dir"/surface.tsv")
  parse value l with kind "09"x a "09"x b "09"x c "09"x d "09"x .
  select case kind
    when "CLASS" then do; up[a] = b; if \here(a) then away~put(a); else if b \== "" & b \== "-" then supers~append(a b); end
    when "METHOD" then do
      if away~hasItem(a) then iterate; n = n + 1
      if a == "NSCoder" then a = word("NSKeyedArchiver NSKeyedUnarchiver", 1 + (c~pos("decode") = 1))   /* what a coder is, in a run */
      x = a; do while up~hasIndex(x) & \e~native(x, c, b == "+"); x = up[x]; if x == "" | x == "-" then leave; end
      if \e~native(x, c, b == "+") then do; lack = lack + 1; say "LACK  " b || "[" || a c || "]"; end
    end
    when "PROPERTY" then do
      if a == "NSObjectProtocol" then a = "NSObject"          /* NSObject is what takes it up */
      if away~hasItem(a) then iterate; n = n + 1
      if \e~native(a, b, .false) then if \e~native(a, "is" || b~left(1)~upper || b~substr(2), .false) then do; lack = lack + 1; say "LACK   property" a || "." || b; end
    end
    when "FUNCTION" then do; n = n + 1; if \e~cFunction(a) & a \== "objc_msgSend" then do; lack = lack + 1; say "LACK   function" a; end; end
    when "CONSTANT" then do
      if \c~datatype("W") then do                          /* a text, not a number */
        n = n + 1; q = go("printf('%s', ["~changeStr("'", '"') || a "UTF8String]);"); if q["output"] \== c then do; differ = differ + 1; say "DIFFER constant" a "theirs" c "here" q["output"] q["what"]; end; iterate
      end
      n = n + 1; q = go('printf("%lld", (long long)' a ');')
      if q["code"] == "UNDECLARED" then do; if d~pos("appkit") > 0 then iterate; lack = lack + 1; say "LACK   constant" a; end
      else if q["output"] \== c then do; differ = differ + 1; say "DIFFER constant" a "theirs" c "here" q["output"] q["what"]; end
    end
    otherwise nop
  end
end
do x over supers
  parse var x a b; c = e~classNamed(a); if c == .nil then iterate; if c~up == .nil then iterate
  if c~up~name \== b then do; differ = differ + 1; say "SUPER " a "theirs" b "here" c~up~name; end
end
say n "facts of the surface looked at;" lack "are not here;" away~items "classes are not here at all:" away~makeArray~sort~toString("L", " ")
n = 0
do l over text(dir"/examples.tsv")
  parse value l with kind "09"x a "09"x x "09"x want "09"x . "09"x sure; if kind \== "EXAMPLE" then iterate
  n = n + 1; q = go("tell(" || x || ");"); got = q["output"]~translate(" ", "0a"x)~space(1)~changeStr("( ", "(")~changeStr(" )", ")")
  if q["outcome"] \== "RETURN" then got = q["code"] q["what"]
  if got \== want then do; differ = differ + 1; say "DIFFER" sure x "theirs" want "here" got; end
end
say n "examples run"
n = 0                                                   /* whole programs, from v0.15 on: what NSLog and printf write */
do l over text(dir"/examples.tsv")
  parse value l with kind "09"x f "09"x w "09"x . "09"x sure; if kind \== "PROGRAM" then iterate; n = n + 1
  p = text(dir"/"f)~toString("L", "0a"x); q = .OcEngine~new~run(p); got = .array~new; do x over q["log"]; got~appendAll(x~makeArray("0a"x)); end; if q["output"] \== "" then got~appendAll(q["output"]~makeArray("0a"x)); want = text(dir"/"w); how = q["outcome"] q["code"] q["what"]; if q["outcome"] == "EXCEPTION" then how = "EXCEPTION" q["name"] q["reason"]
  same = got~items = want~items & q["outcome"] == "RETURN"; if same then do i = 1 to got~items; if got[i] \== want[i] then same = .false; end
  if \same then do; differ = differ + 1; say "DIFFER" sure f "theirs" want~toString("L", " / ") "here" got~toString("L", " / ") how; end
end
say n "programs run"
/* how each RAISES line is brought about */
call how "NSArray objectAtIndex:", "[@[] objectAtIndex:0]"; call how "NSString characterAtIndex:", '[@"ab" characterAtIndex:2]'
call how "NSString substringFromIndex:", '[@"ab" substringFromIndex:3]'; call how "NSString substringToIndex:", '[@"ab" substringToIndex:3]'
call how "NSMutableArray addObject:", "[[NSMutableArray array] addObject:nil]"; call how "NSMutableArray insertObject:atIndex:", "[[NSMutableArray array] insertObject:@1 atIndex:1]"
call how "NSMutableArray removeObjectAtIndex:", "[[NSMutableArray array] removeObjectAtIndex:0]"; call how "NSMutableDictionary setObject:forKey:", "[[NSMutableDictionary dictionary] setObject:nil forKey:@1]"
call how "NSMutableDictionary removeObjectForKey:", "[[NSMutableDictionary dictionary] removeObjectForKey:nil]"; call how "NSDictionary initWithObjects:forKeys:", "[[NSDictionary alloc] initWithObjects:@[@1] forKeys:@[]]"
call how "NSString stringByAppendingString:", '[@"a" stringByAppendingString:nil]'; call how "NSObject doesNotRecognizeSelector:", "[[NSObject new] doesNotRecognizeSelector:@selector(foo)]"
call how "NSException raise", '[[NSException exceptionWithName:@"Mine" reason:@"r" userInfo:nil] raise]'; call how "NSMutableString insertString:atIndex:", '[[NSMutableString string] insertString:@"a" atIndex:1]'
call how "NSMutableString deleteCharactersInRange:", "[[NSMutableString string] deleteCharactersInRange:NSMakeRange(0, 1)]"; call how "NSArray subarrayWithRange:", "[@[] subarrayWithRange:NSMakeRange(0, 1)]"
call how "NSData subdataWithRange:", "[[NSData data] subdataWithRange:NSMakeRange(0, 1)]"
call nilled "NSRegularExpression regularExpressionWithPattern:options:error:", '[NSRegularExpression regularExpressionWithPattern:@"(a" options:0 error:&e]'
call nilled "NSJSONSerialization JSONObjectWithData:options:error:", '[NSJSONSerialization JSONObjectWithData:[@"{no" dataUsingEncoding:NSUTF8StringEncoding] options:0 error:&e]'
n = 0
do l over text(dir"/raises.tsv")
  parse value l with kind "09"x a "09"x sign "09"x s "09"x want "09"x why "09"x x "09"x rest; if kind \== "RAISES" then iterate
  if x~left(4) \== "http" then do                       /* from v0.3.1 on each line has its program */
    more[a s] = x; if want == "NIL_AND_ERROR" then call nilled a s, x~changeStr("error:nil]", "error:&e]"); sure = rest~substr(rest~lastPos("09"x) + 1)
  end
  else sure = rest
  if want == "(nil returned, error set)" | want == "NIL_AND_ERROR" then want = "nil 1"
  any = want~left(1) == "("; if any then want = "Mine"
  if \more~hasIndex(a s) then do; say "no program for RAISES" a s; iterate; end
  n = n + 1; q = go("@try {" more[a s] || '; printf("nothing"); } @catch (NSException *e) { printf("%s", e.name.UTF8String); }')
  if q["output"] \== want then if \any | q["output"] == "nothing" then do; differ = differ + 1; say "DIFFER" sure "["a s"]" why "theirs" want "here" q["output"] q["what"]; end
end
say n "exceptions brought about;" differ "answers differ"
exit differ + lack > 0
text: procedure
  use arg f; if \SysFileExists(f) then do; say "there is no" f; exit 2; end
  t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t~makeArray
here: procedure expose known
  use arg c; return known~hasItem(c)
how: procedure expose more
  use arg k, x; more[k] = x; return
nilled: procedure expose more
  use arg k, x; more[k] = "NSError *e = nil; id x =" x || '; printf("%s %d", x ? "one" : "nil", e != nil); return 0; [NSString string]'; return
go: procedure
  use arg body
  s = '#import <Foundation/Foundation.h>' || "0a"x || ,
   'void t_b(BOOL b) { printf("%s", b ? "YES" : "NO"); } void t_i(long long i) { printf("%lld", i); } void t_u(unsigned long long i) { printf("%llu", i); } void t_d(double d) { printf("%g", d); } void t_r(NSRange r) { printf("{%lu, %lu}", r.location, r.length); } void t_o(id o) { printf("%s", o ? [[o description] UTF8String] : "nil"); }' || "0a"x || ,
   '#define tell(...) _Generic((__VA_ARGS__), BOOL: t_b, int: t_i, long: t_i, unsigned long: t_u, unsigned: t_u, long long: t_i, unsigned long long: t_u, double: t_d, float: t_d, NSRange: t_r, default: t_o)(__VA_ARGS__)' || "0a"x || ,
   'int main(void) { @autoreleasepool {' body '} return 0; }'
  return .OcEngine~new~run(s, "arc")
::requires "OcEngine.cls"
