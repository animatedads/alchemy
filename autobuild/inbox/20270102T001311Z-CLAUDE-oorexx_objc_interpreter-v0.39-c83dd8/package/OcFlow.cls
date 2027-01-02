/* OcFlow.cls -- streams, file handles by path, the XML parser, undo, progress,
 *  spans of dates, requests, sizes in words, and notifications that wait.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-26.
 *  Which classes were wanted: Muse's list of Apple's API, v0.8.0 to v0.10.0.
 *
 *  What the run loop does for these: a group of undo is closed and waiting
 *  notifications are posted after each thing it runs; a stream tells its
 *  delegate of one event each time round. */
::requires "OcDate.cls"
::options digits 60

::class OcFlow public subclass OcDate
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::constant FI_NSDictionary "dictionaryWithValuesForKeys:"
::constant FC_NSOperationQueue "currentQueue"
::constant FC_NSJSONSerialization "writeJSONObject:toStream:options:error: JSONObjectWithStream:options:error:"
::constant FC_NSFileHandle "fileHandleForReadingAtPath: fileHandleForWritingAtPath: fileHandleForUpdatingAtPath: fileHandleForReadingFromURL:error: fileHandleForWritingToURL:error: fileHandleForUpdatingURL:error: fileHandleWithNullDevice"
::constant FI_NSFileHandle "seekToEndOfFile seekToFileOffset: offsetInFile truncateFileAtOffset:"
::constant FI_NSDateInterval "init initWithStartDate:duration: initWithStartDate:endDate: startDate endDate duration setStartDate: setEndDate: setDuration: compare: isEqualToDateInterval: isEqual: hash intersectsDateInterval: intersectionWithDateInterval: containsDate: copy copyWithZone: description"
::constant FI_NSStream "init open close streamStatus streamError delegate setDelegate: scheduleInRunLoop:forMode: removeFromRunLoop:forMode: propertyForKey: setProperty:forKey:"
::constant FI_NSInputStream "initWithData: initWithFileAtPath: initWithURL: read:maxLength: hasBytesAvailable"
::constant FC_NSInputStream "inputStreamWithData: inputStreamWithFileAtPath: inputStreamWithURL:"
::constant FI_NSOutputStream "initToMemory initToFileAtPath:append: initWithURL:append: write:maxLength: hasSpaceAvailable"
::constant FC_NSOutputStream "outputStreamToMemory outputStreamToFileAtPath:append: outputStreamWithURL:append:"
::constant FI_NSUndoManager "init beginUndoGrouping endUndoGrouping groupingLevel undo redo undoNestedGroup canUndo canRedo isUndoing isRedoing registerUndoWithTarget:selector:object: registerUndoWithTarget:handler: prepareWithInvocationTarget: setActionName: undoActionName redoActionName undoMenuItemTitle redoMenuItemTitle undoMenuTitleForUndoActionName: redoMenuTitleForUndoActionName: removeAllActions removeAllActionsWithTarget: disableUndoRegistration enableUndoRegistration isUndoRegistrationEnabled levelsOfUndo setLevelsOfUndo: groupsByEvent setGroupsByEvent:"
::constant FC_NSProgress "progressWithTotalUnitCount: discreteProgressWithTotalUnitCount: progressWithTotalUnitCount:parent:pendingUnitCount: currentProgress"
::constant FI_NSProgress "init initWithParent:userInfo: totalUnitCount setTotalUnitCount: completedUnitCount setCompletedUnitCount: fractionCompleted isIndeterminate isFinished isCancelled cancel isCancellable setCancellable: cancellationHandler setCancellationHandler: becomeCurrentWithPendingUnitCount: resignCurrent addChild:withPendingUnitCount: localizedDescription setLocalizedDescription: localizedAdditionalDescription setLocalizedAdditionalDescription: isPaused isPausable"
::constant FC_NSURLRequest "requestWithURL: requestWithURL:cachePolicy:timeoutInterval:"
::constant FI_NSURLRequest "init initWithURL: initWithURL:cachePolicy:timeoutInterval: URL HTTPMethod HTTPBody allHTTPHeaderFields valueForHTTPHeaderField: timeoutInterval cachePolicy HTTPShouldHandleCookies copy copyWithZone: mutableCopy mutableCopyWithZone: isEqual: hash description"
::constant FI_NSMutableURLRequest "setURL: setHTTPMethod: setHTTPBody: setAllHTTPHeaderFields: setValue:forHTTPHeaderField: addValue:forHTTPHeaderField: setTimeoutInterval: setCachePolicy: setHTTPShouldHandleCookies:"
::constant FC_NSByteCountFormatter "stringFromByteCount:countStyle:"
::constant FI_NSByteCountFormatter "init stringFromByteCount: stringForObjectValue: countStyle setCountStyle: allowedUnits setAllowedUnits: allowsNonnumericFormatting setAllowsNonnumericFormatting: includesUnit setIncludesUnit: includesCount setIncludesCount: includesActualByteCount setIncludesActualByteCount: isAdaptive setAdaptive: zeroPadsFractionDigits setZeroPadsFractionDigits:"
::constant FC_NSNotificationQueue "defaultQueue"
::constant FI_NSNotificationQueue "init initWithNotificationCenter: enqueueNotification:postingStyle: enqueueNotification:postingStyle:coalesceMask:forModes: dequeueNotificationsMatching:coalesceMask:"
::constant FI_NSXMLParser "init initWithData: initWithContentsOfURL: initWithStream: delegate setDelegate: parse abortParsing parserError lineNumber columnNumber shouldProcessNamespaces setShouldProcessNamespaces: shouldReportNamespacePrefixes setShouldReportNamespacePrefixes: shouldResolveExternalEntities setShouldResolveExternalEntities:"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "FI_"; if ofClass then k = "FC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  return l
::constant flowAnswers "replaceBytesInRange:withBytes:=void replaceBytesInRange:withBytes:length:=void resetBytesInRange:=void rangeOfData:options:range:={NSRange} duration=double timeoutInterval=double setDelegate:=void cancel=void writeJSONObject:toStream:options:error:=long seekToEndOfFile=ulong seekToFileOffset:=void offsetInFile=ulong truncateFileAtOffset:=void setStartDate:=void setEndDate:=void setDuration:=void isEqualToDateInterval:=bool intersectsDateInterval:=bool containsDate:=bool open=void close=void streamStatus=ulong scheduleInRunLoop:forMode:=void removeFromRunLoop:forMode:=void setProperty:forKey:=bool read:maxLength:=long hasBytesAvailable=bool write:maxLength:=long hasSpaceAvailable=bool beginUndoGrouping=void endUndoGrouping=void groupingLevel=long undo=void redo=void undoNestedGroup=void canUndo=bool canRedo=bool isUndoing=bool isRedoing=bool registerUndoWithTarget:selector:object:=void registerUndoWithTarget:handler:=void setActionName:=void undoActionName=@NSString redoActionName=@NSString removeAllActions=void removeAllActionsWithTarget:=void disableUndoRegistration=void enableUndoRegistration=void isUndoRegistrationEnabled=bool levelsOfUndo=ulong setLevelsOfUndo:=void groupsByEvent=bool setGroupsByEvent:=void totalUnitCount=long setTotalUnitCount:=void completedUnitCount=long setCompletedUnitCount:=void fractionCompleted=double isIndeterminate=bool isCancellable=bool setCancellable:=void setCancellationHandler:=void becomeCurrentWithPendingUnitCount:=void resignCurrent=void addChild:withPendingUnitCount:=void setLocalizedDescription:=void setLocalizedAdditionalDescription:=void isPaused=bool isPausable=bool cachePolicy=ulong setCachePolicy:=void HTTPShouldHandleCookies=bool setHTTPShouldHandleCookies:=void setHTTPMethod:=void setHTTPBody:=void setURL:=void setAllHTTPHeaderFields:=void setValue:forHTTPHeaderField:=void addValue:forHTTPHeaderField:=void setTimeoutInterval:=void countStyle=long setCountStyle:=void allowedUnits=ulong setAllowedUnits:=void allowsNonnumericFormatting=bool setAllowsNonnumericFormatting:=void includesUnit=bool setIncludesUnit:=void includesCount=bool setIncludesCount:=void includesActualByteCount=bool setIncludesActualByteCount:=void isAdaptive=bool setAdaptive:=void zeroPadsFractionDigits=bool setZeroPadsFractionDigits:=void enqueueNotification:postingStyle:=void enqueueNotification:postingStyle:coalesceMask:forModes:=void dequeueNotificationsMatching:coalesceMask:=void parse=bool abortParsing=void lineNumber=long columnNumber=long shouldProcessNamespaces=bool setShouldProcessNamespaces:=void shouldReportNamespacePrefixes=bool setShouldReportNamespacePrefixes:=void shouldResolveExternalEntities=bool setShouldResolveExternalEntities:=void"
::method nativeAnswer unguarded
  use strict arg sel
  p = (" "self~flowAnswers" ")~pos(" "sel"="); if p > 0 then return self~flowAnswers~substr(p + sel~length + 1)~word(1)
  return self~nativeAnswer:super(sel)

/* ---- helpers ---- */
::method selfAs private unguarded                       /* a fresh object of a class as a value */
  use strict arg o
  return .OcV~new("@" || o~cls~name, o)
::method made2 private unguarded                    /* alloc and init.. of a class, given away as the class methods do */
  use strict arg cls, sel, args
  o = self~boxFor(cls); return self~sendWith("xi_" || cls || "_" || sel~translate("_", ":"), .array~of(o, args))
::method flagAt private unguarded
  use strict arg o, k, def = .false
  if o~data~hasIndex(k) then return self~bool(o~data[k]); return self~bool(def)
::method held2 private unguarded                    /* an object kept in the data, lent */
  use strict arg o, k
  if o~data~hasIndex(k) then return self~lent(o~data[k]); return self~nilObject
::method errorNow private unguarded
  use strict arg domain, code, words = ""
  i = .OcV~new("@", .nil); if words \== "" then do; d = self~freshTable(.nil); self~tablePut(d, self~strObj("NSLocalizedDescription"), self~strObj(words)); i = .OcV~new("@", d); end
  return self~xc_nserror_errorWithDomain_code_userInfo_(self~classNamed("NSError"), .array~of(self~ns(domain), .OcV~new("long", code), i))~v
::method toldTo private unguarded                   /* a delegate that has the method gets the message */
  use strict arg d, sel, args
  if \d~isA(.OcObject) then return .false
  if d~dead then self~refuse("USE_AFTER_FREE", "the delegate," self~article(d~cls~name) "made on line" d~line || ", is gone: a delegate is not kept")
  if \self~finds2(d~cls, sel) then return .false
  self~send(.OcV~new("@", d), sel, args); return .true
