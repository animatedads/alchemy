/* OcRest.cls -- expressions and what predicates hold, folders walked through,
 *  arrays of pointers, sets changed through key-value coding, and gaps shown by
 *  gnustep-base's own tests.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-26.
 *
 *  A side of a comparison is a node: [text ..], [number ..], [self], [path p],
 *  [object o], [list n ..], and from here on [func name n ..], [of n path],
 *  [sub n variable tree] and [expr o], an NSExpression that was given. */
::requires "OcFlow.cls"
::options digits 60

::class OcRest public subclass OcFlow
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::constant GI_NSExpression "expressionValueWithObject:context: expressionType constantValue keyPath variable function arguments operand collection predicate description isEqual: hash copy copyWithZone: allowEvaluation"
::constant GC_NSExpression "supportsSecureCoding expressionWithFormat: expressionWithFormat:argumentArray: expressionForConstantValue: expressionForEvaluatedObject expressionForVariable: expressionForKeyPath: expressionForFunction:arguments: expressionForFunction:selectorName:arguments: expressionForAggregate: expressionForSubquery:usingIteratorVariable:predicate:"
::constant GI_NSComparisonPredicate "initWithLeftExpression:rightExpression:modifier:type:options: leftExpression rightExpression predicateOperatorType comparisonPredicateModifier options"
::constant GC_NSComparisonPredicate "predicateWithLeftExpression:rightExpression:modifier:type:options:"
::constant GI_NSPointerArray "init initWithOptions: count setCount: addPointer: pointerAtIndex: insertPointer:atIndex: removePointerAtIndex: replacePointerAtIndex:withPointer: compact allObjects copy copyWithZone: description isEqual: hash countByEnumeratingWithState:objects:count:"
::constant GC_NSPointerArray "strongObjectsPointerArray weakObjectsPointerArray pointerArrayWithOptions:"
::constant GI_NSDirectoryEnumerator "nextObject allObjects fileAttributes directoryAttributes level skipDescendants skipDescendents"
::constant GI_NSFileManager "enumeratorAtPath: enumeratorAtURL:includingPropertiesForKeys:options:errorHandler: contentsOfDirectoryAtURL:includingPropertiesForKeys:options:error: subpathsOfDirectoryAtPath:error: URLsForDirectory:inDomains: URLForDirectory:inDomain:appropriateForURL:create:error: homeDirectoryForCurrentUser"
::constant GI_NSObject "mutableSetValueForKey:"
::constant GI_NSRunLoop "init"
::constant GI_NSTimer "initWithFireDate:interval:target:selector:userInfo:repeats: initWithFireDate:interval:repeats:block: setFireDate:"
::constant GI_NSString "stringByStandardizingPath stringByResolvingSymlinksInPath"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "GI_"; if ofClass then k = "GC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  return l
::constant restAnswers "isSubsetOfSet:=bool isSubsetOfOrderedSet:=bool intersectsSet:=bool intersectsOrderedSet:=bool setObject:atIndex:=void moveObjectsAtIndexes:toIndex:=void unionOrderedSet:=void minusOrderedSet:=void intersectOrderedSet:=void filterUsingPredicate:=void sortUsingDescriptors:=void sortUsingComparator:=void expressionType=ulong keyPath=@NSString predicateOperatorType=ulong comparisonPredicateModifier=ulong options=ulong setCount:=void addPointer:=void pointerAtIndex:=^void insertPointer:atIndex:=void removePointerAtIndex:=void replacePointerAtIndex:withPointer:=void compact=void level=ulong skipDescendants=void skipDescendents=void allowEvaluation=void setFireDate:=void"
::method nativeAnswer unguarded
  use strict arg sel
  p = (" "self~restAnswers" ")~pos(" "sel"="); if p > 0 then return self~restAnswers~substr(p + sel~length + 1)~word(1)
  return self~nativeAnswer:super(sel)

/* ---- the words of a predicate, with sums, functions and what comes in SUBQUERY ---- */
::method predicateWords private unguarded
  use strict arg t
  r = .array~new; i = 1; name = xrange("A", "Z") || xrange("a", "z") || "0123456789_.@$"
  do while i <= t~length
    c = t~subchar(i); after = .false
    if r~items > 0 then do; x = r~lastItem; after = wordpos(x[1], "s n a") > 0 | (x[1] == "o" & (x[2] == ")" | x[2] == "}")) | (x[1] == "w" & wordpos(x[2]~upper, "AND OR NOT IN BETWEEN CONTAINS LIKE MATCHES BEGINSWITH ENDSWITH ANY SOME ALL NONE") = 0); end
    select
      when "090a0d20"x~pos(c) > 0 then i = i + 1
      when c == "'" | c == '"' then do
        s = ""; e = i + 1
        do forever
          if e > t~length then self~badPredicate(c); d = t~subchar(e); if d == c then leave
          if d == "\" then do; e = e + 1; d = t~substr(e, 1); e = e + 0; q = "ntrabfv"~pos(d); if q > 0 then d = "0a090d07080c0b"x~subchar(q)
            else if d == "u" | d == "x" then do; h = t~substr(e + 1, 2 + 2 * (d == "u")); if h~datatype("X") & h~pos(" ") = 0 then do; e = e + h~length; d = self~xmlSign("#x" || h); end; end
            else if "01234567"~pos(d) > 0 then do; h = t~substr(e, 3); q = h~verify("01234567"); if q > 0 then h = h~left(q - 1); v = 0; do q = 1 to h~length; v = v * 8 + h~subchar(q); end; e = e + h~length - 1; d = self~xmlSign("#" || v); end
          end
          s = s || d; e = e + 1
        end
        r~append(.array~of("s", s)); i = e + 1
      end
      when c == "%" then do; e = i + 1; do while e <= t~length; if "ldlufi@Kqhzgsc"~pos(t~substr(e, 1)) = 0 then leave; e = e + 1; if "@Kdufigsc"~pos(t~subchar(e - 1)) > 0 then leave; end; r~append(.array~of("a", t~substr(e - 1, 1))); i = e; end
      when name~pos(c) > 0 | (c == "-" & t~substr(i + 1, 1)~datatype("W") & t~substr(i + 1, 1) \== " " & \after) then do
        e = t~verify(name, "N", i + 1); if e = 0 then e = t~length + 1; w = t~substr(i, e - i)
        if "eE"~pos(w~right(1)) > 0 & w~left(w~length - 1)~datatype("N") & "+-"~pos(t~substr(e, 1)) > 0 then do; q = t~verify("0123456789", "N", e + 1); if q = 0 then q = t~length + 1; w = w || t~substr(e, q - e); e = q; end
        k = "w"; if w~datatype("N") then k = "n"
        if k == "w" then do while t~substr(e, 1) == ":"; w = w || ":"; e = e + 1; q = t~verify(name, "N", e); if q = 0 then q = t~length + 1; w = w || t~substr(e, q - e); e = q; end
        r~append(.array~of(k, w)); i = e
      end
      when c == "#" then do; e = t~verify(name, "N", i + 1); if e = 0 then e = t~length + 1; r~append(.array~of("w", "#" || t~substr(i + 1, e - i - 1))); i = e; end
      when wordpos(t~substr(i, 2), "== != <> <= >= && || => =< **") > 0 then do; r~append(.array~of("o", t~substr(i, 2))); i = i + 2; end
      when "=<>!(){},[]+-*/"~pos(c) > 0 then do; r~append(.array~of("o", c)); i = i + 1; end
      otherwise self~badPredicate(c)
    end
  end
  return r
/* a ( may open a predicate or a sum: what stands behind its ) tells */
::method opensSum private unguarded
  if self~pSpot > self~pw~items then return .false; if self~pw[self~pSpot][1] \== "o" | self~pw[self~pSpot][2] \== "(" then return .false
  n = 0
  do i = self~pSpot to self~pw~items
    if self~pw[i][1] \== "o" then iterate; if self~pw[i][2] == "(" then n = n + 1; if self~pw[i][2] == ")" then n = n - 1
    if n = 0 then do; if i = self~pw~items then return .false; w = self~pw[i + 1]; return wordpos(w[2]~upper, "+ - * / ** = == != <> < > <= >= => =< IN BETWEEN CONTAINS LIKE MATCHES BEGINSWITH ENDSWITH") > 0; end
  end
  return .false
::method pNot private unguarded
  if self~opensSum then return self~pCompare; return self~pNot:super
::method pTerm private unguarded
  return self~pSum
::method pSum private unguarded
  a = self~pProduct
  do forever
    if self~pIs("+") then a = .array~of("func", "add:to:", a, self~pProduct); else if self~pIs("-") then a = .array~of("func", "from:subtract:", a, self~pProduct); else return a
  end
