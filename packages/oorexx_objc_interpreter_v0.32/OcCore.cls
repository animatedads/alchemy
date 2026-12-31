/* OcCore.cls -- Core Foundation, as far as programs for Foundation use it: strings, arrays,
 *  dictionaries, sets, numbers, data, UUIDs. An object of Core Foundation is one of Foundation here,
 *  as it is on a Mac (toll-free bridging); only who frees it differs: nobody but CFRelease.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-27.
 *  Judge: the documentation of Apple. GNUstep's base has no Core Foundation. */
::requires "OcGcd.cls"
::options digits 60

::class OcCore public subclass OcGcd
::constant module_version "0.32"
::constant module_lastChanged "2026-12-29"
/* name, arguments, type of the answer (+ : it belongs to who called), message, which argument is told, which go with it */
::constant coreSends "CFStringGetLength:1:long:length:1 CFStringGetCharacterAtIndex:2:ushort:characterAtIndex_:1:2 CFStringAppend:2:void:appendString_:1:2 CFStringHasPrefix:2:bool:hasPrefix_:1:2 CFStringHasSuffix:2:bool:hasSuffix_:1:2 CFStringGetIntValue:1:int:intValue:1 CFStringGetDoubleValue:1:double:doubleValue:1 CFStringInsert:3:void:insertString_atIndex_:1:32 CFStringDelete:2:void:deleteCharactersInRange_:1:2 CFStringReplace:3:void:replaceCharactersInRange_withString_:1:23 CFStringReplaceAll:2:void:setString_:1:2 CFStringCreateCopy:2:+:copy:2 CFStringCreateMutableCopy:3:+:mutableCopy:3 CFStringCreateWithSubstring:3:+:substringWithRange_:2:3 CFStringCreateByCombiningStrings:3:+:componentsJoinedByString_:2:3 CFStringCreateArrayBySeparatingStrings:3:+:componentsSeparatedByString_:2:3 CFArrayGetCount:1:long:count:1 CFArrayGetValueAtIndex:2:^void:objectAtIndex_:1:2 CFArrayAppendValue:2:void:addObject_:1:2 CFArrayInsertValueAtIndex:3:void:insertObject_atIndex_:1:32 CFArraySetValueAtIndex:3:void:setObject_atIndexedSubscript_:1:32 CFArrayRemoveValueAtIndex:2:void:removeObjectAtIndex_:1:2 CFArrayRemoveAllValues:1:void:removeAllObjects:1 CFArrayExchangeValuesAtIndices:3:void:exchangeObjectAtIndex_withObjectAtIndex_:1:23 CFArrayCreateCopy:2:+:copy:2 CFArrayCreateMutableCopy:3:+:mutableCopy:3 CFDictionaryGetCount:1:long:count:1 CFDictionaryGetValue:2:^void:objectForKey_:1:2 CFDictionarySetValue:3:void:setObject_forKey_:1:32 CFDictionaryRemoveValue:2:void:removeObjectForKey_:1:2 CFDictionaryRemoveAllValues:1:void:removeAllObjects:1 CFDictionaryCreateCopy:2:+:copy:2 CFDictionaryCreateMutableCopy:3:+:mutableCopy:3 CFSetGetCount:1:long:count:1 CFSetContainsValue:2:bool:containsObject_:1:2 CFSetAddValue:2:void:addObject_:1:2 CFSetRemoveValue:2:void:removeObject_:1:2 CFSetCreateCopy:2:+:copy:2 CFBooleanGetValue:1:bool:boolValue:1 CFDataGetLength:1:long:length:1 CFDataGetBytePtr:1:^uchar:bytes:1 CFDataGetMutableBytePtr:1:^uchar:mutableBytes:1 CFDataAppendBytes:3:void:appendBytes_length_:1:23 CFDataCreateCopy:2:+:copy:2 CFDataCreateMutableCopy:3:+:mutableCopy:3 CFHash:1:ulong:hash:1 CFEqual:2:bool:isEqual_:1:2 CFCopyDescription:1:+:description:1 CFUUIDCreateString:2:+:UUIDString:2 CFDateGetAbsoluteTime:1:double:timeIntervalSinceReferenceDate:1 CFDateGetTimeIntervalSinceDate:2:double:timeIntervalSinceDate_:1:2 CFURLGetString:1:^void:absoluteString:1 CFURLCopyScheme:1:+:scheme:1 CFURLCopyHostName:1:+:host:1 CFURLCopyPath:1:+:path:1 CFURLCopyLastPathComponent:1:+:lastPathComponent:1 CFURLCopyPathExtension:1:+:pathExtension:1"
::constant coreOwn "CFSTR=1 CFStringCreateWithCString=3 CFStringCreateWithFormat=* CFStringCreateMutable=2 CFStringAppendCString=3 CFStringAppendFormat=* CFStringGetCString=4 CFStringGetCStringPtr=2 CFStringCompare=3 CFStringFind=3 CFStringGetMaximumSizeForEncoding=2 CFRangeMake=2 CFShow=1 CFAutorelease=1 CFGetRetainCount=1 CFGetTypeID=1 CFStringGetTypeID=0 CFArrayGetTypeID=0 CFDictionaryGetTypeID=0 CFSetGetTypeID=0 CFNumberGetTypeID=0 CFBooleanGetTypeID=0 CFDataGetTypeID=0 CFDateGetTypeID=0 CFNullGetTypeID=0 CFArrayCreate=4 CFArrayCreateMutable=3 CFArrayContainsValue=3 CFDictionaryCreate=6 CFDictionaryCreateMutable=4 CFDictionaryAddValue=3 CFDictionaryContainsKey=2 CFDictionaryGetValueIfPresent=3 CFDictionaryGetKeysAndValues=3 CFSetCreateMutable=3 CFNumberCreate=3 CFNumberGetValue=3 CFNumberCompare=3 CFDataCreate=3 CFDataCreateMutable=2 CFUUIDCreate=1 CFDateCreate=2 CFStringCreateWithCharacters=3 CFStringGetCharacters=3 CFStringGetCharactersPtr=1 CFStringAppendCharacters=3 CFStringPad=4 CFStringTrimWhitespace=1 CFStringTrim=2 CFStringUppercase=2 CFStringLowercase=2 CFStringCapitalize=2 CFStringFindAndReplace=5 CFStringFindWithOptions=5 CFStringGetSystemEncoding=0 CFStringConvertEncodingToNSStringEncoding=1 CFStringConvertNSStringEncodingToEncoding=1 CFStringCreateWithBytes=5 CFStringCreateExternalRepresentation=4 CFArrayGetFirstIndexOfValue=3 CFArrayGetLastIndexOfValue=3 CFArrayGetCountOfValue=3 CFArrayGetValues=3 CFArrayAppendArray=3 CFArrayReplaceValues=4 CFArraySortValues=4 CFArrayBSearchValues=5 CFArrayApplyFunction=4 CFDictionaryApplyFunction=3 CFSetApplyFunction=3 CFDictionaryContainsValue=2 CFDictionaryReplaceValue=3 CFSetGetValues=2 CFURLCreateWithString=3 CFURLCreateWithFileSystemPath=4 CFURLCopyFileSystemPath=2 CFNumberGetType=1 CFNumberIsFloatType=1 CFDateCompare=3 CFDataGetBytes=3 CFDataSetLength=2 CFDataIncreaseLength=2 CFDataDeleteBytes=2 CFErrorCreate=4 CFErrorGetCode=1 CFErrorGetDomain=1 CFErrorCopyDescription=1 CFErrorCopyUserInfo=1 CFCharacterSetGetPredefined=1 CFCharacterSetCreateWithCharactersInString=2 CFCharacterSetIsCharacterMember=2 CFLocaleCopyCurrent=0 CFLocaleGetIdentifier=1 CFBundleGetMainBundle=0 CFTimeZoneCopySystem=0"
::constant coreTypes "NSString=7 NSArray=19 NSDictionary=18 NSSet=17 NSData=20 NSDate=42 NSNull=16"
::method coreFind unguarded                                /* .nil, or the description of a function */
  expose core
  use strict arg w
  if w~left(2) \== "CF" then return .nil
  if \var("core") then do
    core = .stringTable~new; do x over self~coreSends~makeArray(" "); p = x~makeArray(":"); core[p[1]] = p; end
    do x over self~coreOwn~makeArray(" "); parse var x n "=" k; core[n] = .array~of(n, k); end
  end
  return core[w]
::method cFunction unguarded
  use strict arg w
  if self~coreFind(w) \== .nil then return .true; return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  p = self~coreFind(w); if p == .nil then return self~callC:super(w, nodes)
  if self~callsWatched then do; x = self~watched(w, "", .array~new, ""); if x \== .nil then do; do y over nodes; self~eval(y); end; return x; end; end
  a = .array~new; do x over nodes; a~append(self~eval(x)); end
  if p[2] \== "*" then if a~items \= p[2] then self~refuse("ARGUMENTS", w "takes" p[2] "argument(s) and is given" a~items)
  if self~keepJournal then do x over a; self~markTouched(x~v); end
  if p~items > 2 then v = self~coreSend(p, a)
  else if w~right(9) == "GetTypeID" & a~items = 0 then v = .OcV~new("ulong", word("7 19 18 17 22 21 20 42 16", wordpos(w~substr(3, w~length - 11), "String Array Dictionary Set Number Boolean Data Date Null")))
  else v = self~sendWith("k_" || w, .array~of(a))
  if self~keepJournal then do x over a; self~markTouched(x~v); end; return v