::method xi_nsdictionary_dictionaryWithValuesForKeys_ unguarded
  use strict arg o, args
  d = self~freshTable(.nil)
  do k over self~itemsOf(args[1])
    i = o~data~at(k); if i > 0 then v = o~data~values[i]; else v = self~xc_nsnull_null(.nil, .nil)~v; self~tablePut(d, k, v)
  end
  return .OcV~new("@NSDictionary", d)
::method xc_nsoperationqueue_mainQueue unguarded    /* there is one */
  expose mainOps
  use strict arg c, args
  if \var("mainOps") then do; mainOps = self~xc_nsoperationqueue_mainQueue:super(c, args)~v; self~forGood(mainOps); end; return .OcV~new("@NSOperationQueue", mainOps)
::method xc_nsoperationqueue_currentQueue unguarded
  use strict arg c, args
  if \self~xc_nsthread_isMainThread(c, args)~v then self~refuse("NOT_HERE", "currentQueue inside an operation"); return self~xc_nsoperationqueue_mainQueue(c, args)

/* ---- a span of dates ---- */
::method spanFrom private unguarded
  use strict arg o, s, d
  if d < 0 then self~throwNew("NSInvalidArgumentException", "*** -[NSDateInterval init]: Duration must be greater than or equal to 0")
  self~boxFor("NSDateInterval", o); o~data["s"] = s; o~data["d"] = d; return .OcV~new("@NSDateInterval", o)
::method xi_nsdateinterval_init unguarded
  use strict arg o, args
  return self~spanFrom(o, self~dateNow, 0)
::method xi_nsdateinterval_initWithStartDate_duration_ unguarded
  use strict arg o, args
  return self~spanFrom(o, self~dateArg(args[1], "initWithStartDate:duration:"), self~convert(args[2], "double"))
::method xi_nsdateinterval_initWithStartDate_endDate_ unguarded
  use strict arg o, args
  s = self~dateArg(args[1], "initWithStartDate:endDate:"); e = self~dateArg(args[2], "initWithStartDate:endDate:")
  if e < s then self~throwNew("NSInvalidArgumentException", "*** -[NSDateInterval initWithStartDate:endDate:]: Start date cannot be later in time than end date"); return self~spanFrom(o, s, e - s)
::method xi_nsdateinterval_startDate unguarded
  use strict arg o, args
  return self~dated(o~data["s"])
::method xi_nsdateinterval_endDate unguarded
  use strict arg o, args
  return self~dated(o~data["s"] + o~data["d"])
::method xi_nsdateinterval_duration unguarded
  use strict arg o, args
  return .OcV~new("double", o~data["d"])
::method xi_nsdateinterval_setStartDate_ unguarded
  use strict arg o, args
  o~data["s"] = self~dateArg(args[1], "setStartDate:"); return self~void
::method xi_nsdateinterval_setDuration_ unguarded
  use strict arg o, args
  self~spanFrom(o, o~data["s"], self~convert(args[1], "double")); return self~void
::method xi_nsdateinterval_setEndDate_ unguarded
  use strict arg o, args
  self~spanFrom(o, o~data["s"], self~dateArg(args[1], "setEndDate:") - o~data["s"]); return self~void
::method xi_nsdateinterval_compare_ unguarded
  use strict arg o, args
  a = o~data; b = args[1]~v~data; return .OcV~new("long", (sign(a["s"] - b["s"]) * 2 + sign(a["d"] - b["d"]))~sign)
::method xi_nsdateinterval_isEqualToDateInterval_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSDateInterval") then return self~bool(.false); return self~bool(self~xi_nsdateinterval_compare_(o, args)~v = 0)
::method xi_nsdateinterval_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nsdateinterval_isEqualToDateInterval_(o, args)
::method xi_nsdateinterval_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", (abs(o~data["s"]) * 31 + o~data["d"])~trunc // 2 ** 62)
::method common2 private unguarded
  use strict arg a, b
  s = max(a["s"], b["s"]); e = min(a["s"] + a["d"], b["s"] + b["d"]); return .array~of(s, e - s)
::method xi_nsdateinterval_intersectsDateInterval_ unguarded
  use strict arg o, args
  return self~bool(self~common2(o~data, args[1]~v~data)[2] >= 0)
::method xi_nsdateinterval_intersectionWithDateInterval_ unguarded
  use strict arg o, args
  c = self~common2(o~data, args[1]~v~data); if c[2] < 0 then return self~nilObject; return self~spanFrom(self~boxFor("NSDateInterval"), c[1], c[2])
::method xi_nsdateinterval_containsDate_ unguarded
  use strict arg o, args
  t = self~dateArg(args[1], "containsDate:") - o~data["s"]; return self~bool(t >= 0 & t <= o~data["d"])
::method xi_nsdateinterval_copyWithZone_ unguarded
  use strict arg o, args
  n = self~create("NSDateInterval"); self~spanFrom(n, o~data["s"], o~data["d"]); return self~owned(n, "@NSDateInterval")
::method xi_nsdateinterval_copy unguarded
  use strict arg o, args
  return self~xi_nsdateinterval_copyWithZone_(o, args)
::method xi_nsdateinterval_description unguarded
  use strict arg o, args
  e = self~plain(self~dated(o~data["s"] + o~data["d"])~v); return self~ns("<NSDateInterval:" self~address(o) || "> (Start Date)" self~plain(self~dated(o~data["s"])~v) "+ (Duration)" o~data["d"]~format(, 6)~strip "seconds = (End Date)" e)

/* ---- files by path ---- */
::method fileOpen private unguarded
  use strict arg path, how
  if path~v == .nil then return .OcV~new("@NSFileHandle", .nil); p = self~text(path~v)
  s = self~readFile(path~v, self~noError); if s == .nil then return .OcV~new("@NSFileHandle", .nil)
  o = self~boxFor("NSFileHandle"); o~data["path"] = p; o~data["at"] = 0; o~data["how"] = how; return .OcV~new("@NSFileHandle", o)
::method fileOpenURL private unguarded
  use strict arg u, e, how
  v = self~fileOpen(self~send(u, "path", .array~new), how); if v~v == .nil then self~failed(e, "NSCocoaErrorDomain", 4, "The file doesn" || "e28099"x || "t exist."); return v
::method xc_nsfilehandle_fileHandleForReadingAtPath_ unguarded
  use strict arg c, args
  return self~fileOpen(args[1], "r")
::method xc_nsfilehandle_fileHandleForWritingAtPath_ unguarded
  use strict arg c, args
  return self~fileOpen(args[1], "w")
::method xc_nsfilehandle_fileHandleForUpdatingAtPath_ unguarded
  use strict arg c, args
  return self~fileOpen(args[1], "rw")
::method xc_nsfilehandle_fileHandleForReadingFromURL_error_ unguarded
  use strict arg c, args
  return self~fileOpenURL(args[1], args[2], "r")
::method xc_nsfilehandle_fileHandleForWritingToURL_error_ unguarded
  use strict arg c, args
  return self~fileOpenURL(args[1], args[2], "w")
::method xc_nsfilehandle_fileHandleForUpdatingURL_error_ unguarded
  use strict arg c, args
  return self~fileOpenURL(args[1], args[2], "rw")
::method xc_nsfilehandle_fileHandleWithNullDevice unguarded
  use strict arg c, args
  o = self~boxFor("NSFileHandle"); o~data["path"] = ""; o~data["at"] = 0; o~data["how"] = "rw"; return .OcV~new("@NSFileHandle", o)
::method fileOf private unguarded                   /* what the file of a handle holds; refused as the real one throws */
  use strict arg o, need, sel
  d = o~data; if d["how"] == "" | (need \== "" & d["how"]~pos(need) = 0) then self~throwNew("NSFileHandleOperationException", "*** -[NSConcreteFileHandle" sel || "]: Bad file descriptor")
  if d["path"] == "" then return ""; f = self~files; if \f~hasIndex(d["path"]) then return ""; return f[d["path"]]
::method takeFile private unguarded
  use strict arg o, n, sel
  s = self~fileOf(o, "r", sel)~substr(o~data["at"] + 1); if s~length > n then s = s~left(n); if o~data["at"] >= self~fileOf(o, "r", sel)~length then s = ""
  o~data["at"] = o~data["at"] + s~length; return self~dataOf(s)
::method byPath private unguarded
  use strict arg o
  return o~data~hasIndex("path")
::method xi_nsfilehandle_readDataToEndOfFile unguarded
  use strict arg o, args
  if \self~byPath(o) then return self~xi_nsfilehandle_readDataToEndOfFile:super(o, args); return self~takeFile(o, 1000000000, "readDataToEndOfFile")
::method xi_nsfilehandle_availableData unguarded
  use strict arg o, args
  if \self~byPath(o) then return self~xi_nsfilehandle_availableData:super(o, args); return self~takeFile(o, 1000000000, "availableData")
::method xi_nsfilehandle_readDataOfLength_ unguarded
  use strict arg o, args
  if \self~byPath(o) then return self~xi_nsfilehandle_readDataOfLength_:super(o, args); return self~takeFile(o, self~convert(args[1], "ulong"), "readDataOfLength:")
::method xi_nsfilehandle_writeData_ unguarded
  use strict arg o, args
  if \self~byPath(o) then return self~xi_nsfilehandle_writeData_:super(o, args)
  t = self~fileOf(o, "w", "writeData:"); s = args[1]~v~data~string; if o~data["path"] == "" then return self~void
  i = o~data["at"]; if s~length > 0 then self~files[o~data["path"]] = t~overlay(s, i + 1, s~length, "00"x); o~data["at"] = i + s~length; return self~void
::method xi_nsfilehandle_seekToEndOfFile unguarded
  use strict arg o, args
  if \self~byPath(o) then self~refuse("NOT_HERE", "seekToEndOfFile on standard input or output"); o~data["at"] = self~fileOf(o, "", "seekToEndOfFile")~length; return .OcV~new("ulong", o~data["at"])
::method xi_nsfilehandle_seekToFileOffset_ unguarded
  use strict arg o, args
  if \self~byPath(o) then self~refuse("NOT_HERE", "seekToFileOffset: on standard input or output"); self~fileOf(o, "", "seekToFileOffset:"); o~data["at"] = self~convert(args[1], "ulong"); return self~void
::method xi_nsfilehandle_offsetInFile unguarded
  use strict arg o, args
  if \self~byPath(o) then self~refuse("NOT_HERE", "offsetInFile of standard input or output"); self~fileOf(o, "", "offsetInFile"); return .OcV~new("ulong", o~data["at"])
::method xi_nsfilehandle_truncateFileAtOffset_ unguarded
  use strict arg o, args
  if \self~byPath(o) then self~refuse("NOT_HERE", "truncateFileAtOffset: on standard input or output")
  s = self~fileOf(o, "w", "truncateFileAtOffset:"); n = self~convert(args[1], "ulong"); if n > 100000000 then self~refuse("MEMORY", "a file of" n "bytes"); if o~data["path"] \== "" then self~files[o~data["path"]] = s~left(n, "00"x); o~data["at"] = n; return self~void
