/* OcFoundation.cls -- the part of Foundation this interpreter has.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  Each class lists its selectors; a selector's method is named after class,
 *  I (instance) or C (class) and selector, with _ for :. What is not listed
 *  is an unrecognized selector, as it would be for a misspelled one: the
 *  README says what is here.
 */
::requires "OcRuntime.cls"
::options digits 60

/* a dictionary's or a set's keys. As in Foundation hash is asked first, and isEqual: only where the
 * hashes are alike. Each entry has a number for life (ids, always rising). A label tells where it is:
 *  s n c o   a string, a number, a class, an object that is equal to itself alone: one entry
 *  h         an object with isEqual: and hash, by its hash: the entries to ask
 *  (none)    what has no hash to go by here: each of these is asked */
::class OcTable public
::constant module_version "0.39"
::constant module_lastChanged "2027-01-01"
::attribute keys get unguarded
::attribute values get unguarded
::method init unguarded
  expose engine keys values index ids tags loose next last
  use strict arg engine
  keys = .array~new; values = .array~new; index = .directory~new; ids = .array~new; tags = .array~new; loose = .array~new; next = 1; last = .nil
::method tag private unguarded
  expose engine
  use strict arg k
  if k~isA(.OcClass) then return "c" || k~name
  d = k~data
  if engine~isText(k) then return "s" || d~string
  if engine~boxed(k) then return "n" || d~v
  return engine~hashTag(k)
::method at unguarded
  expose engine keys index ids tags loose last lastTag
  use strict arg k
  g = self~tag(k); last = k; lastTag = g
  if g == "" then do; do i = 1 to keys~items; if "snco"~pos(tags[i]~left(1)) > 0 & tags[i] \== "" then iterate; if engine~same(keys[i], k) then return i; end; return 0; end
  if g~left(1) \== "h" then do; if index~hasIndex(g) then return self~place(index[g]); return 0; end
  if index~hasIndex(g) then do n over index[g]~allItems; i = self~place(n); if i > 0 then if engine~same(keys[i], k) then return i; end
  do n over loose~allItems; i = self~place(n); if i > 0 then if engine~same(keys[i], k) then return i; end
  return 0
::method place private unguarded                          /* where the entry with this number stands now */
  expose ids
  use strict arg n
  if n <= ids~items then if ids[n] = n then return n
  a = 1; b = min(n, ids~items)
  do while a <= b; m = (a + b) % 2; if ids[m] = n then return m; if ids[m] < n then a = m + 1; else b = m - 1; end
  return 0
::method add unguarded
  expose last lastTag
  use strict arg k, v
  if last == k then g = lastTag; else g = self~tag(k)
  last = .nil; self~enter(k, v, g)
::method enter unguarded
  expose keys values index ids tags loose next
  use strict arg k, v, g
  keys~append(k); values~append(v); ids~append(next); tags~append(g)
  if g == "" then loose~append(next)
  else if g~left(1) == "h" then do; if \index~hasIndex(g) then index[g] = .array~new; index[g]~append(next); end
  else index[g] = next
  next = next + 1
::method delete unguarded
  expose keys values index ids tags loose last
  use strict arg i
  g = tags[i]; n = ids[i]; last = .nil
  keys~delete(i); values~delete(i); ids~delete(i); tags~delete(i)
  if g == "" then loose~delete(loose~index(n))
  else if g~left(1) == "h" then do; l = index[g]; l~delete(l~index(n)); if l~items = 0 then index~remove(g); end
  else index~remove(g)
::method copy unguarded
  expose engine keys values tags
  t = .OcTable~new(engine)
  do i = 1 to keys~items; t~enter(keys[i], values[i], tags[i]); end
  return t

::class OcFoundation public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"

::constant I_NSObject "addObserver:forKeyPath:options:context: removeObserver:forKeyPath: removeObserver:forKeyPath:context: willChangeValueForKey: didChangeValueForKey: observeValueForKeyPath:ofObject:change:context: init class superclass isKindOfClass: isMemberOfClass: respondsToSelector: conformsToProtocol: isEqual: hash description debugDescription self performSelector: performSelector:withObject: performSelector:withObject:withObject: retain release autorelease retainCount copy mutableCopy dealloc doesNotRecognizeSelector: valueForKey: setValue:forKey:"
::constant C_NSObject "isKindOfClass: isMemberOfClass: isEqual: hash performSelector: performSelector:withObject: copy retain release autorelease debugDescription alloc new class superclass description respondsToSelector: instancesRespondToSelector: conformsToProtocol: isSubclassOfClass: self initialize load"
::constant I_NSString "dataUsingEncoding: initWithData:encoding: longLongValue length characterAtIndex: isEqualToString: isEqual: hash description uppercaseString lowercaseString capitalizedString stringByAppendingString: stringByAppendingFormat: initWithFormat: initWithString: initWithUTF8String: UTF8String substringFromIndex: substringToIndex: substringWithRange: rangeOfString: hasPrefix: hasSuffix: containsString: componentsSeparatedByString: stringByReplacingOccurrencesOfString:withString: stringByTrimmingCharactersInSet: intValue integerValue doubleValue floatValue boolValue compare: caseInsensitiveCompare: copy mutableCopy init"
::constant C_NSString "string stringWithFormat: stringWithString: stringWithUTF8String:"
::constant I_NSMutableString "appendString: appendFormat: setString: insertString:atIndex: deleteCharactersInRange: initWithCapacity:"
::constant C_NSMutableString "stringWithCapacity:"
::constant I_NSNumber "intValue integerValue longValue unsignedIntegerValue unsignedIntValue doubleValue floatValue boolValue charValue isEqualToNumber: isEqual: hash compare: stringValue description initWithInt: initWithDouble: copy"
::constant C_NSNumber "numberWithInt: numberWithInteger: numberWithLong: numberWithUnsignedInteger: numberWithUnsignedInt: numberWithDouble: numberWithFloat: numberWithBool: numberWithChar:"
::constant I_NSArray "sortedArrayUsingDescriptors: filteredArrayUsingPredicate: valueForKey: arrayByAddingObjectsFromArray: init count objectAtIndex: objectAtIndexedSubscript: firstObject lastObject containsObject: indexOfObject: arrayByAddingObject: componentsJoinedByString: sortedArrayUsingSelector: sortedArrayUsingComparator: enumerateObjectsUsingBlock: subarrayWithRange: reverseObjectEnumerator objectEnumerator isEqualToArray: isEqual: hash makeObjectsPerformSelector: initWithObjects: initWithArray: copy mutableCopy description"
::constant C_NSArray "array arrayWithObjects: arrayWithObject: arrayWithArray:"
::constant I_NSMutableArray "sortUsingDescriptors: filterUsingPredicate: removeObjectsInArray: addObject: insertObject:atIndex: removeObjectAtIndex: removeObject: removeLastObject removeAllObjects replaceObjectAtIndex:withObject: setObject:atIndexedSubscript: addObjectsFromArray: sortUsingSelector: sortUsingComparator: exchangeObjectAtIndex:withObjectAtIndex: initWithCapacity:"
::constant C_NSMutableArray "arrayWithCapacity:"
::constant I_NSDictionary "objectEnumerator keysSortedByValueUsingSelector: keysSortedByValueUsingComparator: init count objectForKey: objectForKeyedSubscript: valueForKey: allKeys allValues enumerateKeysAndObjectsUsingBlock: keyEnumerator isEqualToDictionary: isEqual: hash initWithObjectsAndKeys: initWithDictionary: copy mutableCopy description"
::constant C_NSDictionary "dictionary dictionaryWithObjectsAndKeys: dictionaryWithObject:forKey: dictionaryWithDictionary: dictionaryWithObjects:forKeys:"
::constant I_NSMutableDictionary "setObject:forKey: setObject:forKeyedSubscript: setValue:forKey: removeObjectForKey: removeAllObjects addEntriesFromDictionary: initWithCapacity:"
::constant C_NSMutableDictionary "dictionaryWithCapacity:"
::constant I_NSSet "valueForKey: objectEnumerator enumerateObjectsUsingBlock: makeObjectsPerformSelector: isSubsetOfSet: intersectsSet: setByAddingObject: init count containsObject: member: allObjects anyObject isEqualToSet: isEqual: hash initWithObjects: initWithArray: copy mutableCopy description"
::constant C_NSSet "set setWithObjects: setWithArray: setWithObject:"
::constant I_NSMutableSet "unionSet: minusSet: intersectSet: addObject: removeObject: removeAllObjects addObjectsFromArray: initWithCapacity:"
::constant C_NSMutableSet "setWithCapacity:"
::constant I_NSException "name reason userInfo raise initWithName:reason:userInfo: description"
::constant C_NSException "exceptionWithName:reason:userInfo: raise:format:"
::constant I_NSError "domain code userInfo localizedDescription initWithDomain:code:userInfo: description"
::constant C_NSError "errorWithDomain:code:userInfo:"
::constant I_NSNull "description"
::constant C_NSNull "null"
::constant I_NSAutoreleasePool "init drain release"
::constant C_NSAutoreleasePool ""
::constant I_NSCharacterSet ""
::constant C_NSCharacterSet "whitespaceCharacterSet whitespaceAndNewlineCharacterSet newlineCharacterSet characterSetWithCharactersInString:"
::constant I_NSEnumerator "nextObject allObjects"
::constant C_NSEnumerator ""
::constant I_NSZone ""
::constant C_NSZone ""
::constant I_NSProxy ""
::constant C_NSProxy ""

/* what a message to nil answers, where only Foundation knows the message */
::constant answerTypes "length=ulong count=ulong hash=ulong retainCount=ulong intValue=int integerValue=long longValue=long unsignedIntegerValue=ulong doubleValue=double floatValue=float boolValue=bool isEqual:=bool isEqualToString:=bool isEqualToArray:=bool isEqualToNumber:=bool containsObject:=bool containsString:=bool hasPrefix:=bool hasSuffix:=bool isKindOfClass:=bool respondsToSelector:=bool code=long compare:=long indexOfObject:=ulong characterAtIndex:=ushort UTF8String=cstr rangeOfString:={NSRange} addObject:=void release=void"

::method native unguarded
  expose have
  use strict arg cls, sel, ofClass
  if \var("have") then have = .directory~new
  k = "I_"; if ofClass then k = "C_"
  k = k || cls
  if \have~hasIndex(k) then do
    s = .set~new; do w over self~nativeList(cls, ofClass); s~put(w); end
    have[k] = s
  end
  return have[k]~hasIndex(sel)

::method nativeList unguarded
  use strict arg cls, ofClass
  k = "I_"; if ofClass then k = "C_"
  if \self~hasMethod(k || cls) then return .array~new
  return self~sendWith(k || cls, .array~new)~makeArray(" ")

::method nativeAnswer unguarded
  expose answer
  use strict arg sel
  if \var("answer") then do
    answer = .directory~new
    do w over self~answerTypes~makeArray(" "); p = w~lastPos("="); answer[w~left(p - 1)] = w~substr(p + 1); end
  end
  if answer~hasIndex(sel) then return answer[sel]
  return "@"

::method callNative unguarded
  use strict arg cls, sel, r, args, ofClass
  k = "XI_"; if ofClass then k = "XC_"
  many = wordpos(sel, "initWithFormat:locale: expressionWithFormat: stringByAppendingFormat: initWithFormat: stringWithFormat: appendFormat: initWithObjects: arrayWithObjects: setWithObjects: dictionaryWithObjectsAndKeys: initWithObjectsAndKeys: raise:format: orderedSetWithObjects: localizedStringWithFormat: predicateWithFormat:") > 0
  if \many then if args~items \= sel~countStr(":") then self~refuse("ARGUMENTS", sel "is given" args~items "argument(s)")
  if \ofClass then if cls~pos("Array") + cls~pos("Dictionary") + cls~pos("Set") > 0 then self~touchObject(r~v, .false)
  if self~callsWatched then do
    sign = "-"; if ofClass then sign = "+"
    w = ""; if wordpos(sel, "objectForKey: objectForKeyedSubscript: firstObject lastObject anyObject member: valueForKey: nextObject dataUsingEncoding: stringWithUTF8String: stringWithContentsOfFile:encoding:error: dataWithContentsOfFile: contentsAtPath: contentsOfDirectoryAtPath:error: JSONObjectWithData:options:error: dataWithJSONObject:options:error: numberFromString: dateFromString: fileHandleForReadingAtPath: fileHandleForWritingAtPath: regularExpressionWithPattern:options:error: firstMatchInString:options:range:") > 0 then w = "nil"; if sel == "tryLock" | sel~pos("writeToFile:") = 1 | wordpos(sel, "removeItemAtPath:error: moveItemAtPath:toPath:error: copyItemAtPath:toPath:error: createDirectoryAtPath:withIntermediateDirectories:attributes:error: fileExistsAtPath:") > 0 then w = "NO"
    x = self~watched(sign || "[" || cls sel || "]", "", args, w)
    if x \== .nil then return x
  end
  j = self~keepJournal; if j then if wordpos(sel, "count length objectAtIndex: objectAtIndexedSubscript: objectForKey: objectForKeyedSubscript: UTF8String characterAtIndex: intValue integerValue retain release autorelease isEqual: isEqualToString:") > 0 then j = .false
  if j then do; self~touchedBy(r~v, args); was = self~inCall; self~inCall = .array~of(r~v, args); end
  v = self~sendWith(k || cls || "_" || sel~changeStr(":", "_"), .array~of(r~v, args))
  if j then do; self~touchedBy(r~v, args); self~inCall = was; end
  return v
