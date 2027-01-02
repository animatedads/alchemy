/* OcOwn.cls -- classes of one's own under the collections and NSString, key
 *  paths with dots for observers, and a few methods of the library.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-26.
 *
 *  Such a class writes the few methods Apple names (count, objectAtIndex:
 *  and so on) and inherits the rest. Before one of the rest is carried out,
 *  its items are asked for through those few; what it changes goes back
 *  through them too.
 */
::requires "OcLang.cls"
::options digits 60

::class OcOwn public subclass OcLang
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::attribute clustered unguarded                            /* is there such a class? */

::constant OI_NSNumber "objCType getValue:"
::constant OC_NSArray "arrayWithObjects:count:"
::constant OI_NSArray "initWithObjects:count: getObjects:range: getObjects: copyWithZone: mutableCopyWithZone:"
::constant OC_NSSet "setWithObjects:count:"
::constant OI_NSSet "copyWithZone: mutableCopyWithZone:"
::constant OC_NSDictionary "dictionaryWithObjects:forKeys:count:"
::constant OI_NSDictionary "copyWithZone: mutableCopyWithZone:"
::constant OI_NSString "copyWithZone: mutableCopyWithZone:"
::constant OI_NSData "copyWithZone: mutableCopyWithZone:"
::constant OI_NSDate "copyWithZone: initWithTimeIntervalSince1970: initWithTimeIntervalSinceNow: initWithTimeIntervalSinceReferenceDate: initWithTimeInterval:sinceDate:"
::constant OC_NSDate "dateWithTimeIntervalSinceReferenceDate: dateWithTimeInterval:sinceDate: timeIntervalSinceReferenceDate"
::constant OI_NSObject "forwardingTargetForSelector:"
::constant OI_NSError "copyWithZone: localizedFailureReason localizedRecoverySuggestion localizedRecoveryOptions helpAnchor"
::constant OI_NSException "callStackSymbols callStackReturnAddresses"
::constant OI_NSBundle "resourcePath executablePath resourceURL bundleURL"
::constant OC_NSBundle "bundleWithPath:"
::constant OI_NSNotification "initWithName:object:userInfo:"
::constant OC_NSAutoreleasePool "addObject:"
::constant OI_NSCharacterSet "mutableCopy isSupersetOfSet: longCharacterIsMember:"
::constant OI_NSMutableCharacterSet "addCharactersInString: removeCharactersInString: addCharactersInRange: removeCharactersInRange: formUnionWithCharacterSet: formIntersectionWithCharacterSet: invert init"
::method openMore unguarded
  expose numbers
  drop numbers; self~clustered = .false; self~openMore:super
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "OI_"; if ofClass then k = "OC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  if \ofClass & cls == "NSNumber" then l~append("copyWithZone:")
  return l
/* what the library's methods answer where it is no object, from the headers: typeof, _Generic and a message to nil ask */
::constant answerMore "addCharactersInString:=void removeCharactersInString:=void addCharactersInRange:=void removeCharactersInRange:=void formUnionWithCharacterSet:=void formIntersectionWithCharacterSet:=void invert=void isSupersetOfSet:=bool longCharacterIsMember:=bool class=# superclass=# completionBlock=?void bytes=^void pointerValue=^void ascending=bool canBeConvertedToEncoding:=bool conformsToProtocol:=bool containsIndexesInRange:=bool copyItemAtPath:toPath:error:=bool createDirectoryAtPath:withIntermediateDirectories:attributes:error:=bool createFileAtPath:contents:attributes:=bool evaluateWithObject:=bool fileExistsAtPath:isDirectory:=bool instancesRespondToSelector:=bool intersectsSet:=bool isDate:inSameDayAsDate:=bool isEqualToData:=bool isEqualToDate:=bool isEqualToDictionary:=bool isEqualToIndexSet:=bool isEqualToSet:=bool isEqualToValue:=bool isMemberOfClass:=bool isReadableFileAtPath:=bool isSubclassOfClass:=bool isSubsetOfSet:=bool isValidJSONObject:=bool isWritableFileAtPath:=bool moveItemAtPath:toPath:error:=bool removeItemAtPath:error:=bool resolveInstanceMethod:=bool scanCharactersFromSet:intoString:=bool scanFloat:=bool scanHexInt:=bool scanLongLong:=bool scanString:intoString:=bool scanUpToCharactersFromSet:intoString:=bool scanUpToString:intoString:=bool synchronize=bool writeToFile:atomically:encoding:error:=bool writeToFile:options:error:=bool charValue=char timeIntervalSince1970=double timeIntervalSinceDate:=double timeIntervalSinceNow=double timeIntervalSinceReferenceDate=double processIdentifier=int caseInsensitiveCompare:=long compare:options:=long component:fromDate:=long localizedCaseInsensitiveCompare:=long localizedCompare:=long localizedStandardCompare:=long maxConcurrentOperationCount=long weekOfYear=long shortValue=short unsignedIntValue=uint indexGreaterThanIndex:=ulong indexLessThanIndex:=ulong indexOfObject:inRange:=ulong indexOfObjectIdenticalTo:=ulong maximumLengthOfBytesUsingEncoding:=ulong numberOfCaptureGroups=ulong numberStyle=ulong operationCount=ulong replaceOccurrencesOfString:withString:options:range:=ulong systemUptime=ulong unsignedLongLongValue=ulong addAttribute:value:range:=void addAttributes:range:=void addBarrierBlock:=void addDependency:=void addEntriesFromDictionary:=void addExecutionBlock:=void addIndex:=void addIndexes:=void addIndexesInRange:=void addObjectsFromArray:=void addObserver:forKeyPath:options:context:=void addObserver:selector:name:object:=void addOperation:=void addOperationWithBlock:=void addOperations:waitUntilFinished:=void addTimer:forMode:=void appendAttributedString:=void appendBytes:length:=void appendData:=void appendFormat:=void appendString:=void beginEditing=void cancelAllOperations=void cancelPreviousPerformRequestsWithTarget:=void cancelPreviousPerformRequestsWithTarget:selector:object:=void closeFile=void dealloc=void deleteCharactersInRange:=void detachNewThreadSelector:toTarget:withObject:=void detachNewThreadWithBlock:=void didChangeValueForKey:=void doesNotRecognizeSelector:=void drain=void encodeBool:forKey:=void encodeConditionalObject:forKey:=void encodeDouble:forKey:=void encodeFloat:forKey:=void encodeInt32:forKey:=void encodeInt64:forKey:=void encodeInt:forKey:=void encodeInteger:forKey:=void encodeObject:forKey:=void endEditing=void enumerateAttribute:inRange:options:usingBlock:=void enumerateAttributesInRange:options:usingBlock:=void enumerateIndexesUsingBlock:=void enumerateKeysAndObjectsUsingBlock:=void enumerateKeysAndObjectsWithOptions:usingBlock:=void enumerateLinesUsingBlock:=void enumerateMatchesInString:options:range:usingBlock:=void enumerateObjectsUsingBlock:=void enumerateObjectsWithOptions:usingBlock:=void enumerateSubstringsInRange:options:usingBlock:=void exchangeObjectAtIndex:withObjectAtIndex:=void filterUsingPredicate:=void getArgument:atIndex:=void getBytes:length:=void getCharacters:range:=void getReturnValue:=void insertAttributedString:atIndex:=void insertObject:atIndex:=void insertObjects:atIndexes:=void insertString:atIndex:=void intersectSet:=void lockWhenCondition:=void makeObjectsPerformSelector:=void makeObjectsPerformSelector:withObject:=void minusSet:=void observeValueForKeyPath:ofObject:change:context:=void performSelector:withObject:afterDelay:=void performSelectorInBackground:withObject:=void performSelectorOnMainThread:withObject:waitUntilDone:=void postNotification:=void postNotificationName:object:=void postNotificationName:object:userInfo:=void raise=void raise:format:=void registerDefaults:=void removeAllIndexes=void removeAllObjects=void removeAttribute:range:=void removeDependency:=void removeIndex:=void removeIndexesInRange:=void removeLastObject=void removeObject:=void removeObjectAtIndex:=void removeObjectForKey:=void removeObjectIdenticalTo:=void removeObjectsAtIndexes:=void removeObjectsForKeys:=void removeObjectsInArray:=void removeObjectsInRange:=void removeObserver:=void removeObserver:forKeyPath:=void removeObserver:forKeyPath:context:=void removeObserver:name:object:=void replaceCharactersInRange:withAttributedString:=void replaceCharactersInRange:withString:=void replaceObjectAtIndex:withObject:=void retainArguments=void run=void runUntilDate:=void setArgument:atIndex:=void setArray:=void setAttributedString:=void setAttributes:range:=void setBool:forKey:=void setCharactersToBeSkipped:=void setCompletionBlock:=void setCountLimit:=void setDateFormat:=void setDay:=void setDecimalSeparator:=void setDictionary:=void setDouble:forKey:=void setFloat:forKey:=void setFormatOptions:=void setFragment:=void setGroupingSeparator:=void setGroupingSize:=void setHost:=void setHour:=void setInteger:forKey:=void setLength:=void setLocale:=void setMaxConcurrentOperationCount:=void setMaximumFractionDigits:=void setMinimumFractionDigits:=void setMinimumIntegerDigits:=void setMinute:=void setMonth:=void setName:=void setNumberStyle:=void setObject:atIndexedSubscript:=void setObject:forKey:=void setObject:forKey:cost:=void setObject:forKeyedSubscript:=void setPassword:=void setPath:=void setPort:=void setPositivePrefix:=void setPositiveSuffix:=void setQualityOfService:=void setQuery:=void setQueryItems:=void setQueuePriority:=void setReturnValue:=void setScanLocation:=void setScheme:=void setSecond:=void setSelector:=void setStackSize:=void setString:=void setSuspended:=void setTarget:=void setTimeZone:=void setTolerance:=void setTotalCostLimit:=void setUser:=void setUsesGroupingSeparator:=void setValue:forKey:=void setValue:forKeyPath:=void setValue:forUndefinedKey:=void setValuesForKeysWithDictionary:=void setWeekOfYear:=void setYear:=void sleepForTimeInterval:=void sleepUntilDate:=void sortUsingComparator:=void sortUsingDescriptors:=void sortUsingFunction:context:=void sortUsingSelector:=void synchronizeFile=void unionSet:=void unlockWithCondition:=void waitUntilAllOperationsAreFinished=void waitUntilFinished=void willChangeValueForKey:=void writeData:=void pointValue={CGPoint} rectValue={CGRect} sizeValue={CGSize} rangeOfCharacterFromSet:={NSRange} rangeOfComposedCharacterSequenceAtIndex:={NSRange} rangeOfFirstMatchInString:options:range:={NSRange} rangeOfString:options:range:={NSRange} rangeValue={NSRange}"
::method nativeAnswer unguarded
  expose said
  use strict arg sel
  if \var("said") then do; said = .directory~new; do w over self~answerMore~makeArray(" "); p = w~lastPos("="); said[w~left(p - 1)] = w~substr(p + 1); end; end
  if said~hasIndex(sel) then return said[sel]
  return self~answerAbove(sel)
