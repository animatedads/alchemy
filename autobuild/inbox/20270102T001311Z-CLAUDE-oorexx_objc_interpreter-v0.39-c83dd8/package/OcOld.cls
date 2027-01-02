/* OcOld.cls -- what older Objective-C programs lean on: NSArchiver and NSUnarchiver, coding without keys,
 *  NSInvocationOperation, Block_copy and Block_release.
 *  An old archive is kept as the keyed one is: its bytes only name it, and what stands in it are values one
 *  after the other instead of values by key.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-29. */
::requires "OcCrew.cls"
::options digits 60

::class OcOld public subclass OcCrew
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::constant LI_NSCoder "encodeObject: encodeRootObject: encodeConditionalObject: encodeBycopyObject: encodeByrefObject: encodeValueOfObjCType:at: encodeValuesOfObjCTypes: encodeArrayOfObjCType:count:at: encodeBytes:length: encodeDataObject: encodePropertyList: decodeObject decodeValueOfObjCType:at: decodeValueOfObjCType:at:size: decodeValuesOfObjCTypes: decodeArrayOfObjCType:count:at: decodeBytesWithReturnedLength: decodeDataObject decodePropertyList versionForClassName: allowsKeyedCoding"
::constant LI_NSArchiver "initForWritingWithMutableData: archiverData"
::constant LC_NSArchiver "archivedDataWithRootObject: archiveRootObject:toFile:"
::constant LI_NSUnarchiver "initForReadingWithData: isAtEnd"
::constant LC_NSUnarchiver "unarchiveObjectWithData: unarchiveObjectWithFile:"
::constant LI_NSInvocationOperation "initWithTarget:selector:object: initWithInvocation: invocation result main"
::constant LI_NSDate "descriptionWithCalendarFormat:timeZone:locale: dateWithCalendarFormat:timeZone:"
::constant LC_NSCalendarDate "calendarDate dateWithString: dateWithString:calendarFormat: dateWithString:calendarFormat:locale: dateWithYear:month:day:hour:minute:second:timeZone:"
::constant LI_NSCalendarDate "init initWithString: initWithString:calendarFormat: initWithString:calendarFormat:locale: initWithYear:month:day:hour:minute:second:timeZone: dayOfCommonEra dayOfMonth dayOfWeek dayOfYear hourOfDay minuteOfHour monthOfYear secondOfMinute yearOfCommonEra description descriptionWithCalendarFormat: descriptionWithCalendarFormat:locale: descriptionWithLocale: calendarFormat setCalendarFormat: timeZone setTimeZone: dateByAddingYears:months:days:hours:minutes:seconds: years:months:days:hours:minutes:seconds:sinceDate:"
::constant LI_NSFileManager "removeFileAtPath:handler: createDirectoryAtPath:attributes: copyPath:toPath:handler: movePath:toPath:handler: linkPath:toPath:handler: directoryContentsAtPath: fileAttributesAtPath:traverseLink: changeFileAttributes:atPath: pathContentOfSymbolicLinkAtPath: createSymbolicLinkAtPath:pathContent:"
::constant LI_NSString "lossyCString getCString: getCString:maxLength: initWithCString:length: initWithCStringNoCopy:length:freeWhenDone: initWithContentsOfFile: initWithContentsOfURL: writeToURL:atomically:"
::constant LC_NSString "stringWithContentsOfURL: stringWithCString:length:"
::constant LI_NSArray "sortedArrayHint sortedArrayUsingFunction:context:hint:"
::constant LI_NSMutableArray "removeObjectsFromIndices:numIndices:"
::constant LI_NSDictionary "initWithObjects:forKeys:count:"
::constant LI_NSData "initWithContentsOfMappedFile:"
::constant LC_NSData "dataWithContentsOfMappedFile:"
::constant LI_NSNumberFormatter "setHasThousandSeparators: setThousandSeparator:"
::constant LI_NSAutoreleasePool "addObject:"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "LI_"; if ofClass then k = "LC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  return l
::method callNative unguarded                             /* these take as many as their types say */
  use strict arg cls, sel, r, args, ofClass
  if ofClass then if cls == "NSDate" then if r~v~name == "NSCalendarDate" then do      /* NSDate's own class methods make calendar dates of it */
    v = self~callNative:super(cls, sel, r, args, .true); if v~v~isA(.OcObject) then if v~v~cls~name == "NSDate" then return self~calDate(v~v~data~v); return v
  end
  if sel == "encodeValuesOfObjCTypes:" | sel == "decodeValuesOfObjCTypes:" then if cls == "NSCoder" then return self~sendWith("xi_nscoder_" || sel~changeStr(":", "_"), .array~of(r~v, args))
  if ofClass | sel~left(4) \== "init" then return self~callNative:super(cls, sel, r, args, ofClass)
  v = self~callNative:super(cls, sel, r, args, ofClass)
  if v~v == .nil then if \self~arc then if r~v~isA(.OcObject) then if \r~v~dead then self~drop(r~v)      /* an init that answers nil has let go of what alloc made */
  return v

/* ---- which coder a packing or unpacking works with ---- */
::method archiving unguarded
  expose aged
  use strict arg secure, o = .nil
  aged = .false; self~archiving:super(secure, o)
::method reading unguarded
  expose aged
  use strict arg secure, policy, o = .nil
  aged = .false; self~reading:super(secure, policy, o)
::method coder unguarded
  expose aged
  use strict arg cls
  if var("aged") then if aged then cls = "NS" || cls~substr(8); return self~coder:super(cls)        /* NSKeyedArchiver: NSArchiver */