/* what the library is at work on: an object that goes meanwhile may have a dealloc of its own, and the journal is to see how things stand then */
::attribute inCall unguarded
/* whatever a method of the library was given may have changed */
::method touchedBy unguarded
  use strict arg o, args
  self~markTouched(o); do a over args; self~markTouched(a~v); end

/* ---- small helpers ---- */
::method builtText unguarded                 /* one of the library's own, asked without running anything */
  use strict arg o
  if \o~isA(.OcObject) then return .false
  return o~cls~name == "NSString" | o~cls~name == "NSMutableString"
::method isText unguarded
  use strict arg o
  if \o~isA(.OcObject) then return .false
  return o~cls~name == "NSString" | o~cls~name == "NSMutableString"
::method boxed unguarded
  use strict arg o
  if \o~isA(.OcObject) then return .false
  return o~cls~name == "NSNumber"
::method kindOf unguarded
  use strict arg o, name
  if \o~isA(.OcObject) then return .false
  return o~cls~under(self~classNamed(name))
::method newString unguarded
  use strict arg s, cls = "NSString"
  o = self~create(cls); o~data = .mutableBuffer~new(s)
  return o
::method newArrayObject unguarded
  use strict arg a, cls
  o = self~create(cls); o~data = a
  do x over a; self~keep(x); end
  return o
::method newNumber unguarded
  expose yesNo
  use strict arg x
  if x~t == "bool" then do                                 /* @YES is one object, and @NO another */
    if \var("yesNo") then yesNo = .array~of(.nil, .nil); i = (x~v \= 0) + 1
    if yesNo[i] == .nil then do; o = self~create("NSNumber"); o~data = .OcV~new("bool", x~v); self~forGood(o); yesNo[i] = o; end; return yesNo[i]
  end
  o = self~create("NSNumber"); o~data = .OcV~new(x~t, x~v)
  self~fresh(o)
  return o
::method newException unguarded
  use strict arg name, reason
  o = self~create("NSException"); d = .directory~new
  d["name"] = self~newString(name); d["reason"] = self~newString(reason)
  o~data = d; self~fresh(o)
  return o
::method blockClass unguarded
  expose blocks
  if \var("blocks") then blocks = .OcClass~new("NSBlock", self~classNamed("NSObject"), .true)
  return blocks

::method some private unguarded            /* an object answered to the program */
  use strict arg o, t = "@"
  return .OcV~new(t, o)
::method yes private unguarded
  use strict arg b
  return .OcV~new("bool", b)
::method obj private unguarded            /* argument i as an object */
  use strict arg args, i
  return self~convert(args[i], "@")
::method int private unguarded
  use strict arg args, i, t = "ulong"
  return self~convert(args[i], t)
::method text unguarded                   /* the text of an NSString, .nil for nil */
  use strict arg o
  if o == .nil then return .nil
  self~living(o)
  if \self~isText(o) then self~throwNew("NSInvalidArgumentException", "-[" || self~shownName(o) "length]: unrecognized selector sent to instance")
  return o~data~string
::method needText private unguarded
  use strict arg args, i, what
  o = self~obj(args, i)
  if o == .nil then self~throwNew("NSInvalidArgumentException", "***" what || ": nil argument")
  return self~text(o)

::method shownName unguarded
  use strict arg o
  if o~isA(.OcClass) then return o~name
  return o~cls~name

/* isEqual: , the author's own where there is one */
::method same unguarded
  use strict arg a, b
  if a == b then return .true
  if self~isText(a) & self~isText(b) then return a~data~string == b~data~string
  if self~boxed(a) & self~boxed(b) then return self~ranked(a~data~v, b~data~v) = 0
  return self~truth(self~send(.OcV~new("@", a), "isEqual:", .array~of(.OcV~new("@", b))))

/* characters, as NSString counts them: UTF-16 units */
::method units private unguarded
  use strict arg s
  if s~verify(xrange("00"x, "7f"x)) = 0 then return s~length
  n = 0
  do i = 1 to s~length
    b = s~subchar(i)~c2d
    if b < 128 | b >= 192 then n = n + 1
    if b >= 240 then n = n + 1
  end
  return n
::method plainText private unguarded
  use strict arg s
  if s~verify(xrange("00"x, "7f"x)) > 0 then self~refuse("UNSUPPORTED", "taking apart a string with characters beyond ASCII")
  return s

/* description, for %@ */
::method plain unguarded
  use strict arg o
  if o == .nil then return "(null)"
  if o~isA(.OcClass) then return o~name
  if self~isText(o) then do; self~living(o); return o~data~string; end
  v = self~send(.OcV~new("@", o), "description", .array~new)
  if v~v == .nil then return "(null)"
  return self~text(v~v)

::method quoted private unguarded
  use strict arg s
  if s \== "" & s~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then return s
  return '"' || s~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0a"x, "\n") || '"'

/* a collection's text, nested by four */
::method shown private unguarded
  use strict arg o, depth
  pad = " "~copies(4 * depth); nl = "0a"x
  if self~isText(o) then return self~quoted(o~data~string)
  if self~boxed(o) then return self~quoted(self~plain(o))
  if self~kindOf(o, "NSArray") then do
    s = "(" || nl; n = 0
    do x over o~data; n = n + 1; if n > 1 then s = s || "," || nl; s = s || pad || "    " || self~shown(x, depth + 1); end
    if n > 0 then s = s || nl
    return s || pad || ")"
  end
  if self~kindOf(o, "NSDictionary") then do
    s = "{" || nl; list = .array~new
    do i = 1 to o~data~keys~items; list~append(self~plain(o~data~keys[i]) || "00"x || i); end
    do k over list~sort
      parse var k "00"x i
      s = s || pad || "    " || self~shown(o~data~keys[i], depth + 1) "=" self~shown(o~data~values[i], depth + 1) || ";" || nl
    end
    return s || pad || "}"
  end
  return self~quoted(self~plain(o))

/* ---- printf and NSLog ---- */
::method format unguarded
  use strict arg f, args, from
  out = .mutableBuffer~new; i = 1; n = f~length; a = from
  do while i <= n
    p = f~pos("%", i)
    if p = 0 then do; out~append(f~substr(i)); leave; end
    out~append(f~substr(i, p - i))
    if f~substr(p + 1, 1) == "%" then do; out~append("%"); i = p + 2; iterate; end
    at1 = 0; o1 = p + 1; e = f~verify("0123456789", "N", o1)        /* %2$@ asks for the second */
    if e > o1 then if f~subchar(e) == "$" then do; at1 = f~substr(o1, e - o1); o1 = e + 1; end
    q = f~verify("-+ 0#", "N", o1); if q = 0 then self~refuse("FORMAT", "a % at the end of the format")
    flags = f~substr(o1, q - o1); width = ""; prec = ""
    if f~subchar(q) == "*" then do; width = self~nextArg(args, a, f)~v; a = a + 1; q = q + 1; end
    else do; e = f~verify("0123456789", "N", q); if e = 0 then self~refuse("FORMAT", "a % at the end of the format"); width = f~substr(q, e - q); q = e; end
    if f~subchar(q) == "." then do
      q = q + 1
      if f~subchar(q) == "*" then do; prec = self~nextArg(args, a, f)~v; a = a + 1; q = q + 1; end
      else do; e = f~verify("0123456789", "N", q); prec = f~substr(q, e - q); if prec == "" then prec = 0; q = e; end
    end
    l = ""
    do while "hlqzjtL"~pos(f~subchar(q)) > 0 & q <= n; l = l || f~subchar(q); q = q + 1; end
    c = f~subchar(q); i = q + 1
    if at1 > 0 then do; x = self~nextArg(args, from + at1 - 1, f); a = max(a, from + at1); end
    else do; x = self~nextArg(args, a, f); a = a + 1; end
    spec = f~substr(p, q - p + 1)
    select
      when c == "@" then do
        if self~number(x~t) then do
          if x~v = 0 then s = "(null)"
          else self~refuse("FORMAT", "%@ is given" self~words(x~t) x~v || ": the program would crash. %d or %f prints a number")
        end
        else if x~t == "cstr" | x~v~isA(.OcPtr) then self~refuse("FORMAT", "%@ is given" self~words(x~t) || ": the program would crash. %s prints a C string")
        else do; if x~v~isA(.OcObject) then self~living(x~v); s = self~plain(x~v); end
      end
      when "diuxXocC"~pos(c) > 0 & c \== "" then do
        if \self~whole(x~t) then do
          if x~v == .nil & \self~number(x~t) then x = .OcV~new("long", 0)
          else self~refuse("FORMAT", spec "is given" self~words(x~t) || ": what it prints is garbage. %@ prints an object, %f a double")
        end
        t = "int"; if l~pos("l") > 0 | "qzjt"~pos(l~left(1)) > 0 & l \== "" then t = "long"
        if l == "h" then t = "short"
        if l == "hh" then t = "char"
        v = x~v
        if t == "int" & x~t~right(4) == "long" then self~note("FORMAT_WIDTH", spec "is given" self~words(x~t) || ", which has 64 bits: %ld or %lu, with a cast, prints all of it")
        if c \== "d" & c \== "i" then do; if c~upper \== "C" then t = "u" || t; end
        v = self~wrap(v, t)
        select case c
          when "x", "X" then do; s = v~d2x; if c == "x" then s = s~lower; if flags~pos("#") > 0 & v \= 0 then s = "0" || c || s; end
          when "o" then do; s = ""; do until v = 0; s = v // 8 || s; v = v % 8; end; if flags~pos("#") > 0 & s~left(1) \== "0" then s = "0" || s; end
          when "c" then s = self~wrap(v, "uchar")~d2c
          when "C" then do; if v >= 55296 & v < 57344 then self~refuse("UNSUPPORTED", "%C with half of a character beyond FFFF"); if v > 127 then s = self~utf8(v); else s = v~d2c; end
          otherwise s = v
        end
        if prec = 0 & s = "0" & c~upper \== "C" & prec \== "" then do; s = ""; if c == "o" & flags~pos("#") > 0 then s = "0"; flags = flags~changeStr("0", ""); end      /* C: no digits at all */
        else if prec \== "" & c~upper \== "C" then do; m = ""; if s~left(1) == "-" then do; m = "-"; s = s~substr(2); end; if s~left(2)~lower == "0x" then do; m = s~left(2); s = s~substr(3); end; s = m || s~right(max(s~length, prec), "0"); flags = flags~changeStr("0", ""); end
        if (c == "d" | c == "i") & v >= 0 then do; if flags~pos("+") > 0 then s = "+" || s; else if flags~pos(" ") > 0 then s = " " || s; end
      end
      when "fFeEgG"~pos(c) > 0 & c \== "" then do
        if x~t \== "double" & x~t \== "float" then self~refuse("FORMAT", spec "is given" self~words(x~t) || ": what it prints is garbage. %d prints a whole number")
        if prec == "" then prec = 6
        select case c~lower
          when "f" then s = .OcFloat~fixed(x~v, prec)
          when "e" then s = .OcFloat~scientific(x~v, prec)
          otherwise s = .OcFloat~general(x~v, prec, flags~pos("#") > 0)
        end
        if .OcFloat~named(x~v) \== "" then flags = flags~changeStr("0", "")
        else if flags~pos("#") > 0 & s~pos(".") = 0 then do; p = s~pos("e"); if p = 0 then s = s || "."; else s = s~left(p - 1) || "." || s~substr(p); end
        if c~datatype("U") then s = s~upper
        if s~left(1) \== "-" then do; if flags~pos("+") > 0 then s = "+" || s; else if flags~pos(" ") > 0 then s = " " || s; end
      end
      when c~lower == "a" & c \== "" then do
        if x~t \== "double" & x~t \== "float" then self~refuse("FORMAT", spec "is given" self~words(x~t) || ": what it prints is garbage. %d prints a whole number")
        s = .OcFloat~named(x~v); if s \== "" then flags = flags~changeStr("0", ""); else s = self~hexDouble(x~v, prec, flags~pos("#") > 0)
        if c == "A" then s = s~upper; if s~left(1) \== "-" then do; if flags~pos("+") > 0 then s = "+" || s; else if flags~pos(" ") > 0 then s = " " || s; end
      end
      when c == "s" then do
        if x~t == "^char" | x~t == "^uchar" then x = .OcV~new("cstr", x~v)
        if x~t \== "cstr" then do
          if x~v~isA(.OcObject) then self~refuse("FORMAT", "%s is given an object: the program would crash or print garbage. %@ prints an object")
          if x~v == .nil then s = "(null)"
          else self~refuse("FORMAT", "%s is given" self~words(x~t))
        end
        else if x~v == .nil then s = "(null)"
        else if prec \== "" then s = self~cText(x~v, prec)
        else s = self~cText(x~v)
        if prec \== "" then s = s~left(min(prec, s~length))
        flags = flags~changeStr("0", "")
      end
      when c == "p" then do
        if x~v == .nil then s = "0x0"
        else if x~v~isA(.OcObject) then s = self~address(x~v)
        else s = self~hex(self~addressOf(x~v))
        self~note("ADDRESS", "%p prints an address: it is made up here, and differs from run to run elsewhere")
      end
      otherwise self~refuse("FORMAT", spec "is not a format this interpreter has")
    end
    if width \== "" then if width > s~length then do
      if flags~pos("-") > 0 then s = s~left(width)
      else if flags~pos("0") > 0 then do; m = ""; if "+- "~pos(s~left(1)) > 0 then do; m = s~left(1); s = s~substr(2); end; if "aAxX"~pos(c) > 0 & s~left(2)~lower == "0x" then do; m = m || s~left(2); s = s~substr(3); end; s = m || s~right(width - m~length, "0"); end
      else s = s~right(width)
    end
    out~append(s)
  end
  if a <= args~items then self~note("FORMAT_EXTRA", "more arguments than the format uses")
  return out~string