::method answerAbove private unguarded
  use strict arg sel
  if sel == "objCType" then return "cstr"
  if sel == "getObjects:range:" | sel == "getObjects:" then return "void"
  return self~nativeAnswer:super(sel)
::method xi_nsnumber_objCType unguarded
  use strict arg o, args
  t = o~data~t; if t == "bool" then return .OcV~new("cstr", "c")            /* as Apple says it */
  if t == "uchar" then t = "short"; if t == "ushort" then t = "int"; if t == "uint" then t = "long"; if t == "ulong" & o~data~v <= 9223372036854775807 then t = "long"
  return .OcV~new("cstr", self~encoded(t))
::method xi_nsnumber_getValue_ unguarded
  use strict arg o, args
  self~putBytes(self~convert(args[1], "cstr"), self~bytesOf(o~data)); return self~void
::method listOf private unguarded                          /* n objects from a C array */
  use strict arg p, n, who
  v = p~v; l = .array~new; if n = 0 then return l
  if v == .nil then self~refuse("NULL_POINTER", who "from NULL")
  if v~at + n - 1 > v~cells~items then self~refuse("OUT_OF_BOUNDS", who "of" n "objects from" v~cells[1]~name || ", which has" v~cells~items - v~at + 1)
  do i = 0 to n - 1
    x = self~load(v~cells[v~at + i])~v
    if x == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSPlaceholderArray initWithObjects:count:]: attempt to insert nil object from objects[" || i || "]")
    l~append(x)
  end
  return l
::method xc_nsarray_arrayWithObjects_count_ unguarded
  use strict arg c, args
  return self~arr(self~listOf(args[1], args[2]~v, "arrayWithObjects:count:"), c~name)
::method xc_nsset_setWithObjects_count_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "setWithArray:", .array~of(self~xc_nsarray_arrayWithObjects_count_(self~classNamed("NSArray"), args)))
::method xi_nsarray_initWithObjects_count_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithArray:", .array~of(self~xc_nsarray_arrayWithObjects_count_(self~classNamed("NSArray"), args)))
::method xc_nsdictionary_dictionaryWithObjects_forKeys_count_ unguarded
  use strict arg c, args
  a = self~classNamed("NSArray"); x = self~xc_nsarray_arrayWithObjects_count_(a, .array~of(args[1], args[3])); y = self~xc_nsarray_arrayWithObjects_count_(a, .array~of(args[2], args[3]))
  return self~send(.OcV~new("#", c), "dictionaryWithObjects:forKeys:", .array~of(x, y))
::method xi_nsarray_getObjects_ unguarded
  use strict arg o, args
  return self~handOut(o, args[1], 0, o~data~items)
::method xi_nsarray_getObjects_range_ unguarded
  use strict arg o, args
  r = args[2]~v~cells; return self~handOut(o, args[1], r["location"]~v, r["length"]~v)
::method handOut private unguarded
  use strict arg o, p, from, n
  if from + n > o~data~items then self~throwNew("NSRangeException", "*** -[__NSArrayI getObjects:range:]: range {" || from || "," n || "} extends beyond bounds for" self~emptyOr(o))
  if n = 0 then return self~void
  v = p~v; if v == .nil then self~refuse("NULL_POINTER", "getObjects: into NULL")
  if v~at + n - 1 > v~cells~items then self~refuse("OUT_OF_BOUNDS", "getObjects: writes" n "objects to" v~cells[1]~name || ", which has room for" v~cells~items - v~at + 1)
  do i = 1 to n; self~store(v~cells[v~at + i - 1], .OcV~new("@", o~data[from + i])); end
  return self~void
::method emptyOr private unguarded
  use strict arg o
  if o~data~items = 0 then return "empty array"; return "bounds [0 .." o~data~items - 1 || "]"
::method copied private unguarded
  use strict arg o, sel
  return self~send(.OcV~new("@", o), sel, .array~new)
::method xi_nsarray_copyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "copy")
::method xi_nsarray_mutableCopyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "mutableCopy")
::method xi_nsset_copyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "copy")
::method xi_nsset_mutableCopyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "mutableCopy")
::method xi_nsdictionary_copyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "copy")
::method xi_nsdictionary_mutableCopyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "mutableCopy")
::method xi_nsstring_copyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "copy")
::method xi_nsstring_mutableCopyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "mutableCopy")
::method xi_nsdata_copyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "copy")
::method xi_nsdata_mutableCopyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "mutableCopy")
::method xi_nsdate_copyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "copy")
::method xi_nsnumber_copyWithZone_ unguarded
  use strict arg o, args
  return self~copied(o, "copy")

/* ---- a class of one's own under a collection or NSString ---- */
::constant clusterNames "NSArray NSMutableArray NSDictionary NSMutableDictionary NSSet NSMutableSet NSString NSMutableString"
::method clusterOf unguarded                               /* which one, "" for others */
  use strict arg o
  if \o~isA(.OcObject) then return ""
  c = o~cls; if c~builtin then return ""
  do while c \== .nil; if c~builtin then do; if wordpos(c~name, self~clusterNames) > 0 then return c~name; return ""; end; c = c~up; end
  return ""
::method isText unguarded
  use strict arg o
  if self~isText:super(o) then return .true
  if \self~clustered then return .false
  if self~clusterOf(o)~right(6) \== "String" then return .false
  self~askAll(o); return .true
::method ownSend private unguarded                         /* one of the few; it must be the author's */
  expose asking
  use strict arg o, sel, args = (.array~new)
  c = o~cls; hit = .false
  do while c \== .nil; if c~builtin then leave; if c~imeth~hasIndex(sel) then do; hit = .true; leave; end; c = c~up; end
  if \hit then self~throwNew("NSInvalidArgumentException", "*** -[" || self~clusterOf(o) sel || "]: method only defined for abstract class.  Define -[" || o~cls~name sel || "]!")
  return self~send(.OcV~new("@", o), sel, args)
::method askAll private unguarded                            /* its items, asked for one by one */
  expose filling
  use strict arg o
  if \var("filling") then filling = .identityTable~new
  if filling~hasIndex(o) then return
  filling[o] = 1; k = self~clusterOf(o)
  select
    when k~right(6) == "String" then do
      l = .array~new; do i = 0 to self~ownSend(o, "length")~v - 1; l~append(self~ownSend(o, "characterAtIndex:", .array~of(.OcV~new("ulong", i)))~v); end
      o~data = .mutableBuffer~new(self~fromUnits(l))
    end
    when k~right(5) == "Array" then do
      l = .array~new; do i = 0 to self~ownSend(o, "count")~v - 1; l~append(self~ownSend(o, "objectAtIndex:", .array~of(.OcV~new("ulong", i)))~v); end
      o~data = l
    end
    when k~right(10) == "Dictionary" then do
      t = .OcTable~new(self); self~ownSend(o, "count"); e = self~ownSend(o, "keyEnumerator")
      do forever; x = self~send(e, "nextObject", .array~new); if x~v == .nil then leave; t~add(x~v, self~ownSend(o, "objectForKey:", .array~of(x))~v); end
      o~data = t
    end
    otherwise do
      t = .OcTable~new(self); self~ownSend(o, "count"); e = self~ownSend(o, "objectEnumerator")
      do forever; x = self~send(e, "nextObject", .array~new); if x~v == .nil then leave; t~add(x~v, x~v); end
      o~data = t
    end
  end
  filling~remove(o)
::method itemsIn private unguarded
  use strict arg o
  d = o~data; if d~isA(.array) then return d~copy; if d~isA(.OcTable) then return d~keys~copy~~appendAll(d~values); return .array~new
::method walk unguarded
  use strict arg o
  if \self~clustered then return self~walk:super(o)
  if self~clusterOf(o) == "" then return self~walk:super(o)
  self~askAll(o); l = self~walk:super(o); self~emptyOwn(o); return l