::method agedFor private unguarded                        /* what this coder puts away, it puts away its own way */
  expose aged
  use strict arg o
  if \var("aged") then aged = .false; was = aged; aged = \self~kindOf(o, "NSKeyedArchiver") & \self~kindOf(o, "NSKeyedUnarchiver"); return was
::method agedAgain private unguarded
  expose aged
  use strict arg was
  aged = was
::method fromArchive unguarded                            /* a keyed reader does not read an old archive, nor the other way round */
  expose wanted
  use strict arg d
  if \var("wanted") then wanted = .false; old = wanted; wanted = .false
  p = self~fromArchive:super(d); if p == .nil then return .nil
  is = .false; if p[1] \== .nil then is = p[1][1] == "TYPED"; if is \= old then return .nil; return p
::method oldFields private unguarded                      /* the values of an old archive, or .nil */
  expose wanted
  use strict arg d
  wanted = .true; p = self~fromArchive(d); wanted = .false; if p == .nil then return .nil; return p[1][2]
::method agedNow private unguarded
  expose aged
  use strict arg on
  aged = on

/* ---- NSArchiver and NSUnarchiver ---- */
::method xc_nsarchiver_archivedDataWithRootObject_ unguarded
  use strict arg c, args
  self~archiving(.false); self~agedNow(.true); f = .directory~new; f["#1"] = self~packed(args[1]~v, .identityTable~new); self~agedNow(.false)
  return self~archiveOf(.array~of("TYPED", f))
::method xc_nsarchiver_archiveRootObject_toFile_ unguarded
  use strict arg c, args
  return self~send(self~xc_nsarchiver_archivedDataWithRootObject_(c, args), "writeToFile:atomically:", .array~of(args[2], .OcV~new("bool", 1)))
::method xi_nsarchiver_initForWritingWithMutableData_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSArchiver initForWritingWithMutableData:]: nil data argument")
  self~archiving(.false); o~data = .directory~new; o~data["fields"] = .directory~new; o~data["seen"] = .identityTable~new; self~put2(o, "into", args[1]~v)
  d = self~archiveOf(.array~of("TYPED", o~data["fields"]))~v; args[1]~v~data = .mutableBuffer~new(d~data~string); return .OcV~new("@NSArchiver", o)
::method xi_nsarchiver_archiverData unguarded
  use strict arg o, args
  if \o~data~hasIndex("into") then return .OcV~new("@NSMutableData", .nil); return .OcV~new("@NSMutableData", self~lent(o~data["into"])~v)
::method inconsistent private unguarded
  use strict arg what
  self~throwNew("NSArchiverArchiveInconsistency", what)
::method xc_nsunarchiver_unarchiveObjectWithData_ unguarded
  use strict arg c, args
  if args[1]~v == .nil then return self~nilObject
  f = self~oldFields(args[1]~v); if f == .nil then self~inconsistent("*** file inconsistency: this is no archive of NSArchiver")
  self~reading(.false, .false); self~agedNow(.true); v = self~fromPack(f["#1"]); self~agedNow(.false); return v
::method xc_nsunarchiver_unarchiveObjectWithFile_ unguarded
  use strict arg c, args
  s = self~readFile(args[1]~v, self~noError); if s == .nil then return self~nilObject; return self~xc_nsunarchiver_unarchiveObjectWithData_(c, .array~of(self~dataOf(s)))
::method xi_nsunarchiver_initForReadingWithData_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSUnarchiver", .nil)
  f = self~oldFields(args[1]~v); if f == .nil then self~inconsistent("*** file inconsistency: this is no archive of NSArchiver")
  self~reading(.false, .false); made = .identityTable~new; made[.OcMirror] = .array~new
  o~data = .directory~new; o~data["fields"] = f; o~data["made"] = made; o~data["opened"] = .true; o~data["secure"] = .false; return .OcV~new("@NSUnarchiver", o)
::method xi_nsunarchiver_isAtEnd unguarded
  use strict arg o, args
  return self~bool(\o~data["fields"]~hasIndex("#" || self~placeIn(o) + 1))

/* ---- coding without keys, for all four ---- */
::method placeIn private unguarded
  use strict arg o
  if \o~data~isA(.directory) then self~refuse("NOT_HERE", "a coder of one's own that leaves the coding to NSCoder")
  if o~data~hasIndex("n") then return o~data["n"]; return 0
::method putNext private unguarded
  use strict arg o, p
  n = self~placeIn(o) + 1; o~data["n"] = n; o~data["fields"]["#" || n] = p; return self~void
::method takeNext private unguarded
  use strict arg o, what
  n = self~placeIn(o) + 1; if \o~data["fields"]~hasIndex("#" || n) then self~inconsistent("*** end of archive reached:" what "expected")
  o~data["n"] = n; return o~data["fields"]["#" || n]
::method xi_nscoder_encodeObject_ unguarded
  use strict arg o, args
  self~placeIn(o); was = self~agedFor(o); p = self~packed(args[1]~v, o~data["seen"]); self~agedAgain(was); return self~putNext(o, .array~of("AN", p))
::method xi_nscoder_encodeRootObject_ unguarded
  use strict arg o, args
  return self~xi_nscoder_encodeObject_(o, args)
::method xi_nscoder_encodeBycopyObject_ unguarded
  use strict arg o, args
  return self~xi_nscoder_encodeObject_(o, args)