::method coreObject unguarded                              /* what a function of Core Foundation is given must be there */
  use strict arg x, who
  if self~isNull(x) then self~refuse("NULL_POINTER", who "is given NULL: the program would crash here")
  o = x~v; if x~t == "cstr" then self~refuse("TYPE", who "is given a C string, not an object")
  if o~isA(.OcClass) then return o; if \o~isA(.OcObject) then self~refuse("TYPE", who "is given" self~words(x~t) || ", not an object"); self~living(o); return o
::method coreSend unguarded
  use strict arg p, a
  sel = p[4]~translate(":", "_"); o = self~coreObject(a[p[5]], p[1]); l = .array~new
  if p~items > 5 then do i = 1 to p[6]~length
    x = a[p[6]~subchar(i)]; if x~t == "^void" then do; if sel~pos("bject") > 0 | sel~pos("tring") > 0 | sel == "isEqual:" then self~coreObject(x, p[1]); if x~v~isA(.OcObject) then x = .OcV~new("@", x~v); end; if x~t == "{CFRange}" then x = self~coreSpan(x, p[1]); l~append(x)
  end
  if wordpos(p[1], "CFArrayGetValueAtIndex CFArrayRemoveValueAtIndex") > 0 then do; i = self~convert(a[2], "long"); n = o~data~items; if i < 0 | i >= n then self~refuse("OUT_OF_BOUNDS", p[1] "with the index" i || ", and there are" n || ": what happens then nobody says, a Mac stops or reads what is not there"); end
  r = self~send(.OcV~new("@", o), sel, l)
  if p[3] == "void" then return self~void; if p[3] \== "+" then if p[3] == "^void" then return .OcV~new("^void", r~v); else return .OcV~new(p[3], self~convert(r, p[3]))
  if r~v \== .nil then if self~arc | (sel \== "copy" & sel \== "mutableCopy") then self~keep(r~v)
  return .OcV~new("^void", r~v)
::method coreText unguarded                                /* the bytes of a C string in one of its encodings, as UTF-8 */
  use strict arg x, enc, who
  e = self~convert(enc, "uint"); s = self~txt(x)
  select case e
    when 134217984, 1536 then return s                     /* UTF-8, ASCII */
    when 513, 1280, 0 then do; o = self~send(self~send(.OcV~new("#", self~classNamed("NSString")), "alloc", .array~new), "initWithCString:encoding:", .array~of(x, .OcV~new("ulong", word("5 12 30", wordpos(e, "513 1280 0"))))); t = self~text(o~v); if \self~arc then self~drop(o~v); return t; end
    otherwise self~refuse("NOT_HERE", who "with the encoding" e)
  end
::method k_CFSTR unguarded
  expose said
  use strict arg a
  if \var("said") then said = .stringTable~new; s = self~txt(a[1]); if \said~hasIndex(s) then do; o = self~newString(s); self~forGood(o); said[s] = o; end; return .OcV~new("^void", said[s])
::method k_CFStringCreateWithCString unguarded
  use strict arg a
  if self~isNull(a[2]) then self~refuse("NULL_POINTER", "CFStringCreateWithCString is given NULL for the text"); return .OcV~new("^void", self~newString(self~coreText(a[2], a[3], "CFStringCreateWithCString")))
::method k_CFStringCreateWithFormat unguarded
  use strict arg a
  if a~items < 3 then self~refuse("ARGUMENTS", "CFStringCreateWithFormat takes 3 arguments and more"); return .OcV~new("^void", self~newString(self~format(self~text(self~coreObject(a[3], "CFStringCreateWithFormat")), a, 4)))
::method k_CFStringAppendFormat unguarded
  use strict arg a
  if a~items < 3 then self~refuse("ARGUMENTS", "CFStringAppendFormat takes 3 arguments and more"); s = self~format(self~text(self~coreObject(a[3], "CFStringAppendFormat")), a, 4); self~send(.OcV~new("@", self~coreObject(a[1], "CFStringAppendFormat")), "appendString:", .array~of(self~ns(s))); return self~void
::method k_CFStringCreateMutable unguarded
  use strict arg a
  return .OcV~new("^void", self~newString("", "NSMutableString"))
::method k_CFStringAppendCString unguarded
  use strict arg a
  self~send(.OcV~new("@", self~coreObject(a[1], "CFStringAppendCString")), "appendString:", .array~of(self~ns(self~coreText(a[2], a[3], "CFStringAppendCString")))); return self~void
::method k_CFStringGetCString unguarded                    /* room counts the zero */
  use strict arg a
  o = self~coreObject(a[1], "CFStringGetCString"); e = self~convert(a[4], "uint"); s = self~text(o); n = self~convert(a[3], "long")
  if e = 1536 then do; if s~verify(xrange("00"x, "7f"x)) > 0 then return self~bool(.false); end; else if e \= 134217984 then self~refuse("NOT_HERE", "CFStringGetCString with the encoding" e)
  if s~length + 1 > n then return self~bool(.false); self~putText(a[2], s, n); return self~bool(.true)
::method k_CFStringGetCStringPtr unguarded
  use strict arg a
  self~note("MAY_BE_NULL", "CFStringGetCStringPtr may answer NULL at any time, for the same string too: CFStringGetCString is the sure way"); return self~send(.OcV~new("@", self~coreObject(a[1], "CFStringGetCStringPtr")), "UTF8String", .array~new)
::method k_CFStringCompare unguarded
  use strict arg a
  return .OcV~new("long", self~convert(self~send(.OcV~new("@", self~coreObject(a[1], "CFStringCompare")), "compare:options:", .array~of(.OcV~new("@NSString", self~coreObject(a[2], "CFStringCompare")), .OcV~new("ulong", self~convert(a[3], "ulong")))), "long"))
::method k_CFStringFind unguarded
  use strict arg a
  r = self~send(.OcV~new("@", self~coreObject(a[1], "CFStringFind")), "rangeOfString:options:", .array~of(.OcV~new("@NSString", self~coreObject(a[2], "CFStringFind")), .OcV~new("ulong", self~convert(a[3], "ulong"))))
  if r~v~cells["length"]~v = 0 then return self~coreRange(-1, 0); return self~coreRange(r~v~cells["location"]~v, r~v~cells["length"]~v)
::method k_CFStringGetMaximumSizeForEncoding unguarded
  use strict arg a
  n = self~convert(a[1], "long"); e = self~convert(a[2], "uint"); if e = 134217984 then n = n * 3; else if e = 256 then n = n * 2; return .OcV~new("long", n)
::method k_CFRangeMake unguarded
  use strict arg a
  return self~coreRange(self~convert(a[1], "long"), self~convert(a[2], "long"))
::method coreRange unguarded                               /* its numbers have a sign, those of NSRange have none */
  use strict arg x, n
  s = self~newStruct("{CFRange}", .true); s~cells["location"]~v = x; s~cells["length"]~v = n; return .OcV~new("{CFRange}", s)
::method coreSpan unguarded
  use strict arg x, who
  if x~t \== "{CFRange}" then self~refuse("TYPE", who "is given" self~words(x~t) "for a CFRange"); c = x~v~cells; if c["location"]~v < 0 | c["length"]~v < 0 then self~refuse("OUT_OF_BOUNDS", who "with the range" c["location"]~v || "," c["length"]~v); return self~range2(c["location"]~v, c["length"]~v)
::method k_CFShow unguarded
  use strict arg a
  if self~isNull(a[1]) then s = "(null)"; else s = self~plain(self~coreObject(a[1], "CFShow")); self~errorText(s || "0a"x); return self~void
::method k_CFAutorelease unguarded
  use strict arg a
  o = self~coreObject(a[1], "CFAutorelease"); self~later(o); return a[1]
::method k_CFGetRetainCount unguarded
  use strict arg a
  o = self~coreObject(a[1], "CFGetRetainCount"); self~note("RETAIN_COUNT", "retainCount is not to be relied on: Foundation keeps objects for reasons of its own"); return .OcV~new("long", max(1, o~rc))
::method k_CFGetTypeID unguarded
  use strict arg a
  o = self~coreObject(a[1], "CFGetTypeID"); if self~kindOf(o, "NSNumber") then do; if o~data~t == "bool" then return .OcV~new("ulong", 21); return .OcV~new("ulong", 22); end
  do x over self~coreTypes~makeArray(" "); parse var x n "=" v; if self~kindOf(o, n) then return .OcV~new("ulong", v); end; return .OcV~new("ulong", 1)
::method k_CFArrayCreate unguarded
  use strict arg a
  self~coreKeeps(a[4], "CFArrayCreate"); return .OcV~new("^void", self~newArrayObject(self~coreList(a[2], a[3], "CFArrayCreate"), "NSArray"))
::method coreList unguarded
  use strict arg p, n, who
  n = self~convert(n, "long"); if n < 0 then self~refuse("ARGUMENTS", who "with" n "values"); return self~listOf(p, n, who)