::method emptyOwn private unguarded                         /* what was asked for is not the object's own to let go */
  use strict arg o
  if o~data~isA(.array) then o~data = .array~new; if o~data~isA(.OcTable) then o~data = .OcTable~new(self)
::method callNative unguarded
  use strict arg cls, sel, r, args, ofClass
  if \self~clustered then return self~callNative:super(cls, sel, r, args, ofClass)
  if wordpos(sel, "retain release autorelease dealloc isKindOfClass: respondsToSelector: class") > 0 then return self~callNative:super(cls, sel, r, args, ofClass)
  if \ofClass then do                                      /* these are the few by another name */
    k = self~clusterOf(r~v); of = ""
    if k~right(10) == "Dictionary" then of = word("objectForKey: objectForKey: setObject:forKey: -", wordpos(sel, "objectForKeyedSubscript: valueForKey: setObject:forKeyedSubscript:") + 4 * (wordpos(sel, "objectForKeyedSubscript: valueForKey: setObject:forKeyedSubscript:") = 0))
    if k~right(5) == "Array" then if sel == "objectAtIndexedSubscript:" then of = "objectAtIndex:"
    if k~right(5) == "Array" & sel == "setObject:atIndexedSubscript:" then if args[2]~v < self~ownSend(r~v, "count")~v then return self~ownSend(r~v, "replaceObjectAtIndex:withObject:", .array~of(args[2], args[1])); else return self~ownSend(r~v, "insertObject:atIndex:", args)
    if k~right(3) == "Set" & sel == "containsObject:" then return self~bool(self~ownSend(r~v, "member:", args)~v \== .nil)
    plain = .true; if sel == "valueForKey:" then plain = self~text(args[1]~v)~left(1) \== "@"
    if of \== "" & of \== "-" & plain then return self~ownSend(r~v, of, args)
  end
  full = .array~new
  do a over args; if self~clusterOf(a~v) \== "" then do; self~askAll(a~v); full~append(a~v); end; end
  o = r~v; k = ""; if \ofClass then k = self~clusterOf(o)
  if k \== "" then do
    if cls == "NSObject" then do; if wordpos(sel, "description copy mutableCopy isEqual: hash valueForKey: debugDescription") = 0 then k = ""; end
    else if sel~left(4) == "init" then k = ""
    else if wordpos(sel, "count objectAtIndex: objectForKey: keyEnumerator length characterAtIndex: insertObject:atIndex: removeObjectAtIndex: addObject: removeLastObject replaceObjectAtIndex:withObject: setObject:forKey: removeObjectForKey: member: objectEnumerator removeObject: replaceCharactersInRange:withString:") > 0 then do
      must = "count objectAtIndex: objectForKey: keyEnumerator length characterAtIndex: member: insertObject:atIndex: removeObjectAtIndex: setObject:forKey: removeObjectForKey: replaceCharactersInRange:withString:"
      if k~pos("Set") = 0 & sel \== "removeObject:" & sel \== "objectEnumerator" | wordpos(sel, "count member:") > 0 then if wordpos(sel, must) > 0 then self~ownSend(o, sel)
    end
  end
  if k \== "" then do; self~askAll(o); full~append(o); end
  do x over full; do y over self~itemsIn(x); self~keep(y); end; end      /* so nobody lets them go meanwhile, and the library may */
  if k \== "" then if k~pos("Mutable") > 0 then before = self~marksOf(o)
  v = self~callNative:super(cls, sel, r, args, ofClass)
  if k \== "" then if k~pos("Mutable") > 0 then self~giveBack2(o, k, before)
  do x over full; l = self~itemsIn(x); self~emptyOwn(x); do y over l; self~drop(y); end; end
  return v
::method marksOf private unguarded
  use strict arg o
  d = o~data; if d~isA(.array) then return d~copy; if d~isA(.OcTable) then return .array~of(d~keys~copy, d~values~copy); return d~string
::method giveBack2 private unguarded                       /* what the library's method changed, through the author's own */
  use strict arg o, k, was
  me = .OcV~new("@", o); d = o~data
  select
    when k~right(6) == "String" then do
      new = d~string; if new == was then return
      r = self~newStruct("{NSRange}", .true); r~cells["length"]~v = self~units(was)
      self~ownSend(o, "replaceCharactersInRange:withString:", .array~of(.OcV~new("{NSRange}", r), self~ns(new)))
    end
    when k~right(5) == "Array" then do
      new = d~copy; i = 1; do while i <= was~items & i <= new~items; if was[i] \== new[i] then leave; i = i + 1; end
      do j = i to new~items; self~keep(new[j]); end
      do j = was~items to i by -1; self~ownSend(o, "removeObjectAtIndex:", .array~of(.OcV~new("ulong", j - 1))); end
      do j = i to new~items; self~ownSend(o, "insertObject:atIndex:", .array~of(.OcV~new("@", new[j]), .OcV~new("ulong", j - 1))); self~drop(new[j]); end
    end
    when k~right(10) == "Dictionary" then do
      nk = d~keys~copy; nv = d~values~copy
      do i = 1 to was[1]~items; if \nk~hasItem(was[1][i]) then self~ownSend(o, "removeObjectForKey:", .array~of(.OcV~new("@", was[1][i]))); end
      do i = 1 to nk~items; p = was[1]~index(nk[i]); if p == .nil then p = 0; if p > 0 then if was[2][p] == nv[i] then iterate; self~ownSend(o, "setObject:forKey:", .array~of(.OcV~new("@", nv[i]), .OcV~new("@", nk[i]))); end
    end
    otherwise do
      nk = d~keys~copy
      do x over was[1]; if \nk~hasItem(x) then self~ownSend(o, "removeObject:", .array~of(.OcV~new("@", x))); end
      do x over nk; if \was[1]~hasItem(x) then self~ownSend(o, "addObject:", .array~of(.OcV~new("@", x))); end
    end
  end

/* ---- observing a.b.c: a watcher on each object of the way ----
   a watcher: observer, key path from here on, options, context, the whole
   path; and on the way: the object it was asked of, the watcher before it */
/* A watcher: observer, path, options, context, the path as an object; and what is watched for it further
 * on has the root and its owner behind that. Last, at 8, the ones it owns. Each path is watched from its
 * first key on, with the keys that key depends on; a change is told once to each observer at the root. */
::method topOf private unguarded
  use strict arg w
  do while w~hasIndex(7); w = w[7]; end; return w
::method watching unguarded
  use strict arg o, key
  r = .array~new; if o~watchers == .nil then return r; tops = .identityTable~new
  do w over o~watchers
    parse value w[2] with s "."; if s \== key then if \self~affecting(o~cls, s)~hasIndex(key) then iterate
    t = self~topOf(w); if tops~hasIndex(t) then do; if t == w then r[tops[t]] = w; iterate; end; r~append(w); tops[t] = r~items
  end
  return r
::method valueOf unguarded
  use strict arg o, key
  if key~pos(".") = 0 then return self~valueOf:super(o, key)
  v = self~send(.OcV~new("@", o), "valueForKeyPath:", .array~of(self~ns(key))); if v~v == .nil then return self~xc_nsnull_null(.nil, .nil)~v
  return v~v
::method tellWatcher unguarded
  use strict arg o, w, old
  if \w~hasIndex(6) then do; self~tellWatcher:super(o, w, old); return; end
  new = .array~of(w[1], w[5]~data~string, w[3], w[4], w[5]); self~tellWatcher:super(w[6], new, old)
::method willChange unguarded
  expose loose
  use strict arg o, key, kind = 1, spots = .nil
  self~willChange:super(o, key, kind, spots); if o~watchers == .nil then return
  l = self~watching(o, key); if l~items = 0 then return; if \var("loose") then loose = .array~new
  tops = .array~new; do w over l; t = self~topOf(w); r = o; if w~hasIndex(6) then r = w[6]; self~unhook(r, t); tops~append(.array~of(r, t)); end; loose~append(.array~of(o, key, tops))
::method didChange unguarded
  expose loose
  use strict arg o, key
  if var("loose") then do i = loose~items to 1 by -1; e = loose[i]; if e[1] \== o | e[2] \== key then iterate; loose~delete(i); do t over e[3]; if self~stillWatched(t[1], t[2]) then self~hookOn(t[1], t[2]); end; leave; end
  self~didChange:super(o, key)
::method stillWatched unguarded
  use strict arg o, w
  if w~hasIndex(6) then o = w[6]; if o~watchers == .nil then return .false; return o~watchers~hasItem(self~topOf(w))
::method nextOf private unguarded
  use strict arg o, w
  k = w[2]~left(w[2]~pos(".") - 1); v = self~send(.OcV~new("@", o), "valueForKey:", .array~of(self~ns(k)))~v
  if \v~isA(.OcObject) then return .nil; return v
::method hookOn unguarded
  use strict arg o, w
  w[8] = .array~new; parse value w[2] with s "." rest; if rest~left(1) == "@" then rest = ""       /* list.@count: a change of list is enough */
  do q over self~affecting(o~cls, s)
    if q~pos(".") = 0 then iterate; seen = .false; x = w; do forever; if x[2] == q then seen = .true; if \x~hasIndex(7) then leave; x = x[7]; end; if seen then iterate
    self~watchFor(w, o, o, q)
  end
  if rest == "" then return; x = self~nextOf(o, w); if x == .nil then return
  if self~kindOf(x, "NSArray") | self~kindOf(x, "NSSet") then self~throwNew("NSInvalidArgumentException", "[<" || self~shownName(x) self~address(x) || "> addObserver:forKeyPath:options:context:] is not supported. Key path:" rest)
  self~watchFor(w, o, x, rest)
