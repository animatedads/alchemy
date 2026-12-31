/* OcEveryNS.cls -- the classes and methods of Foundation that everyday
 *  programs use beyond those of OcFoundation.cls and OcMore.cls.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *  Files exist only inside the run: no program reaches a disk. The time zone
 *  is GMT unless the program says otherwise; the locale is plain English.
 */
::requires "OcEvery.cls"
::requires "OcRegex.cls"
::options digits 60

/* an NSCountedSet's table: how often each is in it */
::class OcBag subclass OcTable
::constant module_version "0.35"
::constant module_lastChanged "2026-12-29"
::attribute times unguarded
::method init unguarded
  expose times
  use strict arg engine
  times = .identityTable~new; self~init:super(engine)
::method delete unguarded
  expose times
  use strict arg i
  times~remove(self~keys[i]); self~delete:super(i)

::class OcEveryNS public subclass OcEvery
::constant module_version "0.35"
::constant module_lastChanged "2026-12-29"
/* what is added to classes that are there, and new classes */
::constant PI_NSObject "valueForKeyPath: setValue:forKeyPath: dictionaryWithValuesForKeys:"
::constant PC_NSObject "allocWithZone:"
::constant PI_NSString "writeToFile:atomically: initWithFormat:arguments: writeToFile:atomically:encoding:error: initWithContentsOfFile:encoding:error: lastPathComponent pathExtension stringByDeletingLastPathComponent stringByDeletingPathExtension stringByAppendingPathComponent: stringByAppendingPathExtension: pathComponents isAbsolutePath rangeOfString:options: rangeOfString:options:range: rangeOfCharacterFromSet: stringByReplacingCharactersInRange:withString: stringByReplacingOccurrencesOfString:withString:options:range: stringByPaddingToLength:withString:startingAtIndex: enumerateSubstringsInRange:options:usingBlock: enumerateLinesUsingBlock: lengthOfBytesUsingEncoding: maximumLengthOfBytesUsingEncoding: componentsSeparatedByCharactersInSet: cStringUsingEncoding: initWithCString:encoding: compare:options: localizedCompare: localizedCaseInsensitiveCompare: commonPrefixWithString:options: canBeConvertedToEncoding:"
::constant PC_NSString "stringWithCString:encoding: stringWithContentsOfFile:encoding:error: localizedStringWithFormat: pathWithComponents:"
::constant PI_NSMutableString "replaceCharactersInRange:withString: replaceOccurrencesOfString:withString:options:range:"
::constant PC_NSCharacterSet "letterCharacterSet decimalDigitCharacterSet alphanumericCharacterSet uppercaseLetterCharacterSet lowercaseLetterCharacterSet punctuationCharacterSet"
::constant PI_NSCharacterSet "characterIsMember: invertedSet"
::constant PI_NSNumber "unsignedLongValue longLongValue unsignedLongLongValue shortValue initWithInteger: initWithBool: initWithLong: initWithFloat:"
::constant PC_NSNumber "numberWithLongLong: numberWithUnsignedLong: numberWithUnsignedLongLong: numberWithShort:"
::constant PI_NSArray "enumerateObjectsWithOptions:usingBlock: indexOfObjectPassingTest: indexesOfObjectsPassingTest: objectsAtIndexes: sortedArrayWithOptions:usingComparator: indexOfObject:inRange: indexOfObjectIdenticalTo: makeObjectsPerformSelector:withObject: valueForKeyPath:"
::constant PI_NSMutableArray "removeObjectsAtIndexes: removeObjectsInRange: insertObjects:atIndexes: setArray: removeObjectIdenticalTo:"
::constant PI_NSDictionary "objectsForKeys:notFoundMarker: allKeysForObject: enumerateKeysAndObjectsWithOptions:usingBlock: initWithObjects:forKeys: keysOfEntriesPassingTest: valueForKeyPath:"
::constant PI_NSMutableDictionary "removeObjectsForKeys: setDictionary:"
::constant PI_NSSet "initWithSet: setByAddingObjectsFromArray: setByAddingObjectsFromSet: filteredSetUsingPredicate: objectsPassingTest: sortedArrayUsingDescriptors: valueForKeyPath:"
::constant PI_NSData "writeToFile:atomically: writeToFile:options:error: initWithContentsOfFile: getBytes:length: description"
::constant PC_NSData "dataWithContentsOfFile: dataWithContentsOfFile:options:error:"
::constant PC_NSPredicate "predicateWithFormat:"
::constant PI_NSPredicate "predicateFormat"
::constant PI_NSOperationQueue "addOperation: addOperations:waitUntilFinished: setName: name operationCount"
::constant PI_NSIndexSet "count firstIndex lastIndex containsIndex: enumerateIndexesUsingBlock: init initWithIndex: initWithIndexesInRange: isEqualToIndexSet: isEqual: hash copy mutableCopy indexGreaterThanIndex: indexLessThanIndex: containsIndexesInRange: description"
::constant PC_NSIndexSet "indexSet indexSetWithIndex: indexSetWithIndexesInRange:"
::constant PI_NSMutableIndexSet "addIndex: removeIndex: addIndexesInRange: removeIndexesInRange: removeAllIndexes addIndexes:"
::constant PI_NSCountedSet "countForObject: addObject: removeObject: initWithArray: initWithSet:"
::constant PI_NSOrderedSet "isEqual: isEqualToOrderedSet: hash count objectAtIndex: objectAtIndexedSubscript: indexOfObject: containsObject: firstObject lastObject array set init initWithArray: enumerateObjectsUsingBlock: description"
::constant PC_NSOrderedSet "orderedSet orderedSetWithArray: orderedSetWithObjects:"
::constant PI_NSMutableOrderedSet "addObject: removeObject: insertObject:atIndex: removeObjectAtIndex: removeAllObjects addObjectsFromArray:"
::constant PC_NSUserDefaults "standardUserDefaults"
::constant PI_NSUserDefaults "objectForKey: setObject:forKey: removeObjectForKey: stringForKey: arrayForKey: dictionaryForKey: integerForKey: doubleForKey: floatForKey: boolForKey: setInteger:forKey: setDouble:forKey: setFloat:forKey: setBool:forKey: synchronize registerDefaults:"
::constant PC_NSUUID "UUID"
::constant PI_NSUUID "UUIDString init initWithUUIDString: isEqual: hash description"
::constant PC_NSProcessInfo "processInfo"
::constant PI_NSProcessInfo "arguments processName environment globallyUniqueString systemUptime processIdentifier"
::constant PI_NSNumberFormatter "init setNumberStyle: numberStyle numberFromString: stringFromNumber: setMinimumFractionDigits: setMaximumFractionDigits: setUsesGroupingSeparator:"
::constant PC_NSDecimalNumber "decimalNumberWithString: zero one"
::constant PI_NSDecimalNumber "initWithString: decimalNumberByAdding: decimalNumberBySubtracting: decimalNumberByMultiplyingBy: decimalNumberByDividingBy: compare: stringValue description doubleValue floatValue intValue integerValue isEqual: isEqualToNumber: hash copy"
::constant PC_NSJSONSerialization "dataWithJSONObject:options:error: JSONObjectWithData:options:error: isValidJSONObject:"
::constant PC_NSFileHandle "fileHandleWithStandardInput fileHandleWithStandardOutput fileHandleWithStandardError"
::constant PI_NSFileHandle "readDataToEndOfFile availableData readDataOfLength: writeData: closeFile synchronizeFile"
::constant PC_NSFileManager "defaultManager"
::constant PI_NSFileManager "fileExistsAtPath: fileExistsAtPath:isDirectory: contentsAtPath: createFileAtPath:contents:attributes: removeItemAtPath:error: createDirectoryAtPath:withIntermediateDirectories:attributes:error: contentsOfDirectoryAtPath:error: copyItemAtPath:toPath:error: moveItemAtPath:toPath:error: isReadableFileAtPath: isWritableFileAtPath: currentDirectoryPath"
::constant PC_NSScanner "scannerWithString:"
::constant PI_NSScanner "initWithString: scanInt: scanInteger: scanLongLong: scanDouble: scanFloat: scanString:intoString: scanUpToString:intoString: scanCharactersFromSet:intoString: scanUpToCharactersFromSet:intoString: isAtEnd scanLocation setScanLocation: string setCharactersToBeSkipped: scanHexInt:"
::constant PC_NSRegularExpression "regularExpressionWithPattern:options:error:"
::constant PI_NSRegularExpression "initWithPattern:options:error: matchesInString:options:range: firstMatchInString:options:range: numberOfMatchesInString:options:range: rangeOfFirstMatchInString:options:range: stringByReplacingMatchesInString:options:range:withTemplate: enumerateMatchesInString:options:range:usingBlock: pattern numberOfCaptureGroups"
::constant PI_NSTextCheckingResult "range rangeAtIndex: numberOfRanges"
::constant PC_NSTimeZone "timeZoneForSecondsFromGMT: timeZoneWithName: timeZoneWithAbbreviation: localTimeZone systemTimeZone defaultTimeZone"
::constant PI_NSTimeZone "secondsFromGMT name abbreviation"
::constant PC_NSLocale "currentLocale localeWithLocaleIdentifier: systemLocale"
::constant PI_NSLocale "initWithLocaleIdentifier: localeIdentifier"
::constant PI_NSDateFormatter "init setDateFormat: dateFormat setTimeZone: setLocale: stringFromDate: dateFromString:"
::constant PC_NSCalendar "currentCalendar calendarWithIdentifier:"
::constant PI_NSCalendar "initWithCalendarIdentifier: components:fromDate: dateFromComponents: setTimeZone: component:fromDate: components:fromDate:toDate:options: dateByAddingComponents:toDate:options: dateByAddingUnit:value:toDate:options: startOfDayForDate: isDate:inSameDayAsDate: timeZone"
::constant PI_NSDateComponents "init year month day hour minute second weekday weekOfYear setWeekOfYear: setYear: setMonth: setDay: setHour: setMinute: setSecond:"
::constant PC_NSBlockOperation "blockOperationWithBlock:"
::constant PI_NSOperation "addDependency: start isFinished isCancelled cancel waitUntilFinished setCompletionBlock:"
::constant PI_NSBlockOperation "addExecutionBlock:"

::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass)
  k = "PI_"; if ofClass then k = "PC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  return l
::method nativeAnswer unguarded
  use strict arg sel
  w = "isEqualToOrderedSet:=bool lengthOfBytesUsingEncoding:=ulong isAbsolutePath=bool rangeOfString:options:={NSRange} unsignedLongValue=ulong longLongValue=long firstIndex=ulong lastIndex=ulong containsIndex:=bool countForObject:=ulong integerForKey:=long doubleForKey:=double floatForKey:=float boolForKey:=bool isAtEnd=bool scanLocation=ulong range={NSRange} rangeAtIndex:={NSRange} numberOfRanges=ulong secondsFromGMT=long year=long month=long day=long hour=long minute=long second=long weekday=long fileExistsAtPath:=bool scanInt:=bool scanDouble:=bool scanInteger:=bool isFinished=bool indexOfObjectPassingTest:=ulong numberOfMatchesInString:options:range:=ulong systemUptime=double cStringUsingEncoding:=cstr characterIsMember:=bool"
  p = (" "w" ")~pos(" "sel"="); if p > 0 then return w~substr(p + sel~length + 1)~word(1)
  return self~nativeAnswer:super(sel)

/* ---- helpers ---- */
::method boxFor private unguarded                /* a new object with a directory for data */
  use strict arg cls, o = .nil
  if o == .nil then do; o = self~create(cls); self~fresh(o); end
  o~data = .directory~new; return o
::method put2 private unguarded                  /* a directory's object, the old one let go */
  use strict arg o, k, x
  old = .nil; if o~data~hasIndex(k) then old = o~data[k]
  if x \== .nil then do; self~keep(x); o~data[k] = x; end; else o~data~remove(k)
  self~markTouched(o); if old~isA(.OcObject) then self~drop(old); self~markTouched(o)
::method putCopy private unguarded                 /* a copy is made with a count of its own, and the directory has one already */
  use strict arg o, k, x
  c = self~copyOf(x); self~put2(o, k, c); if \self~arc then self~drop(c)
::method keepCopy private unguarded                /* a copy, and one count for whoever keeps it */
  use strict arg x
  c = self~copyOf(x); if self~arc then self~keep(c); return c
::method ns private unguarded
  use strict arg s
  return .OcV~new("@NSString", self~strObj(s))
::method nilObject private unguarded
  return .OcV~new("@", .nil)
::method bool private unguarded
  use strict arg b
  return .OcV~new("bool", b)
::method single private unguarded                /* there is one of these */
  use strict arg cls, data = .nil
  s = self~singles
  if \s~hasIndex(cls) then do; o = self~create(cls); if data \== .nil then o~data = data; else o~data = .directory~new; self~keep(o); s[cls] = o; end
  return .OcV~new("@" || cls, s[cls])
::method arrayOf private unguarded               /* objects of ours, given away */
  use strict arg a, cls = "NSArray"
  return .OcV~new("@" || cls, self~fresh(self~newArrayObject(a, cls)))
::method textsOf private unguarded
  use strict arg a
  b = .array~new; do s over a; b~append(self~strObj(s)); end
  return self~arrayOf(b)
::method answerAt private unguarded              /* through a pointer the caller may have left NULL */
  use strict arg p, v
  if p~v \== .nil then self~store(self~pointed(p), v)
::method failed private unguarded
  use strict arg p, domain, code, words
  if p~v == .nil then return
  d = self~create("NSDictionary"); d~data = .OcTable~new(self); self~fresh(d); self~tablePut(d, self~strObj("NSLocalizedDescription"), self~strObj(words))
  self~store(self~pointed(p), self~xc_nserror_errorWithDomain_code_userInfo_(self~classNamed("NSError"), .array~of(self~ns(domain), .OcV~new("long", code), .OcV~new("@", d))))
::method rangeIn private unguarded               /* first and length, checked against a length */
  use strict arg r, n, who
  l = self~field(r~v, "location"); c = self~field(r~v, "length")
  if l + c > n then self~throwNew("NSRangeException", "***" who || ": Range {" || l || "," c || "} out of bounds; length" n)
  return .array~of(l, c)
::method blockStop private unguarded
  c = .OcCell~new("bool", "stop"); c~v = 0; c~set = .true; return c
::method stopArg private unguarded
  use strict arg c
  return .OcV~new("^bool", .OcPtr~new(.array~of(c), 1))

/* ---- key paths ---- */
::method follow private unguarded
  use strict arg x, path
  do while path \== "" & x~v \== .nil
    if path~left(1) == "@" then return self~collected(x, path)
    parse var path k "." path
    x = self~send(x, "valueForKey:", .array~of(self~ns(k)))
  end
  return x
::method collected private unguarded
  use strict arg x, path
  parse var path op "." rest
  l = .array~new
  if op == "@count" then return self~numberOf("ulong", self~walk(x~v)~items)
  do o over self~walk(x~v); v = .OcV~new("@", o); if rest \== "self" then v = self~follow(v, rest); if v~v \== .nil then if v~v~cls~name \== "NSNull" then l~append(v~v); end
  select case op
    when "@sum", "@avg" then do
      n = 0; whole = .true
      do o over l; n = n + self~plain(o); if self~boxed(o) then if \self~whole(o~data~t) then whole = .false; end
      if op == "@avg" then do; if l~items = 0 then return self~numberOf("int", 0); n = n / l~items; whole = .false; end
      if whole then return self~numberOf("long", n)
      return self~numberOf("double", .OcFloat~round(n))
    end
    when "@max", "@min" then do
      best = .nil
      do o over l
        if best == .nil then do; best = o; iterate; end
        c = self~send(.OcV~new("@", o), "compare:", .array~of(.OcV~new("@", best)))~v
        if (op == "@max" & c > 0) | (op == "@min" & c < 0) then best = o
      end
      return .OcV~new("@", best)
    end
    when "@unionOfObjects" then return self~arrayOf(l)
    when "@distinctUnionOfObjects" then do; t = .OcTable~new(self); do o over l; if t~at(o) = 0 then t~add(o, o); end; return self~arrayOf(t~keys); end
    when "@unionOfArrays", "@distinctUnionOfArrays", "@distinctUnionOfSets", "@unionOfSets" then do
      r = .array~new; t = .OcTable~new(self)
      do o over l; do y over self~walk(o); if op~pos("distinct") = 0 then r~append(y); else if t~at(y) = 0 then do; t~add(y, y); r~append(y); end; end; end
      return self~arrayOf(r)
    end
    otherwise self~refuse("NOT_HERE", "the collection operator" op)
  end
::method xi_nsobject_valueForKeyPath_ unguarded
  use strict arg o, args
  return self~follow(.OcV~new("@", o), self~text(args[1]~v))
::method xi_nsarray_valueForKeyPath_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v); if p~left(1) == "@" then return self~collected(.OcV~new("@", o), p)
  l = .array~new; do x over o~data~copy; v = self~follow(.OcV~new("@", x), p); if v~v == .nil then v = self~xc_nsnull_null(.nil, .nil); l~append(v~v); end
  return self~arrayOf(l)
::method xi_nsdictionary_valueForKeyPath_ unguarded
  use strict arg o, args
  return self~follow(.OcV~new("@", o), self~text(args[1]~v))
::method xi_nsset_valueForKeyPath_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v); if p~left(1) == "@" then return self~collected(.OcV~new("@", o), p)
  self~refuse("NOT_HERE", "a key path through an NSSet")
::method xi_nsobject_setValue_forKeyPath_ unguarded
  use strict arg o, args
  p = self~text(args[2]~v); x = .OcV~new("@", o); at = p~lastPos(".")
  if at > 0 then do; x = self~follow(x, p~left(at - 1)); p = p~substr(at + 1); end
  return self~send(x, "setValue:forKey:", .array~of(args[1], self~ns(p)))
