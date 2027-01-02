/* OcUnder.cls -- classes of one's own under more of Foundation's classes, NSUserDefaults of a suite, NSURLCache with NSCachedURLResponse.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2027-01-01. */
::requires "OcXml.cls"
::class OcUnder public subclass OcXml
::constant module_version "0.39"
::constant module_lastChanged "2027-01-01"
::constant UNI_NSUserDefaults "init initWithSuiteName:"
::constant UNC_NSURLCache "sharedURLCache setSharedURLCache:"
::constant UNI_NSURLCache "init initWithMemoryCapacity:diskCapacity:diskPath: memoryCapacity setMemoryCapacity: diskCapacity setDiskCapacity: currentMemoryUsage currentDiskUsage cachedResponseForRequest: storeCachedResponse:forRequest: removeCachedResponseForRequest: removeAllCachedResponses"
::constant UNI_NSCachedURLResponse "initWithResponse:data: initWithResponse:data:userInfo:storagePolicy: response data userInfo storagePolicy copy copyWithZone:"
/* each of these was tried with a class of one's own, beside a compiled program: an override, super, a property, super's init */
::constant ownable "NSByteCountFormatter NSCache NSCoder NSCondition NSConditionLock NSDate NSDateComponents NSDateFormatter NSFileManager NSHTTPURLResponse NSKeyedArchiver NSKeyedUnarchiver NSLock NSMutableURLRequest NSNotificationCenter NSNumberFormatter NSOperationQueue NSProcessInfo NSProgress NSRecursiveLock NSScanner NSUndoManager NSURL NSURLCache NSURLRequest NSURLResponse NSUserDefaults NSXMLDocument NSXMLElement NSXMLParser"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "UNI_"; if ofClass then k = "UNC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" ")); return l
::method ownAllowed unguarded                          /* may a class be made under this one? d: what was read of it, or .nil */
  use strict arg top, d
  if wordpos(top~name, "NSObject NSURLProtocol NSException NSError NSProxy NSEnumerator NSOperation NSThread NSValueTransformer NSFormatter NSUnit NSDimension NSUnitConverter NSUnitConverterLinear") > 0 | self~hasMethod("UNITS_" || top~name) then return .true
  if wordpos(top~name, self~ownable) = 0 then return .false; if d == .nil then return .true
  told = ""
  do s over d~imeth~allIndexes~sort
    if s~left(4) == "init" | wordpos(s, "dealloc description debugDescription copy copyWithZone: isEqual: hash") > 0 then iterate
    if self~nativeIn(top, s) then do
      if top~name~left(7) == "NSKeyed" then if s~left(6) == "encode" | s~left(6) == "decode" | s~pos("class") = 1 then self~refuse("UNSUPPORTED", "-[" || d~name s || "]: an archiver here writes and reads the inner objects itself and would not ask it", d~imeth[s]~line)
      told = told s
    end
  end
  if told \== "" & wordpos(top~name, "NSCoder NSDate") = 0 then self~note("OVERRIDE_INSIDE", d~name "writes" told~strip "of" top~name "anew: whoever sends it gets the new one, super gets the old one, but the library's own code may go past it, here in other places than on a Mac", d~line)
  return .true
::method nativeIn private unguarded
  use strict arg c, s
  do while c \== .nil; if c~name \== "NSObject" then if self~nativeList(c~name, .false)~hasItem(s) then return .true; c = c~up; end; return .false

/* ---- a date of one's own says itself when it is ---- */
::method callNative unguarded
  use strict arg cls, sel, r, args, ofClass
  if \ofClass then self~ownDate(r~v, sel); do a over args; if a~isA(.OcV) then self~ownDate(a~v, ""); end
  if \ofClass then if wordpos(sel~left(3), "set rem reg") > 0 then self~sharedTable(r~v)
  return self~callNative:super(cls, sel, r, args, ofClass)
::method sharedTable private unguarded                   /* several NSUserDefaults have one table: what changes in one changes in all, for the journal too */
  use strict arg o
  if \self~kindOf(o, "NSUserDefaults") then return
  do x over self~singles~allItems; if x~isA(.OcObject) then if x \== o & x~data == o~data then self~markTouched(x); end