::method xi_nsfilehandle_closeFile unguarded
  use strict arg o, args
  if self~byPath(o) then o~data["how"] = ""; return self~void

/* ---- streams: 0 not open, 2 open, 5 at the end, 6 closed, 7 failed ---- */
::method streamed private unguarded
  use strict arg cls, o, way
  self~boxFor(cls, o); d = o~data; d["state"] = 0; d["way"] = way; d["at"] = 0; d["text"] = ""; d["scheduled"] = .false; return .OcV~new("@" || cls, o)
::method xi_nsstream_init unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "an" o~cls~name "of one's own: NSInputStream and NSOutputStream are here")
::method xi_nsinputstream_initWithData_ unguarded
  use strict arg o, args
  v = self~streamed("NSInputStream", o, "data"); if args[1]~v == .nil then return .OcV~new("@NSInputStream", .nil); o~data["text"] = args[1]~v~data~string; return v
::method xi_nsinputstream_initWithFileAtPath_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSInputStream", .nil); v = self~streamed("NSInputStream", o, "file"); o~data["path"] = self~text(args[1]~v); return v
::method xi_nsinputstream_initWithURL_ unguarded
  use strict arg o, args
  return self~xi_nsinputstream_initWithFileAtPath_(o, .array~of(self~send(args[1], "path", .array~new)))
::method xc_nsinputstream_inputStreamWithData_ unguarded
  use strict arg c, args
  return self~made2("NSInputStream", "initWithData:", args)
::method xc_nsinputstream_inputStreamWithFileAtPath_ unguarded
  use strict arg c, args
  return self~made2("NSInputStream", "initWithFileAtPath:", args)
::method xc_nsinputstream_inputStreamWithURL_ unguarded
  use strict arg c, args
  return self~made2("NSInputStream", "initWithURL:", args)
::method xi_nsoutputstream_initToMemory unguarded
  use strict arg o, args
  return self~streamed("NSOutputStream", o, "data")
::method xi_nsoutputstream_initToFileAtPath_append_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSOutputStream", .nil); v = self~streamed("NSOutputStream", o, "file"); o~data["path"] = self~text(args[1]~v); o~data["append"] = self~truth(args[2]); return v
::method xi_nsoutputstream_initWithURL_append_ unguarded
  use strict arg o, args
  return self~xi_nsoutputstream_initToFileAtPath_append_(o, .array~of(self~send(args[1], "path", .array~new), args[2]))
::method xc_nsoutputstream_outputStreamToMemory unguarded
  use strict arg c, args
  return self~made2("NSOutputStream", "initToMemory", args)
::method xc_nsoutputstream_outputStreamToFileAtPath_append_ unguarded
  use strict arg c, args
  return self~made2("NSOutputStream", "initToFileAtPath:append:", args)
::method xc_nsoutputstream_outputStreamWithURL_append_ unguarded
  use strict arg c, args
  return self~made2("NSOutputStream", "initWithURL:append:", args)
::method streamFails private unguarded
  use strict arg o, code, words
  o~data["state"] = 7; self~put2(o, "error", self~errorNow("NSPOSIXErrorDomain", code, words)); o~data["news"] = .array~of(8)
::method xi_nsstream_open unguarded
  use strict arg o, args
  d = o~data; if d["state"] \= 0 then do; self~note("STREAM_STATE", "open sent to a stream that was opened before: nothing happens"); return self~void; end
  d["state"] = 2; d["news"] = .array~of(1)
  if d["way"] == "file" then do
    p = d["path"]
    if o~cls~name == "NSInputStream" then do
      if self~files~hasIndex(p) then if self~files[p]~isA(.string) then d["text"] = self~files[p]; if \self~files~hasIndex(p) then do; self~streamFails(o, 2, "No such file or directory"); return self~void; end
    end
    else do
      was = ""; if d["append"] then if self~files~hasIndex(p) then was = self~files[p]
      if \self~writeFile(self~ns(p)~v, was, self~noError)~v then do; self~streamFails(o, 2, "No such file or directory"); return self~void; end
    end
  end
  return self~void
::method xi_nsstream_close unguarded
  use strict arg o, args
  o~data["state"] = 6; o~data["news"] = .array~new; return self~void
::method xi_nsstream_streamStatus unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["state"])
::method xi_nsstream_streamError unguarded
  use strict arg o, args
  return self~held2(o, "error")
::method xi_nsstream_delegate unguarded
  use strict arg o, args
  if o~data~hasIndex("delegate") then return self~lent(o~data["delegate"][1]); return self~nilObject
::method xi_nsstream_setDelegate_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then o~data~remove("delegate"); else o~data["delegate"] = .array~of(args[1]~v); return self~void
::method xi_nsstream_scheduleInRunLoop_forMode_ unguarded
  expose streams
  use strict arg o, args
  if \var("streams") then streams = .array~new; if \streams~hasItem(o) then do; streams~append(o); o~data["modes"] = .array~new; end; o~data["modes"]~append(self~text(args[2]~v)); return self~void
::method xi_nsstream_removeFromRunLoop_forMode_ unguarded
  expose streams
  use strict arg o, args
  if var("streams") then if streams~hasItem(o) then do; m = o~data["modes"]; m~removeItem(self~text(args[2]~v)); if m~items = 0 then streams~removeItem(o); end; return self~void
::method xi_nsstream_propertyForKey_ unguarded
  use strict arg o, args
  k = self~text(args[1]~v); if k == "NSStreamDataWrittenToMemoryStreamKey" & o~cls~name == "NSOutputStream" & o~data["way"] == "data" then return self~dataOf(o~data["text"])
  if k == "NSStreamFileCurrentOffsetKey" & o~data["way"] == "file" then return self~numberOf("ulong", o~data["at"]); return self~nilObject
::method xi_nsstream_setProperty_forKey_ unguarded
  use strict arg o, args
  if self~text(args[2]~v) == "NSStreamFileCurrentOffsetKey" & o~cls~name == "NSInputStream" then do; o~data["at"] = self~send(args[1], "unsignedLongLongValue", .array~new)~v; return self~bool(.true); end; return self~bool(.false)
::method xi_nsinputstream_read_maxLength_ unguarded
  use strict arg o, args
  d = o~data; n = self~convert(args[2], "ulong")
  if d["state"] = 5 then return .OcV~new("long", 0)
  if d["state"] \= 2 then do; self~note("STREAM_STATE", "read:maxLength: from a stream that is not open answers -1"); return .OcV~new("long", -1); end
  s = d["text"]~substr(d["at"] + 1); if d["at"] >= d["text"]~length then s = ""; if s~length > n then s = s~left(n)
  if s~length > 0 then self~send(self~dataOf(s), "getBytes:length:", .array~of(args[1], .OcV~new("ulong", s~length)))
  d["at"] = d["at"] + s~length; if d["at"] >= d["text"]~length then do; d["state"] = 5; d["news"]~append(16); end; else d["news"]~append(2); return .OcV~new("long", s~length)
::method xi_nsinputstream_hasBytesAvailable unguarded
  use strict arg o, args
  d = o~data; return self~bool(d["state"] = 2 & d["at"] < d["text"]~length)
::method xi_nsoutputstream_hasSpaceAvailable unguarded
  use strict arg o, args
  return self~bool(o~data["state"] = 2)
::method poured private unguarded
  use strict arg o, s
  d = o~data; if d["state"] \= 2 then return .false
  d["text"] = d["text"] || s; d["at"] = d["at"] + s~length; if d["way"] == "file" then do; t = ""; if self~files~hasIndex(d["path"]) then t = self~files[d["path"]]; self~files[d["path"]] = t || s; end
  d["news"]~append(4); return .true
::method xi_nsoutputstream_write_maxLength_ unguarded
  use strict arg o, args
  n = self~convert(args[2], "ulong"); s = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", args)~v~data~string
  if self~poured(o, s) then return .OcV~new("long", n); self~note("STREAM_STATE", "write:maxLength: to a stream that is not open answers -1"); return .OcV~new("long", -1)
::method streamEvent private unguarded              /* one event of one stream, if there is one */
  expose streams
  if \var("streams") then return .false
  do o over streams~copy
    if o~dead then do; streams~removeItem(o); iterate; end
    d = o~data; if \d~hasIndex("news") | \d~hasIndex("delegate") then iterate
    if d["news"]~items = 0 then iterate; if \self~servedNow(d["modes"]) then iterate; e = d["news"]~delete(1)
    if e = 1 then do; if o~cls~name == "NSOutputStream" then d["news"]~insert(4, .nil); else if d["at"] < d["text"]~length then d["news"]~insert(2, .nil); else do; d["state"] = 5; d["news"]~insert(16, .nil); end; end
    if e = 2 & d["state"] \= 2 then iterate
    self~keep(o); self~toldTo(d["delegate"][1], "stream:handleEvent:", .array~of(self~selfAs(o), .OcV~new("ulong", e))); self~drop(o); return .true
  end
  return .false
::method xc_nsjsonserialization_writeJSONObject_toStream_options_error_ unguarded
  use strict arg c, args
  if args[2]~v~data["state"] \= 2 then self~throwNew("NSInvalidArgumentException", "*** +[NSJSONSerialization writeJSONObject:toStream:options:error:]: stream is not open for writing")
  s = self~xc_nsjsonserialization_dataWithJSONObject_options_error_(c, .array~of(args[1], args[3], args[4]))~v~data~string; self~poured(args[2]~v, s); return .OcV~new("long", s~length)
::method xc_nsjsonserialization_JSONObjectWithStream_options_error_ unguarded
  use strict arg c, args
  d = args[1]~v~data; if d["state"] \= 2 then self~throwNew("NSInvalidArgumentException", "*** +[NSJSONSerialization JSONObjectWithStream:options:error:]: stream is not open for reading")
  s = d["text"]~substr(d["at"] + 1); d["at"] = d["text"]~length; d["state"] = 5; return self~xc_nsjsonserialization_JSONObjectWithData_options_error_(c, .array~of(self~dataOf(s), args[2], args[3]))

/* ---- notifications that wait: 1 when idle, 2 as soon as possible, 3 now ---- */
::method xc_nsnotificationqueue_defaultQueue unguarded
  expose theQueue
  use strict arg c, args
  if \var("theQueue") then do; theQueue = self~create("NSNotificationQueue"); self~forGood(theQueue); self~queueFor(theQueue, self~xc_nsnotificationcenter_defaultCenter(.nil, .nil)~v); end
  return .OcV~new("@NSNotificationQueue", theQueue)