::method pProduct private unguarded
  a = self~pPower
  do forever
    if self~pIs("*") then a = .array~of("func", "multiply:by:", a, self~pPower); else if self~pIs("/") then a = .array~of("func", "divide:by:", a, self~pPower); else return a
  end
::method pPower private unguarded
  a = self~pOne; if self~pIs("**") then return .array~of("func", "raise:toPower:", a, self~pPower); return a
::method pOne private unguarded
  if self~pIs("-") then return .array~of("func", "from:subtract:", .array~of("number", 0), self~pOne)
  if self~pIs("(") then do; a = self~pSum; if \self~pIs(")") then self~badPredicate("("); return self~behind(a); end
  if self~pIs("{") then do
    l = .array~of("list"); if self~pIs("}") then return self~behind(l)
    do until \self~pIs(","); l~append(self~pSum); end; if \self~pIs("}") then self~badPredicate("{"); return self~behind(l)
  end
  if self~pSpot < self~pw~items then if self~pw[self~pSpot][1] == "w" & self~pw[self~pSpot + 1][1] == "o" & self~pw[self~pSpot + 1][2] == "(" then do
    n = self~pw[self~pSpot][2]; self~pSpot = self~pSpot + 2
    if n~upper == "SUBQUERY" then do
      a = self~pSum; if \self~pIs(",") then self~badPredicate("SUBQUERY"); v = self~pw[self~pSpot][2]; self~pSpot = self~pSpot + 1; if \self~pIs(",") then self~badPredicate("SUBQUERY")
      t = self~pOr; if \self~pIs(")") then self~badPredicate("SUBQUERY"); return self~behind(.array~of("sub", a, v~strip("L", "$"), t))
    end
    f = .array~of("func", n); if \self~pIs(")") then do; do until \self~pIs(","); f~append(self~pSum); end; if \self~pIs(")") then self~badPredicate(n); end
    if n~upper == "FUNCTION" then f[2] = "FUNCTION"; else if n~pos(":") > 0 | n == "now" | n == "random" then nop; else if self~functionNames~wordpos(n || ":") > 0 then f[2] = n || ":"
    if f[2] \== "FUNCTION" then if self~functionNames~wordpos(f[2]) = 0 then self~throwNew("NSInvalidArgumentException", "Unable to parse function name '" || f[2] || "' into supported selector")
    return self~behind(f)
  end
  a = self~pTerm:super; if a[1] == "object" then if self~kindOf(a[2], "NSExpression") then return .array~of("expr", a[2]); return self~behind(a)
::method behind private unguarded                   /* SUBQUERY(..).@count */
  use strict arg a
  if self~pSpot <= self~pw~items then if self~pw[self~pSpot][1] == "w" & self~pw[self~pSpot][2]~left(1) == "." & self~pw[self~pSpot][2]~length > 1 then do; p = self~pw[self~pSpot][2]~substr(2); self~pSpot = self~pSpot + 1; return .array~of("of", a, p); end
  return a
::constant functionNames "sum: count: min: max: average: median: mode: stddev: add:to: from:subtract: multiply:by: divide:by: modulus:by: sqrt: log: ln: raise:toPower: exp: floor: ceiling: abs: trunc: random random: now uppercase: lowercase: length: bitwiseAnd:with: bitwiseOr:with: bitwiseXor:with: leftshift:by: rightshift:by: onesComplement: castObject:toType: objectFrom:withIndex: noindex:"

/* ---- what a node is worth ---- */
::method pValue private unguarded
  use strict arg a, x
  if wordpos(a[1], "func sub of expr") > 0 then return self~pValue:super(.array~of("object", self~worth(a, x)~v), x)
  if a[1] == "list" then do; l = .array~new; do i = 2 to a~items; l~append(self~pValue(a[i], x)); end; return .array~of("l", l); end
  return self~pValue:super(a, x)
::method worth private unguarded                    /* as an object of the program */
  use strict arg a, x
  select case a[1]
    when "text" then return self~ns(a[2])
    when "number" then do; t = "long"; if a~items > 2 then t = a[3]; else if a[2]~verify("0123456789-") > 0 then t = "double"; return self~numberOf(t, a[2] + 0); end
    when "self" then return .OcV~new("@", x)
    when "object" then return .OcV~new("@", a[2])
    when "expr" then return self~worth(a[2]~data["node"], x)
    when "list" then do; l = .array~new; do i = 2 to a~items; v = self~worth(a[i], x)~v; if v == .nil then v = self~xc_nsnull_null(.nil, .nil)~v; l~append(v); end; return self~arrayOf(l); end
    when "of" then return self~follow(self~worth(a[2], x), a[3])
    when "sub" then do
      c = self~worth(a[2], x)~v; l = .array~new; if c == .nil then return self~nilObject; if \self~bound~isA(.OcObject) then self~bound = .nil; was = self~bound
      do y over self~walk(c)
        d = self~freshTable(.nil); if was \== .nil then do i = 1 to was~data~keys~items; self~tablePut(d, was~data~keys[i], was~data~values[i]); end
        self~tablePut(d, self~strObj(a[3]), y); self~bound = d; if self~pHolds(a[4], x) then l~append(y)
      end
      self~bound = was; return self~arrayOf(l)
    end
    when "func" then return self~workedOut(a, x)
    otherwise do
      if a[2]~left(1) == "$" then do; r = self~pValue(a, x); return self~fromKind(r); end
      return self~follow(.OcV~new("@", x), a[2])
    end
  end
::method fromKind private unguarded
  use strict arg r
  select case r[1]
    when "t" then return self~ns(r[2]); when "z" then return self~nilObject; when "o" then return .OcV~new("@", r[2])
    when "n" then do; t = "long"; if r~items > 2 then t = r[3]; else if r[2]~verify("0123456789-") > 0 then t = "double"; return self~numberOf(t, r[2]); end
    otherwise do; l = .array~new; do y over r[2]; l~append(self~fromKind(y)~v); end; return self~arrayOf(l); end
  end
::method figure private unguarded                   /* [value, is it a fraction] */
  use strict arg o, name
  if o == .nil then return .nil; if self~boxed(o) then return .array~of(o~data~v, wordpos(o~data~t, "double float") > 0); if self~kindOf(o, "NSDecimalNumber") then return .array~of(o~data["n"], .true)
  if self~isText(o) then do; v = self~send(.OcV~new("@", o), "doubleValue", .array~new)~v; return .array~of(v, v~pos(".") > 0); end
  self~throwNew("NSInvalidArgumentException", "Unable to compute" name "with" self~article(self~shownName(o)))