::method xi_nsobject_dictionaryWithValuesForKeys_ unguarded
  use strict arg o, args
  d = self~create("NSDictionary"); d~data = .OcTable~new(self); self~fresh(d)
  do k over args[1]~v~data~copy; self~tablePut(d, k, self~valueOf(o, self~text(k))); end
  return .OcV~new("@NSDictionary", d)
::method xc_nsobject_allocWithZone_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "alloc", .array~new)

/* ---- files, inside the run only ---- */
::method readFile private unguarded              /* its text, or .nil and why */
  use strict arg path, err
  f = self~files; p = self~text(path)
  if p \== .nil then if f~hasIndex(p) then if f[p]~isA(.string) then return f[p]
  n = p; if n~pos("/") > 0 then n = n~substr(n~lastPos("/") + 1)
  if p \== .nil then if f~hasIndex(p) then do; self~failed(err, "NSCocoaErrorDomain", 256, "The file" "e2809c"x || n || "e2809d"x "couldn" || "e28099"x || "t be opened."); return .nil; end      /* a folder */
  self~note("FILES", "files exist only inside the run here: none from the disk can be read")
  self~failed(err, "NSCocoaErrorDomain", 260, "The file" "e2809c"x || n || "e2809d"x "couldn" || "e28099"x || "t be opened because there is no such file.")
  return .nil
::method fileGone private unguarded                        /* what is to be removed or moved is not there: 4, not the 260 of reading */
  use strict arg p, what, err
  self~note("FILES", "files exist only inside the run here: none from the disk can be read")
  self~failed(err, "NSCocoaErrorDomain", 4, "e2809c"x || p~substr(p~lastPos("/") + 1) || "e2809d"x "couldn" || "e28099"x || "t be" what "because it doesn" || "e28099"x || "t exist.")
::method folderOf private unguarded
  use strict arg p
  i = p~lastPos("/"); if i <= 1 then return "/"
  return p~left(i - 1)
::method isFolder private unguarded
  use strict arg p
  if wordpos(p, "/ /tmp /home/user .") > 0 | p == "" then return .true
  if p~right(1) == "/" then p = p~left(p~length - 1)
  if wordpos(p, "/ /tmp /home/user .") > 0 | p == "" then return .true
  if \self~files~hasIndex(p) then return .false
  return \self~files[p]~isA(.string)
::method writeFile private unguarded
  use strict arg path, s, err
  p = self~text(path); d = self~folderOf(p); if p~pos("/") = 0 then d = "."
  if self~isFolder(p) then do; self~failed(err, "NSCocoaErrorDomain", 512, "The file couldn" || "e28099"x || "t be saved."); return self~bool(.false); end
  if \self~isFolder(d) then do; self~failed(err, "NSCocoaErrorDomain", 4, "The file couldn" || "e28099"x || "t be saved: there is no such folder."); return self~bool(.false); end
  self~files[p] = s~string; return self~bool(.true)
::method xi_nsstring_writeToFile_atomically_encoding_error_ unguarded
  use strict arg o, args
  return self~writeFile(args[1]~v, o~data~string, args[4])
::method xi_nsstring_writeToFile_atomically_ unguarded
  use strict arg o, args
  return self~writeFile(args[1]~v, o~data~string, self~noError)
::method xc_nsstring_stringWithContentsOfFile_encoding_error_ unguarded
  use strict arg c, args
  s = self~readFile(args[1]~v, args[3]); if s == .nil then return .OcV~new("@NSString", .nil)
  return self~ns(s)
::method xi_nsstring_initWithContentsOfFile_encoding_error_ unguarded
  use strict arg o, args
  s = self~readFile(args[1]~v, args[3]); if s == .nil then return .OcV~new("@NSString", .nil)
  o~data = .mutableBuffer~new(s); return .OcV~new("@NSString", o)
::method noError private unguarded
  return .OcV~new("^@NSError", .nil)
::method xi_nsdata_writeToFile_atomically_ unguarded
  use strict arg o, args
  return self~writeFile(args[1]~v, o~data~string, self~noError)
::method xi_nsdata_writeToFile_options_error_ unguarded
  use strict arg o, args
  return self~writeFile(args[1]~v, o~data~string, args[3])
::method xc_nsdata_dataWithContentsOfFile_ unguarded
  use strict arg c, args
  s = self~readFile(args[1]~v, self~noError); if s == .nil then return .OcV~new("@NSData", .nil)
  return self~dataOf(s)
::method xc_nsdata_dataWithContentsOfFile_options_error_ unguarded
  use strict arg c, args
  s = self~readFile(args[1]~v, args[3]); if s == .nil then return .OcV~new("@NSData", .nil)
  return self~dataOf(s)
::method xi_nsdata_initWithContentsOfFile_ unguarded
  use strict arg o, args
  s = self~readFile(args[1]~v, self~noError); if s == .nil then return .OcV~new("@NSData", .nil)
  o~data = .mutableBuffer~new(s); return .OcV~new("@NSData", o)
::method xi_nsdata_getBytes_length_ unguarded
  use strict arg o, args
  s = o~data~string; n = min(self~convert(args[2], "ulong"), s~length); p = self~convert(args[1], "^char"); if p~isA(.OcRaw) then p = self~shaped(p, "^char")
  if self~evSize(p~cells[p~at]~t) \= 1 then self~refuse("UNSUPPORTED", "getBytes: into anything but characters")
  if p~at + n - 1 > p~cells~items then self~refuse("OUT_OF_BOUNDS", "getBytes: writes" n "bytes past the end of" p~cells[1]~name)
  do i = 1 to n; self~store(p~cells[p~at + i - 1], .OcV~new("int", s~subchar(i)~c2d)); end
  return self~void
::method xi_nsdata_description unguarded
  use strict arg o, args
  self~looksInto(o); s = o~data~string; h = s~c2x~lower; n = s~length; self~note("DATA_TEXT", "the description of an NSData is for reading only: this is the form of macOS 10.15 and iOS 13 and later")
  if n = 0 then return self~ns("{length = 0, bytes = 0x}")
  if n > 24 then do; g = ""; do i = 1 to 32 by 8; g = g || h~substr(i, 8) || " "; end; h = g || "..." h~right(16)~left(8) h~right(8) || " "; end
  return self~ns("{length =" n || ", bytes = 0x" || h || "}")
::method xc_nsfilemanager_defaultManager unguarded
  use strict arg c, args
  return self~single("NSFileManager")
::method xi_nsfilemanager_fileExistsAtPath_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~bool(.false)
  p = self~text(args[1]~v); return self~bool(self~files~hasIndex(p) | self~isFolder(p))
::method xi_nsfilemanager_isReadableFileAtPath_ unguarded
  use strict arg o, args
  return self~xi_nsfilemanager_fileExistsAtPath_(o, args)
::method xi_nsfilemanager_isWritableFileAtPath_ unguarded
  use strict arg o, args
  return self~xi_nsfilemanager_fileExistsAtPath_(o, args)
::method xi_nsfilemanager_fileExistsAtPath_isDirectory_ unguarded
  use strict arg o, args
  self~answerAt(args[2], self~bool(self~isFolder(self~text(args[1]~v)))); return self~xi_nsfilemanager_fileExistsAtPath_(o, args)
::method xi_nsfilemanager_contentsAtPath_ unguarded
  use strict arg o, args
  return self~xc_nsdata_dataWithContentsOfFile_(.nil, args)
::method xi_nsfilemanager_createFileAtPath_contents_attributes_ unguarded
  use strict arg o, args
  s = ""; if args[2]~v \== .nil then s = args[2]~v~data~string
  return self~writeFile(args[1]~v, s, self~noError)
::method xi_nsfilemanager_removeItemAtPath_error_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v); f = self~files
  if \f~hasIndex(p) then do; self~fileGone(p, "removed", args[2]); return self~bool(.false); end
  do k over f~allIndexes; if k == p | k~startsWith(p || "/") then f~remove(k); end
  return self~bool(.true)
::method xi_nsfilemanager_createDirectoryAtPath_withIntermediateDirectories_attributes_error_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v); if p~right(1) == "/" then p = p~left(p~length - 1)
  between = self~truth(args[2]); d = self~folderOf(p)
  if self~isFolder(p) then do; if \between then self~failed(args[4], "NSCocoaErrorDomain", 516, "The folder is there already."); return self~bool(between); end
  if self~files~hasIndex(p) then do; self~failed(args[4], "NSCocoaErrorDomain", 516, "There is a file of that name already."); return self~bool(.false); end
  if \self~isFolder(d) then do
    if \between then do; self~failed(args[4], "NSCocoaErrorDomain", 4, "The folder it should be in is not there."); return self~bool(.false); end
    x = ""; do w over d~strip("L", "/")~makeArray("/"); if x == "" & d~left(1) \== "/" then x = w; else x = x || "/" || w
      if self~files~hasIndex(x) then if \self~isFolder(x) then do; self~failed(args[4], "NSCocoaErrorDomain", 512, "There is a file where a folder should be."); return self~bool(.false); end
      if \self~isFolder(x) then self~files[x] = .array~new; end
  end
  self~files[p] = .array~new
  return self~bool(.true)
::method xi_nsfilemanager_contentsOfDirectoryAtPath_error_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v); if p~right(1) == "/" then p = p~left(p~length - 1)
  if \self~isFolder(p) then do; if self~files~hasIndex(p) then self~failed(args[2], "NSCocoaErrorDomain", 256, "The file" "e2809c"x || p~substr(p~lastPos("/") + 1) || "e2809d"x "couldn" || "e28099"x || "t be opened."); else self~readFile(args[1]~v, args[2]); return .OcV~new("@NSArray", .nil); end
  l = .array~new
  do k over self~files~allIndexes~sort; if k~startsWith(p || "/") then if k~pos("/", p~length + 2) = 0 then l~append(k~substr(p~length + 2)); end
  if l~items > 1 & \self~anyOrder then self~note("NO_ORDER", "a folder lists its files in no particular order; here they are sorted")
  return self~textsOf(l)
::method xi_nsfilemanager_copyItemAtPath_toPath_error_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v); to = self~text(args[2]~v); whole = .false; if p \== .nil & to \== .nil then whole = self~files~hasIndex(p) & self~isFolder(p)
  if \whole then do; s = self~readFile(args[1]~v, args[3]); if s == .nil then return self~bool(.false); end
  if self~files~hasIndex(to) then do; self~failed(args[3], "NSCocoaErrorDomain", 516, "There is a file of that name already."); return self~bool(.false); end
  if whole then do                                         /* a folder, with all that is in it */
    if \self~isFolder(self~folderOf(to)) then do; self~failed(args[3], "NSCocoaErrorDomain", 4, "The folder it should be in is not there."); return self~bool(.false); end
    f = self~files; do k over f~allIndexes~sort; if k == p | k~startsWith(p || "/") then do; x = f[k]; if x~isA(.array) then x = x~copy; f[to || k~substr(p~length + 1)] = x; end; end; return self~bool(.true)
  end
  return self~writeFile(args[2]~v, s, args[3])
::method xi_nsfilemanager_moveItemAtPath_toPath_error_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v); if \self~files~hasIndex(p) then do; self~fileGone(p, "moved", args[3]); return self~bool(.false); end
  r = self~xi_nsfilemanager_copyItemAtPath_toPath_error_(o, args); if r~v then do; f = self~files; do k over f~allIndexes; if k == p | k~startsWith(p || "/") then f~remove(k); end; end; return r
::method xi_nsfilemanager_currentDirectoryPath unguarded
  use strict arg o, args
  return self~ns("/home/user")
::method handle private unguarded
  use strict arg which
  d = .directory~new; d["which"] = which; s = self~singles; k = "NSFileHandle" which
  if \s~hasIndex(k) then do; o = self~create("NSFileHandle"); o~data = d; self~keep(o); s[k] = o; end
  return .OcV~new("@NSFileHandle", s[k])
::method xc_nsfilehandle_fileHandleWithStandardInput unguarded
  use strict arg c, args
  return self~handle("in")
::method xc_nsfilehandle_fileHandleWithStandardOutput unguarded
  use strict arg c, args
  return self~handle("out")
::method xc_nsfilehandle_fileHandleWithStandardError unguarded
  use strict arg c, args
  return self~handle("err")
::method xi_nsfilehandle_readDataToEndOfFile unguarded
  use strict arg o, args
  if o~data["which"] \== "in" then self~throwNew("NSFileHandleOperationException", "*** -[_NSStdIOFileHandle readDataToEndOfFile]: Bad file descriptor")
  return self~dataOf(self~take(1000000000))
::method xi_nsfilehandle_availableData unguarded
  use strict arg o, args
  l = self~inputLeft; p = l~pos("0a"x); if p = 0 then p = l~length
  self~note("AVAILABLE", "availableData gives a line at a time here, as a terminal does; from a file or a pipe it gives more")
  return self~dataOf(self~take(p))
::method xi_nsfilehandle_readDataOfLength_ unguarded
  use strict arg o, args
  return self~dataOf(self~take(self~convert(args[1], "ulong")))
::method xi_nsfilehandle_writeData_ unguarded
  use strict arg o, args
  s = args[1]~v~data~string
  if o~data["which"] == "out" then self~write(s); else self~errorText(s)
  return self~void
::method xi_nsfilehandle_closeFile unguarded
  use strict arg o, args
  return self~void
::method xi_nsfilehandle_synchronizeFile unguarded
  use strict arg o, args
  return self~void

/* ---- NSString ---- */
::method xi_nsstring_lastPathComponent unguarded
  use strict arg o, args
  s = o~data~string; do while s~length > 1 & s~right(1) == "/"; s = s~left(s~length - 1); end
  if s == "/" then return self~ns(s)
  return self~ns(s~substr(s~lastPos("/") + 1))
::method xi_nsstring_pathExtension unguarded
  use strict arg o, args
  s = self~text(self~xi_nsstring_lastPathComponent(o, .array~new)~v); p = s~lastPos("."); if p <= 1 then return self~ns("")
  return self~ns(s~substr(p + 1))
::method xi_nsstring_stringByDeletingLastPathComponent unguarded
  use strict arg o, args
  s = o~data~string; do while s~length > 1 & s~right(1) == "/"; s = s~left(s~length - 1); end
  p = s~lastPos("/"); if p = 0 then return self~ns(""); if p = 1 then return self~ns("/")
  return self~ns(s~left(p - 1))
::method xi_nsstring_stringByDeletingPathExtension unguarded
  use strict arg o, args
  s = o~data~string; do while s~length > 1 & s~right(1) == "/"; s = s~left(s~length - 1); end
  p = s~lastPos("."); if p <= s~lastPos("/") + 1 then return self~ns(s)
  return self~ns(s~left(p - 1))
::method xi_nsstring_stringByAppendingPathComponent_ unguarded
  use strict arg o, args
  s = o~data~string; t = self~needText(args, 1, "stringByAppendingPathComponent:")
  do while s~length > 1 & s~right(1) == "/"; s = s~left(s~length - 1); end
  do while t~left(1) == "/"; t = t~substr(2); end; do while t~right(1) == "/"; t = t~left(t~length - 1); end
  if s == "" then do; if args[1]~v~data~string~left(1) == "/" then t = "/" || t; return self~ns(t); end; if t == "" then return self~ns(s); if s == "/" then return self~ns("/" || t)
  return self~ns(s || "/" || t)
::method xi_nsstring_stringByAppendingPathExtension_ unguarded
  use strict arg o, args
  return self~ns(o~data~string || "." || self~needText(args, 1, "stringByAppendingPathExtension:"))
::method xi_nsstring_pathComponents unguarded
  use strict arg o, args
  s = o~data~string; l = .array~new; if s~left(1) == "/" then l~append("/")
  do w over s~makeArray("/"); if w \== "" then l~append(w); end
  if s~length > 1 & s~right(1) == "/" then l~append("/")
  return self~textsOf(l)
::method xi_nsstring_isAbsolutePath unguarded
  use strict arg o, args
  return self~bool(o~data~string~left(1) == "/")
::method xc_nsstring_pathWithComponents_ unguarded
  use strict arg c, args
  s = ""; do x over args[1]~v~data; t = self~plain(x); if s == "" | s == "/" then s = s || t; else s = s || "/" || t; end
  return self~ns(s)
::method seek private unguarded                  /* where f is in s, from l on for n */
  use strict arg s, f, opt, l, n
  p = s~substr(l + 1, n); if f == "" then return .array~of(-1, 0)
  if opt % 1024 // 2 = 1 then do
    m = self~pattern(f, opt // 2)~find(s, l + 1, l + n); if m == .nil then return .array~of(-1, 0); return .array~of(m[1][1] - 1, m[1][2])
  end
  if opt // 2 = 1 then do; p = p~lower; f = f~lower; end
  back = opt % 4 // 2 = 1
  if opt % 8 // 2 = 1 then do; i = 0; if back then do; if p~right(f~length) == f & p~length >= f~length then i = p~length - f~length + 1; end; else if p~startsWith(f) then i = 1; end
  else if back then i = p~lastPos(f); else i = p~pos(f)
  if i = 0 then return .array~of(-1, 0)
  return .array~of(l + i - 1, f~length)
::method foundRange private unguarded
  use strict arg r
  if r[1] < 0 then return self~range2(9223372036854775807, 0)
  return self~range2(r[1], r[2])
::method xi_nsstring_rangeOfString_options_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); return self~foundRange(self~seek(s, self~needText(args, 1, "rangeOfString:options:"), args[2]~v, 0, s~length))
::method xi_nsstring_rangeOfString_options_range_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); r = self~rangeIn(args[3], s~length, "-[__NSCFString rangeOfString:options:range:]")
  return self~foundRange(self~seek(s, self~needText(args, 1, "rangeOfString:options:range:"), args[2]~v, r[1], r[2]))
::method xi_nsstring_rangeOfCharacterFromSet_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); p = 0; if args[1]~v~data \== "" then p = s~verify(args[1]~v~data, "M")
  if p = 0 then return self~range2(9223372036854775807, 0)
  return self~range2(p - 1, 1)