::method queueFor private unguarded
  expose waiting
  use strict arg o, center
  self~boxFor("NSNotificationQueue", o); self~put2(o, "center", center); if \var("waiting") then waiting = .array~new; return .OcV~new("@NSNotificationQueue", o)
::method xi_nsnotificationqueue_init unguarded
  use strict arg o, args
  return self~queueFor(o, self~xc_nsnotificationcenter_defaultCenter(.nil, .nil)~v)
::method xi_nsnotificationqueue_initWithNotificationCenter_ unguarded
  use strict arg o, args
  return self~queueFor(o, args[1]~v)
::method sameNote private unguarded
  use strict arg a, b, mask
  if mask = 0 then return .false
  if mask // 2 = 1 then if self~plain(self~part(a, "name", "@")~v) \== self~plain(self~part(b, "name", "@")~v) then return .false
  if mask % 2 // 2 = 1 then if self~part(a, "object", "@")~v \== self~part(b, "object", "@")~v then return .false
  return .true
::method xi_nsnotificationqueue_dequeueNotificationsMatching_coalesceMask_ unguarded
  expose waiting
  use strict arg o, args
  do i = waiting~items to 1 by -1; w = waiting[i]; if w[1] == o then if self~sameNote(w[2], args[1]~v, args[2]~v) then do; waiting~delete(i); self~drop(w[2]); end; end; return self~void
::method xi_nsnotificationqueue_enqueueNotification_postingStyle_coalesceMask_forModes_ unguarded
  expose waiting
  use strict arg o, args
  self~xi_nsnotificationqueue_dequeueNotificationsMatching_coalesceMask_(o, .array~of(args[1], args[3]))
  if args[2]~v = 3 then do; self~send(.OcV~new("@", o~data["center"]), "postNotification:", .array~of(args[1])); return self~void; end
  self~keep(args[1]~v); waiting~append(.array~of(o, args[1]~v, args[2]~v)); return self~void
::method xi_nsnotificationqueue_enqueueNotification_postingStyle_ unguarded
  use strict arg o, args
  return self~xi_nsnotificationqueue_enqueueNotification_postingStyle_coalesceMask_forModes_(o, .array~of(args[1], args[2], .OcV~new("ulong", 3), self~nilObject))
::method postWaiting private unguarded
  expose waiting
  use strict arg style
  if \var("waiting") then return .false; some = .false
  do w over waiting~copy
    if w[3] \= style | \waiting~hasItem(w) then iterate
    waiting~removeItem(w); some = .true; self~send(.OcV~new("@", w[1]~data["center"]), "postNotification:", .array~of(.OcV~new("@NSNotification", w[2]))); self~drop(w[2]); if style = 1 then leave
  end
  return some

/* ---- the run loop, with what these add to each round ---- */
::method runLoop private unguarded
  use strict arg until = (10 ** 30), once = .false
  self~eventEnds; self~postWaiting(2); return self~runLoop:super(until, once)
::method runOne unguarded
  use strict arg until = (10 ** 30)
  if self~streamEvent then ran = .true
  else ran = self~runOne:super(until)
  if \ran then ran = self~postWaiting(1)
  if ran then do; self~eventEnds; self~postWaiting(2); end
  return ran

/* ---- undo: a group is an array of deeds and of groups; the name goes with it ---- */
::method xi_nsundomanager_init unguarded
  use strict arg o, args
  self~boxFor("NSUndoManager", o); d = o~data; d["undos"] = .array~new; d["redos"] = .array~new; d["open"] = .array~new; d["byEvent"] = .true; d["levels"] = 0; d["off"] = 0; d["doing"] = ""; return .OcV~new("@NSUndoManager", o)
::method undoGroup private unguarded
  g = .directory~new; g["l"] = .array~new; g["name"] = ""; return g
::method undoHolds private unguarded                /* all that a list of deeds keeps */
  use strict arg l, r
  do x over l; if x~hasIndex("l") then self~undoHolds(x["l"], r); else r~appendAll(x["keep"]); end; return r
::method undoForget private unguarded
  use strict arg l
  h = self~undoHolds(l, .array~new); l~empty; do x over h; self~drop(x); end
::method partsMore unguarded
  use strict arg o
  r = self~partsMore:super(o); d = o~data
  if d~isA(.directory) then if self~kindOf(o, "NSUndoManager") then do; self~undoHolds(d["undos"], r); self~undoHolds(d["redos"], r); self~undoHolds(d["open"], r); end
  if d~isA(.directory) then if self~kindOf(o, "NSProgress") then do k over d["kids"]; r~append(k[1]); end
  return r
::method undoTells private unguarded
  use strict arg o, what
  self~send(self~xc_nsnotificationcenter_defaultCenter(.nil, .nil), "postNotificationName:object:", .array~of(self~ns("NSUndoManager" || what || "Notification"), self~selfAs(o)))
::method xi_nsundomanager_beginUndoGrouping unguarded
  use strict arg o, args
  d = o~data; if d["byEvent"] & d["open"]~items = 0 & d["doing"] == "" then self~undoOpen(o)
  self~undoOpen(o); return self~void
::method undoOpen private unguarded
  expose managers
  use strict arg o
  if o~data["doing"] == "" then self~undoTells(o, "Checkpoint"); o~data["open"]~append(self~undoGroup); self~undoTells(o, "DidOpenUndoGroup")
  if o~data["byEvent"] then do; if \var("managers") then managers = .array~new; if \managers~hasItem(o) then managers~append(o); end
::method eventEnds private unguarded                /* the event is over: groups that were opened for it are closed */
  expose managers
  if \var("managers") then return
  do o over managers~copy; managers~removeItem(o); if o~dead then iterate; if o~data["byEvent"] then if o~data["open"]~items = 1 then self~xi_nsundomanager_endUndoGrouping(o, .array~new); end
::method xi_nsundomanager_endUndoGrouping unguarded
  use strict arg o, args
  d = o~data; n = d["open"]~items
  if n = 0 then self~throwNew("NSInternalInconsistencyException", "endUndoGrouping: called with no matching begin")
  if d["doing"] == "" then self~undoTells(o, "Checkpoint")
  self~undoTells(o, "WillCloseUndoGroup"); g = d["open"]~delete(n)
  if n > 1 then do; if g["l"]~items > 0 | g["name"] \== "" then do; d["open"][n - 1]["l"]~append(g); if g["name"] \== "" then d["open"][n - 1]["name"] = g["name"]; end; end
  else if g["l"]~items = 0 then nop
  else do
    to = d["undos"]; if d["doing"] == "undo" then to = d["redos"]; to~append(g)
    if d["levels"] > 0 then do while to~items > d["levels"]; x = to~delete(1); self~undoForget(.array~of(x)); end
  end
  self~undoTells(o, "DidCloseUndoGroup"); return self~void
::method undoAdds private unguarded
  use strict arg o, deed
  d = o~data; if d["off"] > 0 then do; do x over deed["keep"]; self~drop(x); end; return; end
  if d["open"]~items = 0 then do
    if \d["byEvent"] then self~throwNew("NSInternalInconsistencyException", "registerUndoWithTarget:selector:object: must begin a group before registering undo")
    self~undoOpen(o)
  end
  if d["doing"] == "" then self~undoForget(d["redos"])
  d["open"]~lastItem["l"]~append(deed)
::method xi_nsundomanager_registerUndoWithTarget_selector_object_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSUndoManager registerUndoWithTarget:selector:object:]: nil target")
  x = .directory~new; x["target"] = args[1]~v; x["sel"] = args[2]~v; x["args"] = .array~of(args[3]); x["keep"] = .array~new; if args[3]~v~isA(.OcObject) then do; self~keep(args[3]~v); x["keep"]~append(args[3]~v); end
  self~undoAdds(o, x); return self~void
::method xi_nsundomanager_registerUndoWithTarget_handler_ unguarded
  use strict arg o, args
  b = self~keepCopy(args[2]~v); x = .directory~new; x["target"] = args[1]~v; x["block"] = b; x["keep"] = .array~of(b); self~undoAdds(o, x); return self~void
::method xi_nsundomanager_prepareWithInvocationTarget_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSUndoManager prepareWithInvocationTarget:]: nil target")
  p = self~boxFor("NSUndoManagerProxy"); self~put2(p, "manager", o); p~data["target"] = .array~of(args[1]~v); return .OcV~new("@", p)
::method forwarded unguarded
  use strict arg r, sel, args
  if r~v~cls~name \== "NSUndoManagerProxy" then return self~forwarded:super(r, sel, args)
  t = r~v~data["target"][1]; if \self~finds(t~cls, sel, .false) then self~notRecognized("-", t, sel)
  x = .directory~new; x["target"] = t; x["sel"] = sel; x["args"] = .array~new; do a over args; if a~v~isA(.OcStruct) then x["args"]~append(.OcV~new(a~t, self~copyStruct(a~v))); else x["args"]~append(a); end; x["keep"] = .array~new; do a over args; if a~v~isA(.OcObject) then do; self~keep(a~v); x["keep"]~append(a~v); end; end
  self~undoAdds(r~v~data["manager"], x); return .OcV~new("@", .nil)
::method undoDoes private unguarded                 /* the last first */
  use strict arg l
  do i = l~items to 1 by -1; x = l[i]
    if x~hasIndex("l") then do; self~undoDoes(x["l"]); iterate; end
    t = x["target"]; if t~dead then self~refuse("USE_AFTER_FREE", "undo sends to" self~article(t~cls~name) "made on line" t~line || ", which is gone: a target is not kept, so removeAllActionsWithTarget: belongs in its dealloc")
    if x~hasIndex("block") then self~callBlock(x["block"], .array~of(.OcV~new("@", t))); else self~send(.OcV~new("@", t), x["sel"], x["args"])
  end
::method undoRuns private unguarded
  use strict arg o, way, from, words
  d = o~data; if from~items = 0 then return
  self~undoTells(o, "Will" || words || "Change"); g = from~delete(from~items); was = d["doing"]; d["doing"] = way; self~undoOpen(o); self~undoDoes(g["l"]); d["open"][1]["name"] = g["name"]
  self~xi_nsundomanager_endUndoGrouping(o, .array~new); d["doing"] = was; self~undoForget(.array~of(g)); self~undoTells(o, "Did" || words || "Change")
::method xi_nsundomanager_undo unguarded
  use strict arg o, args
  if o~data["open"]~items = 1 then self~xi_nsundomanager_endUndoGrouping(o, args)
  if o~data["open"]~items > 1 then self~throwNew("NSInternalInconsistencyException", "undo: NSUndoManager" self~address(o) "is in invalid state, undo was called with too many nested undo groups")
  self~undoTells(o, "Checkpoint"); self~undoRuns(o, "undo", o~data["undos"], "Undo"); return self~void
::method xi_nsundomanager_undoNestedGroup unguarded
  use strict arg o, args
  if o~data["open"]~items > 0 then self~throwNew("NSInternalInconsistencyException", "undoNestedGroup: called with a group still open"); self~undoRuns(o, "undo", o~data["undos"], "Undo"); return self~void