::method workedOut private unguarded
  use strict arg a, x
  n = a[2]; g = .array~new; do i = 3 to a~items; g~append(self~worth(a[i], x)~v); end
  if n == "FUNCTION" then do
    if g~items < 2 then self~badPredicate("FUNCTION"); s = self~text(g[2]); l = .array~new; do i = 3 to g~items; l~append(.OcV~new("@", g[i])); end
    r = self~send(.OcV~new("@", g[1]), s, l); if self~number(r~t) then return self~numberOf(r~t, r~v); return r
  end
  if g~items \= max(n~countStr(":"), 0) & wordpos(n, "min: max: sum: average: count: median: mode: stddev:") = 0 then self~throwNew("NSInvalidArgumentException", "Invalid number of arguments for" n)
  if wordpos(n, "sum: count: min: max: average: median: mode: stddev:") > 0 then do
    c = g; if g~items = 1 then if g[1] \== .nil then if self~kindOf(g[1], "NSArray") | self~kindOf(g[1], "NSSet") | self~kindOf(g[1], "NSOrderedSet") then c = self~walk(g[1])
    if n == "count:" then return self~numberOf("long", c~items)
    f = .array~new; part = .false; do o over c; v = self~figure(o, n); if v \== .nil then do; f~append(v[1]); part = part | v[2]; end; end
    if n == "mode:" then do; best = 0; do v over f; k = 0; do w over f; if w = v then k = k + 1; end; best = max(best, k); end; l = .array~new; had = .set~new; do v over f; k = 0; do w over f; if w = v then k = k + 1; end; if k = best & \had~hasIndex(v + 0) then do; had~put(v + 0); l~append(self~numberOf(word("long double", part + 1), v)~v); end; end; return self~arrayOf(l); end
    if f~items = 0 then do; if n == "sum:" then return self~numberOf("long", 0); return self~nilObject; end
    s = 0; do v over f; s = s + v; end; t = word("long double", part + 1)
    select case n
      when "sum:" then return self~numberOf(t, self~asType(s, t))
      when "min:" then do; m = f[1]; do v over f; if v < m then m = v; end; return self~numberOf(t, m); end
      when "max:" then do; m = f[1]; do v over f; if v > m then m = v; end; return self~numberOf(t, m); end
      when "average:" then return self~numberOf("double", .OcFloat~round(s / f~items))
      when "median:" then do; q = f~copy; do i = 2 to q~items; v = q[i]; j = i - 1; do while j > 0; if q[j] <= v then leave; q[j + 1] = q[j]; j = j - 1; end; q[j + 1] = v; end; k = q~items; if k // 2 = 1 then m = q[(k + 1) % 2]; else m = (q[k % 2] + q[k % 2 + 1]) / 2; return self~numberOf("double", .OcFloat~round(m)); end
      otherwise do; m = s / f~items; q = 0; do v over f; q = q + (v - m) ** 2; end; return self~mathOf("sqrt", q / f~items); end
    end
  end
  if n == "uppercase:" | n == "lowercase:" then return self~send(.OcV~new("@", g[1]), n~left(9) || "String", .array~new)
  if n == "length:" then return self~numberOf("long", self~send(.OcV~new("@", g[1]), "length", .array~new)~v)
  if n == "now" then return self~xc_nsdate_date(.nil, .nil)
  if n == "noindex:" then return .OcV~new("@", g[1])
  if n~left(6) == "random" then self~refuse("NOT_HERE", "random in an expression")
  if n == "objectFrom:withIndex:" then do
    if self~boxed(g[2]) then return self~send(.OcV~new("@", g[1]), "objectAtIndex:", .array~of(.OcV~new("ulong", g[2]~data~v))); if self~kindOf(g[1], "NSDictionary") then return self~send(.OcV~new("@", g[1]), "objectForKey:", .array~of(.OcV~new("@", g[2])))
    return self~send(.OcV~new("@", g[1]), word("firstObject lastObject count", max(1, wordpos(self~text(g[2])~upper, "FIRST LAST SIZE"))), .array~new)
  end
  if n == "castObject:toType:" then do
    t = self~text(g[2]); if t == "NSString" then return self~ns(self~plain(g[1])); if t == "NSNumber" then return self~numberOf("double", self~figure(g[1], n)[1]); if t == "NSDate" then return self~send(.OcV~new("#", self~classNamed("NSDate")), "dateWithTimeIntervalSinceReferenceDate:", .array~of(.OcV~new("double", self~figure(g[1], n)[1])))
    self~refuse("NOT_HERE", "a cast to" t "in an expression")
  end
  f = .array~new; part = .false; do o over g; v = self~figure(o, n); if v == .nil then return self~nilObject; f~append(v[1]); part = part | v[2]; end; t = word("long double", part + 1)
  select case n
    when "add:to:" then v = f[1] + f[2]
    when "from:subtract:" then v = f[1] - f[2]
    when "multiply:by:" then v = f[1] * f[2]
    when "divide:by:" then do; if f[2] = 0 then do; if part then return self~numberOf("double", word("-INF NAN INF", f[1]~sign + 2)); self~refuse("UB_DIVISION", "an expression divides by zero"); end; if part then v = f[1] / f[2]; else do; v = f[1] % f[2]; if f[1] // f[2] \= 0 then self~note("EXPRESSION_WHOLE", "7 / 2 in an expression is 3: two whole numbers are divided as whole numbers"); end; end
    when "modulus:by:" then do; if f[2] = 0 then self~refuse("UB_DIVISION", "an expression divides by zero"); v = f[1]~trunc // f[2]~trunc; t = "long"; end
    when "raise:toPower:" then do; if f[2]~datatype("W") & abs(f[2]) < 1000 then do; if f[2] < 0 then t = "double"; v = f[1] ** f[2]; end; else return self~mathOf("pow", f[1], f[2]); end
    when "sqrt:" then return self~mathOf("sqrt", f[1]); when "log:" then return self~mathOf("log10", f[1]); when "ln:" then return self~mathOf("log", f[1]); when "exp:" then return self~mathOf("exp", f[1])
    when "floor:" then v = f[1]~floor; when "ceiling:" then v = f[1]~ceiling; when "trunc:" then v = f[1]~trunc; when "abs:" then v = f[1]~abs
    when "leftshift:by:" then v = f[1] * 2 ** f[2]; when "rightshift:by:" then v = (f[1] / 2 ** f[2])~floor; when "onesComplement:" then v = -f[1] - 1
    otherwise do
      a1 = self~convert(.OcV~new("long", f[1]~trunc), "ulong")~d2c(8); b1 = self~convert(.OcV~new("long", f[2]~trunc), "ulong")~d2c(8); if n~pos("And") > 0 then v = a1~bitAnd(b1)~c2d; else if n~pos("Xor") > 0 then v = a1~bitXor(b1)~c2d; else v = a1~bitOr(b1)~c2d; v = self~convert(.OcV~new("ulong", v), "long"); t = "long"
    end
  end
  return self~numberOf(t, self~asType(v, t))
::method asType private unguarded
  use strict arg v, t
  if t == "double" then return .OcFloat~round(v); return v
::method mathOf private unguarded
  use strict arg f, a, b = .nil
  l = .array~of(.OcN~new("ready", 0, .OcV~new("double", .OcFloat~round(a)))); if b \== .nil then l~append(.OcN~new("ready", 0, .OcV~new("double", .OcFloat~round(b)))); return self~numberOf("double", self~callC(f, l)~v)

/* ---- the text of a side ---- */
::method pSide private unguarded
  use strict arg a
  select case a[1]
    when "expr" then return self~pSide(a[2]~data["node"])
    when "of" then return self~pSide(a[2]) || "." || a[3]
    when "sub" then return "SUBQUERY(" || self~pSide(a[2]) || ", $" || a[3] || "," self~pText(a[4]) || ")"
    when "func" then do
      i = wordpos(a[2], "add:to: from:subtract: multiply:by: divide:by: raise:toPower:")
      if i > 0 then do; l = self~pSide(a[3]); r = self~pSide(a[4]); if i > 2 then do; if self~loose(a[3]) then l = "(" || l || ")"; end; if i > 1 then if self~loose(a[4]) then r = "(" || r || ")"; return l word("+ - * / **", i) r; end
      s = ""; do k = 3 to a~items; if k > 3 then s = s || ", "; s = s || self~pSide(a[k]); end; n = a[2]; if n == "FUNCTION" then return "FUNCTION(" || s || ")"; return n || "(" || s || ")"
    end
    when "number" then do; if a~items > 2 then if wordpos(a[3], "bool") > 0 then return a[2] + 0; return a[2]; end
    otherwise return self~pSide:super(a)
  end
::method loose private unguarded
  use strict arg a
  if a[1] == "expr" then a = a[2]~data["node"]; if a[1] \== "func" then return .false; return wordpos(a[2], "add:to: from:subtract:") > 0

/* ---- NSExpression ---- */
::method expressed private unguarded
  use strict arg node
  if node[1] == "expr" then return .OcV~new("@NSExpression", node[2])
  o = self~boxFor("NSExpression"); o~data["node"] = node; self~holdNode(o, node, 0); return .OcV~new("@NSExpression", o)
::method holdNode private unguarded                 /* the objects in a node live as long as it does */
  use strict arg o, a, n
  do x over a
    if x~isA(.OcObject) then do; n = n + 1; self~put2(o, "kept" || n, x); end
    else if x~isA(.array) then n = self~holdNode(o, x, n)
  end
  return n
::method xc_nsexpression_expressionWithFormat_ unguarded
  use strict arg c, args
  t = self~needText(args, 1, "expressionWithFormat:"); self~pw = self~predicateWords(t); self~pSpot = 1; self~pa = args; self~pn = 2; a = self~pSum; if self~pSpot <= self~pw~items then self~badPredicate(self~pNext); return self~expressed(a)
::method xc_nsexpression_expressionWithFormat_argumentArray_ unguarded
  use strict arg c, args
  l = .array~of(args[1]); if args[2]~v \== .nil then do x over args[2]~v~data; l~append(.OcV~new("@", x)); end; return self~xc_nsexpression_expressionWithFormat_(c, l)
::method xc_nsexpression_expressionForConstantValue_ unguarded
  use strict arg c, args
  return self~expressed(.array~of("object", args[1]~v))
::method xc_nsexpression_expressionForEvaluatedObject unguarded   /* there is one */
  expose theSelf
  use strict arg c, args
  if \var("theSelf") then do; theSelf = self~create("NSExpression"); self~forGood(theSelf); theSelf~data = .directory~new; theSelf~data["node"] = .array~of("self"); end; return .OcV~new("@NSExpression", theSelf)
