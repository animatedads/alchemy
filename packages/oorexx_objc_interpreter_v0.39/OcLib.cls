/* OcLib.cls -- the wider Foundation: timers, threads, conditions, operations
 *  of one's own, addresses, caches and weak tables, property lists, texts
 *  with attributes, asserts. Time is the made-up clock of the run.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-25.
 */
::requires "OcText.cls"
::options digits 60

::class OcLib public subclass OcText
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"

::constant RI_NSObject "performSelector:withObject:afterDelay: performSelectorOnMainThread:withObject:waitUntilDone: performSelectorInBackground:withObject: validateValue:forKey:error: dictionaryWithValuesForKeys: mutableArrayValueForKey:"
::constant RC_NSObject "valueForKey: cancelPreviousPerformRequestsWithTarget: cancelPreviousPerformRequestsWithTarget:selector:object:"
::constant RI_NSTimer "invalidate isValid fire userInfo timeInterval setTolerance: tolerance fireDate"
::constant RC_NSTimer "scheduledTimerWithTimeInterval:target:selector:userInfo:repeats: timerWithTimeInterval:target:selector:userInfo:repeats: scheduledTimerWithTimeInterval:repeats:block: timerWithTimeInterval:repeats:block:"
::constant RI_NSRunLoop "addTimer:forMode: runMode:beforeDate:"
::constant RI_NSThread "init main initWithTarget:selector:object: initWithBlock: start isFinished isExecuting cancel isCancelled setName: name isMainThread setQualityOfService: setStackSize: threadDictionary description threadPriority setThreadPriority: stackSize"
::constant RC_NSThread "detachNewThreadSelector:toTarget:withObject: detachNewThreadWithBlock: currentThread mainThread sleepUntilDate: isMultiThreaded exit threadPriority setThreadPriority:"
::constant RI_NSCondition "init lock unlock tryLock wait waitUntilDate: signal broadcast setName: name"
::constant RI_NSConditionLock "init initWithCondition: condition lock unlock tryLock lockWhenCondition: unlockWithCondition: tryLockWhenCondition: lockWhenCondition:beforeDate: lockBeforeDate: setName:"
::constant RI_NSOperation "init main isReady isExecuting isConcurrent isAsynchronous setQueuePriority: queuePriority setName: name dependencies removeDependency: completionBlock setQualityOfService:"
::constant RI_NSBlockOperation "executionBlocks"
::constant RI_NSOperationQueue "cancelAllOperations operations setSuspended: isSuspended setQualityOfService: addBarrierBlock:"
::constant RI_NSFileManager "attributesOfItemAtPath:error: contentsEqualAtPath:andPath: isExecutableFileAtPath: isDeletableFileAtPath: temporaryDirectory subpathsAtPath:"
::constant RC_NSString "stringWithContentsOfFile:"
::method xc_nsstring_stringWithContentsOfFile_ unguarded
  use strict arg c, args
  s = self~readFile(args[1]~v, self~nilObject); if s == .nil then return .OcV~new("@NSString", .nil); return self~ns(s)
::constant RI_NSCache "init objectForKey: setObject:forKey: setObject:forKey:cost: removeObjectForKey: removeAllObjects name setName: countLimit setCountLimit: totalCostLimit setTotalCostLimit: objectForKeyedSubscript: setObject:forKeyedSubscript:"
::constant RI_NSMapTable "init initWithKeyOptions:valueOptions:capacity: objectForKey: setObject:forKey: removeObjectForKey: removeAllObjects count keyEnumerator objectEnumerator dictionaryRepresentation"
::constant RC_NSMapTable "strongToStrongObjectsMapTable weakToStrongObjectsMapTable strongToWeakObjectsMapTable weakToWeakObjectsMapTable mapTableWithKeyOptions:valueOptions:"
::constant RI_NSHashTable "init initWithOptions:capacity: addObject: removeObject: containsObject: member: removeAllObjects count allObjects anyObject objectEnumerator setRepresentation countByEnumeratingWithState:objects:count:"
::constant RC_NSHashTable "weakObjectsHashTable hashTableWithOptions:"
::constant RI_NSURL "initWithString: initFileURLWithPath: absoluteString relativeString relativePath absoluteURL baseURL scheme host port path query fragment user password lastPathComponent pathExtension pathComponents isFileURL URLByAppendingPathComponent: URLByAppendingPathComponent:isDirectory: URLByAppendingPathExtension: URLByDeletingLastPathComponent URLByDeletingPathExtension isEqual: hash description copy"
::constant RC_NSURL "URLWithString: URLWithString:relativeToURL: fileURLWithPath: fileURLWithPath:isDirectory:"
::constant RI_NSURLComponents "init initWithString: scheme host port path query fragment user password setScheme: setHost: setPort: setPath: setQuery: setFragment: setUser: setPassword: queryItems setQueryItems: string URL percentEncodedQuery percentEncodedPath"
::constant RC_NSURLComponents "componentsWithString: componentsWithURL:resolvingAgainstBaseURL:"
::constant RI_NSURLQueryItem "initWithName:value: name value isEqual: description"
::constant RC_NSURLQueryItem "queryItemWithName:value:"
::constant RI_NSString "stringByAddingPercentEncodingWithAllowedCharacters: stringByRemovingPercentEncoding"
::constant RC_NSCharacterSet "URLQueryAllowedCharacterSet URLPathAllowedCharacterSet URLHostAllowedCharacterSet URLFragmentAllowedCharacterSet URLUserAllowedCharacterSet URLPasswordAllowedCharacterSet"
::constant RC_NSPropertyListSerialization "dataWithPropertyList:format:options:error: propertyListWithData:options:format:error: propertyList:isValidForFormat:"
::constant RI_NSArray "writeToFile:atomically: initWithContentsOfFile:"
::constant RC_NSArray "arrayWithContentsOfFile:"
::constant RI_NSDictionary "fileSize fileType writeToFile:atomically: initWithContentsOfFile:"
::constant RC_NSDictionary "dictionaryWithContentsOfFile:"
::constant RI_NSAttributedString "initWithString: initWithString:attributes: initWithAttributedString: string length attributesAtIndex:effectiveRange: attribute:atIndex:effectiveRange: attributedSubstringFromRange: isEqualToAttributedString: isEqual: hash enumerateAttributesInRange:options:usingBlock: enumerateAttribute:inRange:options:usingBlock: description copy mutableCopy"
::constant RI_NSMutableAttributedString "addAttribute:value:range: addAttributes:range: removeAttribute:range: setAttributes:range: appendAttributedString: replaceCharactersInRange:withString: replaceCharactersInRange:withAttributedString: insertAttributedString:atIndex: deleteCharactersInRange: setAttributedString: beginEditing endEditing"
::constant RI_NSBundle "bundleIdentifier infoDictionary objectForInfoDictionaryKey: pathForResource:ofType: URLForResource:withExtension: localizedStringForKey:value:table: bundlePath"
::constant RC_NSBundle "mainBundle bundleForClass:"
::constant libTypes "isValid=bool timeInterval=double tolerance=double runMode:beforeDate:=bool isFinished=bool isExecuting=bool isCancelled=bool isMainThread=bool isMultiThreaded=bool tryLock=bool waitUntilDate:=bool condition=long tryLockWhenCondition:=bool isReady=bool isConcurrent=bool isAsynchronous=bool queuePriority=long isSuspended=bool countLimit=ulong totalCostLimit=ulong count=ulong containsObject:=bool isFileURL=bool propertyList:isValidForFormat:=bool writeToFile:atomically:=bool length=ulong isEqualToAttributedString:=bool validateValue:forKey:error:=bool main=void indexAtPosition:=ulong usesGroupingSeparator=bool minimumFractionDigits=ulong maximumFractionDigits=ulong objCType=cstr getValue:=void getValue:size:=void fileSize=ulong contentsEqualAtPath:andPath:=bool isExecutableFileAtPath:=bool isDeletableFileAtPath:=bool invalidate=void fire=void start=void cancel=void lock=void unlock=void wait=void signal=void broadcast=void"

::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass)
  k = "RI_"; if ofClass then k = "RC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  return l
::method nativeAnswer unguarded
  use strict arg sel
  p = (" "self~libTypes" ")~pos(" "sel"="); if p > 0 then return self~libTypes~substr(p + sel~length + 1)~word(1)
  return self~nativeAnswer:super(sel)

/* ---- asserts: NSParameterAssert and assert come here through macros ---- */
::constant libNames "NSAssert NSCAssert NSAssert1 NSAssert2 NSAssert3 NSCAssert1 NSCAssert2 sleep usleep"
::constant libMore "strtok_r strtoll strtoull atoll strcasecmp strncasecmp strndup strnlen iscntrl strcoll strpbrk strsep memchr bzero strlcpy strlcat difftime getenv asprintf CFAbsoluteTimeGetCurrent CACurrentMediaTime NSSwapInt htonl ntohl htons ntohs CFRetain CFRelease CFBridgingRetain CFBridgingRelease NSProtocolFromString"
::method cFunction unguarded
  use strict arg w
  if wordpos(w, self~libNames self~libMore) > 0 then return .true
  return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  if w~pos("Assert") > 0 & wordpos(w, "NSAssert NSCAssert NSAssert1 NSAssert2 NSAssert3 NSCAssert1 NSCAssert2") > 0 then do
    if w~left(8) == "NSAssert" then if self~find("self") == .nil then self~refuse("UNDECLARED", w "names self and _cmd, and a function has neither: here it is" w~changeStr("NSAssert", "NSCAssert"))
    if self~truth(self~eval(nodes[1])) then return .OcV~new("void", .nil)
    a = .array~new; do i = 2 to nodes~items; a~append(self~eval(nodes[i])); end
    m = "Assertion failed"; if a~items > 0 then if \self~isNull(a[1]) then m = self~format(self~text(a[1]~v), a, 2)
    self~throwNew("NSInternalInconsistencyException", m)
  end
  if w == "sleep" | w == "usleep" then do
    n = self~convert(self~eval(nodes[1]), "uint"); if w == "sleep" then n = n * 1000000
    self~slept(self~clockRead + n * 1000); return .OcV~new("uint", 0)
  end
  if wordpos(w, self~libMore) = 0 then return self~callC:super(w, nodes)
  a = .array~new; do n over nodes; a~append(self~eval(n)); end
  need = word("3 3 3 1 2 3 2 2 1 2 2 2 3 2 3 3 2 1 2 0 0 1 1 1 1 1 1 1 1 1 1", wordpos(w, self~libMore)); if a~items < need then self~refuse("ARGUMENTS", w "is given" a~items "argument(s)")
  if self~keepJournal then do x over a; self~markTouched(x~v); end
  v = self~sendWith("l_" || w, .array~of(a)); if self~keepJournal then do x over a; self~markTouched(x~v); end
  return v
::method l_strtok_r private unguarded
  use strict arg a
  c = self~pointed(a[3]); x = a[1]; if x~v == .nil then x = self~load(c); if x~v == .nil then return .OcV~new("cstr", .nil)
  s = self~txt(x); f = self~txt(a[2]); p = s~verify(f); if p = 0 then do; self~store(c, .OcV~new("cstr", .nil)); return .OcV~new("cstr", .nil); end
  start = self~onward(x, p); e = s~verify(f, "M", p); if e = 0 then do; self~store(c, .OcV~new("cstr", .nil)); return start; end
  q = self~convert(x, "^char"); if q~cells[q~at]~const then self~refuse("CONST", "strtok_r writes into a string literal")
  self~store(q~cells[q~at + e - 1], .OcV~new("int", 0)); self~store(c, .OcV~new("cstr", .OcPtr~new(q~cells, q~at + e))); return start
::method l_strsep private unguarded
  use strict arg a
  c = self~pointed(a[1]); x = self~load(c); if x~v == .nil then return .OcV~new("cstr", .nil)
  s = self~txt(x); e = s~verify(self~txt(a[2]), "M"); if e = 0 then do; self~store(c, .OcV~new("cstr", .nil)); return x; end
  q = self~convert(x, "^char"); if q~cells[q~at]~const then self~refuse("CONST", "strsep writes into a string literal")
  self~store(q~cells[q~at + e - 1], .OcV~new("int", 0)); self~store(c, .OcV~new("cstr", .OcPtr~new(q~cells, q~at + e))); return x
::method l_strtoll private unguarded
  use strict arg a
  return self~toNumber(a, "long", self~convert(a[3], "int"))
::method l_strtoull private unguarded
  use strict arg a
  return self~toNumber(a, "ulong", self~convert(a[3], "int"))
::method l_atoll private unguarded
  use strict arg a
  return self~toNumber(a, "long", 10)
::method byteOrder private unguarded
  use strict arg x, y
  if x == y then return .OcV~new("int", 0)
  do i = 1 to max(x~length, y~length); d = x~substr(i, 1, "00"x)~c2d - y~substr(i, 1, "00"x)~c2d; if d \= 0 then return .OcV~new("int", d); end; return .OcV~new("int", 0)
::method l_strcasecmp private unguarded
  use strict arg a
  return self~byteOrder(self~txt(a[1])~lower, self~txt(a[2])~lower)
::method l_strncasecmp private unguarded
  use strict arg a
  n = self~convert(a[3], "ulong"); x = self~txt(a[1]); y = self~txt(a[2]); return self~byteOrder(x~left(min(n, x~length))~lower, y~left(min(n, y~length))~lower)
::method l_strcoll private unguarded
  use strict arg a
  return self~byteOrder(self~txt(a[1]), self~txt(a[2]))
::method l_strndup private unguarded
  use strict arg a
  s = self~txt(a[1]); s = s~left(min(s~length, self~convert(a[2], "ulong"))); x = self~grant(s~length + 1, .false, "strndup"); p = .OcV~new("^char", self~shaped(x~v, "^char")); self~putText(p, s); return .OcV~new("cstr", p~v)
::method l_strnlen private unguarded
  use strict arg a
  return .OcV~new("ulong", min(self~convert(a[2], "ulong"), self~txt(a[1])~length))
::method l_iscntrl private unguarded
  use strict arg a
  return self~kindOfChar(a, "00"x~xrange("1f"x) || "7f"x)
::method l_strpbrk private unguarded
  use strict arg a
  return self~onward(a[1], self~txt(a[1])~verify(self~txt(a[2]), "M"))
::method l_memchr private unguarded
  use strict arg a
  p = self~convert(a[1], "^char"); n = self~convert(a[3], "ulong"); w = self~convert(a[2], "uchar")
  do i = 0 to n - 1
    if p~at + i > p~cells~items then self~refuse("OUT_OF_BOUNDS", "memchr reads past" p~cells[1]~name)
    if self~wrap(self~load(p~cells[p~at + i])~v, "uchar") = w then return .OcV~new("^void", .OcPtr~new(p~cells, p~at + i))
  end
  return .OcV~new("^void", .nil)
::method l_bzero private unguarded
  use strict arg a
  self~f_memset(.array~of(a[1], .OcV~new("int", 0), a[2])); return self~void
::method l_strlcpy private unguarded
  use strict arg a, from = 0
  s = self~txt(a[2]); n = self~convert(a[3], "ulong"); q = self~convert(a[1], "^char"); if from >= n then return .OcV~new("ulong", n + s~length)
  t = s~left(min(s~length, n - from - 1)) || "00"x
  if q~at + from + t~length - 1 > q~cells~items then self~refuse("OUT_OF_BOUNDS", "strlcpy writes past" q~cells[1]~name)
  do i = 1 to t~length; self~store(q~cells[q~at + from + i - 1], .OcV~new("int", t~subchar(i)~c2d)); end
  return .OcV~new("ulong", from + s~length)
::method l_strlcat private unguarded
  use strict arg a
  return self~l_strlcpy(a, self~txt(a[1])~length)
::method l_difftime private unguarded
  use strict arg a
  return .OcV~new("double", self~convert(a[1], "long") - self~convert(a[2], "long"))