::method coreKeeps unguarded
  use strict arg x, who
  if self~isNull(x) then self~refuse("NOT_HERE", who "with NULL for the call-backs: a collection that does not keep what it is given")
::method k_CFArrayCreateMutable unguarded
  use strict arg a
  self~coreKeeps(a[3], "CFArrayCreateMutable"); return .OcV~new("^void", self~newArrayObject(.array~new, "NSMutableArray"))
::method k_CFArrayContainsValue unguarded
  use strict arg a
  o = self~coreObject(a[1], "CFArrayContainsValue"); n = self~convert(self~send(.OcV~new("@", o), "indexOfObject:inRange:", .array~of(.OcV~new("@", self~coreObject(a[3], "CFArrayContainsValue")), self~coreSpan(a[2], "CFArrayContainsValue"))), "ulong"); return self~bool(n < 9223372036854775807)
::method k_CFDictionaryCreate unguarded
  use strict arg a
  self~coreKeeps(a[5], "CFDictionaryCreate"); self~coreKeeps(a[6], "CFDictionaryCreate"); k = self~coreList(a[2], a[4], "CFDictionaryCreate"); v = self~coreList(a[3], a[4], "CFDictionaryCreate")
  o = self~create("NSDictionary"); o~data = .OcTable~new(self); do i = 1 to k~items; self~tablePut(o, k[i], v[i]); end; return .OcV~new("^void", o)
::method k_CFDictionaryCreateMutable unguarded
  use strict arg a
  self~coreKeeps(a[3], "CFDictionaryCreateMutable"); self~coreKeeps(a[4], "CFDictionaryCreateMutable"); o = self~create("NSMutableDictionary"); o~data = .OcTable~new(self); return .OcV~new("^void", o)
::method coreHas unguarded
  use strict arg a, who
  return self~send(.OcV~new("@", self~coreObject(a[1], who)), "objectForKey:", .array~of(.OcV~new("@", self~coreObject(a[2], who))))~v
::method k_CFDictionaryAddValue unguarded                  /* only where the key is new */
  use strict arg a
  if self~coreHas(a, "CFDictionaryAddValue") == .nil then self~coreSend(self~coreFind("CFDictionarySetValue"), a); return self~void
::method k_CFDictionaryContainsKey unguarded
  use strict arg a
  return self~bool(self~coreHas(a, "CFDictionaryContainsKey") \== .nil)
::method k_CFDictionaryGetValueIfPresent unguarded
  use strict arg a
  x = self~coreHas(a, "CFDictionaryGetValueIfPresent"); if x == .nil then return self~bool(.false); if \self~isNull(a[3]) then self~store(self~pointed(a[3]), .OcV~new("^void", x)); return self~bool(.true)
::method k_CFDictionaryGetKeysAndValues unguarded
  use strict arg a
  self~xi_nsdictionary_getObjects_andKeys_(self~coreObject(a[1], "CFDictionaryGetKeysAndValues"), .array~of(a[3], a[2])); return self~void
::method k_CFSetCreateMutable unguarded
  use strict arg a
  self~coreKeeps(a[3], "CFSetCreateMutable"); o = self~send(.OcV~new("#", self~classNamed("NSMutableSet")), "set", .array~new)~v; self~keep(o); return .OcV~new("^void", o)
::constant coreNumbers "char short int long float double char short int long long float double long long double"
::method k_CFNumberCreate unguarded
  use strict arg a
  t = self~coreNumbers~word(self~convert(a[2], "long")); if t == "" then self~refuse("ARGUMENTS", "CFNumberCreate with the type" a[2]~v); if self~isNull(a[3]) then self~refuse("NULL_POINTER", "CFNumberCreate is given NULL for the value")
  v = self~load(self~pointed(.OcV~new("^" || t, self~convert(a[3], "^" || t)))); o = self~numberOf(t, v~v)~v; self~keep(o); return .OcV~new("^void", o)
::method k_CFNumberGetValue unguarded                      /* NO when it does not fit */
  use strict arg a
  t = self~coreNumbers~word(self~convert(a[2], "long")); if t == "" then self~refuse("ARGUMENTS", "CFNumberGetValue with the type" a[2]~v)
  s = word("charValue shortValue intValue longValue floatValue doubleValue", wordpos(t, "char short int long float double")); x = .OcV~new("@", self~coreObject(a[1], "CFNumberGetValue")); v = self~send(x, s, .array~new); self~store(self~pointed(.OcV~new("^" || t, self~convert(a[3], "^" || t))), v)
  return self~bool(self~convert(self~send(x, "isEqualToNumber:", .array~of(self~numberOf(t, v~v))), "bool") = 1)
::method k_CFNumberCompare unguarded
  use strict arg a
  return .OcV~new("long", self~convert(self~send(.OcV~new("@", self~coreObject(a[1], "CFNumberCompare")), "compare:", .array~of(.OcV~new("@NSNumber", self~coreObject(a[2], "CFNumberCompare")))), "long"))
::method k_CFDataCreate unguarded
  use strict arg a
  o = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", .array~of(a[2], .OcV~new("ulong", self~convert(a[3], "long"))))~v; self~keep(o); return .OcV~new("^void", o)
::method k_CFDataCreateMutable unguarded
  use strict arg a
  o = self~send(.OcV~new("#", self~classNamed("NSMutableData")), "data", .array~new)~v; self~keep(o); return .OcV~new("^void", o)
::method k_CFUUIDCreate unguarded
  use strict arg a
  o = self~send(.OcV~new("#", self~classNamed("NSUUID")), "UUID", .array~new)~v; self~keep(o); return .OcV~new("^void", o)
::method k_CFDateCreate unguarded
  use strict arg a
  o = self~send(.OcV~new("#", self~classNamed("NSDate")), "dateWithTimeIntervalSinceReferenceDate:", .array~of(a[2]))~v; self~keep(o); return .OcV~new("^void", o)
::method moreConstant unguarded
  expose truths
  use strict arg w
  if w~left(3) \== "kCF" then return self~moreConstant:super(w)
  if wordpos(w, "kCFErrorDomainPOSIX kCFErrorDomainCocoa kCFErrorDomainOSStatus kCFErrorDomainMach") > 0 then return .OcV~new("^void", self~moreConstant(word("NSPOSIXErrorDomain NSCocoaErrorDomain NSOSStatusErrorDomain NSMachErrorDomain", wordpos(w, "kCFErrorDomainPOSIX kCFErrorDomainCocoa kCFErrorDomainOSStatus kCFErrorDomainMach")))~v)
  if w == "kCFNull" then return .OcV~new("^void", self~xc_nsnull_null(.nil, .nil)~v)
  if w == "kCFBooleanTrue" | w == "kCFBooleanFalse" then do
    if \var("truths") then truths = .directory~new
    if \truths~hasIndex(w) then do; o = self~numberOf("bool", (w == "kCFBooleanTrue") + 0)~v; self~forGood(o); truths[w] = o; end; return .OcV~new("^void", truths[w])
  end
  if w~left(12) == "kCFAllocator" then return .OcV~new("^void", .nil)
  p = (" "self~coreFigures" ")~pos(" "w"="); if p > 0 then return .OcV~new("long", self~coreFigures~substr(p + w~length + 1)~word(1))
  return self~moreConstant:super(w)
::method coreAsk unguarded                                 /* a message to what a function is given; the arguments as Foundation has them */
  use strict arg x, who, sel, args = (.array~new)
  return self~send(.OcV~new("@", self~coreObject(x, who)), sel, args)
::method coreClass unguarded                               /* a message to a class; the answer belongs to who called, or not */
  use strict arg c, sel, args, own = .true
  o = self~send(.OcV~new("#", self~classNamed(c)), sel, args)~v; if o \== .nil & own then self~keep(o); return .OcV~new("^void", o)
::method asOb unguarded
  use strict arg x, who
  return .OcV~new("@", self~coreObject(x, who))
::method coreIndex unguarded                               /* -1 where Foundation says NSNotFound */
  use strict arg v
  n = self~convert(v, "ulong"); if n = 9223372036854775807 then n = -1; return .OcV~new("long", n)
::method k_CFStringCreateWithCharacters unguarded
  use strict arg a
  return self~coreClass("NSString", "stringWithCharacters:length:", .array~of(a[2], a[3]))
::method k_CFStringGetCharacters unguarded
  use strict arg a
  self~coreAsk(a[1], "CFStringGetCharacters", "getCharacters:range:", .array~of(a[3], self~coreSpan(a[2], "CFStringGetCharacters"))); return self~void
::method k_CFStringGetCharactersPtr unguarded
  use strict arg a
  self~coreObject(a[1], "CFStringGetCharactersPtr"); self~note("CHARACTERS_PTR", "CFStringGetCharactersPtr answers NULL here, as it may at any time: CFStringGetCharacters is the way that always works"); return .OcV~new("^ushort", .nil)
::method k_CFStringAppendCharacters unguarded
  use strict arg a
  if self~convert(a[3], "long") > 0 then self~coreAsk(a[1], "CFStringAppendCharacters", "appendString:", .array~of(self~send(.OcV~new("#", self~classNamed("NSString")), "stringWithCharacters:length:", .array~of(a[2], a[3])))); return self~void