::method xi_nsundomanager_redo unguarded
  use strict arg o, args
  self~undoTells(o, "Checkpoint"); if o~data["open"]~items > 0 then self~throwNew("NSInternalInconsistencyException", "redo: called with a group still open"); self~undoRuns(o, "redo", o~data["redos"], "Redo"); return self~void
::method xi_nsundomanager_groupingLevel unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["open"]~items)
::method xi_nsundomanager_canUndo unguarded
  use strict arg o, args
  if o~data["undos"]~items > 0 then return self~bool(.true); do g over o~data["open"]; if g["l"]~items > 0 then return self~bool(.true); end; return self~bool(.false)
::method xi_nsundomanager_canRedo unguarded
  use strict arg o, args
  self~undoTells(o, "Checkpoint"); return self~bool(o~data["redos"]~items > 0)
::method xi_nsundomanager_isUndoing unguarded
  use strict arg o, args
  return self~bool(o~data["doing"] == "undo")
::method xi_nsundomanager_isRedoing unguarded
  use strict arg o, args
  return self~bool(o~data["doing"] == "redo")
::method xi_nsundomanager_setActionName_ unguarded
  use strict arg o, args
  d = o~data; g = .nil; if d["open"]~items > 0 then g = d["open"][1]; else if d["undos"]~items > 0 then g = d["undos"]~lastItem
  if g \== .nil then do; g["name"] = ""; if args[1]~v \== .nil then g["name"] = self~text(args[1]~v); end; return self~void
::method textOr private unguarded
  use strict arg x
  if x == .nil then return ""; return self~text(x)
::method nameOn private unguarded
  use strict arg l
  if l~items = 0 then return .nil; return l~lastItem["name"]
::method xi_nsundomanager_undoActionName unguarded
  use strict arg o, args
  d = o~data; if d["open"]~items > 0 & d["doing"] == "" then if d["open"][1]["l"]~items > 0 then return self~ns(d["open"][1]["name"]); return self~nilOr(self~nameOn(d["undos"]))
::method xi_nsundomanager_redoActionName unguarded
  use strict arg o, args
  return self~nilOr(self~nameOn(o~data["redos"]))
::method xi_nsundomanager_undoMenuTitleForUndoActionName_ unguarded
  use strict arg o, args
  return self~ns(("Undo" self~textOr(args[1]~v))~strip)
::method xi_nsundomanager_redoMenuTitleForUndoActionName_ unguarded
  use strict arg o, args
  return self~ns(("Redo" self~textOr(args[1]~v))~strip)
::method xi_nsundomanager_undoMenuItemTitle unguarded
  use strict arg o, args
  return self~xi_nsundomanager_undoMenuTitleForUndoActionName_(o, .array~of(self~xi_nsundomanager_undoActionName(o, args)))
::method xi_nsundomanager_redoMenuItemTitle unguarded
  use strict arg o, args
  return self~xi_nsundomanager_redoMenuTitleForUndoActionName_(o, .array~of(self~xi_nsundomanager_redoActionName(o, args)))
::method xi_nsundomanager_removeAllActions unguarded
  use strict arg o, args
  d = o~data; self~undoForget(d["undos"]); self~undoForget(d["redos"]); self~undoForget(d["open"]); d["off"] = 0; return self~void
::method undoWithout private unguarded
  use strict arg l, t
  do i = l~items to 1 by -1; x = l[i]
    if x~hasIndex("l") then do; self~undoWithout(x["l"], t); if x["l"]~items = 0 then l~delete(i); end
    else if x["target"] == t then do; l~delete(i); do k over x["keep"]; self~drop(k); end; end
  end
::method xi_nsundomanager_removeAllActionsWithTarget_ unguarded
  use strict arg o, args
  d = o~data; self~undoWithout(d["undos"], args[1]~v); self~undoWithout(d["redos"], args[1]~v); do g over d["open"]; self~undoWithout(g["l"], args[1]~v); end; return self~void
::method xi_nsundomanager_disableUndoRegistration unguarded
  use strict arg o, args
  o~data["off"] = o~data["off"] + 1; return self~void
::method xi_nsundomanager_enableUndoRegistration unguarded
  use strict arg o, args
  if o~data["off"] = 0 then self~throwNew("NSInternalInconsistencyException", "enableUndoRegistration may only be invoked with matching call to disableUndoRegistration"); o~data["off"] = o~data["off"] - 1; return self~void
::method xi_nsundomanager_isUndoRegistrationEnabled unguarded
  use strict arg o, args
  return self~bool(o~data["off"] = 0)
::method xi_nsundomanager_levelsOfUndo unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["levels"])
::method xi_nsundomanager_setLevelsOfUndo_ unguarded
  use strict arg o, args
  d = o~data; d["levels"] = self~convert(args[1], "ulong"); if d["levels"] > 0 then do l over .array~of(d["undos"], d["redos"]); do while l~items > d["levels"]; x = l~delete(1); self~undoForget(.array~of(x)); end; end; return self~void
::method xi_nsundomanager_groupsByEvent unguarded
  use strict arg o, args
  return self~bool(o~data["byEvent"])
::method xi_nsundomanager_setGroupsByEvent_ unguarded
  use strict arg o, args
  o~data["byEvent"] = self~truth(args[1]); return self~void

/* ---- progress ---- */
::method progressFor private unguarded
  use strict arg o, total
  self~boxFor("NSProgress", o); d = o~data; d["total"] = total; d["done"] = 0; d["kids"] = .array~new; d["up"] = .array~new; d["off"] = .false; d["can"] = .true; return .OcV~new("@NSProgress", o)
::method xi_nsprogress_init unguarded
  use strict arg o, args
  return self~progressFor(o, 0)
::method xi_nsprogress_initWithParent_userInfo_ unguarded
  expose current
  use strict arg o, args
  if var("current") then top = current~lastItem; else top = .nil
  if args[1]~v \== .nil then do; ok = .false; if top \== .nil then ok = top[1] == args[1]~v; if \ok then self~throwNew("NSInvalidArgumentException", "*** -[NSProgress initWithParent:userInfo:]: The parent of an NSProgress object must be the currentProgress"); end
  v = self~progressFor(o, 0); if args[1]~v \== .nil then self~adopted(o); return v
::method adopted private unguarded                  /* the first one made takes what the current one gives away */
  expose current
  use strict arg o
  if \var("current") then return; top = current~lastItem; if top == .nil then return; if top[3] then return; top[3] = .true; self~giveKid(top[1], o, top[2])
::method giveKid private unguarded
  use strict arg o, kid, n
  self~keep(kid); o~data["kids"]~append(.array~of(kid, n)); kid~data["up"] = .array~of(o); if self~progressEnds(kid) then self~kidDone(kid); if o~data["off"] then self~xi_nsprogress_cancel(kid, .array~new)
::method xc_nsprogress_progressWithTotalUnitCount_ unguarded
  use strict arg c, args
  o = self~boxFor("NSProgress"); v = self~progressFor(o, self~convert(args[1], "long")); self~adopted(o); return v
::method xc_nsprogress_discreteProgressWithTotalUnitCount_ unguarded
  use strict arg c, args
  return self~progressFor(self~boxFor("NSProgress"), self~convert(args[1], "long"))
::method xc_nsprogress_progressWithTotalUnitCount_parent_pendingUnitCount_ unguarded
  use strict arg c, args
  v = self~progressFor(self~boxFor("NSProgress"), self~convert(args[1], "long")); self~giveKid(args[2]~v, v~v, self~convert(args[3], "long")); return v
::method xc_nsprogress_currentProgress unguarded
  expose current
  use strict arg c, args
  if var("current") then if current~items > 0 then return self~lent(current~lastItem[1]); return .OcV~new("@NSProgress", .nil)
::method xi_nsprogress_becomeCurrentWithPendingUnitCount_ unguarded
  expose current
  use strict arg o, args
  if \var("current") then current = .array~new; current~append(.array~of(o, self~convert(args[1], "long"), .false)); return self~void
::method xi_nsprogress_resignCurrent unguarded
  expose current
  use strict arg o, args
  ok = .false; if var("current") then if current~items > 0 then ok = current~lastItem[1] == o
  if \ok then self~throwNew("NSInvalidArgumentException", "*** -[NSProgress resignCurrent]: the receiver is not the current progress")
  t = current~delete(current~items); if \t[3] then self~progressSets(o, "done", o~data["done"] + t[2]); return self~void
::method xi_nsprogress_addChild_withPendingUnitCount_ unguarded
  use strict arg o, args
  if args[1]~v~data["up"]~items > 0 then self~throwNew("NSInvalidArgumentException", "*** -[NSProgress addChild:withPendingUnitCount:]: the child has a parent already"); self~giveKid(o, args[1]~v, self~convert(args[2], "long")); return self~void
::method progressPart private unguarded
  use strict arg o
  d = o~data; t = d["total"]; if t < 0 | d["done"] < 0 then return 0; if t = 0 then return (d["done"] > 0) + 0
  p = d["done"]; do k over d["kids"]; p = p + k[2] * self~progressPart(k[1]); end; return p / t
::method progressEnds private unguarded
  use strict arg o
  d = o~data; t = d["total"]; return (t > 0 & d["done"] >= t) | (t = 0 & d["done"] > 0)
::method progressSets private unguarded             /* a count changes: observers of it and of all above hear of it */
  use strict arg o, k, v, same = .false
  was = self~progressEnds(o); keys = .array~of("fractionCompleted"); if same then keys = .array~new; if k == "done" then keys~insert("completedUnitCount", .nil); else keys~insert("totalUnitCount", .nil)
  keep = o~data[k]; o~data[k] = v; if self~progressEnds(o) \= was then keys~append("finished"); o~data[k] = keep
  chain = .array~new; p = o; do while p~data["up"]~items > 0; p = p~data["up"][1]; if \same then chain~append(p); end
  do x over keys; self~willChange(o, x); end; do p over chain; self~willChange(p, "fractionCompleted"); end
  o~data[k] = v
  do i = keys~items to 1 by -1; self~didChange(o, keys[i]); end; do p over chain; self~didChange(p, "fractionCompleted"); end
  if self~progressEnds(o) then self~kidDone(o)
::method kidDone private unguarded
  use strict arg o
  if o~data["up"]~items = 0 then return; p = o~data["up"][1]; o~data["up"] = .array~new; l = p~data["kids"]
  do i = 1 to l~items; if l[i][1] == o then do; n = l[i][2]; l~delete(i); self~progressSets(p, "done", p~data["done"] + n, .true); self~later(o); return; end; end