::method watchFor private unguarded
  use strict arg w, o, x, p
  root = o; if w~hasIndex(6) then root = w[6]; n = .array~of(w[1], p, w[3], w[4], w[5], root, w)
  if x~watchers == .nil then x~watchers = .array~new; x~watchers~append(n); w[8]~append(.array~of(x, n)); self~hookOn(x, n)
::method unhook unguarded
  use strict arg o, w
  if \w~hasIndex(8) then return; l = w[8]; w[8] = .array~new
  do c over l; self~unhook(c[1], c[2]); k = c[1]~watchers; do i = k~items to 1 by -1; if k[i] == c[2] then k~delete(i); end; end
::method xi_nsobject_addObserver_forKeyPath_options_context_ unguarded
  use strict arg o, args
  k = self~text(args[2]~v); if k~pos(".") = 0 then return self~xi_nsobject_addObserver_forKeyPath_options_context_:super(o, args)
  if o~watchers == .nil then o~watchers = .array~new
  p = self~newString(k); self~forGood(p); w = .array~of(args[1]~v, k, args[3]~v, args[4]~v, p); o~watchers~append(w); self~hookOn(o, w)
  if args[3]~v % 4 // 2 = 1 then self~tellWatcher(o, w, .nil)
  return self~void
::method unwatch unguarded
  use strict arg o, args, context
  k = self~text(args[2]~v)
  if k~pos(".") > 0 & o~watchers \== .nil then do i = o~watchers~items to 1 by -1; w = o~watchers[i]; if w[1] == args[1]~v & w[2] == k & \w~hasIndex(6) then do; self~unhook(o, w); leave; end; end
  return self~unwatch:super(o, args, context)
::method xi_nsenumerator_allObjects unguarded              /* of an enumerator of one's own: asked until it says nil */
  use strict arg o, args
  if o~cls~builtin then return self~xi_nsenumerator_allObjects:super(o, args)
  l = .array~new; do forever; x = self~send(.OcV~new("@", o), "nextObject", .array~new)~v; if x == .nil then leave; l~append(x); end
  return self~arr(l)
::method m_class_createInstance unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("@", .nil)
  return .OcV~new("@", self~create(a[1]~v))

/* ---- more of the runtime ---- */
::constant ownNames "NSRangeFromString objc_getClassList objc_copyClassList objc_getMetaClass object_dispose object_copy class_getInstanceSize ivar_getOffset protocol_getName protocol_isEqual protocol_conformsToProtocol objc_getProtocol class_copyProtocolList protocol_getMethodDescription protocol_copyMethodDescriptionList protocol_copyPropertyList objc_setUncaughtExceptionHandler NSSetUncaughtExceptionHandler NSGetUncaughtExceptionHandler NSLocalizedString NSLocalizedStringFromTable NSLocalizedStringFromTableInBundle NSLocalizedStringWithDefaultValue _exit"
::method cFunction unguarded
  use strict arg w
  if wordpos(w, self~ownNames) > 0 then return .true
  return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  if wordpos(w, self~ownNames) = 0 then return self~callC:super(w, nodes)
  if w == "_exit" then return self~callC:super("_Exit", nodes)
  if w == "NSGetUncaughtExceptionHandler" then return .OcV~new("!void", self~lastWord)
  a = .array~new; do x over nodes; a~append(self~eval(x)); end
  n = wordpos(w, "protocol_getMethodDescription protocol_copyMethodDescriptionList"); if n > 0 then if a~items < 4 then self~refuse("ARGUMENTS", w "is given" a~items "argument(s)")
  if a~items < 1 + (wordpos(w, "protocol_isEqual protocol_conformsToProtocol object_copy class_copyProtocolList protocol_copyPropertyList") > 0) then self~refuse("ARGUMENTS", w "is given" a~items "argument(s)")
  v = a[1]~v
  if w == "objc_getClassList" | w == "objc_copyClassList" then do
    self~note("CLASS_LIST", w "tells the classes of the program and those of Foundation it has used, not the thousands of a real one")
    l = self~classesNow
    if w == "objc_copyClassList" then return self~copyList(l, "#", a[1], w)
    if v \== .nil then do i = 1 to min(l~items, a[2]~v); self~store(v~cells[v~at + i - 1], .OcV~new("#", l[i])); end
    return .OcV~new("int", l~items)
  end
  if w == "NSRangeFromString" then do                      /* the first two numbers in it */
    s = ""; if v \== .nil then s = self~text(v)
    r = self~newStruct("{NSRange}", .true); p = s~translate(, xrange("00"x, "2f"x) || xrange("3a"x, "ff"x), " ")
    if p~word(1) \== "" then r~cells["location"]~v = p~word(1) + 0; if p~word(2) \== "" then r~cells["length"]~v = p~word(2) + 0
    return .OcV~new("{NSRange}", r)
  end
  if w~left(17) == "NSLocalizedString" then do      /* there is no table here: the key itself, or the value given for it */
    if w~endsWith("Value") then do; if a~items < 5 then self~refuse("ARGUMENTS", w "takes 5 arguments"); return a[4]; end
    return .OcV~new("@NSString", v)
  end
  if w~left(9) == "protocol_" & v == .nil then self~refuse("NULL_POINTER", w "is given NULL")
  select case w
    when "objc_setUncaughtExceptionHandler", "NSSetUncaughtExceptionHandler" then do; h = self~lastWord; self~lastWord = self~convert(a[1], "!void"); if w~left(1) == "N" then return self~void; return .OcV~new("!void", h); end
    when "protocol_getMethodDescription" then do
      f = .nil; sign = word("+ -", 1 + self~convert(a[4], "bool"))
      do p over .array~of(v)~appendAll(self~protocolsAbove(v)~makeArray)
        if f == .nil then do d over self~toldBy(p); if d[1] == sign & d[2]~name == a[2]~v & d[3] = self~convert(a[3], "bool") then f = d[2]; end
      end
      return .OcV~new("{objc_method_description}", self~asTold(f))
    end
    when "protocol_copyMethodDescriptionList" then do
      l = .array~new; sign = word("+ -", 1 + self~convert(a[3], "bool")); do d over self~toldBy(v); if d[1] == sign & d[3] = self~convert(a[2], "bool") then l~append(d[2]); end
      if \self~isNull(a[4]) then self~store(self~pointed(a[4]), .OcV~new("uint", l~items)); t = "{objc_method_description}"
      if l~items = 0 then return .OcV~new("^" || t, .nil)
      r = self~grant(16 * l~items, .true, w); p = self~shaped(r~v, "^" || t)
      do i = 1 to l~items; self~store(p~cells[i], .OcV~new(t, self~asTold(l[i]))); end
      return .OcV~new("^" || t, p)
    end
    when "protocol_copyPropertyList" then return self~copyList(self~propertiesOf(v), "Y", a[2], w)
    when "objc_getMetaClass" then do; c = self~classKnown(self~cText(v)); if c == .nil then return .OcV~new("#", .nil); return .OcV~new("#", .OcMeta~make(c)); end
    when "object_dispose" then do
      if v == .nil then return .OcV~new("@", .nil); self~living(v); if v~rc < 0 then return .OcV~new("@", .nil)
      v~rc = 1; self~drop(v); return .OcV~new("@", .nil)
    end
    when "object_copy" then self~refuse("NOT_HERE", "object_copy")
    when "class_getInstanceSize" then do
      if v == .nil then return .OcV~new("ulong", 0); c = v; l = .array~new; do while c \== .nil; l~insert(c, .nil); c = c~up; end
      return .OcV~new("ulong", (self~ivarEnds(l, "") + 7) % 8 * 8)
    end
    when "ivar_getOffset" then do; c = v[1]; l = .array~new; do while c \== .nil; l~insert(c, .nil); c = c~up; end; return .OcV~new("long", self~ivarEnds(l, self~cText(self~m_ivar_getName(a)~v))); end
    when "protocol_getName" then return .OcV~new("cstr", v)
    when "protocol_isEqual" then return self~bool(v == a[2]~v)
    when "protocol_conformsToProtocol" then return self~bool(v == a[2]~v | self~protocolsAbove(v)~hasIndex(a[2]~v))
    when "objc_getProtocol" then do; n = self~cText(v); if self~protocolNamed(n) == .nil then return .OcV~new("P", .nil); return .OcV~new("P", n); end
    otherwise do                                           /* class_copyProtocolList */
      l = .array~new; do p over self~classArg(a[1])~direct; l~append(p); end; return self~copyList(l, "P", a[2], w)
    end
  end
::method toldBy private unguarded                 /* sign, method, required: what a protocol asks for */
  use strict arg n
  p = self~protocolNamed(n); if p == .nil then return .array~new
  if p~hasIndex(5) then return p[5]
  return .array~new
::method asTold private unguarded
  use strict arg m
  s = self~newStruct("{objc_method_description}", .true)
  if m \== .nil then do; self~store(s~cells["name"], .OcV~new(":", m~name)); self~store(s~cells["types"], .OcV~new("cstr", self~typeText(m))); end
  return s