::method xi_nscoder_encodeByrefObject_ unguarded
  use strict arg o, args
  return self~xi_nscoder_encodeObject_(o, args)
::method xi_nscoder_encodePropertyList_ unguarded
  use strict arg o, args
  return self~xi_nscoder_encodeObject_(o, args)
::method xi_nscoder_encodeDataObject_ unguarded
  use strict arg o, args
  return self~xi_nscoder_encodeObject_(o, args)
::method xi_nscoder_encodeConditionalObject_ unguarded    /* it is there only if somebody else puts it there */
  use strict arg o, args
  x = args[1]~v; if x == .nil then return self~xi_nscoder_encodeObject_(o, args)
  self~placeIn(o); return self~putNext(o, .array~of("PERHAPS", x, o~data["seen"]))
::method objectNext private unguarded
  use strict arg o
  p = self~takeNext(o, "an object"); select case p[1]
    when "AN" then q = p[2]
    when "PERHAPS" then do; q = .nil; if p[3]~hasIndex(p[2]) then q = p[3][p[2]]; end
    otherwise self~inconsistent("*** file inconsistency: read '" || p[2] || "', expecting '@'")
  end
  was = self~agedFor(o); x = self~unpacked(q, o~data["made"]); self~agedAgain(was); return x
::method xi_nscoder_decodeObject unguarded
  use strict arg o, args
  return .OcV~new("@", self~objectNext(o))
::method xi_nscoder_decodePropertyList unguarded
  use strict arg o, args
  return self~xi_nscoder_decodeObject(o, args)
::method xi_nscoder_decodeDataObject unguarded
  use strict arg o, args
  return .OcV~new("@NSData", self~objectNext(o))
::method piecesOf private unguarded                       /* a line of types, one by one */
  use strict arg s
  l = .array~new; i = 1
  do while i <= s~length
    j = i; do while "rnNoORV^"~pos(s~subchar(j)) > 0 & j < s~length; j = j + 1; end; deep = 0
    do forever; k = s~subchar(j); if "{[("~pos(k) > 0 then deep = deep + 1; if "}])"~pos(k) > 0 then deep = deep - 1; if deep = 0 | j >= s~length then leave; j = j + 1; end
    l~append(s~substr(i, j - i + 1)); i = j + 1
  end
  return l
::method cellsAt private unguarded                        /* the n places from here on, those of arrays one by one */
  use strict arg p, n
  p = self~typedAgain(p); l = .array~new; if p~v == .nil then self~refuse("NULL_POINTER", "the coder is given NULL")
  do i = 0 to n - 1; q = p; if i > 0 then q = self~shift(p, .OcV~new("long", i)); self~flatCells(self~pointed(q), l); if l~items >= n then leave; end
  return l
::method flatCells private unguarded
  use strict arg c, l
  if c~v~isA(.array) then if c~t~left(1) == "[" then do; do x over c~v; self~flatCells(x, l); end; return; end; l~append(c)
::method takes private unguarded                          /* [12i] is 12 of i */
  use strict arg k
  if k~left(1) \== "[" then return .array~of(1, k); d = k~verify("0123456789", "N", 2); return .array~of(k~substr(2, d - 2), k~substr(d, k~length - d))
::method putCells private unguarded
  use strict arg o, k, l
  do c over l
    if self~objectType(c~t) then do; x = .nil; if c~set then x = c~v; self~xi_nscoder_encodeObject_(o, .array~of(.OcV~new("@", x))); iterate; end
    x = self~load(c); if x~t == "cstr" | x~t == "^char" then do; s = .nil; if x~v \== .nil then s = self~txt(x); self~putNext(o, .array~of("S", "*", s)); iterate; end
    if x~t~left(1) == "{" then x = .OcV~new(x~t, self~copyStruct(x~v)); if x~t~left(1) == "^" then self~throwNew("NSInvalidArgumentException", "*** the type" k "cannot be archived")
    self~putNext(o, .array~of("V", self~encodedAs(x~t), x))
  end
  return self~void
::method takeCells private unguarded                      /* an object read so belongs to whoever reads it */
  use strict arg o, k, l
  do c over l
    if self~objectType(c~t) then do; x = self~objectNext(o); if \c~owned then self~keep(x); self~store(c, .OcV~new("@", x)); iterate; end
    p = self~takeNext(o, k); if p[1] == "S" then do; if p[3] == .nil then x = .OcV~new("cstr", .nil); else x = self~e_strdup(.array~of(.OcV~new("cstr", p[3]))); self~store(c, x); iterate; end
    if p[1] \== "V" then self~inconsistent("*** file inconsistency: read '@', expecting '" || k || "'")
    if self~encodedAs(c~t) \== p[2] then self~inconsistent("*** file inconsistency: read '" || p[2] || "', expecting '" || k || "'")
    self~store(c, p[3])
  end
  return self~void
::method xi_nscoder_encodeValueOfObjCType_at_ unguarded
  use strict arg o, args
  k = self~takes(self~txt(args[1])); return self~putCells(o, k[2], self~cellsAt(args[2], k[1]))
::method xi_nscoder_decodeValueOfObjCType_at_ unguarded
  use strict arg o, args
  k = self~takes(self~txt(args[1])); return self~takeCells(o, k[2], self~cellsAt(args[2], k[1]))
::method xi_nscoder_decodeValueOfObjCType_at_size_ unguarded
  use strict arg o, args
  return self~xi_nscoder_decodeValueOfObjCType_at_(o, args)