::method xi_nsprogress_totalUnitCount unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["total"])
::method xi_nsprogress_completedUnitCount unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["done"])
::method xi_nsprogress_setTotalUnitCount_ unguarded
  use strict arg o, args
  self~progressSets(o, "total", self~convert(args[1], "long")); return self~void
::method xi_nsprogress_setCompletedUnitCount_ unguarded
  use strict arg o, args
  self~progressSets(o, "done", self~convert(args[1], "long")); return self~void
::method xi_nsprogress_fractionCompleted unguarded
  use strict arg o, args
  return .OcV~new("double", .OcFloat~round(self~progressPart(o)))
::method xi_nsprogress_isIndeterminate unguarded
  use strict arg o, args
  d = o~data; return self~bool(d["total"] < 0 | d["done"] < 0 | (d["total"] = 0 & d["done"] = 0))
::method xi_nsprogress_isFinished unguarded
  use strict arg o, args
  return self~bool(self~progressEnds(o))
::method xi_nsprogress_isCancelled unguarded
  use strict arg o, args
  return self~bool(o~data["off"])
::method xi_nsprogress_isCancellable unguarded
  use strict arg o, args
  return self~bool(o~data["can"])
::method xi_nsprogress_setCancellable_ unguarded
  use strict arg o, args
  v = self~truth(args[1]); if v = o~data["can"] then return self~void; self~willChange(o, "cancellable"); o~data["can"] = v; self~didChange(o, "cancellable"); return self~void
::method xi_nsprogress_isPaused unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsprogress_isPausable unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsprogress_cancel unguarded
  use strict arg o, args
  d = o~data; if \d["off"] then do; self~willChange(o, "cancelled"); d["off"] = .true; self~didChange(o, "cancelled"); end
  if d~hasIndex("handler") then do; self~note("CANCEL_HANDLER", "the cancellation handler runs at once here; the real one runs it on another queue, a little later"); self~callBlock(d["handler"], .array~new); end
  do k over d["kids"]~copy; self~xi_nsprogress_cancel(k[1], args); end; return self~void
::method xi_nsprogress_setCancellationHandler_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~put2(o, "handler", .nil); else self~putCopy(o, "handler", args[1]~v); if o~data["off"] & args[1]~v \== .nil then self~callBlock(o~data["handler"], .array~new); return self~void
::method xi_nsprogress_cancellationHandler unguarded
  use strict arg o, args
  return self~held2(o, "handler")
::method xi_nsprogress_localizedDescription unguarded
  use strict arg o, args
  if o~data~hasIndex("words") then return self~held2(o, "words"); if self~xi_nsprogress_isIndeterminate(o, args)~v then return self~ns(""); return self~ns((self~progressPart(o) * 100)~trunc || "% completed")
::method xi_nsprogress_setLocalizedDescription_ unguarded
  use strict arg o, args
  self~put2(o, "words", args[1]~v); return self~void
::method xi_nsprogress_localizedAdditionalDescription unguarded
  use strict arg o, args
  if o~data~hasIndex("more") then return self~held2(o, "more"); if self~xi_nsprogress_isIndeterminate(o, args)~v then return self~ns(""); return self~ns(self~inThrees(o~data["done"]) "of" self~inThrees(o~data["total"]))
::method xi_nsprogress_setLocalizedAdditionalDescription_ unguarded
  use strict arg o, args
  self~put2(o, "more", args[1]~v); return self~void

/* ---- a request: made and read here, sent nowhere ---- */
::method requestFor private unguarded
  use strict arg o, url, policy = 0, wait = 60
  self~boxFor(o~cls~name, o); d = o~data; self~put2(o, "url", url); d["method"] = "GET"; d["policy"] = policy; d["wait"] = wait; d["cookies"] = .true; d["fields"] = .array~new; return .OcV~new("@" || o~cls~name, o)
::method xi_nsurlrequest_init unguarded
  use strict arg o, args
  return self~requestFor(o, .nil)
::method xi_nsurlrequest_initWithURL_ unguarded
  use strict arg o, args
  return self~requestFor(o, args[1]~v)
::method xi_nsurlrequest_initWithURL_cachePolicy_timeoutInterval_ unguarded
  use strict arg o, args
  return self~requestFor(o, args[1]~v, self~convert(args[2], "ulong"), self~convert(args[3], "double"))
::method xc_nsurlrequest_requestWithURL_ unguarded
  use strict arg c, args
  return self~requestFor(self~boxFor(c~name), args[1]~v)
::method xc_nsurlrequest_requestWithURL_cachePolicy_timeoutInterval_ unguarded
  use strict arg c, args
  return self~requestFor(self~boxFor(c~name), args[1]~v, self~convert(args[2], "ulong"), self~convert(args[3], "double"))
::method xi_nsurlrequest_URL unguarded
  use strict arg o, args
  return self~held2(o, "url")
::method xi_nsurlrequest_HTTPMethod unguarded
  use strict arg o, args
  return self~ns(o~data["method"])
::method xi_nsurlrequest_HTTPBody unguarded
  use strict arg o, args
  return self~held2(o, "body")
::method xi_nsurlrequest_timeoutInterval unguarded
  use strict arg o, args
  return .OcV~new("double", o~data["wait"])
::method xi_nsurlrequest_cachePolicy unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["policy"])
::method xi_nsurlrequest_HTTPShouldHandleCookies unguarded
  use strict arg o, args
  return self~bool(o~data["cookies"])
::method xi_nsurlrequest_allHTTPHeaderFields unguarded
  use strict arg o, args
  d = self~freshTable(.nil); do f over o~data["fields"]; self~tablePut(d, self~strObj(f[1]), self~strObj(f[2])); end; return .OcV~new("@NSDictionary", d)
::method headerAt private unguarded
  use strict arg o, n
  do i = 1 to o~data["fields"]~items; if o~data["fields"][i][1]~lower == n~lower then return i; end; return 0
::method xi_nsurlrequest_valueForHTTPHeaderField_ unguarded
  use strict arg o, args
  i = self~headerAt(o, self~text(args[1]~v)); if i = 0 then return .OcV~new("@NSString", .nil); return self~ns(o~data["fields"][i][2])
::method headerSet private unguarded
  use strict arg o, n, v, more
  l = o~data["fields"]; i = self~headerAt(o, n)
  if i > 0 then do; if v == .nil then l~delete(i); else if more then l[i] = .array~of(l[i][1], l[i][2] || "," || v); else l[i] = .array~of(l[i][1], v); return; end
  if v == .nil then return
  if wordpos(n~lower, "accept accept-charset accept-encoding accept-language authorization cache-control connection content-encoding content-length content-type cookie date host if-modified-since if-none-match origin range referer user-agent") > 0 then do; c = ""; do w over n~lower~makeArray("-"); c = c || "-" || w~left(1)~upper || w~substr(2); end; n = c~substr(2); end
  l~append(.array~of(n, v))
::method xi_nsmutableurlrequest_setValue_forHTTPHeaderField_ unguarded
  use strict arg o, args
  v = .nil; if args[1]~v \== .nil then v = self~text(args[1]~v); self~headerSet(o, self~text(args[2]~v), v, .false); return self~void
::method xi_nsmutableurlrequest_addValue_forHTTPHeaderField_ unguarded
  use strict arg o, args
  self~headerSet(o, self~text(args[2]~v), self~text(args[1]~v), .true); return self~void
::method xi_nsmutableurlrequest_setAllHTTPHeaderFields_ unguarded
  use strict arg o, args
  o~data["fields"] = .array~new; if args[1]~v \== .nil then do; t = args[1]~v~data; do i = 1 to t~keys~items; self~headerSet(o, self~text(t~keys[i]), self~text(t~values[i]), .false); end; end; return self~void
::method xi_nsmutableurlrequest_setURL_ unguarded
  use strict arg o, args
  self~put2(o, "url", args[1]~v); return self~void
::method xi_nsmutableurlrequest_setHTTPMethod_ unguarded
  use strict arg o, args
  o~data["method"] = "GET"; if args[1]~v \== .nil then o~data["method"] = self~text(args[1]~v); return self~void
::method xi_nsmutableurlrequest_setHTTPBody_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~put2(o, "body", .nil); else self~put2(o, "body", self~dataOf(args[1]~v~data~string)~v); return self~void
::method xi_nsmutableurlrequest_setTimeoutInterval_ unguarded
  use strict arg o, args
  o~data["wait"] = self~convert(args[1], "double"); return self~void
::method xi_nsmutableurlrequest_setCachePolicy_ unguarded
  use strict arg o, args
  o~data["policy"] = self~convert(args[1], "ulong"); return self~void
::method xi_nsmutableurlrequest_setHTTPShouldHandleCookies_ unguarded
  use strict arg o, args
  o~data["cookies"] = self~truth(args[1]); return self~void
::method requestAs private unguarded
  use strict arg o, cls
  n = self~create(cls); f = o~data; self~requestFor(n, .nil); if f~hasIndex("url") then self~put2(n, "url", f["url"]); if f~hasIndex("body") then self~put2(n, "body", f["body"]); if f~hasIndex("props") then self~put2(n, "props", f["props"])
  do k over .array~of("method", "policy", "wait", "cookies"); n~data[k] = f[k]; end; n~data["fields"] = f["fields"]~copy; return self~owned(n, "@" || cls)
::method xi_nsurlrequest_copyWithZone_ unguarded
  use strict arg o, args
  return self~requestAs(o, "NSURLRequest")
::method xi_nsurlrequest_copy unguarded
  use strict arg o, args
  return self~requestAs(o, "NSURLRequest")
::method xi_nsurlrequest_mutableCopyWithZone_ unguarded
  use strict arg o, args
  return self~requestAs(o, "NSMutableURLRequest")
::method xi_nsurlrequest_mutableCopy unguarded
  use strict arg o, args
  return self~requestAs(o, "NSMutableURLRequest")
::method requestText private unguarded
  use strict arg o
  d = o~data; s = d["method"] d["policy"] d["wait"] d["cookies"]; if d~hasIndex("url") then s = s self~plain(d["url"]); if d~hasIndex("body") then s = s d["body"]~data~string; l = .array~new; do f over d["fields"]; l~append(f[1]~lower || ":" || f[2]); end; return s || "0a"x || l~sort~toString
::method xi_nsurlrequest_isEqual_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSURLRequest") then return self~bool(.false); return self~bool(self~requestText(o) == self~requestText(args[1]~v))
::method xi_nsurlrequest_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~requestText(o)~length)
::method xi_nsurlrequest_description unguarded
  use strict arg o, args
  u = "(null)"; if o~data~hasIndex("url") then u = self~plain(o~data["url"]); return self~ns("<" || o~cls~name || ":" self~address(o) || "> { URL:" u "}")