::method swapped private unguarded
  use strict arg o, args, who
  s = self~plainText(o~data~string); r = self~rangeIn(args[1], s~length, who)
  return s~left(r[1]) || self~needText(args, 2, who) || s~substr(r[1] + r[2] + 1)
::method xi_nsstring_stringByReplacingCharactersInRange_withString_ unguarded
  use strict arg o, args
  return self~ns(self~swapped(o, args, "-[__NSCFString replaceCharactersInRange:withString:]"))
::method xi_nsmutablestring_replaceCharactersInRange_withString_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(self~swapped(o, args, "-[__NSCFString replaceCharactersInRange:withString:]")); return self~changed(o)
::method replaced private unguarded              /* the text, and how many were replaced */
  use strict arg o, args
  s = self~plainText(o~data~string); f = self~needText(args, 1, "replaceOccurrences.."); t = self~needText(args, 2, "replaceOccurrences.."); opt = args[3]~v
  r = self~rangeIn(args[4], s~length, "-[__NSCFString replaceOccurrencesOfString:withString:options:range:]"); n = 0
  if opt % 1024 // 2 = 1 then do; x = self~pattern(f, opt // 2)~replace(s, r[1] + 1, r[1] + r[2], t); return x; end
  out = s~left(r[1]); at = r[1]; end = r[1] + r[2]; opt = opt // 2
  do forever
    p = self~seek(s, f, opt, at, end - at); if p[1] < 0 then leave
    out = out || s~substr(at + 1, p[1] - at) || t; at = p[1] + p[2]; n = n + 1
  end
  return .array~of(out || s~substr(at + 1), n)
::method xi_nsstring_stringByReplacingOccurrencesOfString_withString_options_range_ unguarded
  use strict arg o, args
  return self~ns(self~replaced(o, args)[1])
::method xi_nsmutablestring_replaceOccurrencesOfString_withString_options_range_ unguarded
  use strict arg o, args
  r = self~replaced(o, args); o~data = .mutableBuffer~new(r[1]); self~changed(o); return .OcV~new("ulong", r[2])
::method xi_nsstring_stringByPaddingToLength_withString_startingAtIndex_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); n = self~convert(args[1], "ulong"); f = self~needText(args, 2, "stringByPaddingToLength:.."); i = self~convert(args[3], "ulong")
  if s~length >= n then return self~ns(s~left(n))
  if f == "" | i >= f~length then self~throwNew("NSInvalidArgumentException", "*** -[__NSCFString stringByPaddingToLength:withString:startingAtIndex:]: index" i "out of range; string length" f~length)
  return self~ns(s || (f~substr(i + 1) || f~copies(n))~left(n - s~length))
::method pieces private unguarded                /* start and length of each */
  use strict arg s, l, n, how
  r = .array~new; e = l + n
  select case how // 256
    when 2, 1 then do i = l to e - 1; r~append(.array~of(i, 1)); end
    when 3 then do
      letters = self~upperOnes || self~lowerOnes || self~digitOnes || "'"; i = l + 1
      do while i <= e; p = s~verify(letters, "M", i); if p = 0 | p > e then leave; q = s~verify(letters, "N", p); if q = 0 | q > e then q = e + 1; r~append(.array~of(p - 1, q - p)); i = q; end
    end
    when 0 then do
      i = l + 1
      do while i <= e; p = s~pos("0a"x, i); if p = 0 | p > e then p = e + 1; r~append(.array~of(i - 1, p - i)); i = p + 1; end
    end
    otherwise self~refuse("NOT_HERE", "enumerateSubstrings by" how)
  end
  return r
::method xi_nsstring_enumerateSubstringsInRange_options_usingBlock_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); g = self~rangeIn(args[1], s~length, "enumerateSubstringsInRange:options:usingBlock:"); stop = self~blockStop
  how = args[2]~v; l = self~pieces(s, g[1], g[2], how // 256); if how % 256 // 2 then do; q = .array~new; do i = l~items to 1 by -1; q~append(l[i]); end; l = q; end
  do p over l
    r = self~range2(p[1], p[2]); self~callBlock(args[3]~v, .array~of(self~ns(s~substr(p[1] + 1, p[2])), r, r, self~stopArg(stop))); if stop~v \= 0 then leave
  end
  return self~void
::method xi_nsstring_enumerateLinesUsingBlock_ unguarded
  use strict arg o, args
  s = o~data~string; stop = self~blockStop
  do while s \== ""; parse var s l "0a"x s; self~callBlock(args[1]~v, .array~of(self~ns(l), self~stopArg(stop))); if stop~v \= 0 then leave; end
  return self~void
::method xi_nsstring_lengthOfBytesUsingEncoding_ unguarded
  use strict arg o, args
  s = o~data~string; if args[1]~v = 4 | s~verify(xrange("00"x, "7f"x)) = 0 then return .OcV~new("ulong", s~length)
  if args[1]~v = 1 then return .OcV~new("ulong", 0)
  self~refuse("NOT_HERE", "the encoding" args[1]~v)
::method xi_nsstring_maximumLengthOfBytesUsingEncoding_ unguarded
  use strict arg o, args
  n = self~units(o~data~string); if args[1]~v = 4 then n = n * 3
  return .OcV~new("ulong", n)
::method xi_nsstring_canBeConvertedToEncoding_ unguarded
  use strict arg o, args
  return self~bool(args[1]~v = 4 | o~data~string~verify(xrange("00"x, "7f"x)) = 0)
::method xi_nsstring_cStringUsingEncoding_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@NSString", o), "UTF8String", .array~new)
::method xi_nsstring_initWithCString_encoding_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(self~txt(args[1])); return .OcV~new("@NSString", o)
::method xc_nsstring_stringWithCString_encoding_ unguarded
  use strict arg c, args
  return self~ns(self~txt(args[1]))
::method xc_nsstring_localizedStringWithFormat_ unguarded
  use strict arg c, args
  return self~xc_nsstring_stringWithFormat_(c, args)
::method xi_nsstring_componentsSeparatedByCharactersInSet_ unguarded
  use strict arg o, args
  s = o~data~string; f = args[1]~v~data; l = .array~new
  do forever; p = 0; if f \== "" & s \== "" then p = s~verify(f, "M"); if p = 0 then leave; l~append(s~left(p - 1)); s = s~substr(p + 1); end
  l~append(s); return self~textsOf(l)
::method xi_nsstring_compare_options_ unguarded
  use strict arg o, args
  a = o~data~string; b = self~needText(args, 1, "compare:options:"); opt = args[2]~v
  if opt // 2 = 1 then do; a = a~lower; b = b~lower; end
  if opt % 64 // 2 = 1 then return .OcV~new("long", self~natural(a, b))
  return .OcV~new("long", a~compareTo(b))
::method natural private unguarded               /* a10 after a9 */
  use strict arg a, b
  d = "0123456789"
  do while a \== "" & b \== ""
    if d~pos(a~left(1)) > 0 & d~pos(b~left(1)) > 0 then do
      i = a~verify(d); if i = 0 then i = a~length + 1; j = b~verify(d); if j = 0 then j = b~length + 1
      x = a~left(i - 1); y = b~left(j - 1); if x \= y then return (x - y)~sign; a = a~substr(i); b = b~substr(j); iterate
    end
    c = a~left(1)~compareTo(b~left(1)); if c \= 0 then return c; a = a~substr(2); b = b~substr(2)
  end
  return (a~length - b~length)~sign
::method localized private unguarded
  use strict arg a, b
  x = a~lower; y = b~lower; c = x~compareTo(y); if c \= 0 then return c
  return -a~compareTo(b)                                 /* small before large */
::method xi_nsstring_localizedCompare_ unguarded
  use strict arg o, args
  return .OcV~new("long", self~localized(o~data~string, self~needText(args, 1, "localizedCompare:")))
::method xi_nsstring_localizedCaseInsensitiveCompare_ unguarded
  use strict arg o, args
  return .OcV~new("long", o~data~string~lower~compareTo(self~needText(args, 1, "localizedCaseInsensitiveCompare:")~lower))
::method xi_nsstring_commonPrefixWithString_options_ unguarded
  use strict arg o, args
  a = self~plainText(o~data~string); if args[1]~v == .nil then return self~ns(""); b = self~needText(args, 1, "commonPrefixWithString:options:"); x = a; y = b
  if args[2]~v // 2 = 1 then do; x = x~lower; y = y~lower; end
  n = 0; do i = 1 to min(a~length, b~length); if x~subchar(i) \== y~subchar(i) then leave; n = i; end
  return self~ns(a~left(n))

/* ---- NSCharacterSet, ASCII ---- */
::method setOfChars private unguarded
  use strict arg s
  o = self~create("NSCharacterSet"); o~data = s; return .OcV~new("@NSCharacterSet", self~fresh(o))
::method xc_nscharacterset_letterCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~upperOnes || self~lowerOnes)
::method xc_nscharacterset_decimalDigitCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~digitOnes)
::method xc_nscharacterset_alphanumericCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~upperOnes || self~lowerOnes || self~digitOnes)
::method xc_nscharacterset_uppercaseLetterCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~upperOnes)
::method xc_nscharacterset_lowercaseLetterCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars(self~lowerOnes)
::method xc_nscharacterset_punctuationCharacterSet unguarded
  use strict arg c, args
  return self~setOfChars("!""#%&'()*,-./:;?@[\]_{}")
::method xi_nscharacterset_characterIsMember_ unguarded
  use strict arg o, args
  v = args[1]~v; if v > 127 then self~refuse("UNSUPPORTED", "characters beyond ASCII"); return self~bool(o~data~pos(v~d2c) > 0)
::method xi_nscharacterset_invertedSet unguarded
  use strict arg o, args
  return self~setOfChars(xrange("00"x, "ff"x)~translate(, o~data, "00"x)~changeStr("00"x, "") || "00"x~copies(o~data~pos("00"x) = 0))

/* ---- NSNumber ---- */
::method xc_nsnumber_numberWithLongLong_ unguarded
  use strict arg c, args
  return self~numberOf("long", self~convert(args[1], "long"))
::method xc_nsnumber_numberWithUnsignedLong_ unguarded
  use strict arg c, args
  return self~numberOf("ulong", self~convert(args[1], "ulong"))
::method xc_nsnumber_numberWithUnsignedLongLong_ unguarded
  use strict arg c, args
  return self~numberOf("ulong", self~convert(args[1], "ulong"))
::method xc_nsnumber_numberWithShort_ unguarded
  use strict arg c, args
  return self~numberOf("short", self~convert(args[1], "short"))
::method xi_nsnumber_unsignedLongValue unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~convert(o~data, "ulong"))
::method xi_nsnumber_unsignedLongLongValue unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~convert(o~data, "ulong"))
::method xi_nsnumber_longLongValue unguarded
  use strict arg o, args
  return .OcV~new("long", self~convert(o~data, "long"))
::method xi_nsnumber_shortValue unguarded
  use strict arg o, args
  return .OcV~new("short", self~convert(o~data, "short"))
::method numbered private unguarded
  use strict arg o, t, x
  o~data = .OcV~new(t, self~convert(x, t)); return .OcV~new("@NSNumber", o)
::method xi_nsnumber_initWithInteger_ unguarded
  use strict arg o, args
  return self~numbered(o, "long", args[1])
::method xi_nsnumber_initWithLong_ unguarded
  use strict arg o, args
  return self~numbered(o, "long", args[1])
::method xi_nsnumber_initWithBool_ unguarded
  use strict arg o, args
  return self~numbered(o, "bool", args[1])
::method xi_nsnumber_initWithFloat_ unguarded
  use strict arg o, args
  return self~numbered(o, "float", args[1])

/* ---- NSIndexSet: a sorted array of numbers ---- */
::method indexes private unguarded
  use strict arg a, cls = "NSIndexSet"
  o = self~boxFor(cls); o~data["at"] = a; return .OcV~new("@" || cls, o)
::method atOf private unguarded
  use strict arg o
  if o~data == .nil then o~data = .directory~new
  if \o~data~hasIndex("at") then o~data["at"] = .array~new
  return o~data["at"]
::method span private unguarded
  use strict arg r
  l = self~field(r~v, "location"); n = self~field(r~v, "length"); a = .array~new; if n > 1000000 then self~refuse("MEMORY", "an index set of" n)
  do i = l for n; a~append(i); end; return a
::method joined private unguarded
  use strict arg a, b, how                /* 1 union, 0 what is only in a */
  s = .set~new; do x over b; s~put(x); end; r = .array~new
  if how = 0 then do; do x over a; if \s~hasIndex(x) then r~append(x); end; return r; end
  do x over a; s~put(x); end; return s~allItems~sortWith(.OcNumbers~new)
::method xc_nsindexset_indexSet unguarded
  use strict arg c, args
  return self~indexes(.array~new, c~name)
::method xc_nsindexset_indexSetWithIndex_ unguarded
  use strict arg c, args
  return self~indexes(.array~of(self~convert(args[1], "ulong")), c~name)
::method xc_nsindexset_indexSetWithIndexesInRange_ unguarded
  use strict arg c, args
  return self~indexes(self~span(args[1]), c~name)
::method xi_nsindexset_init unguarded
  use strict arg o, args
  o~data = .directory~new; o~data["at"] = .array~new; return .OcV~new("@", o)
::method xi_nsindexset_initWithIndex_ unguarded
  use strict arg o, args
  o~data = .directory~new; o~data["at"] = .array~of(self~convert(args[1], "ulong")); return .OcV~new("@", o)
::method xi_nsindexset_initWithIndexesInRange_ unguarded
  use strict arg o, args
  o~data = .directory~new; o~data["at"] = self~span(args[1]); return .OcV~new("@", o)
::method xi_nsindexset_count unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~atOf(o)~items)
::method indexAt private unguarded
  use strict arg x
  if x == .nil then return .OcV~new("ulong", 9223372036854775807)
  return .OcV~new("ulong", x)
::method xi_nsindexset_firstIndex unguarded
  use strict arg o, args
  return self~indexAt(self~atOf(o)~firstItem)
::method xi_nsindexset_lastIndex unguarded
  use strict arg o, args
  return self~indexAt(self~atOf(o)~lastItem)
::method xi_nsindexset_containsIndex_ unguarded
  use strict arg o, args
  return self~bool(self~atOf(o)~hasItem(self~convert(args[1], "ulong")))
::method xi_nsindexset_containsIndexesInRange_ unguarded
  use strict arg o, args
  l = self~span(args[1]); return self~bool(l~items > 0 & self~joined(l, self~atOf(o), 0)~items = 0)
::method xi_nsindexset_indexGreaterThanIndex_ unguarded
  use strict arg o, args
  v = self~convert(args[1], "ulong"); do x over self~atOf(o); if x > v then return self~indexAt(x); end; return self~indexAt(.nil)
::method xi_nsindexset_indexLessThanIndex_ unguarded
  use strict arg o, args
  v = self~convert(args[1], "ulong"); r = .nil; do x over self~atOf(o); if x < v then r = x; end; return self~indexAt(r)
::method xi_nsindexset_enumerateIndexesUsingBlock_ unguarded
  use strict arg o, args
  stop = self~blockStop; do x over self~atOf(o)~copy; self~callBlock(args[1]~v, .array~of(.OcV~new("ulong", x), self~stopArg(stop))); if stop~v \= 0 then leave; end
  return self~void
::method xi_nsindexset_isEqualToIndexSet_ unguarded
  use strict arg o, args
  if \args[1]~v~isA(.OcObject) then return self~bool(.false)
  return self~bool(self~atOf(o)~toString("L", ",") == self~atOf(args[1]~v)~toString("L", ","))
::method xi_nsindexset_isEqual_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSIndexSet") then return self~bool(.false); return self~xi_nsindexset_isEqualToIndexSet_(o, args)
::method xi_nsindexset_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~atOf(o)~items)
::method copyOut private unguarded               /* what copy answers belongs to the caller */
  use strict arg v
  self~keep(v~v); if self~arc then self~later(v~v); return v
::method xi_nsindexset_copy unguarded
  use strict arg o, args
  return self~copyOut(self~indexes(self~atOf(o)~copy))
::method xi_nsindexset_mutableCopy unguarded
  use strict arg o, args
  return self~copyOut(self~indexes(self~atOf(o)~copy, "NSMutableIndexSet"))
::method xi_nsindexset_description unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "the description of an NSIndexSet")
::method indexed private unguarded
  use strict arg o, a
  o~data["at"] = a; return self~changed(o)
::method xi_nsmutableindexset_addIndex_ unguarded
  use strict arg o, args
  return self~indexed(o, self~joined(self~atOf(o), .array~of(self~convert(args[1], "ulong")), 1))
::method xi_nsmutableindexset_removeIndex_ unguarded
  use strict arg o, args
  return self~indexed(o, self~joined(self~atOf(o), .array~of(self~convert(args[1], "ulong")), 0))
::method xi_nsmutableindexset_addIndexesInRange_ unguarded
  use strict arg o, args
  return self~indexed(o, self~joined(self~atOf(o), self~span(args[1]), 1))
::method xi_nsmutableindexset_removeIndexesInRange_ unguarded
  use strict arg o, args
  return self~indexed(o, self~joined(self~atOf(o), self~span(args[1]), 0))
::method xi_nsmutableindexset_addIndexes_ unguarded
  use strict arg o, args
  return self~indexed(o, self~joined(self~atOf(o), self~atOf(args[1]~v), 1))
::method xi_nsmutableindexset_removeAllIndexes unguarded
  use strict arg o, args
  return self~indexed(o, .array~new)

/* ---- NSArray, NSDictionary, NSSet ---- */
::method backwards private unguarded
  use strict arg n, opt
  l = .array~new; if opt % 2 // 2 = 1 then do i = n to 1 by -1; l~append(i); end; else do i = 1 to n; l~append(i); end
  return l