::method ownDate private unguarded
  expose asked
  use strict arg o, sel
  if \o~isA(.OcObject) then return; c = o~cls; if c~builtin then return; if sel~left(4) == "init" | wordpos(sel, "retain release autorelease dealloc class isKindOfClass: respondsToSelector:") > 0 then return
  mine = .false; do while \c~builtin; if c~imeth~hasIndex("timeIntervalSinceReferenceDate") then mine = .true; c = c~up; if c == .nil then return; end
  if c~name \== "NSDate" | \mine then return
  if \var("asked") then asked = .identityTable~new; if asked~hasIndex(o) then return
  asked[o] = 1; v = self~send(.OcV~new("@", o), "timeIntervalSinceReferenceDate", .array~new); asked~remove(o)
  self~redated(o, self~shifted(self~convert(v, "double"), 978307200))

/* ---- the name of a lock is not the lock ---- */
::method xi_nsrecursivelock_name unguarded
  use strict arg o, args
  return self~xi_nslock_name(o, args)
::method xi_nsrecursivelock_setName_ unguarded
  use strict arg o, args
  return self~xi_nslock_setName_(o, args)

/* ---- NSUserDefaults: one table for each suite, kept as long as the run ---- */
::method suite private unguarded
  use strict arg o, name
  s = self~singles; d = self~xc_nsuserdefaults_standardUserDefaults(.nil, .array~new)~v
  if name == .nil then o~data = d~data
  else do; k = "NSUserDefaults" name; if s~hasIndex(k) then o~data = s[k]~data; else do; o~data = .OcTable~new(self); s[k] = o; end; end
  k = "NSUserDefaults of" o~id; self~keep(o); s[k] = o; return self~selfAs(o)
::method xi_nsuserdefaults_init unguarded
  use strict arg o, args
  return self~suite(o, .nil)
::method xi_nsuserdefaults_initWithSuiteName_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~suite(o, .nil); n = self~text(args[1]~v); if n == "NSGlobalDomain" then return .OcV~new("@NSUserDefaults", .nil); return self~suite(o, n)

/* ---- NSURLCache ---- */
::method xc_nsurlcache_sharedURLCache unguarded
  use strict arg c, args
  s = self~singles; if \s~hasIndex("NSURLCache") then do; o = self~create("NSURLCache"); self~cacheFill(o, 4 * 1024 * 1024, 20 * 1024 * 1024); s["NSURLCache"] = o; end; return .OcV~new("@NSURLCache", s["NSURLCache"])
::method xc_nsurlcache_setSharedURLCache_ unguarded
  use strict arg c, args
  s = self~singles; was = .nil; if s~hasIndex("NSURLCache") then was = s["NSURLCache"]; if args[1]~v == .nil then s~remove("NSURLCache"); else do; self~keep(args[1]~v); s["NSURLCache"] = args[1]~v; end; if was \== .nil then self~drop(was); return self~void
::method cacheFill private unguarded
  use strict arg o, memory, disk
  o~data = .directory~new; o~data["memory"] = memory; o~data["disk"] = disk; o~data["order"] = .array~new; self~markTouched(o); return o
::method xi_nsurlcache_init unguarded
  use strict arg o, args
  return self~selfAs(self~cacheFill(o, 4 * 1024 * 1024, 20 * 1024 * 1024))
::method xi_nsurlcache_initWithMemoryCapacity_diskCapacity_diskPath_ unguarded
  use strict arg o, args
  return self~selfAs(self~cacheFill(o, self~convert(args[1], "ulong"), self~convert(args[2], "ulong")))
::method xi_nsurlcache_memoryCapacity unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["memory"])
::method xi_nsurlcache_setMemoryCapacity_ unguarded
  use strict arg o, args
  o~data["memory"] = self~convert(args[1], "ulong"); self~cacheTrim(o); return self~void
::method xi_nsurlcache_diskCapacity unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["disk"])
::method xi_nsurlcache_setDiskCapacity_ unguarded
  use strict arg o, args
  o~data["disk"] = self~convert(args[1], "ulong"); return self~void