::method propertiesOf private unguarded
  use strict arg n
  l = .array~new; p = self~protocolNamed(n); if p == .nil then return l; if \p~hasIndex(4) then return l
  do q over p[4]
    a = q["attrs"]; x = .directory~new; n = q["name"]; x["name"] = n; x["type"] = q["type"]; x["said"] = q; x["getter"] = n; if a~hasIndex("getter") then x["getter"] = a["getter"]
    x["setter"] = "set" || n~left(1)~upper || n~substr(2) || ":"; if a~hasIndex("setter") then x["setter"] = a["setter"]
    x["readonly"] = a~hasIndex("readonly"); x["atomic"] = \a~hasIndex("nonatomic"); x["dynamic"] = .false; x["rule"] = "assign"
    if self~objectType(q["type"]) then do; if self~arc then x["rule"] = "strong"; do w over .array~of("strong", "retain", "copy", "weak", "assign", "unsafe_unretained"); if a~hasIndex(w) then x["rule"] = w; end; if x["rule"] == "retain" then x["rule"] = "strong"; end
    l~append(x)
  end
  return l
/* where an ivar begins, or where the last one ends */
::method ivarEnds private unguarded
  use strict arg l, name
  at = 0
  do c over l
    if c~builtin & c~name == "NSObject" then at = 8
    bit = at * 8
    do v over c~ivars
      s = self~evSize(v[2]) * 8; g = self~alignOf(v[2]) * 8; w = 0; if v~items > 5 then w = v[6]
      if w = 0 then bit = (bit + g - 1) % g * g; else do; if bit // s + w > s then bit = (bit + s - 1) % s * s; s = w; end
      if v[1] == name then return bit % 8; bit = bit + s; if v[3]~hasIndex("#last") then bit = (bit + 7) % 8 * 8
    end
    at = (bit + 7) % 8
  end
  return at

/* ---- what the surface of Apple's API (Muse, lane apple-api-proxy) had and this did not ---- */
::method xc_nsdate_dateWithTimeIntervalSinceReferenceDate_ unguarded
  use strict arg c, args
  return self~dated(self~shifted(self~convert(args[1], "double"), 978307200))
::method xc_nsdate_timeIntervalSinceReferenceDate unguarded
  use strict arg c, args
  return self~send(self~send(.OcV~new("#", self~classKnown("NSDate")), "date", .array~new), "timeIntervalSinceReferenceDate", .array~new)
::method dateNow private unguarded
  return self~send(self~send(.OcV~new("#", self~classKnown("NSDate")), "date", .array~new), "timeIntervalSince1970", .array~new)~v
::method xc_nsdate_dateWithTimeInterval_sinceDate_ unguarded
  use strict arg c, args
  return self~dated(self~convert(args[1], "double") + self~sinceOf(args[2]))
::method sinceOf private unguarded
  use strict arg x
  if x~v == .nil then self~throwNew("NSInvalidArgumentException", "the date is nil")
  return self~shifted(self~send(x, "timeIntervalSinceReferenceDate", .array~new)~v, 978307200)
::method redated private unguarded
  use strict arg o, n
  o~data = self~stamp(n); return .OcV~new("@NSDate", o)
::method xi_nsdate_initWithTimeIntervalSince1970_ unguarded
  use strict arg o, args
  return self~redated(o, self~convert(args[1], "double"))
::method xi_nsdate_initWithTimeIntervalSinceReferenceDate_ unguarded
  use strict arg o, args
  return self~redated(o, self~shifted(self~convert(args[1], "double"), 978307200))
::method xi_nsdate_initWithTimeIntervalSinceNow_ unguarded
  use strict arg o, args
  return self~redated(o, self~convert(args[1], "double") + self~clockBase + self~clockRead / 1000000000)
::method xi_nsdate_initWithTimeInterval_sinceDate_ unguarded
  use strict arg o, args
  return self~redated(o, self~convert(args[1], "double") + self~sinceOf(args[2]))
::method xi_nsobject_forwardingTargetForSelector_ unguarded
  use strict arg o, args
  return .OcV~new("@", .nil)
::method xi_nserror_copyWithZone_ unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return .OcV~new("@NSError", o)
::method errorsOwn private unguarded
  use strict arg o, k
  i = self~send(.OcV~new("@NSError", o), "userInfo", .array~new); if i~v == .nil then return .OcV~new("@NSString", .nil)
  return self~send(i, "objectForKey:", .array~of(self~str(k)))
::method xi_nserror_localizedFailureReason unguarded
  use strict arg o, args
  return self~errorsOwn(o, "NSLocalizedFailureReason")
::method xi_nserror_localizedRecoverySuggestion unguarded
  use strict arg o, args
  return self~errorsOwn(o, "NSLocalizedRecoverySuggestion")
::method xi_nserror_localizedRecoveryOptions unguarded
  use strict arg o, args
  return self~errorsOwn(o, "NSLocalizedRecoveryOptions")
::method xi_nserror_helpAnchor unguarded
  use strict arg o, args
  return self~errorsOwn(o, "NSHelpAnchor")
::method noStack private unguarded
  self~note("CALL_STACK", "the call stack of an exception is not kept here: the list is empty"); return self~send(.OcV~new("#", self~classKnown("NSArray")), "array", .array~new)
::method xi_nsexception_callStackSymbols unguarded
  use strict arg o, args
  return self~noStack
::method xi_nsexception_callStackReturnAddresses unguarded
  use strict arg o, args
  return self~noStack
::method xi_nsbundle_resourcePath unguarded
  use strict arg o, args
  return self~send(.OcV~new("@NSBundle", o), "bundlePath", .array~new)
::method xi_nsbundle_executablePath unguarded
  use strict arg o, args
  return .OcV~new("@NSString", .nil)
::method xi_nsbundle_resourceURL unguarded
  use strict arg o, args
  return self~send(.OcV~new("#", self~classKnown("NSURL")), "fileURLWithPath:", .array~of(self~send(.OcV~new("@NSBundle", o), "bundlePath", .array~new)))
::method xi_nsbundle_bundleURL unguarded
  use strict arg o, args
  return self~xi_nsbundle_resourceURL(o, args)
::method xc_nsbundle_bundleWithPath_ unguarded              /* no folder here is a bundle */
  use strict arg c, args
  return .OcV~new("@NSBundle", .nil)
::method xi_nsnotification_initWithName_object_userInfo_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "-[NSNotification initWithName:object:userInfo:]: the name is nil")
  d = .directory~new; o~data = d
  do i = 1 to 3; if args[i]~v \== .nil then do; self~keep(args[i]~v); d[word("name object userInfo", i)] = args[i]~v; end; end
  return .OcV~new("@NSNotification", o)
::method xc_nsautoreleasepool_addObject_ unguarded
  use strict arg c, args
  self~later(args[1]~v); return self~void
/* a set of characters is its ASCII, "ff"x and a rule for the rest; a changed one: {rule rule ..} with + - & in between */
::method ruled private unguarded
  use strict arg rule, u
  if rule~left(1) \== "{" then return self~ruled:super(rule, u)
  parse var rule "{" first "fe"x rest; yes = self~ruled:super(first, u)
  do while rest \== ""; parse var rest how +1 r "fe"x rest; x = .false; if r \== "" then x = self~ruled:super(r, u)
    if how == "+" then yes = yes | x; if how == "-" then yes = yes & \x; if how == "&" then yes = yes & x; if how == "!" then yes = \yes
  end
  return yes
::method setsJoined private unguarded
  use strict arg o, how, other
  if other~v == .nil then self~throwNew("NSInvalidArgumentException", "a character set is changed by nil")
  parse value o~data with a "ff"x r; parse value other~v~data with b "ff"x s
  select case how
    when "+" then a = a || b
    when "-" then a = self~takenOut(a, b)
    otherwise a = self~keptIn(a, b)
  end
  if s~left(1) == "{" then self~refuse("UNSUPPORTED", "a changed character set joined to another changed one")
  if r \== "" | s \== "" | how == "&" then do; if r~left(1) \== "{" then r = "{" || r; r = r || "fe"x || how || s; end
  if r == "" then o~data = a; else o~data = a || "ff"x || r
  return self~void
::method takenOut private unguarded                        /* the ASCII of one without that of another */
  use strict arg a, b
  r = ""; do i = 1 to a~length; if b~pos(a~subchar(i)) = 0 then r = r || a~subchar(i); end; return r
::method keptIn private unguarded
  use strict arg a, b
  r = ""; do i = 1 to a~length; if b~pos(a~subchar(i)) > 0 then r = r || a~subchar(i); end; return r
::method ofString private unguarded
  use strict arg x
  return self~xc_nscharacterset_characterSetWithCharactersInString_(.nil, .array~of(x))
::method ofRange private unguarded
  use strict arg x
  return self~xc_nscharacterset_characterSetWithRange_(.nil, .array~of(x))
::method xi_nsmutablecharacterset_init unguarded
  use strict arg o, args
  o~data = ""; return .OcV~new("@NSMutableCharacterSet", o)
::method xi_nsmutablecharacterset_addCharactersInString_ unguarded
  use strict arg o, args
  return self~setsJoined(o, "+", self~ofString(args[1]))
::method xi_nsmutablecharacterset_removeCharactersInString_ unguarded
  use strict arg o, args
  return self~setsJoined(o, "-", self~ofString(args[1]))
::method xi_nsmutablecharacterset_addCharactersInRange_ unguarded
  use strict arg o, args
  return self~setsJoined(o, "+", self~ofRange(args[1]))
::method xi_nsmutablecharacterset_removeCharactersInRange_ unguarded
  use strict arg o, args
  return self~setsJoined(o, "-", self~ofRange(args[1]))