::method k_CFStringPad unguarded
  use strict arg a
  n = self~convert(a[3], "long"); had = self~convert(self~coreAsk(a[1], "CFStringPad", "length"), "long")
  if self~isNull(a[2]) then do; if n < had then self~coreAsk(a[1], "CFStringPad", "deleteCharactersInRange:", .array~of(self~range2(n, had - n))); return self~void; end
  self~coreAsk(a[1], "CFStringPad", "setString:", .array~of(self~coreAsk(a[1], "CFStringPad", "stringByPaddingToLength:withString:startingAtIndex:", .array~of(a[3], self~asOb(a[2], "CFStringPad"), a[4])))); return self~void
::method coreTurned unguarded                              /* a mutable string becomes what a message to it answers */
  use strict arg x, who, sel, args = (.array~new)
  self~coreAsk(x, who, "setString:", .array~of(self~coreAsk(x, who, sel, args))); return self~void
::method k_CFStringTrimWhitespace unguarded
  use strict arg a
  return self~coreTurned(a[1], "CFStringTrimWhitespace", "stringByTrimmingCharactersInSet:", .array~of(self~send(.OcV~new("#", self~classNamed("NSCharacterSet")), "whitespaceAndNewlineCharacterSet", .array~new)))
::method k_CFStringTrim unguarded                          /* the whole string again and again, not its letters */
  use strict arg a
  w = self~asOb(a[2], "CFStringTrim"); n = self~convert(self~send(w, "length", .array~new), "long"); if n = 0 then return self~void; o = self~asOb(a[1], "CFStringTrim")
  do while self~convert(self~send(o, "hasPrefix:", .array~of(w)), "bool") = 1; self~send(o, "deleteCharactersInRange:", .array~of(self~range2(0, n))); end
  do while self~convert(self~send(o, "hasSuffix:", .array~of(w)), "bool") = 1; self~send(o, "deleteCharactersInRange:", .array~of(self~range2(self~convert(self~send(o, "length", .array~new), "long") - n, n))); end; return self~void
::method k_CFStringUppercase unguarded
  use strict arg a
  return self~coreTurned(a[1], "CFStringUppercase", "uppercaseString")
::method k_CFStringLowercase unguarded
  use strict arg a
  return self~coreTurned(a[1], "CFStringLowercase", "lowercaseString")
::method k_CFStringCapitalize unguarded
  use strict arg a
  return self~coreTurned(a[1], "CFStringCapitalize", "capitalizedString")
::method k_CFStringFindAndReplace unguarded
  use strict arg a
  return .OcV~new("long", self~convert(self~coreAsk(a[1], "CFStringFindAndReplace", "replaceOccurrencesOfString:withString:options:range:", .array~of(self~asOb(a[2], "CFStringFindAndReplace"), self~asOb(a[3], "CFStringFindAndReplace"), .OcV~new("ulong", self~convert(a[5], "ulong")), self~coreSpan(a[4], "CFStringFindAndReplace"))), "long"))
::method k_CFStringFindWithOptions unguarded
  use strict arg a
  r = self~coreAsk(a[1], "CFStringFindWithOptions", "rangeOfString:options:range:", .array~of(self~asOb(a[2], "CFStringFindWithOptions"), .OcV~new("ulong", self~convert(a[4], "ulong")), self~coreSpan(a[3], "CFStringFindWithOptions")))~v~cells
  if r["length"]~v = 0 then return self~bool(.false); if \self~isNull(a[5]) then self~store(self~pointed(a[5]), self~coreRange(r["location"]~v, r["length"]~v)); return self~bool(.true)
::constant codings "134217984=4 1536=1 513=5 1280=12 0=30 256=10 268435712=2415919360 335544576=2483028224 514=9"
::method k_CFStringGetSystemEncoding unguarded
  use strict arg a
  return .OcV~new("uint", 0)
::method k_CFStringConvertEncodingToNSStringEncoding unguarded
  use strict arg a
  e = self~convert(a[1], "uint"); do x over self~codings~makeArray(" "); parse var x c "=" n; if c = e then return .OcV~new("ulong", n); end; self~refuse("NOT_HERE", "the encoding" e "of Core Foundation")
::method k_CFStringConvertNSStringEncodingToEncoding unguarded
  use strict arg a
  e = self~convert(a[1], "ulong"); do x over self~codings~makeArray(" "); parse var x c "=" n; if n = e then return .OcV~new("uint", c); end; self~refuse("NOT_HERE", "the encoding" e "of Foundation as one of Core Foundation")
::method k_CFStringCreateWithBytes unguarded
  use strict arg a
  d = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", .array~of(a[2], a[3])); o = self~send(self~send(.OcV~new("#", self~classNamed("NSString")), "alloc", .array~new), "initWithData:encoding:", .array~of(d, self~k_CFStringConvertEncodingToNSStringEncoding(.array~of(a[4]))))~v
  if o \== .nil & self~arc then self~keep(o); return .OcV~new("^void", o)
::method k_CFStringCreateExternalRepresentation unguarded
  use strict arg a
  o = self~coreAsk(a[2], "CFStringCreateExternalRepresentation", "dataUsingEncoding:allowLossyConversion:", .array~of(self~k_CFStringConvertEncodingToNSStringEncoding(.array~of(a[3])), self~bool(self~convert(a[4], "uchar") \= 0)))~v; if o \== .nil then self~keep(o); return .OcV~new("^void", o)
::method k_CFArrayGetFirstIndexOfValue unguarded
  use strict arg a
  return self~coreIndex(self~coreAsk(a[1], "CFArrayGetFirstIndexOfValue", "indexOfObject:inRange:", .array~of(self~asOb(a[3], "CFArrayGetFirstIndexOfValue"), self~coreSpan(a[2], "CFArrayGetFirstIndexOfValue"))))
::method coreParts unguarded                               /* the objects of a range of an array */
  use strict arg x, span, who
  o = self~coreObject(x, who); s = self~coreSpan(span, who)~v~cells; i = s["location"]~v; n = s["length"]~v; if i + n > o~data~items then self~refuse("OUT_OF_BOUNDS", who "with the range" i || "," n || ", and there are" o~data~items || ": what happens then nobody says"); return o~data~section(i + 1, n)
::method coreSame unguarded
  use strict arg x, y
  return self~convert(self~send(.OcV~new("@", x), "isEqual:", .array~of(.OcV~new("@", y))), "bool") = 1
::method k_CFArrayGetLastIndexOfValue unguarded
  use strict arg a
  l = self~coreParts(a[1], a[2], "CFArrayGetLastIndexOfValue"); x = self~coreObject(a[3], "CFArrayGetLastIndexOfValue"); do i = l~items to 1 by -1; if self~coreSame(l[i], x) then return .OcV~new("long", a[2]~v~cells["location"]~v + i - 1); end; return .OcV~new("long", -1)
::method k_CFArrayGetCountOfValue unguarded
  use strict arg a
  l = self~coreParts(a[1], a[2], "CFArrayGetCountOfValue"); x = self~coreObject(a[3], "CFArrayGetCountOfValue"); n = 0; do y over l; if self~coreSame(y, x) then n = n + 1; end; return .OcV~new("long", n)
::method corePour unguarded                                /* objects into a C array of void * */
  use strict arg l, p, who
  if l~items = 0 then return self~void; q = self~convert(p, "^^void"); if q == .nil then self~refuse("NULL_POINTER", who "is given NULL"); if q~at + l~items - 1 > q~cells~items then self~refuse("OUT_OF_BOUNDS", who "writes" l~items "values into" q~cells[1]~name || ", which has room for" q~cells~items - q~at + 1)
  do i = 1 to l~items; self~store(q~cells[q~at + i - 1], .OcV~new("^void", l[i])); end; return self~void
::method k_CFArrayGetValues unguarded
  use strict arg a
  return self~corePour(self~coreParts(a[1], a[2], "CFArrayGetValues"), a[3], "CFArrayGetValues")
::method k_CFSetGetValues unguarded
  use strict arg a
  return self~corePour(self~send(self~asOb(a[1], "CFSetGetValues"), "allObjects", .array~new)~v~data~copy, a[2], "CFSetGetValues")
::method k_CFArrayAppendArray unguarded
  use strict arg a
  do x over self~coreParts(a[2], a[3], "CFArrayAppendArray"); self~coreAsk(a[1], "CFArrayAppendArray", "addObject:", .array~of(.OcV~new("@", x))); end; return self~void
::method k_CFArrayReplaceValues unguarded
  use strict arg a
  self~coreParts(a[1], a[2], "CFArrayReplaceValues"); l = self~coreList(a[3], a[4], "CFArrayReplaceValues"); s = self~coreSpan(a[2], "CFArrayReplaceValues"); self~coreAsk(a[1], "CFArrayReplaceValues", "removeObjectsInRange:", .array~of(s)); i = s~v~cells["location"]~v
  do x over l; self~coreAsk(a[1], "CFArrayReplaceValues", "insertObject:atIndex:", .array~of(.OcV~new("@", x), .OcV~new("ulong", i))); i = i + 1; end; return self~void