::method xi_nsarray_enumerateObjectsWithOptions_usingBlock_ unguarded
  use strict arg o, args
  a = o~data~copy; stop = self~blockStop; before = o~mut
  do i over self~backwards(a~items, args[1]~v)
    self~callBlock(args[2]~v, .array~of(.OcV~new("@", a[i]), .OcV~new("ulong", i - 1), self~stopArg(stop)))
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || o~cls~name || "> was mutated while being enumerated.")
    if stop~v \= 0 then leave
  end
  return self~void
::method passing private unguarded               /* positions, or the first one */
  use strict arg o, b, one
  a = o~data~copy; stop = self~blockStop; r = .array~new
  do i = 1 to a~items
    if self~truth(self~callBlock(b, .array~of(.OcV~new("@", a[i]), .OcV~new("ulong", i - 1), self~stopArg(stop)))) then do; r~append(i - 1); if one then leave; end
    if stop~v \= 0 then leave
  end
  return r
::method xi_nsarray_indexOfObjectPassingTest_ unguarded
  use strict arg o, args
  return self~indexAt(self~passing(o, args[1]~v, .true)~firstItem)
::method xi_nsarray_indexesOfObjectsPassingTest_ unguarded
  use strict arg o, args
  return self~indexes(self~passing(o, args[1]~v, .false))
::method placed private unguarded                /* an index set checked against an array */
  use strict arg o, s, who
  l = self~atOf(s); do x over l; if x >= o~data~items then self~throwNew("NSRangeException", "*** -[" || o~cls~name who || "]: index" x "in index set beyond bounds"); end
  return l
::method xi_nsarray_objectsAtIndexes_ unguarded
  use strict arg o, args
  l = .array~new; do i over self~placed(o, args[1]~v, "objectsAtIndexes:"); l~append(o~data[i + 1]); end; return self~arrayOf(l)
::method xi_nsarray_sortedArrayWithOptions_usingComparator_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "sortedArrayUsingComparator:", .array~of(args[2]))
::method xi_nsarray_indexOfObject_inRange_ unguarded
  use strict arg o, args
  r = self~rangeIn(args[2], o~data~items, "-[NSArray indexOfObject:inRange:]")
  do i = r[1] + 1 for r[2]; if self~same(o~data[i], args[1]~v) then return .OcV~new("ulong", i - 1); end
  return self~indexAt(.nil)
::method xi_nsarray_indexOfObjectIdenticalTo_ unguarded
  use strict arg o, args
  do i = 1 to o~data~items; if o~data[i] == args[1]~v then return .OcV~new("ulong", i - 1); end; return self~indexAt(.nil)
::method xi_nsarray_makeObjectsPerformSelector_withObject_ unguarded
  use strict arg o, args
  do x over o~data~copy; self~send(.OcV~new("@", x), args[1]~v, .array~of(args[2])); end; return self~void
::method dropAt private unguarded
  use strict arg o, l                     /* positions from 0, sorted */
  gone = .array~new; do k = l~items to 1 by -1; gone~append(o~data[l[k] + 1]); o~data~delete(l[k] + 1); end
  self~markTouched(o); do x over gone; self~drop(x); end; return self~changed(o)
::method xi_nsmutablearray_removeObjectsAtIndexes_ unguarded
  use strict arg o, args
  return self~dropAt(o, self~placed(o, args[1]~v, "removeObjectsAtIndexes:"))
::method xi_nsmutablearray_removeObjectsInRange_ unguarded
  use strict arg o, args
  r = self~rangeIn(args[1], o~data~items, "-[__NSArrayM removeObjectsInRange:]"); l = .array~new; do i = r[1] for r[2]; l~append(i); end; return self~dropAt(o, l)
::method xi_nsmutablearray_removeObjectIdenticalTo_ unguarded
  use strict arg o, args
  l = .array~new; do i = 1 to o~data~items; if o~data[i] == args[1]~v then l~append(i - 1); end; return self~dropAt(o, l)
::method xi_nsmutablearray_insertObjects_atIndexes_ unguarded
  use strict arg o, args
  l = self~atOf(args[2]~v); a = args[1]~v~data~copy
  if l~items \= a~items then self~throwNew("NSInvalidArgumentException", "*** -[NSMutableArray insertObjects:atIndexes:]: count of array (" || a~items || ") differs from count of index set (" || l~items || ")")
  do k = 1 to l~items; if l[k] > o~data~items then self~throwNew("NSRangeException", "*** -[NSMutableArray insertObjects:atIndexes:]: index" l[k] "beyond bounds"); self~keep(a[k]); p = .nil; if l[k] > 0 then p = l[k]; o~data~insert(a[k], p); end
  return self~changed(o)
::method xi_nsmutablearray_setArray_ unguarded
  use strict arg o, args
  a = args[1]~v~data~copy; do x over a; self~keep(x); end; old = o~data; o~data = a; self~markTouched(o); do x over old; self~drop(x); end; return self~changed(o)
::method xi_nsdictionary_objectsForKeys_notFoundMarker_ unguarded
  use strict arg o, args
  l = .array~new; do k over args[1]~v~data; i = o~data~at(k); if i = 0 then l~append(args[2]~v); else l~append(o~data~values[i]); end; return self~arrayOf(l)
::method xi_nsdictionary_allKeysForObject_ unguarded
  use strict arg o, args
  l = .array~new; do i = 1 to o~data~keys~items; if self~same(o~data~values[i], args[1]~v) then l~append(o~data~keys[i]); end; return self~arrayOf(l)
::method xi_nsdictionary_enumerateKeysAndObjectsWithOptions_usingBlock_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "enumerateKeysAndObjectsUsingBlock:", .array~of(args[2]))
::method xi_nsdictionary_keysOfEntriesPassingTest_ unguarded
  use strict arg o, args
  l = .array~new; stop = self~blockStop; ks = o~data~keys~copy; vs = o~data~values~copy
  do i = 1 to ks~items; if self~truth(self~callBlock(args[1]~v, .array~of(.OcV~new("@", ks[i]), .OcV~new("@", vs[i]), self~stopArg(stop)))) then l~append(ks[i]); if stop~v \= 0 then leave; end
  return self~setFrom(l)
::method xi_nsdictionary_initWithObjects_forKeys_ unguarded
  use strict arg o, args
  v = args[1]~v~data; k = args[2]~v~data
  if v~items \= k~items then self~throwNew("NSInvalidArgumentException", "*** -[NSDictionary initWithObjects:forKeys:]: count of objects (" || v~items || ") differs from count of keys (" || k~items || ")")
  do i = 1 to k~items; self~tablePut(o, k[i], v[i]); end; return .OcV~new("@", o)
::method xi_nsmutabledictionary_removeObjectsForKeys_ unguarded
  use strict arg o, args
  do k over args[1]~v~data~copy; self~send(.OcV~new("@", o), "removeObjectForKey:", .array~of(.OcV~new("@", k))); end; return self~void
::method xi_nsmutabledictionary_setDictionary_ unguarded
  use strict arg o, args
  self~send(.OcV~new("@", o), "removeAllObjects", .array~new); return self~send(.OcV~new("@", o), "addEntriesFromDictionary:", .array~of(args[1]))
::method setFrom private unguarded
  use strict arg l, cls = "NSSet"
  o = self~create(cls); if cls == "NSSet" | cls == "NSMutableSet" then o~data = .OcTable~new(self); self~fresh(o); do x over l; self~setAdd(o, x); end; return .OcV~new("@" || cls, o)
::method xi_nsset_setByAddingObjectsFromArray_ unguarded
  use strict arg o, args
  l = o~data~keys~copy; l~appendAll(args[1]~v~data); return self~setFrom(l)
::method xi_nsset_setByAddingObjectsFromSet_ unguarded
  use strict arg o, args
  l = o~data~keys~copy; l~appendAll(args[1]~v~data~keys); return self~setFrom(l)
::method xi_nsset_filteredSetUsingPredicate_ unguarded
  use strict arg o, args
  l = .array~new; do x over o~data~keys~copy; if self~holds(args[1]~v, x) then l~append(x); end; return self~setFrom(l)
::method xi_nsset_objectsPassingTest_ unguarded
  use strict arg o, args
  l = .array~new; stop = self~blockStop; do x over o~data~keys~copy; if self~truth(self~callBlock(args[1]~v, .array~of(.OcV~new("@", x), self~stopArg(stop)))) then l~append(x); if stop~v \= 0 then leave; end; return self~setFrom(l)
::method xi_nsset_sortedArrayUsingDescriptors_ unguarded
  use strict arg o, args
  return self~arrayOf(self~byDescriptors(o~data~keys~copy, args[1]~v))

/* ---- NSCountedSet ---- */
::method bag private unguarded
  use strict arg o
  if \o~data~isA(.OcBag) then o~data = .OcBag~new(self)
  return o~data
::method xi_nscountedset_addObject_ unguarded
  use strict arg o, args
  b = self~bag(o); x = self~notNil(args, 1, "-[NSCountedSet addObject:]"); i = b~at(x)
  self~setAdd(o, x)
  return self~changed(o)
::method xi_nscountedset_removeObject_ unguarded
  use strict arg o, args
  b = self~bag(o); i = b~at(args[1]~v); if i = 0 then return self~void
  x = b~keys[i]; b~times[x] = b~times[x] - 1
  if b~times[x] = 0 then do; b~delete(i); self~drop(x); self~drop(x); end
  return self~changed(o)
::method xi_nscountedset_countForObject_ unguarded
  use strict arg o, args
  b = self~bag(o); i = b~at(args[1]~v); n = 0; if i > 0 then n = b~times[b~keys[i]]; return .OcV~new("ulong", n)
::method xi_nscountedset_initWithArray_ unguarded
  use strict arg o, args
  self~bag(o); do x over args[1]~v~data~copy; self~xi_nscountedset_addObject_(o, .array~of(.OcV~new("@", x))); end; return .OcV~new("@", o)
::method xi_nscountedset_initWithSet_ unguarded
  use strict arg o, args
  self~bag(o); do x over args[1]~v~data~keys~copy; self~xi_nscountedset_addObject_(o, .array~of(.OcV~new("@", x))); end; return .OcV~new("@", o)

::method xi_nsset_initWithSet_ unguarded
  use strict arg o, args
  if o~data == .nil then o~data = .OcTable~new(self); if args[1]~v \== .nil then do x over args[1]~v~data~keys~copy; self~setAdd(o, x); end
  return .OcV~new("@NSSet", o)
::method setAdd unguarded                      /* however something comes into a counted set, it is counted */
  use strict arg o, x
  if o~cls~name \== "NSCountedSet" then do; self~setAdd:super(o, x); return; end
  b = self~bag(o); i = b~at(x)
  if i = 0 then do; self~setAdd:super(o, x); b~times[x] = 1; end; else b~times[b~keys[i]] = b~times[b~keys[i]] + 1
::method xi_nsset_isEqualToSet_ unguarded
  use strict arg o, args
  b = args[1]~v; if \b~isA(.OcObject) then return self~bool(.false); v = self~xi_nsset_isEqualToSet_:super(o, args)
  if v~v = 0 | \(o~data~isA(.OcBag) | b~data~isA(.OcBag)) then return v
  do x over o~data~keys
    n = 1; if o~data~isA(.OcBag) then n = o~data~times[x]; m = 1; if b~data~isA(.OcBag) then m = b~data~times[b~data~keys[b~data~at(x)]]
    if n \= m then return self~bool(.false)
  end
  return v

/* ---- NSOrderedSet: an array without doubles ---- */
::method orderly private unguarded
  use strict arg o, l
  if \o~data~isA(.array) then o~data = .array~new
  do x over l; if self~whereIs(o, x) = 0 then do; self~keep(x); o~data~append(x); end; end
  return .OcV~new("@", o)
::method whereIs private unguarded
  use strict arg o, x
  do i = 1 to o~data~items; if self~same(o~data[i], x) then return i; end; return 0
::method xc_nsorderedset_orderedSet unguarded
  use strict arg c, args
  return self~orderly(self~fresh(self~create(c)), .array~new)
::method xc_nsorderedset_orderedSetWithArray_ unguarded
  use strict arg c, args
  return self~orderly(self~fresh(self~create(c)), args[1]~v~data)
::method xc_nsorderedset_orderedSetWithObjects_ unguarded
  use strict arg c, args
  l = .array~new; do x over args; if x~v == .nil then leave; l~append(self~convert(x, "@")); end; return self~orderly(self~fresh(self~create(c)), l)
::method xi_nsorderedset_init unguarded
  use strict arg o, args
  return self~orderly(o, .array~new)
::method xi_nsorderedset_initWithArray_ unguarded
  use strict arg o, args
  return self~orderly(o, args[1]~v~data)
::method xi_nsorderedset_count unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~items)
::method xi_nsorderedset_objectAtIndex_ unguarded
  use strict arg o, args
  i = self~convert(args[1], "ulong"); if i >= o~data~items then self~throwNew("NSRangeException", "*** -[__NSOrderedSetM objectAtIndex:]: index" i "beyond bounds [0 .." o~data~items - 1 || "]"); return .OcV~new("@", o~data[i + 1])
::method xi_nsorderedset_objectAtIndexedSubscript_ unguarded
  use strict arg o, args
  return self~xi_nsorderedset_objectAtIndex_(o, args)
::method xi_nsorderedset_indexOfObject_ unguarded
  use strict arg o, args
  i = self~whereIs(o, args[1]~v); if i = 0 then return self~indexAt(.nil); return .OcV~new("ulong", i - 1)
::method xi_nsorderedset_containsObject_ unguarded
  use strict arg o, args
  return self~bool(self~whereIs(o, args[1]~v) > 0)
::method xi_nsorderedset_firstObject unguarded
  use strict arg o, args
  return .OcV~new("@", o~data~firstItem)
::method xi_nsorderedset_lastObject unguarded
  use strict arg o, args
  return .OcV~new("@", o~data~lastItem)
::method xi_nsorderedset_array unguarded
  use strict arg o, args
  return self~arrayOf(o~data~copy)
::method xi_nsorderedset_set unguarded
  use strict arg o, args
  return self~setFrom(o~data~copy)
::method xi_nsorderedset_enumerateObjectsUsingBlock_ unguarded
  use strict arg o, args
  return self~xi_nsarray_enumerateObjectsWithOptions_usingBlock_(o, .array~of(.OcV~new("ulong", 0), args[1]))
::method xi_nsorderedset_description unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "the description of an NSOrderedSet")
::method xi_nsmutableorderedset_addObject_ unguarded
  use strict arg o, args
  self~orderly(o, .array~of(self~notNil(args, 1, "-[__NSOrderedSetM addObject:]"))); return self~changed(o)
::method xi_nsmutableorderedset_addObjectsFromArray_ unguarded
  use strict arg o, args
  self~orderly(o, args[1]~v~data~copy); return self~changed(o)
::method xi_nsorderedset_isEqualToOrderedSet_ unguarded
  use strict arg o, args
  if \args[1]~v~isA(.OcObject) then return self~bool(.false)
  b = args[1]~v; if \self~kindOf(b, "NSOrderedSet") then return self~bool(.false)
  if b~data~items \= o~data~items then return self~bool(.false)
  do i = 1 to o~data~items; if \self~same(o~data[i], b~data[i]) then return self~bool(.false); end
  return self~bool(.true)
::method xi_nsobject_isEqual_ unguarded             /* what these compare by is not here: say so before saying no */
  use strict arg o, args
  b = args[1]~v
  if o~cls~builtin & b~isA(.OcObject) then if b \== o & b~cls == o~cls then do
    if o~cls~name == "NSTimeZone" then return self~bool(o~data["secs"] = b~data["secs"])
    if o~cls~name == "NSNotification" then do
      do k over .array~of("name", "object", "userInfo")
        if o~data~hasIndex(k) \= b~data~hasIndex(k) then return self~bool(.false)
        if o~data~hasIndex(k) then if \self~same(o~data[k], b~data[k]) then return self~bool(.false)
      end
      return self~bool(.true)
    end
    if wordpos(o~cls~name, "NSDateComponents NSCalendar NSLocale NSRegularExpression") > 0 then self~refuse("NOT_HERE", "two objects of the class" o~cls~name "compared with isEqual:")
  end
  return self~xi_nsobject_isEqual_:super(o, args)
::method xi_nsorderedset_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nsorderedset_isEqualToOrderedSet_(o, args)
::method xi_nsorderedset_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~items)
::method xi_nsmutableorderedset_removeObject_ unguarded
  use strict arg o, args
  i = self~whereIs(o, args[1]~v); if i > 0 then return self~dropAt(o, .array~of(i - 1)); return self~void
::method xi_nsmutableorderedset_removeObjectAtIndex_ unguarded
  use strict arg o, args
  i = self~convert(args[1], "ulong"); if i >= o~data~items then self~throwNew("NSRangeException", "*** -[__NSOrderedSetM removeObjectAtIndex:]: index" i "beyond bounds"); return self~dropAt(o, .array~of(i))
::method xi_nsmutableorderedset_removeAllObjects unguarded
  use strict arg o, args
  old = o~data; o~data = .array~new; self~markTouched(o); do x over old; self~drop(x); end; return self~changed(o)
::method xi_nsmutableorderedset_insertObject_atIndex_ unguarded
  use strict arg o, args
  x = self~notNil(args, 1, "-[__NSOrderedSetM insertObject:atIndex:]"); i = self~convert(args[2], "ulong"); if i > o~data~items then self~throwNew("NSRangeException", "*** -[__NSOrderedSetM insertObject:atIndex:]: index" i "beyond bounds")
  if self~whereIs(o, x) > 0 then return self~void
  self~keep(x); p = .nil; if i > 0 then p = i; o~data~insert(x, p); return self~changed(o)

/* ---- NSUserDefaults: empty at the start, gone at the end ---- */
::method xc_nsuserdefaults_standardUserDefaults unguarded
  use strict arg c, args
  if \self~singles~hasIndex("NSUserDefaults") then self~note("DEFAULTS", "NSUserDefaults begins empty in every run here and is not kept")
  return self~single("NSUserDefaults", .OcTable~new(self))