::method nextArg private unguarded
  use strict arg args, a, f
  if a > args~items then self~refuse("FORMAT", "the format asks for more than it is given: what it would print, or whether it would crash, is anybody's guess")
  return args[a]
::method address private unguarded
  use strict arg o
  return "0x6000" || (o~id * 16)~d2x(8)~lower

::constant cNames "NSMakeRect dispatch_once NSLog printf abs labs fabs sqrt pow floor ceil round fmod MIN MAX ABS NSStringFromClass NSStringFromSelector NSSelectorFromString NSClassFromString NSMakeRange NSMaxRange NSStringFromRange CGPointMake CGSizeMake CGRectMake NSMakePoint NSMakeSize strlen strcmp puts putchar fflush NSAssert assert exit"
::method cFunction unguarded
  use strict arg w
  return wordpos(w, self~cNames) > 0

::method callC unguarded
  use strict arg w, nodes
  args = .array~new
  if w == "NSAssert" then nodes = nodes~section(1, 2)
  do x over nodes; if x~k == "id" & x~a == "stdout" then args~append(.OcV~new("@", .nil)); else args~append(self~eval(x)); end
  n = args~items
  select case w
    when "NSLog" then do
      if n = 0 then self~refuse("ARGUMENTS", "NSLog needs a format")
      if args[1]~t == "cstr" then self~refuse("TYPE", 'NSLog is given a C string: NSLog(@"..") needs the @')
      f = self~text(self~obj(args, 1)); if f == .nil then f = "(null)"
      self~logLine(self~format(f, args, 2)); return .OcV~new("void", .nil)
    end
    when "dispatch_once" then do
      c = args[1]~v~cells[args[1]~v~at]
      if c~v = 0 then do; c~v = 1; self~callBlock(args[2]~v, .array~new); end
      return .OcV~new("void", .nil)
    end
    when "printf" then do
      if n = 0 then self~refuse("ARGUMENTS", "printf needs a format")
      if args[1]~t \== "cstr" then self~refuse("TYPE", "printf is given" self~words(args[1]~t) || ': its format is a C string, "..", without the @')
      s = self~format(self~cText(args[1]~v), args, 2); self~write(s); return .OcV~new("int", s~length)
    end
    when "puts" then do; self~write(self~cText(self~convert(args[1], "cstr")) || "0a"x); return .OcV~new("int", 0); end
    when "putchar" then do; self~write(self~wrap(args[1]~v, "uchar")~d2c); return args[1]; end
    when "fflush" then return .OcV~new("int", 0)
    when "exit" then self~refuse("UNSUPPORTED", "exit")
    when "abs", "labs" then do
      t = "int"; if w == "labs" then t = "long"
      v = self~convert(args[1], t)
      if v < 0 then return self~arith("-", .OcV~new(t, 0), .OcV~new(t, v))
      return .OcV~new(t, v)
    end
    when "MIN", "MAX" then do
      op = "<"; if w == "MAX" then op = ">"
      if \self~number(args[1]~t) | \self~number(args[2]~t) then self~refuse("TYPE", w "on something that is not a number")
      t = self~common(args[1]~t, args[2]~t)
      x = args[2]; if self~arith(op, args[1], args[2])~v then x = args[1]
      return .OcV~new(t, self~convert(x, t))
    end
    when "ABS" then do; if self~arith("<", args[1], .OcV~new("int", 0))~v then return self~arith("-", .OcV~new("int", 0), args[1]); return args[1]; end
    when "fabs" then do; v = self~convert(args[1], "double"); return .OcV~new("double", abs(v)); end
    when "floor", "ceil", "round" then do
      v = self~convert(args[1], "double"); numeric digits 420; i = v % 1; r = v - i
      select case w
        when "floor" then if r < 0 then i = i - 1
        when "ceil" then if r > 0 then i = i + 1
        otherwise do; if r >= 0.5 then i = i + 1; if r <= -0.5 then i = i - 1; end
      end
      return .OcV~new("double", i)
    end
    when "sqrt" then do
      v = self~convert(args[1], "double")
      if v < 0 then self~refuse("FLOAT_RANGE", "the square root of a negative number is not a number (NaN), which this interpreter does not have")
      return .OcV~new("double", .OcFloat~round(self~root(v)))
    end
    when "pow" then do
      a = self~convert(args[1], "double"); b = self~convert(args[2], "double")
      if b \= b % 1 then self~refuse("UNSUPPORTED", "pow with a fraction as its power")
      if a = 0 & b < 0 then self~refuse("FLOAT_RANGE", "0 to a negative power")
      numeric digits 420
      return .OcV~new("double", .OcFloat~round(a ** (b % 1)))
    end
    when "fmod" then do
      a = self~convert(args[1], "double"); b = self~convert(args[2], "double")
      if b = 0 then self~refuse("UB_DIVISION", "fmod by 0")
      numeric digits 420; return .OcV~new("double", .OcFloat~round(a // b))
    end
    when "strlen" then do; if args[1]~v == .nil then self~refuse("NULL_POINTER", "strlen of NULL"); s = self~cText(self~convert(args[1], "cstr")); return .OcV~new("ulong", s~length); end
    when "strcmp" then do
      if args[1]~v == .nil | args[2]~v == .nil then self~refuse("NULL_POINTER", "strcmp of NULL")
      x = self~cText(self~convert(args[1], "cstr")); y = self~cText(self~convert(args[2], "cstr")); if x || y == "cB" | x || y == "Bc" then self~note("BOOL_TYPE", "objCType of a boxed BOOL is c, and @encode(BOOL) is B on this processor: they are never equal; [@YES objCType] can be compared with")
      return .OcV~new("int", x~compareTo(y))
    end
    when "NSStringFromClass" then return self~some(self~fresh(self~newString(self~shownName(self~obj(args, 1)))), "@NSString")
    when "NSStringFromSelector" then return self~some(self~fresh(self~newString(args[1]~v)), "@NSString")
    when "NSSelectorFromString" then return .OcV~new(":", self~text(self~obj(args, 1)))
    when "NSClassFromString" then return .OcV~new("#", self~classNamed(self~text(self~obj(args, 1))))
    when "NSMakeRange" then return self~range2(self~int(args, 1), self~int(args, 2))
    when "NSMaxRange" then return self~arith("+", .OcV~new("ulong", self~field(args[1]~v, "location")), .OcV~new("ulong", self~field(args[1]~v, "length")))
    when "NSStringFromRange" then return self~some(self~fresh(self~newString("{" || self~field(args[1]~v, "location") || "," self~field(args[1]~v, "length") || "}")), "@NSString")
    when "CGPointMake", "NSMakePoint" then return self~build2("{CGPoint}", "x y", args)
    when "CGSizeMake", "NSMakeSize" then return self~build2("{CGSize}", "width height", args)
    when "CGRectMake", "NSMakeRect" then do
      r = self~newStruct("{CGRect}", .true)
      self~store(r~cells["origin"], self~build2("{CGPoint}", "x y", args~section(1, 2)))
      self~store(r~cells["size"], self~build2("{CGSize}", "width height", args~section(3, 2)))
      return .OcV~new("{CGRect}", r)
    end
    when "NSAssert", "assert" then do
      if self~truth(args[1]) then return .OcV~new("void", .nil)
      m = "Assertion failed"; if n > 1 then m = self~text(self~obj(args, 2))
      self~throwNew("NSInternalInconsistencyException", m)
    end
    otherwise self~refuse("UNSUPPORTED", w)
  end

::method root private unguarded
  use strict arg v
  if v = 0 then return 0
  numeric digits 60
  x = v; parse value format(v, 1, 5, , 0) with "E" e; if e == "" then e = 0
  x = 10 ** (e % 2)
  do 200
    y = (x + v / x) / 2
    if abs(y - x) <= abs(y) * 1e-45 then leave
    x = y
  end
  return y
::method field private unguarded
  use strict arg s, f
  return s~cells[f]~v
::method build2 private unguarded
  use strict arg t, names, args
  s = self~newStruct(t, .true); i = 0
  do f over names~makeArray(" "); i = i + 1; self~store(s~cells[f], args[i]); end
  return .OcV~new(t, s)
::method range2 private unguarded
  use strict arg a, b
  s = self~newStruct("{NSRange}", .true)
  s~cells["location"]~v = a; s~cells["length"]~v = b
  return .OcV~new("{NSRange}", s)
::method walk unguarded
  use strict arg o
  select
    when self~kindOf(o, "NSArray") then return o~data~copy
    when self~kindOf(o, "NSSet") then return o~data~keys~copy
    when self~kindOf(o, "NSDictionary") then return o~data~keys~copy
    when self~kindOf(o, "NSEnumerator") then do; r = o~data; o~data = .array~new; do x over r; self~later(x); end; return r; end
    otherwise self~notRecognized("-", o, "countByEnumeratingWithState:objects:count:")
  end
::method sorting unguarded                                 /* the program means it so: what comes is put in order at once, or two objects are compared in a setter */
  expose calm
  use strict arg calm
::method anyOrder unguarded
  expose calm
  return calm == .true
::method unordered private unguarded
  use strict arg o, what
  if o~data~keys~items > 1 & \self~anyOrder then self~note("NO_ORDER", what "has no order: here its items come in the order they were put in, elsewhere they may not")

/* ---- NSObject ---- */
::method xc_nsobject_alloc unguarded
  use strict arg c, args
  if self~allocFails then return .OcV~new("@" || c~name, .nil)
  o = self~create(c)
  select
    when self~kindOf(o, "NSString") then o~data = .mutableBuffer~new
    when self~kindOf(o, "NSArray") | self~kindOf(o, "NSEnumerator") then o~data = .array~new
    when self~kindOf(o, "NSDictionary") | self~kindOf(o, "NSSet") then o~data = .OcTable~new(self)
    when self~kindOf(o, "NSException") | self~kindOf(o, "NSError") then o~data = .directory~new
    otherwise nop
  end
  if self~arc then self~later(o)
  return .OcV~new("@" || c~name, o)
::method xc_nsobject_new unguarded
  use strict arg c, args
  return self~send(self~send(.OcV~new("#", c), "alloc", .array~new), "init", .array~new)
::method xc_nsobject_class unguarded
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_self unguarded
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_superclass unguarded
  use strict arg c, args
  return .OcV~new("#", c~up)
::method xc_nsobject_initialize unguarded
  use strict arg c, args
  return .OcV~new("void", .nil)
::method xc_nsobject_load unguarded
  use strict arg c, args
  return .OcV~new("void", .nil)
::method xc_nsobject_description unguarded
  use strict arg c, args
  return self~some(self~fresh(self~newString(c~name)), "@NSString")
::method xc_nsobject_respondsToSelector_ unguarded
  use strict arg c, args
  return self~yes(self~responds(c, args[1]~v))
::method xc_nsobject_instancesRespondToSelector_ unguarded
  use strict arg c, args
  return self~yes(self~finds2(c, args[1]~v))
::method finds2 private unguarded
  use strict arg c, sel
  do while c \== .nil
    if c~imeth~hasIndex(sel) then return .true
    if c~builtin then if self~native(c~name, sel, .false) then return .true
    c = c~up
  end
  return .false
::method follows private unguarded
  use strict arg c, p
  do while c \== .nil; if c~protocols~hasIndex(p) then return .true; c = c~up; end
  return .false
::method xc_nsobject_conformsToProtocol_ unguarded
  use strict arg c, args
  return self~yes(self~follows(c, args[1]~v))
::method xc_nsobject_isSubclassOfClass_ unguarded
  use strict arg c, args
  return self~yes(c~under(args[1]~v))

::method xi_nsobject_init unguarded
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsobject_self unguarded
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsobject_class unguarded
  use strict arg o, args
  return .OcV~new("#", o~cls)
::method xi_nsobject_superclass unguarded
  use strict arg o, args
  return .OcV~new("#", o~cls~up)
::method xi_nsobject_isKindOfClass_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~yes(.false)
  return self~yes(o~cls~under(args[1]~v))
::method xi_nsobject_isMemberOfClass_ unguarded
  use strict arg o, args
  return self~yes(o~cls == args[1]~v)
::method xi_nsobject_respondsToSelector_ unguarded
  use strict arg o, args
  return self~yes(self~responds(o, args[1]~v))
::method xi_nsobject_conformsToProtocol_ unguarded
  use strict arg o, args
  return self~yes(self~follows(o~cls, args[1]~v))
::method xi_nsobject_isEqual_ unguarded
  use strict arg o, args
  return self~yes(o == args[1]~v)
::method xi_nsobject_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", 105553116266496 + o~id * 16)
::method xi_nsobject_description unguarded
  use strict arg o, args
  self~note("ADDRESS", "the description of" self~article(o~cls~name) "holds its address: it is made up here, and differs from run to run elsewhere")
  return self~some(self~fresh(self~newString("<" || o~cls~name || ":" self~address(o) || ">")), "@NSString")
::method xi_nsobject_debugDescription unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "description", .array~new)
::method performed private unguarded
  use strict arg o, s, args
  if s == .nil then self~throwNew("NSInvalidArgumentException", "-performSelector: with a null selector")
  return self~send(.OcV~new("@", o), s, args)
::method xi_nsobject_performSelector_ unguarded
  use strict arg o, args
  return self~performed(o, args[1]~v, .array~new)
::method xi_nsobject_performSelector_withObject_ unguarded
  use strict arg o, args
  a = .array~new; if args[1]~v \== .nil then if args[1]~v~countStr(":") > 0 then a = .array~of(args[2])
  return self~performed(o, args[1]~v, a)
::method xi_nsobject_performSelector_withObject_withObject_ unguarded
  use strict arg o, args
  return self~performed(o, args[1]~v, .array~of(args[2], args[3]))
::method xi_nsobject_retain unguarded
  use strict arg o, args
  self~keep(o)
  return .OcV~new("@", o)
::method xi_nsobject_release unguarded
  use strict arg o, args
  self~drop(o)
  return .OcV~new("void", .nil)
::method xi_nsobject_autorelease unguarded
  use strict arg o, args
  self~later(o)
  return .OcV~new("@", o)
::method xi_nsobject_retainCount unguarded
  use strict arg o, args
  n = o~rc; if n < 0 then n = 18446744073709551615
  self~note("RETAIN_COUNT", "retainCount is not to be relied on: Foundation keeps objects for reasons of its own")
  return .OcV~new("ulong", n)
::method xi_nsobject_copy unguarded
  use strict arg o, args
  given = o~data~isA(.OcBlock); if \given then if o~data~isA(.directory) then if o~data~hasIndex("work") then given = .true      /* a block of the library is one too */
  if given then do; self~keep(o); if self~arc then self~later(o); return .OcV~new("@", o); end
  return self~send(.OcV~new("@", o), "copyWithZone:", .array~of(.OcV~new("@", .nil)))
::method xi_nsobject_mutableCopy unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "mutableCopyWithZone:", .array~of(.OcV~new("@", .nil)))
::method xi_nsobject_dealloc unguarded
  use strict arg o, args
  if \o~dying then self~refuse("DEALLOC", "dealloc is sent by the last release, never by the author")
  self~finish(o)
  return .OcV~new("void", .nil)