::method xc_nsexpression_expressionForVariable_ unguarded
  use strict arg c, args
  return self~expressed(.array~of("path", "$" || self~plain(args[1]~v)))
::method xc_nsexpression_expressionForKeyPath_ unguarded
  use strict arg c, args
  return self~expressed(.array~of("path", self~text(args[1]~v)))
::method nodesOf private unguarded
  use strict arg a, l
  if l \== .nil then do x over l~data; if self~kindOf(x, "NSExpression") then a~append(.array~of("expr", x)); else a~append(.array~of("object", x)); end; return a
::method xc_nsexpression_expressionForFunction_arguments_ unguarded
  use strict arg c, args
  n = self~text(args[1]~v); if n~pos(":") = 0 & self~functionNames~wordpos(n || ":") > 0 then n = n || ":"; if self~functionNames~wordpos(n) = 0 then self~throwNew("NSInvalidArgumentException", "Unable to parse function name '" || n || "' into supported selector"); return self~expressed(self~nodesOf(.array~of("func", n), args[2]~v))
::method xc_nsexpression_expressionForFunction_selectorName_arguments_ unguarded
  use strict arg c, args
  return self~expressed(self~nodesOf(.array~of("func", "FUNCTION", .array~of("expr", args[1]~v), .array~of("text", self~text(args[2]~v))), args[3]~v))
::method xc_nsexpression_expressionForAggregate_ unguarded
  use strict arg c, args
  return self~expressed(self~nodesOf(.array~of("list"), args[1]~v))
::method xc_nsexpression_expressionForSubquery_usingIteratorVariable_predicate_ unguarded
  use strict arg c, args
  return self~expressed(.array~of("sub", .array~of("expr", args[1]~v), self~text(args[2]~v), .array~of("pred", args[3]~v)))
::method xi_nsexpression_expressionValueWithObject_context_ unguarded
  use strict arg o, args
  if \self~bound~isA(.OcObject) then self~bound = .nil; was = self~bound; if args[2]~v \== .nil then self~bound = args[2]~v; r = self~worth(o~data["node"], args[1]~v); self~bound = was; return r
::method xi_nsexpression_expressionType unguarded
  use strict arg o, args
  a = o~data["node"]; if a[1] == "path" then do; if a[2]~left(1) == "$" then return .OcV~new("ulong", 2); return .OcV~new("ulong", 3); end; if a[1] == "of" then return .OcV~new("ulong", 4); return .OcV~new("ulong", word("0 0 1 0 14 4 13", wordpos(a[1], "text number self object list func sub")))
::method notOfThis private unguarded
  use strict arg o, what
  self~throwNew("NSInvalidArgumentException", "This expression does not support the" what || ".")
::method xi_nsexpression_constantValue unguarded
  use strict arg o, args
  if wordpos(o~data["node"][1], "text number object") = 0 then self~notOfThis(o, "constantValue"); return self~worth(o~data["node"], .nil)
::method xi_nsexpression_keyPath unguarded
  use strict arg o, args
  a = o~data["node"]; if a[1] \== "path" then self~notOfThis(o, "keyPath"); if a[2]~left(1) == "$" then self~notOfThis(o, "keyPath"); return self~ns(a[2])
::method xi_nsexpression_variable unguarded
  use strict arg o, args
  a = o~data["node"]; if a[1] == "sub" then return self~ns(a[3]); if a[1] \== "path" then self~notOfThis(o, "variable"); if a[2]~left(1) \== "$" then self~notOfThis(o, "variable"); return self~ns(a[2]~substr(2))
::method xi_nsexpression_function unguarded
  use strict arg o, args
  a = o~data["node"]; if a[1] \== "func" then self~notOfThis(o, "function"); if a[2] == "FUNCTION" then return self~worth(a[4], .nil); return self~ns(a[2])
::method xi_nsexpression_arguments unguarded
  use strict arg o, args
  a = o~data["node"]; if a[1] \== "func" then self~notOfThis(o, "arguments"); l = .array~new; do i = 3 + 2 * (a[2] == "FUNCTION") to a~items; l~append(self~expressed(a[i])~v); end; return self~arrayOf(l)
::method xi_nsexpression_operand unguarded
  use strict arg o, args
  a = o~data["node"]; if a[1] == "func" & a[2] == "FUNCTION" then return self~expressed(a[3]); if a[1] == "of" then return self~expressed(a[2]); self~notOfThis(o, "operand")
::method xi_nsexpression_collection unguarded
  use strict arg o, args
  a = o~data["node"]; if a[1] == "sub" then return self~expressed(a[2]); if a[1] \== "list" then self~notOfThis(o, "collection"); l = .array~new; do i = 2 to a~items; l~append(self~expressed(a[i])~v); end; return self~arrayOf(l)
::method xi_nsexpression_predicate unguarded
  use strict arg o, args
  a = o~data["node"]; if a[1] \== "sub" then self~notOfThis(o, "predicate"); if a[4][1] == "pred" then return .OcV~new("@NSPredicate", a[4][2]); return self~predicateFrom(a[4])
::method xi_nsexpression_description unguarded
  use strict arg o, args
  return self~ns(self~pSide(o~data["node"]))
::method xi_nsexpression_isEqual_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSExpression") then return self~bool(.false); return self~bool(self~pSide(o~data["node"]) == self~pSide(args[1]~v~data["node"]))
::method xi_nsexpression_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~pSide(o~data["node"])~length)
::method xi_nsexpression_copyWithZone_ unguarded
  use strict arg o, args
  self~keep(o); return self~owned(o, "@NSExpression")
::method xi_nsexpression_copy unguarded
  use strict arg o, args
  return self~xi_nsexpression_copyWithZone_(o, args)
::method xi_nsexpression_allowEvaluation unguarded
  use strict arg o, args
  return self~void

/* ---- predicates know their kind ---- */
::constant operatorNames "< <= > >= == != MATCHES LIKE BEGINSWITH ENDSWITH IN"
::method kindly private unguarded
  use strict arg v
  o = v~v; if \o~data~isA(.directory) then return v; t = o~data["tree"]
  if t[1] == "cmp" then do; o~cls = self~classNamed("NSComparisonPredicate"); self~holdNode(o, t, 0); return .OcV~new("@NSComparisonPredicate", o); end
  if wordpos(t[1], "and or not") = 0 then return v
  o~cls = self~classNamed("NSCompoundPredicate"); l = .array~new; if t[1] == "not" then l~append(t[2]); else self~flattened(t, t[1], l); i = 0
  do x over l; i = i + 1; self~put2(o, "sub" || i, self~kindly(self~predicateFrom(x))~v); end; o~data["how"] = wordpos(t[1], "and or"); o~data["subs"] = i; return .OcV~new("@NSCompoundPredicate", o)
::method flattened private unguarded
  use strict arg t, how, l
  do i = 2 to 3; if t[i][1] == how then self~flattened(t[i], how, l); else l~append(t[i]); end
::method xc_nspredicate_predicateWithFormat_ unguarded
  use strict arg c, args
  return self~kindly(self~xc_nspredicate_predicateWithFormat_:super(c, args))
::method compares private unguarded
  use strict arg o, args
  how = args[4]~v; if how = 11 then self~refuse("NOT_HERE", "a comparison by a selector of one's own"); op = "CONTAINS"; if how = 100 then op = "BETWEEN"; if how < 11 then op = self~operatorNames~word(how + 1)
  f = ""; if args[5]~v // 2 = 1 then f = f || "c"; if args[5]~v % 2 // 2 = 1 then f = f || "d"; t = .array~of("cmp", .array~of("expr", args[1]~v), op, f, .array~of("expr", args[2]~v), word("- all any", args[3]~v + 1)~strip(, "-"))
  self~boxFor("NSComparisonPredicate", o); o~data["tree"] = t; self~holdNode(o, t, 0); return .OcV~new("@NSComparisonPredicate", o)
::method xi_nscomparisonpredicate_initWithLeftExpression_rightExpression_modifier_type_options_ unguarded
  use strict arg o, args
  return self~compares(o, args)
::method xc_nscomparisonpredicate_predicateWithLeftExpression_rightExpression_modifier_type_options_ unguarded
  use strict arg c, args
  return self~compares(self~boxFor("NSComparisonPredicate"), args)
::method xi_nscomparisonpredicate_leftExpression unguarded
  use strict arg o, args
  return self~expressed(o~data["tree"][2])
::method xi_nscomparisonpredicate_rightExpression unguarded
  use strict arg o, args
  return self~expressed(o~data["tree"][5])