::method xi_nscoder_encodeArrayOfObjCType_count_at_ unguarded
  use strict arg o, args
  n = self~convert(args[2], "ulong"); if n = 0 then return self~void; return self~putCells(o, self~txt(args[1]), self~cellsAt(args[3], n))
::method xi_nscoder_decodeArrayOfObjCType_count_at_ unguarded
  use strict arg o, args
  n = self~convert(args[2], "ulong"); if n = 0 then return self~void; return self~takeCells(o, self~txt(args[1]), self~cellsAt(args[3], n))
::method manyValues private unguarded
  use strict arg o, args, into
  l = self~piecesOf(self~txt(args[1])); if l~items \= args~items - 1 then self~refuse("ARGUMENTS", "the types name" l~items "value(s) and" args~items - 1 "are given")
  do i = 1 to l~items; k = self~takes(l[i]); c = self~cellsAt(args[i + 1], k[1]); if into then self~putCells(o, k[2], c); else self~takeCells(o, k[2], c); end; return self~void
::method xi_nscoder_encodeValuesOfObjCTypes_ unguarded
  use strict arg o, args
  return self~manyValues(o, args, .true)
::method xi_nscoder_decodeValuesOfObjCTypes_ unguarded
  use strict arg o, args
  return self~manyValues(o, args, .false)
::method xi_nscoder_encodeBytes_length_ unguarded
  use strict arg o, args
  n = self~convert(args[2], "ulong"); d = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", .array~of(args[1], .OcV~new("ulong", n))); return self~xi_nscoder_encodeObject_(o, .array~of(d))
::method xi_nscoder_decodeBytesWithReturnedLength_ unguarded
  use strict arg o, args
  x = self~objectNext(o); self~store(self~pointed(args[1]), .OcV~new("ulong", x~data~length)); return self~send(.OcV~new("@NSData", x), "bytes", .array~new)
::method xi_nscoder_versionForClassName_ unguarded
  use strict arg o, args
  c = self~classNamed(self~text(args[1]~v)); if c == .nil then return .OcV~new("long", 9223372036854775807)
  return self~send(.OcV~new("#", c), "version", .array~new)
::method xi_nscoder_allowsKeyedCoding unguarded
  use strict arg o, args
  return self~bool(.false)

/* ---- NSInvocationOperation ---- */
::method xi_nsinvocationoperation_initWithTarget_selector_object_ unguarded
  use strict arg o, args
  s = self~send(args[1], "methodSignatureForSelector:", .array~of(args[2])); if args[1]~v == .nil then return .OcV~new("@NSInvocationOperation", .nil)
  if s~v == .nil then return .OcV~new("@NSInvocationOperation", .nil)
  i = self~send(.OcV~new("#", self~classNamed("NSInvocation")), "invocationWithMethodSignature:", .array~of(s)); n = self~sigTypes(s~v)~items - 3
  self~xi_nsinvocation_setTarget_(i~v, .array~of(args[1])); self~xi_nsinvocation_setSelector_(i~v, .array~of(args[2]))
  if n > 1 then self~throwNew("NSInvalidArgumentException", "*** -[NSInvocationOperation initWithTarget:selector:object:]: the method takes" n "arguments"); if n = 1 then i~v~data["args"][1] = .OcV~new("@", args[3]~v)
  return self~xi_nsinvocationoperation_initWithInvocation_(o, .array~of(i))
::method xi_nsinvocationoperation_initWithInvocation_ unguarded
  use strict arg o, args
  self~xi_nsoperation_init(o, .array~new); self~xi_nsinvocation_retainArguments(args[1]~v, .array~new); self~put2(o, "invocation", args[1]~v); return .OcV~new("@NSInvocationOperation", o)
::method xi_nsinvocationoperation_invocation unguarded
  use strict arg o, args
  if \o~data~isA(.directory) then return .OcV~new("@NSInvocation", .nil); return .OcV~new("@NSInvocation", self~lent(o~data["invocation"])~v)
::method xi_nsinvocationoperation_main unguarded
  use strict arg o, args
  if \o~data~isA(.directory) then return self~void; if \o~data~hasIndex("invocation") then return self~void
  l = self~trySend(.OcV~new("@NSInvocation", o~data["invocation"]), "invoke", .array~new); if l[2] \== .nil then do; self~put2(o, "raised", l[2]); self~drop(l[2]); end; return self~void
::method xi_nsinvocationoperation_result unguarded        /* what the method threw is thrown again here */
  use strict arg o, args
  if o~data~hasIndex("raised") then self~throw(o~data["raised"])
  if o~data~hasIndex("cancelled") then self~throwNew("NSInvocationOperationCancelledException", "*** -[NSInvocationOperation result]: operation was cancelled")
  if o~data["done"] = 0 then return self~nilObject
  x = o~data["invocation"]~data["ret"]; if x == .nil then return self~nilObject
  if x~t == "void" then self~throwNew("NSInvocationOperationVoidResultException", "*** -[NSInvocationOperation result]: void result")
  if self~number(x~t) then return self~numberOf(x~t, x~v); if x~t~left(1) == "{" then return self~boxStruct(x); return .OcV~new("@", x~v)

/* ---- blocks, as the time before ARC copied them ---- */
::method u_Block_copy private unguarded
  use strict arg a
  if a[1]~v == .nil then return a[1]; if \a[1]~v~isA(.OcObject) then self~refuse("TYPE", "Block_copy of something that is no block"); if self~arc then self~refuse("NOT_HERE", "Block_copy under ARC: a cast with __bridge would be wanted, and [block copy] does it")
  return .OcV~new(a[1]~t, self~send(.OcV~new("@", a[1]~v), "copy", .array~new)~v)
