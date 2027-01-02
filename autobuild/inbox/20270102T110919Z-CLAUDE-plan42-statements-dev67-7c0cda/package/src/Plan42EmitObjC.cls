/* Plan42EmitObjC.cls -- the same facts as Objective-C, in Apple's style.

   One .m file for a package: an @interface and @implementation for each
   class, a kind as a subclass, a value as a property, an action as a method
   that answers BOOL and gives its reason through NSError **, a named single
   thing as a class method that answers the shared instance, a worked-out
   value as a readonly property.  A thing that is made with a value outside
   its limits is not made: the initializer answers nil.

   The test is a main() in the same file; it is run on the estate's own
   Objective-C interpreter (oorexx_objc_interpreter, Claude (Opus 5.6)), where
   OcEngine.cls is on REXX_PATH.  Nothing is compiled.

   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 30 Dec 2026. */

::class P42EmitObjC public subclass P42Emitter
::method language
  return "objc"

::method always
  return "YES"

/* without the maths library: the nearest whole number, by hand */
::method placesTest
  use arg name, places
  scaled = name "*" (10 ** places)".0"
  near = "(double) (long long) ("scaled "+ ("name "< 0 ? -0.5 : 0.5))"
  return near "-" scaled "> 1e-6 ||" scaled "-" near "> 1e-6"

::method nm
  use arg name
  return self~camel(name)

::method test
  use arg chk, me
  return self~testText(chk, me, "||")

::method lenTest
  use arg chk
  n = self~camel(chk~arg)
  return "["n "length] <" chk~low "|| ["n "length] >" chk~high

::method farRef
  use arg via, far
  return "self."self~camel(via)"."self~camel(far)

/* the Objective-C type of a value */
::method typeOf
  use arg f
  if f~ofCls \== .nil then return self~pascal(f~ofCls~name) "*"
  if self~numeric(f~type) then return "double "
  return "id "

/* "initWithA:(double)a b:(double)b", or "init" */
::method initHead
  use arg cls
  given = self~givenAll(cls)
  if given~items == 0 then return "init"
  out = ""
  do i = 1 to given~items
    f = given[i]
    word = self~camel(f~name)
    if i == 1 then out = "initWith"self~pascal(f~name)":("self~typeOf(f)~strip")"word
    else out = out word":("self~typeOf(f)~strip")"word
  end
  return out

/* the message that makes a thing: "[[Cls alloc] initWithA:1 b:2]" */
::method make
  use arg cls, values
  given = self~givenAll(cls)
  if given~items == 0 then return "[[" || self~pascal(cls~name) "alloc] init]"
  out = "[[" || self~pascal(cls~name) "alloc]"
  do i = 1 to given~items
    word = self~camel(given[i]~name)
    if i == 1 then out = out "initWith"self~pascal(given[i]~name)":"values[i]
    else out = out word":"values[i]
  end
  return out"]"

/* the values a test gives when it makes a thing */
::method valuesFor
  use arg cls, givens, prefix = "", bad = .nil
  out = .array~new
  do f over self~givenAll(cls)
    if bad \== .nil then if f~name == bad~field then do
      out~append('@"'copies("x", bad~letters)'"')
      iterate
    end
    select
      when f~ofCls \== .nil then out~append(self~make(f~ofCls, self~valuesFor(f~ofCls, givens, " of the" f~name)))
      when \self~numeric(f~type) then out~append("@"self~givenValue(f, givens, '"x"'))
      otherwise do
        value = 0
        if givens \== .nil then do
          if givens~hasIndex(f~name || prefix) then value = givens[f~name || prefix]
        end
        out~append(value)
      end
    end
  end
  return out

::method selector
  use arg act
  out = self~camel(act~name)
  first = .true
  do a over act~args
    if first then out = out":(double)"self~camel(a~name)
    else out = out self~camel(a~name)":(double)"self~camel(a~name)
    first = .false
  end
  if act~cond \== .nil then do
    if first then out = out"Today:(double)today"
    else out = out "today:(double)today"
    first = .false
  end
  if first then return out"WithError:(NSError **)error"
  return out "error:(NSError **)error"

/* the message a test sends */
::method send
  use arg var, act, value, today
  out = "["var self~camel(act~name)
  first = .true
  do a over act~args
    if first then out = out":"value
    else out = out self~camel(a~name)":"value
    first = .false
  end
  if act~cond \== .nil then do
    if first then out = out"Today:"today
    else out = out "today:"today
    first = .false
  end
  if first then return out"WithError:&error]"
  return out "error:&error]"