::method xi_nscomparisonpredicate_predicateOperatorType unguarded
  use strict arg o, args
  p = o~data["tree"][3]; if p == "CONTAINS" then return .OcV~new("ulong", 99); if p == "BETWEEN" then return .OcV~new("ulong", 100); return .OcV~new("ulong", self~operatorNames~wordpos(p) - 1)
::method xi_nscomparisonpredicate_comparisonPredicateModifier unguarded
  use strict arg o, args
  return .OcV~new("ulong", max(0, wordpos(o~data["tree"][6], "all any")))
::method xi_nscomparisonpredicate_options unguarded
  use strict arg o, args
  f = o~data["tree"][4]; return .OcV~new("ulong", (f~pos("c") > 0) + 2 * (f~pos("d") > 0))

/* ---- arrays of pointers ---- */
::method pointerList private unguarded
  use strict arg weak, o = .nil
  if o == .nil then o = self~boxFor("NSPointerArray"); else self~boxFor("NSPointerArray", o); o~data["cells"] = .array~new; o~data["weak"] = weak; return .OcV~new("@NSPointerArray", o)
::method xi_nspointerarray_init unguarded
  use strict arg o, args
  return self~pointerList(.false, o)
::method xi_nspointerarray_initWithOptions_ unguarded
  use strict arg o, args
  if wordpos(args[1]~v // 256, "0 5") = 0 then self~refuse("NOT_HERE", "an NSPointerArray of anything but strong or weak objects"); return self~pointerList(args[1]~v // 256 = 5, o)
::method xc_nspointerarray_pointerArrayWithOptions_ unguarded
  use strict arg c, args
  return self~xi_nspointerarray_initWithOptions_(self~boxFor("NSPointerArray"), args)
::method xc_nspointerarray_strongObjectsPointerArray unguarded
  use strict arg c, args
  return self~pointerList(.false)
::method xc_nspointerarray_weakObjectsPointerArray unguarded
  use strict arg c, args
  return self~pointerList(.true)
::method pointed2 private unguarded
  use strict arg o, x
  if x~v \== .nil then if \x~v~isA(.OcObject) then self~refuse("NOT_HERE", "an NSPointerArray with a pointer that is no object"); return .array~of(self~holder(x~v, o~data["weak"]))
::method pointerSpot private unguarded
  use strict arg o, i, more, sel
  n = o~data["cells"]~items; if i >= n + more then self~throwNew("NSInvalidArgumentException", "*** -[NSConcretePointerArray" sel || "]: attempt to access pointer at index" i "beyond bounds" n); return i + 1
::method xi_nspointerarray_count unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["cells"]~items)
::method xi_nspointerarray_setCount_ unguarded
  use strict arg o, args
  n = self~convert(args[1], "ulong"); if n > 1000000 then self~refuse("MEMORY", "an NSPointerArray of" n "places"); l = o~data["cells"]
  do while l~items < n; l~append(self~pointed2(o, .OcV~new("@", .nil))); end; do while l~items > n; self~unpoint(l, l~items); end; o~mut = o~mut + 1; return self~void
::method unpoint private unguarded
  use strict arg l, i
  c = l[i][1]; l~delete(i); if c~owned & c~v~isA(.OcObject) then do; x = c~v; c~v = .nil; self~drop(x); end
::method xi_nspointerarray_addPointer_ unguarded
  use strict arg o, args
  o~data["cells"]~append(self~pointed2(o, args[1])); o~mut = o~mut + 1; return self~void
::method xi_nspointerarray_pointerAtIndex_ unguarded
  use strict arg o, args
  x = o~data["cells"][self~pointerSpot(o, self~convert(args[1], "ulong"), 0, "pointerAtIndex:")][1]~v; if x == .nil then return .OcV~new("^void", .nil); self~keep(x); self~later(x); return .OcV~new("^void", x)
::method xi_nspointerarray_insertPointer_atIndex_ unguarded
  use strict arg o, args
  i = self~pointerSpot(o, self~convert(args[2], "ulong"), 1, "insertPointer:atIndex:"); l = o~data["cells"]; c = self~pointed2(o, args[1]); if i > l~items then l~append(c); else if i = 1 then l~insert(c, .nil); else l~insert(c, i - 1); o~mut = o~mut + 1; return self~void
::method xi_nspointerarray_removePointerAtIndex_ unguarded
  use strict arg o, args
  self~unpoint(o~data["cells"], self~pointerSpot(o, self~convert(args[1], "ulong"), 0, "removePointerAtIndex:")); o~mut = o~mut + 1; return self~void
::method xi_nspointerarray_replacePointerAtIndex_withPointer_ unguarded
  use strict arg o, args
  i = self~pointerSpot(o, self~convert(args[1], "ulong"), 0, "replacePointerAtIndex:withPointer:"); l = o~data["cells"]; c = self~pointed2(o, args[2]); was = l[i][1]; l[i] = c; if was~owned & was~v~isA(.OcObject) then do; x = was~v; was~v = .nil; self~drop(x); end; o~mut = o~mut + 1; return self~void
::method xi_nspointerarray_compact unguarded
  use strict arg o, args
  l = o~data["cells"]; do i = l~items to 1 by -1; if l[i][1]~v == .nil then l~delete(i); end; self~note("COMPACT", "compact on a weak NSPointerArray is known to do nothing on Apple's systems until a NULL is added: here it always works"); o~mut = o~mut + 1; return self~void
::method xi_nspointerarray_allObjects unguarded
  use strict arg o, args
  l = .array~new; do c over o~data["cells"]; if c[1]~v \== .nil then l~append(c[1]~v); end; return self~arrayOf(l)
::method xi_nspointerarray_copyWithZone_ unguarded
  use strict arg o, args
  n = self~create("NSPointerArray"); self~pointerList(o~data["weak"], n); do c over o~data["cells"]; n~data["cells"]~append(self~pointed2(n, .OcV~new("@", c[1]~v))); end; return self~owned(n, "@NSPointerArray")
::method xi_nspointerarray_copy unguarded
  use strict arg o, args
  return self~xi_nspointerarray_copyWithZone_(o, args)
::method xi_nspointerarray_isEqual_ unguarded
  use strict arg o, args
  b = args[1]~v; if \self~kindOf(b, "NSPointerArray") then return self~bool(.false); if b~data["cells"]~items \= o~data["cells"]~items then return self~bool(.false); do i = 1 to b~data["cells"]~items; x = o~data["cells"][i][1]~v; y = b~data["cells"][i][1]~v; if x == y then iterate; if x == .nil | y == .nil then return self~bool(.false); if \self~same(x, y) then return self~bool(.false); end; return self~bool(.true)
::method xi_nspointerarray_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["cells"]~items)
::method xi_nspointerarray_description unguarded
  use strict arg o, args
  return self~ns("<NSConcretePointerArray:" self~address(o) || ">")
::method walk unguarded
  use strict arg o
  if o~cls~name == "NSPointerArray" then do; l = .array~new; do c over o~data["cells"]; l~append(c[1]~v); end; return l; end
  if o~cls~name == "NSDirectoryEnumerator" then return self~folderRest(o)
  if self~kindOf(o, "NSOrderedSet") then return self~asArray(o)~v~data
  return self~walk:super(o)

/* ---- folders walked through: each folder before what is in it, names in order ---- */
::method folderWalk private unguarded
  use strict arg base, how, url, o = .nil
  if base~length > 1 & base~right(1) == "/" then base = base~left(base~length - 1); if \self~isFolder(base) then return .nil
  o = self~boxFor("NSDirectoryEnumerator"); d = o~data; d["base"] = base; d["url"] = url; d["at"] = 0; l = .array~new; root = base; if root == "/" then root = ""
  do k over self~files~allIndexes; r = self~files~under(k, root); if r == .nil | k == "/" then iterate; if r == "" then iterate; if how % 4 // 2 = 1 then if ("/" || r)~pos("/.") > 0 then iterate; if how // 2 = 1 then if r~pos("/") > 0 then iterate; l~append(r~changeStr("/", "00"x)); end
  l = l~sort; do i = 1 to l~items; l[i] = l[i]~changeStr("00"x, "/"); end; d["list"] = l; if l~items > 1 & \self~anyOrder then self~note("NO_ORDER", "a folder lists its files in no particular order; here they are sorted"); return o
::method folderNext private unguarded
  use strict arg o
  d = o~data; d["at"] = d["at"] + 1; if d["at"] > d["list"]~items then do; d["at"] = d["list"]~items + 1; return .nil; end; r = d["list"][d["at"]]
  if d["url"] then return self~xc_nsurl_fileURLWithPath_(.nil, .array~of(self~ns(d["base"]~strip("T", "/") || "/" || r)))~v; return self~strObj(r)