::method xi_nsobject_doesNotRecognizeSelector_ unguarded
  use strict arg o, args
  self~throwNew("NSInvalidArgumentException", "-[" || self~shownName(o) args[1]~v || "]: unrecognized selector sent to instance" self~address(o))
::method xi_nsobject_valueForKey_ unguarded
  use strict arg o, args
  k = self~text(self~obj(args, 1))
  up = k~left(1)~upper || k~substr(2); getter = ""
  do g over .array~of("get" || up, k, "is" || up, "_" || k); if self~finds2(o~cls, g) then do; getter = g; leave; end; end
  if getter \== "" then v = self~send(.OcV~new("@", o), getter, .array~new)
  else if o~cls~builtin & o~cls~name \== "NSObject" then do; self~keyMaybe(o, k); return self~send(.OcV~new("@", o), "valueForUndefinedKey:", .array~of(self~ns(k))); end
  else do
    c = self~keyIvar(o, k)
    if c == .nil then return self~send(.OcV~new("@", o), "valueForUndefinedKey:", .array~of(self~ns(k)))
    v = self~load(c)
  end
  if self~number(v~t) then return .OcV~new("@NSNumber", self~newNumber(v))
  if v~t~left(1) == "{" then return self~boxStruct(v)
  return v
::method xi_nsobject_setValue_forKey_ unguarded
  use strict arg o, args
  k = self~text(self~obj(args, 2)); s = "set" || k~left(1)~upper || k~substr(2) || ":"
  c = .nil
  do n over .array~of("_" || k, k); if o~ivars~hasIndex(n) then do; c = o~ivars[n]; leave; end; end
  x = args[1]
  if x~v == .nil & c \== .nil then if self~number(c~t) then do
    if self~finds2(o~cls, "setNilValueForKey:") then return self~send(.OcV~new("@", o), "setNilValueForKey:", .array~of(args[2]))
    self~throwNew("NSInvalidArgumentException", "[<" || o~cls~name self~address(o) || "> setNilValueForKey]: could not set nil as the value for the key" k || ".")
  end
  if c \== .nil then if self~number(c~t) & self~boxed(x~v) then x = x~v~data
  if c \== .nil then if self~number(c~t) & self~isText(x~v) then do                /* key-value coding asks the text for the number */
    k2 = wordpos(c~t, "int long double float bool"); if k2 = 0 then self~refuse("NOT_HERE", "setValue:forKey: with a text for" self~words(c~t))
    x = self~send(x, word("intValue longLongValue doubleValue floatValue boolValue", k2), .array~new)
  end
  if c \== .nil then if c~t~left(1) == "{" & x~v~isA(.OcObject) then x = self~unboxStruct(x~v, c~t)
  if self~finds2(o~cls, s) then self~send(.OcV~new("@", o), s, .array~of(x))
  else if c \== .nil then do; tell = self~tells(o~cls, k); if tell then self~willChange(o, k); self~store(c, x); if tell then self~didChange(o, k); end
  else self~send(.OcV~new("@", o), "setValue:forUndefinedKey:", .array~of(args[1], self~ns(k)))
  return .OcV~new("void", .nil)

/* ---- NSString ---- */
::method str private unguarded            /* a new string for the program */
  use strict arg s, cls = "NSString"
  return .OcV~new("@" || cls, self~fresh(self~newString(s, cls)))
::method made private unguarded           /* of the class the message was sent to */
  use strict arg c, s
  return self~str(s, c~name)
::method xc_nsstring_string unguarded
  use strict arg c, args
  return self~made(c, "")
::method xc_nsstring_stringWithFormat_ unguarded
  use strict arg c, args
  return self~made(c, self~format(self~needText(args, 1, "stringWithFormat:"), args, 2))
::method xc_nsstring_stringWithString_ unguarded
  use strict arg c, args
  return self~made(c, self~needText(args, 1, "stringWithString:"))
::method isUTF8 unguarded                       /* no strays, nothing longer than it need be, no halves of pairs */
  use strict arg s
  if s~verify(xrange("00"x, "7f"x)) = 0 then return .true
  i = 1; n = s~length
  do while i <= n
    a = s~subchar(i)~c2d; if a < 128 then do; i = i + 1; iterate; end
    select; when a < 194 then return .false; when a < 224 then k = 1; when a < 240 then k = 2; when a < 245 then k = 3; otherwise return .false; end
    if i + k > n then return .false
    do j = 1 to k; if s~subchar(i + j)~c2d % 64 \= 2 then return .false; end
    d = s~subchar(i + 1)~c2d; if (a = 224 & d < 160) | (a = 237 & d > 159) | (a = 240 & d < 144) | (a = 244 & d > 143) then return .false
    i = i + k + 1
  end
  return .true
::method xc_nsstring_stringWithUTF8String_ unguarded
  use strict arg c, args
  p = self~convert(args[1], "cstr"); if p == .nil then self~throwNew("NSInvalidArgumentException", "*** +[NSString stringWithUTF8String:]: NULL cString")
  t = self~cText(p); if \self~isUTF8(t) then return .OcV~new("@NSString", .nil)
  return self~made(c, t)
::method xi_nsstring_init unguarded
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsstring_initWithFormat_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(self~format(self~needText(args, 1, "initWithFormat:"), args, 2))
  return .OcV~new("@NSString", o)
::method xi_nsstring_initWithString_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(self~needText(args, 1, "initWithString:"))
  return .OcV~new("@NSString", o)
::method xi_nsstring_initWithUTF8String_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(self~cText(self~convert(args[1], "cstr")))
  return .OcV~new("@NSString", o)
::method xi_nsstring_length unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~units(o~data~string))
::method xi_nsstring_description unguarded
  use strict arg o, args
  return .OcV~new("@NSString", o)
::method xi_nsstring_hash unguarded
  use strict arg o, args
  h = 5381; do i = 1 to o~data~length; h = (h * 33 + o~data~subchar(i)~c2d) // 4294967296; end
  return .OcV~new("ulong", h)
::method xi_nsstring_UTF8String unguarded
  use strict arg o, args
  return .OcV~new("cstr", o~data~string)
::method xi_nsstring_characterAtIndex_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); i = self~int(args, 1)
  if i >= s~length then self~beyond("-[NSString characterAtIndex:]", i, s~length)
  return .OcV~new("ushort", s~subchar(i + 1)~c2d)
::method beyond private unguarded
  use strict arg who, i, n
  if n = 0 then b = "for empty array"
  else b = "[0 .." (n - 1) || "]"
  self~throwNew("NSRangeException", "***" who || ": index" i "beyond bounds" b)
::method xi_nsstring_isEqualToString_ unguarded
  use strict arg o, args
  b = self~obj(args, 1)
  if \self~isText(b) then return self~yes(.false)
  self~living(b)
  return self~yes(o~data~string == b~data~string)
::method xi_nsstring_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nsstring_isEqualToString_(o, args)
::method xi_nsstring_uppercaseString unguarded
  use strict arg o, args
  return self~str(o~data~string~upper)
::method xi_nsstring_lowercaseString unguarded
  use strict arg o, args
  return self~str(o~data~string~lower)
::method xi_nsstring_capitalizedString unguarded
  use strict arg o, args
  s = o~data~string~lower; r = ""; start = .true
  do i = 1 to s~length
    c = s~subchar(i); if start then c = c~upper
    start = c~datatype("W") = 0 & \c~datatype("M") & c \== "'"
    r = r || c
  end
  return self~str(r)
::method xi_nsstring_stringByAppendingString_ unguarded
  use strict arg o, args
  return self~str(o~data~string || self~needText(args, 1, "-[NSString stringByAppendingString:]"))
::method xi_nsstring_stringByAppendingFormat_ unguarded
  use strict arg o, args
  return self~str(o~data~string || self~format(self~needText(args, 1, "stringByAppendingFormat:"), args, 2))
::method cut private unguarded
  use strict arg o, from, n, who
  s = self~plainText(o~data~string)
  if from + n > s~length then self~throwNew("NSRangeException", "***" who || ": Index" (from + n) "out of bounds; string length" s~length)
  return self~str(s~substr(from + 1, n))
::method xi_nsstring_substringFromIndex_ unguarded
  use strict arg o, args
  i = self~int(args, 1); n = o~data~length
  if i > n then self~throwNew("NSRangeException", "*** -[NSString substringFromIndex:]: Index" i "out of bounds; string length" n)
  return self~cut(o, i, n - i, "")
::method xi_nsstring_substringToIndex_ unguarded
  use strict arg o, args
  return self~cut(o, 0, self~int(args, 1), "-[NSString substringToIndex:]")
::method xi_nsstring_substringWithRange_ unguarded
  use strict arg o, args
  r = args[1]~v
  return self~cut(o, self~field(r, "location"), self~field(r, "length"), "-[NSString substringWithRange:]")
::method xi_nsstring_rangeOfString_ unguarded
  use strict arg o, args
  f = self~needText(args, 1, "-[NSString rangeOfString:]"); p = 0
  if f \== "" then p = self~plainText(o~data~string)~pos(f)
  if p = 0 then return self~range2(9223372036854775807, 0)
  return self~range2(p - 1, f~length)