/* ---- sizes in words: no digits behind the point for KB, one for MB, two from GB on ---- */
::constant sizeUnits "bytes KB MB GB TB PB EB ZB YB"
::method xi_nsbytecountformatter_init unguarded
  use strict arg o, args
  self~boxFor("NSByteCountFormatter", o); d = o~data; d["style"] = 0; d["units"] = 0; d["words"] = .true; d["unit"] = .true; d["count"] = .true; d["exact"] = .false; d["adaptive"] = .true; d["pad"] = .false; return .OcV~new("@NSByteCountFormatter", o)
::method inThrees private unguarded
  use strict arg n
  s = abs(n); parse var s w "." f; r = ""; do while w~length > 3; r = "," || w~right(3) || r; w = w~left(w~length - 3); end; r = w || r; if f \== "" then r = r || "." || f; if n < 0 then r = "-" || r; return r
::method sized private unguarded
  use strict arg d, n
  numeric digits 40; b = 1000; if d["style"] = 1 | d["style"] = 3 then b = 1024; a = abs(n); u = d["units"] // 65536; if u = 0 then u = 65535
  if a = 0 & d["words"] & d["unit"] & d["count"] then do; if u // 2 = 0 | d["units"] = 0 then return "Zero KB"; return "Zero bytes"; end
  at = -1; do i = 0 to 8; if u % 2 ** i // 2 = 0 then iterate; if at < 0 | a >= b ** i then at = i; end; if at < 0 then self~refuse("NOT_HERE", "a size in none of the units")
  digits = 0; if d["adaptive"] then do; if at = 2 then digits = 1; if at > 2 then digits = 2; end; else if at > 0 then do; w = (a / b ** at)~trunc~length; digits = max(0, 3 - w); end
  v = a / b ** at; f = 10 ** digits; q = (v * f)~trunc; rest = v * f - q; if rest > 0.5 | (rest = 0.5 & q // 2 = 1) then q = q + 1; v = q / f
  s = self~inThrees(v); if d["pad"] & digits > 0 then do; parse var s w "." z; s = w || "." || z~left(digits, "0"); end; if n < 0 then s = "-" || s
  name = self~sizeUnits~word(at + 1); if at = 0 & a = 1 then name = "byte"
  r = ""; if d["count"] then r = s; if d["unit"] then r = (r name)~strip; if d["exact"] & at > 0 then r = r "(" || self~inThrees(n) "bytes)"; return r
::method xi_nsbytecountformatter_stringFromByteCount_ unguarded
  use strict arg o, args
  return self~ns(self~sized(o~data, self~convert(args[1], "long")))
::method xi_nsbytecountformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  if \self~boxed(args[1]~v) then return .OcV~new("@NSString", .nil); return self~ns(self~sized(o~data, self~convert(args[1]~v~data, "long")))
::method xc_nsbytecountformatter_stringFromByteCount_countStyle_ unguarded
  use strict arg c, args
  o = self~boxFor("NSByteCountFormatter"); self~xi_nsbytecountformatter_init(o, args); o~data["style"] = self~convert(args[2], "long"); return self~ns(self~sized(o~data, self~convert(args[1], "long")))
::method xi_nsbytecountformatter_countStyle unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["style"])
::method xi_nsbytecountformatter_setCountStyle_ unguarded
  use strict arg o, args
  o~data["style"] = self~convert(args[1], "long"); return self~void
::method xi_nsbytecountformatter_allowedUnits unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["units"])
::method xi_nsbytecountformatter_setAllowedUnits_ unguarded
  use strict arg o, args
  o~data["units"] = self~convert(args[1], "ulong"); return self~void
::method xi_nsbytecountformatter_allowsNonnumericFormatting unguarded
  use strict arg o, args
  return self~bool(o~data["words"])
::method xi_nsbytecountformatter_setAllowsNonnumericFormatting_ unguarded
  use strict arg o, args
  o~data["words"] = self~truth(args[1]); return self~void
::method xi_nsbytecountformatter_includesUnit unguarded
  use strict arg o, args
  return self~bool(o~data["unit"])
::method xi_nsbytecountformatter_setIncludesUnit_ unguarded
  use strict arg o, args
  o~data["unit"] = self~truth(args[1]); return self~void
::method xi_nsbytecountformatter_includesCount unguarded
  use strict arg o, args
  return self~bool(o~data["count"])
::method xi_nsbytecountformatter_setIncludesCount_ unguarded
  use strict arg o, args
  o~data["count"] = self~truth(args[1]); return self~void
::method xi_nsbytecountformatter_includesActualByteCount unguarded
  use strict arg o, args
  return self~bool(o~data["exact"])
::method xi_nsbytecountformatter_setIncludesActualByteCount_ unguarded
  use strict arg o, args
  o~data["exact"] = self~truth(args[1]); return self~void
::method xi_nsbytecountformatter_isAdaptive unguarded
  use strict arg o, args
  return self~bool(o~data["adaptive"])
::method xi_nsbytecountformatter_setAdaptive_ unguarded
  use strict arg o, args
  o~data["adaptive"] = self~truth(args[1]); return self~void
::method xi_nsbytecountformatter_zeroPadsFractionDigits unguarded
  use strict arg o, args
  return self~bool(o~data["pad"])
::method xi_nsbytecountformatter_setZeroPadsFractionDigits_ unguarded
  use strict arg o, args
  o~data["pad"] = self~truth(args[1]); return self~void

/* ---- XML, told piece by piece ---- */
::method xi_nsxmlparser_init unguarded
  use strict arg o, args
  return .OcV~new("@NSXMLParser", .nil)
::method xi_nsxmlparser_initWithData_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSXMLParser", .nil); self~boxFor("NSXMLParser", o); o~data["text"] = args[1]~v~data~string; o~data["at"] = 1; o~data["stop"] = .false; return .OcV~new("@NSXMLParser", o)
::method xi_nsxmlparser_initWithContentsOfURL_ unguarded
  use strict arg o, args
  s = self~readFile(self~send(args[1], "path", .array~new)~v, self~noError); if s == .nil then return .OcV~new("@NSXMLParser", .nil); return self~xi_nsxmlparser_initWithData_(o, .array~of(self~dataOf(s)))
::method xi_nsxmlparser_initWithStream_ unguarded
  use strict arg o, args
  d = args[1]~v~data; if d["state"] = 0 then self~xi_nsstream_open(args[1]~v, .array~new); return self~xi_nsxmlparser_initWithData_(o, .array~of(self~dataOf(d["text"]~substr(d["at"] + 1))))
::method xi_nsxmlparser_delegate unguarded
  use strict arg o, args
  return self~xi_nsstream_delegate(o, args)
::method xi_nsxmlparser_setDelegate_ unguarded
  use strict arg o, args
  return self~xi_nsstream_setDelegate_(o, args)
::method xi_nsxmlparser_abortParsing unguarded
  use strict arg o, args
  o~data["stop"] = .true; return self~void
::method xi_nsxmlparser_parserError unguarded
  use strict arg o, args
  return self~held2(o, "error")
::method xi_nsxmlparser_lineNumber unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["text"]~left(max(0, o~data["at"] - 1))~countStr("0a"x) + 1)
::method xi_nsxmlparser_columnNumber unguarded
  use strict arg o, args
  t = o~data["text"]~left(max(0, o~data["at"] - 1)); return .OcV~new("long", t~length - t~lastPos("0a"x) + 1)
::method xi_nsxmlparser_shouldProcessNamespaces unguarded
  use strict arg o, args
  return self~flagAt(o, "spaces")
::method xi_nsxmlparser_setShouldProcessNamespaces_ unguarded
  use strict arg o, args
  o~data["spaces"] = self~truth(args[1]); return self~void
::method xi_nsxmlparser_shouldReportNamespacePrefixes unguarded
  use strict arg o, args
  return self~flagAt(o, "prefixes")
::method xi_nsxmlparser_setShouldReportNamespacePrefixes_ unguarded
  use strict arg o, args
  if self~truth(args[1]) then self~refuse("NOT_HERE", "shouldReportNamespacePrefixes"); return self~void
::method xi_nsxmlparser_shouldResolveExternalEntities unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsxmlparser_setShouldResolveExternalEntities_ unguarded
  use strict arg o, args
  if self~truth(args[1]) then self~refuse("NOT_HERE", "shouldResolveExternalEntities: there is nothing outside to resolve"); return self~void
::method xmlTell private unguarded
  use strict arg o, sel, args
  if \o~data~hasIndex("delegate") then return; args~insert(self~selfAs(o), .nil); self~toldTo(o~data["delegate"][1], sel, args)
::method xmlFails private unguarded
  use strict arg o, code
  e = self~errorNow("NSXMLParserErrorDomain", code, "The operation couldn" || "e28099"x || "t be completed. (NSXMLParserErrorDomain error" code || ".)"); self~put2(o, "error", e); o~data["stop"] = .true
  if code \= 512 then self~xmlTell(o, "parser:parseErrorOccurred:", .array~of(.OcV~new("@NSError", e)))