::method folderRest private unguarded
  use strict arg o
  l = .array~new; do forever; x = self~folderNext(o); if x == .nil then leave; l~append(x); end; return l
::method xi_nsdirectoryenumerator_nextObject unguarded
  use strict arg o, args
  return .OcV~new("@", self~folderNext(o))
::method xi_nsdirectoryenumerator_allObjects unguarded
  use strict arg o, args
  return self~arrayOf(self~folderRest(o))
::method folderHere private unguarded
  use strict arg o
  d = o~data; if d["at"] < 1 | d["at"] > d["list"]~items then return .nil; return d["base"]~strip("T", "/") || "/" || d["list"][d["at"]]
::method xi_nsdirectoryenumerator_fileAttributes unguarded
  use strict arg o, args
  p = self~folderHere(o); if p == .nil then return .OcV~new("@NSDictionary", .nil); return self~xi_nsfilemanager_attributesOfItemAtPath_error_(.nil, .array~of(self~ns(p), self~noError))
::method xi_nsdirectoryenumerator_directoryAttributes unguarded
  use strict arg o, args
  return self~xi_nsfilemanager_attributesOfItemAtPath_error_(.nil, .array~of(self~ns(o~data["base"]), self~noError))
::method xi_nsdirectoryenumerator_level unguarded
  use strict arg o, args
  if self~folderHere(o) == .nil then return .OcV~new("ulong", 0); return .OcV~new("ulong", o~data["list"][o~data["at"]]~countStr("/") + 1)
::method xi_nsdirectoryenumerator_skipDescendants unguarded
  use strict arg o, args
  d = o~data; if self~folderHere(o) == .nil then return self~void; p = d["list"][d["at"]] || "/"; do while d["at"] < d["list"]~items; if \d["list"][d["at"] + 1]~startsWith(p) then leave; d["list"]~delete(d["at"] + 1); end; return self~void
::method xi_nsdirectoryenumerator_skipDescendents unguarded
  use strict arg o, args
  return self~xi_nsdirectoryenumerator_skipDescendants(o, args)
::method xi_nsfilemanager_enumeratorAtPath_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSDirectoryEnumerator", .nil); return .OcV~new("@NSDirectoryEnumerator", self~folderWalk(self~text(args[1]~v), 0, .false))
::method xi_nsfilemanager_enumeratorAtURL_includingPropertiesForKeys_options_errorHandler_ unguarded
  use strict arg o, args
  return .OcV~new("@NSDirectoryEnumerator", self~folderWalk(self~urlPath(args[1]~v), args[3]~v, .true))