::method u_Block_release private unguarded
  use strict arg a
  if a[1]~v \== .nil then self~drop(a[1]~v); return self~void

/* ---- what the headers call deprecated, and older programs still say ---- */
::method orHandler private unguarded                      /* it failed: the handler is asked whether to go on, and there is nothing to go on with */
  use strict arg o, ok, h, path, word
  if self~truth(ok) | h~v == .nil then return ok
  if self~finds2(h~v~cls, "fileManager:shouldProceedAfterError:") then self~send(h, "fileManager:shouldProceedAfterError:", .array~of(.OcV~new("@NSFileManager", o), self~send(.OcV~new("#", self~classNamed("NSDictionary")), "dictionaryWithObjects:forKeys:", .array~of(self~arr(.array~of(path~v, self~ns(word)~v)), self~arr(.array~of(self~ns("Path")~v, self~ns("Error")~v))))))
  return ok
::method xi_nsfilemanager_removeFileAtPath_handler_ unguarded
  use strict arg o, args
  return self~orHandler(o, self~send(.OcV~new("@", o), "removeItemAtPath:error:", .array~of(args[1], self~noError)), args[2], args[1], "cannot be removed")
::method xi_nsfilemanager_copyPath_toPath_handler_ unguarded
  use strict arg o, args
  return self~orHandler(o, self~send(.OcV~new("@", o), "copyItemAtPath:toPath:error:", .array~of(args[1], args[2], self~noError)), args[3], args[1], "cannot be copied")
::method xi_nsfilemanager_movePath_toPath_handler_ unguarded
  use strict arg o, args
  return self~orHandler(o, self~send(.OcV~new("@", o), "moveItemAtPath:toPath:error:", .array~of(args[1], args[2], self~noError)), args[3], args[1], "cannot be moved")
::method xi_nsfilemanager_linkPath_toPath_handler_ unguarded
  use strict arg o, args
  return self~orHandler(o, self~send(.OcV~new("@", o), "linkItemAtPath:toPath:error:", .array~of(args[1], args[2], self~noError)), args[3], args[1], "cannot be linked")
::method xi_nsfilemanager_createDirectoryAtPath_attributes_ unguarded          /* the folder it stands in must be there, and it must not */
  use strict arg o, args
  return self~send(.OcV~new("@", o), "createDirectoryAtPath:withIntermediateDirectories:attributes:error:", .array~of(args[1], .OcV~new("bool", 0), args[2], self~noError))
::method xi_nsfilemanager_directoryContentsAtPath_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "contentsOfDirectoryAtPath:error:", .array~of(args[1], self~noError))
::method xi_nsfilemanager_fileAttributesAtPath_traverseLink_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "attributesOfItemAtPath:error:", .array~of(args[1], self~noError))
::method xi_nsfilemanager_changeFileAttributes_atPath_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "setAttributes:ofItemAtPath:error:", .array~of(args[1], args[2], self~noError))
::method xi_nsfilemanager_pathContentOfSymbolicLinkAtPath_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "destinationOfSymbolicLinkAtPath:error:", .array~of(args[1], self~noError))
::method xi_nsfilemanager_createSymbolicLinkAtPath_pathContent_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "createSymbolicLinkAtPath:withDestinationPath:error:", .array~of(args[1], args[2], self~noError))
::method xi_nsstring_lossyCString unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "cString", .array~new)
::method xi_nsstring_getCString_ unguarded
  use strict arg o, args
  self~putText(args[1], self~txt(self~send(.OcV~new("@", o), "cString", .array~new))); return self~void
::method xi_nsstring_getCString_maxLength_ unguarded      /* one place more than it says, for the zero */
  use strict arg o, args
  self~putText(args[1], self~txt(self~send(.OcV~new("@", o), "cString", .array~new))~left(min(self~convert(args[2], "ulong"), self~txt(self~send(.OcV~new("@", o), "cString", .array~new))~length))); return self~void
::method xi_nsstring_initWithCString_length_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithBytes:length:encoding:", .array~of(args[1], args[2], .OcV~new("ulong", 4)))
::method xi_nsstring_initWithCStringNoCopy_length_freeWhenDone_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithBytesNoCopy:length:encoding:freeWhenDone:", .array~of(args[1], args[2], .OcV~new("ulong", 4), args[3]))
::method xc_nsstring_stringWithCString_length_ unguarded
  use strict arg c, args
  r = self~send(self~send(.OcV~new("#", c), "alloc", .array~new), "initWithCString:length:", args); if \self~arc then self~later(r~v); return r
::method xi_nsstring_initWithContentsOfFile_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithContentsOfFile:encoding:error:", .array~of(args[1], .OcV~new("ulong", 4), self~noError))
::method xi_nsstring_initWithContentsOfURL_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithContentsOfURL:encoding:error:", .array~of(args[1], .OcV~new("ulong", 4), self~noError))
::method xc_nsstring_stringWithContentsOfURL_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "stringWithContentsOfURL:encoding:error:", .array~of(args[1], .OcV~new("ulong", 4), self~noError))
::method xi_nsstring_writeToURL_atomically_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "writeToURL:atomically:encoding:error:", .array~of(args[1], args[2], .OcV~new("ulong", 4), self~noError))
::method xi_nsarray_sortedArrayHint unguarded
  use strict arg o, args
  return self~send(.OcV~new("#", self~classNamed("NSData")), "data", .array~new)