::method xmlSign private unguarded                  /* what stands between & and ; or .nil */
  use strict arg n
  i = wordpos(n, "lt gt amp quot apos"); if i > 0 then return "<>&""'"~subchar(i)
  if n~left(1) \== "#" then return .nil; h = n~substr(2); if h~left(1) == "x" then do; h = h~substr(2); if h == "" | \h~datatype("X") then return .nil; h = x2d(h); end; if \h~datatype("W") then return .nil
  if h < 128 then return d2c(h); if h < 2048 then return d2c(192 + h % 64) || d2c(128 + h // 64); if h < 65536 then return d2c(224 + h % 4096) || d2c(128 + h % 64 // 64) || d2c(128 + h // 64)
  return d2c(240 + h % 262144) || d2c(128 + h % 4096 // 64) || d2c(128 + h % 64 // 64) || d2c(128 + h // 64)
::method xmlPours private unguarded
  use strict arg o, t
  n = 0
  do while t \== ""
    if o~data["stop"] then return
    p = t~pos("&"); if p = 0 then do; self~xmlTell(o, "parser:foundCharacters:", .array~of(self~ns(t))); n = n + 1; leave; end
    if p > 1 then do; self~xmlTell(o, "parser:foundCharacters:", .array~of(self~ns(t~left(p - 1)))); n = n + 1; t = t~substr(p); iterate; end
    e = t~pos(";"); if e = 0 then do; self~xmlFails(o, 23); return; end; x = self~xmlSign(t~substr(2, e - 2)); if x == .nil then do; self~xmlFails(o, 26); return; end
    self~xmlTell(o, "parser:foundCharacters:", .array~of(self~ns(x))); n = n + 1; t = t~substr(e + 1)
  end
  if n > 1 then self~note("XML_PIECES", "one run of text came to foundCharacters: in" n "pieces, and it may come in others elsewhere: collect them until didEndElement:")
::method xmlName private unguarded
  use strict arg s, i
  j = i; do while j <= s~length; c = s~subchar(j); if c~datatype("A") | "_:-."~pos(c) > 0 | c >> "7f"x then j = j + 1; else leave; end; n = s~substr(i, j - i); if n \== "" then if "0123456789-."~pos(n~left(1)) > 0 then return ""; return n
::method xi_nsxmlparser_parse unguarded
  use strict arg o, args
  d = o~data; s = d["text"]~changeStr("0d0a"x, "0a"x)~changeStr("0d"x, "0a"x); d["text"] = s; d["at"] = 1; d["stop"] = .false; white = "20090a"x
  if s~left(3) == "efbbbf"x then d["at"] = 4
  if s~strip == "" then do; self~xmlFails(o, 4); return self~bool(.false); end
  self~keep(o); self~xmlTell(o, "parserDidStartDocument:", .array~new); open = .array~new; seen = .false; i = d["at"]
  do while i <= s~length & \d["stop"]
    p = s~pos("<", i); if p = 0 then p = s~length + 1
    if p > i then do
      t = s~substr(i, p - i); d["at"] = p
      if open~items > 0 then self~xmlPours(o, t); else if t~translate("", white, "ff"x)~space(0)~changeStr("ff"x, "") \== "" then do; d["at"] = i; self~xmlFails(o, word("5 4", 1 + (\seen))); leave; end
      i = p; iterate
    end
    select
      when s~substr(i, 4) == "<!--" then do; e = s~pos("-->", i + 4); if e = 0 then do; self~xmlFails(o, 45); leave; end; d["at"] = e + 3; self~xmlTell(o, "parser:foundComment:", .array~of(self~ns(s~substr(i + 4, e - i - 4)))); i = e + 3; end
      when s~substr(i, 9) == "<![CDATA[" then do; e = s~pos("]]>", i); if e = 0 | open~items = 0 then do; self~xmlFails(o, 63); leave; end; d["at"] = e + 3; x = s~substr(i + 9, e - i - 9)
        if d~hasIndex("delegate") then do; if self~finds2(d["delegate"][1]~cls, "parser:foundCDATA:") then self~xmlTell(o, "parser:foundCDATA:", .array~of(self~dataOf(x))); else if x \== "" then self~xmlTell(o, "parser:foundCharacters:", .array~of(self~ns(x))); end; i = e + 3; end
      when s~substr(i, 2) == "<?" then do; e = s~pos("?>", i); if e = 0 then do; self~xmlFails(o, 47); leave; end; x = s~substr(i + 2, e - i - 2); d["at"] = e + 2; parse var x n y
        if n == "xml" then do; parse var x "encoding=" y; c = y~substr(2, max(0, y~pos(y~left(1), 2) - 2)); if x~pos("encoding=") > 0 & wordpos(c~upper, "UTF-8 US-ASCII ASCII") = 0 then self~refuse("NOT_HERE", "XML in" c || ": UTF-8 is here"); end
        else self~xmlTell(o, "parser:foundProcessingInstructionWithTarget:data:", .array~of(self~ns(n), self~ns(y~strip("L")))); i = e + 2; end
      when s~substr(i, 9) == "<!DOCTYPE" then do; e = s~pos(">", i); if e = 0 then do; self~xmlFails(o, 61); leave; end; if s~substr(i, e - i)~pos("[") > 0 then self~refuse("NOT_HERE", "a DOCTYPE with declarations in it"); i = e + 1; end
      when s~substr(i, 2) == "</" then do
        n = self~xmlName(s, i + 2); j = i + 2 + n~length; do while j <= s~length; if white~pos(s~subchar(j)) = 0 then leave; j = j + 1; end
        if s~substr(j, 1) \== ">" then do; self~xmlFails(o, 73); leave; end; d["at"] = j + 1
        if open~items = 0 then do; self~xmlFails(o, 5); leave; end; if open~lastItem[1] \== n then do; self~xmlFails(o, 76); leave; end
        f = open~delete(open~items); self~xmlTell(o, "parser:didEndElement:namespaceURI:qualifiedName:", f[2]~copy); do y over f[2]; if y~v~isA(.OcObject) then self~drop(y~v); end; i = j + 1
      end
      otherwise do
        n = self~xmlName(s, i + 1); if n == "" then do; self~xmlFails(o, 68); leave; end; if open~items = 0 & seen then do; self~xmlFails(o, 5); leave; end
        j = i + 1 + n~length; at = .array~new; bad = 0; empty = .false; names = .set~new
        do forever
          k = j; do while j <= s~length; if white~pos(s~subchar(j)) = 0 then leave; j = j + 1; end
          if j > s~length then do; bad = 73; leave; end
          if s~subchar(j) == ">" then do; j = j + 1; leave; end; if s~substr(j, 2) == "/>" then do; empty = .true; j = j + 2; leave; end
          if j = k then do; bad = 65; leave; end
          a = self~xmlName(s, j); if a == "" then do; bad = 68; leave; end; j = j + a~length; do while j <= s~length; if white~pos(s~subchar(j)) = 0 then leave; j = j + 1; end
          if s~substr(j, 1) \== "=" then do; bad = 41; leave; end; j = j + 1; do while j <= s~length; if white~pos(s~subchar(j)) = 0 then leave; j = j + 1; end
          q = s~substr(j, 1); if q \== '"' & q \== "'" then do; bad = 39; leave; end; e = s~pos(q, j + 1); if e = 0 then do; bad = 40; leave; end
          v = s~substr(j + 1, e - j - 1); if v~pos("<") > 0 then do; bad = 38; leave; end; v = v~translate("  ", "0a09"x); r = ""
          do while v~pos("&") > 0; parse var v x "&" y ";" z; w = self~xmlSign(y); if v~pos(";") = 0 then do; bad = 23; leave; end; if w == .nil then do; bad = 26; leave; end; r = r || x || w; v = z; end
          if bad > 0 then leave; if names~hasIndex(a) then do; bad = 42; leave; end; names~put(a); at~append(.array~of(a, r || v)); j = e + 1
        end
        if bad > 0 then do; self~xmlFails(o, bad); leave; end
        d["at"] = j; seen = .true; what = self~xmlSpaces(o, n, at, open); t = self~freshTable(.nil); do x over what[4]; self~tablePut(t, self~strObj(x[1]), self~strObj(x[2])); end
        self~keep(t); told = .array~of(self~ns(what[1]), self~nilOr(what[2]), self~nilOr(what[3])); f = .array~of(n, told~copy, what[5])
        self~xmlTell(o, "parser:didStartElement:namespaceURI:qualifiedName:attributes:", .array~of(told[1], told[2], told[3], .OcV~new("@NSDictionary", t))); self~drop(t)
        if empty then do; if \d["stop"] then self~xmlTell(o, "parser:didEndElement:namespaceURI:qualifiedName:", f[2]~copy); end; else do; do y over f[2]; if y~v~isA(.OcObject) then self~keep(y~v); end; open~append(f); end
        i = j
      end
    end
  end
  if \d["stop"] then do; if open~items > 0 then self~xmlFails(o, 77); else if \seen then self~xmlFails(o, 4); else self~xmlTell(o, "parserDidEndDocument:", .array~new); end
  else if \d~hasIndex("error") then self~xmlFails(o, 512)
  do f over open; do y over f[2]; if y~v~isA(.OcObject) then self~later(y~v); end; end; ok = \d~hasIndex("error"); self~later(o); return self~bool(ok)
::method nilOr private unguarded
  use strict arg s
  if s == .nil then return .OcV~new("@NSString", .nil); return self~ns(s)
::method xmlSpaces private unguarded                /* [name, URI, qualified name, attributes, prefixes] */
  use strict arg o, n, at, open
  if \self~flagAt(o, "spaces")~v then return .array~of(n, .nil, .nil, at, .nil)
  m = .directory~new; if open~items > 0 then m = open~lastItem[3]~copy; l = .array~new
  do a over at; if a[1] == "xmlns" then m[":"] = a[2]; else if a[1]~startsWith("xmlns:") then m[a[1]~substr(7)] = a[2]; else l~append(a); end
  p = ":"; q = n; if n~pos(":") > 0 then parse var n p ":" q; u = .nil; if m~hasIndex(p) then u = m[p]; else if p \== ":" then do; self~note("XML_PREFIX", "the prefix" p "has no namespace"); q = n; end; if u == .nil then u = ""; return .array~of(q, u, n, l, m)

/* ---- looking for bytes ---- */
::constant FI_NSData "rangeOfData:options:range:"
::method xi_nsdata_rangeOfData_options_range_ unguarded
  use strict arg o, args
  s = o~data~string; r = self~rangeIn(args[3], s~length, "NSData"); f = args[1]~v~data~string; how = args[2]~v; t = s~substr(r[1] + 1, r[2]); p = 0
  if f \== "" & f~length <= t~length then do
    if how % 2 // 2 = 1 then do; if how // 2 = 1 then p = (t~right(f~length) == f) * (t~length - f~length + 1); else p = (t~left(f~length) == f) + 0; end
    else if how // 2 = 1 then p = t~lastPos(f); else p = t~pos(f)
  end
  if p = 0 then return self~range2(9223372036854775807, 0); return self~range2(r[1] + p - 1, f~length)
::constant FI_NSMutableData "replaceBytesInRange:withBytes: replaceBytesInRange:withBytes:length: resetBytesInRange:"
::method bytesSwapped private unguarded
  use strict arg o, r, s
  if \o~data~isA(.mutableBuffer) then o~data = .mutableBuffer~new(o~data~string)
  k = o~data~length; g = min(r[2], k - r[1]); self~unlend(o, k - g + s~length)
  if g = s~length then do; if g > 0 then o~data~overlay(s, r[1] + 1); end
  else do; if g > 0 then o~data~delete(r[1] + 1, g); if s \== "" then o~data~insert(s, r[1]); end
  return self~changed(o)
::method xi_nsmutabledata_replaceBytesInRange_withBytes_length_ unguarded
  use strict arg o, args
  r = self~rangeIn(args[1], o~data~length, "NSMutableData"); n = self~convert(args[3], "ulong"); s = ""
  if n > 0 then s = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", .array~of(args[2], args[3]))~v~data~string; return self~bytesSwapped(o, r, s)
::method xi_nsmutabledata_replaceBytesInRange_withBytes_ unguarded
  use strict arg o, args
  r = self~rangeIn(args[1], 2 ** 62, "NSMutableData"); if r[1] > o~data~length then self~rangeIn(args[1], o~data~length, "NSMutableData")
  s = ""; if r[2] > 0 then s = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", .array~of(args[2], .OcV~new("ulong", r[2])))~v~data~string; return self~bytesSwapped(o, r, s)
::method xi_nsmutabledata_resetBytesInRange_ unguarded
  use strict arg o, args
  r = self~rangeIn(args[1], 100000000, "NSMutableData"); return self~bytesSwapped(o, r, "00"x~copies(r[2]))