::method xi_nsfilemanager_contentsOfDirectoryAtURL_includingPropertiesForKeys_options_error_ unguarded
  use strict arg o, args
  e = self~folderWalk(self~urlPath(args[1]~v), args[3]~v - args[3]~v // 2 + 1, .true); if e == .nil then do; self~failed(args[4], "NSCocoaErrorDomain", 260, "The folder doesn" || "e28099"x || "t exist."); return .OcV~new("@NSArray", .nil); end; return self~arrayOf(self~folderRest(e))
::method xi_nsfilemanager_subpathsOfDirectoryAtPath_error_ unguarded
  use strict arg o, args
  e = self~folderWalk(self~text(args[1]~v), 0, .false); if e == .nil then do; self~failed(args[2], "NSCocoaErrorDomain", 260, "The folder doesn" || "e28099"x || "t exist."); return .OcV~new("@NSArray", .nil); end; return self~arrayOf(self~folderRest(e))
::method usualFolder private unguarded              /* folders are there when they are asked for */
  use strict arg which, domain
  if domain // 2 = 0 then return ""; i = wordpos(which, "9 13 14 5 12 15 17 1 18 19"); if i = 0 then self~refuse("NOT_HERE", "the folder number" which "of NSSearchPathForDirectoriesInDomains")
  p = "/home/user/" || word("Documents Library/Caches Library/Application|Support Library Desktop Downloads Movies Applications Music Pictures", i)~translate(" ", "|"); f = ""; do w over p~substr(2)~makeArray("/"); f = f || "/" || w; if \self~isFolder(f) then self~files[f] = .array~new; end; return p
::method cFunction unguarded
  use strict arg w
  if w == "NSSearchPathForDirectoriesInDomains" then return .true; return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  if w \== "NSSearchPathForDirectoriesInDomains" then return self~callC:super(w, nodes)
  p = self~usualFolder(self~eval(nodes[1])~v, self~eval(nodes[2])~v); long = self~truth(self~eval(nodes[3])); if p == "" then return self~arrayOf(.array~new); if \long then p = "~" || p~substr(11); return self~textsOf(.array~of(p))
::method xi_nsfilemanager_URLsForDirectory_inDomains_ unguarded
  use strict arg o, args
  p = self~usualFolder(args[1]~v, args[2]~v); if p == "" then return self~arrayOf(.array~new); return self~arrayOf(.array~of(self~xc_nsurl_fileURLWithPath_(.nil, .array~of(self~ns(p)))~v))
::method xi_nsfilemanager_URLForDirectory_inDomain_appropriateForURL_create_error_ unguarded
  use strict arg o, args
  p = self~usualFolder(args[1]~v, args[2]~v); if p == "" then return .OcV~new("@NSURL", .nil); return self~xc_nsurl_fileURLWithPath_(.nil, .array~of(self~ns(p)))
::method xi_nsfilemanager_homeDirectoryForCurrentUser unguarded
  use strict arg o, args
  return self~xc_nsurl_fileURLWithPath_(.nil, .array~of(self~ns("/home/user")))
::method xi_nsstring_stringByStandardizingPath unguarded
  use strict arg o, args
  p = self~text(o); if p == "" then return self~ns(p); if p == "~" | p~startsWith("~/") then p = "/home/user" || p~substr(2); if p~startsWith("/private/") then if self~isFolder(p~substr(9)) then p = p~substr(9); l = .array~new; whole = p~left(1) == "/"
  do w over p~makeArray("/"); if w == "" | w == "." then iterate; if w == ".." & whole then do; if l~items > 0 then l~delete(l~items); iterate; end; l~append(w); end; r = l~toString("L", "/"); if whole then r = "/" || r; return self~ns(r)
::method xi_nsstring_stringByResolvingSymlinksInPath unguarded
  use strict arg o, args
  return self~xi_nsstring_stringByStandardizingPath(o, args)

/* ---- mutableSetValueForKey: ---- */
::method xi_nsobject_mutableSetValueForKey_ unguarded
  use strict arg o, args
  k = self~text(args[1]~v); up = k~left(1)~upper || k~substr(2); if o~cls~builtin then self~refuse("NOT_HERE", "mutableSetValueForKey: on" self~article(o~cls~name))
  p = self~create("NSKeyValueMutableSet"); p~data = .OcTable~new(self); self~fresh(p); self~linked(p, .array~of(o, k, up)); return .OcV~new("@NSMutableSet", p)
::method setBack unguarded                          /* what came and what went, by the author's methods, the setter or the variable */
  use strict arg o, k, up, was, p, sel
  come = .array~new; gone = .array~new; do x over p~data~keys; if was~at(x) = 0 then come~append(x); end; do x over was~keys; if p~data~at(x) = 0 then gone~append(x); end
  r = .OcV~new("@", o); if come~items + gone~items = 0 then return
  one = self~finds2(o~cls, "add" || up || "Object:") & self~finds2(o~cls, "remove" || up || "Object:"); many = self~finds2(o~cls, "add" || up || ":") & self~finds2(o~cls, "remove" || up || ":")
  if one | many then do
    if gone~items > 0 then do; if many & (gone~items > 1 | \one) then self~send(r, "remove" || up || ":", .array~of(self~setGiven(gone))); else do x over gone; self~send(r, "remove" || up || "Object:", .array~of(.OcV~new("@", x))); end; end
    if come~items > 0 then do; if many & (come~items > 1 | \one) then self~send(r, "add" || up || ":", .array~of(self~setGiven(come))); else do x over come; self~send(r, "add" || up || "Object:", .array~of(.OcV~new("@", x))); end; end
    return
  end
  kind = 2; spots = self~setGiven(come)~v; if come~items = 0 then do; kind = 3; spots = self~setGiven(gone)~v; end; if come~items > 0 & gone~items > 0 then do; kind = 4; self~pairUp(spots, self~setGiven(gone)~v); end
  self~putWhole(o, k, up, kind, spots, self~setGiven(p~data~keys~copy)~v)
::method setGiven private unguarded
  use strict arg l
  s = self~create("NSMutableSet"); s~data = .OcTable~new(self); self~fresh(s); self~setOf(s, l); return .OcV~new("@NSSet", s)

/* ---- small things ---- */
::method opReady private unguarded                  /* a cancelled one waits for nobody */
  use strict arg o
  if self~xi_nsoperation_isCancelled(o, .array~new)~v then return .true; return self~opReady:super(o)
::method xi_nsoperation_queuePriority unguarded     /* one of five */
  use strict arg o, args
  p = self~xi_nsoperation_queuePriority:super(o, args)~v; q = 0; if p <= -8 then q = -8; else if p < 0 then q = -4; else if p >= 8 then q = 8; else if p > 0 then q = 4; return .OcV~new("long", q)
::method xi_nsrunloop_init unguarded
  use strict arg o, args
  return .OcV~new("@NSRunLoop", .nil)
::method xi_nstimer_initWithFireDate_interval_target_selector_userInfo_repeats_ unguarded
  use strict arg o, args
  t = self~timer(args[2], args[3]~v, args[4]~v, args[5]~v, self~truth(args[6])); return self~timedAt(o, t, args[1])
::method xi_nstimer_initWithFireDate_interval_repeats_block_ unguarded
  use strict arg o, args
  t = self~timer(args[2], .nil, "", .nil, self~truth(args[3]), args[4]~v); return self~timedAt(o, t, args[1])
::method timedAt private unguarded
  use strict arg o, t, d
  o~data = t~data; t~data = .directory~new; t~data["valid"] = .false; o~data["at"] = self~dateMoment(d~v); return .OcV~new("@NSTimer", o)
::method xi_nstimer_setFireDate_ unguarded
  use strict arg o, args
  if o~data["valid"] then do; o~data["at"] = self~dateMoment(args[1]~v); if o~data["set"] == .true then self~retime(o, o~data["at"]); end; return self~void
::method xi_nsmutableurlrequest_setAllHTTPHeaderFields_ unguarded      /* it adds to what is there */
  use strict arg o, args
  if args[1]~v == .nil then return self~xi_nsmutableurlrequest_setAllHTTPHeaderFields_:super(o, args); t = args[1]~v~data; do i = 1 to t~keys~items; self~headerSet(o, self~text(t~keys[i]), self~text(t~values[i]), .false); end; return self~void


/* ---- predicates and expressions in an archive ---- */
::method packed private unguarded
  use strict arg o, seen
  if o~isA(.OcObject) then if o~cls~builtin then if self~kindOf(o, "NSPredicate") | self~kindOf(o, "NSExpression") then do
    if seen~hasIndex(o) then return seen[o]; p = .array~new; seen[o] = p; k = "node"; if \o~data~hasIndex(k) then k = "tree"; if o~data~isA(.array) then self~refuse("NOT_HERE", "an archive with a predicate made of a block in it")
    p[1] = "NODE"; p[2] = o~cls; p[3] = k; p[4] = self~nodePacked(o~data[k], seen); return p
  end
  return self~packed:super(o, seen)
::method nodePacked private unguarded
  use strict arg a, seen
  r = .array~new; do i = 1 to a~items; x = a[i]; if x~isA(.OcObject) then r~append(.OcV~new("pack", self~packed(x, seen))); else if x~isA(.array) then r~append(self~nodePacked(x, seen)); else r~append(x); end; return r
::method unpacked private unguarded
  use strict arg p, made
  if p \== .nil then if p[1] == "NODE" then do
    if made~hasIndex(p) then return made[p]; t = self~nodeUnpacked(p[4], made); if p[3] == "node" then o = self~expressed(t)~v; else o = self~kindly(self~predicateFrom(t))~v
    self~holdNode(o, t, 0); made[p] = o; made[.OcMirror]~append(p); self~keep(o); return o
  end
  return self~unpacked:super(p, made)
::method nodeUnpacked private unguarded
  use strict arg a, made
  r = .array~new; do x over a; if x~isA(.OcV) then r~append(self~unpacked(x~v, made)); else if x~isA(.array) then r~append(self~nodeUnpacked(x, made)); else r~append(x); end; return r
::constant GC_NSPredicate "supportsSecureCoding"
::method xc_nspredicate_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsexpression_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
/* the defaults can be observed, as any object */
::method xi_nsuserdefaults_setObject_forKey_ unguarded
  use strict arg o, args
  if o~watchers == .nil | args[1]~v == .nil then return self~xi_nsuserdefaults_setObject_forKey_:super(o, args)   /* nil is a removal, told there */
  k = self~text(args[2]~v); do; was = self~kept(o, args[2]~v); if was \== .nil then if self~same(was, args[1]~v) then return self~xi_nsuserdefaults_setObject_forKey_:super(o, args); end; self~willChange(o, k); r = self~xi_nsuserdefaults_setObject_forKey_:super(o, args); self~didChange(o, k); return r
::method xi_nsuserdefaults_removeObjectForKey_ unguarded
  use strict arg o, args
  if o~watchers == .nil then return self~xi_nsuserdefaults_removeObjectForKey_:super(o, args); k = self~text(args[1]~v); self~willChange(o, k); r = self~xi_nsuserdefaults_removeObjectForKey_:super(o, args); self~didChange(o, k); return r

/* ---- NSOrderedSet: what an array of its objects does, and what a set does ---- */
::constant GI_NSOrderedSet "countByEnumeratingWithState:objects:count: reverseObjectEnumerator objectEnumerator sortedArrayUsingDescriptors: sortedArrayUsingComparator: sortedArrayWithOptions:usingComparator: objectsAtIndexes: indexOfObjectPassingTest: indexOfObjectWithOptions:passingTest: indexesOfObjectsPassingTest: indexesOfObjectsWithOptions:passingTest: enumerateObjectsWithOptions:usingBlock: enumerateObjectsAtIndexes:options:usingBlock: setValue:forKey: valueForKey: isSubsetOfSet: isSubsetOfOrderedSet: intersectsSet: intersectsOrderedSet: initWithObject: initWithObjects: initWithOrderedSet: initWithSet: reversedOrderedSet filteredOrderedSetUsingPredicate: copy copyWithZone: mutableCopy mutableCopyWithZone:"
::constant GC_NSOrderedSet "orderedSetWithObject: orderedSetWithOrderedSet: orderedSetWithSet:"
::constant GI_NSMutableOrderedSet "sortUsingComparator: sortWithOptions:usingComparator: sortUsingDescriptors: exchangeObjectAtIndex:withObjectAtIndex: replaceObjectAtIndex:withObject: setObject:atIndexedSubscript: removeObjectsInArray: removeObjectsAtIndexes: removeObjectsInRange: insertObjects:atIndexes: filterUsingPredicate: setObject:atIndex: moveObjectsAtIndexes:toIndex: unionOrderedSet: minusOrderedSet: intersectOrderedSet: unionSet: minusSet: intersectSet: initWithCapacity:"
::constant GC_NSMutableOrderedSet "orderedSetWithCapacity:"
::method asArray private unguarded
  use strict arg o, cls = "NSArray"
  if \o~data~isA(.array) then o~data = .array~new; return self~arr(o~data~copy, cls)
::method reorder private unguarded
  use strict arg o, l
  old = o~data; o~data = .array~new; self~orderly(o, l); self~markTouched(o); do x over old; self~drop(x); end; self~changed(o); return self~void
::method inOrder private unguarded                     /* a fresh one of these objects */
  use strict arg cls, l
  o = self~create(cls); self~fresh(o); self~orderly(o, l); return .OcV~new("@NSOrderedSet", o)
::method partsOf2 private unguarded                    /* the objects of a set or an ordered set */
  use strict arg x
  if x == .nil then return .array~new; if x~data~isA(.array) then return x~data~copy; return self~walk(x)
::method hasOne private unguarded
  use strict arg l, x
  do y over l; if self~same(x, y) then return .true; end; return .false
::method xi_nsorderedset_countByEnumeratingWithState_objects_count_ unguarded
  use strict arg o, args
  return self~counted2(o, args)
::method xi_nsorderedset_reverseObjectEnumerator unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "reverseObjectEnumerator", args)
::method xi_nsorderedset_objectEnumerator unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "objectEnumerator", args)
::method xi_nsorderedset_sortedArrayUsingDescriptors_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "sortedArrayUsingDescriptors:", args)
::method xi_nsorderedset_sortedArrayUsingComparator_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "sortedArrayUsingComparator:", args)
::method xi_nsorderedset_sortedArrayWithOptions_usingComparator_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "sortedArrayWithOptions:usingComparator:", args)
::method xi_nsorderedset_objectsAtIndexes_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "objectsAtIndexes:", args)
::method xi_nsorderedset_indexOfObjectPassingTest_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "indexOfObjectPassingTest:", args)
::method xi_nsorderedset_indexOfObjectWithOptions_passingTest_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "indexOfObjectWithOptions:passingTest:", args)
::method xi_nsorderedset_indexesOfObjectsPassingTest_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "indexesOfObjectsPassingTest:", args)
::method xi_nsorderedset_indexesOfObjectsWithOptions_passingTest_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "indexesOfObjectsWithOptions:passingTest:", args)
::method xi_nsorderedset_enumerateObjectsWithOptions_usingBlock_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "enumerateObjectsWithOptions:usingBlock:", args)
::method xi_nsorderedset_enumerateObjectsAtIndexes_options_usingBlock_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "enumerateObjectsAtIndexes:options:usingBlock:", args)
::method xi_nsorderedset_setValue_forKey_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "setValue:forKey:", args)
::method xi_nsmutableorderedset_sortUsingComparator_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "sortUsingComparator:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_sortWithOptions_usingComparator_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "sortWithOptions:usingComparator:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_sortUsingDescriptors_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "sortUsingDescriptors:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_exchangeObjectAtIndex_withObjectAtIndex_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "exchangeObjectAtIndex:withObjectAtIndex:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_replaceObjectAtIndex_withObject_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "replaceObjectAtIndex:withObject:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_setObject_atIndexedSubscript_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "setObject:atIndexedSubscript:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_removeObjectsInArray_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "removeObjectsInArray:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_removeObjectsAtIndexes_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "removeObjectsAtIndexes:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_removeObjectsInRange_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "removeObjectsInRange:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_insertObjects_atIndexes_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "insertObjects:atIndexes:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_filterUsingPredicate_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "filterUsingPredicate:", args); return self~reorder(o, a~v~data)
::method xi_nsorderedset_isSubsetOfSet_ unguarded
  use strict arg o, args
  l = self~partsOf2(args[1]~v); do x over self~asArray(o)~v~data; if \self~hasOne(l, x) then return self~bool(.false); end; return self~bool(.true)