::method xi_nsarray_sortedArrayUsingFunction_context_hint_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "sortedArrayUsingFunction:context:", .array~of(args[1], args[2]))
::method xi_nsmutablearray_removeObjectsFromIndices_numIndices_ unguarded
  use strict arg o, args
  s = self~send(.OcV~new("#", self~classNamed("NSMutableIndexSet")), "indexSet", .array~new); do c over self~cellsAt(args[1], self~convert(args[2], "ulong")); self~send(s, "addIndex:", .array~of(self~load(c))); end
  return self~send(.OcV~new("@", o), "removeObjectsAtIndexes:", .array~of(s))
::method xi_nsdictionary_initWithObjects_forKeys_count_ unguarded
  use strict arg o, args
  a = self~classNamed("NSArray"); x = self~xc_nsarray_arrayWithObjects_count_(a, .array~of(args[1], args[3])); y = self~xc_nsarray_arrayWithObjects_count_(a, .array~of(args[2], args[3])); return self~send(.OcV~new("@", o), "initWithObjects:forKeys:", .array~of(x, y))
::method xi_nsdata_initWithContentsOfMappedFile_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithContentsOfFile:", args)
::method xc_nsdata_dataWithContentsOfMappedFile_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "dataWithContentsOfFile:", args)
::method xi_nsnumberformatter_setHasThousandSeparators_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "setUsesGroupingSeparator:", args)
::method xi_nsnumberformatter_setThousandSeparator_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "setGroupingSeparator:", args)
::method xi_nsautoreleasepool_addObject_ unguarded         /* the object goes with this pool: whoever adds it gives one count away */
  use strict arg o, args
  if args[1]~v~isA(.OcObject) then if args[1]~v~rc > 0 then o~data~append(args[1]~v); return self~void

/* ---- NSCalendarDate: a date that knows its zone and how it is written. Both stand in o~extra: a zone as OcZones knows it, and a text ---- */
::constant calUsual "%Y-%m-%d %H:%M:%S %z"
::method calKnows private unguarded
  use strict arg o
  if o~extra == .nil then do; d = .directory~new; d["zone"] = self~usualZone; d["format"] = self~calUsual; o~extra = d; end; return o~extra
::method calDate private unguarded
  use strict arg secs, z = .nil, f = .nil, o = .nil
  if o == .nil then do; o = self~create("NSCalendarDate"); self~fresh(o); end
  o~data = self~stamp(secs); d = self~calKnows(o); if z \== .nil then d["zone"] = z; if f \== .nil then d["format"] = f
  self~markTouched(o); return .OcV~new("@NSCalendarDate", o)
::method calParts private unguarded                       /* y m d h min s weekday(1 Sunday) milli, in its own zone */
  use strict arg o
  z = self~calKnows(o)["zone"]; v = o~data~v; return self~clockOf(v, self~offAt(z, v~floor))
::method calSecs private unguarded                        /* the other way: what is too much is carried over */
  use strict arg y, m, d, h, mi, s, z
  numeric digits 40; m = m - 1; y = y + (m / 12)~floor; m = m - 12 * (m / 12)~floor + 1
  t = (self~dayNo(y, m, 1) + d - 1) * 86400 + h * 3600 + mi * 60 + s; return t - self~offAt(z, (t - self~offAt(z, t~floor))~floor)
::method calLast private unguarded
  use strict arg y, m
  n = m // 12 + 1; return self~dayNo(y + (m = 12), n, 1) - self~dayNo(y, m, 1)
::method calSaid private unguarded
  use strict arg o, f, z = .nil
  if z == .nil then z = self~calKnows(o)["zone"]; v = o~data~v; c = .OcCell~new("{tm}", "a date"); self~zero(c); self~tmFill(c, v~floor, z); r = ""; i = 1
  do while i <= f~length                                   /* these letters mean something else to strftime */
    k = f~substr(i, 2); if k~left(1) \== "%" then do; r = r || f~subchar(i); i = i + 1; iterate; end; i = i + 2
    select case k
      when "%F" then r = r || self~clockOf(v, 0)[8]~right(3, 0)
      when "%Z" then do; w = z; if z~datatype("W") then w = self~gmtShort(z, .false); r = r || w~changeStr("%", "%%"); end
      when "%e" then r = r || self~clockOf(v, self~offAt(z, v~floor))[3]
      otherwise r = r || k
    end
  end
  return self~tmSaid(c~v, r)