::method coreFn unguarded
  use strict arg f, t, who
  f = self~convert(f, t); if f~isA(.OcV) then f = f~v; if f == .nil then self~refuse("NULL_CALL", who "is given a function that is NULL"); return f
::method coreOrder unguarded
  use strict arg f, x, y, ctx
  if f~kind == "LIBRARY" then ctx = .OcV~new("ulong", 0); return self~convert(self~callFn(f, .array~of(.OcV~new("^void", x), .OcV~new("^void", y), ctx)), "long")
::method k_CFArraySortValues unguarded
  use strict arg a
  l = self~coreParts(a[1], a[2], "CFArraySortValues"); f = self~coreFn(a[3], "!long", "CFArraySortValues"); at = a[2]~v~cells["location"]~v; o = self~coreObject(a[1], "CFArraySortValues"); r = .array~new
  do x over l; i = r~items; do while i > 0; if self~coreOrder(f, r[i], x, a[4]) <= 0 then leave; i = i - 1; end; if i = 0 then r~insert(x, .nil); else r~insert(x, i); end
  do x over r; self~keep(x); end; do i = 1 to r~items; self~send(.OcV~new("@", o), "replaceObjectAtIndex:withObject:", .array~of(.OcV~new("ulong", at + i - 1), .OcV~new("@", r[i]))); end; do x over r; self~drop(x); end; return self~void
::method k_CFArrayBSearchValues unguarded
  use strict arg a
  l = self~coreParts(a[1], a[2], "CFArrayBSearchValues"); f = self~coreFn(a[4], "!long", "CFArrayBSearchValues"); x = self~coreObject(a[3], "CFArrayBSearchValues"); lo = 0; hi = l~items
  do while lo < hi; m = (lo + hi) % 2; if self~coreOrder(f, l[m + 1], x, a[5]) < 0 then lo = m + 1; else hi = m; end; return .OcV~new("long", a[2]~v~cells["location"]~v + lo)
::method k_CFArrayApplyFunction unguarded
  use strict arg a
  l = self~coreParts(a[1], a[2], "CFArrayApplyFunction"); f = self~coreFn(a[3], "!void", "CFArrayApplyFunction"); do x over l; self~callFn(f, .array~of(.OcV~new("^void", x), a[4])); end; return self~void
::method k_CFSetApplyFunction unguarded
  use strict arg a
  f = self~coreFn(a[2], "!void", "CFSetApplyFunction"); do x over self~send(self~asOb(a[1], "CFSetApplyFunction"), "allObjects", .array~new)~v~data~copy; self~callFn(f, .array~of(.OcV~new("^void", x), a[3])); end; return self~void
::method k_CFDictionaryApplyFunction unguarded
  use strict arg a
  f = self~coreFn(a[2], "!void", "CFDictionaryApplyFunction"); o = self~coreObject(a[1], "CFDictionaryApplyFunction"); if o~data~keys~items > 1 & \self~anyOrder then self~note("NO_ORDER", "an NSDictionary has no order: here its items come in the order they were put in, elsewhere they may not")
  k = o~data~keys~copy; v = o~data~values~copy; do i = 1 to k~items; self~callFn(f, .array~of(.OcV~new("^void", k[i]), .OcV~new("^void", v[i]), a[3])); end; return self~void
::method k_CFDictionaryContainsValue unguarded
  use strict arg a
  x = self~coreObject(a[2], "CFDictionaryContainsValue"); do y over self~coreObject(a[1], "CFDictionaryContainsValue")~data~values; if self~coreSame(y, x) then return self~bool(.true); end; return self~bool(.false)
::method k_CFDictionaryReplaceValue unguarded              /* only where the key is there */
  use strict arg a
  if self~coreHas(a, "CFDictionaryReplaceValue") \== .nil then self~coreSend(self~coreFind("CFDictionarySetValue"), a); return self~void
::method k_CFURLCreateWithString unguarded
  use strict arg a
  if self~isNull(a[3]) then return self~coreClass("NSURL", "URLWithString:", .array~of(self~asOb(a[2], "CFURLCreateWithString"))); return self~coreClass("NSURL", "URLWithString:relativeToURL:", .array~of(self~asOb(a[2], "CFURLCreateWithString"), self~asOb(a[3], "CFURLCreateWithString")))
::method k_CFURLCreateWithFileSystemPath unguarded
  use strict arg a
  if self~convert(a[3], "long") \= 0 then self~refuse("NOT_HERE", "CFURLCreateWithFileSystemPath with a style other than kCFURLPOSIXPathStyle"); return self~coreClass("NSURL", "fileURLWithPath:isDirectory:", .array~of(self~asOb(a[2], "CFURLCreateWithFileSystemPath"), self~bool(self~convert(a[4], "uchar") \= 0)))
::method k_CFURLCopyFileSystemPath unguarded
  use strict arg a
  o = self~coreAsk(a[1], "CFURLCopyFileSystemPath", "path")~v; if o \== .nil then self~keep(o); return .OcV~new("^void", o)
::method k_CFNumberGetType unguarded
  use strict arg a
  t = self~coreObject(a[1], "CFNumberGetType")~data~t; k = wordpos(t, "bool char uchar short ushort int uint long ulong float double"); return .OcV~new("long", word("1 1 2 2 3 3 4 4 4 5 6", max(k, 1)))
::method k_CFNumberIsFloatType unguarded
  use strict arg a
  return self~bool(wordpos(self~coreObject(a[1], "CFNumberIsFloatType")~data~t, "float double") > 0)
::method k_CFDateCompare unguarded
  use strict arg a
  return .OcV~new("long", self~convert(self~coreAsk(a[1], "CFDateCompare", "compare:", .array~of(self~asOb(a[2], "CFDateCompare"))), "long"))
::method k_CFDataGetBytes unguarded
  use strict arg a
  self~coreAsk(a[1], "CFDataGetBytes", "getBytes:range:", .array~of(a[3], self~coreSpan(a[2], "CFDataGetBytes"))); return self~void
::method k_CFDataSetLength unguarded
  use strict arg a
  self~coreAsk(a[1], "CFDataSetLength", "setLength:", .array~of(a[2])); return self~void
::method k_CFDataIncreaseLength unguarded
  use strict arg a
  self~coreAsk(a[1], "CFDataIncreaseLength", "increaseLengthBy:", .array~of(a[2])); return self~void
::method k_CFDataDeleteBytes unguarded
  use strict arg a
  self~coreAsk(a[1], "CFDataDeleteBytes", "replaceBytesInRange:withBytes:length:", .array~of(self~coreSpan(a[2], "CFDataDeleteBytes"), .OcV~new("^void", .nil), .OcV~new("ulong", 0))); return self~void
::method k_CFErrorCreate unguarded
  use strict arg a
  u = .OcV~new("@", .nil); if \self~isNull(a[4]) then u = self~asOb(a[4], "CFErrorCreate"); return self~coreClass("NSError", "errorWithDomain:code:userInfo:", .array~of(self~asOb(a[2], "CFErrorCreate"), a[3], u))
::method k_CFErrorGetCode unguarded
  use strict arg a
  return .OcV~new("long", self~convert(self~coreAsk(a[1], "CFErrorGetCode", "code"), "long"))
::method k_CFErrorGetDomain unguarded
  use strict arg a
  return .OcV~new("^void", self~coreAsk(a[1], "CFErrorGetDomain", "domain")~v)
::method k_CFErrorCopyDescription unguarded
  use strict arg a
  o = self~coreAsk(a[1], "CFErrorCopyDescription", "localizedDescription")~v; self~keep(o); return .OcV~new("^void", o)
::method k_CFErrorCopyUserInfo unguarded
  use strict arg a
  o = self~coreAsk(a[1], "CFErrorCopyUserInfo", "userInfo")~v; if o \== .nil then self~keep(o); return .OcV~new("^void", o)
::method k_CFCharacterSetGetPredefined unguarded
  use strict arg a
  n = self~convert(a[1], "long"); s = word("controlCharacterSet whitespaceCharacterSet whitespaceAndNewlineCharacterSet decimalDigitCharacterSet letterCharacterSet lowercaseLetterCharacterSet uppercaseLetterCharacterSet nonBaseCharacterSet decomposableCharacterSet alphanumericCharacterSet punctuationCharacterSet illegalCharacterSet capitalizedLetterCharacterSet symbolCharacterSet newlineCharacterSet", max(n, 0)); if s == "" then self~refuse("ARGUMENTS", "CFCharacterSetGetPredefined with" n)
  return self~coreClass("NSCharacterSet", s, .array~new, .false)
::method k_CFCharacterSetCreateWithCharactersInString unguarded
  use strict arg a
  return self~coreClass("NSCharacterSet", "characterSetWithCharactersInString:", .array~of(self~asOb(a[2], "CFCharacterSetCreateWithCharactersInString")))
::method k_CFCharacterSetIsCharacterMember unguarded
  use strict arg a
  return self~coreAsk(a[1], "CFCharacterSetIsCharacterMember", "characterIsMember:", .array~of(a[2]))
::method k_CFLocaleCopyCurrent unguarded
  use strict arg a
  return self~coreClass("NSLocale", "currentLocale", .array~new)