::method kept private unguarded
  use strict arg o, key
  i = o~data~at(key); if i = 0 then return .nil; return o~data~values[i]
::method xi_nsuserdefaults_objectForKey_ unguarded
  use strict arg o, args
  return .OcV~new("@", self~kept(o, args[1]~v))
::method keptAs private unguarded
  use strict arg o, key, cls
  v = self~kept(o, key); if \self~kindOf(v, cls) then v = .nil; return .OcV~new("@" || cls, v)
::method xi_nsuserdefaults_arrayForKey_ unguarded
  use strict arg o, args
  return self~keptAs(o, args[1]~v, "NSArray")
::method xi_nsuserdefaults_dictionaryForKey_ unguarded
  use strict arg o, args
  return self~keptAs(o, args[1]~v, "NSDictionary")
::method xi_nsuserdefaults_stringForKey_ unguarded
  use strict arg o, args
  v = self~kept(o, args[1]~v); if self~boxed(v) then return self~ns(self~plain(v)); return self~keptAs(o, args[1]~v, "NSString")
::method keptNumber private unguarded
  use strict arg o, key, sel, t
  v = self~kept(o, key); if self~boxed(v) | self~kindOf(v, "NSString") then return self~send(.OcV~new("@", v), sel, .array~new)
  return .OcV~new(t, 0)
::method xi_nsuserdefaults_integerForKey_ unguarded
  use strict arg o, args
  return self~keptNumber(o, args[1]~v, "integerValue", "long")
::method xi_nsuserdefaults_doubleForKey_ unguarded
  use strict arg o, args
  return self~keptNumber(o, args[1]~v, "doubleValue", "double")
::method xi_nsuserdefaults_floatForKey_ unguarded
  use strict arg o, args
  return self~keptNumber(o, args[1]~v, "floatValue", "float")
::method xi_nsuserdefaults_boolForKey_ unguarded
  use strict arg o, args
  return self~keptNumber(o, args[1]~v, "boolValue", "bool")
::method xi_nsuserdefaults_setObject_forKey_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~xi_nsuserdefaults_removeObjectForKey_(o, .array~of(args[2]))
  ok = .false; do c over .array~of("NSString", "NSNumber", "NSArray", "NSDictionary", "NSData", "NSDate"); if self~kindOf(args[1]~v, c) then ok = .true; end
  if \ok then self~throwNew("NSInvalidArgumentException", "Attempt to insert non-property list object" self~plain(args[1]~v) "for key" self~plain(args[2]~v))
  self~tablePut(o, args[2]~v, args[1]~v); return self~void
::method xi_nsuserdefaults_removeObjectForKey_ unguarded
  use strict arg o, args
  i = o~data~at(args[1]~v); if i > 0 then do; k = o~data~keys[i]; v = o~data~values[i]; o~data~delete(i); self~drop(k); self~drop(v); end; return self~void
::method putNumber private unguarded
  use strict arg o, args, t
  return self~xi_nsuserdefaults_setObject_forKey_(o, .array~of(self~numberOf(t, self~convert(args[1], t)), args[2]))
::method xi_nsuserdefaults_setInteger_forKey_ unguarded
  use strict arg o, args
  return self~putNumber(o, args, "long")
::method xi_nsuserdefaults_setDouble_forKey_ unguarded
  use strict arg o, args
  return self~putNumber(o, args, "double")
::method xi_nsuserdefaults_setFloat_forKey_ unguarded
  use strict arg o, args
  return self~putNumber(o, args, "float")
::method xi_nsuserdefaults_setBool_forKey_ unguarded
  use strict arg o, args
  return self~putNumber(o, args, "bool")
::method xi_nsuserdefaults_synchronize unguarded
  use strict arg o, args
  return self~bool(.true)
::method xi_nsuserdefaults_registerDefaults_ unguarded
  use strict arg o, args
  t = args[1]~v~data; do i = 1 to t~keys~items; if o~data~at(t~keys[i]) = 0 then self~tablePut(o, t~keys[i], t~values[i]); end; return self~void

/* ---- NSUUID, NSProcessInfo ---- */
::method uuidText private unguarded
  h = ""; do 32; h = h || "0123456789ABCDEF"~subchar(self~chance(2147483647) % 7 // 16 + 1); end
  h = h~overlay("4", 13)~overlay("89AB"~subchar(self~chance(4) + 1), 17); return h~left(8) || "-" || h~substr(9, 4) || "-" || h~substr(13, 4) || "-" || h~substr(17, 4) || "-" || h~substr(21)
::method xc_nsuuid_UUID unguarded
  use strict arg c, args
  o = self~boxFor("NSUUID"); o~data["text"] = self~uuidText; return .OcV~new("@NSUUID", o)
::method xi_nsuuid_init unguarded
  use strict arg o, args
  self~boxFor("NSUUID", o); o~data["text"] = self~uuidText; return .OcV~new("@NSUUID", o)
::method xi_nsuuid_initWithUUIDString_ unguarded
  use strict arg o, args
  s = self~text(args[1]~v); if s == .nil then return .OcV~new("@NSUUID", .nil)
  if s~length \= 36 | s~translate("0"~copies(22), "123456789abcdefABCDEF0") \== "00000000-0000-0000-0000-000000000000" then return .OcV~new("@NSUUID", .nil)
  self~boxFor("NSUUID", o); o~data["text"] = s~upper; return .OcV~new("@NSUUID", o)
::method xi_nsuuid_UUIDString unguarded
  use strict arg o, args
  return self~ns(o~data["text"])
::method xi_nsuuid_description unguarded
  use strict arg o, args
  return self~ns(o~data["text"])
::method xi_nsuuid_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["text"]~left(8)~x2d)
::method xi_nsuuid_isEqual_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSUUID") then return self~bool(.false); return self~bool(o~data["text"] == args[1]~v~data["text"])
::method xc_nsprocessinfo_processInfo unguarded
  use strict arg c, args
  return self~single("NSProcessInfo")
::method xi_nsprocessinfo_arguments unguarded
  use strict arg o, args
  return self~textsOf(.array~of("program"))
::method xi_nsprocessinfo_processName unguarded
  use strict arg o, args
  return self~ns("program")
::method xi_nsprocessinfo_processIdentifier unguarded
  use strict arg o, args
  return .OcV~new("int", 1)
::method xi_nsprocessinfo_environment unguarded
  use strict arg o, args
  d = self~create("NSDictionary"); d~data = .OcTable~new(self); return .OcV~new("@NSDictionary", self~fresh(d))
::method xi_nsprocessinfo_globallyUniqueString unguarded
  use strict arg o, args
  return self~ns(self~uuidText)
::method xi_nsprocessinfo_systemUptime unguarded
  use strict arg o, args
  self~clockNote; return .OcV~new("double", .OcFloat~round(1000 + self~clockRead / 1000000000))

/* ---- NSNumberFormatter ---- */
::method xi_nsnumberformatter_init unguarded
  use strict arg o, args
  self~boxFor("NSNumberFormatter", o); o~data["style"] = 0; return .OcV~new("@NSNumberFormatter", o)
::method xi_nsnumberformatter_setNumberStyle_ unguarded
  use strict arg o, args
  if wordpos(args[1]~v, "0 1 2 3") = 0 then self~refuse("NOT_HERE", "that style of NSNumberFormatter"); o~data["style"] = args[1]~v; return self~void
::method xi_nsnumberformatter_numberStyle unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["style"])
::method xi_nsnumberformatter_setMinimumFractionDigits_ unguarded
  use strict arg o, args
  o~data["min"] = args[1]~v; return self~void
::method xi_nsnumberformatter_setMaximumFractionDigits_ unguarded
  use strict arg o, args
  o~data["max"] = args[1]~v; return self~void
::method xi_nsnumberformatter_setUsesGroupingSeparator_ unguarded
  use strict arg o, args
  o~data["group"] = self~truth(args[1]); return self~void
::method xi_nsnumberformatter_numberFromString_ unguarded
  use strict arg o, args
  s = self~text(args[1]~v); if s == .nil then return .OcV~new("@NSNumber", .nil)
  s = s~strip; if o~data["style"] = 1 then s = s~changeStr(",", "")
  if \s~datatype("N") | s~pos(" ") > 0 | "+."~pos(s~left(1)) > 0 & s~left(1) == "+" then return .OcV~new("@NSNumber", .nil)
  if s~datatype("W") & s~pos(".") = 0 & s~upper~pos("E") = 0 then return self~numberOf("long", s + 0)
  return self~numberOf("double", .OcFloat~round(s))
::method xi_nsnumberformatter_stringFromNumber_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSString", .nil)
  d = o~data; v = self~plain(args[1]~v); if self~boxed(args[1]~v) then v = args[1]~v~data~v
  max = 0; if d["style"] = 1 then max = 3; if d["style"] = 2 then do; max = 2; end; if d~hasIndex("max") then max = d["max"]; min = 0; if d["style"] = 2 then min = 2; if d~hasIndex("min") then min = d["min"]; if max < min then max = min
  if d["style"] = 3 then v = v * 100
  numeric digits 60; x = abs(v); y = x * 10 ** max; i = y % 1; r = y - i; if r > 0.5 | (r = 0.5 & i // 2 \= 0) then i = i + 1       /* half to even */
  t = (i / 10 ** max)~format(, max)~strip; parse var t w "." f; do while f~length > min & f~right(1) == "0"; f = f~left(f~length - 1); end
  group = d["style"] = 1 | d["style"] = 2; if d~hasIndex("width") then w = w~right(max(d["width"], w~length), "0"); if d~hasIndex("group") then group = d["group"]
  comma = ","; if d~hasIndex("comma") then comma = d["comma"]; point = "."; if d~hasIndex("point") then point = d["point"]
  if group then do; g = ""; do while w~length > 3; g = comma || w~right(3) || g; w = w~left(w~length - 3); end; w = w || g; end
  if f \== "" then w = w || point || f; if d["style"] = 2 then w = "$" || w; if v < 0 & i > 0 then w = "-" || w; if d["style"] = 3 then w = w || "%"; if d~hasIndex("before") then w = d["before"] || w; if d~hasIndex("after") then w = w || d["after"]
  return self~ns(w)

/* ---- NSDecimalNumber: 38 digits ---- */
::method decimal private unguarded
  use strict arg n
  numeric digits 38; o = self~boxFor("NSDecimalNumber"); n = n + 0; if n~pos("E") > 0 then n = n~format(, , 0)
  if n~pos(".") > 0 then n = n~strip("T", "0")~strip("T", "."); o~data["n"] = n; return .OcV~new("@NSDecimalNumber", o)
::method decOf private unguarded
  use strict arg o
  if o == .nil then self~throwNew("NSInvalidArgumentException", "NSDecimalNumber is given nil"); if self~boxed(o) then return .OcFloat~shortest(o~data~v); return o~data["n"]
::method xc_nsdecimalnumber_decimalNumberWithString_ unguarded
  use strict arg c, args
  s = self~needText(args, 1, "decimalNumberWithString:"); if \s~datatype("N") then self~refuse("FLOAT_RANGE", "NSDecimalNumber from" s "is not a number (NaN), which this interpreter does not have"); return self~decimal(s)
::method xi_nsdecimalnumber_initWithString_ unguarded
  use strict arg o, args
  v = self~xc_nsdecimalnumber_decimalNumberWithString_(.nil, args)~v; self~boxFor("NSDecimalNumber", o); o~data["n"] = v~data["n"]; return .OcV~new("@NSDecimalNumber", o)
::method xc_nsdecimalnumber_zero unguarded
  use strict arg c, args
  return self~decimal(0)
::method xc_nsdecimalnumber_one unguarded
  use strict arg c, args
  return self~decimal(1)
::method xi_nsdecimalnumber_decimalNumberByAdding_ unguarded
  use strict arg o, args
  numeric digits 38; return self~decimal(o~data["n"] + self~decOf(args[1]~v))
::method xi_nsdecimalnumber_decimalNumberBySubtracting_ unguarded
  use strict arg o, args
  numeric digits 38; return self~decimal(o~data["n"] - self~decOf(args[1]~v))
::method xi_nsdecimalnumber_decimalNumberByMultiplyingBy_ unguarded
  use strict arg o, args
  numeric digits 38; return self~decimal(o~data["n"] * self~decOf(args[1]~v))
::method xi_nsdecimalnumber_decimalNumberByDividingBy_ unguarded
  use strict arg o, args
  numeric digits 38; n = self~decOf(args[1]~v); if n = 0 then self~throwNew("NSDecimalNumberDivideByZeroException", "NSDecimalNumber divide by zero exception"); return self~decimal(o~data["n"] / n)
::method xi_nsdecimalnumber_compare_ unguarded
  use strict arg o, args
  numeric digits 38; return .OcV~new("long", (o~data["n"] - self~decOf(args[1]~v))~sign)
::method xi_nsdecimalnumber_isEqualToNumber_ unguarded
  use strict arg o, args
  numeric digits 38; return self~bool(o~data["n"] = self~decOf(args[1]~v))
::method xi_nsdecimalnumber_isEqual_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSNumber") then return self~bool(.false); return self~xi_nsdecimalnumber_isEqualToNumber_(o, args)
::method xi_nsdecimalnumber_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", abs(o~data["n"] % 1) // 4294967296)
::method xi_nsdecimalnumber_stringValue unguarded
  use strict arg o, args
  return self~ns(o~data["n"])
::method xi_nsdecimalnumber_description unguarded
  use strict arg o, args
  return self~ns(o~data["n"])
::method xi_nsdecimalnumber_doubleValue unguarded
  use strict arg o, args
  return .OcV~new("double", .OcFloat~round(o~data["n"]))
::method xi_nsdecimalnumber_floatValue unguarded
  use strict arg o, args
  return .OcV~new("float", .OcFloat~round(o~data["n"], 24))
::method xi_nsdecimalnumber_intValue unguarded
  use strict arg o, args
  return .OcV~new("int", self~wrap(o~data["n"] % 1, "int"))
::method xi_nsdecimalnumber_integerValue unguarded
  use strict arg o, args
  return .OcV~new("long", self~wrap(o~data["n"] % 1, "long"))
::method xi_nsdecimalnumber_copy unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return .OcV~new("@NSDecimalNumber", o)

/* ---- NSJSONSerialization ---- */
::method xc_nsjsonserialization_isValidJSONObject_ unguarded
  use strict arg c, args
  o = args[1]~v; if \(self~kindOf(o, "NSArray") | self~kindOf(o, "NSDictionary")) then return self~bool(.false); return self~bool(self~jsonBad(o) == "")
::method jsonBad private unguarded                /* what in it JSON has not, or "" */
  use strict arg o
  if self~boxed(o) then do; w = .OcFloat~named(o~data~v); if w \== "" then return "Invalid number value (" || word("infinite NaN", (w == "nan") + 1) || ") in JSON write"; end
  if self~isText(o) | self~boxed(o) | self~kindOf(o, "NSNull") | self~kindOf(o, "NSNumber") then return ""
  if self~kindOf(o, "NSArray") then do; do x over o~data; b = self~jsonBad(x); if b \== "" then return b; end; return ""; end
  if self~kindOf(o, "NSDictionary") then do; do k over o~data~keys; if \self~isText(k) then return "Invalid (non-string) key in JSON dictionary"; end; do x over o~data~values; b = self~jsonBad(x); if b \== "" then return b; end; return ""; end
  return "Invalid type in JSON write (" || self~shownName(o) || ")"
::method jsonText private unguarded
  expose slashes
  use strict arg s
  s = s~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0a"x, "\n")~changeStr("0d"x, "\r")~changeStr("09"x, "\t")~changeStr("08"x, "\b")~changeStr("0c"x, "\f"); if \slashes then s = s~changeStr("/", "\/")
  do i = 0 to 31; c = i~d2c; if s~pos(c) > 0 then s = s~changeStr(c, "\u00" || i~d2x(2)~lower); end
  return '"' || s || '"'
::method jsonOut private unguarded
  use strict arg o, pretty, sorted, depth
  if self~isText(o) then return self~jsonText(o~data~string)
  if self~kindOf(o, "NSNull") then return "null"
  if self~boxed(o) then do; if o~data~t == "bool" then return word("false true", o~data~v + 1)
    if o~data~t \== "double" & o~data~t \== "float" then return self~plain(o)
    x = .OcFloat~general(o~data~v, 17); if x \== .OcFloat~general(o~data~v, 16) then self~note("JSON_DOUBLE", "a double goes into JSON with 17 digits:" x || ". It is the same number when it is read again"); return x; end
  if self~kindOf(o, "NSNumber") then return self~plain(o)
  l = .array~new; open = "["; shut = "]"
  if self~kindOf(o, "NSArray") then do x over o~data; l~append(self~jsonOut(x, pretty, sorted, depth + 1)); end
  else do
    open = "{"; shut = "}"; order = .array~new; do i = 1 to o~data~keys~items; order~append(o~data~keys[i]~data~string || "00"x || i); end
    if sorted then order~sort; else if order~items > 1 then self~note("NO_ORDER", "an NSDictionary has no order: in the JSON its keys come here in the order they were put in, elsewhere they may not")
    do k over order; parse var k n "00"x i; sep = ":"; if pretty then sep = " : "; l~append(self~jsonText(n) || sep || self~jsonOut(o~data~values[i], pretty, sorted, depth + 1)); end
  end
  if \pretty then return open || l~toString("L", ",") || shut
  if l~items = 0 then return open || "0a0a"x || "  "~copies(depth) || shut
  p = "0a"x || "  "~copies(depth + 1); return open || p || l~toString("L", "," || p) || "0a"x || "  "~copies(depth) || shut
::method xc_nsjsonserialization_dataWithJSONObject_options_error_ unguarded
  expose slashes
  use strict arg c, args
  o = args[1]~v; if o == .nil then self~throwNew("NSInvalidArgumentException", "*** +[NSJSONSerialization dataWithJSONObject:options:error:]: value parameter is nil")
  b = self~jsonBad(o); if \(self~kindOf(o, "NSArray") | self~kindOf(o, "NSDictionary")) then if args[2]~v % 4 // 2 = 0 then b = "Invalid top-level type in JSON write"
  if b \== "" then self~throwNew("NSInvalidArgumentException", "***" b)
  opt = args[2]~v; slashes = opt % 8 // 2 = 1; return self~dataOf(self~jsonOut(o, opt // 2 = 1, opt % 2 // 2 = 1, 0))
::method xc_nsjsonserialization_JSONObjectWithData_options_error_ unguarded
  expose js jp jm jl
  use strict arg c, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "data parameter is nil")
  js = args[1]~v~data~string; if self~tooDeep(js) then do; self~failed(args[3], "NSCocoaErrorDomain", 3840, "Too many nested arrays or dictionaries."); return self~nilObject; end; jp = 1; jm = args[2]~v // 2 = 1; jl = args[2]~v % 2 // 2 = 1
  v = self~jsonIn; if v \== .nil then do; self~jsonSkip; if jp <= js~length then v = .nil; end
  if args[2]~v >= 8 then self~refuse("NOT_HERE", "NSJSONReadingJSON5Allowed and TopLevelDictionaryAssumed"); if v \== .nil & args[2]~v % 4 // 2 = 0 then if \(self~kindOf(v, "NSArray") | self~kindOf(v, "NSDictionary")) then v = .nil
  if v == .nil then do; self~failed(args[3], "NSCocoaErrorDomain", 3840, "The data couldn" || "e28099"x || "t be read because it isn" || "e28099"x || "t in the correct format."); return self~nilObject; end
  return .OcV~new("@", v)