::method xi_nsmutablecharacterset_formUnionWithCharacterSet_ unguarded
  use strict arg o, args
  return self~setsJoined(o, "+", args[1])
::method xi_nsmutablecharacterset_formIntersectionWithCharacterSet_ unguarded
  use strict arg o, args
  return self~setsJoined(o, "&", args[1])
::method xi_nsmutablecharacterset_invert unguarded
  use strict arg o, args
  o~data = self~xi_nscharacterset_invertedSet(o, args)~v~data; return self~void
::method xi_nscharacterset_invertedSet unguarded
  use strict arg o, args
  parse value o~data with a "ff"x rule
  if rule~left(1) \== "{" then return self~xi_nscharacterset_invertedSet:super(o, args)
  return self~setOfChars(self~takenOut(xrange("00"x, "7f"x), a) || "ff"x || rule || "fe"x || "!")
::method xi_nscharacterset_mutableCopy unguarded
  use strict arg o, args
  n = self~create("NSMutableCharacterSet"); n~data = o~data; if self~arc then self~later(n); return .OcV~new("@NSMutableCharacterSet", n)
::method xi_nscharacterset_longCharacterIsMember_ unguarded
  use strict arg o, args
  if args[1]~v > 65535 then return self~bool(.false)
  return self~xi_nscharacterset_characterIsMember_(o, args)
::method xi_nscharacterset_isSupersetOfSet_ unguarded
  use strict arg o, args
  do i = 0 to 1023; x = .array~of(.OcV~new("ushort", i))
    if self~xi_nscharacterset_characterIsMember_(args[1]~v, x)~v then if \self~xi_nscharacterset_characterIsMember_(o, x)~v then return self~bool(.false)
  end
  return self~bool(.true)