::method k_CFLocaleGetIdentifier unguarded
  use strict arg a
  return .OcV~new("^void", self~coreAsk(a[1], "CFLocaleGetIdentifier", "localeIdentifier")~v)
::method k_CFBundleGetMainBundle unguarded
  use strict arg a
  return self~coreClass("NSBundle", "mainBundle", .array~new, .false)
::method k_CFTimeZoneCopySystem unguarded
  use strict arg a
  return self~coreClass("NSTimeZone", "systemTimeZone", .array~new)
::constant coreFigures "kCFCharacterSetControl=1 kCFCharacterSetWhitespace=2 kCFCharacterSetWhitespaceAndNewline=3 kCFCharacterSetDecimalDigit=4 kCFCharacterSetLetter=5 kCFCharacterSetLowercaseLetter=6 kCFCharacterSetUppercaseLetter=7 kCFCharacterSetNonBase=8 kCFCharacterSetDecomposable=9 kCFCharacterSetAlphaNumeric=10 kCFCharacterSetPunctuation=11 kCFCharacterSetIllegal=12 kCFCharacterSetCapitalizedLetter=13 kCFCharacterSetSymbol=14 kCFCharacterSetNewline=15 kCFURLPOSIXPathStyle=0 kCFStringEncodingUTF8=134217984 kCFStringEncodingASCII=1536 kCFStringEncodingISOLatin1=513 kCFStringEncodingWindowsLatin1=1280 kCFStringEncodingMacRoman=0 kCFStringEncodingUnicode=256 kCFStringEncodingUTF16=256 kCFNotFound=-1 kCFCompareLessThan=-1 kCFCompareEqualTo=0 kCFCompareGreaterThan=1 kCFCompareCaseInsensitive=1 kCFCompareBackwards=4 kCFCompareAnchored=8 kCFCompareNumerically=64 kCFNumberSInt8Type=1 kCFNumberSInt16Type=2 kCFNumberSInt32Type=3 kCFNumberSInt64Type=4 kCFNumberFloat32Type=5 kCFNumberFloat64Type=6 kCFNumberCharType=7 kCFNumberShortType=8 kCFNumberIntType=9 kCFNumberLongType=10 kCFNumberLongLongType=11 kCFNumberFloatType=12 kCFNumberDoubleType=13 kCFNumberCFIndexType=14 kCFNumberNSIntegerType=15 kCFNumberCGFloatType=16"

/* ---- nil where something is wanted. What a Mac does is known for these: T throws, R is refused, K is a key of key-value coding,
   Z answers nothing, A and S go on as with an empty array or set (their count is asked, and nil answers 0). The number
   says which argument. For the rest nothing is promised: see NIL_ARGUMENT where a run ends ---- */
::constant nilWays "-NSCharacterSet_isSupersetOfSet:=R1 +NSExpression_expressionForKeyPath:=R1 +NSExpression_expressionForVariable:=R1 +NSExpression_expressionForFunction:selectorName:arguments:=R1 +NSExpression_expressionForSubquery:usingIteratorVariable:predicate:=R1 +NSComparisonPredicate_predicateWithLeftExpression:rightExpression:modifier:type:options:=R1 -NSComparisonPredicate_initWithLeftExpression:rightExpression:modifier:type:options:=R1 +NSCompoundPredicate_notPredicateWithSubpredicate:=R1 +NSURLQueryItem_queryItemWithName:value:=R1 -NSURLQueryItem_initWithName:value:=R1 +NSSortDescriptor_sortDescriptorWithKey:ascending:selector:=R3 -NSSortDescriptor_initWithKey:ascending:selector:=R3 -NSArray_objectsAtIndexes:=T1 -NSOrderedSet_objectsAtIndexes:=T1 -NSMutableArray_removeObjectsAtIndexes:=T1 -NSMutableArray_replaceObjectsAtIndexes:withObjects:=T1 -NSMutableOrderedSet_removeObjectsAtIndexes:=T1 -NSArray_enumerateObjectsAtIndexes:options:usingBlock:=T1 -NSDate_compare:=T1 +NSURL_fileURLWithPath:=T1 +NSURL_fileURLWithPath:isDirectory:=T1 +NSURL_fileURLWithPath:relativeToURL:=T1 -NSMutableAttributedString_appendAttributedString:=T1 -NSMutableAttributedString_insertAttributedString:atIndex:=T1 -NSMutableArray_insertObjects:atIndexes:=T2 -NSMutableOrderedSet_insertObjects:atIndexes:=T2 -NSMutableAttributedString_replaceCharactersInRange:withAttributedString:=T2 -NSObject_valueForKey:=K1 -NSObject_setValue:forKey:=K2 -NSCountedSet_countForObject:=Z1 -NSObject_respondsToSelector:=Z1 +NSObject_respondsToSelector:=Z1 +NSObject_instancesRespondToSelector:=Z1 -NSFileManager_fileExistsAtPath:isDirectory:=Z1 -NSFileManager_isExecutableFileAtPath:=Z1 -NSUserDefaults_objectForKey:=Z1 -NSUserDefaults_arrayForKey:=Z1 -NSUserDefaults_boolForKey:=Z1 -NSUserDefaults_dataForKey:=Z1 -NSUserDefaults_dictionaryForKey:=Z1 -NSUserDefaults_doubleForKey:=Z1 -NSUserDefaults_floatForKey:=Z1 -NSUserDefaults_integerForKey:=Z1 -NSUserDefaults_stringArrayForKey:=Z1 -NSUserDefaults_stringForKey:=Z1 -NSUserDefaults_URLForKey:=Z1 -NSCountedSet_initWithArray:=A1 +NSOrderedSet_orderedSetWithArray:=A1 -NSMutableOrderedSet_addObjectsFromArray:=A1 -NSSet_setByAddingObjectsFromArray:=A1 -NSMutableArray_setArray:=A1 -NSArray_sortedArrayUsingDescriptors:=A1 -NSMutableArray_sortUsingDescriptors:=A1 -NSMutableDictionary_removeObjectsForKeys:=A1 -NSObject_dictionaryWithValuesForKeys:=A1 -NSArray_firstObjectCommonWithArray:=A1 -NSOperationQueue_addOperations:waitUntilFinished:=A1 -NSDictionary_objectsForKeys:notFoundMarker:=A1 -NSCountedSet_initWithSet:=S1 -NSSet_setByAddingObjectsFromSet:=S1"
/* who has an allocWithZone: of his own is asked there by +alloc too; and who gets here from there wants the real thing */
::method zoned private unguarded
  use strict arg c
  do while c \== .nil; if c~builtin then return .false; if c~cmeth~hasIndex("allocWithZone:") then return .true; c = c~up; end; return .false
::method xc_nsobject_allocWithZone_ unguarded
  use strict arg c, args
  if c~builtin then return self~send(.OcV~new("#", c), "alloc", .array~new); return self~xc_nsobject_alloc(c, .array~new)
::method callNative unguarded
  use strict arg cls, sel, r, args, ofClass
  if ofClass & sel == "alloc" then if cls == "NSObject" then if self~zoned(r~v) then return self~send(r, "allocWithZone:", .array~of(.OcV~new("@NSZone", .nil)))
  if ofClass then if r~v~name~left(9) == "NSMutable" then if cls == "NS" || r~v~name~substr(10) then do      /* a mutable class makes mutable ones, whoever wrote the method */
    v = self~callAsked(cls, sel, r, args, .true); if v~v~isA(.OcObject) then if v~v~cls~name == cls then do; v = self~send(v, "mutableCopy", .array~new); if \self~arc then self~later(v~v); end; return v
  end
  return self~callAsked(cls, sel, r, args, ofClass)
::method callOn private unguarded
  use strict arg cls, sel, r, args, ofClass
  return self~callNative:super(cls, sel, r, args, ofClass)
/* ---- an argument of another class than the header names: on a Mac it is asked for what it cannot do. The letters stand
   for the classes of Foundation, - for anything ---- */