::method calRead private unguarded                        /* a text by its format: seconds and zone, or .nil */
  use strict arg s, f
  s = s~strip; f = f~strip; y = 2001; m = 1; d = 1; h = 0; mi = 0; se = 0; pm = ""; z = self~usualZone; yday = ""; i = 1; p = 1; ms = 0
  do while i <= f~length
    k = f~subchar(i); i = i + 1
    if k == " " then do; do while s~substr(p, 1) == " " & p <= s~length; p = p + 1; end; iterate; end
    if k \== "%" then do; if s~substr(p, 1) \== k then return .nil; p = p + 1; iterate; end
    k = f~substr(i, 1); i = i + 1; do while s~substr(p, 1) == " " & p <= s~length; p = p + 1; end
    if "aAbB"~pos(k) > 0 then do
      l = self~monthWords; if k~upper == "A" then l = self~dayWords; hit = 0
      do j = 1 to l~words until hit > 0; w = l~word(j); do n over .array~of(w~length, 3); if s~substr(p, n)~caselessEquals(w~left(n)) then do; hit = j; p = p + n; leave; end; end; end
      if hit = 0 then return .nil; if k~upper == "B" then m = hit; iterate
    end
    if k == "p" then do; pm = s~substr(p, 2)~upper; if wordpos(pm, "AM PM") = 0 then return .nil; p = p + 2; iterate; end
    if k == "z" then do; w = s~substr(p, 5); if "+-"~pos(w~left(1)) = 0 | \w~substr(2)~datatype("W") | w~pos(" ") > 0 then return .nil; z = (w~substr(2, 2) * 3600 + w~substr(4, 2) * 60) * word("1 -1", 1 + (w~left(1) == "-")); p = p + 5; iterate; end
    if k == "Z" then do; n = s~verify(" ", "M", p); if n = 0 then n = s~length + 1; w = s~substr(p, n - p); z = self~zoneNamed(w); if z == .nil then do; o = self~xc_nstimezone_timeZoneWithAbbreviation_(.nil, .array~of(self~ns(w)))~v; if o == .nil then return .nil; z = self~specOf(o); end; p = n; iterate; end
    if k == "%" then do; if s~substr(p, 1) \== "%" then return .nil; p = p + 1; iterate; end
    most = 2; if k == "Y" then most = 4; if k == "j" | k == "F" then most = 3; if "YymdeHIMSjF"~pos(k) = 0 then self~refuse("NOT_HERE", "%" || k "in the format of a date that is read")
    n = 0; do while n < most & p + n <= s~length; if \s~subchar(p + n)~datatype("W") then leave; n = n + 1; end; if n = 0 then return .nil; v = s~substr(p, n) + 0; p = p + n
    select case k
      when "Y" then y = v; when "y" then y = v + 1900 + 100 * (v < 70); when "m" then m = v; when "d", "e" then d = v; when "H", "I" then h = v; when "M" then mi = v; when "S" then se = v; when "j" then yday = v; otherwise ms = v
    end
  end
  if m < 1 | m > 12 | d < 1 | d > 31 | h > 23 | mi > 59 | se > 60 then return .nil
  if pm \== "" then do; h = h // 12; if pm == "PM" then h = h + 12; end; if yday \== "" then do; m = 1; d = yday; end
  return .array~of(self~calSecs(y, m, d, h, mi, se, z) + ms / 1000, z)
::method calZone private unguarded
  use strict arg x
  if x~v == .nil then return self~usualZone; return self~specOf(x~v)
::method calMade private unguarded
  use strict arg o, args
  s = self~text(args[1]~v); f = self~calUsual; if args~items > 1 then if args[2]~v \== .nil then f = self~text(args[2]~v); if args[1]~v == .nil then return .OcV~new("@NSCalendarDate", .nil)
  l = self~calRead(s, f); if l == .nil then return .OcV~new("@NSCalendarDate", .nil); return self~calDate(l[1], l[2], f, o)
::method xc_nscalendardate_calendarDate unguarded
  use strict arg c, args
  return self~calDate(self~dateNow)
::method xc_nscalendardate_dateWithString_ unguarded
  use strict arg c, args
  return self~calMade(.nil, args)
::method xc_nscalendardate_dateWithString_calendarFormat_ unguarded
  use strict arg c, args
  return self~calMade(.nil, args)
::method xc_nscalendardate_dateWithString_calendarFormat_locale_ unguarded
  use strict arg c, args
  return self~calMade(.nil, args)
::method calNumbers private unguarded
  use strict arg o, args
  n = .array~new; do i = 1 to 6; n~append(self~convert(args[i], "long")); end; z = self~calZone(args[7]); return self~calDate(self~calSecs(n[1], n[2], n[3], n[4], n[5], n[6], z), z, , o)
::method xc_nscalendardate_dateWithYear_month_day_hour_minute_second_timeZone_ unguarded
  use strict arg c, args
  return self~calNumbers(.nil, args)
::method xi_nscalendardate_init unguarded
  use strict arg o, args
  return self~calDate(self~dateNow, , , o)
::method xi_nscalendardate_initWithString_ unguarded
  use strict arg o, args
  return self~calMade(o, args)
::method xi_nscalendardate_initWithString_calendarFormat_ unguarded
  use strict arg o, args
  return self~calMade(o, args)
::method xi_nscalendardate_initWithString_calendarFormat_locale_ unguarded
  use strict arg o, args
  return self~calMade(o, args)
::method xi_nscalendardate_initWithYear_month_day_hour_minute_second_timeZone_ unguarded
  use strict arg o, args
  return self~calNumbers(o, args)
::method xi_nscalendardate_dayOfCommonEra unguarded
  use strict arg o, args
  a = self~calParts(o); return .OcV~new("long", self~dayNo(a[1], a[2], a[3]) + 719163)
::method xi_nscalendardate_dayOfMonth unguarded
  use strict arg o, args
  a = self~calParts(o); return .OcV~new("long", a[3])
::method xi_nscalendardate_dayOfWeek unguarded
  use strict arg o, args
  a = self~calParts(o); return .OcV~new("long", a[7] - 1)
::method xi_nscalendardate_dayOfYear unguarded
  use strict arg o, args
  a = self~calParts(o); return .OcV~new("long", self~dayNo(a[1], a[2], a[3]) - self~dayNo(a[1], 1, 1) + 1)