::method xi_nsstring_hasPrefix_ unguarded
  use strict arg o, args
  f = self~needText(args, 1, "-[NSString hasPrefix:]")
  return self~yes(o~data~string~startsWith(f) & f \== "")
::method xi_nsstring_hasSuffix_ unguarded
  use strict arg o, args
  f = self~needText(args, 1, "-[NSString hasSuffix:]")
  return self~yes(o~data~string~endsWith(f) & f \== "")
::method xi_nsstring_containsString_ unguarded
  use strict arg o, args
  f = self~needText(args, 1, "-[NSString containsString:]")
  return self~yes(o~data~string~pos(f) > 0)
::method xi_nsstring_componentsSeparatedByString_ unguarded
  use strict arg o, args
  f = self~needText(args, 1, "componentsSeparatedByString:"); s = o~data~string; a = .array~new
  do while f \== "" & s~pos(f) > 0; p = s~pos(f); a~append(s~left(p - 1)); s = s~substr(p + f~length); end
  a~append(s); b = .array~new
  do x over a; n = self~newString(x); b~append(n); end
  r = self~newArrayObject(b, "NSArray"); do n over b; self~drop(n); end
  return .OcV~new("@NSArray", self~fresh(r))
::method xi_nsstring_stringByReplacingOccurrencesOfString_withString_ unguarded
  use strict arg o, args
  f = self~needText(args, 1, "stringByReplacing.."); t = self~needText(args, 2, "stringByReplacing..")
  if f == "" then return self~str(o~data~string)
  return self~str(o~data~string~changeStr(f, t))
::method xi_nsstring_stringByTrimmingCharactersInSet_ unguarded
  use strict arg o, args
  c = self~obj(args, 1)
  if c == .nil then self~throwNew("NSInvalidArgumentException", "*** stringByTrimmingCharactersInSet: nil argument")
  s = o~data~string; set = c~data; p = s~verify(set)
  if p = 0 then return self~str("")
  return self~str(s~reverse~substr(s~reverse~verify(set))~reverse~substr(p))
::method leading private unguarded         /* the number a string begins with */
  use strict arg s, real
  s = s~strip("L", " " || "090a0d"x); g = ""
  if "+-"~pos(s~left(1)) > 0 & s \== "" then do; g = s~left(1); s = s~substr(2); end
  p = s~verify("0123456789"); if p = 0 then p = s~length + 1
  d = s~left(p - 1); s = s~substr(p)
  if real then do
    if s~left(1) == "." then do
      q = s~verify("0123456789", "N", 2); if q = 0 then q = s~length + 1
      if q > 2 then d = d || s~left(q - 1); s = s~substr(q)
    end
    if d \== "" & s~left(1)~upper == "E" then do
      q = 2; if "+-"~pos(s~substr(2, 1)) > 0 then q = 3
      e = s~verify("0123456789", "N", q); if e = 0 then e = s~length + 1
      if e > q then d = d || s~left(e - 1)
    end
  end
  if d == "" | d == "." then return 0
  if real & d = 0 & g == "-" then return "-0"
  return (g || d) + 0
::method clamp private unguarded
  use strict arg v, t
  r = .OcInt~range(t)
  return max(r[1], min(r[2], v))
::method xi_nsstring_intValue unguarded
  use strict arg o, args
  return .OcV~new("int", self~clamp(self~leading(o~data~string, .false), "int"))
::method xi_nsstring_integerValue unguarded
  use strict arg o, args
  return .OcV~new("long", self~clamp(self~leading(o~data~string, .false), "long"))
::method xi_nsstring_doubleValue unguarded
  use strict arg o, args
  v = self~leading(o~data~string, .true);
  return .OcV~new("double", .OcFloat~round(v))
::method xi_nsstring_floatValue unguarded
  use strict arg o, args
  return .OcV~new("float", .OcFloat~round(self~leading(o~data~string, .true), 24))
::method xi_nsstring_boolValue unguarded
  use strict arg o, args
  s = o~data~string~strip("L")~strip("L", "+")~strip("L", "-")~strip("L", "0")
  return self~yes("YyTt123456789"~pos(s~left(1)) > 0 & s \== "")
::method apart private unguarded               /* the letters of Latin-1 as letter and accent, as compare: takes them */
  use strict arg s
  if s~pos("c3"x) = 0 then return s
  l = "A:80 A'81 A^82 A~83 A""84 A*85 C,87 E:88 E'89 E^8a E""8b I:8c I'8d I^8e I""8f N~91 O:92 O'93 O^94 O~95 O""96 U:99 U'9a U^9b U""9c Y'9d a:a0 a'a1 a^a2 a~a3 a""a4 a*a5 c,a7 e:a8 e'a9 e^aa e""ab i:ac i'ad i^ae i""af n~b1 o:b2 o'b3 o^b4 o~b5 o""b6 u:b9 u'ba u^bb u""bc y'bd y""bf"
  do w over l~makeArray(" "); s = s~changeStr("c3"x || w~substr(3)~x2c, w~left(1) || word("cc80 cc81 cc82 cc83 cc88 cc8a cca7", ":'^~""*,"~pos(w~subchar(2)))~x2c); end
  return s
::method order private unguarded
  use strict arg a, b
  if a == b then return .OcV~new("long", 0)
  if \a~dataType("A") then a = self~apart(a); if \b~dataType("A") then b = self~apart(b)
  if a == b then return .OcV~new("long", 0)
  if a << b then return .OcV~new("long", -1)
  return .OcV~new("long", 1)
::method xi_nsstring_compare_ unguarded
  use strict arg o, args
  return self~order(o~data~string, self~needText(args, 1, "compare:"))
::method xi_nsstring_caseInsensitiveCompare_ unguarded
  use strict arg o, args
  return self~order(o~data~string~lower, self~needText(args, 1, "caseInsensitiveCompare:")~lower)
::method owned private unguarded          /* copy and mutableCopy: the caller owns it */
  use strict arg o, t
  if self~arc then self~later(o)
  return .OcV~new(t, o)
::method xi_nsstring_copy unguarded
  use strict arg o, args
  if o~cls~name == "NSString" then do; self~keep(o); return self~owned(o, "@NSString"); end
  return self~owned(self~newString(o~data~string), "@NSString")
::method xi_nsstring_mutableCopy unguarded
  use strict arg o, args
  return self~owned(self~newString(o~data~string, "NSMutableString"), "@NSMutableString")
::method xc_nsmutablestring_stringWithCapacity_ unguarded
  use strict arg c, args
  return self~str("", "NSMutableString")
::method xi_nsmutablestring_initWithCapacity_ unguarded
  use strict arg o, args
  return .OcV~new("@NSMutableString", o)
::method xi_nsmutablestring_appendString_ unguarded
  use strict arg o, args
  o~data~append(self~needText(args, 1, "-[NSMutableString appendString:]")); return .OcV~new("void", .nil)
::method xi_nsmutablestring_appendFormat_ unguarded
  use strict arg o, args
  o~data~append(self~format(self~needText(args, 1, "appendFormat:"), args, 2)); return .OcV~new("void", .nil)
::method xi_nsmutablestring_setString_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(self~needText(args, 1, "setString:")); return .OcV~new("void", .nil)
::method xi_nsmutablestring_insertString_atIndex_ unguarded
  use strict arg o, args
  i = self~int(args, 2); if i > o~data~length then self~beyond("-[NSMutableString insertString:atIndex:]", i, o~data~length)
  s = o~data~string; o~data = .mutableBuffer~new(s~left(i) || self~needText(args, 1, "insertString:") || s~substr(i + 1)); return .OcV~new("void", .nil)
::method xi_nsmutablestring_deleteCharactersInRange_ unguarded
  use strict arg o, args
  a = self~field(args[1]~v, "location"); n = self~field(args[1]~v, "length"); s = o~data~string
  if a + n > s~length then self~throwNew("NSRangeException", "*** -[NSMutableString deleteCharactersInRange:]: Range or index out of bounds")
  o~data = .mutableBuffer~new(s~left(a) || s~substr(a + n + 1)); return .OcV~new("void", .nil)
::method xc_nscharacterset_whitespaceCharacterSet unguarded
  use strict arg c, args
  o = self~create("NSCharacterSet"); o~data = " " || "09"x; return .OcV~new("@NSCharacterSet", self~fresh(o))
::method xc_nscharacterset_whitespaceAndNewlineCharacterSet unguarded
  use strict arg c, args
  o = self~create("NSCharacterSet"); o~data = " " || "090a0b0c0d"x; return .OcV~new("@NSCharacterSet", self~fresh(o))
::method xc_nscharacterset_newlineCharacterSet unguarded
  use strict arg c, args
  o = self~create("NSCharacterSet"); o~data = "0a0b0c0d"x; return .OcV~new("@NSCharacterSet", self~fresh(o))
::method xc_nscharacterset_characterSetWithCharactersInString_ unguarded
  use strict arg c, args
  o = self~create("NSCharacterSet"); o~data = self~needText(args, 1, "characterSet.."); return .OcV~new("@NSCharacterSet", self~fresh(o))

/* ---- NSNumber ---- */
::method boxAs private unguarded
  use strict arg args, t
  return .OcV~new("@NSNumber", self~newNumber(.OcV~new(t, self~convert(args[1], t))))
::method xc_nsnumber_numberWithInt_ unguarded
  use strict arg c, args
  return self~boxAs(args, "int")
::method xc_nsnumber_numberWithInteger_ unguarded
  use strict arg c, args
  return self~boxAs(args, "long")
::method xc_nsnumber_numberWithLong_ unguarded
  use strict arg c, args
  return self~boxAs(args, "long")
::method xc_nsnumber_numberWithUnsignedInteger_ unguarded
  use strict arg c, args
  return self~boxAs(args, "ulong")
::method xc_nsnumber_numberWithUnsignedInt_ unguarded
  use strict arg c, args
  return self~boxAs(args, "uint")
::method xc_nsnumber_numberWithDouble_ unguarded
  use strict arg c, args
  return self~boxAs(args, "double")
::method xc_nsnumber_numberWithFloat_ unguarded
  use strict arg c, args
  return self~boxAs(args, "float")
::method xc_nsnumber_numberWithBool_ unguarded
  use strict arg c, args
  return self~boxAs(args, "bool")
::method xc_nsnumber_numberWithChar_ unguarded
  use strict arg c, args
  return self~boxAs(args, "char")
::method xi_nsnumber_initWithInt_ unguarded
  use strict arg o, args
  o~data = .OcV~new("int", self~convert(args[1], "int")); return .OcV~new("@NSNumber", o)
::method xi_nsnumber_initWithDouble_ unguarded
  use strict arg o, args
  o~data = .OcV~new("double", self~convert(args[1], "double")); return .OcV~new("@NSNumber", o)
::method as private unguarded
  use strict arg o, t
  if t \== "double" & t \== "float" & self~whole(t) & \self~whole(o~data~t) then return .OcV~new(t, self~wrap(o~data~v % 1, t))
  return .OcV~new(t, self~convert(o~data, t))
::method xi_nsnumber_intValue unguarded
  use strict arg o, args
  return self~as(o, "int")
::method xi_nsnumber_charValue unguarded
  use strict arg o, args
  return self~as(o, "char")
::method xi_nsnumber_integerValue unguarded
  use strict arg o, args
  return self~as(o, "long")
::method xi_nsnumber_longValue unguarded
  use strict arg o, args
  return self~as(o, "long")
::method xi_nsnumber_unsignedIntegerValue unguarded
  use strict arg o, args
  return self~as(o, "ulong")
::method xi_nsnumber_unsignedIntValue unguarded
  use strict arg o, args
  return self~as(o, "uint")
::method xi_nsnumber_doubleValue unguarded
  use strict arg o, args
  return self~as(o, "double")
::method xi_nsnumber_floatValue unguarded
  use strict arg o, args
  return self~as(o, "float")
::method xi_nsnumber_boolValue unguarded
  use strict arg o, args
  return .OcV~new("bool", o~data~v \= 0)
::method ranked private unguarded                  /* NaN beside a number as Core Foundation ranks it */
  use strict arg x, y
  numeric digits 1100
  if x == "NAN" & y == "NAN" then return 0
  if x == "NAN" then do; if y~left(1) == "-" then return 1; return -1; end
  if y == "NAN" then do; if x~left(1) == "-" then return -1; return 1; end
  if x~right(3) == "INF" then x = x~changeStr("INF", "1E+400"); if y~right(3) == "INF" then y = y~changeStr("INF", "1E+400")
  return (x - y)~sign
::method xi_nsnumber_isEqualToNumber_ unguarded
  use strict arg o, args
  b = self~obj(args, 1); if \self~boxed(b) then return self~yes(.false)
  return self~yes(self~ranked(o~data~v, b~data~v) = 0)