::constant wantNames "G NSExpression expressionType N NSUnit symbol Z NSTimeZone secondsFromGMT S NSString length A NSArray objectAtIndex: D NSDictionary objectForKey: E NSSet member: B NSData bytes T NSDate timeIntervalSinceReferenceDate C NSCharacterSet characterIsMember: X NSIndexSet firstIndex U NSURL absoluteURL O NSOrderedSet objectAtIndex: P NSPredicate evaluateWithObject: R NSAttributedString string I NSIndexPath indexAtPosition: V NSUUID UUIDString F NSDateComponents year H NSHashTable member: Q NSOperation isFinished"
::constant wanted "isEqualToString:=s isEqualToArray:=a isEqualToDictionary:=d isEqualToSet:=e isEqualToData:=b isEqualToDate:=t setArray:=A firstObjectCommonWithArray:=A initWithDictionary:copyItems:=D- initWithDictionary:=D initWithObjects:forKeys:=AA dictionaryWithObjects:forKeys:=AA replaceObjectsInRange:withObjectsFromArray:=-A objectsForKeys:notFoundMarker:=A- setAllHTTPHeaderFields:=D errorWithDomain:code:userInfo:=S-D initWithDomain:code:userInfo:=S-D predicateWithLeftExpression:rightExpression:modifier:type:options:=GG--- initWithLeftExpression:rightExpression:modifier:type:options:=GG--- initWithDoubleValue:unit:=-N measurementByConvertingToUnit:=N canBeConvertedToUnit:=N setStartDate:=T setEndDate:=T setFireDate:=T setDefaultTimeZone:=Z setTimeZone:=Z setQueryItems:=A JSONObjectWithData:options:error:=B-- URLByAppendingPathComponent:=S URLByAppendingPathComponent:isDirectory:=S- URLByAppendingPathExtension:=S URLForDirectory:inDomain:appropriateForURL:create:error:=--U-- URLForResource:withExtension:=SS URLRelativeToURL:=U URLWithString:=S abbreviationForDate:=T addAttribute:value:range:=S-- addAttributes:range:=D- addCharactersInString:=S addDependency:=Q addIndexes:=X addOperation:=Q addOperations:waitUntilFinished:=A- addTimer:forMode:=-S addValue:forHTTPHeaderField:=SS andPredicateWithSubpredicates:=A appendAttributedString:=R appendData:=B appendFormat:=S appendString:=S archiveRootObject:toFile:=-S arrayForKey:=S arrayWithContentsOfFile:=S arrayWithContentsOfURL:=U attribute:atIndex:effectiveRange:=S-- attribute:atIndex:longestEffectiveRange:inRange:=S--- attributedStringForObjectValue:withDefaultAttributes:=-D attributesOfItemAtPath:error:=S- automaticallyNotifiesObserversForKey:=S boolForKey:=S bundleWithPath:=S calendarWithIdentifier:=S canonicalLocaleIdentifierFromString:=S caseInsensitiveCompare:=S changeCurrentDirectoryPath:=S characterSetWithCharactersInString:=S classForClassName:=S commonPrefixWithString:options:=S- compare:options:=S- compare:options:range:=S-- compare:options:range:locale:=S--- component:fromDate:=-T components:fromDate:=-T components:fromDate:toDate:options:=-TT- componentsJoinedByString:=S componentsSeparatedByCharactersInSet:=C componentsSeparatedByString:=S componentsWithString:=S componentsWithURL:resolvingAgainstBaseURL:=U- containsDate:=T containsIndexes:=X containsString:=S containsValueForKey:=S contentsAtPath:=S contentsEqualAtPath:andPath:=SS contentsOfDirectoryAtPath:error:=S- contentsOfDirectoryAtURL:includingPropertiesForKeys:options:error:=UA-- copyItemAtPath:toPath:error:=SS- copyItemAtURL:toURL:error:=UU- createDirectoryAtPath:withIntermediateDirectories:attributes:error:=S--- createDirectoryAtURL:withIntermediateDirectories:attributes:error:=U--- createFileAtPath:contents:attributes:=SB- createSymbolicLinkAtPath:withDestinationPath:error:=SS- dataForKey:=S dataWithContentsOfFile:=S dataWithContentsOfFile:options:error:=S-- dataWithContentsOfURL:=U dataWithContentsOfURL:options:error:=U-- dataWithData:=B dateByAddingComponents:toDate:options:=FT- dateFormatFromTemplate:options:locale:=S-- dateFromComponents:=F dateFromString:=S dateWithTimeInterval:sinceDate:=-T daylightSavingTimeOffsetForDate:=T decimalNumberWithString:=S decimalNumberWithString:locale:=S- dictionaryForKey:=S dictionaryWithContentsOfFile:=S dictionaryWithContentsOfURL:=U dictionaryWithDictionary:=D dictionaryWithValuesForKeys:=A didChange:valuesAtIndexes:forKey:=-XS didChangeValueForKey:=S didChangeValueForKey:withSetMutation:usingObjects:=S-E displayNameAtPath:=S doubleForKey:=S earlierDate:=T enqueueNotification:postingStyle:coalesceMask:forModes:=---A enumerateMatchesInString:options:range:usingBlock:=S--- enumerateObjectsAtIndexes:options:usingBlock:=X-- enumeratorAtPath:=S enumeratorAtURL:includingPropertiesForKeys:options:errorHandler:=UA-- escapedPatternForString:=S expressionForAggregate:=A expressionForFunction:arguments:=SA expressionForFunction:selectorName:arguments:=-SA expressionForKeyPath:=S expressionForSubquery:usingIteratorVariable:predicate:=-S- expressionForVariable:=S expressionValueWithObject:context:=-D expressionWithFormat:=S expressionWithFormat:argumentArray:=SA fileExistsAtPath:=S fileExistsAtPath:isDirectory:=S- fileHandleForReadingAtPath:=S fileHandleForReadingFromURL:error:=U- fileHandleForUpdatingAtPath:=S fileHandleForUpdatingURL:error:=U- fileHandleForWritingAtPath:=S fileHandleForWritingToURL:error:=U- fileURLWithPath:=S fileURLWithPath:isDirectory:=S- fileURLWithPathComponents:=A filterUsingPredicate:=P filteredArrayUsingPredicate:=P filteredOrderedSetUsingPredicate:=P filteredSetUsingPredicate:=P firstMatchInString:options:range:=S-- floatForKey:=S formIntersectionWithCharacterSet:=C formUnionWithCharacterSet:=C getEra:year:month:day:fromDate:=----T getHour:minute:second:nanosecond:fromDate:=----T getObjectValue:forString:errorDescription:=-S- hasPrefix:=S hasSuffix:=S indexOfObjectAtIndexes:options:passingTest:=X-- indexesOfObjectsAtIndexes:options:passingTest:=X-- initFileURLWithPath:=S initForReadingWithData:=B initForWritingWithMutableData:=B initToFileAtPath:append:=S- initWithAttributedString:=R initWithBase64EncodedData:options:=B- initWithBase64EncodedString:options:=S- initWithCalendarIdentifier:=S initWithContentsOfFile:=S initWithContentsOfFile:encoding:error:=S-- initWithContentsOfFile:options:error:=S-- initWithContentsOfFile:usedEncoding:error:=S-- initWithContentsOfURL:=U initWithContentsOfURL:encoding:error:=U-- initWithContentsOfURL:options:error:=U-- initWithData:=B initWithData:encoding:=B- initWithFileAtPath:=S initWithFormat:=S initWithFormat:arguments:=S- initWithFormat:locale:=S- initWithFormat:locale:arguments:=S-- initWithIndexSet:=X initWithLocaleIdentifier:=S initWithPattern:options:error:=S-- initWithScheme:host:path:=S-S initWithStartDate:duration:=T- initWithStartDate:endDate:=TT initWithString:=S initWithString:attributes:=S- initWithString:locale:=S- initWithSymbol:=S initWithSymbol:converter:=S- initWithTimeInterval:sinceDate:=-T initWithType:subpredicates:=-A initWithURL:=U initWithURL:cachePolicy:timeoutInterval:=U-- initWithURL:resolvingAgainstBaseURL:=U- initWithUUIDString:=S inputStreamWithData:=B inputStreamWithFileAtPath:=S inputStreamWithURL:=U insertAttributedString:atIndex:=R- insertObjects:atIndexes:=-X insertString:atIndex:=S- integerForKey:=S intersectsOrderedSet:=O isDaylightSavingTimeForDate:=T isDeletableFileAtPath:=S isExecutableFileAtPath:=S isLike:=S isPartialStringValid:newEditingString:errorDescription:=S-- isReadableFileAtPath:=S isSubsetOfOrderedSet:=O isSupersetOfSet:=C isWritableFileAtPath:=S keyPathsForValuesAffectingValueForKey:=S laterDate:=T localeWithLocaleIdentifier:=S localizedCaseInsensitiveCompare:=S localizedCompare:=S localizedScannerWithString:=S localizedStandardCompare:=S localizedStringForDate:relativeToDate:=TT localizedStringForKey:value:table:=SSS localizedStringFromDate:dateStyle:timeStyle:=T-- localizedStringFromDateComponents:unitsStyle:=F- localizedStringWithFormat:=S lockBeforeDate:=T matchesInString:options:range:=S-- moveItemAtPath:toPath:error:=SS- moveItemAtURL:toURL:error:=UU- moveObjectsAtIndexes:toIndex:=X- mutableArrayValueForKey:=S mutableArrayValueForKeyPath:=S mutableSetValueForKey:=S mutableSetValueForKeyPath:=S nextDaylightSavingTimeTransitionAfterDate:=T notPredicateWithSubpredicate:=P numberFromString:=S numberOfMatchesInString:options:range:=S-- objectForInfoDictionaryKey:=S objectsAtIndexes:=X observeValueForKeyPath:ofObject:change:context:=S-D- orPredicateWithSubpredicates:=A ordinalityOfUnit:inUnit:forDate:=--T outputStreamToFileAtPath:append:=S- pathForResource:ofType:=SS pathWithComponents:=A performSelector:target:argument:order:modes:=----A performSelector:withObject:afterDelay:inModes:=---A predicateWithFormat:=S predicateWithFormat:argumentArray:=SA predicateWithFormat:arguments:=S- propertyForKey:=S propertyListFromData:mutabilityOption:format:errorDescription:=B--- propertyListWithData:options:format:error:=B--- rangeOfCharacterFromSet:=C rangeOfCharacterFromSet:options:=C- rangeOfCharacterFromSet:options:range:=C-- rangeOfData:options:range:=B-- rangeOfFirstMatchInString:options:range:=S-- rangeOfString:=S rangeOfString:options:=S- rangeOfString:options:range:=S-- rangeOfString:options:range:locale:=S--- rangeOfUnit:inUnit:forDate:=--T rangeOfUnit:startDate:interval:forDate:=---T registerDefaults:=D regularExpressionWithPattern:options:error:=S-- removeAttribute:range:=S- removeCharactersInString:=S removeDependency:=Q removeFromRunLoop:forMode:=-S removeIndexes:=X removeItemAtPath:error:=S- removeItemAtURL:error:=U- removeObjectsAtIndexes:=X replaceCharactersInRange:withAttributedString:=-R replaceCharactersInRange:withString:=-S replaceMatchesInString:options:range:withTemplate:=S--S replaceObjectsAtIndexes:withObjects:=X- replaceOccurrencesOfString:withString:options:range:=SS-- replacementStringForResult:inString:offset:template:=-S-S requestWithURL:=U requestWithURL:cachePolicy:timeoutInterval:=U-- runMode:beforeDate:=ST runUntilDate:=T scanCharactersFromSet:intoString:=C- scanString:intoString:=S- scanUpToCharactersFromSet:intoString:=C- scanUpToString:intoString:=S- scannerWithString:=S secondsFromGMTForDate:=T setAttributedString:=R setAttributes:range:=D- setBool:forKey:=-S setClass:forClassName:=-S setClassName:forClass:=S- setData:=B setDouble:forKey:=-S setFloat:forKey:=-S setInteger:forKey:=-S setProperty:forKey:=-S setString:=S setValueTransformer:forName:=-S setValuesForKeysWithDictionary:=D sleepUntilDate:=T sortUsingDescriptors:=A sortedArrayUsingDescriptors:=A stringArrayForKey:=S stringByAddingPercentEncodingWithAllowedCharacters:=C stringByAppendingFormat:=S stringByAppendingPathComponent:=S stringByAppendingPathExtension:=S stringByAppendingString:=S stringByPaddingToLength:withString:startingAtIndex:=-S- stringByReplacingCharactersInRange:withString:=-S stringByReplacingMatchesInString:options:range:withTemplate:=S--S stringByReplacingOccurrencesOfString:withString:=SS stringByReplacingOccurrencesOfString:withString:options:range:=SS-- stringByTrimmingCharactersInSet:=C stringForKey:=S stringFromDate:=T stringFromDate:timeZone:formatOptions:=T-- stringFromDate:toDate:=TT stringFromDateComponents:=F stringWithContentsOfFile:=S stringWithContentsOfFile:encoding:error:=S-- stringWithContentsOfFile:usedEncoding:error:=S-- stringWithContentsOfURL:encoding:error:=U-- stringWithContentsOfURL:usedEncoding:error:=U-- stringWithFormat:=S stringWithString:=S stringsByAppendingPaths:=A subpathsAtPath:=S timeIntervalSinceDate:=T timeZoneWithAbbreviation:=S timeZoneWithName:=S unarchiveObjectWithData:=B unarchiveObjectWithFile:=S unarchivedArrayOfObjectsOfClass:fromData:error:=-B- unarchivedArrayOfObjectsOfClasses:fromData:error:=-B- unarchivedDictionaryWithKeysOfClass:objectsOfClass:fromData:error:=--B- unarchivedDictionaryWithKeysOfClasses:objectsOfClasses:fromData:error:=--B- unarchivedObjectOfClass:fromData:error:=-B- unarchivedObjectOfClasses:fromData:error:=-B- validateValue:forKey:error:=-S- validateValue:forKeyPath:error:=-S- valueForHTTPHeaderField:=S valueForKey:=S valueForKeyPath:=S valueForUndefinedKey:=S valueTransformerForName:=S waitUntilDate:=T willChange:valuesAtIndexes:forKey:=-XS willChangeValueForKey:=S willChangeValueForKey:withSetMutation:usingObjects:=S-E writeData:=B writeData:error:=B- writeToFile:atomically:=S- writeToFile:atomically:encoding:error:=S--- writeToFile:options:error:=S-- writeToURL:atomically:=U- writeToURL:atomically:encoding:error:=U--- writeToURL:options:error:=U-- NSDate_compare:=T NSIndexPath_compare:=I NSString_compare:=S NSUUID_compare:=V NSUserDefaults_objectForKey:=S NSUserDefaults_removeObjectForKey:=S NSUserDefaults_setObject:forKey:=-S arrayWithArray:=A initWithArray:=A initWithArray:copyItems:=A- addObjectsFromArray:=A arrayByAddingObjectsFromArray:=A setWithArray:=A orderedSetWithArray:=A setWithSet:=E initWithSet:=E unionSet:=E minusSet:=E intersectSet:=E isSubsetOfSet:=E intersectsSet:=E setByAddingObjectsFromSet:=E setByAddingObjectsFromArray:=A addEntriesFromDictionary:=D removeObjectsInArray:=A removeObjectsForKeys:=A URLWithString:relativeToURL:=SU initWithString:relativeToURL:=SU fileURLWithPath:relativeToURL:=SU predicateWithLeftExpression:rightExpression:customSelector:=GG- initWithLeftExpression:rightExpression:customSelector:=GG-"
::method wantsOf private unguarded
  expose wants
  use strict arg cls, sel
  if \var("wants") then do; wants = .stringTable~new; do w over self~wanted~makeArray(" "); p = w~lastPos("="); wants[w~left(p - 1)] = w~substr(p + 1); end; end
  w = wants[sel]; if w == .nil then return wants[cls || "_" || sel]; return w