::method xi_nscalendardate_hourOfDay unguarded
  use strict arg o, args
  a = self~calParts(o); return .OcV~new("long", a[4])
::method xi_nscalendardate_minuteOfHour unguarded
  use strict arg o, args
  a = self~calParts(o); return .OcV~new("long", a[5])
::method xi_nscalendardate_monthOfYear unguarded
  use strict arg o, args
  a = self~calParts(o); return .OcV~new("long", a[2])
::method xi_nscalendardate_secondOfMinute unguarded
  use strict arg o, args
  a = self~calParts(o); return .OcV~new("long", a[6])
::method xi_nscalendardate_yearOfCommonEra unguarded
  use strict arg o, args
  a = self~calParts(o); return .OcV~new("long", a[1])
::method xi_nscalendardate_description unguarded
  use strict arg o, args
  return self~ns(self~calSaid(o, self~calKnows(o)["format"]))
::method xi_nscalendardate_descriptionWithLocale_ unguarded
  use strict arg o, args
  return self~xi_nscalendardate_description(o, args)
::method xi_nscalendardate_descriptionWithCalendarFormat_ unguarded
  use strict arg o, args
  return self~ns(self~calSaid(o, self~text(args[1]~v)))
::method xi_nscalendardate_descriptionWithCalendarFormat_locale_ unguarded
  use strict arg o, args
  return self~ns(self~calSaid(o, self~text(args[1]~v)))
::method xi_nsdate_descriptionWithCalendarFormat_timeZone_locale_ unguarded
  use strict arg o, args
  f = self~calUsual; if args[1]~v \== .nil then f = self~text(args[1]~v); return self~ns(self~calSaid(o, f, self~calZone(args[2])))
::method xi_nsdate_dateWithCalendarFormat_timeZone_ unguarded
  use strict arg o, args
  f = self~calUsual; if args[1]~v \== .nil then f = self~text(args[1]~v); return self~calDate(o~data~v, self~calZone(args[2]), f)
::method xi_nscalendardate_calendarFormat unguarded
  use strict arg o, args
  return self~ns(self~calKnows(o)["format"])
::method xi_nscalendardate_setCalendarFormat_ unguarded
  use strict arg o, args
  f = self~calUsual; if args[1]~v \== .nil then f = self~text(args[1]~v); self~calKnows(o)["format"] = f; self~markTouched(o); return self~void
::method xi_nscalendardate_timeZone unguarded
  use strict arg o, args
  return self~zoneFor(self~calKnows(o)["zone"])
::method xi_nscalendardate_setTimeZone_ unguarded
  use strict arg o, args
  self~calKnows(o)["zone"] = self~calZone(args[1]); self~markTouched(o); return self~void
::method packed unguarded
  use strict arg o, seen
  if o~isA(.OcObject) then if o~cls~name == "NSCalendarDate" then if \seen~hasIndex(o) then do; k = self~calKnows(o); p = .array~of("CALENDAR", "NSCalendarDate", o~data~v, k["zone"], k["format"]); seen[o] = p; return p; end
  return self~packed:super(o, seen)
::method unpacked unguarded
  use strict arg p, made
  if p \== .nil then if \made~hasIndex(p) then if p[1] == "CALENDAR" then do; o = self~calDate(p[3], p[4], p[5])~v; made[p] = o; made[.OcMirror]~append(p); self~keep(o); return o; end
  return self~unpacked:super(p, made)
::method calLater private unguarded                       /* years and months first, then days, then the clock */
  use strict arg o, n
  numeric digits 40; a = self~calParts(o); z = self~calKnows(o)["zone"]; m = a[1] * 12 + a[2] - 1 + n[1] * 12 + n[2]; y = (m / 12)~floor; m = m - y * 12 + 1; d = a[3]; if d > self~calLast(y, m) then self~note("MONTH_END", "day" d "of a month that has" self~calLast(y, m) || ": here it runs over into the next month, as with GNUstep; what a Mac does was not checked")
  v = o~data~v; part = v - v~floor; t = self~calSecs(y, m, d + n[3], a[4], a[5], a[6], z); return t + n[4] * 3600 + n[5] * 60 + n[6] + part
::method xi_nscalendardate_dateByAddingYears_months_days_hours_minutes_seconds_ unguarded
  use strict arg o, args
  n = .array~new; do x over args; n~append(self~convert(x, "long")); end; k = self~calKnows(o); return self~calDate(self~calLater(o, n), k["zone"], k["format"])
::method xi_nscalendardate_years_months_days_hours_minutes_seconds_sinceDate_ unguarded      /* what nobody asks for goes to the next smaller */
  use strict arg o, args
  numeric digits 40; x = args[7]~v; if x == .nil then self~refuse("NIL_ARGUMENT", "sinceDate: is given nil"); k = self~calKnows(o); from = x; to = o; sign = 1; if o~data~v < x~data~v then do; from = o; to = x; sign = -1; end
  b = self~calDate(from~data~v, k["zone"], k["format"])~v; goal = to~data~v~floor; n = .array~of(0, 0, 0, 0, 0, 0)
  do i = 1 to 6
    if args[i]~v == .nil then iterate; per = word("31556952 2629746 86400 3600 60 1", i); try = n~copy; so = (goal - self~calLater(b, n)~floor) % per + 1; try[i] = so
    do while so > 0; if self~calLater(b, try)~floor <= goal then leave; so = so - 1; try[i] = so; end; n[i] = max(0, so); self~store(self~pointed(args[i]), .OcV~new("long", sign * n[i]))
  end
  return self~void