::method operandOf
  use arg e
  if e~isField == .true then return "self."self~camel(e~arg)
  return self~camel(e~arg)

::method emit
  use arg c
  out = .array~new
  packages = .array~new
  do cls over c~classes
    if \packages~hasItem(cls~package) then packages~append(cls~package)
  end
  do pkg over packages
    L = .array~new
    L~append("// Package" pkg"." self~header)
    L~append("// Objective-C in Apple's style: properties, initializers that may answer nil,")
    L~append("// actions that answer BOOL and give their reason through NSError **.")
    L~append("#import <Foundation/Foundation.h>")
    L~append("#include <math.h>")
    L~append("")
    L~append('static NSString *const P42ErrorDomain = @"'pkg'";')
    L~append("")
    L~append("// An action that would break a rule changes nothing and answers NO.")
    L~append("static BOOL P42Refuse(NSString *rule, NSError **error) {")
    L~append("    if (error) {")
    L~append("        *error = [NSError errorWithDomain:P42ErrorDomain code:1 userInfo:@{NSLocalizedDescriptionKey: rule}];")
    L~append("    }")
    L~append("    return NO;")
    L~append("}")
    L~append("")
    L~append("// Rounding as the statements say: a half goes away from zero, or always toward zero.")
    L~append("static double P42Round(double value, int places, BOOL down) {")
    L~append("    double scale = 1;")
    L~append("    for (int i = 0; i < places; i++) {")
    L~append("        scale = scale * 10;")
    L~append("    }")
    L~append("    double scaled = value * scale;")
    L~append("    if (down) {")
    L~append("        return (scaled < 0 ? ceil(scaled - 0.000000001) : floor(scaled + 0.000000001)) / scale;")
    L~append("    }")
    L~append("    return (scaled < 0 ? ceil(scaled - 0.5 - 0.000000001) : floor(scaled + 0.5 + 0.000000001)) / scale;")
    L~append("}")
    mine = .array~new
    do cls over c~classes
      if cls~package == pkg then mine~append(cls)
    end
    do cls over mine
      composite = .false
      do act over cls~actions
        if act~composite then composite = .true
      end
      if composite then self~notes~append("'"cls~name"' has an action on two things: that action is not derived in Objective-C yet.")
      name = self~pascal(cls~name)
      parent = "NSObject"
      if cls~parent \== .nil then parent = self~pascal(cls~base)
      /* ---- the interface */
      L~append("")
      L~append("@interface" name ":" parent)
      do f over cls~fields
        how = "nonatomic"
        if f~ofCls \== .nil | \self~numeric(f~type) then how = "nonatomic, strong"
        L~append("@property ("how")" self~typeOf(f) || self~camel(f~name)";")
      end
      do comp over cls~computed
        L~append("@property (nonatomic, readonly) double" self~camel(comp~name)";")
      end
      L~append("- (instancetype)"self~initHead(cls)";")
      do act over cls~actions
        if act~composite then iterate
        L~append("- (BOOL)"self~selector(act)";")
      end
      do th over c~things
        if th~cls == cls then L~append("+ ("name "*)"self~camel(th~name)";")
      end
      L~append("@end")
      /* ---- the implementation */
      L~append("")
      L~append("@implementation" name)
      L~append("")
      L~append("- (instancetype)"self~initHead(cls) "{")
      if cls~parent \== .nil then do
        up = self~givenAll(cls~parent)
        if up~items == 0 then L~append("    self = [super init];")
        else do
          call = "    self = [super"
          do i = 1 to up~items
            word = self~camel(up[i]~name)
            if i == 1 then call = call "initWith"self~pascal(up[i]~name)":"word
            else call = call word":"word
          end
          L~append(call"];")
        end
      end
      else L~append("    self = [super init];")
      L~append("    if (self) {")
      do chk over cls~givenChecks
        if chk~kind == "textlen" then L~append("        "self~camel(chk~arg) "= ["self~camel(chk~arg) "stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];")
      end
      do chk over cls~givenChecks
        L~append("        if ("self~test(chk, "")") {")
        L~append("            return nil;   //" chk~text)
        L~append("        }")
      end
      do f over cls~fields
        if f~ofCls \== .nil then do
          L~append("        if ("self~camel(f~name) "== nil) {")
          L~append("            return nil;   // a" cls~name "is backed by a" f~ofCls~name)
          L~append("        }")
        end
        if f~initial == .nil then L~append("        _"self~camel(f~name) "=" self~camel(f~name)";")
        else L~append("        _"self~camel(f~name) "=" f~initial";")
      end
      L~append("    }")
      L~append("    return self;")
      L~append("}")
      do act over cls~actions
        if act~composite then iterate
        L~append("")
        L~append("//" self~sentence(act~phrase) "a" cls~name".")
        L~append("- (BOOL)"self~selector(act) "{")
        if act~cond \== .nil then L~append("    double due = today < self."self~camel(act~cond~date) "? self."self~camel(act~cond~operand) ": 0;")
        refusedAlways = .false
        do chk over act~checks
          if chk~kind == "never" then refusedAlways = .true
        end
        if act~fee \== .nil & \refusedAlways then do
          fee = act~fee
          line = "    double fee ="
          do i = fee~bands~items to 2 by -1
            band = fee~bands[i]
            line = line self~camel(fee~arg) ">=" band~from "?" band~fixed "+" self~camel(fee~arg) "*" band~rate ":"
          end
          band = fee~bands[1]
          line = line band~fixed "+" self~camel(fee~arg) "*" band~rate";"
          L~append(line)
          down = "NO"
          if fee~round == "down" then down = "YES"
          L~append("    fee = P42Round(fee," fee~places"," down");")
        end
        do chk over act~checks
          L~append("    if ("self~test(chk, "self.")") {")
          L~append('        return P42Refuse(@"'chk~text'", error);')
          L~append("    }")
        end
        if \refusedAlways then do
          /* another thing first: if it refuses, nothing here has changed */
          do e over act~effects
            if e~thing == .nil | e~thing == "" then iterate
            th = self~thingNamed(c, e~thing)
            if th == .nil then iterate
            via = self~viaAction(th, e~field)
            it = "[" || self~pascal(th~cls~name) self~camel(th~name)"]"
            pad = "    "
            if e~cond == .true then do
              L~append("    if (due > 0) {")
              pad = "        "
            end
            if via \== .nil then do
              L~append(pad"if (!["it self~camel(via~name)":"self~operandOf(e) "error:error]) {")
              L~append(pad"    return NO;")
              L~append(pad"}")
            end
            else L~append(pad || it"."self~camel(e~field) "+=" self~operandOf(e)";")
            if e~cond == .true then L~append("    }")
          end
          do e over act~effects
            if e~thing \== .nil & e~thing \== "" then iterate
            if e~dir == "set" then do
              L~append("    self."self~camel(e~field) "=" e~value";   //" e~word)
              iterate
            end
            sign = "+"
            if e~dir == "down" then sign = "-"
            L~append("    self."self~camel(e~field) "= self."self~camel(e~field) sign self~operandOf(e)";")
          end
          L~append("    return YES;")
        end
        L~append("}")
      end
      do comp over cls~computed
        L~append("")
        L~append("//" self~sentence(comp~text)".")
        L~append("- (double)"self~camel(comp~name) "{")
        do part over comp~parts
          if part~kind == "number" then one = part~value
          else if part~via \== "" then one = "self."self~camel(part~via)"."self~camel(part~name)
          else one = "self."self~camel(part~name)
          if part~percent \== "" then one = "("one "*" part~percent "/ 100)"
          select
            when part~op == "" then L~append("    double value =" one";")
            when part~op == "plus" then L~append("    value = value +" one";")
            when part~op == "minus" then L~append("    value = value -" one";")
            when part~op == "times" then L~append("    value = value *" one";")
            otherwise L~append("    value = value /" one";")
          end
        end
        down = "NO"
        if comp~round == "down" then down = "YES"
        L~append("    return P42Round(value," comp~places"," down");")
        L~append("}")
      end
      do th over c~things
        if th~cls \== cls then iterate
        zeros = .array~new
        do f over self~givenAll(cls)
          if self~numeric(f~type) then zeros~append(0)
          else zeros~append("nil")
        end
        L~append("")
        L~append("// One" cls~name "for everybody:" th~name".")
        L~append("+ ("name "*)"self~camel(th~name) "{")
        L~append("    static" name "*shared = nil;")
        L~append("    if (shared == nil) {")
        L~append("        shared =" self~make(cls, zeros)";")
        L~append("    }")
        L~append("    return shared;")
        L~append("}")
      end
      L~append("")
      L~append("@end")
    end

    /* ---- the test: the steps that came from the facts */
    L~append("")
    L~append("static int checks = 0;")
    L~append("static int fails = 0;")
    L~append("")
    L~append("static void check(BOOL ok, const char *label) {")
    L~append("    checks = checks + 1;")
    L~append("    if (!ok) {")
    L~append("        fails = fails + 1;")
    L~append('        printf("FAIL %s\n", label);')
    L~append("    }")
    L~append("}")
    L~append("")
    L~append("int main(void) {")
    L~append("    @autoreleasepool {")
    L~append("        NSError *error = nil;")
    L~append("        double before = 0;")
    n = 0
    var = ""
    stale = .true
    do s over c~tests
      if \mine~hasItem(s~cls) then iterate
      if s~op == "both" | s~op == "bothRefused" then do
        stale = .true
        iterate
      end
      if s~var == "b" then iterate
      if s~op == "new" then do
        n = n + 1
        var = "t"n
        stale = .false
        L~append("        " || self~pascal(s~cls~name) "*"var "=" self~make(s~cls, self~valuesFor(s~cls, s~givens))";")
        L~append("        check("var '!= nil, "a' s~cls~name 'is made");')
        iterate
      end
      if stale then iterate
      today = s~today
      if today == .nil then today = 0
      select
        when s~op == "call" then L~append("        check("self~send(var, s~act, s~value, today)', "'s~act~phrase s~value 'is done");')
        when s~op == "refused" then L~append("        check(!"self~send(var, s~act, s~value, today)', "'s~act~phrase s~value 'is refused");')
        when s~op == "expect" then L~append("        check(fabs("var"."self~camel(s~field) "- ("s~value")) < 0.005," '"'s~field 'is' s~value'");')
        when s~op == "thingBefore" then L~append("        before = [" || self~pascal(self~thingNamed(c, s~thing)~cls~name) self~camel(s~thing)"]."self~camel(s~field)";")
        when s~op == "thingDelta" then L~append("        check(fabs([" || self~pascal(self~thingNamed(c, s~thing)~cls~name) self~camel(s~thing)"]."self~camel(s~field) "- before - ("s~value")) < 0.005," '"'s~field 'of' s~thing 'went up by' s~value'");')
        otherwise nop
      end
    end
    do cls over mine
      do bad over self~badTexts(c, cls)
        L~append("        check("self~make(cls, self~valuesFor(cls, bad~givens, "", bad)) '== nil, "'bad~what'");')
      end
    end
    L~append("    }")
    L~append('    if (fails == 0) {')
    L~append('        printf("PASS objc: %d checks\n", checks);')
    L~append("    } else {")
    L~append('        printf("FAIL objc: %d of %d checks failed\n", fails, checks);')
    L~append("    }")
    L~append("    return fails;")
    L~append("}")
    file = pkg
    if file == "" then file = "plan42"
    out~append(self~file(self~snake(file)".m", L))
    T = .array~new
    T~append("/* Runs" self~snake(file)".m on the estate's Objective-C interpreter." self~header "*/")
    T~append("parse source . . me")
    T~append('s = .stream~new(filespec("location", me)"'self~snake(file)'.m")')
    T~append("source = s~charIn(1, s~chars)")
    T~append("s~close")
    T~append("r = .OcEngine~new~run(source)")
    T~append('text = r["output"]')
    T~append("if text~isA(.Array) then text = text~makeString('L', '0a'x)")
    T~append("last = ''")
    T~append("do line over text~makeArray('0a'x)")
    T~append("  if line~strip \== '' then last = line")
    T~append("  if line~left(4) == 'FAIL' then say line")
    T~append("end")
    T~append('if r["outcome"] \== "RETURN" then do')
    T~append('  say "FAIL objc: the interpreter says" r["outcome"] r["what"] "at line" r["line"]')
    T~append("  exit 1")
    T~append("end")
    T~append("say last 'on oorexx_objc_interpreter'")
    T~append('exit (r["value"] \= 0)')
    T~append("")
    T~append('::requires "OcEngine.cls"')
    out~append(self~file("test_"self~snake(file)"_objc.rex", T))
    if self~interpreterReachable then self~addRun("", "rexx test_"self~snake(file)"_objc.rex")
    else self~notes~append("not run: OcEngine.cls of oorexx_objc_interpreter is not on REXX_PATH.")
  end
  return out

::method sentence
  use arg text
  return text~left(1)~upper || text~substr(2)

::method interpreterReachable
  path = value("REXX_PATH", , "ENVIRONMENT")
  do dir over path~makeArray(":")
    if SysFileExists(dir"/OcEngine.cls") then return .true
  end
  return .false

::requires "Plan42Emit.cls"