::method cacheUse private unguarded
  use strict arg o
  n = 0; do k over o~data["order"]; n = n + o~data[k]~data["data"]~data~string~length; end; return n
::method xi_nsurlcache_currentMemoryUsage unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~cacheUse(o))
::method xi_nsurlcache_currentDiskUsage unguarded
  use strict arg o, args
  return .OcV~new("ulong", 0)
::method cacheKey private unguarded
  use strict arg v
  u = self~send(v, "URL", .array~new); if u~v == .nil then return ""; m = self~send(v, "HTTPMethod", .array~new); w = "GET"; if m~v \== .nil then w = self~text(m~v); return "of" w self~text(self~send(u, "absoluteString", .array~new)~v)
::method xi_nsurlcache_cachedResponseForRequest_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSCachedURLResponse", .nil); k = self~cacheKey(args[1]); if \o~data~hasIndex(k) then return .OcV~new("@NSCachedURLResponse", .nil); return .OcV~new("@NSCachedURLResponse", self~lent(o~data[k])~v)
::method xi_nsurlcache_storeCachedResponse_forRequest_ unguarded
  use strict arg o, args
  if args[1]~v == .nil | args[2]~v == .nil then return self~void; if args[1]~v~data["policy"] = 2 then return self~void
  self~note("URL_CACHE", "what is stored is in the cache at once and stays until there is no room; a Mac stores it a little later and may leave it out, and nothing here is kept on a disk")
  k = self~cacheKey(args[2]); self~cacheOut(o, k); self~put2(o, k, args[1]~v); o~data["order"]~append(k); self~cacheTrim(o); return self~void
::method cacheOut private unguarded
  use strict arg o, k
  l = o~data["order"]; i = l~index(k); if i \== .nil then do; l~delete(i); self~put2(o, k, .nil); end
::method cacheTrim private unguarded                   /* the oldest go first */
  use strict arg o
  do while o~data["order"]~items > 0; if self~cacheUse(o) <= o~data["memory"] then return; self~cacheOut(o, o~data["order"][1]); end
::method xi_nsurlcache_removeCachedResponseForRequest_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then self~cacheOut(o, self~cacheKey(args[1])); return self~void
::method xi_nsurlcache_removeAllCachedResponses unguarded
  use strict arg o, args
  do k over o~data["order"]~copy; self~cacheOut(o, k); end; return self~void
::method xi_nscachedurlresponse_initWithResponse_data_ unguarded
  use strict arg o, args
  return self~xi_nscachedurlresponse_initWithResponse_data_userInfo_storagePolicy_(o, .array~of(args[1], args[2], self~nilObject, .OcV~new("ulong", 0)))
::method xi_nscachedurlresponse_initWithResponse_data_userInfo_storagePolicy_ unguarded
  use strict arg o, args
  if args[1]~v == .nil | args[2]~v == .nil then self~throwNew("NSInvalidArgumentException", "-[NSCachedURLResponse initWithResponse:data:]: nil argument")
  o~data = .directory~new; self~put2(o, "response", args[1]~v); self~putCopy(o, "data", args[2]~v); if args[3]~v \== .nil then self~putCopy(o, "info", args[3]~v); o~data["policy"] = self~convert(args[4], "ulong"); return self~selfAs(o)
::method xi_nscachedurlresponse_response unguarded
  use strict arg o, args
  return .OcV~new("@NSURLResponse", self~held2(o, "response")~v)
::method xi_nscachedurlresponse_data unguarded
  use strict arg o, args
  return .OcV~new("@NSData", self~held2(o, "data")~v)
::method xi_nscachedurlresponse_userInfo unguarded
  use strict arg o, args
  return .OcV~new("@NSDictionary", self~held2(o, "info")~v)
::method xi_nscachedurlresponse_storagePolicy unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["policy"])
::method xi_nscachedurlresponse_copy unguarded
  use strict arg o, args
  self~keep(o); return .OcV~new("@NSCachedURLResponse", o)
::method xi_nscachedurlresponse_copyWithZone_ unguarded
  use strict arg o, args
  return self~xi_nscachedurlresponse_copy(o, args)