::method thenNo private unguarded                          /* small letter: compared, and unlike: no reason to throw is known */
  use strict arg c
  if c == c~upper then return ""; return ": here the answer is NO; a Mac may also throw"
::method rightClasses private unguarded
  use strict arg cls, sel, args, w
  do i = 1 to min(w~length, args~items)
    c = w~subchar(i); if c == "-" then iterate; o = args[i]~v
    if o~isA(.OcClass) then nop; else do; if \o~isA(.OcObject) then iterate; if \o~cls~builtin | o~cls~name == "NSProxy" then iterate; end
    k = self~wantNames~wordpos(c~upper); n = self~wantNames~word(k + 1); if o~isA(.OcObject) then if self~kindOf(o, n) then iterate
    said = self~article(self~shownName(o)); if o~isA(.OcClass) then said = "the class" o~name
    self~note("WRONG_CLASS", sel "wants" self~article(n) "and is given" said || self~thenNo(c)); if c \== c~upper then iterate
    p = self~wantNames~word(k + 2); sign = "-"; if o~isA(.OcClass) then sign = "+"
    if sign == "-" then if self~finds2(o~cls, p) then self~throwNew("NSInvalidArgumentException", "*** -[" || cls sel || "]: the argument is not" self~article(n))
    self~throwNew("NSInvalidArgumentException", sign || "[" || self~shownName(o) p || "]: unrecognized selector sent to" self~word(sign == "+"))
  end
::method callAsked private unguarded
  expose ways
  use strict arg cls, sel, r, args, ofClass
  if args~items = 0 then return self~callOn(cls, sel, r, args, ofClass)
  w = self~wantsOf(cls, sel); if w \== .nil then self~rightClasses(cls, sel, args, w)
  none = 0; do i = 1 to args~items; if args[i]~v == .nil then do; none = i; leave; end; end
  if none = 0 then return self~callOn(cls, sel, r, args, ofClass)
  if \var("ways") then do; ways = .stringTable~new; do w over self~nilWays~makeArray(" "); parse var w n "=" x; ways[n] = x; end; end
  k = "-"; if ofClass then k = "+"; w = ways[k || cls || "_" || sel]; if w == .nil then return self~callOn(cls, sel, r, args, ofClass)
  i = w~right(1); if args[i]~v \== .nil then return self~callOn(cls, sel, r, args, ofClass)
  who = "***" k || "[" || self~shownName(r~v) sel || "]:"
  select case w~left(1)
    when "R" then self~refuse("NIL_ARGUMENT", "argument" i "of" who~substr(5)~strip("T", ":") "is nil: Apple's header does not allow it, and what a Mac does then is not known here")
    when "T" then self~throwNew("NSInvalidArgumentException", who "nil argument")
    when "K" then do; m = "attempt to retrieve a value for a nil key"; if i = 2 then m = "attempt to set a value for a nil key"; self~throwNew("NSInvalidArgumentException", who m); end
    when "Z" then do; t = self~nativeAnswer(sel); if t == "" | t == .nil then t = "@"; if t == "bool" then return self~bool(.false); if self~number(t) then return .OcV~new(t, 0); return .OcV~new(t, .nil); end
    when "A" then do; a = args~copy; a[i] = self~arr(.array~new); return self~callOn(cls, sel, r, a, ofClass); end
    otherwise do; a = args~copy; a[i] = self~send(.OcV~new("#", self~classNamed("NSSet")), "set", .array~new); return self~callOn(cls, sel, r, a, ofClass); end
  end