/* ---- more constants: the numbers read from the headers and from a compiled program ---- */
::constant ownNumbers "NSAdminApplicationDirectory=4 NSAllApplicationsDirectory=100 NSAllDomainsMask=65535 NSAllLibrariesDirectory=101 NSAllPredicateModifier=1 NSAndPredicateType=1 NSAnyPredicateModifier=2 NSApplicationDirectory=1 NSApplicationSupportDirectory=14 NSBeginsWithPredicateOperatorType=8 NSBetweenPredicateOperatorType=100 NSBinarySearchingFirstEqual=256 NSBinarySearchingInsertionIndex=1024 NSBinarySearchingLastEqual=512 NSCachesDirectory=13 NSCalendarMatchFirst=4096 NSCalendarMatchLast=8192 NSCalendarMatchNextTime=1024 NSCalendarMatchNextTimePreservingSmallerUnits=512 NSCalendarMatchPreviousTimePreservingSmallerUnits=256 NSCalendarMatchStrictly=2 NSCalendarSearchBackwards=4 NSCalendarUnitCalendar=1048576 NSCalendarUnitEra=2 NSCalendarUnitNanosecond=32768 NSCalendarUnitQuarter=2048 NSCalendarUnitTimeZone=2097152 NSCalendarUnitWeekOfMonth=4096 NSCalendarUnitWeekOfYear=8192 NSCalendarUnitWeekdayOrdinal=1024 NSCalendarUnitYearForWeekOfYear=16384 NSCalendarWrapComponents=1 NSCaseInsensitivePredicateOption=1 NSConstantValueExpressionType=0 NSContainsPredicateOperatorType=99 NSCoreServicesDirectory=10 NSCustomSelectorPredicateOperatorType=11 NSDataBase64DecodingIgnoreUnknownCharacters=1 NSDataBase64Encoding64CharacterLineLength=1 NSDataBase64Encoding76CharacterLineLength=2 NSDataBase64EncodingEndLineWithCarriageReturn=16 NSDataBase64EncodingEndLineWithLineFeed=32 NSDataSearchAnchored=2 NSDataSearchBackwards=1 NSDateComponentUndefined=9223372036854775807 NSDateFormatterFullStyle=4 NSDateFormatterLongStyle=3 NSDateFormatterMediumStyle=2 NSDateFormatterNoStyle=0 NSDateFormatterShortStyle=1 NSDayCalendarUnit=16 NSDemoApplicationDirectory=2 NSDesktopDirectory=12 NSDeveloperApplicationDirectory=3 NSDeveloperDirectory=6 NSDiacriticInsensitivePredicateOption=2 NSDirectPredicateModifier=0 NSDirectoryEnumerationSkipsHiddenFiles=4 NSDirectoryEnumerationSkipsPackageDescendants=2 NSDirectoryEnumerationSkipsSubdirectoryDescendants=1 NSDocumentDirectory=9 NSDocumentationDirectory=8 NSDownloadsDirectory=15 NSEndsWithPredicateOperatorType=9 NSEqualToPredicateOperatorType=4 NSEraCalendarUnit=2 NSEvaluatedObjectExpressionType=1 NSFunctionExpressionType=4 NSGreaterThanOrEqualToPredicateOperatorType=3 NSGreaterThanPredicateOperatorType=2 NSHourCalendarUnit=32 NSISO2022JPStringEncoding=21 NSISOLatin1StringEncoding=5 NSISOLatin2StringEncoding=9 NSInPredicateOperatorType=10 NSItemReplacementDirectory=99 NSJapaneseEUCStringEncoding=3 NSKeyPathExpressionType=3 NSKeyValueChangeInsertion=2 NSKeyValueChangeRemoval=3 NSKeyValueChangeReplacement=4 NSKeyValueIntersectSetMutation=3 NSKeyValueMinusSetMutation=2 NSKeyValueSetSetMutation=4 NSKeyValueUnionSetMutation=1 NSLessThanOrEqualToPredicateOperatorType=1 NSLessThanPredicateOperatorType=0 NSLibraryDirectory=5 NSLikePredicateOperatorType=7 NSLocalDomainMask=2 NSMacOSRomanStringEncoding=30 NSMatchesPredicateOperatorType=6 NSMaxXEdge=2 NSMaxYEdge=3 NSMinXEdge=0 NSMinYEdge=1 NSMinuteCalendarUnit=64 NSMonthCalendarUnit=8 NSMoviesDirectory=17 NSMusicDirectory=18 NSNEXTSTEPStringEncoding=2 NSNetworkDomainMask=4 NSNonLossyASCIIStringEncoding=7 NSNotEqualToPredicateOperatorType=5 NSNotPredicateType=0 NSNumberFormatterBehavior10_0=1000 NSNumberFormatterBehavior10_4=1040 NSNumberFormatterBehaviorDefault=0 NSNumberFormatterPadAfterPrefix=1 NSNumberFormatterPadAfterSuffix=3 NSNumberFormatterPadBeforePrefix=0 NSNumberFormatterPadBeforeSuffix=2 NSNumberFormatterRoundCeiling=0 NSNumberFormatterRoundDown=2 NSNumberFormatterRoundFloor=1 NSNumberFormatterRoundHalfDown=5 NSNumberFormatterRoundHalfEven=4 NSNumberFormatterRoundHalfUp=6 NSNumberFormatterRoundUp=3 NSNumberFormatterScientificStyle=4 NSNumberFormatterSpellOutStyle=5 NSOrPredicateType=2 NSPicturesDirectory=19 NSQuarterCalendarUnit=2048 NSSecondCalendarUnit=128 NSShiftJISStringEncoding=8 NSSymbolStringEncoding=6 NSSystemDomainMask=8 NSTextCheckingTypeAddress=16 NSTextCheckingTypeCorrection=512 NSTextCheckingTypeDash=128 NSTextCheckingTypeDate=8 NSTextCheckingTypeGrammar=4 NSTextCheckingTypeLink=32 NSTextCheckingTypeOrthography=1 NSTextCheckingTypePhoneNumber=2048 NSTextCheckingTypeQuote=64 NSTextCheckingTypeRegularExpression=1024 NSTextCheckingTypeReplacement=256 NSTextCheckingTypeSpelling=2 NSTextCheckingTypeTransitInformation=4096 NSTrashDirectory=102 NSURLErrorFileIsDirectory=-1101 NSUTF16BigEndianStringEncoding=2415919360 NSUTF16LittleEndianStringEncoding=2483028224 NSUTF32BigEndianStringEncoding=2550137088 NSUTF32LittleEndianStringEncoding=2617245952 NSUTF32StringEncoding=2348810496 NSUnicodeStringEncoding=10 NSUserDirectory=7 NSUserDomainMask=1 NSVariableExpressionType=2 NSWeekCalendarUnit=256 NSWeekOfMonthCalendarUnit=4096 NSWeekOfYearCalendarUnit=8192 NSWeekdayCalendarUnit=512 NSWeekdayOrdinalCalendarUnit=1024 NSWindowsCP1250StringEncoding=15 NSWindowsCP1251StringEncoding=11 NSWindowsCP1252StringEncoding=12 NSWindowsCP1253StringEncoding=13 NSWindowsCP1254StringEncoding=14 NSYearCalendarUnit=4 NSYearForWeekOfYearCalendarUnit=16384"
::constant ownTexts "NSArgumentDomain=NSArgumentDomain NSAssertionHandlerKey=NSAssertionHandlerKey NSCalendarIdentifierBuddhist=buddhist NSCalendarIdentifierChinese=chinese NSCalendarIdentifierCoptic=coptic NSCalendarIdentifierEthiopicAmeteAlem=ethiopic-amete-alem NSCalendarIdentifierEthiopicAmeteMihret=ethiopic NSCalendarIdentifierHebrew=hebrew NSCalendarIdentifierISO8601=iso8601 NSCalendarIdentifierIndian=indian NSCalendarIdentifierIslamic=islamic NSCalendarIdentifierIslamicCivil=islamic-civil NSCalendarIdentifierIslamicTabular=islamic-tbla NSCalendarIdentifierIslamicUmmAlQura=islamic-umalqura NSCalendarIdentifierJapanese=japanese NSCalendarIdentifierPersian=persian NSCalendarIdentifierRepublicOfChina=roc NSCharacterConversionException=NSCharacterConversionException NSErrorFailingURLStringKey=NSErrorFailingURLStringKey NSFileAppendOnly=NSFileAppendOnly NSFileDeviceIdentifier=NSFileDeviceIdentifier NSFileExtensionHidden=NSFileExtensionHidden NSFileGroupOwnerAccountID=NSFileGroupOwnerAccountID NSFileHFSCreatorCode=NSFileHFSCreatorCode NSFileHFSTypeCode=NSFileHFSTypeCode NSFileHandleConnectionAcceptedNotification=NSFileHandleConnectionAcceptedNotification NSFileHandleDataAvailableNotification=NSFileHandleDataAvailableNotification NSFileHandleNotificationDataItem=NSFileHandleNotificationDataItem NSFileHandleNotificationFileHandleItem=NSFileHandleNotificationFileHandleItem NSFileHandleNotificationMonitorModes=NSFileHandleNotificationMonitorModes NSFileHandleReadCompletionNotification=NSFileHandleReadCompletionNotification NSFileHandleReadToEndOfFileCompletionNotification=NSFileHandleReadToEndOfFileCompletionNotification NSFileImmutable=NSFileImmutable NSFileOwnerAccountID=NSFileOwnerAccountID NSFilePosixPermissions=NSFilePosixPermissions NSFileReferenceCount=NSFileReferenceCount NSFileSystemFileNumber=NSFileSystemFileNumber NSFileSystemFreeNodes=NSFileSystemFreeNodes NSFileSystemFreeSize=NSFileSystemFreeSize NSFileSystemNodes=NSFileSystemNodes NSFileSystemNumber=NSFileSystemNumber NSFileSystemSize=NSFileSystemSize NSFileTypeFifo=NSFileTypeFifo NSGlobalDomain=NSGlobalDomain NSItemProviderErrorDomain=NSItemProviderErrorDomain NSLocaleAlternateQuotationBeginDelimiterKey=kCFLocaleAlternateQuotationBeginDelimiterKey NSLocaleAlternateQuotationEndDelimiterKey=kCFLocaleAlternateQuotationEndDelimiterKey NSLocaleCalendar=kCFLocaleCalendarKey NSLocaleCalendarIdentifier=kCFLocaleCalendarIdentifierKey NSLocaleCollationIdentifier=kCFLocaleCollationIdentifierKey NSLocaleCollatorIdentifier=kCFLocaleCollatorIdentifierKey NSLocaleExemplarCharacterSet=kCFLocaleExemplarCharacterSetKey NSLocaleMeasurementSystem=kCFLocaleMeasurementSystemKey NSLocaleQuotationBeginDelimiterKey=kCFLocaleQuotationBeginDelimiterKey NSLocaleQuotationEndDelimiterKey=kCFLocaleQuotationEndDelimiterKey NSLocaleScriptCode=kCFLocaleScriptCodeKey NSLocaleVariantCode=kCFLocaleVariantCodeKey NSMACHErrorDomain=NSMACHErrorDomain NSOldStyleException=NSOldStyleException NSParseErrorException=NSParseErrorException NSPersonNameComponentDelimiter=NSPersonNameComponentDelimiter NSPersonNameComponentFamilyName=NSPersonNameComponentFamilyName NSPersonNameComponentGivenName=NSPersonNameComponentGivenName NSPersonNameComponentKey=NSPersonNameComponentKey NSPersonNameComponentMiddleName=NSPersonNameComponentMiddleName NSPersonNameComponentNickname=NSPersonNameComponentNickname NSPersonNameComponentPrefix=NSPersonNameComponentPrefix NSPersonNameComponentSuffix=NSPersonNameComponentSuffix NSPortReceiveException=NSPortReceiveException NSPortSendException=NSPortSendException NSRegistrationDomain=NSRegistrationDomain NSStreamSOCKSErrorDomain=NSStreamSOCKSErrorDomain NSStreamSOCKSProxyConfigurationKey=NSStreamSOCKSProxyConfigurationKey NSStreamSOCKSProxyHostKey=NSStreamSOCKSProxyHostKey NSStreamSOCKSProxyPasswordKey=NSStreamSOCKSProxyPasswordKey NSStreamSOCKSProxyPortKey=NSStreamSOCKSProxyPortKey NSStreamSOCKSProxyUserKey=NSStreamSOCKSProxyUserKey NSStreamSOCKSProxyVersion4=NSStreamSOCKSProxyVersion4 NSStreamSOCKSProxyVersion5=NSStreamSOCKSProxyVersion5 NSStreamSOCKSProxyVersionKey=NSStreamSOCKSProxyVersionKey NSStreamSocketSSLErrorDomain=NSStreamSocketSSLErrorDomain NSStreamSocketSecurityLevelKey=NSStreamSocketSecurityLevelKey NSStreamSocketSecurityLevelNegotiatedSSL=NSStreamSocketSecurityLevelNegotiatedSSL NSStreamSocketSecurityLevelNone=NSStreamSocketSecurityLevelNone NSStreamSocketSecurityLevelSSLv2=NSStreamSocketSecurityLevelSSLv2 NSStreamSocketSecurityLevelSSLv3=NSStreamSocketSecurityLevelSSLv3 NSStreamSocketSecurityLevelTLSv1=NSStreamSocketSecurityLevelTLSv1 NSSystemClockDidChangeNotification=NSSystemClockDidChangeNotification NSSystemTimeZoneDidChangeNotification=NSSystemTimeZoneDidChangeNotification NSTaskDidTerminateNotification=NSTaskDidTerminateNotification NSThreadDidStartNotification=NSThreadDidStartNotification NSThreadWillExitNotification=NSThreadWillExitNotification NSURLAddedToDirectoryDateKey=NSURLAddedToDirectoryDateKey NSURLApplicationIsScriptableKey=NSURLApplicationIsScriptableKey NSURLAttributeModificationDateKey=NSURLAttributeModificationDateKey NSURLContentAccessDateKey=NSURLContentAccessDateKey NSURLContentModificationDateKey=NSURLContentModificationDateKey NSURLCreationDateKey=NSURLCreationDateKey NSURLCustomIconKey=NSURLCustomIconKey NSURLDocumentIdentifierKey=NSURLDocumentIdentifierKey NSURLEffectiveIconKey=NSURLEffectiveIconKey NSURLErrorFailingURLErrorKey=NSURLErrorFailingURLErrorKey NSURLErrorFailingURLStringErrorKey=NSURLErrorFailingURLStringErrorKey NSURLFileAllocatedSizeKey=NSURLFileAllocatedSizeKey NSURLFileResourceIdentifierKey=NSURLFileResourceIdentifierKey NSURLFileResourceTypeKey=NSURLFileResourceTypeKey NSURLFileSecurityKey=NSURLFileSecurityKey NSURLFileSizeKey=NSURLFileSizeKey NSURLGenerationIdentifierKey=NSURLGenerationIdentifierKey NSURLHasHiddenExtensionKey=NSURLHasHiddenExtensionKey NSURLIsAliasFileKey=NSURLIsAliasFileKey NSURLIsApplicationKey=NSURLIsApplicationKey NSURLIsDirectoryKey=NSURLIsDirectoryKey NSURLIsExcludedFromBackupKey=NSURLIsExcludedFromBackupKey NSURLIsExecutableKey=NSURLIsExecutableKey NSURLIsHiddenKey=NSURLIsHiddenKey NSURLIsMountTriggerKey=NSURLIsMountTriggerKey NSURLIsPackageKey=NSURLIsPackageKey NSURLIsReadableKey=NSURLIsReadableKey NSURLIsRegularFileKey=NSURLIsRegularFileKey NSURLIsSymbolicLinkKey=NSURLIsSymbolicLinkKey NSURLIsSystemImmutableKey=NSURLIsSystemImmutableKey NSURLIsUbiquitousItemKey=NSURLIsUbiquitousItemKey NSURLIsUserImmutableKey=NSURLIsUserImmutableKey NSURLIsVolumeKey=NSURLIsVolumeKey NSURLIsWritableKey=NSURLIsWritableKey NSURLLabelColorKey=NSURLLabelColorKey NSURLLabelNumberKey=NSURLLabelNumberKey NSURLLinkCountKey=NSURLLinkCountKey NSURLLocalizedLabelKey=NSURLLocalizedLabelKey NSURLLocalizedNameKey=NSURLLocalizedNameKey NSURLLocalizedTypeDescriptionKey=NSURLLocalizedTypeDescriptionKey NSURLNameKey=NSURLNameKey NSURLParentDirectoryURLKey=NSURLParentDirectoryURLKey NSURLPathKey=NSURLPathKey NSURLPreferredIOBlockSizeKey=NSURLPreferredIOBlockSizeKey NSURLQuarantinePropertiesKey=NSURLQuarantinePropertiesKey NSURLTagNamesKey=NSURLTagNamesKey NSURLTotalFileAllocatedSizeKey=NSURLTotalFileAllocatedSizeKey NSURLTotalFileSizeKey=NSURLTotalFileSizeKey NSURLTypeIdentifierKey=NSURLTypeIdentifierKey NSURLUbiquitousItemContainerDisplayNameKey=NSURLUbiquitousItemContainerDisplayNameKey NSURLUbiquitousItemDownloadRequestedKey=NSURLUbiquitousItemDownloadRequestedKey NSURLUbiquitousItemDownloadingErrorKey=NSURLUbiquitousItemDownloadingErrorKey NSURLUbiquitousItemDownloadingStatusKey=NSURLUbiquitousItemDownloadingStatusKey NSURLUbiquitousItemHasUnresolvedConflictsKey=NSURLUbiquitousItemHasUnresolvedConflictsKey NSURLUbiquitousItemIsDownloadingKey=NSURLUbiquitousItemIsDownloadingKey NSURLUbiquitousItemIsUploadedKey=NSURLUbiquitousItemIsUploadedKey NSURLUbiquitousItemIsUploadingKey=NSURLUbiquitousItemIsUploadingKey NSURLUbiquitousItemUploadingErrorKey=NSURLUbiquitousItemUploadingErrorKey NSURLVolumeAvailableCapacityKey=NSURLVolumeAvailableCapacityKey NSURLVolumeCreationDateKey=NSURLVolumeCreationDateKey NSURLVolumeIdentifierKey=NSURLVolumeIdentifierKey NSURLVolumeIsAutomountedKey=NSURLVolumeIsAutomountedKey NSURLVolumeIsBrowsableKey=NSURLVolumeIsBrowsableKey NSURLVolumeIsEjectableKey=NSURLVolumeIsEjectableKey NSURLVolumeIsInternalKey=NSURLVolumeIsInternalKey NSURLVolumeIsJournalingKey=NSURLVolumeIsJournalingKey NSURLVolumeIsLocalKey=NSURLVolumeIsLocalKey NSURLVolumeIsReadOnlyKey=NSURLVolumeIsReadOnlyKey NSURLVolumeIsRemovableKey=NSURLVolumeIsRemovableKey NSURLVolumeLocalizedFormatDescriptionKey=NSURLVolumeLocalizedFormatDescriptionKey NSURLVolumeLocalizedNameKey=NSURLVolumeLocalizedNameKey NSURLVolumeMaximumFileSizeKey=NSURLVolumeMaximumFileSizeKey NSURLVolumeNameKey=NSURLVolumeNameKey NSURLVolumeResourceCountKey=NSURLVolumeResourceCountKey NSURLVolumeSupportsAdvisoryFileLockingKey=NSURLVolumeSupportsAdvisoryFileLockingKey NSURLVolumeSupportsCasePreservedNamesKey=NSURLVolumeSupportsCasePreservedNamesKey NSURLVolumeSupportsCaseSensitiveNamesKey=NSURLVolumeSupportsCaseSensitiveNamesKey NSURLVolumeSupportsExtendedSecurityKey=NSURLVolumeSupportsExtendedSecurityKey NSURLVolumeSupportsHardLinksKey=NSURLVolumeSupportsHardLinksKey NSURLVolumeSupportsJournalingKey=NSURLVolumeSupportsJournalingKey NSURLVolumeSupportsPersistentIDsKey=NSURLVolumeSupportsPersistentIDsKey NSURLVolumeSupportsRenamingKey=NSURLVolumeSupportsRenamingKey NSURLVolumeSupportsRootDirectoryDatesKey=NSURLVolumeSupportsRootDirectoryDatesKey NSURLVolumeSupportsSparseFilesKey=NSURLVolumeSupportsSparseFilesKey NSURLVolumeSupportsSymbolicLinksKey=NSURLVolumeSupportsSymbolicLinksKey NSURLVolumeSupportsVolumeSizesKey=NSURLVolumeSupportsVolumeSizesKey NSURLVolumeSupportsZeroRunsKey=NSURLVolumeSupportsZeroRunsKey NSURLVolumeTotalCapacityKey=NSURLVolumeTotalCapacityKey NSURLVolumeURLForRemountingKey=NSURLVolumeURLForRemountingKey NSURLVolumeURLKey=NSURLVolumeURLKey NSURLVolumeUUIDStringKey=NSURLVolumeUUIDStringKey NSUbiquitousKeyValueStoreChangeReasonKey=NSUbiquitousKeyValueStoreChangeReasonKey NSUbiquitousKeyValueStoreDidChangeExternallyNotification=NSUbiquitousKeyValueStoreDidChangeExternallyNotification NSUserDefaultsDidChangeNotification=NSUserDefaultsDidChangeNotification NSWillBecomeMultiThreadedNotification=NSWillBecomeMultiThreadedNotification NSLocaleIdentifier=kCFLocaleIdentifierKey NSLocaleLanguageCode=kCFLocaleLanguageCodeKey NSLocaleCountryCode=kCFLocaleCountryCodeKey NSLocaleCurrencyCode=kCFLocaleCurrencyCodeKey NSLocaleCurrencySymbol=kCFLocaleCurrencySymbolKey NSLocaleDecimalSeparator=kCFLocaleDecimalSeparatorKey NSLocaleGroupingSeparator=kCFLocaleGroupingSeparatorKey NSLocaleUsesMetricSystem=kCFLocaleUsesMetricSystemKey NSDecimalNumberExactnessException=NSDecimalNumberExactnessException NSDecimalNumberOverflowException=NSDecimalNumberOverflowException NSDecimalNumberUnderflowException=NSDecimalNumberUnderflowException NSDecimalNumberDivideByZeroException=NSDecimalNumberDivideByZeroException NSNegateBooleanTransformerName=NSNegateBoolean NSIsNilTransformerName=NSIsNil NSIsNotNilTransformerName=NSIsNotNil NSUnarchiveFromDataTransformerName=NSUnarchiveFromData NSKeyedUnarchiveFromDataTransformerName=NSKeyedUnarchiveFromData NSSecureUnarchiveFromDataTransformerName=NSSecureUnarchiveFromData NSStreamDataWrittenToMemoryStreamKey=NSStreamDataWrittenToMemoryStreamKey NSStreamFileCurrentOffsetKey=NSStreamFileCurrentOffsetKey NSXMLParserErrorDomain=NSXMLParserErrorDomain NSUndoManagerCheckpointNotification=NSUndoManagerCheckpointNotification NSUndoManagerDidOpenUndoGroupNotification=NSUndoManagerDidOpenUndoGroupNotification NSUndoManagerWillCloseUndoGroupNotification=NSUndoManagerWillCloseUndoGroupNotification NSUndoManagerDidCloseUndoGroupNotification=NSUndoManagerDidCloseUndoGroupNotification NSUndoManagerWillUndoChangeNotification=NSUndoManagerWillUndoChangeNotification NSUndoManagerDidUndoChangeNotification=NSUndoManagerDidUndoChangeNotification NSUndoManagerWillRedoChangeNotification=NSUndoManagerWillRedoChangeNotification NSUndoManagerDidRedoChangeNotification=NSUndoManagerDidRedoChangeNotification NSKeyedArchiveRootObjectKey=root NSBundleDidLoadNotification=NSBundleDidLoadNotification NSCurrentLocaleDidChangeNotification=NSCurrentLocaleDidChangeNotification NSDebugDescriptionErrorKey=NSDebugDescription NSFileGroupOwnerAccountName=NSFileGroupOwnerAccountName NSFileOwnerAccountName=NSFileOwnerAccountName NSFilePathErrorKey=NSFilePath NSFileTypeBlockSpecial=NSFileTypeBlockSpecial NSFileTypeCharacterSpecial=NSFileTypeCharacterSpecial NSFileTypeSocket=NSFileTypeSocket NSFileTypeSymbolicLink=NSFileTypeSymbolicLink NSFileTypeUnknown=NSFileTypeUnknown NSHelpAnchorErrorKey=NSHelpAnchor NSInconsistentArchiveException=NSInconsistentArchiveException NSInvalidArchiveOperationException=NSInvalidArchiveOperationException NSInvalidUnarchiveOperationException=NSInvalidUnarchiveOperationException NSInvocationOperationCancelledException=NSInvocationOperationCancelledException NSInvocationOperationVoidResultException=NSInvocationOperationVoidResultException NSKeyValueChangeIndexesKey=indexes NSKeyValueChangeNotificationIsPriorKey=notificationIsPrior NSLocalizedRecoveryOptionsErrorKey=NSLocalizedRecoveryOptions NSLocalizedRecoverySuggestionErrorKey=NSLocalizedRecoverySuggestion NSMachErrorDomain=NSMachErrorDomain NSRecoveryAttempterErrorKey=NSRecoveryAttempter NSStringEncodingErrorKey=NSStringEncoding NSURLErrorKey=NSURL NSUndefinedKeyException=NSUnknownKeyException"
::method moreConstant unguarded
  expose numbers texts
  use strict arg w
  if \var("numbers") then do
    numbers = .directory~new; do x over self~ownNumbers~makeArray(" "); parse var x a "=" b; numbers[a] = b; end
    texts = .directory~new; do x over self~ownTexts~makeArray(" "); parse var x a "=" b; texts[a] = b; end
  end
  if numbers~hasIndex(w) then do; if numbers[w] < 0 then return .OcV~new("long", numbers[w]); return .OcV~new("ulong", numbers[w]); end
  if texts~hasIndex(w) then do; x = texts[w]; if x~isA(.string) then do; x = self~newString(x); self~forGood(x); texts[w] = x; end; return .OcV~new("@NSString", x); end
  return self~moreConstant:super(w)