::method xi_nsnumber_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nsnumber_isEqualToNumber_(o, args)
::method xi_nsnumber_hash unguarded
  use strict arg o, args
  numeric digits 400; v = o~data~v; k = wordpos(v, "INF -INF NAN"); if k > 0 then return .OcV~new("ulong", 76 + k); v = abs(v); if v \= v % 1 then return .OcV~new("ulong", v~string~changeStr(".", "")~left(18) // 9007199254740881)
  return .OcV~new("ulong", self~wrap(v % 1 // 18446744073709551616, "ulong"))
::method xi_nsnumber_compare_ unguarded
  use strict arg o, args
  b = self~obj(args, 1); if \self~boxed(b) then self~throwNew("NSInvalidArgumentException", "*** -[NSNumber compare:]: nil argument")
  return .OcV~new("long", self~ranked(o~data~v, b~data~v))
::method xi_nsnumber_stringValue unguarded
  use strict arg o, args
  if self~whole(o~data~t) then return self~str(o~data~v)
  p = 16; if o~data~t == "float" then p = 7              /* %0.16g and %0.7g, as Apple documents it */
  return self~str(.OcFloat~general(o~data~v, p))
::method xi_nsnumber_description unguarded
  use strict arg o, args
  return self~xi_nsnumber_stringValue(o, args)
::method xi_nsnumber_copy unguarded
  use strict arg o, args
  self~keep(o); return self~owned(o, "@NSNumber")

/* ---- NSArray ---- */
::method listed private unguarded         /* a, b, nil */
  use strict arg args
  a = .array~new; ended = .false
  do x over args; v = self~convert(x, "@"); if v == .nil then do; ended = .true; leave; end; a~append(v); end
  if \ended then self~refuse("NO_NIL", "the list has no nil at its end: the program would read on into whatever comes next")
  if a~items < args~items - 1 then self~note("NIL_IN_LIST", "a nil in the middle ends the list there: what follows is lost")
  return a
::method arr private unguarded
  use strict arg a, cls = "NSArray"
  return .OcV~new("@" || cls, self~fresh(self~newArrayObject(a, cls)))
::method xc_nsarray_array unguarded
  use strict arg c, args
  return self~arr(.array~new, c~name)
::method xc_nsarray_arrayWithObjects_ unguarded
  use strict arg c, args
  return self~arr(self~listed(args), c~name)
::method xc_nsarray_arrayWithObject_ unguarded
  use strict arg c, args
  return self~arr(.array~of(self~notNil(args, 1, "arrayWithObject:")), c~name)
::method xc_nsarray_arrayWithArray_ unguarded
  use strict arg c, args
  return self~arr(self~itemsOf(args[1]), c~name)
::method xc_nsmutablearray_arrayWithCapacity_ unguarded
  use strict arg c, args
  return self~arr(.array~new, c~name)
::method itemsOf private unguarded
  use strict arg x
  if x~v == .nil then return .array~new
  if \self~kindOf(x~v, "NSArray") then self~throwNew("NSInvalidArgumentException", "*** array argument is not an NSArray")
  return x~v~data~copy
::method notNil private unguarded
  use strict arg args, i, who
  o = self~obj(args, i)
  if o == .nil then self~throwNew("NSInvalidArgumentException", "***" who || ": object cannot be nil")
  self~living(o)
  return o
::method fill private unguarded
  use strict arg o, a
  do x over a; self~keep(x); o~data~append(x); end
  return .OcV~new("@" || o~cls~name, o)
::method xi_nsarray_init unguarded
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsarray_initWithObjects_ unguarded
  use strict arg o, args
  return self~fill(o, self~listed(args))
::method xi_nsarray_initWithArray_ unguarded
  use strict arg o, args
  return self~fill(o, self~itemsOf(args[1]))
::method xi_nsmutablearray_initWithCapacity_ unguarded
  use strict arg o, args
  return .OcV~new("@NSMutableArray", o)
::method xi_nsarray_count unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~items)
::method xi_nsarray_objectAtIndex_ unguarded
  use strict arg o, args
  i = self~int(args, 1); n = o~data~items
  if i >= n then self~beyond("-[__NSArray objectAtIndex:]", i, n)
  return self~lent(o~data[i + 1])
::method lent private unguarded           /* an item answered: kept until the statement ends */
  use strict arg x
  if x~isA(.OcObject) then if self~arc & x~rc >= 0 & \x~dying then do; self~keep(x); self~later(x); end
  return .OcV~new("@", x)
::method xi_nsarray_objectAtIndexedSubscript_ unguarded
  use strict arg o, args
  return self~xi_nsarray_objectAtIndex_(o, args)
::method xi_nsarray_firstObject unguarded
  use strict arg o, args
  if o~data~items = 0 then return .OcV~new("@", .nil)
  return self~lent(o~data[1])
::method xi_nsarray_lastObject unguarded
  use strict arg o, args
  if o~data~items = 0 then return .OcV~new("@", .nil)
  return self~lent(o~data~lastItem)
::method where private unguarded
  use strict arg o, x
  if x == .nil then return 0
  do i = 1 to o~data~items; if self~same(x, o~data[i]) then return i; end
  return 0
::method xi_nsarray_containsObject_ unguarded
  use strict arg o, args
  return self~yes(self~where(o, self~obj(args, 1)) > 0)
::method xi_nsarray_indexOfObject_ unguarded
  use strict arg o, args
  i = self~where(o, self~obj(args, 1)); if i = 0 then return .OcV~new("ulong", 9223372036854775807)
  return .OcV~new("ulong", i - 1)
::method xi_nsarray_arrayByAddingObject_ unguarded
  use strict arg o, args
  a = o~data~copy; a~append(self~notNil(args, 1, "arrayByAddingObject:")); return self~arr(a)
::method xi_nsarray_componentsJoinedByString_ unguarded
  use strict arg o, args
  f = self~needText(args, 1, "componentsJoinedByString:"); s = ""; n = 0
  do x over o~data; n = n + 1; if n > 1 then s = s || f; s = s || self~plain(x); end
  return self~str(s)
::method ordered private unguarded        /* a stable merge sort: how is a selector or a block */
  use strict arg a, how
  if a~items < 2 then return a
  m = a~items % 2; l = self~ordered(a~section(1, m), how); r = self~ordered(a~section(m + 1), how)
  out = .array~new; i = 1; j = 1
  do while i <= l~items & j <= r~items
    x = .OcV~new("@", l[i]); y = .OcV~new("@", r[j])
    if how~isA(.OcObject) then c = self~callBlock(how, .array~of(x, y))
    else if how~isA(.array) then c = self~callFn(how[1], .array~of(x, y, how[2]))
    else c = self~send(x, how, .array~of(y))
    if c~v > 0 then do; out~append(r[j]); j = j + 1; end
    else do; out~append(l[i]); i = i + 1; end
  end
  do i = i to l~items; out~append(l[i]); end
  do j = j to r~items; out~append(r[j]); end
  return out
::method xi_nsarray_sortedArrayUsingSelector_ unguarded
  use strict arg o, args
  return self~arr(self~ordered(o~data, args[1]~v))
::method xi_nsarray_sortedArrayUsingComparator_ unguarded
  use strict arg o, args
  return self~arr(self~ordered(o~data, args[1]~v))
::method xi_nsmutablearray_sortUsingSelector_ unguarded
  use strict arg o, args
  o~data = self~ordered(o~data, args[1]~v); return .OcV~new("void", .nil)
::method xi_nsmutablearray_sortUsingComparator_ unguarded
  use strict arg o, args
  o~data = self~ordered(o~data, args[1]~v); return .OcV~new("void", .nil)
::method flag private unguarded
  c = .OcCell~new("bool", "stop"); c~v = 0; c~set = .true
  return c
::method xi_nsarray_enumerateObjectsUsingBlock_ unguarded
  use strict arg o, args
  stop = self~flag; i = 0; before = o~mut
  do x over o~data~copy
    b = args[1]~v
    self~callBlock(b, .array~of(.OcV~new("@", x), .OcV~new("ulong", i), .OcV~new("^bool", .OcPtr~new(.array~of(stop), 1))))
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || o~cls~name || "> was mutated while being enumerated.")
    if stop~v \= 0 then leave
    i = i + 1
  end
  return .OcV~new("void", .nil)
::method xi_nsarray_subarrayWithRange_ unguarded
  use strict arg o, args
  a = self~field(args[1]~v, "location"); n = self~field(args[1]~v, "length")
  if a + n > o~data~items then self~throwNew("NSRangeException", "*** -[NSArray subarrayWithRange:]: range {" || a || "," n || "} extends beyond bounds")
  return self~arr(o~data~section(a + 1, n))
::method xi_nsarray_objectEnumerator unguarded
  use strict arg o, args
  e = self~newArrayObject(o~data~copy, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method xi_nsarray_reverseObjectEnumerator unguarded
  use strict arg o, args
  a = .array~new; do i = o~data~items to 1 by -1; a~append(o~data[i]); end
  e = self~newArrayObject(a, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method xi_nsenumerator_nextObject unguarded
  use strict arg o, args
  if o~data~items = 0 then return .OcV~new("@", .nil)
  x = o~data[1]; o~data~delete(1); self~living(x); self~later(x); return .OcV~new("@", x)
::method xi_nsenumerator_allObjects unguarded
  use strict arg o, args
  a = o~data; o~data = .array~new; do x over a; self~later(x); end; return self~arr(a)
::method xi_nsarray_isEqualToArray_ unguarded
  use strict arg o, args
  b = self~obj(args, 1); if \self~kindOf(b, "NSArray") then return self~yes(.false)
  if b~data~items \= o~data~items then return self~yes(.false)
  do i = 1 to b~data~items; if \self~same(o~data[i], b~data[i]) then return self~yes(.false); end
  return self~yes(.true)
::method xi_nsarray_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nsarray_isEqualToArray_(o, args)
::method xi_nsarray_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~items)
::method xi_nsarray_makeObjectsPerformSelector_ unguarded
  use strict arg o, args
  do x over o~data~copy; self~send(.OcV~new("@", x), args[1]~v, .array~new); end
  return .OcV~new("void", .nil)
::method xi_nsarray_copy unguarded
  use strict arg o, args
  if o~cls~name == "NSArray" then do; self~keep(o); return self~owned(o, "@NSArray"); end
  return self~owned(self~newArrayObject(o~data~copy, "NSArray"), "@NSArray")
::method xi_nsarray_mutableCopy unguarded
  use strict arg o, args
  return self~owned(self~newArrayObject(o~data~copy, "NSMutableArray"), "@NSMutableArray")
::method xi_nsarray_description unguarded
  use strict arg o, args
  return self~str(self~shown(o, 0))
::method changed private unguarded
  use strict arg o
  o~mut = o~mut + 1; self~touchObject(o, .true)
  return .OcV~new("void", .nil)
::method xi_nsmutablearray_addObject_ unguarded
  use strict arg o, args
  x = self~notNil(args, 1, "-[__NSArrayM addObject:]"); self~keep(x); o~data~append(x); return self~changed(o)
::method xi_nsmutablearray_insertObject_atIndex_ unguarded
  use strict arg o, args
  x = self~notNil(args, 1, "-[__NSArrayM insertObject:atIndex:]"); i = self~int(args, 2); n = o~data~items
  if i > n then self~beyond("-[__NSArrayM insertObject:atIndex:]", i, n)
  self~keep(x); if i = n then o~data~append(x)
  else do; if i = 0 then o~data~insert(x, .nil); else o~data~insert(x, i); end
  return self~changed(o)
::method xi_nsmutablearray_removeObjectAtIndex_ unguarded
  use strict arg o, args
  i = self~int(args, 1); n = o~data~items
  if i >= n then self~beyond("-[__NSArrayM removeObjectAtIndex:]", i, n)
  x = o~data[i + 1]; o~data~delete(i + 1); self~markTouched(o); self~drop(x); return self~changed(o)
::method xi_nsmutablearray_removeLastObject unguarded
  use strict arg o, args
  if o~data~items = 0 then self~throwNew("NSRangeException", "*** -[__NSArrayM removeLastObject]: index 18446744073709551615 beyond bounds for empty array")
  x = o~data~lastItem; o~data~delete(o~data~items); self~markTouched(o); self~drop(x); return self~changed(o)
::method xi_nsmutablearray_removeObject_ unguarded
  use strict arg o, args
  t = self~obj(args, 1); a = .array~new; gone = .array~new
  do x over o~data; if t \== .nil, self~same(t, x) then gone~append(x); else a~append(x); end
  o~data = a; do x over gone; self~drop(x); end
  if gone~items = 0 then return .OcV~new("void", .nil)
  return self~changed(o)
::method xi_nsmutablearray_removeAllObjects unguarded
  use strict arg o, args
  a = o~data; o~data = .array~new; do i = a~items to 1 by -1; self~drop(a[i]); end
  return self~changed(o)
::method xi_nsmutablearray_replaceObjectAtIndex_withObject_ unguarded
  use strict arg o, args
  x = self~notNil(args, 2, "-[__NSArrayM replaceObjectAtIndex:withObject:]"); i = self~int(args, 1); n = o~data~items
  if i >= n then self~beyond("-[__NSArrayM replaceObjectAtIndex:withObject:]", i, n)
  self~keep(x); old = o~data[i + 1]; o~data[i + 1] = x; self~markTouched(o); self~drop(old); return self~changed(o)
::method xi_nsmutablearray_setObject_atIndexedSubscript_ unguarded
  use strict arg o, args
  x = self~notNil(args, 1, "-[__NSArrayM setObject:atIndexedSubscript:]"); i = self~int(args, 2); n = o~data~items
  if i > n then self~beyond("-[__NSArrayM setObject:atIndexedSubscript:]", i, n)
  self~keep(x)
  if i = n then o~data~append(x)
  else do; old = o~data[i + 1]; o~data[i + 1] = x; self~drop(old); end
  return self~changed(o)
::method xi_nsmutablearray_addObjectsFromArray_ unguarded
  use strict arg o, args
  do x over self~itemsOf(args[1]); self~keep(x); o~data~append(x); end
  return self~changed(o)
::method xi_nsmutablearray_exchangeObjectAtIndex_withObjectAtIndex_ unguarded
  use strict arg o, args
  i = self~int(args, 1); j = self~int(args, 2); n = o~data~items
  if max(i, j) >= n then self~beyond("-[__NSArrayM exchangeObjectAtIndex:withObjectAtIndex:]", max(i, j), n)
  x = o~data[i + 1]; o~data[i + 1] = o~data[j + 1]; o~data[j + 1] = x; return self~changed(o)

/* ---- NSDictionary ---- */
::method tablePut unguarded
  use strict arg o, k, x
  t = o~data; i = t~at(k)
  self~keep(x)
  if i > 0 then do; old = t~values[i]; t~values[i] = x; self~markTouched(o); self~drop(old); return; end
  c = k; if k~isA(.OcClass) then do; t~add(k, x); self~markTouched(o); return; end      /* a class is its own copy */
  if \self~isText(k) & \self~boxed(k) & k~isA(.OcObject) then if \self~finds2(k~cls, "copyWithZone:") & k~cls~builtin = .false then self~notRecognized("-", k, "copyWithZone:")
  if self~isText(k) | k~cls~builtin = .false then do; c = self~copyOf(k); if self~arc then self~keep(c); end
  else self~keep(c)
  if k~cls~builtin = .false then if self~own(k~cls, "isEqual:") \= self~own(k~cls, "hash") then self~note("EQUAL_WITHOUT_HASH", k~cls~name "has only one of isEqual: and hash: as a key it will not be found again reliably")
  t~add(c, x); self~markTouched(o)
::method own private unguarded
  use strict arg c, sel
  do while c \== .nil; if c~imeth~hasIndex(sel) then return .true; c = c~up; end
  return .false
::method hashTag unguarded                            /* how a table may look for an object that is no string and no number */
  use strict arg k
  if \k~isA(.OcObject) then return ""
  e = self~own(k~cls, "isEqual:"); c = k~cls; do while c \== .nil; if c~builtin then leave; c = c~up; end
  if c == .nil then b = ""; else b = c~name
  if e then do; if \self~own(k~cls, "hash") then return ""; end
  else do; if b == "NSObject" then return "o" || k~id; if wordpos(b, "NSDate NSCalendarDate NSURL NSUUID NSIndexPath") = 0 then return ""; end
  return "h" || self~send(.OcV~new("@", k), "hash", .array~new)~v
::method newTable private unguarded
  use strict arg cls
  o = self~create(cls); o~data = .OcTable~new(self)
  return o
::method pairs private unguarded          /* value, key, value, key, nil */
  use strict arg o, args
  a = self~listed(args)
  if a~items // 2 = 1 then self~throwNew("NSInvalidArgumentException", "*** dictionaryWithObjectsAndKeys: second object of each pair must be non-nil")
  do i = 1 to a~items by 2; self~tablePut(o, a[i + 1], a[i]); end
::method dic private unguarded
  use strict arg o
  return .OcV~new("@" || o~cls~name, self~fresh(o))
::method xc_nsdictionary_dictionary unguarded
  use strict arg c, args
  return self~dic(self~newTable(c~name))
::method xc_nsmutabledictionary_dictionaryWithCapacity_ unguarded
  use strict arg c, args
  return self~dic(self~newTable(c~name))
::method xc_nsdictionary_dictionaryWithObjectsAndKeys_ unguarded
  use strict arg c, args
  o = self~newTable(c~name); self~pairs(o, args); return self~dic(o)
::method xc_nsdictionary_dictionaryWithObject_forKey_ unguarded
  use strict arg c, args
  o = self~newTable(c~name); self~tablePut(o, self~notNil(args, 2, "dictionaryWithObject:forKey:"), self~notNil(args, 1, "dictionaryWithObject:forKey:")); return self~dic(o)
::method xc_nsdictionary_dictionaryWithObjects_forKeys_ unguarded
  use strict arg c, args
  a = self~itemsOf(args[1]); k = self~itemsOf(args[2])
  if a~items \= k~items then self~throwNew("NSInvalidArgumentException", "*** dictionaryWithObjects:forKeys:: count of objects (" || a~items || ") differs from count of keys (" || k~items || ")")
  o = self~newTable(c~name); do i = 1 to a~items; self~tablePut(o, k[i], a[i]); end
  return self~dic(o)
::method takeAll private unguarded
  use strict arg o, x
  if x~v == .nil then return
  if \self~kindOf(x~v, "NSDictionary") then self~throwNew("NSInvalidArgumentException", "*** dictionary argument is not an NSDictionary")
  t = x~v~data; do i = 1 to t~keys~items; self~tablePut(o, t~keys[i], t~values[i]); end
::method xc_nsdictionary_dictionaryWithDictionary_ unguarded
  use strict arg c, args
  o = self~newTable(c~name); self~takeAll(o, args[1]); return self~dic(o)
::method xi_nsdictionary_init unguarded
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsdictionary_initWithObjectsAndKeys_ unguarded
  use strict arg o, args
  self~pairs(o, args); return .OcV~new("@NSDictionary", o)
::method xi_nsdictionary_initWithDictionary_ unguarded
  use strict arg o, args
  self~takeAll(o, args[1]); return .OcV~new("@NSDictionary", o)
::method xi_nsmutabledictionary_initWithCapacity_ unguarded
  use strict arg o, args
  return .OcV~new("@NSMutableDictionary", o)
::method xi_nsdictionary_count unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~keys~items)
::method xi_nsdictionary_objectForKey_ unguarded
  use strict arg o, args
  k = self~obj(args, 1); if k == .nil then return .OcV~new("@", .nil)
  i = o~data~at(k); if i = 0 then return .OcV~new("@", .nil)
  return self~lent(o~data~values[i])
::method xi_nsdictionary_objectForKeyedSubscript_ unguarded
  use strict arg o, args
  return self~xi_nsdictionary_objectForKey_(o, args)
::method xi_nsdictionary_valueForKey_ unguarded
  use strict arg o, args
  return self~xi_nsdictionary_objectForKey_(o, args)
::method xi_nsdictionary_allKeys unguarded
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); return self~arr(o~data~keys~copy)
::method xi_nsdictionary_allValues unguarded
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); return self~arr(o~data~values~copy)
::method xi_nsdictionary_keyEnumerator unguarded
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); e = self~newArrayObject(o~data~keys~copy, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method xi_nsdictionary_enumerateKeysAndObjectsUsingBlock_ unguarded
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); stop = self~flag; t = o~data~copy; before = o~mut
  do i = 1 to t~keys~items
    self~callBlock(args[1]~v, .array~of(.OcV~new("@", t~keys[i]), .OcV~new("@", t~values[i]), .OcV~new("^bool", .OcPtr~new(.array~of(stop), 1))))
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || o~cls~name || "> was mutated while being enumerated.")
    if stop~v \= 0 then leave
  end
  return .OcV~new("void", .nil)