::method xi_nsorderedset_isSubsetOfOrderedSet_ unguarded
  use strict arg o, args
  l = self~partsOf2(args[1]~v); do x over self~asArray(o)~v~data; if \self~hasOne(l, x) then return self~bool(.false); end; return self~bool(.true)
::method xi_nsorderedset_intersectsSet_ unguarded
  use strict arg o, args
  l = self~partsOf2(args[1]~v); do x over self~asArray(o)~v~data; if self~hasOne(l, x) then return self~bool(.true); end; return self~bool(.false)
::method xi_nsorderedset_intersectsOrderedSet_ unguarded
  use strict arg o, args
  l = self~partsOf2(args[1]~v); do x over self~asArray(o)~v~data; if self~hasOne(l, x) then return self~bool(.true); end; return self~bool(.false)
::method xi_nsmutableorderedset_unionSet_ unguarded
  use strict arg o, args
  self~orderly(o, self~partsOf2(args[1]~v)); self~changed(o); return self~void
::method xi_nsmutableorderedset_unionOrderedSet_ unguarded
  use strict arg o, args
  self~orderly(o, self~partsOf2(args[1]~v)); self~changed(o); return self~void
::method xi_nsmutableorderedset_minusSet_ unguarded
  use strict arg o, args
  l = self~partsOf2(args[1]~v); r = .array~new; do x over o~data; if \self~hasOne(l, x) then r~append(x); end; return self~reorder(o, r)
::method xi_nsmutableorderedset_minusOrderedSet_ unguarded
  use strict arg o, args
  l = self~partsOf2(args[1]~v); r = .array~new; do x over o~data; if \self~hasOne(l, x) then r~append(x); end; return self~reorder(o, r)
::method xi_nsmutableorderedset_intersectSet_ unguarded
  use strict arg o, args
  l = self~partsOf2(args[1]~v); r = .array~new; do x over o~data; if self~hasOne(l, x) then r~append(x); end; return self~reorder(o, r)
::method xi_nsmutableorderedset_intersectOrderedSet_ unguarded
  use strict arg o, args
  l = self~partsOf2(args[1]~v); r = .array~new; do x over o~data; if self~hasOne(l, x) then r~append(x); end; return self~reorder(o, r)
::method xi_nsmutableorderedset_setObject_atIndex_ unguarded
  use strict arg o, args
  if self~convert(args[2], "ulong") = o~data~items then return self~xi_nsmutableorderedset_addObject_(o, .array~of(args[1])); return self~xi_nsmutableorderedset_replaceObjectAtIndex_withObject_(o, .array~of(args[2], args[1]))
::method xi_nsmutableorderedset_moveObjectsAtIndexes_toIndex_ unguarded     /* the index is counted without them */
  use strict arg o, args
  l = self~send(self~asArray(o), "objectsAtIndexes:", .array~of(args[1]))~v~data; r = .array~new; do x over o~data; if \self~hasOne(l, x) then r~append(x); end
  n = self~convert(args[2], "ulong"); if n > r~items then self~throwNew("NSRangeException", "*** -[__NSOrderedSetM moveObjectsAtIndexes:toIndex:]: index" n "beyond bounds"); return self~reorder(o, r~section(1, n)~~appendAll(l)~~appendAll(r~section(n + 1)))
::method xi_nsmutableorderedset_initWithCapacity_ unguarded
  use strict arg o, args
  return self~orderly(o, .array~new)
::method xc_nsmutableorderedset_orderedSetWithCapacity_ unguarded
  use strict arg c, args
  return self~inOrder(c, .array~new)
::method xi_nsorderedset_valueForKey_ unguarded
  use strict arg o, args
  v = self~send(self~asArray(o), "valueForKey:", args); if self~text(args[1]~v)~left(1) == "@" then return v; return self~inOrder("NSOrderedSet", v~v~data)
::method xi_nsorderedset_initWithObject_ unguarded
  use strict arg o, args
  return self~orderly(o, .array~of(self~notNil(args, 1, "-[NSOrderedSet initWithObject:]")))
::method xi_nsorderedset_initWithObjects_ unguarded
  use strict arg o, args
  l = .array~new; do x over args; if x~v == .nil then leave; l~append(self~convert(x, "@")); end; return self~orderly(o, l)
::method xi_nsorderedset_initWithOrderedSet_ unguarded
  use strict arg o, args
  return self~orderly(o, self~partsOf2(args[1]~v))
::method xi_nsorderedset_initWithSet_ unguarded
  use strict arg o, args
  return self~orderly(o, self~partsOf2(args[1]~v))
::method xc_nsorderedset_orderedSetWithObject_ unguarded
  use strict arg c, args
  return self~inOrder(c, .array~of(self~notNil(args, 1, "+[NSOrderedSet orderedSetWithObject:]")))
::method xc_nsorderedset_orderedSetWithOrderedSet_ unguarded
  use strict arg c, args
  return self~inOrder(c, self~partsOf2(args[1]~v))
::method xc_nsorderedset_orderedSetWithSet_ unguarded
  use strict arg c, args
  return self~inOrder(c, self~partsOf2(args[1]~v))
::method xi_nsorderedset_reversedOrderedSet unguarded
  use strict arg o, args
  l = .array~new; do i = o~data~items to 1 by -1; l~append(o~data[i]); end; return self~inOrder("NSOrderedSet", l)
::method xi_nsorderedset_filteredOrderedSetUsingPredicate_ unguarded
  use strict arg o, args
  return self~inOrder("NSOrderedSet", self~send(self~asArray(o), "filteredArrayUsingPredicate:", args)~v~data)
::method xi_nsorderedset_copyWithZone_ unguarded
  use strict arg o, args
  if o~cls~name == "NSOrderedSet" then do; self~keep(o); return self~owned(o, "@NSOrderedSet"); end; n = self~create("NSOrderedSet"); self~orderly(n, self~asArray(o)~v~data); return self~owned(n, "@NSOrderedSet")
::method xi_nsorderedset_mutableCopyWithZone_ unguarded
  use strict arg o, args
  n = self~create("NSMutableOrderedSet"); self~orderly(n, self~asArray(o)~v~data); return self~owned(n, "@NSMutableOrderedSet")
::method xi_nsorderedset_copy unguarded
  use strict arg o, args
  return self~xi_nsorderedset_copyWithZone_(o, args)
::method xi_nsorderedset_mutableCopy unguarded
  use strict arg o, args
  return self~xi_nsorderedset_mutableCopyWithZone_(o, args)