::method l_getenv private unguarded
  use strict arg a
  self~note("ENVIRONMENT", "getenv(""" || self~txt(a[1]) || """): there is no environment here, so NULL"); return .OcV~new("cstr", .nil)
::method l_asprintf private unguarded
  use strict arg a
  s = self~format(self~txt(a[2]), a, 3); x = self~grant(s~length + 1, .false, "asprintf"); p = .OcV~new("^char", self~shaped(x~v, "^char")); self~putText(p, s); self~store(self~pointed(a[1]), .OcV~new("cstr", p~v)); return .OcV~new("int", s~length)
::method l_CFAbsoluteTimeGetCurrent private unguarded
  use strict arg a
  return .OcV~new("double", .OcFloat~round(self~xc_nsdate_date(.nil, .array~new)~v~data~v - 978307200))
::method l_CACurrentMediaTime private unguarded
  use strict arg a
  return self~l_CFAbsoluteTimeGetCurrent(a)
::method l_NSSwapInt private unguarded
  use strict arg a
  return .OcV~new("uint", self~convert(a[1], "uint")~d2c(4)~reverse~c2d)
::method l_htonl private unguarded
  use strict arg a
  return self~l_NSSwapInt(a)
::method l_ntohl private unguarded
  use strict arg a
  return self~l_NSSwapInt(a)
::method l_htons private unguarded
  use strict arg a
  return .OcV~new("ushort", self~convert(a[1], "ushort")~d2c(2)~reverse~c2d)
::method l_ntohs private unguarded
  use strict arg a
  return self~l_htons(a)
::method l_CFRetain private unguarded
  use strict arg a
  if \a[1]~v~isA(.OcObject) then self~refuse("NULL_POINTER", "CFRetain of NULL"); self~living(a[1]~v); self~keep(a[1]~v); return a[1]
::method l_CFRelease private unguarded
  use strict arg a
  if \a[1]~v~isA(.OcObject) then self~refuse("NULL_POINTER", "CFRelease of NULL"); self~living(a[1]~v); self~drop(a[1]~v); return self~void
::method l_CFBridgingRetain private unguarded
  use strict arg a
  if a[1]~v~isA(.OcObject) then self~keep(a[1]~v); return .OcV~new("^void", a[1]~v)
::method l_CFBridgingRelease private unguarded
  use strict arg a
  if a[1]~v~isA(.OcObject) then do; self~living(a[1]~v); self~fresh(a[1]~v); end; return .OcV~new("@", a[1]~v)
::method l_NSProtocolFromString private unguarded
  use strict arg a
  self~refuse("NOT_HERE", "NSProtocolFromString")

::constant textNames "NSFileSize NSFileType NSFileTypeDirectory NSFileTypeRegular NSFileModificationDate NSFileCreationDate NSOSStatusErrorDomain NSURLErrorDomain NSMallocException NSObjectInaccessibleException NSObjectNotAvailableException NSDestinationInvalidException NSPortTimeoutException NSFileHandleOperationException"
::constant sizeNames "NSFileNoSuchFileError=4 NSFileReadNoSuchFileError=260 NSFileReadUnknownError=256 NSFileWriteUnknownError=512 NSFileWriteNoPermissionError=513 NSFileReadCorruptFileError=259 NSFormattingError=2048 NSKeyValueValidationError=1024 NSAtomicWrite=1 NSWidthInsensitiveSearch=256 NSForcedOrderingSearch=512 NSPropertyListReadCorruptError=3840 NSPropertyListWriteInvalidError=3852 NSISO8601DateFormatWithInternetDateTime=1907"
::method moreConstant unguarded
  use strict arg w
  if wordpos(w, self~textNames) > 0 then do; o = self~newString(w); self~forGood(o); return .OcV~new("@NSString", o); end
  if w == "NSUndefinedKeyException" then do; o = self~newString("NSUnknownKeyException"); self~forGood(o); return .OcV~new("@NSString", o); end
  p = (" "self~sizeNames" ")~pos(" "w"="); if p > 0 then return .OcV~new("long", self~sizeNames~substr(p + w~length + 1)~word(1))
  return self~moreConstant:super(w)
/* ---- work that is no block of the author's, carried out like one ---- */
/* what is to be done is an object of the library's own. Without ARC it does not stand in the program's pool, or
   what it keeps would live as long as that; whoever takes it over says so */
::method workBox private unguarded
  expose loose
  if self~arc then return self~boxFor("NSObject"); if \var("loose") then loose = .array~new
  o = self~create("NSObject"); o~data = .directory~new; loose~append(o); return o
::method takenOver unguarded
  expose loose
  use strict arg o, drop = .true
  if self~arc | \var("loose") then return; i = loose~index(o); if i == .nil then return; loose~delete(i); if drop then self~drop(o)
::method work private unguarded
  use strict arg kind, a = .nil, b = .nil, sel = "", n = 0
  o = self~workBox; d = o~data; d["work"] = kind; self~put2(o, "a", a); self~put2(o, "b", b); d["sel"] = sel; d["n"] = n
  return o
::method carryWork unguarded
  use strict arg o
  d = o~data; a = .nil; if d~hasIndex("a") then a = d["a"]; b = .nil; if d~hasIndex("b") then b = d["b"]
  select case d["work"]
    when "tell" then self~callBlock(d["a"], .array~of(.OcV~new("@NSNotification", d["b"])))
    when "perform" then do
      if d~hasIndex("off") then return self~void
      l = .array~new; if d["sel"]~countStr(":") = 1 then l~append(.OcV~new("@", b))
      self~send(.OcV~new("@", a), d["sel"], l); if d["n"]~isA(.OcObject) then do; d["n"]~data["done"] = 1; self~put2(d["n"], "target", .nil); self~put2(d["n"], "arg", .nil); end
    end
    when "block" then do; self~callBlock(a, .array~new); if b~isA(.OcObject) then do; b~data["done"] = 1; self~put2(b, "block", .nil); self~put2(o, "a", .nil); end; end
    when "timer" then if a~data["valid"] then self~ring(a)
    when "operation" then do; self~send(.OcV~new("@", a), "start", .array~new); self~afterStart(a); end
    when "main" then do; self~send(.OcV~new("@", a), "main", .array~new); a~data["done"] = 1; end
  end
  return self~void
::method mainQueue private unguarded
  return self~f_dispatch_get_main_queue(.array~new)~v~data
::method timerLeft unguarded                                /* a timer the run loop still has at the end */
  use strict arg t
  if \t~block~isA(.OcObject) then return .false; d = t~block~data; if \d~isA(.directory) then return .false; if d["work"] \== "timer" then return .false
  o = d["a"]; if \o~data["valid"] then return .true
  self~note("TIMER_LEFT", "a timer is set here and never invalidated: the run loop keeps it, and it keeps its target, whose dealloc cannot come", t~line); return .true
::method moment private unguarded                           /* seconds to the clock of the run */
  use strict arg s
  if s == "INF" | s == "NAN" then return 10 ** 28
  return self~clockRead + max(0, (s * 1000000000)~round)
::method dateMoment private unguarded
  use strict arg d
  if d == .nil then return self~clockAt
  v = d~data~v; if v == "INF" then return 10 ** 28
  n = (v - self~clockBase) * 1000000000; m = n % 1; if m < n then m = m + 1; return max(0, m)      /* never before it: who waits until then asks again whether it is over */

/* ---- NSTimer and the run loop ---- */
::method timer private unguarded
  use strict arg s, target, sel, info, repeats, block = .nil
  o = self~boxFor("NSTimer"); d = o~data
  s = self~convert(s, "double"); if s <= 0 then s = 0.0001; d["every"] = s
  self~put2(o, "target", target); d["sel"] = sel; self~put2(o, "info", info); d["repeats"] = repeats; d["valid"] = .true; d["at"] = self~moment(s); d["set"] = .false
  if block \== .nil then self~putCopy(o, "block", block)
  return o
::method setGoing private unguarded
  use strict arg o
  d = o~data; if d["set"] | \d["valid"] then return; d["set"] = .true
  self~submit(self~mainQueue, self~work("timer", o), .nil, max(1, d["at"]))
::method ring private unguarded
  use strict arg o
  d = o~data; d["set"] = .false; if \d["repeats"] then d["last"] = 1
  self~keep(o)
  if d~hasIndex("block") then self~callBlock(d["block"], .array~of(.OcV~new("@NSTimer", o)))
  else do; l = .array~new; if d["sel"]~countStr(":") = 1 then l~append(.OcV~new("@NSTimer", o)); self~send(.OcV~new("@", d["target"]), d["sel"], l); end
  if d["repeats"] & d["valid"] then do; d["at"] = d["at"] + (d["every"] * 1000000000)~round; self~setGoing(o); end
  else self~xi_nstimer_invalidate(o, .array~new)
  self~drop(o)
::method xc_nstimer_timerWithTimeInterval_target_selector_userInfo_repeats_ unguarded
  use strict arg c, args
  return .OcV~new("@NSTimer", self~timer(args[1], args[2]~v, args[3]~v, args[4]~v, self~truth(args[5])))
::method xc_nstimer_scheduledTimerWithTimeInterval_target_selector_userInfo_repeats_ unguarded
  use strict arg c, args
  v = self~xc_nstimer_timerWithTimeInterval_target_selector_userInfo_repeats_(c, args); self~setGoing(v~v); return v
::method xc_nstimer_timerWithTimeInterval_repeats_block_ unguarded
  use strict arg c, args
  return .OcV~new("@NSTimer", self~timer(args[1], .nil, "", .nil, self~truth(args[2]), args[3]~v))
::method xc_nstimer_scheduledTimerWithTimeInterval_repeats_block_ unguarded
  use strict arg c, args
  v = self~xc_nstimer_timerWithTimeInterval_repeats_block_(c, args); self~setGoing(v~v); return v
::method xi_nstimer_invalidate unguarded
  use strict arg o, args
  o~data["valid"] = .false; self~put2(o, "target", .nil); self~put2(o, "info", .nil); self~put2(o, "block", .nil); return self~void
::method xi_nstimer_isValid unguarded
  use strict arg o, args
  return self~bool(o~data["valid"])
::method xi_nstimer_fire unguarded
  use strict arg o, args
  if o~data["valid"] then do; was = o~data["at"]; r = o~data["set"]; o~data["set"] = .true; d = o~data; self~keep(o)
    if d~hasIndex("block") then self~callBlock(d["block"], .array~of(.OcV~new("@NSTimer", o)))
    else do; l = .array~new; if d["sel"]~countStr(":") = 1 then l~append(.OcV~new("@NSTimer", o)); self~send(.OcV~new("@", d["target"]), d["sel"], l); end
    d["set"] = r; if \d["repeats"] then self~xi_nstimer_invalidate(o, args); self~drop(o)
  end
  return self~void
::method xi_nstimer_userInfo unguarded
  use strict arg o, args
  if \o~data~hasIndex("info") then return self~nilObject; return self~lent(o~data["info"])
::method xi_nstimer_timeInterval unguarded
  use strict arg o, args
  if \o~data["repeats"] then return .OcV~new("double", 0); return .OcV~new("double", o~data["every"])
::method xi_nstimer_setTolerance_ unguarded
  use strict arg o, args
  o~data["tol"] = self~convert(args[1], "double"); return self~void
::method xi_nstimer_tolerance unguarded
  use strict arg o, args
  if o~data~hasIndex("tol") then return .OcV~new("double", o~data["tol"]); return .OcV~new("double", 0)
::method xi_nstimer_fireDate unguarded
  use strict arg o, args
  return self~dateAt(self~clockBase + o~data["at"] / 1000000000)
::method dateAt private unguarded
  use strict arg s
  o = self~create("NSDate"); o~data = self~stamp(s); self~fresh(o); return .OcV~new("@NSDate", o)
::method xi_nsrunloop_addTimer_forMode_ unguarded
  use strict arg o, args
  self~setGoing(args[1]~v); return self~void
::method xi_nsrunloop_runUntilDate_ unguarded
  use strict arg o, args
  self~runLoop(self~dateMoment(args[1]~v)); return self~void
::method xi_nsrunloop_runMode_beforeDate_ unguarded
  use strict arg o, args
  self~heedStop; r = self~runLoop(self~dateMoment(args[2]~v), .true); return self~bool(self~wasHalted | r)
::method xc_nsthread_sleepForTimeInterval_ unguarded
  use strict arg c, args
  self~slept(self~moment(self~convert(args[1], "double"))); return self~void
::method xc_nsthread_sleepUntilDate_ unguarded
  use strict arg c, args
  self~slept(self~dateMoment(args[1]~v)); return self~void

/* ---- performSelector later, on main, elsewhere ---- */
::method lastWork private unguarded
  expose performs
  if \var("performs") then return .nil; if performs~items = 0 then return .nil; return performs~lastItem
::method later2 private unguarded
  expose performs
  use strict arg q, o, sel, x, at = 0
  if \var("performs") then performs = .array~new
  w = self~work("perform", o, x, sel); t = self~submit(q, w, .nil, at); if at > 0 then do; w~data["mine"] = t; performs~append(w); end
  return w
::method xi_nsobject_performSelector_withObject_afterDelay_ unguarded
  use strict arg o, args
  self~later2(self~mainQueue, o, args[1]~v, args[2]~v, max(1, self~moment(self~convert(args[3], "double")))); return self~void
::method callOff private unguarded                         /* it will not be done: target and argument are let go now */
  expose performs
  use strict arg w
  w~data["off"] = 1; still = .array~new; do x over performs; if x \== w & \x~dead then still~append(x); end; performs = still; self~withdraw(w~data["mine"])
::method workAs private unguarded
  use strict arg o, args
  return self~work("perform", o, args[2]~v, args[1]~v)
::method xc_nsobject_cancelPreviousPerformRequestsWithTarget_ unguarded
  expose performs
  use strict arg c, args
  if var("performs") then do w over performs~copy; if \w~dead then if w~data~hasIndex("a") then if w~data["a"] == args[1]~v then self~callOff(w); end
  return self~void
::method xc_nsobject_cancelPreviousPerformRequestsWithTarget_selector_object_ unguarded
  expose performs
  use strict arg c, args
  if var("performs") then do w over performs~copy
    if w~dead then iterate; if \w~data~hasIndex("a") then iterate; if w~data["a"] \== args[1]~v | w~data["sel"] \== args[2]~v then iterate
    x = .nil; if w~data~hasIndex("b") then x = w~data["b"]; y = args[3]~v
    if x == .nil | y == .nil then same = x == y; else same = self~same(x, y); if same then self~callOff(w)
  end
  return self~void
::method xi_nsobject_performSelectorOnMainThread_withObject_waitUntilDone_ unguarded
  use strict arg o, args
  if self~truth(args[3]) then do
    if self~truth(self~xc_nsthread_isMainThread(.nil, .array~new)) then do; w = self~work("perform", o, args[2]~v, args[1]~v); self~carryWork(w); self~takenOver(w); return self~void; end
    self~f_dispatch_sync(.array~of(self~f_dispatch_get_main_queue(.array~new), .OcV~new("@", self~workAs(o, args)))); return self~void
  end
  self~later2(self~mainQueue, o, args[1]~v, args[2]~v); return self~void
::method xi_nsobject_performSelectorInBackground_withObject_ unguarded
  use strict arg o, args
  self~later2(.OcQueue~new("a thread", .true), o, args[1]~v, args[2]~v); return self~void

/* ---- NSThread ---- */
::method threadObject private unguarded
  use strict arg target, sel, x, block = .nil
  o = self~boxFor("NSThread"); self~put2(o, "target", target); o~data["sel"] = sel; self~put2(o, "arg", x); o~data["done"] = 0
  if block \== .nil then self~putCopy(o, "block", block)
  return o
::method xc_nsthread_detachNewThreadSelector_toTarget_withObject_ unguarded
  use strict arg c, args
  o = self~threadObject(args[2]~v, args[1]~v, args[3]~v); self~xi_nsthread_start(o, .array~new); return self~void
::method xc_nsthread_detachNewThreadWithBlock_ unguarded
  use strict arg c, args
  o = self~threadObject(.nil, "", .nil, args[1]~v); self~xi_nsthread_start(o, .array~new); return self~void
::method xi_nsthread_initWithTarget_selector_object_ unguarded
  use strict arg o, args
  self~boxFor("NSThread", o); self~put2(o, "target", args[1]~v); o~data["sel"] = args[2]~v; self~put2(o, "arg", args[3]~v); o~data["done"] = 0; return .OcV~new("@NSThread", o)
::method xi_nsthread_initWithBlock_ unguarded
  use strict arg o, args
  self~boxFor("NSThread", o); self~putCopy(o, "block", args[1]~v); o~data["done"] = 0; return .OcV~new("@NSThread", o)
::method xi_nsthread_init unguarded
  use strict arg o, args
  self~boxFor("NSThread", o); o~data["done"] = 0; return .OcV~new("@NSThread", o)
::method xi_nsthread_main unguarded                        /* the block or the message; a class of one's own has its own main instead */
  use strict arg o, args
  d = o~data; if d~hasIndex("block") then self~callBlock(d["block"], .array~new)
  else if d~hasIndex("target") then do; l = .array~new; if d["sel"]~countStr(":") = 1 then do; x = .nil; if d~hasIndex("arg") then x = d["arg"]; l~append(.OcV~new("@", x)); end; self~send(.OcV~new("@", d["target"]), d["sel"], l); end
  return self~void
::method xi_nsthread_start unguarded
  use strict arg o, args
  d = o~data; if \d~isA(.directory) then self~refuse("NOT_HERE", "an NSThread that was never told what to do"); if d~hasIndex("task") then self~throwNew("NSInvalidArgumentException", "*** -[NSThread start]: attempt to start the thread again")
  if self~own(o~cls, "main") then do; w = self~work("perform", o, .nil, "main"); w~data["n"] = o; q = .OcQueue~new("a thread", .true); d["task"] = self~submit(q, w); self~nameThread(d["task"]~id, o); return self~void; end
  if \d~hasIndex("block") & \d~hasIndex("target") then do; d["task"] = 0; d["done"] = 1; return self~void; end      /* its main does nothing */
  if d~hasIndex("block") then w = self~work("block", d["block"], o)
  else do; x = .nil; if d~hasIndex("arg") then x = d["arg"]; w = self~work("perform", d["target"], x, d["sel"]); w~data["n"] = o; end
  q = .OcQueue~new("a thread", .true); d["task"] = self~submit(q, w); self~nameThread(d["task"]~id, o); return self~void
::method nameThread private unguarded
  expose threadsById
  use strict arg id, o
  if \var("threadsById") then threadsById = .directory~new; threadsById[id] = o; self~keep(o); if \self~own(o~cls, "main") then self~forGood(o)
::method xc_nsthread_currentThread unguarded
  expose threadsById
  use strict arg c, args
  if \var("threadsById") then threadsById = .directory~new; i = self~taskId
  if \threadsById~hasIndex(i) then do; o = self~create("NSThread"); o~data = .directory~new; o~data["done"] = 0; o~data["main"] = self~truth(self~xc_nsthread_isMainThread(c, args)); self~forGood(o); threadsById[i] = o; end
  return .OcV~new("@NSThread", threadsById[i])
::method xc_nsthread_mainThread unguarded
  expose threadsById
  use strict arg c, args
  if \var("threadsById") then threadsById = .directory~new
  if \threadsById~hasIndex(1) then do; o = self~create("NSThread"); o~data = .directory~new; o~data["done"] = 0; o~data["main"] = .true; self~forGood(o); threadsById[1] = o; end
  return .OcV~new("@NSThread", threadsById[1])
::method xc_nsthread_isMultiThreaded unguarded
  use strict arg c, args
  return self~bool(self~taskId > 1)
::method xi_nsthread_isMainThread unguarded
  use strict arg o, args
  return self~bool(o~data~hasIndex("main") & o~data["main"] == .true)
::method xi_nsthread_isFinished unguarded
  use strict arg o, args
  return self~bool(o~data["done"])
::method xi_nsthread_isExecuting unguarded
  use strict arg o, args
  return self~bool(o~data["done"] = 0 & (o~data~hasIndex("task") | o~data~hasIndex("main")))
::method xi_nsthread_cancel unguarded
  use strict arg o, args
  o~data["cancelled"] = 1; return self~void
::method xi_nsthread_isCancelled unguarded
  use strict arg o, args
  return self~bool(o~data~hasIndex("cancelled"))
::method xi_nsthread_setName_ unguarded
  use strict arg o, args
  o~data["name"] = self~text(args[1]~v); return self~void
::method threadKnown unguarded
  expose threadsById
  use strict arg i
  if \var("threadsById") then return .false; return threadsById~hasIndex(i)
::method threadCount unguarded                             /* 1 is the main thread */
  expose threadsById
  use strict arg o
  if \var("threadsById") then return 1; do i over threadsById~allIndexes; if threadsById[i] == o then return i; end; return "(null)"
::method xi_nsthread_description unguarded
  use strict arg o, args
  n = "(null)"; if o~data~hasIndex("name") then n = o~data["name"]; else if self~truth(self~xi_nsthread_isMainThread(o, args)) then n = "main"
  self~note("ADDRESS", "the description of an NSThread holds its address: it is made up here, and differs from run to run elsewhere"); return self~ns("<NSThread:" self~address(o) || ">{number =" self~threadCount(o) || ", name =" n || "}")
::method xi_nsthread_threadPriority unguarded
  use strict arg o, args
  if o~data~hasIndex("prio") then return .OcV~new("double", o~data["prio"]); return .OcV~new("double", 0.5)
::method xi_nsthread_setThreadPriority_ unguarded
  use strict arg o, args
  o~data["prio"] = self~convert(args[1], "double"); return self~void
::method xc_nsthread_threadPriority unguarded
  use strict arg c, args
  return self~xi_nsthread_threadPriority(self~xc_nsthread_currentThread(c, .array~new)~v, args)
::method xc_nsthread_setThreadPriority_ unguarded
  use strict arg c, args
  self~xi_nsthread_setThreadPriority_(self~xc_nsthread_currentThread(c, .array~new)~v, args); return self~bool(.true)
::method xi_nsthread_stackSize unguarded
  use strict arg o, args
  return .OcV~new("ulong", 524288)
::method xi_nsthread_name unguarded
  use strict arg o, args
  if o~data~hasIndex("name") then return self~ns(o~data["name"]); if self~truth(self~xi_nsthread_isMainThread(o, args)) then return self~ns("main"); return self~ns("")
::method xi_nsthread_setQualityOfService_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsthread_setStackSize_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsthread_threadDictionary unguarded
  use strict arg o, args
  if \o~data~hasIndex("dict") then do; d = self~create("NSMutableDictionary"); d~data = .OcTable~new(self); self~fresh(d); self~put2(o, "dict", d); end
  return .OcV~new("@NSMutableDictionary", o~data["dict"])

/* ---- NSCondition, NSConditionLock ---- */
::method cond private unguarded
  use strict arg o
  if \o~data~isA(.directory) then do; o~data = .directory~new; o~data["lock"] = .OcQueue~new("a lock", .true); o~data["rings"] = 0; o~data["waiting"] = .array~new; o~data["value"] = 0; end
  return o~data
::method xi_nscondition_init unguarded
  use strict arg o, args
  self~cond(o); return .OcV~new("@NSCondition", o)
::method xi_nscondition_lock unguarded
  use strict arg o, args
  self~lock(self~cond(o)["lock"], .false); return self~void
::method xi_nscondition_unlock unguarded
  use strict arg o, args
  self~unlock(self~cond(o)["lock"]); return self~void
::method xi_nscondition_tryLock unguarded
  use strict arg o, args
  q = self~cond(o)["lock"]; if q~owner \== .nil then return self~bool(.false); self~lock(q, .false); return self~bool(.true)
::method waitFor private unguarded
  use strict arg o, until
  d = self~cond(o); q = d["lock"]; if q~owner == .nil then self~refuse("UNLOCK_NOT_HELD", "[NSCondition wait] without the lock: C and Apple do not say what happens")
  me = .array~of(.false); d["waiting"]~append(me); self~unlock(q); ok = .true
  do while \me[1]
    if \self~runOne(until) then do; if until >= 10 ** 27 then self~stuck("a condition is waited for"); ok = .false; self~clockTo(until); leave; end
  end
  if \ok then do i = d["waiting"]~items to 1 by -1; if d["waiting"][i] == me then d["waiting"]~delete(i); end
  self~lock(q, .false); return ok
::method xi_nscondition_wait unguarded
  use strict arg o, args
  self~waitFor(o, 10 ** 28); return self~void
::method xi_nscondition_waitUntilDate_ unguarded
  use strict arg o, args
  return self~bool(self~waitFor(o, self~dateMoment(args[1]~v)))
::method xi_nscondition_signal unguarded
  use strict arg o, args
  w = self~cond(o)["waiting"]; if w~items > 0 then do; w[1][1] = .true; w~delete(1); end; return self~void
::method xi_nscondition_broadcast unguarded
  use strict arg o, args
  w = self~cond(o)["waiting"]; do x over w; x[1] = .true; end; self~cond(o)["waiting"] = .array~new; return self~void
::method xi_nscondition_setName_ unguarded
  use strict arg o, args
  self~cond(o)["name"] = self~text(args[1]~v); return self~void
::method xi_nscondition_name unguarded
  use strict arg o, args
  if self~cond(o)~hasIndex("name") then return self~ns(o~data["name"]); return self~nilObject
::method xi_nsconditionlock_init unguarded
  use strict arg o, args
  self~cond(o); return .OcV~new("@NSConditionLock", o)
::method xi_nsconditionlock_initWithCondition_ unguarded
  use strict arg o, args
  self~cond(o)["value"] = args[1]~v; return .OcV~new("@NSConditionLock", o)
::method xi_nsconditionlock_condition unguarded
  use strict arg o, args
  return .OcV~new("long", self~cond(o)["value"])
::method xi_nsconditionlock_lock unguarded
  use strict arg o, args
  return self~xi_nscondition_lock(o, args)
::method xi_nsconditionlock_unlock unguarded
  use strict arg o, args
  return self~xi_nscondition_unlock(o, args)
::method xi_nsconditionlock_tryLock unguarded
  use strict arg o, args
  return self~xi_nscondition_tryLock(o, args)
::method xi_nsconditionlock_lockWhenCondition_ unguarded
  use strict arg o, args
  d = self~cond(o); do while d["value"] \= args[1]~v | d["lock"]~owner \== .nil; if \self~runOne then self~stuck("a condition lock waits for" args[1]~v); end
  self~lock(d["lock"], .false); return self~void
::method xi_nsconditionlock_tryLockWhenCondition_ unguarded
  use strict arg o, args
  d = self~cond(o); if d["value"] \= args[1]~v | d["lock"]~owner \== .nil then return self~bool(.false); self~lock(d["lock"], .false); return self~bool(.true)
::method xi_nsconditionlock_unlockWithCondition_ unguarded
  use strict arg o, args
  self~cond(o)["value"] = args[1]~v; self~unlock(o~data["lock"]); return self~void
::method xi_nsconditionlock_setName_ unguarded
  use strict arg o, args
  return self~void

/* ---- operations, the author's own too ---- */
::method opData private unguarded
  use strict arg o
  if \o~data~isA(.directory) then o~data = .directory~new
  if \o~data~hasIndex("done") then o~data["done"] = 0
  return o~data
::method xi_nsoperation_init unguarded
  use strict arg o, args
  self~opData(o); return .OcV~new("@NSOperation", o)
::method xi_nsoperation_main unguarded
  use strict arg o, args
  if self~opData(o)~hasIndex("block") then self~callBlock(o~data["block"], .array~new)
  if o~data~hasIndex("more") then do b over o~data["more"]; self~callBlock(b, .array~new); end
  return self~void
::method xi_nsblockoperation_addExecutionBlock_ unguarded
  use strict arg o, args
  d = self~opData(o); if \d~hasIndex("more") then d["more"] = .array~new; b = self~keepCopy(args[1]~v); d["more"]~append(b); d["held"] = d["more"]; return self~void
::method xi_nsblockoperation_executionBlocks unguarded
  use strict arg o, args
  l = .array~new; if self~opData(o)~hasIndex("block") then l~append(o~data["block"]); if o~data~hasIndex("more") then l~appendAll(o~data["more"]); return self~arrayOf(l)
::method opDone private unguarded
  use strict arg o
  return self~opData(o)["done"] = 1
::method xi_nsoperation_start unguarded
  use strict arg o, args
  d = self~opData(o); if d["done"] = 1 then self~throwNew("NSInvalidArgumentException", "*** -[NSOperation start]: receiver has already started or finished")
  if \d~hasIndex("cancelled") then do x over self~depsOf(o); if \self~opDone(x) then self~throwNew("NSInvalidArgumentException", "*** -[" || o~cls~name "start]: receiver is not yet ready to execute"); end
  if d~hasIndex("cancelled") then nop
  else do; d["running"] = 1; self~send(.OcV~new("@", o), "main", .array~new); d~remove("running"); end
  if self~own(o~cls, "isFinished") then if \self~truth(self~send(.OcV~new("@", o), "isFinished", .array~new)) then return self~void
  if d["done"] \= 1 then self~ended2(o); self~letGoOf(o); return self~void
/* start came back. One that works on by itself is over when it tells so: until then it keeps its place in the queue */
::method afterStart private unguarded
  use strict arg o
  cur = self~taskNow; d = self~opData(o); if d["done"] = 1 then do; self~operated(o); return; end
  g = cur~group; q = cur~queue; d["group"] = g; d["place"] = q; if g \== .nil then g~count = g~count + 1; if q~serial then q~count = "taken"
::method letGoOf private unguarded
  use strict arg o
  d = o~data; if \d~hasIndex("group") then return
  cur = self~taskNow; g = d["group"]; q = d["place"]; d~remove("group"); d~remove("place"); if q~count == "taken" then q~count = 0; self~join(q~clock, cur~clock)
  if g \== .nil then do; self~join(g~clock, cur~clock); self~tickOn; self~leave(g); end
/* didChangeValueForKey: of an operation: this is how a queue hears of it */
::method opTells unguarded
  use strict arg o, key
  if key == "isReady" | key == "ready" then do; self~operated(o); return; end
  if key \== "isFinished" & key \== "finished" then return
  d = self~opData(o); if d["done"] = 1 then return; if \self~truth(self~send(.OcV~new("@", o), "isFinished", .array~new)) then return
  if key == "finished" then self~note("OPERATION_KEY", "an operation tells its queue with the key isFinished; with finished alone the queue may wait for ever")
  self~ended2(o); self~letGoOf(o)
/* what a queue that waits for ever waits for */
::method neverTold unguarded
  use strict arg l
  do p over l
    if p~data~isA(.directory) then if p~data~hasIndex("group") then do
      w = "the NSOperationQueue waits for" self~article(p~cls~name) "(line" p~line || "), which has its own start"
      if self~truth(self~send(.OcV~new("@", p), "isFinished", .array~new)) then return w "and answers YES to isFinished, but never said so: willChangeValueForKey: and didChangeValueForKey: with @""isFinished"" are what the queue listens to. It would wait for ever, and so for an operation"
      return w "and never became isFinished, so for an operation"
    end
  end
  return "the NSOperationQueue waits for an operation"
::method ended2 private unguarded
  use strict arg o
  d = o~data; d["done"] = 1
  if d~hasIndex("then") then self~submit(.OcQueue~new("a completion block", .false), d["then"])
  self~operated(o)
/* an operation is over: those that waited for it may go */
::method operated private unguarded
  expose held3
  use strict arg o
  if \var("held3") then return
  do i = held3~items to 1 by -1
    h = held3[i]; if \self~opReady(h[1]) then iterate
    held3~delete(i); h[2]["g"]~count = h[2]["g"]~count - 1
    h[1]~data["task"] = self~submit(h[2]["q"], self~work("operation", h[1]), h[2]["g"]); self~drop(h[1])
  end
::method depsOf private unguarded
  use strict arg o
  l = .array~new; do n = 1 while self~opData(o)~hasIndex("dep" || n); l~append(o~data["dep" || n]); end; return l
::method opReady private unguarded
  use strict arg o
  if self~own(o~cls, "isReady") then return self~truth(self~send(.OcV~new("@", o), "isReady", .array~new))
  return self~opCould(o)
::method opCould private unguarded
  use strict arg o
  do x over self~depsOf(o); if \self~opDone(x) then return .false; end
  return .true
::method xi_nsoperation_isReady unguarded
  use strict arg o, args
  return self~bool(self~opData(o)~hasIndex("cancelled") | self~opCould(o))
::method xi_nsoperation_isFinished unguarded
  use strict arg o, args
  return self~bool(self~opDone(o))
::method xi_nsoperation_isExecuting unguarded
  use strict arg o, args
  return self~bool(self~opData(o)~hasIndex("running"))
::method xi_nsoperation_isConcurrent unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsoperation_isAsynchronous unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsoperation_isCancelled unguarded
  use strict arg o, args
  return self~bool(self~opData(o)~hasIndex("cancelled"))
::method xi_nsoperation_cancel unguarded
  use strict arg o, args
  self~opData(o)["cancelled"] = 1; return self~void
::method xi_nsoperation_setCompletionBlock_ unguarded
  use strict arg o, args
  self~opData(o); if args[1]~v == .nil then self~put2(o, "then", .nil); else self~putCopy(o, "then", args[1]~v); return self~void
::method xi_nsoperation_completionBlock unguarded
  use strict arg o, args
  if self~opData(o)~hasIndex("then") then return .OcV~new("?void", o~data["then"]); return .OcV~new("?void", .nil)
::method xi_nsoperation_addDependency_ unguarded
  use strict arg o, args
  self~opData(o); n = self~depsOf(o)~items + 1; self~put2(o, "dep" || n, args[1]~v); return self~void
::method xi_nsoperation_removeDependency_ unguarded
  use strict arg o, args
  l = self~depsOf(o); n = 0; do x over l; self~keep(x); end
  do i = 1 to l~items; self~put2(o, "dep" || i, .nil); end; do x over l; if x \== args[1]~v then do; n = n + 1; self~put2(o, "dep" || n, x); end; self~drop(x); end
  return self~void
::method xi_nsoperation_dependencies unguarded
  use strict arg o, args
  return self~arrayOf(self~depsOf(o))
::method xi_nsoperation_setQueuePriority_ unguarded
  use strict arg o, args
  if args[1]~v \= 0 then do; self~note("QUEUE_PRIORITY", "a priority is a wish: of the operations of a queue that could start, the one with the higher priority starts first here, and what has started already is not stopped"); self~anyRanks = .true; end
  self~opData(o)["priority"] = args[1]~v; return self~void
::method anyRanks unguarded
  expose ranks
  if var("ranks") then return ranks; return .false
::method "anyRanks=" private unguarded
  expose ranks
  use strict arg ranks
::method rankOf unguarded
  use strict arg b
  if \b~isA(.OcObject) then return ""; d = b~data; if \d~isA(.directory) then return ""; if d["work"] \== "operation" then return ""; if \d["a"]~data~isA(.directory) then return 0
  if d["a"]~data~hasIndex("priority") then return d["a"]~data["priority"]; return 0
::method xi_nsoperation_queuePriority unguarded
  use strict arg o, args
  if self~opData(o)~hasIndex("priority") then return .OcV~new("long", o~data["priority"]); return .OcV~new("long", 0)
::method xi_nsoperation_setQualityOfService_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsoperation_setName_ unguarded
  use strict arg o, args
  self~opData(o)["name"] = self~text(args[1]~v); return self~void
::method xi_nsoperation_name unguarded
  use strict arg o, args
  if self~opData(o)~hasIndex("name") then return self~ns(o~data["name"]); return self~nilObject
::method xi_nsoperation_waitUntilFinished unguarded
  use strict arg o, args
  do while \self~opDone(o); if \self~runOne then self~stuck("an operation is waited for"); end; return self~void
::method xi_nsoperationqueue_addOperation_ unguarded
  expose held3
  use strict arg o, args
  if \var("held3") then held3 = .array~new
  p = args[1]~v; if p == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSOperationQueue addOperation:]: argument is nil")
  d = self~opData(p); if d~hasIndex("task") | d["done"] = 1 then self~throwNew("NSInvalidArgumentException", "*** -[NSOperationQueue addOperation:]: operation is finished, executing or already in a queue, and cannot be enqueued")
  if \o~data~hasIndex("all") then o~data["all"] = .array~new; o~data["all"]~append(p); self~keep(p); o~data["held"] = o~data["all"]
  if self~opReady(p) then d["task"] = self~submit(o~data["q"], self~work("operation", p), o~data["g"])
  else do; d["task"] = 0; self~keep(p); held3~append(.array~of(p, o~data)); o~data["g"]~count = o~data["g"]~count + 1; end
  return self~void
::method xi_nsoperationqueue_addOperations_waitUntilFinished_ unguarded
  use strict arg o, args
  do p over args[1]~v~data; self~xi_nsoperationqueue_addOperation_(o, .array~of(.OcV~new("@", p))); end
  if self~truth(args[2]) then return self~xi_nsoperationqueue_waitUntilAllOperationsAreFinished(o, .array~new); return self~void
::method xi_nsoperationqueue_cancelAllOperations unguarded
  use strict arg o, args
  if o~data~hasIndex("all") then do p over o~data["all"]; if \self~opDone(p) then p~data["cancelled"] = 1; end; return self~void
::method xi_nsoperationqueue_operations unguarded
  use strict arg o, args
  l = .array~new; if o~data~hasIndex("all") then do p over o~data["all"]; if \self~opDone(p) then l~append(p); end; return self~arrayOf(l)
::method xi_nsoperationqueue_setSuspended_ unguarded
  use strict arg o, args
  if self~truth(args[1]) then self~refuse("NOT_HERE", "a suspended NSOperationQueue"); return self~void
::method xi_nsoperationqueue_isSuspended unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsoperationqueue_setQualityOfService_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsoperationqueue_addBarrierBlock_ unguarded
  use strict arg o, args
  self~submit(o~data["q"], args[1]~v, o~data["g"], 0, \o~data["q"]~serial); return self~void

/* ---- key-value coding, the rest ---- */
::method xi_nsobject_valueForKey_ unguarded
  use strict arg o, args
  if o~isA(.OcClass) then return self~send(.OcV~new("#", o), self~text(self~obj(args, 1)), .array~new)
  k = self~text(self~obj(args, 1)); up = k~left(1)~upper || k~substr(2)
  if \o~cls~builtin then if self~finds2(o~cls, "countOf" || up) then if self~finds2(o~cls, "objectIn" || up || "AtIndex:") & \self~finds2(o~cls, k) & \self~finds2(o~cls, "get" || up) then do
    n = self~send(.OcV~new("@", o), "countOf" || up, .array~new)~v; l = .array~new
    do i = 0 to n - 1; l~append(self~send(.OcV~new("@", o), "objectIn" || up || "AtIndex:", .array~of(.OcV~new("ulong", i)))~v); end
    self~note("KVC_COPY", "valueForKey: of" k "asks countOf" || up "and objectIn" || up || "AtIndex: now; the real one asks each time it is used"); return self~arrayOf(l)
  end
  return self~xi_nsobject_valueForKey_:super(o, args)
::method xc_nsobject_valueForKey_ unguarded
  use strict arg c, args
  return self~xi_nsobject_valueForKey_(c, args)
::method xi_nsobject_validateValue_forKey_error_ unguarded
  use strict arg o, args
  k = self~text(args[2]~v); s = "validate" || k~left(1)~upper || k~substr(2) || ":error:"
  if \self~finds2(o~cls, s) then return self~bool(.true)
  return self~send(.OcV~new("@", o), s, .array~of(args[1], args[3]))
::method xi_nsobject_dictionaryWithValuesForKeys_ unguarded
  use strict arg o, args
  d = self~create("NSDictionary"); d~data = .OcTable~new(self); self~fresh(d)
  do k over args[1]~v~data; v = self~send(.OcV~new("@", o), "valueForKey:", .array~of(.OcV~new("@", k)))~v; if v == .nil then v = self~xc_nsnull_null(.nil, .array~new)~v; self~tablePut(d, k, v); end
  return .OcV~new("@NSDictionary", d)

/* an array that stands for a property: asked for anew each time, and set when it changes */
::method xi_nsobject_mutableArrayValueForKey_ unguarded
  expose links
  use strict arg o, args
  if \var("links") then links = .identityTable~new; k = self~text(args[1]~v); up = k~left(1)~upper || k~substr(2)
  if o~cls~builtin then self~refuse("NOT_HERE", "mutableArrayValueForKey: on" self~article(o~cls~name))
  p = self~create("NSKeyValueMutableArray"); p~data = .array~new; self~fresh(p); links[p] = .array~of(o, k, up); return .OcV~new("@NSMutableArray", p)
::method linked private unguarded
  expose links
  use strict arg p, l
  if \var("links") then links = .identityTable~new; links[p] = l
::method isLinked private unguarded
  expose links
  use strict arg o
  if \var("links") then return .false; return links~hasIndex(o)
::method refreshed private unguarded
  expose links
  use strict arg o
  l = links[o]; self~living(l[1]); v = self~send(.OcV~new("@", l[1]), "valueForKey:", .array~of(self~ns(l[2])))~v
  if o~data~isA(.OcTable) then do; was = o~data; o~data = .OcTable~new(self); if v \== .nil then self~setOf(o, v~data~keys); do x over was~keys; self~drop(x); end; do x over was~values; self~drop(x); end; return; end
  if v == .nil then new = .array~new; else new = v~data~copy
  do x over new; self~keep(x); end; old = o~data; o~data = new; do x over old; self~drop(x); end
::method callNative unguarded
  expose links
  use strict arg cls, sel, r, args, ofClass
  if ofClass | \var("links") then return self~callNative:super(cls, sel, r, args, ofClass)
  o = r~v; if \links~hasIndex(o) | wordpos(sel, "retain release autorelease dealloc") > 0 then return self~callNative:super(cls, sel, r, args, ofClass)
  if o~data~isA(.OcTable) then do; self~refreshed(o); was = o~data~copy; v = self~callNative:super(cls, sel, r, args, ofClass); l = links[o]; self~setBack(l[1], l[2], l[3], was, o, sel); return v; end
  self~refreshed(o); was = o~data~copy; v = self~callNative:super(cls, sel, r, args, ofClass)
  same = was~items = o~data~items; if same then do i = 1 to was~items; if was[i] \== o~data[i] then same = .false; end
  if \same then do
    l = links[o]; n = self~newArrayObject(o~data~copy, "NSMutableArray"); self~fresh(n)
    self~putBack(l[1], l[2], l[3], was, o~data, n, sel)
  end
  return v

/* ---- values made from bytes, and formatters that know their settings ---- */
::constant RC_NSValue "valueWithBytes:objCType: value:withObjCType:"
::constant RI_NSValue "getValue: getValue:size: objCType"
::constant RI_NSDateFormatter "locale timeZone"
::constant RI_NSNumberFormatter "setLocale: locale setGroupingSeparator: groupingSeparator setDecimalSeparator: decimalSeparator setGroupingSize: minimumFractionDigits maximumFractionDigits usesGroupingSeparator setMinimumIntegerDigits: setPositivePrefix: setPositiveSuffix:"
::method localeFor private unguarded
  use strict arg o, l
  if l \== .nil then do; n = l~data["id"]; if n~left(2) \== "en" & n \== "" then self~refuse("NOT_HERE", "the locale" n || ": only the English ones are here"); end
  self~put2(o, "locale", l)
::method localeOf private unguarded
  use strict arg o
  if o~data~hasIndex("locale") then return self~lent(o~data["locale"]); return self~send(.OcV~new("#", self~classNamed("NSLocale")), "currentLocale", .array~new)
::method xi_nsdateformatter_locale unguarded
  use strict arg o, args
  return self~localeOf(o)
::method xi_nsdateformatter_timeZone unguarded
  use strict arg o, args
  return self~send(.OcV~new("#", self~classNamed("NSTimeZone")), "timeZoneForSecondsFromGMT:", .array~of(.OcV~new("long", self~offsetOf(o))))
::method xi_nsnumberformatter_setLocale_ unguarded
  use strict arg o, args
  self~localeFor(o, args[1]~v); return self~void
::method xi_nsnumberformatter_locale unguarded
  use strict arg o, args
  return self~localeOf(o)
::method setText private unguarded
  use strict arg o, k, args
  if args[1]~v == .nil then o~data~remove(k); else o~data[k] = self~text(args[1]~v); return self~void
::method xi_nsnumberformatter_setGroupingSeparator_ unguarded
  use strict arg o, args
  return self~setText(o, "comma", args)
::method xi_nsnumberformatter_groupingSeparator unguarded
  use strict arg o, args
  if o~data~hasIndex("comma") then return self~ns(o~data["comma"]); return self~ns(",")
::method xi_nsnumberformatter_setDecimalSeparator_ unguarded
  use strict arg o, args
  return self~setText(o, "point", args)
::method xi_nsnumberformatter_decimalSeparator unguarded
  use strict arg o, args
  if o~data~hasIndex("point") then return self~ns(o~data["point"]); return self~ns(".")
::method xi_nsnumberformatter_setGroupingSize_ unguarded
  use strict arg o, args
  if args[1]~v \= 3 then self~refuse("NOT_HERE", "groups of" args[1]~v "digits"); return self~void
::method xi_nsnumberformatter_minimumFractionDigits unguarded
  use strict arg o, args
  if o~data~hasIndex("min") then return .OcV~new("ulong", o~data["min"]); return .OcV~new("ulong", 0)
::method xi_nsnumberformatter_maximumFractionDigits unguarded
  use strict arg o, args
  if o~data~hasIndex("max") then return .OcV~new("ulong", o~data["max"]); if o~data["style"] = 1 then return .OcV~new("ulong", 3); return .OcV~new("ulong", 0)
::method xi_nsnumberformatter_usesGroupingSeparator unguarded
  use strict arg o, args
  if o~data~hasIndex("group") then return self~bool(o~data["group"]); return self~bool(o~data["style"] = 1)
::method xi_nsnumberformatter_setMinimumIntegerDigits_ unguarded
  use strict arg o, args
  o~data["width"] = args[1]~v; return self~void
::method xi_nsnumberformatter_setPositivePrefix_ unguarded
  use strict arg o, args
  return self~setText(o, "before", args)
::method xi_nsnumberformatter_setPositiveSuffix_ unguarded
  use strict arg o, args
  return self~setText(o, "after", args)
::method xc_nsvalue_valueWithBytes_objCType_ unguarded
  use strict arg c, args
  p = self~typedAgain(args[1]); if p~v == .nil then self~refuse("NULL_POINTER", "valueWithBytes: is given NULL"); x = self~load(self~pointed(p))
  said = self~txt(args[2]); if x~t~left(1) \== "{" then if said \== self~encoded(x~t) then self~refuse("TYPE", "valueWithBytes: is told" said "and is given" self~words(x~t))
  v = x~v; if v~isA(.OcStruct) then v = self~copyStruct(v); k = "a" self~words(x~t); if x~t~left(1) == "{" then k = self~kindOfStruct(x~t)
  r = self~valued(k, v); r~v~data["t"] = x~t; return r
::method xc_nsvalue_value_withObjCType_ unguarded
  use strict arg c, args
  return self~xc_nsvalue_valueWithBytes_objCType_(c, args)
::method typeInside private unguarded
  use strict arg o
  if self~boxed(o) then return o~data~t; if o~data~hasIndex("t") then return o~data["t"]
  p = wordpos(o~data["kind"]~changeStr(" ", "_"), "a_rectangle a_range a_point a_size a_pointer an_object"); if p = 0 then self~refuse("NOT_HERE", "the type of what" self~article(o~cls~name) "holds")
  return word("{CGRect} {NSRange} {CGPoint} {CGSize} ^void @", p)
::method xi_nsvalue_getValue_ unguarded
  use strict arg o, args
  t = self~typeInside(o); if self~boxed(o) then v = o~data~v; else v = o~data["v"][1]; if v~isA(.OcStruct) then v = self~copyStruct(v)
  if args[1]~v == .nil then self~refuse("NULL_POINTER", "getValue: is given NULL"); c = self~pointed(self~typedAgain(args[1]))
  if c~t \== t then if c~t~left(1) == "{" & t~left(1) == "{" then if self~encodedAs(c~t) == self~encodedAs(t) then do; to = c~v; if to == .nil then do; self~zero(c); to = c~v; end; f = to~order; g = v~order; do i = 1 to g~items; self~store(to~cells[f[i]], self~load(v~cells[g[i]])); end; c~set = .true; return self~void; end
  if c~t \== t then self~refuse("TYPE", "getValue: puts" self~words(t) "where" self~words(c~t) "is kept"); self~store(c, .OcV~new(t, v)); return self~void
::method xi_nsvalue_getValue_size_ unguarded
  use strict arg o, args
  if self~evSize(self~typeInside(o)) \= args[2]~v then self~throwNew("NSInvalidArgumentException", "Cannot get value with size" args[2]~v || ". The type encoded as" self~encoded(self~typeInside(o)) "is expected to be" self~evSize(self~typeInside(o)) "bytes")
  return self~xi_nsvalue_getValue_(o, args)
::method xi_nsvalue_objCType unguarded
  use strict arg o, args
  return .OcV~new("cstr", self~encoded(self~typeInside(o)))

/* ---- NSISO8601DateFormatter, as it is made ---- */
::constant RI_NSISO8601DateFormatter "init stringFromDate: dateFromString: setTimeZone: setFormatOptions:"
::method inner private unguarded                   /* a plain formatter that does the work */
  use strict arg o
  if \o~data~isA(.directory) then do
    self~boxFor("NSISO8601DateFormatter", o); f = self~boxFor("NSDateFormatter"); f~data["format"] = "yyyy-MM-dd'T'HH:mm:ss"; f~data["off"] = 0; self~put2(o, "f", f)
  end
  return o~data["f"]
::method xi_nsiso8601dateformatter_init unguarded
  use strict arg o, args
  self~inner(o); return .OcV~new("@NSISO8601DateFormatter", o)
::method xi_nsiso8601dateformatter_setTimeZone_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then self~inner(o)~data["off"] = args[1]~v~data["secs"]; else self~inner(o)~data["off"] = 0; return self~void
::method xi_nsiso8601dateformatter_setFormatOptions_ unguarded
  use strict arg o, args
  if args[1]~v \= 1907 then self~refuse("NOT_HERE", "format options other than NSISO8601DateFormatWithInternetDateTime"); return self~void
::method xi_nsiso8601dateformatter_stringFromDate_ unguarded
  use strict arg o, args
  f = self~inner(o); s = self~text(self~send(.OcV~new("@", f), "stringFromDate:", args)~v); off = f~data["off"]; if off = 0 then return self~ns(s || "Z")
  a = abs(off); return self~ns(s || word("+ -", 1 + (off < 0)) || right(a % 3600, 2, 0) || ":" || right(a // 3600 % 60, 2, 0))
::method xi_nsiso8601dateformatter_dateFromString_ unguarded
  use strict arg o, args
  none = .OcV~new("@NSDate", .nil); if args[1]~v == .nil then return none; s = self~text(args[1]~v); t = s~left(19); z = s~substr(20)
  if t~translate("0000000000", "0123456789") \== "0000-00-00T00:00:00" then return none
  select
    when z == "Z" then off = 0
    when z~length = 6 & z~translate("0000000000", "0123456789")~substr(2) == "00:00" & "+-"~pos(z~left(1)) > 0 then do; off = z~substr(2, 2) * 3600 + z~right(2) * 60; if z~left(1) == "-" then off = -off; end
    when z~length = 5 & z~translate("0000000000", "0123456789")~substr(2) == "0000" & "+-"~pos(z~left(1)) > 0 then do; off = z~substr(2, 2) * 3600 + z~right(2) * 60; if z~left(1) == "-" then off = -off; end
    otherwise return none
  end
  f = self~inner(o); was = f~data["off"]; f~data["off"] = off; v = self~send(.OcV~new("@", f), "dateFromString:", .array~of(self~ns(t))); f~data["off"] = was; return v

/* ---- NSIndexPath ---- */
::constant RI_NSIndexPath "init initWithIndex: length indexAtPosition: indexPathByAddingIndex: indexPathByRemovingLastIndex compare: isEqual: hash copy description"
::constant RC_NSIndexPath "indexPathWithIndex: indexPathWithIndexes:length:"
::method pathOf private unguarded
  use strict arg l, o = .nil
  o = self~boxFor("NSIndexPath", o); o~data["l"] = l; return .OcV~new("@NSIndexPath", o)
::method xi_nsindexpath_init unguarded
  use strict arg o, args
  return self~pathOf(.array~new, o)
::method xc_nsindexpath_indexPathWithIndex_ unguarded
  use strict arg c, args
  return self~pathOf(.array~of(self~convert(args[1], "ulong")))
::method xi_nsindexpath_initWithIndex_ unguarded
  use strict arg o, args
  return self~pathOf(.array~of(self~convert(args[1], "ulong")), o)
::method xc_nsindexpath_indexPathWithIndexes_length_ unguarded
  use strict arg c, args
  p = args[1]~v; l = .array~new; do i = 0 to args[2]~v - 1; if p == .nil then self~refuse("NULL_POINTER", "indexPathWithIndexes: is given NULL"); if p~at + i > p~cells~items then self~refuse("OUT_OF_BOUNDS", "indexPathWithIndexes: reads past" p~cells[1]~name); l~append(self~load(p~cells[p~at + i])~v); end
  return self~pathOf(l)
::method xi_nsindexpath_length unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["l"]~items)
::method xi_nsindexpath_indexAtPosition_ unguarded
  use strict arg o, args
  l = o~data["l"]; if args[1]~v >= l~items then return .OcV~new("ulong", 9223372036854775807); return .OcV~new("ulong", l[args[1]~v + 1])
::method xi_nsindexpath_indexPathByAddingIndex_ unguarded
  use strict arg o, args
  l = o~data["l"]~copy; l~append(self~convert(args[1], "ulong")); return self~pathOf(l)
::method xi_nsindexpath_indexPathByRemovingLastIndex unguarded
  use strict arg o, args
  l = o~data["l"]~copy; if l~items > 0 then l~delete(l~items); return self~pathOf(l)
::method xi_nsindexpath_compare_ unguarded
  use strict arg o, args
  a = o~data["l"]; b = args[1]~v~data["l"]
  do i = 1 to min(a~items, b~items); if a[i] \= b[i] then return .OcV~new("long", (a[i] - b[i])~sign); end; return .OcV~new("long", (a~items - b~items)~sign)
::method xi_nsindexpath_isEqual_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSIndexPath") then return self~bool(.false); return self~bool(o~data["l"]~toString("L", ".") == args[1]~v~data["l"]~toString("L", "."))
::method xi_nsindexpath_hash unguarded
  use strict arg o, args
  h = 7; do x over o~data["l"]; h = (h * 31 + x) // 4294967296; end; return .OcV~new("ulong", h)
::method xi_nsindexpath_copy unguarded
  use strict arg o, args
  self~keep(o); return self~owned(o, "@NSIndexPath")
::method xi_nsindexpath_description unguarded
  use strict arg o, args
  return self~ns("<NSIndexPath:" self~address(o) || "> {length =" o~data["l"]~items || ", path =" o~data["l"]~toString("L", " - ") || "}")

/* ---- NSCache: a dictionary that may forget ---- */
::method cacheOf private unguarded
  use strict arg o
  if \o~data~isA(.directory) then do; o~data = .directory~new; d = self~create("NSMutableDictionary"); d~data = .OcTable~new(self); self~fresh(d); self~put2(o, "t", d); o~data["max"] = 0; end
  return o~data["t"]
::method xi_nscache_init unguarded
  use strict arg o, args
  self~cacheOf(o); return .OcV~new("@NSCache", o)
::method xi_nscache_objectForKey_ unguarded
  use strict arg o, args
  t = self~cacheOf(o)~data; if args[1]~v == .nil then return self~nilObject; i = t~at(args[1]~v); if i = 0 then return self~nilObject; return self~lent(t~values[i])
::method xi_nscache_setObject_forKey_ unguarded
  use strict arg o, args
  t = self~cacheOf(o); if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSCache setObject:forKey:]: attempt to insert nil value"); self~tablePut(t, args[2]~v, args[1]~v)
  m = o~data["max"]; if m > 0 then if t~data~keys~items > m then do
    self~note("CACHE_FULL", "an NSCache over its limit forgets something, and does not say what: here the oldest"); self~send(.OcV~new("@", t), "removeObjectForKey:", .array~of(.OcV~new("@", t~data~keys[1])))
  end
  return self~void
::method xi_nscache_setObject_forKey_cost_ unguarded
  use strict arg o, args
  return self~xi_nscache_setObject_forKey_(o, args)
::method xi_nscache_objectForKeyedSubscript_ unguarded
  use strict arg o, args
  return self~xi_nscache_objectForKey_(o, args)
::method xi_nscache_setObject_forKeyedSubscript_ unguarded
  use strict arg o, args
  return self~xi_nscache_setObject_forKey_(o, args)
::method xi_nscache_removeObjectForKey_ unguarded
  use strict arg o, args
  self~send(.OcV~new("@", self~cacheOf(o)), "removeObjectForKey:", args); return self~void
::method xi_nscache_removeAllObjects unguarded
  use strict arg o, args
  self~send(.OcV~new("@", self~cacheOf(o)), "removeAllObjects", args); return self~void
::method xi_nscache_name unguarded
  use strict arg o, args
  self~cacheOf(o); if o~data~hasIndex("name") then return self~ns(o~data["name"]); return self~ns("")
::method xi_nscache_setName_ unguarded
  use strict arg o, args
  self~cacheOf(o); o~data["name"] = self~text(args[1]~v); return self~void
::method xi_nscache_countLimit unguarded
  use strict arg o, args
  self~cacheOf(o); return .OcV~new("ulong", o~data["max"])
::method xi_nscache_setCountLimit_ unguarded
  use strict arg o, args
  self~cacheOf(o); o~data["max"] = args[1]~v; return self~void
::method xi_nscache_totalCostLimit unguarded
  use strict arg o, args
  self~cacheOf(o); if o~data~hasIndex("cost") then return .OcV~new("ulong", o~data["cost"]); return .OcV~new("ulong", 0)
::method xi_nscache_setTotalCostLimit_ unguarded
  use strict arg o, args
  self~cacheOf(o); o~data["cost"] = args[1]~v; return self~void

/* ---- NSMapTable and NSHashTable: rows of cells, strong or weak ---- */
::method rows private unguarded
  use strict arg o, kweak = .false, vweak = .false, kself = .false
  if \o~data~isA(.directory) then do; o~data = .directory~new; o~data["cells"] = .array~new; o~data["kw"] = kweak; o~data["vw"] = vweak; o~data["ks"] = kself; end
  return o~data["cells"]
::method holder private unguarded
  use strict arg x, weak
  c = .OcCell~new("@", "an entry"); c~set = .true; c~v = .nil; c~weak = weak; c~owned = \weak; self~store(c, .OcV~new("@", x)); return c
::method row private unguarded                              /* the living ones; the dead are swept */
  use strict arg o, k
  l = self~rows(o)
  do i = l~items to 1 by -1; if l[i][1]~v == .nil | l[i][2]~v == .nil then self~unrow(o, i); end
  if k == .nil then return 0
  do i = 1 to l~items; if o~data["ks"] then do; if l[i][1]~v == k then return i; end; else if self~same(l[i][1]~v, k) then return i; end
  return 0
::method unrow private unguarded
  use strict arg o, i
  r = self~rows(o)[i]; self~rows(o)~delete(i); do c over r; if c~owned & c~v~isA(.OcObject) then self~drop(c~v); c~v = .nil; end
::method optionsOf private unguarded
  use strict arg n
  return (n // 256 = 5) || (n % 256 // 2)
::method mapTable private unguarded
  use strict arg k, v, same = .false
  o = self~create("NSMapTable"); self~fresh(o); self~rows(o, k, v, same); return .OcV~new("@NSMapTable", o)
::method xc_nsmaptable_strongToStrongObjectsMapTable unguarded
  use strict arg c, args
  return self~mapTable(.false, .false)
::method xc_nsmaptable_weakToStrongObjectsMapTable unguarded
  use strict arg c, args
  return self~mapTable(.true, .false)
::method xc_nsmaptable_strongToWeakObjectsMapTable unguarded
  use strict arg c, args
  return self~mapTable(.false, .true)
::method xc_nsmaptable_weakToWeakObjectsMapTable unguarded
  use strict arg c, args
  return self~mapTable(.true, .true)
::method xc_nsmaptable_mapTableWithKeyOptions_valueOptions_ unguarded
  use strict arg c, args
  return self~mapTable(args[1]~v // 256 = 5, args[2]~v // 256 = 5, args[1]~v % 512 // 2 = 1)
::method xi_nsmaptable_initWithKeyOptions_valueOptions_capacity_ unguarded
  use strict arg o, args
  self~rows(o, args[1]~v // 256 = 5, args[2]~v // 256 = 5, args[1]~v % 512 // 2 = 1); return .OcV~new("@NSMapTable", o)
::method xi_nsmaptable_init unguarded
  use strict arg o, args
  self~rows(o); return .OcV~new("@NSMapTable", o)
::method xi_nsmaptable_objectForKey_ unguarded
  use strict arg o, args
  i = self~row(o, args[1]~v); if i = 0 then return self~nilObject; return self~lent(o~data["cells"][i][2]~v)
::method xi_nsmaptable_setObject_forKey_ unguarded
  use strict arg o, args
  if args[1]~v == .nil | args[2]~v == .nil then return self~void
  i = self~row(o, args[2]~v); if i > 0 then do; self~store(o~data["cells"][i][2], .OcV~new("@", args[1]~v)); return self~void; end
  self~rows(o)~append(.array~of(self~holder(args[2]~v, o~data["kw"]), self~holder(args[1]~v, o~data["vw"]))); return self~void
::method xi_nsmaptable_removeObjectForKey_ unguarded
  use strict arg o, args
  i = self~row(o, args[1]~v); if i > 0 then self~unrow(o, i); return self~void
::method xi_nsmaptable_removeAllObjects unguarded
  use strict arg o, args
  do i = self~rows(o)~items to 1 by -1; self~unrow(o, i); end; return self~void
::method xi_nsmaptable_count unguarded
  use strict arg o, args
  if o~data["kw"] | o~data["vw"] then self~note("WEAK_COUNT", "count of a table with weak entries may include some that are gone; here it does not"); self~row(o, .nil); return .OcV~new("ulong", self~rows(o)~items)
::method column private unguarded
  use strict arg o, j
  self~row(o, .nil); l = .array~new; do r over self~rows(o); l~append(r[j]~v); end
  if l~items > 1 & \self~anyOrder then self~note("NO_ORDER", self~article(o~cls~name) "has no order: here its items come in the order they were put in, elsewhere they may not")
  return l
::method xi_nsmaptable_keyEnumerator unguarded
  use strict arg o, args
  return self~send(self~arrayOf(self~column(o, 1)), "objectEnumerator", .array~new)
::method xi_nsmaptable_objectEnumerator unguarded
  use strict arg o, args
  return self~send(self~arrayOf(self~column(o, 2)), "objectEnumerator", .array~new)
::method xi_nsmaptable_dictionaryRepresentation unguarded
  use strict arg o, args
  d = self~create("NSDictionary"); d~data = .OcTable~new(self); self~fresh(d); self~row(o, .nil); do r over self~rows(o); self~tablePut(d, r[1]~v, r[2]~v); end; return .OcV~new("@NSDictionary", d)
::method hashTable private unguarded
  use strict arg weak, same = .false
  o = self~create("NSHashTable"); self~fresh(o); self~rows(o, weak, weak, same); return .OcV~new("@NSHashTable", o)
::method xc_nshashtable_weakObjectsHashTable unguarded
  use strict arg c, args
  return self~hashTable(.true)
::method xc_nshashtable_hashTableWithOptions_ unguarded
  use strict arg c, args
  return self~hashTable(args[1]~v // 256 = 5, args[1]~v % 512 // 2 = 1)
::method xi_nshashtable_init unguarded
  use strict arg o, args
  self~rows(o); return .OcV~new("@NSHashTable", o)
::method xi_nshashtable_initWithOptions_capacity_ unguarded
  use strict arg o, args
  w = args[1]~v // 256 = 5; self~rows(o, w, w, args[1]~v % 512 // 2 = 1); return .OcV~new("@NSHashTable", o)
::method xi_nshashtable_addObject_ unguarded
  use strict arg o, args
  if self~row(o, args[1]~v) > 0 | args[1]~v == .nil then return self~void
  c = self~holder(args[1]~v, o~data["kw"]); self~rows(o)~append(.array~of(c, c)); return self~void
::method xi_nshashtable_removeObject_ unguarded
  use strict arg o, args
  return self~xi_nsmaptable_removeObjectForKey_(o, args)
::method xi_nshashtable_containsObject_ unguarded
  use strict arg o, args
  return self~bool(self~row(o, args[1]~v) > 0)
::method xi_nshashtable_member_ unguarded
  use strict arg o, args
  i = self~row(o, args[1]~v); if i = 0 then return self~nilObject; return self~lent(self~rows(o)[i][1]~v)
::method xi_nshashtable_removeAllObjects unguarded
  use strict arg o, args
  return self~xi_nsmaptable_removeAllObjects(o, args)
::method xi_nshashtable_count unguarded
  use strict arg o, args
  return self~xi_nsmaptable_count(o, args)
::method xi_nshashtable_allObjects unguarded
  use strict arg o, args
  return self~arrayOf(self~column(o, 1))
::method xi_nshashtable_anyObject unguarded
  use strict arg o, args
  l = self~column(o, 1); if l~items = 0 then return self~nilObject; return self~lent(l[1])
::method xi_nshashtable_objectEnumerator unguarded
  use strict arg o, args
  return self~xi_nsmaptable_keyEnumerator(o, args)
::method xi_nshashtable_setRepresentation unguarded
  use strict arg o, args
  s = self~create("NSSet"); s~data = .OcTable~new(self); self~fresh(s); do x over self~column(o, 1); self~setAdd(s, x); end; return .OcV~new("@NSSet", s)
::method xi_nshashtable_countByEnumeratingWithState_objects_count_ unguarded
  use strict arg o, args
  return self~counted2(o, args)
::method walk unguarded
  expose links
  use strict arg o
  if var("links") then if links~hasIndex(o) then self~refreshed(o)
  if o~cls~name == "NSHashTable" | o~cls~name == "NSMapTable" then return self~column(o, 1)
  return self~walk:super(o)

/* ---- NSURL ---- */
::method urlParts private unguarded                         /* a directory of what is there */
  use strict arg s
  d = .directory~new; r = s; p = r~pos("#"); if p > 0 then do; d["fragment"] = r~substr(p + 1); r = r~left(p - 1); end
  p = r~pos("?"); if p > 0 then do; d["query"] = r~substr(p + 1); r = r~left(p - 1); end
  p = r~pos(":"); q = r~pos("/"); if p > 1 & (q = 0 | p < q) then if r~left(p - 1)~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+-.") = 0 then do; d["scheme"] = r~left(p - 1); r = r~substr(p + 1); end
  if r~left(2) == "//" then do
    r = r~substr(3); p = r~pos("/"); if p = 0 then do; a = r; r = ""; end; else do; a = r~left(p - 1); r = r~substr(p); end
    p = a~lastPos("@"); if p > 0 then do; parse value a~left(p - 1) with u ":" w; d["user"] = u; if a~left(p - 1)~pos(":") > 0 then d["password"] = w; a = a~substr(p + 1); end
    p = a~lastPos(":"); if p > 0 then if a~substr(p + 1)~datatype("W") then do; d["port"] = a~substr(p + 1) + 0; a = a~left(p - 1); end
    d["host"] = a
  end
  d["path"] = r; return d
::method urlText private unguarded
  use strict arg d
  s = ""; if d~hasIndex("scheme") then s = d["scheme"] || ":"
  if d~hasIndex("host") then do
    s = s || "//"; if d~hasIndex("user") then do; s = s || d["user"]; if d~hasIndex("password") then s = s || ":" || d["password"]; s = s || "@"; end
    s = s || d["host"]; if d~hasIndex("port") then s = s || ":" || d["port"]
  end
  s = s || d["path"]; if d~hasIndex("query") then s = s || "?" || d["query"]; if d~hasIndex("fragment") then s = s || "#" || d["fragment"]
  return s
::method urlOf private unguarded
  use strict arg s, o = .nil, base = .nil
  if o == .nil then o = self~boxFor("NSURL"); else o~data = .directory~new
  o~data["text"] = s; if base \== .nil then self~put2(o, "base", base)
  return .OcV~new("@NSURL", o)
::method goodUrl private unguarded
  use strict arg s
  if s~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~:/?#[]@!$&'()*+,;=%") > 0 then do; self~note("URL_CHARACTERS", "a text with a blank or an accent is no address: here nil, as before iOS 17; newer systems put in percent signs"); return .false; end
  p = s~pos("%"); do while p > 0; if s~substr(p + 1, 2)~verify("0123456789abcdefABCDEF") > 0 then return .false; p = s~pos("%", p + 1); end
  return s \== ""
::method xc_nsurl_URLWithString_ unguarded
  use strict arg c, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSURL initWithString:relativeToURL:]: nil string parameter"); s = self~text(args[1]~v); if \self~goodUrl(s) then return self~nilObject; return self~urlOf(s)
::method xi_nsurl_initWithString_ unguarded
  use strict arg o, args
  s = self~text(args[1]~v); if \self~goodUrl(s) then return self~nilObject; return self~urlOf(s, o)
::method xc_nsurl_URLWithString_relativeToURL_ unguarded
  use strict arg c, args
  s = self~text(args[1]~v); if \self~goodUrl(s) then return self~nilObject; return self~urlOf(s, .nil, args[2]~v)
::method fileText private unguarded
  use strict arg p
  if p~left(1) \== "/" then do; do while p~left(2) == "./"; p = p~substr(3); end; if p == "." | p == "" then p = "/home/user"; else p = "/home/user/" || p; end
  if p~length > 1 & p~right(1) \== "/" then if self~isFolder(p) then p = p || "/"
  return "file://" || self~percent(p, self~pathOnes)
::constant pathOnes "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~!$&'()*+,/:=@"
::method xc_nsurl_fileURLWithPath_ unguarded
  use strict arg c, args
  return self~urlOf(self~fileText(self~text(args[1]~v)))
::method xi_nsurl_initFileURLWithPath_ unguarded
  use strict arg o, args
  return self~urlOf(self~fileText(self~text(args[1]~v)), o)
::method xc_nsurl_fileURLWithPath_isDirectory_ unguarded
  use strict arg c, args
  p = self~text(args[1]~v); if self~truth(args[2]) & p~right(1) \== "/" then p = p || "/"; return self~urlOf("file://" || self~percent(p, self~pathOnes))
::method percent unguarded
  use strict arg s, allowed
  r = .mutableBuffer~new; do i = 1 to s~length; c = s~subchar(i); if allowed~pos(c) > 0 then r~append(c); else r~append("%" || c~c2x); end; return r~string
::method unpercent unguarded
  use strict arg s                                /* .nil when it is not right */
  r = .mutableBuffer~new; i = 1
  do while i <= s~length
    c = s~subchar(i); if c \== "%" then do; r~append(c); i = i + 1; iterate; end
    h = s~substr(i + 1, 2); if h~verify("0123456789abcdefABCDEF") > 0 then return .nil; r~append(h~x2c); i = i + 3
  end
  return r~string
::method absolute private unguarded
  use strict arg o
  s = o~data["text"]; if \o~data~hasIndex("base") then return s
  d = self~urlParts(s); if d~hasIndex("scheme") then return s
  b = self~urlParts(self~absolute(o~data["base"]))
  if \d~hasIndex("host") then do
    do k over .array~of("host", "port", "user", "password"); if b~hasIndex(k) then d[k] = b[k]; end
    if \b~hasIndex("host") & b["path"]~left(1) == "/" then d["host"] = ""                    /* example:/a and b is example:///b, as macOS writes it */
    if d["path"] == "" then do; d["path"] = b["path"]; if \d~hasIndex("query") & b~hasIndex("query") then d["query"] = b["query"]; end
    else if d["path"]~left(1) \== "/" then d["path"] = self~undotted(b["path"]~left(b["path"]~lastPos("/")) || d["path"])
  end
  if b~hasIndex("scheme") then d["scheme"] = b["scheme"]
  return self~urlText(d)
::method undotted private unguarded
  use strict arg p
  l = .array~new; w = p~makeArray("/"); if p~right(1) == "/" then w~append("")
  do i = 1 to w~items; x = w[i]; last = i = w~items; if x == "." then do; if last then l~append(""); iterate; end; if x == ".." then do; if l~items > 1 then l~delete(l~items); if last then l~append(""); iterate; end; l~append(x); end
  r = ""; do i = 1 to l~items; if i > 1 then r = r || "/"; r = r || l[i]; end; return r
::method urlPiece private unguarded
  use strict arg o, k, plain = .true
  d = self~urlParts(self~absolute(o)); if \d~hasIndex(k) then return self~nilObject; v = d[k]; if plain then v = self~unpercent(v); return self~ns(v)
::method xi_nsurl_absoluteString unguarded
  use strict arg o, args
  return self~ns(self~absolute(o))
::method xi_nsurl_relativeString unguarded
  use strict arg o, args
  return self~ns(o~data["text"])
::method xi_nsurl_absoluteURL unguarded
  use strict arg o, args
  if \o~data~hasIndex("base") then return .OcV~new("@NSURL", o); return self~urlOf(self~absolute(o))
::method xi_nsurl_baseURL unguarded
  use strict arg o, args
  if o~data~hasIndex("base") then return .OcV~new("@NSURL", o~data["base"]); return .OcV~new("@NSURL", .nil)
::method xi_nsurl_scheme unguarded
  use strict arg o, args
  return self~urlPiece(o, "scheme", .false)
::method xi_nsurl_host unguarded
  use strict arg o, args
  v = self~urlPiece(o, "host"); if v~v \== .nil then if self~text(v~v) == "" then return self~nilObject; return v
::method xi_nsurl_user unguarded
  use strict arg o, args
  return self~urlPiece(o, "user", .false)
::method xi_nsurl_password unguarded
  use strict arg o, args
  return self~urlPiece(o, "password", .false)
::method xi_nsurl_query unguarded
  use strict arg o, args
  return self~urlPiece(o, "query", .false)
::method xi_nsurl_fragment unguarded
  use strict arg o, args
  return self~urlPiece(o, "fragment", .false)
::method xi_nsurl_port unguarded
  use strict arg o, args
  d = self~urlParts(self~absolute(o)); if \d~hasIndex("port") then return .OcV~new("@NSNumber", .nil); return self~numberOf("long", d["port"])
::method urlPath private unguarded
  use strict arg o
  p = self~unpercent(self~urlParts(self~absolute(o))["path"]); if p~length > 1 & p~right(1) == "/" then p = p~left(p~length - 1); return p
::method xi_nsurl_path unguarded
  use strict arg o, args
  d = self~urlParts(self~absolute(o)); if d~hasIndex("scheme") & \d~hasIndex("host") & d["path"]~left(1) \== "/" then return .OcV~new("@NSString", .nil)      /* mailto:a@b has no path */
  return self~ns(self~urlPath(o))
::method xi_nsurl_relativePath unguarded
  use strict arg o, args
  return self~ns(self~unpercent(self~urlParts(o~data["text"])["path"]))
::method xi_nsurl_lastPathComponent unguarded
  use strict arg o, args
  return self~send(self~ns(self~urlPath(o)), "lastPathComponent", args)
::method xi_nsurl_pathExtension unguarded
  use strict arg o, args
  return self~send(self~ns(self~urlPath(o)), "pathExtension", args)
::method xi_nsurl_pathComponents unguarded
  use strict arg o, args
  return self~send(self~ns(self~urlPath(o)), "pathComponents", args)
::method xi_nsurl_isFileURL unguarded
  use strict arg o, args
  return self~bool(self~absolute(o)~left(5)~lower == "file:")
::method withPath private unguarded
  use strict arg o, p
  d = self~urlParts(self~absolute(o)); d["path"] = p; return self~urlOf(self~urlText(d))
::method xi_nsurl_URLByAppendingPathComponent_ unguarded
  use strict arg o, args
  p = self~urlParts(self~absolute(o))["path"]; if p~right(1) \== "/" then p = p || "/"; t = self~text(args[1]~v); do while t~left(1) == "/"; t = t~substr(2); end; return self~withPath(o, p || self~percent(t, self~pathOnes))
::method xi_nsurl_URLByAppendingPathComponent_isDirectory_ unguarded
  use strict arg o, args
  v = self~xi_nsurl_URLByAppendingPathComponent_(o, args); if self~truth(args[2]) then if v~v~data["text"]~right(1) \== "/" then v~v~data["text"] = v~v~data["text"] || "/"; return v
::method xi_nsurl_URLByAppendingPathExtension_ unguarded
  use strict arg o, args
  return self~withPath(o, self~urlParts(self~absolute(o))["path"] || "." || self~percent(self~text(args[1]~v), self~pathOnes))
::method xi_nsurl_URLByDeletingLastPathComponent unguarded
  use strict arg o, args
  p = self~urlParts(self~absolute(o))["path"]; if p~right(1) == "/" then p = p~left(p~length - 1); return self~withPath(o, p~left(p~lastPos("/")))
::method xi_nsurl_URLByDeletingPathExtension unguarded
  use strict arg o, args
  p = self~urlParts(self~absolute(o))["path"]; i = p~lastPos("."); if i > p~lastPos("/") + 1 then p = p~left(i - 1); return self~withPath(o, p)
::method xi_nsurl_isEqual_ unguarded
  use strict arg o, args
  b = args[1]~v; if \self~kindOf(b, "NSURL") then return self~bool(.false); return self~bool(self~absolute(o) == self~absolute(b))
::method xi_nsurl_hash unguarded
  use strict arg o, args
  t = self~absolute(o); return .OcV~new("ulong", t~length * 7919 + t~right(6, "00"x)~c2d)
::method xi_nsurl_description unguarded
  use strict arg o, args
  if o~data~hasIndex("base") then return self~ns(o~data["text"] "--" self~absolute(o~data["base"])); return self~ns(o~data["text"])
::method xi_nsurl_copy unguarded
  use strict arg o, args
  self~keep(o); return self~owned(o, "@NSURL")

/* ---- NSURLComponents: the parts as they are written ---- */
::method xi_nsurlcomponents_init unguarded
  use strict arg o, args
  o~data = .directory~new; o~data["d"] = self~urlParts(""); return .OcV~new("@NSURLComponents", o)
::method xi_nsurlcomponents_initWithString_ unguarded
  use strict arg o, args
  s = self~text(args[1]~v); if \self~goodUrl(s) & s \== "" then return self~nilObject; o~data = .directory~new; o~data["d"] = self~urlParts(s); return .OcV~new("@NSURLComponents", o)
::method xc_nsurlcomponents_componentsWithString_ unguarded
  use strict arg c, args
  o = self~create("NSURLComponents"); self~fresh(o); return self~xi_nsurlcomponents_initWithString_(o, args)
::method xc_nsurlcomponents_componentsWithURL_resolvingAgainstBaseURL_ unguarded
  use strict arg c, args
  o = self~create("NSURLComponents"); self~fresh(o); return self~xi_nsurlcomponents_initWithString_(o, .array~of(self~ns(self~absolute(args[1]~v))))
::method urlPartOf private unguarded
  use strict arg o, k
  d = o~data["d"]; if \d~hasIndex(k) then return self~nilObject; return self~ns(self~unpercent(d[k]))
::method putPart private unguarded
  use strict arg o, k, x, allowed
  d = o~data["d"]; if x~v == .nil then do; d~remove(k); if k == "path" then d[k] = ""; end; else d[k] = self~percent(self~text(x~v), allowed); if d~hasIndex("host") = .false & (k == "user" | k == "port") then d["host"] = ""; return self~void
::constant plainOnes "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~!$&'()*+,;="
::method xi_nsurlcomponents_scheme unguarded
  use strict arg o, args
  return self~urlPartOf(o, "scheme")
::method xi_nsurlcomponents_host unguarded
  use strict arg o, args
  return self~urlPartOf(o, "host")
::method xi_nsurlcomponents_path unguarded
  use strict arg o, args
  return self~urlPartOf(o, "path")
::method xi_nsurlcomponents_query unguarded
  use strict arg o, args
  return self~urlPartOf(o, "query")
::method xi_nsurlcomponents_fragment unguarded
  use strict arg o, args
  return self~urlPartOf(o, "fragment")
::method xi_nsurlcomponents_user unguarded
  use strict arg o, args
  return self~urlPartOf(o, "user")
::method xi_nsurlcomponents_password unguarded
  use strict arg o, args
  return self~urlPartOf(o, "password")
::method xi_nsurlcomponents_port unguarded
  use strict arg o, args
  if \o~data["d"]~hasIndex("port") then return .OcV~new("@NSNumber", .nil); return self~numberOf("long", o~data["d"]["port"])
::method xi_nsurlcomponents_percentEncodedQuery unguarded
  use strict arg o, args
  if \o~data["d"]~hasIndex("query") then return self~nilObject; return self~ns(o~data["d"]["query"])
::method xi_nsurlcomponents_percentEncodedPath unguarded
  use strict arg o, args
  return self~ns(o~data["d"]["path"])
::method xi_nsurlcomponents_setScheme_ unguarded
  use strict arg o, args
  return self~putPart(o, "scheme", args[1], self~plainOnes)
::method xi_nsurlcomponents_setHost_ unguarded
  use strict arg o, args
  return self~putPart(o, "host", args[1], self~plainOnes)
::method xi_nsurlcomponents_setPath_ unguarded
  use strict arg o, args
  return self~putPart(o, "path", args[1], self~pathOnes)
::method xi_nsurlcomponents_setQuery_ unguarded
  use strict arg o, args
  return self~putPart(o, "query", args[1], self~plainOnes || "/?:@")
::method xi_nsurlcomponents_setFragment_ unguarded
  use strict arg o, args
  return self~putPart(o, "fragment", args[1], self~plainOnes || "/?:@")
::method xi_nsurlcomponents_setUser_ unguarded
  use strict arg o, args
  return self~putPart(o, "user", args[1], self~plainOnes)
::method xi_nsurlcomponents_setPassword_ unguarded
  use strict arg o, args
  return self~putPart(o, "password", args[1], self~plainOnes)
::method xi_nsurlcomponents_setPort_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then o~data["d"]~remove("port"); else o~data["d"]["port"] = args[1]~v~data~v; return self~void
::method xi_nsurlcomponents_queryItems unguarded
  use strict arg o, args
  if \o~data["d"]~hasIndex("query") then return .OcV~new("@NSArray", .nil)
  l = .array~new; do w over o~data["d"]["query"]~makeArray("&"); parse var w n "=" v; if w~pos("=") = 0 then v = .nil; else v = self~unpercent(v); l~append(self~queryItem(self~unpercent(n), v)); end
  return self~arrayOf(l)
::method xi_nsurlcomponents_setQueryItems_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then do; o~data["d"]~remove("query"); return self~void; end
  s = ""; a = self~plainOnes~changeStr("&", "")~changeStr("=", "") || "/?:@"; do q over args[1]~v~data; if s \== "" then s = s || "&"; s = s || self~percent(q~data["name"], a); if q~data~hasIndex("value") then s = s || "=" || self~percent(q~data["value"], a); end
  o~data["d"]["query"] = s; return self~void
::method xi_nsurlcomponents_string unguarded
  use strict arg o, args
  return self~ns(self~urlText(o~data["d"]))
::method xi_nsurlcomponents_URL unguarded
  use strict arg o, args
  return self~urlOf(self~urlText(o~data["d"]))
::method nameOr private unguarded
  use strict arg o
  if o~data["name"] == .nil then return "(null)"; return o~data["name"]
::method queryItem private unguarded
  use strict arg n, v, o = .nil
  o = self~boxFor("NSURLQueryItem", o); o~data["name"] = n; if v \== .nil then o~data["value"] = v; return o
::method xc_nsurlqueryitem_queryItemWithName_value_ unguarded
  use strict arg c, args
  v = .nil; if args[2]~v \== .nil then v = self~text(args[2]~v); return .OcV~new("@NSURLQueryItem", self~queryItem(self~text(args[1]~v), v))
::method xi_nsurlqueryitem_initWithName_value_ unguarded
  use strict arg o, args
  v = .nil; if args[2]~v \== .nil then v = self~text(args[2]~v); return .OcV~new("@NSURLQueryItem", self~queryItem(self~text(args[1]~v), v, o))
::method xi_nsurlqueryitem_name unguarded
  use strict arg o, args
  return self~ns(o~data["name"])
::method xi_nsurlqueryitem_value unguarded
  use strict arg o, args
  if \o~data~hasIndex("value") then return self~nilObject; return self~ns(o~data["value"])
::method xi_nsurlqueryitem_isEqual_ unguarded
  use strict arg o, args
  b = args[1]~v; if \self~kindOf(b, "NSURLQueryItem") then return self~bool(.false); return self~bool(o~data["name"] == b~data["name"] & self~plainOr(o) == self~plainOr(b))
::method plainOr private unguarded
  use strict arg o
  if o~data~hasIndex("value") then return "=" || o~data["value"]; return ""
::method xi_nsurlqueryitem_description unguarded
  use strict arg o, args
  return self~ns("<NSURLQueryItem" self~address(o) || "> {name =" self~nameOr(o) || ", value =" self~plainOr(o)~substr(2) || "}")
::method xi_nsstring_stringByAddingPercentEncodingWithAllowedCharacters_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~refuse("TYPE", "stringByAddingPercentEncodingWithAllowedCharacters: is given nil, which its header does not allow")
  parse value args[1]~v~data with a "ff"x .; return self~ns(self~percent(o~data~string, a))
::method xi_nsstring_stringByRemovingPercentEncoding unguarded
  use strict arg o, args
  s = self~unpercent(o~data~string); if s == .nil then return self~nilObject; return self~ns(s)
::method xc_nscharacterset_URLQueryAllowedCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~plainOnes || "/?:@")
::method xc_nscharacterset_URLFragmentAllowedCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~plainOnes || "/?:@")
::method xc_nscharacterset_URLPathAllowedCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~pathOnes)
::method xc_nscharacterset_URLHostAllowedCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~plainOnes || "[]:")
::method xc_nscharacterset_URLUserAllowedCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~plainOnes)
::method xc_nscharacterset_URLPasswordAllowedCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~plainOnes)

::method xi_nsfilemanager_attributesOfItemAtPath_error_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v); if p~length > 1 & p~right(1) == "/" then p = p~left(p~length - 1); kind = "NSFileTypeDirectory"; n = 4096
  if \self~isFolder(p) then do; s = self~readFile(args[1]~v, args[2]); if s == .nil then return .OcV~new("@NSDictionary", .nil); kind = "NSFileTypeRegular"; n = s~length; end
  self~note("FILE_ATTRIBUTES", "of a file here only its size and kind are known; its dates are the made-up now")
  d = self~create("NSDictionary"); d~data = .OcTable~new(self); self~fresh(d)
  self~tablePut(d, self~strObj("NSFileSize"), self~numberOf("ulong", n)~v); self~tablePut(d, self~strObj("NSFileType"), self~strObj(kind)); self~tablePut(d, self~strObj("NSFileModificationDate"), self~xc_nsdate_date(.nil, .array~new)~v)
  return .OcV~new("@NSDictionary", d)
::method xi_nsdictionary_fileSize unguarded
  use strict arg o, args
  i = o~data~at(self~strObj("NSFileSize")); if i = 0 then return .OcV~new("ulong", 0); return .OcV~new("ulong", o~data~values[i]~data~v)
::method xi_nsdictionary_fileType unguarded
  use strict arg o, args
  i = o~data~at(self~strObj("NSFileType")); if i = 0 then return self~nilObject; return self~lent(o~data~values[i])
::method xi_nsfilemanager_contentsEqualAtPath_andPath_ unguarded
  use strict arg o, args
  a = self~readFile(args[1]~v, self~nilObject); b = self~readFile(args[2]~v, self~nilObject); return self~bool(a \== .nil & a == b)
::method xi_nsfilemanager_isExecutableFileAtPath_ unguarded
  use strict arg o, args
  return self~bool(self~isFolder(self~text(args[1]~v)))
::method xi_nsfilemanager_isDeletableFileAtPath_ unguarded
  use strict arg o, args
  return self~xi_nsfilemanager_fileExistsAtPath_(o, args)
::method xi_nsfilemanager_temporaryDirectory unguarded
  use strict arg o, args
  return self~urlOf("file:///tmp/")
::method xi_nsfilemanager_subpathsAtPath_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v); if p~right(1) == "/" then p = p~left(p~length - 1); l = .array~new
  do k over self~files~allIndexes~sort; r = self~files~under(k, p); if r \== .nil then if r \== "" then l~append(r); end; return self~textsOf(l)

/* ---- property lists, as XML ---- */
::method xmlText private unguarded
  use strict arg s
  return s~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")
::method xmlOf private unguarded                            /* .nil when something in it does not belong */
  use strict arg o, pad
  nl = "0a"x; t = "09"x
  select
    when self~isText(o) then return pad"<string>" || self~xmlText(o~data~string) || "</string>" || nl
    when self~boxed(o) then do
      x = o~data; if x~t == "bool" then do; if x~v = 1 then return pad"<true/>" || nl; return pad"<false/>" || nl; end
      if self~whole(x~t) then return pad"<integer>" || x~v || "</integer>" || nl; return pad"<real>" || .OcFloat~shortest(x~v) || "</real>" || nl
    end
    when self~kindOf(o, "NSData") then return pad"<data>" || nl || pad || o~data~string~encodeBase64 || nl || pad"</data>" || nl
    when self~kindOf(o, "NSArray") then do
      if o~data~items = 0 then return pad"<array/>" || nl; s = pad"<array>" || nl; do x over o~data; y = self~xmlOf(x, pad || t); if y == .nil then return .nil; s = s || y; end; return s || pad"</array>" || nl
    end
    when self~kindOf(o, "NSDictionary") then do
      if o~data~keys~items = 0 then return pad"<dict/>" || nl; s = pad"<dict>" || nl; l = .array~new
      do k over o~data~keys; if \self~isText(k) then return .nil; l~append(k~data~string); end
      do k over l~sort; do i = 1 to o~data~keys~items; if o~data~keys[i]~data~string == k then leave; end; y = self~xmlOf(o~data~values[i], pad || t); if y == .nil then return .nil; s = s || pad || t || "<key>" || self~xmlText(k) || "</key>" || nl || y; end
      return s || pad"</dict>" || nl
    end
    when self~kindOf(o, "NSDate") then return pad"<date>" || self~plistDate(o) || "</date>" || nl
    otherwise return .nil
  end
::method plistOf private unguarded
  use strict arg o
  x = self~xmlOf(o, ""); if x == .nil then return .nil; nl = "0a"x
  return '<?xml version="1.0" encoding="UTF-8"?>' || nl || '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">' || nl || '<plist version="1.0">' || nl || x || "</plist>" || nl
::method fromPlist private unguarded                        /* the object, or .nil */
  expose px pp
  use strict arg s, change
  p = s~pos("<plist"); if p = 0 then return .nil; p = s~pos(">", p); if p = 0 then return .nil
  px = s; pp = p + 1; return self~xmlValue(change)
::method xmlTag private unguarded
  expose px pp
  q = px~pos("<", pp); if q = 0 then return ""; e = px~pos(">", q); if e = 0 then return ""; t = px~substr(q + 1, e - q - 1); pp = e + 1; if t~left(3) == "!--" then do; pp = px~pos("-->", q) + 3; return self~xmlTag; end; return t
::method xmlInside private unguarded
  expose px pp
  use strict arg t
  e = px~pos("</" || t || ">", pp); if e = 0 then return ""; s = px~substr(pp, e - pp); pp = e + t~length + 3; return self~xmlPlain(s)
::method xmlValue private unguarded
  use strict arg change, tag = ""
  if tag == "" then tag = self~xmlTag
  a = "NSArray"; d = "NSDictionary"; if change > 0 then do; a = "NSMutableArray"; d = "NSMutableDictionary"; end; st = "NSString"; if change > 1 then st = "NSMutableString"
  select case tag
    when "string" then return self~fresh(self~newString(self~xmlInside("string"), st))
    when "string/" then return self~strObj("")
    when "integer" then return self~numberOf("long", self~xmlInside("integer")~strip + 0)~v
    when "real" then return self~numberOf("double", .OcFloat~round(self~xmlInside("real")~strip + 0))~v
    when "true/" then return self~numberOf("bool", 1)~v
    when "false/" then return self~numberOf("bool", 0)~v
    when "data" then return self~dataOf(self~xmlInside("data")~space(0)~changeStr("0a"x, "")~changeStr("09"x, "")~decodeBase64)~v
    when "array/" then return self~arrayOf(.array~new, a)~v
    when "array" then do; l = .array~new; do forever; t = self~xmlTag; if t == "/array" | t == "" then leave; x = self~xmlValue(change, t); if x == .nil then return .nil; l~append(x); end; return self~arrayOf(l, a)~v; end
    when "dict", "dict/" then do
      o = self~create(d); o~data = .OcTable~new(self); self~fresh(o); if tag == "dict/" then return o
      do forever; t = self~xmlTag; if t == "/dict" | t == "" then leave; if t \== "key" then return .nil; k = self~strObj(self~xmlInside("key")); x = self~xmlValue(change); if x == .nil then return .nil; self~tablePut(o, k, x); end
      return o
    end
    when "date" then return self~plistMoment(self~xmlInside("date"))
    otherwise return .nil
  end
::method xc_nspropertylistserialization_dataWithPropertyList_format_options_error_ unguarded
  use strict arg c, args
  if args[2]~v \= 100 then self~refuse("NOT_HERE", "property lists other than as XML")
  s = self~plistOf(args[1]~v); if s == .nil then do; self~failed(args[4], "NSCocoaErrorDomain", 3851, "Property list invalid for format: 100"); return .OcV~new("@NSData", .nil); end
  return self~dataOf(s)
::method xc_nspropertylistserialization_propertyListWithData_options_format_error_ unguarded
  use strict arg c, args
  x = .nil; if args[1]~v \== .nil then x = self~fromPlist(args[1]~v~data~string, args[2]~v)
  if x == .nil then do; self~failed(args[4], "NSCocoaErrorDomain", 3840, "The data couldn" || "e28099"x || "t be read because it isn" || "e28099"x || "t in the correct format."); return self~nilObject; end
  self~answerAt(args[3], .OcV~new("ulong", 100)); return .OcV~new("@", x)
::method xc_nspropertylistserialization_propertyList_isValidForFormat_ unguarded
  use strict arg c, args
  return self~bool(self~xmlOf(args[1]~v, "") \== .nil)
::method writePlist private unguarded
  use strict arg o, args
  s = self~plistOf(o); if s == .nil then return self~bool(.false); return self~writeFile(args[1]~v, s, self~nilObject)
::method readPlist private unguarded
  use strict arg path, kind, change
  s = self~readFile(path, self~nilObject); if s == .nil then return .nil; o = self~fromPlist(s, change); if o == .nil then return .nil; if \self~kindOf(o, kind) then return .nil; return o
::method xi_nsarray_writeToFile_atomically_ unguarded
  use strict arg o, args
  return self~writePlist(o, args)
::method xi_nsdictionary_writeToFile_atomically_ unguarded
  use strict arg o, args
  return self~writePlist(o, args)
::method xc_nsarray_arrayWithContentsOfFile_ unguarded
  use strict arg c, args
  return .OcV~new("@NSArray", self~readPlist(args[1]~v, "NSArray", c~name == "NSMutableArray"))
::method xc_nsdictionary_dictionaryWithContentsOfFile_ unguarded
  use strict arg c, args
  return .OcV~new("@NSDictionary", self~readPlist(args[1]~v, "NSDictionary", c~name == "NSMutableDictionary"))
::method xi_nsarray_initWithContentsOfFile_ unguarded
  use strict arg o, args
  x = self~readPlist(args[1]~v, "NSArray", 0); if x == .nil then return self~nilObject; return self~fill(o, x~data)
::method xi_nsdictionary_initWithContentsOfFile_ unguarded
  use strict arg o, args
  x = self~readPlist(args[1]~v, "NSDictionary", 0); if x == .nil then return self~nilObject; if \o~data~isA(.OcTable) then o~data = .OcTable~new(self); do i = 1 to x~data~keys~items; self~tablePut(o, x~data~keys[i], x~data~values[i]); end; return .OcV~new("@NSDictionary", o)

/* ---- NSAttributedString: a text and runs of attributes ---- */
::method attr private unguarded
  use strict arg s, runs, o = .nil, cls = "NSAttributedString"
  if o == .nil then do; o = self~create(cls); self~fresh(o); end
  o~data = .directory~new; o~data["s"] = s; o~data["held"] = .array~new; self~setRuns(o, runs); return o
::method setRuns private unguarded                          /* neighbours that are alike become one */
  use strict arg o, runs
  l = .array~new
  do r over runs
    if r[1] = 0 then iterate
    if l~items > 0 then if self~sameTable(l~lastItem[2], r[2]) then do; l[l~items] = .array~of(l~lastItem[1] + r[1], l~lastItem[2]); iterate; end
    l~append(r)
  end
  new = .array~new; do r over l; self~keep(r[2]); new~append(r[2]); end; old = o~data["held"]; o~data["held"] = new; o~data["runs"] = l; do x over old; self~drop(x); end
::method sameTable private unguarded
  use strict arg a, b
  if a == b then return .true; if a~data~keys~items \= b~data~keys~items then return .false
  do i = 1 to a~data~keys~items; j = b~data~at(a~data~keys[i]); if j = 0 then return .false; if \self~same(a~data~values[i], b~data~values[j]) then return .false; end
  return .true
::method freshTable private unguarded
  use strict arg a
  d = self~create("NSDictionary"); d~data = .OcTable~new(self); self~fresh(d); if a \== .nil then do i = 1 to a~data~keys~items; self~tablePut(d, a~data~keys[i], a~data~values[i]); end; return d
::method attrLength private unguarded
  use strict arg o
  return self~units(o~data["s"])
::method runsOf private unguarded                           /* the runs of a part */
  use strict arg o, l, n
  r = .array~new; at = 0
  do x over o~data["runs"]; a = max(at, l); b = min(at + x[1], l + n); if b > a then r~append(.array~of(b - a, x[2], a)); at = at + x[1]; end
  return r
::method attrRange private unguarded
  use strict arg o, r, who
  return self~rangeIn(r, self~attrLength(o), "-[NSConcreteMutableAttributedString" who || "]")
::method xi_nsattributedstring_initWithString_ unguarded
  use strict arg o, args
  s = self~needText(args, 1, "-[NSConcreteAttributedString initWithString:]"); self~attr(s, .array~of(.array~of(self~units(s), self~freshTable(.nil))), o); return .OcV~new("@" || o~cls~name, o)
::method xi_nsattributedstring_initWithString_attributes_ unguarded
  use strict arg o, args
  s = self~needText(args, 1, "-[NSConcreteAttributedString initWithString:]"); self~attr(s, .array~of(.array~of(self~units(s), self~freshTable(args[2]~v))), o); return .OcV~new("@" || o~cls~name, o)
::method xi_nsattributedstring_initWithAttributedString_ unguarded
  use strict arg o, args
  self~attr(args[1]~v~data["s"], args[1]~v~data["runs"], o); return .OcV~new("@" || o~cls~name, o)
::method xi_nsattributedstring_string unguarded
  use strict arg o, args
  return self~ns(o~data["s"])
::method xi_nsattributedstring_length unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~attrLength(o))
::method runAt private unguarded
  use strict arg o, i, who
  if i >= self~attrLength(o) then self~throwNew("NSRangeException", "*** -[NSConcreteAttributedString" who || "]: Out of bounds")
  at = 0; do x over o~data["runs"]; if i < at + x[1] then return .array~of(at, x[1], x[2]); at = at + x[1]; end
::method xi_nsattributedstring_attributesAtIndex_effectiveRange_ unguarded
  use strict arg o, args
  r = self~runAt(o, args[1]~v, "attributesAtIndex:effectiveRange:"); self~answerAt(args[2], self~range2(r[1], r[2])); return .OcV~new("@NSDictionary", r[3])
::method xi_nsattributedstring_attribute_atIndex_effectiveRange_ unguarded
  use strict arg o, args
  r = self~runAt(o, args[2]~v, "attribute:atIndex:effectiveRange:"); self~answerAt(args[3], self~range2(r[1], r[2])); j = r[3]~data~at(args[1]~v); if j = 0 then return self~nilObject; return self~lent(r[3]~data~values[j])
::method textPart private unguarded
  use strict arg s, l, n
  if self~ascii(s) then return s~substr(l + 1, n); u = self~unitsOf(s); return self~fromUnits(u~section(l + 1, n))
::method xi_nsattributedstring_attributedSubstringFromRange_ unguarded
  use strict arg o, args
  r = self~attrRange(o, args[1], "attributedSubstringFromRange:"); return .OcV~new("@NSAttributedString", self~attr(self~textPart(o~data["s"], r[1], r[2]), self~runsOf(o, r[1], r[2])))
::method xi_nsattributedstring_isEqualToAttributedString_ unguarded
  use strict arg o, args
  b = args[1]~v; if \self~kindOf(b, "NSAttributedString") then return self~bool(.false); if o~data["s"] \== b~data["s"] | o~data["runs"]~items \= b~data["runs"]~items then return self~bool(.false)
  do i = 1 to o~data["runs"]~items; if o~data["runs"][i][1] \= b~data["runs"][i][1] then return self~bool(.false); if \self~sameTable(o~data["runs"][i][2], b~data["runs"][i][2]) then return self~bool(.false); end; return self~bool(.true)
::method xi_nsattributedstring_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nsattributedstring_isEqualToAttributedString_(o, args)
::method xi_nsattributedstring_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["s"]~length)
::method xi_nsattributedstring_enumerateAttributesInRange_options_usingBlock_ unguarded
  use strict arg o, args
  g = self~attrRange(o, args[1], "enumerateAttributesInRange:options:usingBlock:"); stop = self~blockStop; l = self~runsOf(o, g[1], g[2]); if args[2]~v // 4 % 2 = 1 then l = self~turned2(l)
  do r over l; self~callBlock(args[3]~v, .array~of(.OcV~new("@NSDictionary", r[2]), self~range2(r[3], r[1]), self~stopArg(stop))); if stop~v \= 0 then leave; end; return self~void
::method turned2 private unguarded
  use strict arg l
  r = .array~new; do i = l~items to 1 by -1; r~append(l[i]); end; return r
::method xi_nsattributedstring_enumerateAttribute_inRange_options_usingBlock_ unguarded
  use strict arg o, args
  g = self~attrRange(o, args[2], "enumerateAttribute:inRange:options:usingBlock:"); stop = self~blockStop; l = .array~new
  do r over self~runsOf(o, g[1], g[2])
    j = r[2]~data~at(args[1]~v); v = .nil; if j > 0 then v = r[2]~data~values[j]; same = .false
    if l~items > 0 then do; w = l~lastItem[2]; if w == .nil | v == .nil then same = w == v; else same = self~same(w, v); end
    if same then l[l~items] = .array~of(l~lastItem[1] + r[1], v, l~lastItem[3]); else l~append(.array~of(r[1], v, r[3]))
  end
  if args[3]~v // 4 % 2 = 1 then l = self~turned2(l)
  do r over l; self~callBlock(args[4]~v, .array~of(.OcV~new("@", r[2]), self~range2(r[3], r[1]), self~stopArg(stop))); if stop~v \= 0 then leave; end; return self~void
::method xi_nsattributedstring_description unguarded
  use strict arg o, args
  s = ""; at = 0; do r over o~data["runs"]; s = s || self~textPart(o~data["s"], at, r[1]) || self~plain(r[2]); at = at + r[1]; end; return self~ns(s)
::method xi_nsattributedstring_copy unguarded
  use strict arg o, args
  if o~cls~name == "NSAttributedString" then do; self~keep(o); return self~owned(o, "@NSAttributedString"); end; n = self~create("NSAttributedString"); self~attr(o~data["s"], o~data["runs"], n); return self~owned(n, "@NSAttributedString")
::method xi_nsattributedstring_mutableCopy unguarded
  use strict arg o, args
  n = self~create("NSMutableAttributedString"); self~attr(o~data["s"], o~data["runs"], n); return self~owned(n, "@NSMutableAttributedString")
::method change2 private unguarded                          /* each run in a part goes through one change */
  use strict arg o, r, what, x
  n = self~attrLength(o); l = self~runsOf(o, 0, r[1])
  do y over self~runsOf(o, r[1], r[2])
    if what == "set" then d = self~freshTable(x)
    else do; d = self~freshTable(y[2]); if what == "add" then do i = 1 to x~data~keys~items; self~tablePut(d, x~data~keys[i], x~data~values[i]); end; else do; if d~data~at(x) > 0 then self~send(.OcV~new("@", self~asMutable(d)), "removeObjectForKey:", .array~of(.OcV~new("@", x))); end; end
    l~append(.array~of(y[1], d))
  end
  l~appendAll(self~runsOf(o, r[1] + r[2], n - r[1] - r[2])); self~setRuns(o, l); return self~void
::method asMutable private unguarded
  use strict arg d
  d~cls = self~classNamed("NSMutableDictionary"); return d
::method xi_nsmutableattributedstring_addAttribute_value_range_ unguarded
  use strict arg o, args
  if args[2]~v == .nil then self~throwNew("NSInvalidArgumentException", "NSConcreteMutableAttributedString addAttribute:value:range:: nil value"); d = self~freshTable(.nil); self~tablePut(d, args[1]~v, args[2]~v); return self~change2(o, self~attrRange(o, args[3], "addAttribute:value:range:"), "add", d)
::method xi_nsmutableattributedstring_addAttributes_range_ unguarded
  use strict arg o, args
  return self~change2(o, self~attrRange(o, args[2], "addAttributes:range:"), "add", self~freshTable(args[1]~v))
::method xi_nsmutableattributedstring_setAttributes_range_ unguarded
  use strict arg o, args
  return self~change2(o, self~attrRange(o, args[2], "setAttributes:range:"), "set", args[1]~v)
::method xi_nsmutableattributedstring_removeAttribute_range_ unguarded
  use strict arg o, args
  return self~change2(o, self~attrRange(o, args[2], "removeAttribute:range:"), "remove", args[1]~v)
::method splice private unguarded
  use strict arg o, r, s, runs
  n = self~attrLength(o); t = self~textPart(o~data["s"], 0, r[1]) || s || self~textPart(o~data["s"], r[1] + r[2], n - r[1] - r[2])
  l = self~runsOf(o, 0, r[1]); l~appendAll(runs); l~appendAll(self~runsOf(o, r[1] + r[2], n - r[1] - r[2])); o~data["s"] = t; self~setRuns(o, l); return self~void
::method xi_nsmutableattributedstring_appendAttributedString_ unguarded
  use strict arg o, args
  return self~splice(o, .array~of(self~attrLength(o), 0), args[1]~v~data["s"], args[1]~v~data["runs"])
::method xi_nsmutableattributedstring_insertAttributedString_atIndex_ unguarded
  use strict arg o, args
  if args[2]~v > self~attrLength(o) then self~throwNew("NSRangeException", "NSMutableRLEArray replaceObjectsInRange:withObject:length:: Out of bounds"); return self~splice(o, .array~of(args[2]~v, 0), args[1]~v~data["s"], args[1]~v~data["runs"])
::method xi_nsmutableattributedstring_replaceCharactersInRange_withAttributedString_ unguarded
  use strict arg o, args
  return self~splice(o, self~attrRange(o, args[1], "replaceCharactersInRange:withAttributedString:"), args[2]~v~data["s"], args[2]~v~data["runs"])
::method xi_nsmutableattributedstring_replaceCharactersInRange_withString_ unguarded
  use strict arg o, args
  r = self~attrRange(o, args[1], "replaceCharactersInRange:withString:"); s = self~needText(args, 2, "replaceCharactersInRange:withString:")
  i = r[1]; if r[2] = 0 & i > 0 then i = i - 1; if self~attrLength(o) = 0 then d = self~freshTable(.nil); else d = self~runAt(o, min(i, self~attrLength(o) - 1), "")[3]
  return self~splice(o, r, s, .array~of(.array~of(self~units(s), d)))
::method xi_nsmutableattributedstring_deleteCharactersInRange_ unguarded
  use strict arg o, args
  return self~splice(o, self~attrRange(o, args[1], "deleteCharactersInRange:"), "", .array~new)
::method xi_nsmutableattributedstring_setAttributedString_ unguarded
  use strict arg o, args
  return self~splice(o, .array~of(0, self~attrLength(o)), args[1]~v~data["s"], args[1]~v~data["runs"])
::method xi_nsmutableattributedstring_beginEditing unguarded
  use strict arg o, args
  return self~void
::method xi_nsmutableattributedstring_endEditing unguarded
  use strict arg o, args
  return self~void

/* ---- NSBundle: a program without a bundle ---- */
::method xc_nsbundle_mainBundle unguarded
  use strict arg c, args
  o = self~boxFor("NSBundle"); self~note("NO_BUNDLE", "there is no application round the program here: its bundle is empty"); return .OcV~new("@NSBundle", o)
::method xc_nsbundle_bundleForClass_ unguarded
  use strict arg c, args
  return self~xc_nsbundle_mainBundle(c, args)
::method xi_nsbundle_bundleIdentifier unguarded
  use strict arg o, args
  return self~nilObject
::method xi_nsbundle_infoDictionary unguarded
  use strict arg o, args
  return .OcV~new("@NSDictionary", self~freshTable(.nil))
::method xi_nsbundle_objectForInfoDictionaryKey_ unguarded
  use strict arg o, args
  return self~nilObject
::method xi_nsbundle_pathForResource_ofType_ unguarded
  use strict arg o, args
  return self~nilObject
::method xi_nsbundle_URLForResource_withExtension_ unguarded
  use strict arg o, args
  return self~nilObject
::method xi_nsbundle_bundlePath unguarded
  use strict arg o, args
  return self~ns("/")
::method xi_nsbundle_localizedStringForKey_value_table_ unguarded
  use strict arg o, args
  if args[2]~v \== .nil then if self~text(args[2]~v) \== "" then return .OcV~new("@NSString", args[2]~v); return .OcV~new("@NSString", args[1]~v)