::method xi_nsdictionary_isEqualToDictionary_ unguarded
  use strict arg o, args
  b = self~obj(args, 1); if \self~kindOf(b, "NSDictionary") then return self~yes(.false)
  if b~data~keys~items \= o~data~keys~items then return self~yes(.false)
  do i = 1 to o~data~keys~items
    j = b~data~at(o~data~keys[i]); if j = 0 then return self~yes(.false)
    if \self~same(o~data~values[i], b~data~values[j]) then return self~yes(.false)
  end
  return self~yes(.true)
::method xi_nsdictionary_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nsdictionary_isEqualToDictionary_(o, args)
::method xi_nsdictionary_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~keys~items)
::method tableCopy private unguarded
  use strict arg o, cls
  n = self~create(cls); n~data = o~data~copy
  do x over n~data~keys; self~keep(x); end
  do x over n~data~values; self~keep(x); end
  return self~owned(n, "@" || cls)
::method xi_nsdictionary_copy unguarded
  use strict arg o, args
  if o~cls~name == "NSDictionary" then do; self~keep(o); return self~owned(o, "@NSDictionary"); end
  return self~tableCopy(o, "NSDictionary")
::method xi_nsdictionary_mutableCopy unguarded
  use strict arg o, args
  return self~tableCopy(o, "NSMutableDictionary")
::method xi_nsdictionary_description unguarded
  use strict arg o, args
  return self~str(self~shown(o, 0))
::method xi_nsmutabledictionary_setObject_forKey_ unguarded
  use strict arg o, args
  k = self~obj(args, 2); x = self~obj(args, 1)
  if x == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSDictionaryM setObject:forKey:]: object cannot be nil (key:" self~plain(k) || ")")
  if k == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSDictionaryM setObject:forKey:]: key cannot be nil")
  self~tablePut(o, k, x)
  return self~changed(o)
::method xi_nsmutabledictionary_setObject_forKeyedSubscript_ unguarded
  use strict arg o, args
  if self~obj(args, 1) == .nil & self~obj(args, 2) \== .nil then return self~xi_nsmutabledictionary_removeObjectForKey_(o, .array~of(args[2]))
  return self~xi_nsmutabledictionary_setObject_forKey_(o, args)
::method xi_nsmutabledictionary_setValue_forKey_ unguarded
  use strict arg o, args
  return self~xi_nsmutabledictionary_setObject_forKeyedSubscript_(o, args)
::method xi_nsmutabledictionary_removeObjectForKey_ unguarded
  use strict arg o, args
  k = self~obj(args, 1)
  if k == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSDictionaryM removeObjectForKey:]: key cannot be nil")
  i = o~data~at(k); if i = 0 then return .OcV~new("void", .nil)
  a = o~data~keys[i]; b = o~data~values[i]; o~data~delete(i); self~drop(a); self~drop(b)
  return self~changed(o)
::method emptied private unguarded
  use strict arg o
  t = o~data; o~data = .OcTable~new(self)
  do x over t~keys; self~drop(x); end
  do x over t~values; self~drop(x); end
  return self~changed(o)
::method xi_nsmutabledictionary_removeAllObjects unguarded
  use strict arg o, args
  return self~emptied(o)
::method xi_nsmutabledictionary_addEntriesFromDictionary_ unguarded
  use strict arg o, args
  self~takeAll(o, args[1]); return self~changed(o)

::method xi_nsdictionary_objectEnumerator unguarded
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); e = self~newArrayObject(o~data~values~copy, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method byValue private unguarded
  use strict arg o, how
  v = self~ordered(o~data~values~copy, how); left = o~data~keys~copy; vals = o~data~values~copy; k = .array~new
  do x over v
    do i = 1 to vals~items; if vals[i] == x then do; k~append(left[i]); left~delete(i); vals~delete(i); leave; end; end
  end
  return self~arr(k)
::method xi_nsdictionary_keysSortedByValueUsingSelector_ unguarded
  use strict arg o, args
  return self~byValue(o, args[1]~v)
::method xi_nsdictionary_keysSortedByValueUsingComparator_ unguarded
  use strict arg o, args
  return self~byValue(o, args[1]~v)

/* ---- NSSet: a table whose values are its keys ---- */
::method setAdd private unguarded
  use strict arg o, x
  if o~data~at(x) > 0 then return
  self~keep(x); self~keep(x); o~data~add(x, x); self~markTouched(o)
::method setOf private unguarded
  use strict arg o, a
  do x over a; self~setAdd(o, x); end
  return o
::method xc_nsset_set unguarded
  use strict arg c, args
  return self~dic(self~newTable(c~name))
::method xc_nsmutableset_setWithCapacity_ unguarded
  use strict arg c, args
  return self~dic(self~newTable(c~name))
::method xc_nsset_setWithObject_ unguarded
  use strict arg c, args
  return self~dic(self~setOf(self~newTable(c~name), .array~of(self~notNil(args, 1, "setWithObject:"))))
::method xc_nsset_setWithObjects_ unguarded
  use strict arg c, args
  return self~dic(self~setOf(self~newTable(c~name), self~listed(args)))
::method xc_nsset_setWithArray_ unguarded
  use strict arg c, args
  return self~dic(self~setOf(self~newTable(c~name), self~itemsOf(args[1])))
::method xi_nsset_init unguarded
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsset_initWithObjects_ unguarded
  use strict arg o, args
  return .OcV~new("@NSSet", self~setOf(o, self~listed(args)))
::method xi_nsset_initWithArray_ unguarded
  use strict arg o, args
  return .OcV~new("@NSSet", self~setOf(o, self~itemsOf(args[1])))
::method xi_nsmutableset_initWithCapacity_ unguarded
  use strict arg o, args
  return .OcV~new("@NSMutableSet", o)
::method xi_nsset_count unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~keys~items)
::method xi_nsset_containsObject_ unguarded
  use strict arg o, args
  x = self~obj(args, 1); if x == .nil then return self~yes(.false)
  return self~yes(o~data~at(x) > 0)