::method tooDeep private unguarded                          /* Foundation reads 512 lists in each other and no more */
  use strict arg s
  if s~countStr("[") + s~countStr("{") <= 512 then return .false; n = 0; p = 1
  do forever
    p = s~verify('[]{}"', "M", p); if p = 0 then return .false; c = s~subchar(p); p = p + 1
    if c == '"' then do forever; q = s~verify('"\', "M", p); if q = 0 then return .false; p = q + 1; if s~subchar(q) == '"' then leave; p = p + 1; end
    else if "[{"~pos(c) > 0 then do; n = n + 1; if n > 512 then return .true; end; else n = n - 1
  end
::method jsonSkip private unguarded
  expose js jp
  p = js~verify(" " || "090a0d"x, "N", jp); if p = 0 then p = js~length + 1; jp = max(p, jp)
::method jsonIn private unguarded                 /* the object, or .nil when it is not JSON */
  expose js jp jm jl
  self~jsonSkip; c = js~substr(jp, 1)
  select
    when c == "{" then do
      cls = "NSDictionary"; if jm then cls = "NSMutableDictionary"; d = self~create(cls); d~data = .OcTable~new(self); self~fresh(d); jp = jp + 1; self~jsonSkip
      if js~substr(jp, 1) == "}" then do; jp = jp + 1; return d; end
      do forever
        self~jsonSkip; if js~substr(jp, 1) \== '"' then return .nil; k = self~jsonString; if k == .nil then return .nil
        self~jsonSkip; if js~substr(jp, 1) \== ":" then return .nil; jp = jp + 1; v = self~jsonIn; if v == .nil then return .nil
        self~tablePut(d, self~strObj(k), v); self~jsonSkip; c = js~substr(jp, 1); jp = jp + 1; if c == "}" then return d; if c \== "," then return .nil
      end
    end
    when c == "[" then do
      l = .array~new; cls = "NSArray"; if jm then cls = "NSMutableArray"; jp = jp + 1; self~jsonSkip
      if js~substr(jp, 1) == "]" then jp = jp + 1
      else do forever; v = self~jsonIn; if v == .nil then return .nil; l~append(v); self~jsonSkip; c = js~substr(jp, 1); jp = jp + 1; if c == "]" then leave; if c \== "," then return .nil; end
      return self~arrayOf(l, cls)~v
    end
    when c == '"' then do; s = self~jsonString; if s == .nil then return .nil; if jl then return self~str(s, "NSMutableString")~v; return self~strObj(s); end
    when js~substr(jp, 4) == "true" then do; jp = jp + 4; return self~numberOf("bool", 1)~v; end
    when js~substr(jp, 5) == "false" then do; jp = jp + 5; return self~numberOf("bool", 0)~v; end
    when js~substr(jp, 4) == "null" then do; jp = jp + 4; return self~xc_nsnull_null(.nil, .nil)~v; end
    otherwise do
      e = js~verify("-+0123456789.eE", "N", jp); if e = 0 then e = js~length + 1; t = js~substr(jp, e - jp); jp = e
      if \t~datatype("N") | t~pos(" ") > 0 | t~left(1) == "+" | t~left(1) == "." | t~right(1) == "." then return .nil
      u = t~strip("L", "-"); if u~length > 1 & u~left(1) == "0" & u~substr(2, 1)~datatype("W") then return .nil
      if t~datatype("W") & t~verify("-0123456789") = 0 then do
        numeric digits 60; if u~length < 40 then do; k = t + 0; if k >= -(2 ** 63) & k < 2 ** 63 then return self~numberOf("long", k)~v; if k > 0 & k < 2 ** 64 then return self~numberOf("ulong", k)~v; end
        self~note("JSON_NUMBER", "a whole number in JSON of more than 64 bits is read as a double here; Foundation may keep more of its digits")
      end
      k = .OcFloat~round(t); if k == "INF" | k == "-INF" then return .nil; return self~numberOf("double", k)~v
    end
  end
::method jsonString private unguarded
  expose js jp
  jp = jp + 1; r = .mutableBuffer~new
  do forever
    e = js~verify('"\', "M", jp); if e = 0 then return .nil
    x = js~substr(jp, e - jp); if x~verify(xrange("00"x, "1f"x), "M") > 0 then return .nil; r~append(x); jp = e + 1
    if js~subchar(e) == '"' then return r~string
    c = js~substr(jp, 1); jp = jp + 1
    if c == "u" then do
      h = js~substr(jp, 4); if \h~datatype("X") | h~pos(" ") > 0 then return .nil; jp = jp + 4; n = h~x2d
      if n >= 55296 & n < 57344 then do                                     /* half of a character needs its other half */
        m = js~substr(jp + 2, 4); if n >= 56320 | js~substr(jp, 2) \== "\u" | \m~datatype("X") | m~pos(" ") > 0 then return .nil; if m~x2d < 56320 | m~x2d > 57343 then return .nil
      end
      if n >= 55296 & n < 56320 & js~substr(jp, 2) == "\u" then do; m = js~substr(jp + 2, 4); if m~datatype("X") then do; n = 65536 + (n - 55296) * 1024 + m~x2d - 56320; jp = jp + 6; end; end
      select
        when n < 128 then r~append(n~d2c)
        when n < 2048 then r~append((192 + n % 64)~d2c, (128 + n // 64)~d2c)
        when n < 65536 then r~append((224 + n % 4096)~d2c, (128 + n % 64 // 64)~d2c, (128 + n // 64)~d2c)
        otherwise r~append((240 + n % 262144)~d2c, (128 + n % 4096 // 64)~d2c, (128 + n % 64 // 64)~d2c, (128 + n // 64)~d2c)
      end
      iterate
    end
    i = '"\/bfnrt'~pos(c); if i = 0 | c == "" then return .nil; r~append(('"\/' || "080c0a0d09"x)~subchar(i))
  end

/* ---- NSScanner ---- */
::method xc_nsscanner_scannerWithString_ unguarded
  use strict arg c, args
  o = self~create("NSScanner"); self~fresh(o); return self~xi_nsscanner_initWithString_(o, args)
::method xi_nsscanner_initWithString_ unguarded
  use strict arg o, args
  self~boxFor("NSScanner", o); o~data["text"] = self~plainText(self~needText(args, 1, "NSScanner")); o~data["at"] = 1; o~data["skip"] = " " || "090a0b0c0d"x; return .OcV~new("@NSScanner", o)
::method skipOn private unguarded
  use strict arg o
  d = o~data; if d["skip"] == "" then return d["at"]; p = d["text"]~verify(d["skip"], "N", d["at"]); if p = 0 then p = d["text"]~length + 1; return max(p, d["at"])
::method scannedNumber private unguarded
  use strict arg o, p, t
  at = self~skipOn(o); s = o~data["text"]~substr(at)
  if self~whole(t) then r = self~numberAt(s); else r = self~realAt(s)
  if r[1] == "" | s~left(1) == " " then return self~bool(.false)
  o~data["at"] = at + r[2]; v = r[1]
  if self~whole(t) then do; l = .OcInt~range(t); v = min(max(v, l[1]), l[2]); end; else if t == "float" then v = .OcFloat~round(v, 24); else v = .OcFloat~round(v)
  self~answerAt(p, .OcV~new(t, v)); return self~bool(.true)
::method xi_nsscanner_scanInt_ unguarded
  use strict arg o, args
  return self~scannedNumber(o, args[1], "int")
::method xi_nsscanner_scanInteger_ unguarded
  use strict arg o, args
  return self~scannedNumber(o, args[1], "long")
::method xi_nsscanner_scanLongLong_ unguarded
  use strict arg o, args
  return self~scannedNumber(o, args[1], "long")
::method xi_nsscanner_scanDouble_ unguarded
  use strict arg o, args
  return self~scannedNumber(o, args[1], "double")
::method xi_nsscanner_scanFloat_ unguarded
  use strict arg o, args
  return self~scannedNumber(o, args[1], "float")
::method xi_nsscanner_scanHexInt_ unguarded
  use strict arg o, args
  at = self~skipOn(o); r = self~numberAt(o~data["text"]~substr(at), 16); if r[1] == "" then return self~bool(.false); o~data["at"] = at + r[2]; self~answerAt(args[1], .OcV~new("uint", min(r[1], 4294967295))); return self~bool(.true)
::method took private unguarded
  use strict arg o, from, to, p
  if to <= from then return self~bool(.false)
  o~data["at"] = to; self~answerAt(p, self~ns(o~data["text"]~substr(from, to - from))); return self~bool(.true)
::method xi_nsscanner_scanString_intoString_ unguarded
  use strict arg o, args
  f = self~needText(args, 1, "scanString:"); at = self~skipOn(o); if o~data["text"]~substr(at, f~length)~lower \== f~lower then return self~bool(.false); return self~took(o, at, at + f~length, args[2])
::method xi_nsscanner_scanUpToString_intoString_ unguarded
  use strict arg o, args
  at = self~skipOn(o); p = o~data["text"]~lower~pos(self~needText(args, 1, "scanUpToString:")~lower, at); if p = 0 then p = o~data["text"]~length + 1; return self~took(o, at, p, args[2])
::method scannedSet private unguarded
  use strict arg o, set, how, p
  at = self~skipOn(o); s = o~data["text"]; e = 0; if set \== "" then e = s~verify(set, how, at); else if how == "N" then e = at; if e = 0 then e = s~length + 1; return self~took(o, at, max(e, at), p)
::method xi_nsscanner_scanCharactersFromSet_intoString_ unguarded
  use strict arg o, args
  return self~scannedSet(o, args[1]~v~data, "N", args[2])
::method xi_nsscanner_scanUpToCharactersFromSet_intoString_ unguarded
  use strict arg o, args
  return self~scannedSet(o, args[1]~v~data, "M", args[2])
::method xi_nsscanner_isAtEnd unguarded
  use strict arg o, args
  return self~bool(self~skipOn(o) > o~data["text"]~length)
::method xi_nsscanner_scanLocation unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["at"] - 1)
::method xi_nsscanner_setScanLocation_ unguarded
  use strict arg o, args
  if args[1]~v > o~data["text"]~length then self~throwNew("NSRangeException", "*** -[NSConcreteScanner setScanLocation:]: Range or index out of bounds"); o~data["at"] = args[1]~v + 1; return self~void
::method xi_nsscanner_string unguarded
  use strict arg o, args
  return self~ns(o~data["text"])
::method xi_nsscanner_setCharactersToBeSkipped_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then o~data["skip"] = ""; else o~data["skip"] = args[1]~v~data; return self~void

/* ---- NSRegularExpression ---- */
::method pattern private unguarded                /* a compiled pattern, or a refusal */
  use strict arg p, fold = .false, lines = .false, dotAll = .false
  signal on syntax name no
  return .OcRegex~new(p, fold, lines, dotAll)
no: self~patternBad(condition("O"))
::method patternBad private unguarded
  use strict arg c
  m = ""; if c~additional~isA(.array) then if c~additional~items > 0 then m = c~additional[1]~string
  if m~startsWith("OCREGEX_LACK ") then self~refuse("NOT_HERE", "a regular expression:" m~substr(14))
  if m~startsWith("OCREGEX ") then self~throwNew("NSInvalidArgumentException", "Can" || "'" || "t do regex matching, reason: (Can" || "'" || "t open pattern U_REGEX_RULE_SYNTAX:" m~substr(9) || ")")
  raise propagate
::method xc_nsregularexpression_regularExpressionWithPattern_options_error_ unguarded
  use strict arg c, args
  o = self~create("NSRegularExpression"); self~fresh(o); return self~xi_nsregularexpression_initWithPattern_options_error_(o, args)
::method xi_nsregularexpression_initWithPattern_options_error_ unguarded
  use strict arg o, args
  p = self~needText(args, 1, "NSRegularExpression"); opt = args[2]~v; self~boxFor("NSRegularExpression", o); o~data["pattern"] = p
  q = self~plainText(p); if opt % 4 // 2 = 1 then q = .OcRegex~literally(q); if opt % 2 // 2 = 1 then if opt % 4 // 2 = 0 then q = self~uncommented(q)
  if opt % 64 // 2 = 1 then self~refuse("NOT_HERE", "NSRegularExpressionUseUnicodeWordBoundaries")
  signal on syntax name no
  if q == "" then raise syntax 98.900 array("OCREGEX nothing in it"); o~data["r"] = .OcRegex~new(q, opt // 2 = 1, opt % 16 // 2 = 1, opt % 8 // 2 = 1, opt % 32 // 2 = 1); return .OcV~new("@NSRegularExpression", o)
no: c = condition("O"); m = ""; if c~additional~isA(.array) then if c~additional~items > 0 then m = c~additional[1]~string
  if m~startsWith("OCREGEX ") then do
    self~note("PATTERN", "the pattern" self~plainText(p) "has" m~substr(9)); self~failed(args[3], "NSCocoaErrorDomain", 2048, "The value " || "e2809c"x || self~plainText(p) || "e2809d"x || " is invalid."); return .OcV~new("@NSRegularExpression", .nil)
  end
  self~patternBad(c)
::method matched private unguarded
  use strict arg o, args, most
  s = self~plainText(self~needText(args, 1, "NSRegularExpression")); r = self~rangeIn(args[3], s~length, "NSRegularExpression")
  how = self~convert(args[2], "ulong"); o~data["r"]~look(how % 4 // 2 = 1, how % 16 // 2 = 1, how % 8 // 2 = 1)
  signal on syntax name no
  return o~data["r"]~all(s, r[1] + 1, r[1] + r[2], most)
no: self~patternBad(condition("O"))
::method resultOf private unguarded
  use strict arg m, by
  o = self~boxFor("NSTextCheckingResult"); o~data["m"] = m; o~data["r"] = by~data["r"]; self~put2(o, "re", by); return o
::method xi_nsregularexpression_matchesInString_options_range_ unguarded
  use strict arg o, args
  l = .array~new; do m over self~matched(o, args, 0); l~append(self~resultOf(m, o)); end; return self~arrayOf(l)
::method xi_nsregularexpression_firstMatchInString_options_range_ unguarded
  use strict arg o, args
  l = self~matched(o, args, 1); if l~items = 0 then return .OcV~new("@NSTextCheckingResult", .nil); return .OcV~new("@NSTextCheckingResult", self~resultOf(l[1], o))
::method xi_nsregularexpression_numberOfMatchesInString_options_range_ unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~matched(o, args, 0)~items)
::method spanOf private unguarded
  use strict arg x
  if x == .nil then return self~range2(9223372036854775807, 0); return self~range2(x[1] - 1, x[2])
::method xi_nsregularexpression_rangeOfFirstMatchInString_options_range_ unguarded
  use strict arg o, args
  l = self~matched(o, args, 1); if l~items = 0 then return self~spanOf(.nil); return self~spanOf(l[1][1])
::method xi_nsregularexpression_enumerateMatchesInString_options_range_usingBlock_ unguarded
  use strict arg o, args
  stop = self~blockStop; do m over self~matched(o, args, 0); self~callBlock(args[4]~v, .array~of(.OcV~new("@", self~resultOf(m, o)), .OcV~new("ulong", 0), self~stopArg(stop))); if stop~v \= 0 then return self~void; end
  if self~convert(args[2], "ulong") % 2 // 2 = 1 then self~callBlock(args[4]~v, .array~of(.OcV~new("@NSTextCheckingResult", .nil), .OcV~new("ulong", 2), self~stopArg(stop))); return self~void
::method xi_nsregularexpression_stringByReplacingMatchesInString_options_range_withTemplate_ unguarded
  use strict arg o, args
  s = self~plainText(self~needText(args, 1, "NSRegularExpression")); r = self~rangeIn(args[3], s~length, "NSRegularExpression"); t = self~needText(args, 4, "NSRegularExpression")
  how = self~convert(args[2], "ulong"); o~data["r"]~look(how % 4 // 2 = 1, how % 16 // 2 = 1, how % 8 // 2 = 1)
  signal on syntax name no
  x = o~data["r"]~replace(s, r[1] + 1, r[1] + r[2], t); signal off syntax; return self~ns(x[1])
no: self~patternBad(condition("O"))
::method xi_nsregularexpression_pattern unguarded
  use strict arg o, args
  return self~ns(o~data["pattern"])
::method xi_nsregularexpression_numberOfCaptureGroups unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["r"]~groups)
::method xi_nstextcheckingresult_range unguarded
  use strict arg o, args
  return self~spanOf(o~data["m"][1])
::method xi_nstextcheckingresult_numberOfRanges unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["m"]~items)
::method xi_nstextcheckingresult_rangeAtIndex_ unguarded
  use strict arg o, args
  i = self~convert(args[1], "ulong"); if i >= o~data["m"]~items then self~throwNew("NSRangeException", "*** -[NSSimpleRegularExpressionCheckingResult rangeAtIndex:]: index" i "beyond bounds"); return self~spanOf(o~data["m"][i + 1])

/* ---- dates in words ---- */
::method zone private unguarded
  use strict arg secs
  o = self~boxFor("NSTimeZone"); o~data["secs"] = secs; return .OcV~new("@NSTimeZone", o)
::method xc_nstimezone_timeZoneForSecondsFromGMT_ unguarded
  use strict arg c, args
  n = self~convert(args[1], "long"); if abs(n) > 64800 then return .OcV~new("@NSTimeZone", .nil); return self~zone(n)
::method xc_nstimezone_timeZoneWithName_ unguarded
  use strict arg c, args
  n = self~needText(args, 1, "timeZoneWithName:"); if wordpos(n, "GMT UTC Etc/UTC Etc/GMT") > 0 then return self~zone(0); self~refuse("NOT_HERE", "the time zone" n || ": only GMT and seconds from it")
::method xc_nstimezone_timeZoneWithAbbreviation_ unguarded
  use strict arg c, args
  return self~xc_nstimezone_timeZoneWithName_(c, args)
::method xc_nstimezone_localTimeZone unguarded
  use strict arg c, args
  self~note("TIME_ZONE", "the local time zone is GMT here"); return self~zone(0)
::method xc_nstimezone_systemTimeZone unguarded
  use strict arg c, args
  return self~xc_nstimezone_localTimeZone(c, args)
::method xc_nstimezone_defaultTimeZone unguarded
  use strict arg c, args
  return self~xc_nstimezone_localTimeZone(c, args)
::method xi_nstimezone_secondsFromGMT unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["secs"])
::method zoneName private unguarded
  use strict arg n
  if n = 0 then return "GMT"; s = "+"; if n < 0 then s = "-"; n = abs(n) % 60; return "GMT" || s || (n % 60)~right(2, 0) || (n // 60)~right(2, 0)
::method xi_nstimezone_name unguarded
  use strict arg o, args
  return self~ns(self~zoneName(o~data["secs"]))
::method xi_nstimezone_abbreviation unguarded
  use strict arg o, args
  return self~ns(self~zoneName(o~data["secs"]))
::method xc_nslocale_currentLocale unguarded
  use strict arg c, args
  o = self~boxFor("NSLocale"); o~data["id"] = "en_US"; return .OcV~new("@NSLocale", o)
::method xc_nslocale_systemLocale unguarded
  use strict arg c, args
  return self~xc_nslocale_currentLocale(c, args)
::method xc_nslocale_localeWithLocaleIdentifier_ unguarded
  use strict arg c, args
  o = self~create("NSLocale"); self~fresh(o); return self~xi_nslocale_initWithLocaleIdentifier_(o, args)
::method xi_nslocale_initWithLocaleIdentifier_ unguarded
  use strict arg o, args
  s = self~needText(args, 1, "NSLocale"); if \s~startsWith("en") then self~refuse("NOT_HERE", "the locale" s || ": only English"); self~boxFor("NSLocale", o); o~data["id"] = s; return .OcV~new("@NSLocale", o)
::method xi_nslocale_localeIdentifier unguarded
  use strict arg o, args
  return self~ns(o~data["id"])
::method dayOf private unguarded                  /* days since 1970 to year, month, day */
  use strict arg z
  z = z + 719468; era = z % 146097; if z < 0 & z // 146097 \= 0 then era = era - 1; doe = z - era * 146097
  yoe = (doe - doe % 1460 + doe % 36524 - doe % 146096) % 365; y = yoe + era * 400; doy = doe - (365 * yoe + yoe % 4 - yoe % 100); mp = (5 * doy + 2) % 153
  d = doy - (153 * mp + 2) % 5 + 1; m = mp + 3; if m > 12 then m = m - 12; if m <= 2 then y = y + 1; return .array~of(y, m, d)
::method daysTo private unguarded
  use strict arg y, m, d
  y = y + (m - 1) % 12; m = (m - 1) // 12 + 1; if m < 1 then do; m = m + 12; y = y - 1; end
  if m <= 2 then y = y - 1; era = y % 400; if y < 0 & y // 400 \= 0 then era = era - 1; yoe = y - era * 400; mp = m - 3; if m <= 2 then mp = m + 9
  return era * 146097 + yoe * 365 + yoe % 4 - yoe % 100 + (153 * mp + 2) % 5 + d - 1 - 719468
::method clockOf private unguarded                /* y m d h min s weekday(1 Sunday) milli */
  use strict arg secs, off
  numeric digits 40; t = secs + off; w = t % 1; if t < 0 & t \= w then w = w - 1; ms = ((t - w) * 1000) % 1; days = w % 86400; if w < 0 & w // 86400 \= 0 then days = days - 1
  s = w - days * 86400; a = self~dayOf(days); wd = (days + 4) // 7; if wd < 0 then wd = wd + 7; a~appendAll(.array~of(s % 3600, s // 3600 % 60, s // 60, wd + 1, ms)); return a
::method xi_nsdateformatter_init unguarded
  use strict arg o, args
  self~boxFor("NSDateFormatter", o); o~data["format"] = ""; return .OcV~new("@NSDateFormatter", o)
::method xi_nsdateformatter_setDateFormat_ unguarded
  use strict arg o, args
  o~data["format"] = self~needText(args, 1, "setDateFormat:"); return self~void
::method xi_nsdateformatter_dateFormat unguarded
  use strict arg o, args
  return self~ns(o~data["format"])
::method xi_nsdateformatter_setTimeZone_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then o~data~remove("off"); else o~data["off"] = args[1]~v~data["secs"]; return self~void
::method xi_nsdateformatter_setLocale_ unguarded
  use strict arg o, args
  self~localeFor(o, args[1]~v); return self~void
::method offsetOf private unguarded
  use strict arg o
  if o~data~hasIndex("off") then return o~data["off"]; self~note("TIME_ZONE", "no time zone is set: here it is GMT, elsewhere it is that of the machine"); return 0
::method fields private unguarded                 /* letters with their count, and "'" text */
  use strict arg f
  if f == "" then self~refuse("NOT_HERE", "an NSDateFormatter without dateFormat"); r = .array~new; i = 1
  do while i <= f~length
    c = f~subchar(i)
    if c == "'" then do
      if f~substr(i + 1, 1) == "'" then do; r~append(.array~of("'", "'")); i = i + 2; iterate; end
      e = f~pos("'", i + 1); if e = 0 then e = f~length + 1; r~append(.array~of("'", f~substr(i + 1, e - i - 1))); i = e + 1; iterate
    end
    if \c~datatype("M") then do; r~append(.array~of("'", c)); i = i + 1; iterate; end
    n = 1; do while f~substr(i + n, 1) == c; n = n + 1; end; if "yMdHhmsSaEZ"~pos(c) = 0 then self~refuse("NOT_HERE", "the letter" c "in a date format"); r~append(.array~of(c, n)); i = i + n
  end
  return r
::constant months "January February March April May June July August September October November December"
::constant weekDays "Sunday Monday Tuesday Wednesday Thursday Friday Saturday"
::method xi_nsdateformatter_stringFromDate_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSString", .nil)
  off = self~offsetOf(o); t = self~clockOf(args[1]~v~data~v, off); s = ""
  do x over self~fields(o~data["format"])
    c = x[1]; n = x[2]
    select case c
      when "'" then s = s || n
      when "y" then do; if n = 2 then s = s || (t[1] // 100)~right(2, 0); else s = s || t[1]~right(max(n, t[1]~length), 0); end
      when "M" then do; if n = 4 then s = s || self~months~word(t[2]); else if n = 3 then s = s || self~months~word(t[2])~left(3); else s = s || t[2]~right(max(n, t[2]~length), 0); end
      when "d" then s = s || t[3]~right(max(n, t[3]~length), 0)
      when "H" then s = s || t[4]~right(max(n, t[4]~length), 0)
      when "h" then do; h = (t[4] + 11) // 12 + 1; s = s || h~right(max(n, h~length), 0); end
      when "m" then s = s || t[5]~right(max(n, t[5]~length), 0)
      when "s" then s = s || t[6]~right(max(n, t[6]~length), 0)
      when "S" then s = s || (t[8]~right(3, 0) || "0"~copies(n))~left(n)
      when "a" then s = s || word("AM PM", (t[4] >= 12) + 1)
      when "E" then do; w = self~weekDays~word(t[7]); if n < 4 then w = w~left(3); s = s || w; end
      when "Z" then do; if n > 3 then self~refuse("NOT_HERE", "ZZZZ in a date format"); z = "+"; if off < 0 then z = "-"; s = s || z || (abs(off) % 3600)~right(2, 0) || (abs(off) // 3600 % 60)~right(2, 0); end
    end
  end
  return self~ns(s)
::method xi_nsdateformatter_dateFromString_ unguarded
  use strict arg o, args
  none = .OcV~new("@NSDate", .nil); s = self~text(args[1]~v); if s == .nil then return none
  off = self~offsetOf(o); y = 2000; mo = 1; d = 1; h = 0; mi = 0; sec = 0; ms = 0; pm = -1; p = 1; l = self~fields(o~data["format"])
  do i = 1 to l~items
    x = l[i]; c = x[1]; n = x[2]
    if c == "'" then do; if s~substr(p, n~length) \== n then return none; p = p + n~length; iterate; end
    if c == "a" then do; k = wordpos(s~substr(p, 2)~upper, "AM PM"); if k = 0 then return none; pm = k - 1; p = p + 2; iterate; end
    if (c == "M" & n > 2) | c == "E" then do
      names = self~months; if c == "E" then names = self~weekDays; k = 0
      do j = 1 to names~words; w = names~word(j); if n < 4 then w = w~left(3); if s~substr(p, w~length)~lower == w~lower then do; k = j; p = p + w~length; leave; end; end
      if k = 0 then return none; if c == "M" then mo = k; iterate
    end
    if c == "Z" then do; z = s~substr(p, 5); if s~substr(p, 1) == "Z" then do; off = 0; p = p + 1; iterate; end; if "+-"~pos(z~left(1)) = 0 | \z~substr(2)~datatype("W") then return none; off = z~substr(2, 2) * 3600 + z~substr(4, 2) * 60; if z~left(1) == "-" then off = -off; p = p + 5; iterate; end
    e = s~verify("0123456789", "N", p); if e = 0 then e = s~length + 1; k = e - p; if i < l~items then if l[i + 1][1] \== "'" then k = min(k, n); if k = 0 | p > s~length then return none
    v = s~substr(p, k) + 0; p = p + k
    select case c
      when "y" then do; y = v; if n = 2 & k = 2 then do; y = 2000 + v; if v > 46 then y = 1900 + v; end; end      /* from 80 years ago on */
      when "M" then mo = v; when "d" then d = v; when "H", "h" then h = v; when "m" then mi = v; when "s" then sec = v
      when "S" then ms = (v~right(k, 0) || "000")~left(3)
    end
  end
  if p <= s~length then return none
  if pm >= 0 then h = h // 12 + 12 * pm
  if mo < 1 | mo > 12 | d < 1 | h > 23 | mi > 59 | sec > 59 then return none
  last = self~daysTo(y, mo + 1, 1) - self~daysTo(y, mo, 1); if d > last then return none
  return self~dated(self~daysTo(y, mo, d) * 86400 + h * 3600 + mi * 60 + sec + ms / 1000 - off)
::method xc_nscalendar_currentCalendar unguarded
  use strict arg c, args
  return .OcV~new("@NSCalendar", self~boxFor("NSCalendar"))
::method xc_nscalendar_calendarWithIdentifier_ unguarded
  use strict arg c, args
  o = self~create("NSCalendar"); self~fresh(o); return self~xi_nscalendar_initWithCalendarIdentifier_(o, args)
::method xi_nscalendar_initWithCalendarIdentifier_ unguarded
  use strict arg o, args
  if self~text(args[1]~v) \== "gregorian" then self~refuse("NOT_HERE", "a calendar other than the Gregorian"); self~boxFor("NSCalendar", o); return .OcV~new("@NSCalendar", o)
::method xi_nscalendar_setTimeZone_ unguarded
  use strict arg o, args
  o~data["off"] = args[1]~v~data["secs"]; return self~void
::constant calUnits "4 year 8 month 16 day 32 hour 64 minute 128 second 512 weekday"
::method xi_nscalendar_components_fromDate_ unguarded
  use strict arg o, args
  t = self~clockOf(args[2]~v~data~v, self~offsetOf(o)); r = self~boxFor("NSDateComponents"); w = args[1]~v
  do i = 1 to 7; n = self~calUnits~word(2 * i - 1); if w % n // 2 = 1 then do; w = w - n; r~data[self~calUnits~word(2 * i)] = t[i]; end; end
  if w \= 0 then self~refuse("NOT_HERE", "the calendar unit" w); return .OcV~new("@NSDateComponents", r)
::method xi_nscalendar_timeZone unguarded
  use strict arg o, args
  return self~xc_nstimezone_timeZoneForSecondsFromGMT_(.nil, .array~of(.OcV~new("long", self~offsetOf(o))))
::method xi_nsstring_initWithFormat_arguments_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(self~format(self~needText(args, 1, "initWithFormat:arguments:"), self~ofRest(args[2], "initWithFormat:arguments:"), 1)); return .OcV~new("@NSString", o)
::method onBy private unguarded                /* seconds, later by so many years and months, on the same day or the last there is */
  use strict arg secs, off, years, months
  t = self~clockOf(secs, off); m = t[2] + months; y = t[1] + years
  last = self~daysTo(y, m + 1, 1) - self~daysTo(y, m, 1)
  return (self~daysTo(y, m, 1) + min(t[3], last) - 1) * 86400 + (secs + off - self~daysTo(t[1], t[2], t[3]) * 86400) - off
::method xi_nscalendar_dateByAddingComponents_toDate_options_ unguarded
  use strict arg o, args
  d = args[1]~v~data; g = .directory~new; do w over .array~of("year", "month", "day", "hour", "minute", "second"); g[w] = 0; if d~hasIndex(w) then g[w] = d[w]; end
  weeks = 0
  do w over d~allIndexes
    if g~hasIndex(w) | d[w]~isA(.OcObject) then iterate; if wordpos(w, "weekOfYear weekOfMonth week") > 0 then do; weeks = weeks + d[w]; iterate; end
    if d[w]~datatype("W") then if d[w] \= 0 then self~refuse("NOT_HERE", "adding" w "to a date")
  end
  g["day"] = g["day"] + weeks * 7; off = self~offsetOf(o); at = args[2]~v~data~v
  if g["year"] \= 0 then at = self~onBy(at, off, g["year"], 0)      /* the years first, then the months: a 29 February is a 28th in between */
  return self~dated(self~onBy(at, off, 0, g["month"]) + g["day"] * 86400 + g["hour"] * 3600 + g["minute"] * 60 + g["second"])
::method xi_nscalendar_dateByAddingUnit_value_toDate_options_ unguarded
  use strict arg o, args
  p = self~calUnits~wordpos(args[1]~v); if p = 0 | args[1]~v = 512 then self~refuse("NOT_HERE", "the calendar unit" args[1]~v)
  r = self~boxFor("NSDateComponents"); r~data[self~calUnits~word(p + 1)] = self~convert(args[2], "long")
  return self~xi_nscalendar_dateByAddingComponents_toDate_options_(o, .array~of(.OcV~new("@", r), args[3], args[4]))
::method xi_nscalendar_components_fromDate_toDate_options_ unguarded
  use strict arg o, args
  numeric digits 40; a = args[2]~v~data~v; b = args[3]~v~data~v; off = self~offsetOf(o); r = self~boxFor("NSDateComponents"); w = args[1]~v
  sign = 1; if b < a then sign = -1; at = a
  do i = 1 to 2; u = word("4 8", i); if w % u // 2 = 0 then iterate
    w = w - u; f = self~clockOf(at, off); t = self~clockOf(b, off); n = t[1] - f[1]; if i = 2 then n = n * 12 + t[2] - f[2]
    if i = 1 then next = self~onBy(at, off, n, 0); else next = self~onBy(at, off, 0, n)
    if (next - b) * sign > 0 then do; n = n - sign; if i = 1 then next = self~onBy(at, off, n, 0); else next = self~onBy(at, off, 0, n); end
    r~data[word("year month", i)] = n; at = next
  end
  left = (b - at) % 1
  do i = 1 to 4; u = word("16 32 64 128", i); if w % u // 2 = 0 then iterate; w = w - u; k = word("86400 3600 60 1", i); r~data[word("day hour minute second", i)] = left % k; left = left // k; end
  if w \= 0 then self~refuse("NOT_HERE", "the calendar unit" w "between dates"); return .OcV~new("@NSDateComponents", r)
::method xi_nscalendar_startOfDayForDate_ unguarded
  use strict arg o, args
  off = self~offsetOf(o); t = self~clockOf(args[1]~v~data~v, off); return self~dated(self~daysTo(t[1], t[2], t[3]) * 86400 - off)
::method xi_nscalendar_isDate_inSameDayAsDate_ unguarded
  use strict arg o, args
  off = self~offsetOf(o); a = self~clockOf(args[1]~v~data~v, off); b = self~clockOf(args[2]~v~data~v, off); return self~bool(a[1] = b[1] & a[2] = b[2] & a[3] = b[3])
::method xi_nscalendar_component_fromDate_ unguarded
  use strict arg o, args
  r = self~xi_nscalendar_components_fromDate_(o, args)~v~data; do x over r~allItems; return .OcV~new("long", x); end; return .OcV~new("long", 0)
::method xi_nscalendar_dateFromComponents_ unguarded
  use strict arg o, args
  d = args[1]~v~data; g = .directory~new; do w over .array~of("year", "month", "day", "hour", "minute", "second"); v = 0; if wordpos(w, "year month day") > 0 then v = 1; if d~hasIndex(w) then v = d[w]; g[w] = v; end
  return self~dated((self~daysTo(g["year"], g["month"], 1) + g["day"] - 1) * 86400 + g["hour"] * 3600 + g["minute"] * 60 + g["second"] - self~offsetOf(o))
::method xi_nsdatecomponents_init unguarded
  use strict arg o, args
  self~boxFor("NSDateComponents", o); return .OcV~new("@NSDateComponents", o)
::method partOf private unguarded
  use strict arg o, k
  if o~data~hasIndex(k) then return .OcV~new("long", o~data[k]); return .OcV~new("long", 9223372036854775807)
::method setPart private unguarded
  use strict arg o, k, args
  o~data[k] = self~convert(args[1], "long"); return self~void
::method xi_nsdatecomponents_year unguarded
  use strict arg o, args
  return self~partOf(o, "year")
::method xi_nsdatecomponents_month unguarded
  use strict arg o, args
  return self~partOf(o, "month")
::method xi_nsdatecomponents_day unguarded
  use strict arg o, args
  return self~partOf(o, "day")
::method xi_nsdatecomponents_hour unguarded
  use strict arg o, args
  return self~partOf(o, "hour")
::method xi_nsdatecomponents_minute unguarded
  use strict arg o, args
  return self~partOf(o, "minute")
::method xi_nsdatecomponents_second unguarded
  use strict arg o, args
  return self~partOf(o, "second")
::method xi_nsdatecomponents_weekday unguarded
  use strict arg o, args
  return self~partOf(o, "weekday")
::method xi_nsdatecomponents_setYear_ unguarded
  use strict arg o, args
  return self~setPart(o, "year", args)
::method xi_nsdatecomponents_setMonth_ unguarded
  use strict arg o, args
  return self~setPart(o, "month", args)
::method xi_nsdatecomponents_weekOfYear unguarded
  use strict arg o, args
  return self~partOf(o, "weekOfYear")
::method xi_nsdatecomponents_setWeekOfYear_ unguarded
  use strict arg o, args
  return self~setPart(o, "weekOfYear", args)
::method xi_nsdatecomponents_setDay_ unguarded
  use strict arg o, args
  return self~setPart(o, "day", args)
::method xi_nsdatecomponents_setHour_ unguarded
  use strict arg o, args
  return self~setPart(o, "hour", args)
::method xi_nsdatecomponents_setMinute_ unguarded
  use strict arg o, args
  return self~setPart(o, "minute", args)
::method xi_nsdatecomponents_setSecond_ unguarded
  use strict arg o, args
  return self~setPart(o, "second", args)

/* ---- operations ---- */
::method xc_nsblockoperation_blockOperationWithBlock_ unguarded
  use strict arg c, args
  o = self~boxFor("NSBlockOperation"); self~putCopy(o, "block", args[1]~v); o~data["done"] = 0; return .OcV~new("@NSBlockOperation", o)
::method xi_nsblockoperation_addExecutionBlock_ unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "more than one block in an NSBlockOperation")
::method xi_nsoperation_setCompletionBlock_ unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "completion blocks of operations")
::method xi_nsoperation_addDependency_ unguarded
  use strict arg o, args
  if \o~data~isA(.directory) then self~refuse("NOT_HERE", "an NSOperation of one's own"); n = 1; do while o~data~hasIndex("dep" || n); n = n + 1; end; self~put2(o, "dep" || n, args[1]~v); return self~void
::method xi_nsoperation_start unguarded
  use strict arg o, args
  o~data["task"] = 0; self~callBlock(o~data["block"], .array~new); o~data["done"] = 1; return self~void
::method xi_nsoperation_isFinished unguarded
  use strict arg o, args
  if o~data["done"] = 0 then if o~data["task"] \== .nil then if o~data["task"]~isA(.OcTask) then return self~bool(o~data["task"]~block == .nil)
  return self~bool(o~data["done"])
::method xi_nsoperation_isCancelled unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsoperation_cancel unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "cancelling an operation")
::method xi_nsoperation_waitUntilFinished unguarded
  use strict arg o, args
  do while \self~xi_nsoperation_isFinished(o, args)~v; if \self~runOne then self~stuck("an operation is waited for"); end; return self~void
::method xi_nsoperationqueue_addOperation_ unguarded
  use strict arg o, args
  p = args[1]~v; if \p~data~isA(.directory) then self~refuse("NOT_HERE", "an NSOperation of one's own"); waits = .false
  do n = 1 while p~data~hasIndex("dep" || n); waits = .true; if p~data["dep" || n]~data["task"] == .nil then self~refuse("NOT_HERE", "an operation put in a queue before the one it depends on"); end
  /* one that waits for others waits here for all before it */
  p~data["task"] = self~submit(o~data["q"], p~data["block"], o~data["g"], 0, waits & \o~data["q"]~serial); return self~void
::method xi_nsoperationqueue_addOperations_waitUntilFinished_ unguarded
  use strict arg o, args
  todo = args[1]~v~data~copy
  do while todo~items > 0
    k = 0
    do i = 1 to todo~items while k = 0; ok = .true; do n = 1 while todo[i]~data~hasIndex("dep" || n); if todo[i]~data["dep" || n]~data["task"] == .nil then ok = .false; end; if ok then k = i; end
    if k = 0 then self~refuse("DEADLOCK", "these operations wait for each other"); self~xi_nsoperationqueue_addOperation_(o, .array~of(.OcV~new("@", todo[k]))); todo~delete(k)
  end
  if self~truth(args[2]) then return self~xi_nsoperationqueue_waitUntilAllOperationsAreFinished(o, .array~new); return self~void
::method xi_nsoperationqueue_setName_ unguarded
  use strict arg o, args
  o~data["name"] = self~text(args[1]~v); return self~void
::method xi_nsoperationqueue_name unguarded
  use strict arg o, args
  if \o~data~hasIndex("name") then return self~ns("NSOperationQueue"); return self~ns(o~data["name"])
::method xi_nsoperationqueue_operationCount unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["g"]~count)

/* ---- NSPredicate from text ---- */
::attribute pw unguarded
::method pSpot unguarded
  expose pi
  return pi
::method "pSpot=" unguarded
  expose pi
  use strict arg pi
::attribute pa unguarded
::attribute pn unguarded
::method xc_nspredicate_predicateWithFormat_ unguarded
  expose pw pi pa pn
  use strict arg c, args
  t = self~needText(args, 1, "predicateWithFormat:"); pw = self~predicateWords(t); pi = 1; pa = args; pn = 2
  o = self~boxFor("NSPredicate"); o~data["text"] = t; o~data["tree"] = self~pOr; if pi <= pw~items then self~badPredicate(pw[pi][2])
  k = 0; do x over args~section(2); if x~v~isA(.OcObject) then do; k = k + 1; self~put2(o, "arg" || k, x~v); end; end
  return .OcV~new("@NSPredicate", o)
::method badPredicate private unguarded
  use strict arg w
  self~refuse("NOT_HERE", "a predicate with" w "there: it is wrong, or more than this interpreter reads")
::method predicateWords private unguarded         /* [kind, text]: w word, s text, n number, o operator, a argument */
  use strict arg t
  r = .array~new; i = 1; name = self~upperOnes || self~lowerOnes || self~digitOnes || "_.@$"
  do while i <= t~length
    c = t~subchar(i)
    select
      when c == " " then i = i + 1
      when c == "'" | c == '"' then do; e = t~pos(c, i + 1); if e = 0 then self~badPredicate(c); r~append(.array~of("s", t~substr(i + 1, e - i - 1))); i = e + 1; end
      when c == "%" then do; e = i + 1; do while "ldlufi@K"~pos(t~substr(e, 1)) > 0 & e <= t~length; e = e + 1; if "@Kdufi"~pos(t~subchar(e - 1)) > 0 then leave; end; r~append(.array~of("a", t~substr(e - 1, 1))); i = e; end
      when name~pos(c) > 0 | (c == "-" & t~substr(i + 1, 1)~datatype("W")) then do
        e = t~verify(name, "N", i + 1); if e = 0 then e = t~length + 1; w = t~substr(i, e - i); k = "w"; if w~datatype("N") then k = "n"; r~append(.array~of(k, w)); i = e
      end
      when wordpos(t~substr(i, 2), "== != <> <= >= && || => =<") > 0 then do; r~append(.array~of("o", t~substr(i, 2))); i = i + 2; end
      when "=<>!(){},[]"~pos(c) > 0 then do; r~append(.array~of("o", c)); i = i + 1; end
      otherwise self~badPredicate(c)
    end
  end
  return r
::method pIs private unguarded
  expose pw pi
  use strict arg words
  if pi > pw~items then return .false
  if pw[pi][1] \== "w" & pw[pi][1] \== "o" then return .false
  if wordpos(pw[pi][2]~upper, words) = 0 then return .false; pi = pi + 1; return .true
::method pNext private unguarded
  expose pw pi
  if pi > pw~items then return ""; return pw[pi][2]
::method pOr private unguarded
  a = self~pAnd; do while self~pIs("OR ||"); a = .array~of("or", a, self~pAnd); end; return a
::method pAnd private unguarded
  a = self~pNot; do while self~pIs("AND &&"); a = .array~of("and", a, self~pNot); end; return a
::method pNot private unguarded
  if self~pIs("NOT !") then return .array~of("not", self~pNot)
  if self~pIs("TRUEPREDICATE") then return .array~of("true")
  if self~pIs("(") then do; a = self~pOr; if \self~pIs(")") then self~badPredicate("("); return a; end
  return self~pCompare
::method pCompare private unguarded
  expose pw pi
  many = ""; if self~pIs("ANY SOME") then many = "any"; else if self~pIs("ALL") then many = "all"; else if self~pIs("NONE") then many = "none"
  a = self~pTerm; if pi > pw~items then self~badPredicate("nothing more"); op = pw[pi][2]~upper; pi = pi + 1
  if op == "=" then op = "=="; if op == "<>" then op = "!="; if op == "=<" then op = "<="; if op == "=>" then op = ">="
  if wordpos(op, "== != < <= > >= BEGINSWITH ENDSWITH CONTAINS LIKE MATCHES IN BETWEEN") = 0 then self~badPredicate(op)
  fold = .false; if self~pIs("[") then do; fold = pw[pi][2]~lower~pos("c") > 0; pi = pi + 1; if \self~pIs("]") then self~badPredicate("["); end
  return .array~of("cmp", a, op, fold, self~pTerm, many)
::method pTerm private unguarded
  expose pw pi pa pn
  if pi > pw~items then self~badPredicate("nothing more"); w = pw[pi]; pi = pi + 1
  select case w[1]
    when "s" then return .array~of("text", w[2])
    when "n" then return .array~of("number", w[2])
    when "a" then do
      if pn > pa~items then self~refuse("FORMAT", "the predicate asks for more than it is given"); x = pa[pn]; pn = pn + 1
      if w[2] == "K" then return .array~of("path", self~text(x~v)); if self~number(x~t) then return .array~of("number", x~v, x~t); return .array~of("object", x~v)
    end
    when "w" then do
      u = w[2]~upper; if u == "SELF" then return .array~of("self"); if u == "YES" | u == "TRUE" then return .array~of("number", 1); if u == "NO" | u == "FALSE" then return .array~of("number", 0); if u == "NIL" | u == "NULL" then return .array~of("object", .nil)
      p = w[2]; if u~startsWith("SELF.") then p = p~substr(6); return .array~of("path", p)
    end
    otherwise do
      if w[2] \== "{" then self~badPredicate(w[2]); l = .array~of("list"); do until \self~pIs(","); l~append(self~pTerm); end; if \self~pIs("}") then self~badPredicate("{"); return l
    end
  end
::method pValue private unguarded                 /* .array of kind and value: t text, n number, o object, l list, z nil */
  use strict arg a, x
  select case a[1]
    when "text" then return .array~of("t", a[2])
    when "number" then do; if a~items > 2 then return .array~of("n", a[2], a[3]); return .array~of("n", a[2]); end
    when "list" then do; l = .array~new; do i = 2 to a~items; l~append(self~pValue(a[i], x)); end; return .array~of("l", l); end
    when "self" then v = x
    when "object" then v = a[2]
    otherwise v = self~follow(.OcV~new("@", x), a[2])~v
  end
  if v == .nil then return .array~of("z", .nil); if self~kindOf(v, "NSNull") then return .array~of("z", .nil)
  if self~isText(v) then return .array~of("t", v~data~string); if self~boxed(v) then return .array~of("n", v~data~v, v~data~t); if self~kindOf(v, "NSDecimalNumber") then return .array~of("n", v~data["n"])
  if self~kindOf(v, "NSArray") | self~kindOf(v, "NSSet") | self~kindOf(v, "NSOrderedSet") then do; l = .array~new; k = v~data; if \k~isA(.array) then k = k~keys; do y over k; l~append(self~pValue(.array~of("object", y), x)); end; return .array~of("l", l); end
  return .array~of("o", v)
::method pTest private unguarded
  use strict arg a, op, fold, b
  if fold then do; if a[1] == "t" then a = .array~of("t", a[2]~lower); if b[1] == "t" then b = .array~of("t", b[2]~lower); end
  if op == "IN" then do; if b[1] == "t" then return a[1] == "t" & b[2]~pos(a[2]) > 0; if b[1] \== "l" then self~badPredicate("IN"); do y over b[2]; if self~pTest(a, "==", fold, y) then return .true; end; return .false; end
  if op == "BETWEEN" then return self~pTest(a, ">=", .false, b[2][1]) & self~pTest(a, "<=", .false, b[2][2])
  if op == "CONTAINS" & a[1] == "l" then return self~pTest(b, "IN", fold, a)
  if wordpos(op, "== !=") > 0 then do
    if a[1] \== b[1] then same = .false
    else select case a[1]; when "n" then same = a[2] = b[2]; when "t" then same = a[2] == b[2]; when "z" then same = .true; when "l" then self~badPredicate("a collection compared"); otherwise same = self~same(a[2], b[2]); end
    if op == "==" then return same; return \same
  end
  if a[1] == "z" & b[1] == "z" then return wordpos(op, "<= >=") > 0
  if a[1] == "z" | b[1] == "z" then return .false
  if wordpos(op, "< <= > >=") > 0 then do
    if a[1] == "o" then if self~finds2(a[2]~cls, "compare:") then do      /* its class knows how */
      y = b[2]; if b[1] == "n" then y = self~newNumber(.OcV~new("double", y)); if b[1] == "t" then y = self~fresh(self~newString(y)); a = .array~of("o", a[2]); b = .array~of("o", y)
    end
    if a[1] \== b[1] then self~throwNew("NSInvalidArgumentException", "Can't compare the two sides of a predicate")
    select case a[1]; when "n" then c = (a[2] - b[2])~sign; when "t" then c = self~order(a[2], b[2])~v; otherwise c = self~send(.OcV~new("@", a[2]), "compare:", .array~of(.OcV~new("@", b[2])))~v; end
    select case op; when "<" then return c < 0; when "<=" then return c <= 0; when ">" then return c > 0; otherwise return c >= 0; end
  end
  if a[1] \== "t" | b[1] \== "t" then self~throwNew("NSInvalidArgumentException", "Can't use in/contains operator with collection or number")
  select case op
    when "BEGINSWITH" then return a[2]~startsWith(b[2])
    when "ENDSWITH" then return a[2]~endsWith(b[2])
    when "CONTAINS" then return a[2]~pos(b[2]) > 0
    when "MATCHES" then do; m = self~pattern("(?:" || b[2] || ")(?!.)", fold, .true, .true)~find(a[2], 1, a[2]~length); if m == .nil then return .false; return m[1][1] = 1; end
    otherwise do; q = ""; do i = 1 to b[2]~length; c = b[2]~subchar(i); if c == "\" & i < b[2]~length then do; i = i + 1; c = b[2]~subchar(i); if "\^$.|+()[]{}*?"~pos(c) > 0 then q = q || "\"; q = q || c; end; else if c == "*" then q = q || ".*"; else if c == "?" then q = q || "."; else if "\^$.|+()[]{}"~pos(c) > 0 then q = q || "\" || c; else q = q || c; end; m = self~pattern(q || "(?!.)", fold, .false, .true)~find(a[2], 1, a[2]~length); if m == .nil then return .false; return m[1][1] = 1; end
  end
::method pHolds private unguarded
  use strict arg t, x
  select case t[1]
    when "or" then do; if self~pHolds(t[2], x) then return .true; return self~pHolds(t[3], x); end
    when "and" then do; if \self~pHolds(t[2], x) then return .false; return self~pHolds(t[3], x); end
    when "not" then return \self~pHolds(t[2], x)
    when "true" then return .true
    otherwise do
      a = self~pValue(t[2], x); b = self~pValue(t[5], x); if t[6] == "" then return self~pTest(a, t[3], t[4], b)
      if a[1] == "z" then return t[6] \== "any"; if a[1] \== "l" then self~badPredicate(t[6]); do y over a[2]; r = self~pTest(y, t[3], t[4], b); if t[6] == "any" & r then return .true; if t[6] == "none" & r then return .false; if t[6] == "all" & \r then return .false; end; return t[6] \== "any"
    end
  end
::method holds unguarded
  use strict arg p, x
  if p~data~isA(.directory) then return self~pHolds(p~data["tree"], x)
  return self~holds:super(p, x)
::method xi_nspredicate_predicateFormat unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "the text of a predicate")

::class OcNumbers mixinclass Comparator
::constant module_version "0.35"
::constant module_lastChanged "2026-12-29"
::method compare unguarded
  use strict arg a, b
  return (a - b)~sign