::method xi_nsset_member_ unguarded
  use strict arg o, args
  x = self~obj(args, 1); if x == .nil then return .OcV~new("@", .nil)
  i = o~data~at(x); if i = 0 then return .OcV~new("@", .nil)
  return self~lent(o~data~keys[i])
::method xi_nsset_allObjects unguarded
  use strict arg o, args
  self~unordered(o, "an NSSet"); return self~arr(o~data~keys~copy)
::method xi_nsset_anyObject unguarded
  use strict arg o, args
  if o~data~keys~items = 0 then return .OcV~new("@", .nil)
  self~unordered(o, "an NSSet"); return self~lent(o~data~keys[1])
::method xi_nsset_isEqualToSet_ unguarded
  use strict arg o, args
  b = self~obj(args, 1); if \self~kindOf(b, "NSSet") then return self~yes(.false)
  if b~data~keys~items \= o~data~keys~items then return self~yes(.false)
  do x over o~data~keys; if b~data~at(x) = 0 then return self~yes(.false); end
  return self~yes(.true)
::method xi_nsset_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nsset_isEqualToSet_(o, args)
::method xi_nsset_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~keys~items)
::method xi_nsset_copy unguarded
  use strict arg o, args
  if o~cls~name == "NSSet" then do; self~keep(o); return self~owned(o, "@NSSet"); end
  return self~tableCopy(o, "NSSet")
::method xi_nsset_mutableCopy unguarded
  use strict arg o, args
  return self~tableCopy(o, "NSMutableSet")
::method xi_nsset_description unguarded
  use strict arg o, args
  self~unordered(o, "an NSSet"); s = "{(" || "0a"x; n = 0
  do x over o~data~keys; n = n + 1; if n > 1 then s = s || "," || "0a"x; s = s || "    " || self~shown(x, 1); end
  if n > 0 then s = s || "0a"x
  return self~str(s || ")}")
::method xi_nsmutableset_addObject_ unguarded
  use strict arg o, args
  self~setAdd(o, self~notNil(args, 1, "-[__NSSetM addObject:]")); return self~changed(o)
::method xi_nsmutableset_addObjectsFromArray_ unguarded
  use strict arg o, args
  self~setOf(o, self~itemsOf(args[1])); return self~changed(o)
::method xi_nsmutableset_removeObject_ unguarded
  use strict arg o, args
  x = self~obj(args, 1); if x == .nil then return .OcV~new("void", .nil)
  i = o~data~at(x); if i = 0 then return .OcV~new("void", .nil)
  a = o~data~keys[i]; o~data~delete(i); self~markTouched(o); self~drop(a); self~drop(a); return self~changed(o)
::method xi_nsmutableset_removeAllObjects unguarded
  use strict arg o, args
  return self~emptied(o)

/* ---- NSException, NSError, NSNull, NSAutoreleasePool ---- */
::method putIn private unguarded
  use strict arg o, k, x
  if x == .nil then return
  self~keep(x); o~data[k] = x
::method from private unguarded
  use strict arg o, k, t
  if o~data~hasIndex(k) then return .OcV~new(t, o~data[k])
  return .OcV~new(t, .nil)
::method xi_nsexception_initWithName_reason_userInfo_ unguarded
  use strict arg o, args
  self~putIn(o, "name", self~obj(args, 1)); self~putIn(o, "reason", self~obj(args, 2)); self~putIn(o, "userInfo", self~obj(args, 3))
  return .OcV~new("@NSException", o)
::method xc_nsexception_exceptionWithName_reason_userInfo_ unguarded
  use strict arg c, args
  o = self~create(c); o~data = .directory~new; self~fresh(o)
  return self~send(.OcV~new("@", o), "initWithName:reason:userInfo:", args)
::method xc_nsexception_raise_format_ unguarded
  use strict arg c, args
  self~throwNew(self~needText(args, 1, "raise:format:"), self~format(self~needText(args, 2, "raise:format:"), args, 3))
::method xi_nsexception_raise unguarded
  use strict arg o, args
  self~throw(o)
::method xi_nsexception_name unguarded
  use strict arg o, args
  return self~from(o, "name", "@NSString")
::method xi_nsexception_reason unguarded
  use strict arg o, args
  return self~from(o, "reason", "@NSString")
::method xi_nsexception_userInfo unguarded
  use strict arg o, args
  return self~from(o, "userInfo", "@NSDictionary")
::method xi_nsexception_description unguarded
  use strict arg o, args
  if o~data~hasIndex("reason") then return self~from(o, "reason", "@NSString")
  return self~from(o, "name", "@NSString")
::method xi_nserror_initWithDomain_code_userInfo_ unguarded
  use strict arg o, args
  self~putIn(o, "domain", self~obj(args, 1)); o~data["code"] = self~int(args, 2, "long"); self~putIn(o, "userInfo", self~obj(args, 3))
  return .OcV~new("@NSError", o)
::method xc_nserror_errorWithDomain_code_userInfo_ unguarded
  use strict arg c, args
  o = self~create(c); o~data = .directory~new; self~fresh(o)
  return self~xi_nserror_initWithDomain_code_userInfo_(o, args)
::method xi_nserror_domain unguarded
  use strict arg o, args
  return self~from(o, "domain", "@NSString")
::method xi_nserror_code unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["code"])
::method xi_nserror_userInfo unguarded
  use strict arg o, args
  return self~from(o, "userInfo", "@NSDictionary")
::method told private unguarded
  use strict arg o
  u = o~data["userInfo"]
  if u \== .nil then do i = 1 to u~data~keys~items; if self~plain(u~data~keys[i]) == "NSLocalizedDescription" then return self~plain(u~data~values[i]); end
  if u \== .nil then do i = 1 to u~data~keys~items; if self~plain(u~data~keys[i]) == "NSLocalizedFailureReason" then return "The operation couldn’t be completed." self~plain(u~data~values[i]); end
  return "The operation couldn’t be completed. (" || self~plain(o~data["domain"]) "error" o~data["code"] || ".)"
::method xi_nserror_localizedDescription unguarded
  use strict arg o, args
  return self~str(self~told(o))
::method xi_nserror_description unguarded
  use strict arg o, args
  return self~str("Error Domain=" || self~plain(o~data["domain"]) "Code=" || o~data["code"] '"' || self~told(o) || '"')
::method xc_nsnull_null unguarded
  expose null
  use strict arg c, args
  if \var("null") then do; null = self~create("NSNull"); self~forGood(null); end
  return .OcV~new("@NSNull", null)
::method xi_nsnull_description unguarded
  use strict arg o, args
  return self~str("<null>")
::method xi_nsautoreleasepool_init unguarded
  use strict arg o, args
  o~data = self~poolOpen; self~forGood(o); return .OcV~new("@NSAutoreleasePool", o)
::method xi_nsautoreleasepool_drain unguarded
  use strict arg o, args
  self~drain(o~data); return .OcV~new("void", .nil)
::method xi_nsautoreleasepool_release unguarded
  use strict arg o, args
  self~drain(o~data); return .OcV~new("void", .nil)

/* ---- sets among each other ---- */
::method otherSet private unguarded
  use strict arg args
  b = self~obj(args, 1)
  if b == .nil then return .OcTable~new(self)
  if \self~kindOf(b, "NSSet") then self~throwNew("NSInvalidArgumentException", "*** set argument is not an NSSet")
  return b~data
::method xi_nsset_valueForKey_ unguarded
  use strict arg o, args
  l = .array~new; do x over o~data~keys; v = self~send(.OcV~new("@", x), "valueForKey:", args)~v; if v \== .nil then l~append(v); end
  return self~setFrom(l)
::method xi_nsset_objectEnumerator unguarded
  use strict arg o, args
  self~unordered(o, "an NSSet"); e = self~newArrayObject(o~data~keys~copy, "NSEnumerator"); return .OcV~new("@NSEnumerator", self~fresh(e))
::method xi_nsset_enumerateObjectsUsingBlock_ unguarded
  use strict arg o, args
  self~unordered(o, "an NSSet"); stop = self~flag; before = o~mut
  do x over o~data~keys~copy
    self~callBlock(args[1]~v, .array~of(.OcV~new("@", x), .OcV~new("^bool", .OcPtr~new(.array~of(stop), 1))))
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || o~cls~name || "> was mutated while being enumerated.")
    if stop~v \= 0 then leave
  end
  return .OcV~new("void", .nil)
::method xi_nsset_makeObjectsPerformSelector_ unguarded
  use strict arg o, args
  self~unordered(o, "an NSSet")
  do x over o~data~keys~copy; self~send(.OcV~new("@", x), args[1]~v, .array~new); end
  return .OcV~new("void", .nil)
::method xi_nsset_isSubsetOfSet_ unguarded
  use strict arg o, args
  b = self~otherSet(args); do x over o~data~keys; if b~at(x) = 0 then return self~yes(.false); end
  return self~yes(.true)
::method xi_nsset_intersectsSet_ unguarded
  use strict arg o, args
  b = self~otherSet(args); do x over o~data~keys; if b~at(x) > 0 then return self~yes(.true); end
  return self~yes(.false)
::method xi_nsset_setByAddingObject_ unguarded
  use strict arg o, args
  n = self~setOf(self~newTable("NSSet"), o~data~keys); self~setAdd(n, self~notNil(args, 1, "setByAddingObject:")); return self~dic(n)
::method xi_nsmutableset_unionSet_ unguarded
  use strict arg o, args
  self~setOf(o, self~otherSet(args)~keys~copy); return self~changed(o)
::method without private unguarded
  use strict arg o, b, has
  do x over o~data~keys~copy
    if (b~at(x) > 0) = has then do; o~data~delete(o~data~at(x)); self~drop(x); self~drop(x); end
  end
  return self~changed(o)
::method xi_nsmutableset_minusSet_ unguarded
  use strict arg o, args
  return self~without(o, self~otherSet(args)~copy, .true)
::method xi_nsmutableset_intersectSet_ unguarded
  use strict arg o, args
  return self~without(o, self~otherSet(args)~copy, .false)
::method xi_nsstring_longLongValue unguarded
  use strict arg o, args
  return self~xi_nsstring_integerValue(o, args)
::method xi_nsarray_arrayByAddingObjectsFromArray_ unguarded
  use strict arg o, args
  a = o~data~copy; a~appendAll(self~itemsOf(args[1])); return self~arr(a)
::method xi_nsarray_valueForKey_ unguarded
  use strict arg o, args
  a = .array~new
  do x over o~data
    v = self~send(.OcV~new("@", x), "valueForKey:", args)
    if v~v == .nil then v = self~xc_nsnull_null(.nil, .nil)
    a~append(v~v)
  end
  return self~arr(a)
::method xi_nsmutablearray_removeObjectsInArray_ unguarded
  use strict arg o, args
  do x over self~itemsOf(args[1]); self~xi_nsmutablearray_removeObject_(o, .array~of(.OcV~new("@", x))); end
  return .OcV~new("void", .nil)

/* a class is an object as well */
::method xc_nsobject_isKindOfClass_ unguarded
  use strict arg c, args
  return self~yes(args[1]~v \== .nil & args[1]~v == self~classNamed("NSObject"))
::method xc_nsobject_isMemberOfClass_ unguarded
  use strict arg c, args
  return self~yes(.false)
::method xc_nsobject_isEqual_ unguarded
  use strict arg c, args
  return self~yes(c == args[1]~v)
::method xc_nsobject_hash unguarded
  use strict arg c, args
  self~refuse("NOT_HERE", "hash of a class")
::method xc_nsobject_performSelector_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), args[1]~v, .array~new)
::method xc_nsobject_performSelector_withObject_ unguarded
  use strict arg c, args
  a = .array~new; if args[1]~v~countStr(":") > 0 then a = .array~of(args[2])
  return self~send(.OcV~new("#", c), args[1]~v, a)
::method xc_nsobject_copy unguarded
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_retain unguarded
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_release unguarded
  use strict arg c, args
  return .OcV~new("void", .nil)
::method xc_nsobject_autorelease unguarded
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_debugDescription unguarded
  use strict arg c, args
  return self~xc_nsobject_description(c, args)
