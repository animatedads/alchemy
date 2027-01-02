/* OcKeep.cls -- what outlives an object or a run: archives of the classes of Foundation, property
 *  lists in all three forms, the user defaults; and what the tests of GNUstep found missing.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-27. */
::requires "OcWide.cls"
::options digits 60

::class OcKeep public subclass OcWide
::constant module_version "0.39"
::constant module_lastChanged "2026-12-27"
::constant KC_NSURL "supportsSecureCoding"
::constant KC_NSUUID "supportsSecureCoding"
::constant KC_NSIndexSet "supportsSecureCoding"
::constant KC_NSIndexPath "supportsSecureCoding"
::constant KC_NSLocale "supportsSecureCoding"
::constant KC_NSTimeZone "supportsSecureCoding"
::constant KC_NSCalendar "supportsSecureCoding"
::constant KC_NSCharacterSet "supportsSecureCoding"
::constant KC_NSDateComponents "supportsSecureCoding"
::constant KC_NSValue "supportsSecureCoding"
::constant KC_NSMeasurement "supportsSecureCoding"
::constant KC_NSDateInterval "supportsSecureCoding"
::constant KC_NSPersonNameComponents "supportsSecureCoding"
::constant KC_NSRegularExpression "supportsSecureCoding"
::constant KC_NSURLQueryItem "supportsSecureCoding"
::constant KC_NSISO8601DateFormatter "supportsSecureCoding"
::constant KC_NSUnit "supportsSecureCoding"
::constant KC_NSArray "supportsSecureCoding"
::constant KC_NSDictionary "supportsSecureCoding"
::constant KC_NSSet "supportsSecureCoding"
::constant KC_NSString "supportsSecureCoding stringWithCString:"
::constant KC_NSData "supportsSecureCoding"
::constant KC_NSDate "supportsSecureCoding"
::constant KC_NSError "supportsSecureCoding"
::constant KC_NSAttributedString "supportsSecureCoding"
::constant KC_NSSortDescriptor "supportsSecureCoding"
::constant KC_NSNull "supportsSecureCoding"
::constant KC_NSException "supportsSecureCoding"
::constant KI_NSKeyedArchiver "setClassName:forClass: classNameForClass: outputFormat setOutputFormat: encodeConditionalObject:forKey: encodeBytes:length:forKey:"
::constant KC_NSKeyedArchiver "setClassName:forClass: classNameForClass:"
::constant KI_NSKeyedUnarchiver "setClass:forClassName: classForClassName: decodingFailurePolicy setDecodingFailurePolicy: decodeBytesForKey:returnedLength: decodeTopLevelObjectForKey:error: decodeTopLevelObjectOfClass:forKey:error: decodeTopLevelObjectOfClasses:forKey:error: decodeArrayOfObjectsOfClass:forKey: decodeArrayOfObjectsOfClasses:forKey: decodeDictionaryWithKeysOfClass:objectsOfClass:forKey: decodePropertyListForKey: failWithError:"
::constant KC_NSKeyedUnarchiver "setClass:forClassName: classForClassName: unarchivedDictionaryWithKeysOfClasses:objectsOfClasses:fromData:error:"
::constant KI_NSSortDescriptor "isEqual: hash"
::constant KC_NSPropertyListSerialization "propertyListWithData:options:format:error: dataWithPropertyList:format:options:error: propertyList:isValidForFormat:"
::constant KI_NSString "propertyList propertyListFromStringsFileFormat initWithCString: cString cStringLength stringByAddingPercentEscapesUsingEncoding: stringByReplacingPercentEscapesUsingEncoding:"
::constant KI_NSDictionary "descriptionInStringsFileFormat"
::constant KI_NSMutableOrderedSet "insertObjects:atIndexes:"
::constant KI_NSUserDefaults "valueForKey: setValue:forKey:"
::constant KI_NSOperationQueue "init setSuspended: isSuspended"
::constant KC_NSOperationQueue "currentQueue"
::constant KI_NSDateFormatter "stringForObjectValue: getObjectValue:forString:errorDescription:"
::constant KI_NSISO8601DateFormatter "stringForObjectValue: getObjectValue:forString:errorDescription:"
::constant KI_NSMeasurementFormatter "stringForObjectValue:"
::constant KI_NSPersonNameComponentsFormatter "stringForObjectValue:"
::constant KI_NSDateIntervalFormatter "stringForObjectValue:"
::constant KI_NSDateComponents "isLeapMonth setLeapMonth:"
::constant KI_NSObject "performSelector:onThread:withObject:waitUntilDone:"
::constant KC_NSTimer "timerWithTimeInterval:invocation:repeats: scheduledTimerWithTimeInterval:invocation:repeats:"
::constant KI_NSCache "evictsObjectsWithDiscardedContent setEvictsObjectsWithDiscardedContent:"
::constant KI_NSHashTable "isEqual:"
::constant KI_NSMapTable "isEqual:"
::constant KI_NSNull "valueForKey:"
::constant KI_NSNumber "decimalValue"
::constant KI_NSDecimalNumber "decimalValue initWithDecimal:"
::constant KC_NSDecimalNumber "decimalNumberWithDecimal:"
::constant KI_NSScanner "scanDecimal:"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "KI_"; if ofClass then k = "KC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  return l
::constant keepAnswers "supportsSecureCoding=bool setClassName:forClass:=void setClass:forClassName:=void classForClassName:=# decodingFailurePolicy=long setDecodingFailurePolicy:=void outputFormat=ulong setOutputFormat:=void isEqual:=bool hash=ulong propertyList:isValidForFormat:=bool insertObjects:atIndexes:=void setValue:forKey:=void getObjectValue:forString:errorDescription:=bool isLeapMonth=bool setLeapMonth:=void performSelector:onThread:withObject:waitUntilDone:=void cString=cstr cStringLength=ulong evictsObjectsWithDiscardedContent=bool setEvictsObjectsWithDiscardedContent:=void encodeConditionalObject:forKey:=void encodeBytes:length:forKey:=void decodeBytesForKey:returnedLength:=^void failWithError:=void setSuspended:=void isSuspended=bool decimalValue=N scanDecimal:=bool"
::method nativeAnswer unguarded
  use strict arg sel
  p = (" "self~keepAnswers" ")~pos(" "sel"="); if p > 0 then return self~keepAnswers~substr(p + sel~length + 1)~word(1)
  return self~nativeAnswer:super(sel)

::method xc_nsurl_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsuuid_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsindexset_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsindexpath_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nslocale_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nstimezone_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nscalendar_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nscharacterset_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsdatecomponents_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsvalue_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsmeasurement_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsdateinterval_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nspersonnamecomponents_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsregularexpression_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsurlqueryitem_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsiso8601dateformatter_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsunit_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsarray_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsdictionary_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsset_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsstring_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsdata_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsdate_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nserror_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsattributedstring_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nssortdescriptor_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsnull_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xc_nsexception_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xi_nskeyedarchiver_setClassName_forClass_ unguarded
  use strict arg o, args
  n = self~namesFor(o, "w"); if args[1]~v == .nil then n~remove(args[2]~v); else n[args[2]~v] = self~text(args[1]~v); return self~void
::method xi_nskeyedarchiver_classNameForClass_ unguarded
  use strict arg o, args
  n = self~namesFor(o, "w"); if n~hasIndex(args[1]~v) then return self~ns(n[args[1]~v]); return .OcV~new("@NSString", .nil)
::method xc_nskeyedarchiver_setClassName_forClass_ unguarded
  use strict arg c, args
  n = self~namesFor(.nil, "w"); if args[1]~v == .nil then n~remove(args[2]~v); else n[args[2]~v] = self~text(args[1]~v); return self~void
::method xc_nskeyedarchiver_classNameForClass_ unguarded
  use strict arg c, args
  n = self~namesFor(.nil, "w"); if n~hasIndex(args[1]~v) then return self~ns(n[args[1]~v]); return .OcV~new("@NSString", .nil)
::method xi_nskeyedunarchiver_setClass_forClassName_ unguarded
  use strict arg o, args
  n = self~namesFor(o, "r"); k = self~text(args[2]~v); if args[1]~v == .nil then n~remove(k); else n[k] = args[1]~v; return self~void
::method xi_nskeyedunarchiver_classForClassName_ unguarded
  use strict arg o, args
  n = self~namesFor(o, "r"); k = self~text(args[1]~v); if n~hasIndex(k) then return .OcV~new("#", n[k]); return .OcV~new("#", .nil)
::method xc_nskeyedunarchiver_setClass_forClassName_ unguarded
  use strict arg c, args
  n = self~namesFor(.nil, "r"); k = self~text(args[2]~v); if args[1]~v == .nil then n~remove(k); else n[k] = args[1]~v; return self~void
::method xc_nskeyedunarchiver_classForClassName_ unguarded
  use strict arg c, args
  n = self~namesFor(.nil, "r"); k = self~text(args[1]~v); if n~hasIndex(k) then return .OcV~new("#", n[k]); return .OcV~new("#", .nil)
::method xi_nskeyedunarchiver_decodingFailurePolicy unguarded
  use strict arg o, args
  return .OcV~new("long", o~data~hasIndex("policy"))
::method xi_nskeyedunarchiver_setDecodingFailurePolicy_ unguarded
  use strict arg o, args
  o~data~remove("policy"); if self~convert(args[1], "long") = 1 then o~data["policy"] = 1; return self~void
::method xi_nskeyedarchiver_outputFormat unguarded
  use strict arg o, args
  n = 200; if o~data~hasIndex("format") then n = o~data["format"]; return .OcV~new("ulong", n)
::method xi_nskeyedarchiver_setOutputFormat_ unguarded
  use strict arg o, args
  o~data["format"] = self~convert(args[1], "ulong"); return self~void
::method xc_nskeyedunarchiver_unarchivedDictionaryWithKeysOfClasses_objectsOfClasses_fromData_error_ unguarded
  use strict arg c, args
  l = .array~of(self~classNamed("NSDictionary")); l~appendAll(self~partsOf2(args[1]~v)); l~appendAll(self~partsOf2(args[2]~v)); x = self~send(.OcV~new("#", c), "unarchivedObjectOfClasses:fromData:error:", .array~of(self~send(.OcV~new("#", self~classNamed("NSSet")), "setWithArray:", .array~of(self~arrayOf(l))), args[3], args[4])); return x
::method xi_nssortdescriptor_isEqual_ unguarded
  use strict arg o, args
  x = args[1]~v; if x == o then return self~bool(.true); if x == .nil then return self~bool(.false); if \self~kindOf(x, "NSSortDescriptor") then return self~bool(.false); a = o~data; b = x~data; if a~hasIndex("by") | b~hasIndex("by") | a["up"] \= b["up"] | a["sel"] \== b["sel"] | a~hasIndex("key") \= b~hasIndex("key") then return self~bool(.false); if \a~hasIndex("key") then return self~bool(.true); return self~bool(self~same(a["key"], b["key"]))
::method xi_nssortdescriptor_hash unguarded
  use strict arg o, args
  if o~data~hasIndex("key") then return self~send(.OcV~new("@", o~data["key"]), "hash", .array~new); return .OcV~new("ulong", 1)
::method xc_nspropertylistserialization_propertyListWithData_options_format_error_ unguarded
  use strict arg c, args
  x = .nil; if args[1]~v \== .nil then x = self~anyPlist(args[1], self~convert(args[2], "ulong")); if x == .nil then do; self~failed(args[4], "NSCocoaErrorDomain", 3840, "The data couldn" || "e28099"x || "t be read because it isn" || "e28099"x || "t in the correct format."); return self~nilObject; end; self~answerAt(args[3], .OcV~new("ulong", self~plistForm)); return .OcV~new("@", x)
::method xc_nspropertylistserialization_dataWithPropertyList_format_options_error_ unguarded
  use strict arg c, args
  f = self~convert(args[2], "ulong"); if f = 100 then return self~xc_nspropertylistserialization_dataWithPropertyList_format_options_error_:super(c, args); s = .nil; if f = 200 then s = self~asBinary(args[1]~v); if s \== .nil then return self~dataOf(s); self~failed(args[4], "NSCocoaErrorDomain", 3851, "Property list invalid for format:" f); return .OcV~new("@NSData", .nil)
::method xc_nspropertylistserialization_propertyList_isValidForFormat_ unguarded
  use strict arg c, args
  f = self~convert(args[2], "ulong"); if f = 200 then return self~bool(self~asBinary(args[1]~v) \== .nil); return self~bool(self~xmlOf(args[1]~v, "") \== .nil)
::method xi_nsstring_propertyList unguarded
  use strict arg o, args
  x = self~anyPlist(self~dataOf(o~data~string), 0); if x == .nil then self~throwNew("NSParseErrorException", "Unable to parse property list from string"); return .OcV~new("@", x)
::method xi_nsstring_propertyListFromStringsFileFormat unguarded
  use strict arg o, args
  x = self~anyPlist(self~dataOf(o~data~string), 0); if x \== .nil then if \self~kindOf(x, "NSDictionary") then x = .nil; return .OcV~new("@NSDictionary", x)
::method xi_nsdictionary_descriptionInStringsFileFormat unguarded
  use strict arg o, args
  s = ""; do i = 1 to o~data~keys~items; s = s || self~stringsWord(o~data~keys[i]) "=" self~stringsWord(o~data~values[i]) || ";" || "0a"x; end; return self~ns(s)
::method xi_nsmutableorderedset_insertObjects_atIndexes_ unguarded
  use strict arg o, args
  l = self~atOf(args[2]~v); a = args[1]~v~data~copy; w = "*** -[__NSOrderedSetM insertObjects:atIndexes:]:"; if l~items \= a~items then self~throwNew("NSInvalidArgumentException", w "count of array (" || a~items || ") differs from count of index set (" || l~items || ")"); if a~items > 0 then if l~lastItem > self~partsOf2(o)~items + a~items - 1 then self~throwNew("NSRangeException", w "index" l~lastItem "beyond bounds"); at = -2; do i = 1 to a~items; if i = 1 then at = l[i]; else if l[i] \= l[i - 1] + 1 then at = l[i]; x = .OcV~new("@", a[i]); if self~truth(self~send(.OcV~new("@", o), "containsObject:", .array~of(x))) then iterate; self~send(.OcV~new("@", o), "insertObject:atIndex:", .array~of(x, .OcV~new("ulong", at))); at = at + 1; end; return self~void
::method xi_nsuserdefaults_valueForKey_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "objectForKey:", .array~of(args[1]))
::method xi_nsuserdefaults_setValue_forKey_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "setObject:forKey:", .array~of(args[1], args[2]))
::method xi_nsoperationqueue_init unguarded
  use strict arg o, args
  r = self~xi_nsoperationqueue_init:super(o, args); q = self~opQueues; q[o~data["q"]] = o; return r
::method xc_nsoperationqueue_currentQueue unguarded
  use strict arg c, args
  if self~truth(self~send(.OcV~new("#", self~classNamed("NSThread")), "isMainThread", .array~new)) then return self~xc_nsoperationqueue_mainQueue(c, args); q = self~opQueues; k = self~queueNow3; if k \== .nil then if q~hasIndex(k) then if \q[k]~dead then return self~lent(q[k]); return .OcV~new("@NSOperationQueue", .nil)
::method xi_nsdateformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  return self~formatted(o, args[1], "NSDate", "stringFromDate:")
::method xi_nsiso8601dateformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  return self~formatted(o, args[1], "NSDate", "stringFromDate:")
::method xi_nsmeasurementformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  return self~formatted(o, args[1], "NSMeasurement", "stringFromMeasurement:")
::method xi_nspersonnamecomponentsformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  return self~formatted(o, args[1], "NSPersonNameComponents", "stringFromPersonNameComponents:")
::method xi_nsdateintervalformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  return self~formatted(o, args[1], "NSDateInterval", "stringFromDateInterval:")
::method xi_nsdateformatter_getObjectValue_forString_errorDescription_ unguarded
  use strict arg o, args
  return self~readBack(o, args, "dateFromString:")
::method xi_nsiso8601dateformatter_getObjectValue_forString_errorDescription_ unguarded
  use strict arg o, args
  return self~readBack(o, args, "dateFromString:")
::method xi_nsdatecomponents_isLeapMonth unguarded
  use strict arg o, args
  return self~bool(o~data~hasIndex("leap") & o~data["leap"] == .true)
::method xi_nsdatecomponents_setLeapMonth_ unguarded
  use strict arg o, args
  o~data["leap"] = self~truth(args[1]); return self~void
::method xi_nsobject_performSelector_onThread_withObject_waitUntilDone_ unguarded
  use strict arg o, args
  t = args[2]~v; if t == .nil then t = 0; if t \== 0 then if self~truth(self~send(args[2], "isMainThread", .array~new)) then return self~send(.OcV~new("@", o), "performSelectorOnMainThread:withObject:waitUntilDone:", .array~of(args[1], args[3], args[4])); self~refuse("NOT_HERE", "performSelector:onThread: for a thread other than the main one, which would need a run loop there")
::method xc_nstimer_timerWithTimeInterval_invocation_repeats_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "timerWithTimeInterval:target:selector:userInfo:repeats:", .array~of(args[1], args[2], .OcV~new(":", "invoke"), self~nilObject, args[3]))
::method xc_nstimer_scheduledTimerWithTimeInterval_invocation_repeats_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "scheduledTimerWithTimeInterval:target:selector:userInfo:repeats:", .array~of(args[1], args[2], .OcV~new(":", "invoke"), self~nilObject, args[3]))
::method xc_nsstring_stringWithCString_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "stringWithCString:encoding:", .array~of(args[1], .OcV~new("ulong", 4)))
::method xi_nsstring_initWithCString_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithCString:encoding:", .array~of(args[1], .OcV~new("ulong", 4)))
::method xi_nsstring_cString unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "UTF8String", .array~new)
::method xi_nsstring_cStringLength unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~string~length)
::method xi_nsstring_stringByAddingPercentEscapesUsingEncoding_ unguarded
  use strict arg o, args
  if self~convert(args[1], "ulong") \= 4 then self~refuse("NOT_HERE", "percent escapes in an encoding other than UTF-8"); s = o~data~string; ok = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~!$&'()*+,;=:@/?"; r = .mutableBuffer~new; do i = 1 to s~length; k = s~subchar(i); if ok~pos(k) > 0 then r~append(k); else r~append("%" || k~c2x); end; return self~ns(r~string)
::method xi_nsstring_stringByReplacingPercentEscapesUsingEncoding_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "stringByRemovingPercentEncoding", .array~new)
::method xi_nscache_evictsObjectsWithDiscardedContent unguarded
  use strict arg o, args
  return self~bool(o~data["evicts"] \== .false)
::method xi_nscache_setEvictsObjectsWithDiscardedContent_ unguarded
  use strict arg o, args
  o~data["evicts"] = self~truth(args[1]); return self~void
::method xi_nshashtable_isEqual_ unguarded
  use strict arg o, args
  x = args[1]~v; if x == o then return self~bool(.true); if x == .nil then return self~bool(.false); if \self~kindOf(x, "NSHashTable") then return self~bool(.false); return self~send(self~send(.OcV~new("@", o), "setRepresentation", .array~new), "isEqual:", .array~of(self~send(args[1], "setRepresentation", .array~new)))
::method xi_nsmaptable_isEqual_ unguarded
  use strict arg o, args
  x = args[1]~v; if x == o then return self~bool(.true); if x == .nil then return self~bool(.false); if \self~kindOf(x, "NSMapTable") then return self~bool(.false); return self~send(self~send(.OcV~new("@", o), "dictionaryRepresentation", .array~new), "isEqual:", .array~of(self~send(args[1], "dictionaryRepresentation", .array~new)))
::method xi_nsnull_valueForKey_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "valueForUndefinedKey:", .array~of(args[1]))
::method xi_nskeyedarchiver_encodeConditionalObject_forKey_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~void; o~data["fields"][self~text(args[2]~v)] = .array~of("PERHAPS", args[1]~v, o~data["seen"]); return self~void
::method xi_nskeyedarchiver_encodeBytes_length_forKey_ unguarded
  use strict arg o, args
  d = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", .array~of(args[1], args[2])); return self~send(.OcV~new("@", o), "encodeObject:forKey:", .array~of(d, args[3]))
::method xi_nskeyedunarchiver_decodeBytesForKey_returnedLength_ unguarded
  use strict arg o, args
  d = self~send(.OcV~new("@", o), "decodeObjectForKey:", .array~of(args[1])); if d~v == .nil then do; self~answerAt(args[2], .OcV~new("ulong", 0)); return .OcV~new("^void", .nil); end; self~answerAt(args[2], self~send(d, "length", .array~new)); return self~send(d, "bytes", .array~new)
::method xi_nskeyedunarchiver_decodeTopLevelObjectForKey_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "decodeObjectForKey:", .array~of(args[1]))
::method xi_nskeyedunarchiver_decodeTopLevelObjectOfClass_forKey_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "decodeObjectOfClass:forKey:", .array~of(args[1], args[2]))
::method xi_nskeyedunarchiver_decodeTopLevelObjectOfClasses_forKey_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "decodeObjectOfClasses:forKey:", .array~of(args[1], args[2]))
::method xi_nskeyedunarchiver_decodeArrayOfObjectsOfClass_forKey_ unguarded
  use strict arg o, args
  return self~decodeAs(o, .array~of(self~classNamed("NSArray"), args[1]~v), args[2])
::method xi_nskeyedunarchiver_decodeArrayOfObjectsOfClasses_forKey_ unguarded
  use strict arg o, args
  l = self~partsOf2(args[1]~v); l~append(self~classNamed("NSArray")); return self~decodeAs(o, l, args[2])
::method xi_nskeyedunarchiver_decodeDictionaryWithKeysOfClass_objectsOfClass_forKey_ unguarded
  use strict arg o, args
  return self~decodeAs(o, .array~of(self~classNamed("NSDictionary"), args[1]~v, args[2]~v), args[3])
::method xi_nskeyedunarchiver_decodePropertyListForKey_ unguarded
  use strict arg o, args
  l = .array~new; do w over "NSArray NSDictionary NSString NSNumber NSData NSDate"~makeArray(" "); l~append(self~classNamed(w)); end; return self~decodeAs(o, l, args[1])
::method xi_nskeyedunarchiver_failWithError_ unguarded
  use strict arg o, args
  self~decodeFails(o, self~text(self~send(args[1], "localizedDescription", .array~new)~v)); return self~void
::method xi_nsoperationqueue_setSuspended_ unguarded
  use strict arg o, args
  o~data["q"]~held = self~truth(args[1]) + 0; if o~data["q"]~held = 0 then self~queueOpens(o~data["q"]); return self~void
::method xi_nsoperationqueue_isSuspended unguarded
  use strict arg o, args
  return self~bool(o~data["q"]~held > 0)
::method xi_nsnumber_decimalValue unguarded
  use strict arg o, args
  return .OcV~new("N", self~figureText(self~decimalWords(o)))
::method xi_nsdecimalnumber_decimalValue unguarded
  use strict arg o, args
  return .OcV~new("N", o~data["n"])
::method xc_nsdecimalnumber_decimalNumberWithDecimal_ unguarded
  use strict arg c, args
  v = self~convert(args[1], "N"); if v == "NaN" then return self~decimalNaN; return self~decimal(v)
::method xi_nsdecimalnumber_initWithDecimal_ unguarded
  use strict arg o, args
  v = self~convert(args[1], "N"); o~data = .directory~new; o~data["n"] = v; return .OcV~new("@NSDecimalNumber", o)
::method xi_nsscanner_scanDecimal_ unguarded
  use strict arg o, args
  was = self~send(.OcV~new("@", o), "scanLocation", .array~new); c = .OcCell~new("double", ""); s = self~text(self~send(.OcV~new("@", o), "string", .array~new)~v); ok = self~truth(self~send(.OcV~new("@", o), "scanDouble:", .array~of(.OcV~new("^double", .nil)))); if \ok then return self~bool(.false); if args[1]~v \== .nil then do; u = self~plainText(s); t = u~substr(was~v + 1, self~send(.OcV~new("@", o), "scanLocation", .array~new)~v - was~v)~strip; self~figurePut(args[1], self~figureCut(t + 0, 0)[1]); end; return self~bool(.true)

/* ---- archives: of the classes of Foundation too, by the names that are asked for, and checked as secure coding does ---- */
::constant keepable "NSURL NSUUID NSIndexSet NSMutableIndexSet NSIndexPath NSLocale NSTimeZone NSCalendar NSCharacterSet NSMutableCharacterSet NSDateComponents NSDecimalNumber NSValue NSMeasurement NSDateInterval NSPersonNameComponents NSRegularExpression NSURLQueryItem"
::constant plainKinds "NSString NSNumber NSData NSDate"
::method packed private unguarded
  use strict arg o, seen
  if \o~isA(.OcObject) then return self~packed:super(o, seen); if \o~cls~builtin | seen~hasIndex(o) then return self~packed:super(o, seen)
  n = o~cls~name; p = .array~new
  select
    when wordpos(n, self~keepable) > 0 | self~kindOf(o, "NSFormatter") | self~kindOf(o, "NSUnit") then do
      if self~kindOf(o, "NSFormatter") & n \== "NSISO8601DateFormatter" then self~unsafeToPack(n); self~living(o); seen[o] = p; p[1] = "COPY"; p[2] = n; s = "copy"; if n~pos("Mutable") > 0 then s = "mutableCopy"; x = self~send(.OcV~new("@", o), s, .array~new)~v; self~forGood(x); p[3] = x
    end
    when n == "NSOrderedSet" | n == "NSMutableOrderedSet" then do; seen[o] = p; p[1] = "MANY"; p[2] = n; l = .array~new; do x over self~partsOf2(o); l~append(self~packed(x, seen)); end; p[3] = l; end
    when n == "NSCountedSet" then do; seen[o] = p; p[1] = "MANY"; p[2] = n; l = .array~new; b = self~bag(o); do i = 1 to b~keys~items; q = self~packed(b~keys[i], seen); do b~times[b~keys[i]]; l~append(q); end; end; p[3] = l; end
    when n == "NSAttributedString" | n == "NSMutableAttributedString" then do; seen[o] = p; p[1] = "RUNS"; p[2] = n; p[3] = o~data["s"]; l = .array~new; do x over o~data["runs"]; l~append(.array~of(x[1], self~packed(x[2], seen))); end; p[4] = l; end
    when n == "NSError" then do; seen[o] = p; p[1] = "ERROR"; p[2] = n; e = .OcV~new("@", o); p[3] = self~packed(self~send(e, "domain", .array~new)~v, seen); p[4] = self~send(e, "code", .array~new)~v; p[5] = self~packed(self~send(e, "userInfo", .array~new)~v, seen); end
    when n == "NSSortDescriptor" then do
      if o~data~hasIndex("by") then self~throwNew("NSInvalidArgumentException", "Cannot encode a sort descriptor made with a comparator block"); seen[o] = p; p[1] = "ORDER"; p[2] = n; k = .nil; if o~data~hasIndex("key") then k = o~data["key"]; p[3] = self~packed(k, seen); p[4] = o~data["up"]; p[5] = o~data["sel"]
    end
    otherwise return self~packed:super(o, seen)
  end
  return p
::method unpacked private unguarded
  use strict arg p, made
  if p == .nil then return .nil; if made~hasIndex(p) then return made[p]
  select case p[1]
    when "PERHAPS" then do; if \p[3]~hasIndex(p[2]) then return .nil; return self~unpacked(p[3][p[2]], made); end                    /* only if somebody else kept it */
    when "COPY" then do; s = "copy"; if p[2]~pos("Mutable") > 0 then s = "mutableCopy"; o = self~send(.OcV~new("@", p[3]), s, .array~new)~v; if self~arc then do; made[p] = o; made[.OcMirror]~append(p); self~keep(o); return o; end; end
    when "MANY" then do; o = self~create(p[2]); if p[2] \== "NSCountedSet" then o~data = .array~new; do x over p[3]; y = self~unpacked(x, made); if p[2] == "NSCountedSet" then self~xi_nscountedset_addObject_(o, .array~of(.OcV~new("@", y))); else self~orderly(o, .array~of(y)); end; end
    when "RUNS" then do; o = self~create(p[2]); r = .array~new; do x over p[4]; r~append(.array~of(x[1], self~unpacked(x[2], made))); end; self~attr(p[3], r, o); end
    when "ERROR" then do; o = self~create("NSError"); if o~data == .nil then o~data = .directory~new; self~send(.OcV~new("@", o), "initWithDomain:code:userInfo:", .array~of(.OcV~new("@", self~unpacked(p[3], made)), .OcV~new("long", p[4]), .OcV~new("@", self~unpacked(p[5], made)))); end
    when "ORDER" then do; o = self~create("NSSortDescriptor"); self~described(o, self~unpacked(p[3], made), p[4], p[5]); end
    otherwise return self~unpacked:super(p, made)
  end
  self~fresh(o); made[p] = o; made[.OcMirror]~append(p); self~keep(o); return o
::method archiving unguarded                               /* a new archive: does it ask for secure coding, which names */
  expose packSecure packNames packFault
  use strict arg secure, o = .nil
  packSecure = secure; packFault = ""; packNames = .nil; if o \== .nil then if o~data~hasIndex("names") then packNames = o~data["names"]
::method archiveFault unguarded
  expose packFault
  if var("packFault") then do; w = packFault; packFault = ""; return w; end; return ""
::method archivedAs unguarded
  expose packSecure packNames packFault allNames
  use strict arg c
  if var("packSecure") then if packSecure & packFault == "" then do
    ok = self~finds(c, "supportsSecureCoding", .true); if ok then ok = self~truth(self~send(.OcV~new("#", c), "supportsSecureCoding", .array~new))
    if \ok then packFault = "This decoder will only decode classes that adopt NSSecureCoding. Class '" || c~name || "' does not adopt it."
  end
  if var("packNames") then if packNames \== .nil then if packNames~hasIndex(c) then return packNames[c]
  if var("allNames") then if allNames~hasIndex(c) then return allNames[c]; return c~name
::method archivedFrom unguarded
  expose readNames everyName
  use strict arg p
  n = p[4]; if var("readNames") then if readNames \== .nil then if readNames~hasIndex(n) then return readNames[n]
  if var("everyName") then if everyName~hasIndex(n) then return everyName[n]
  c = self~classNamed(n); if c \== .nil then return c
  self~throwNew("NSInvalidUnarchiveOperationException", "*** -[NSKeyedUnarchiver decodeObjectForKey:]: cannot decode object of class (" || n || ") for key (root) because no class named """ || n || """ was found; the containing bundle or its dependencies may not be loaded")
::method reading unguarded
  expose readSecure readPolicy readNames readError
  use strict arg secure, policy, o = .nil
  readSecure = secure; readPolicy = policy; readError = .nil; readNames = .nil; if o \== .nil then if o~data~hasIndex("names") then readNames = o~data["names"]
::method readingSafely unguarded
  expose readSecure
  use strict arg o
  if o~data~hasIndex("secure") then return o~data["secure"] == .true; if var("readSecure") then return readSecure; return .true
::method xi_nskeyedunarchiver_decodeObjectForKey_ unguarded
  use strict arg o, args
  if o~data~hasIndex("opened") then self~reading(o~data["secure"] == .true, o~data~hasIndex("policy"), o); return self~xi_nskeyedunarchiver_decodeObjectForKey_:super(o, args)
::method decodeFails unguarded                             /* by the policy of who began: an exception, or nil and an error at the end */
  expose readPolicy packFault
  use strict arg o, w
  soft = .false; if o~data~hasIndex("opened") then soft = o~data~hasIndex("policy"); else if var("readPolicy") then soft = readPolicy
  if \soft then self~throwNew("NSInvalidUnarchiveOperationException", w)
  if o~data~hasIndex("opened") then do; if \o~data~hasIndex("fault") then o~data["fault"] = w; end; else if \var("packFault") | packFault == "" then packFault = w
  return self~nilObject
::method decodeError unguarded
  use strict arg o
  w = self~archiveFault; if o~data~hasIndex("fault") then w = o~data["fault"]; else if w \== "" then o~data["fault"] = w; if w == "" then return .OcV~new("@NSError", .nil)
  return self~xc_nserror_errorWithDomain_code_userInfo_(self~classNamed("NSError"), .array~of(self~ns("NSCocoaErrorDomain"), .OcV~new("long", 4864), .OcV~new("@", self~freshTable(.nil))))
::method strangers unguarded                               /* the first object in it that is of none of the classes, in words; "" */
  use strict arg p, classes, key
  if p \== .nil then if p[1] == "PERHAPS" then do; if \p[3]~hasIndex(p[2]) then return ""; p = p[3][p[2]]; end; if p == .nil then return ""; if p[1] == "V" | p[1] == "CLASS" then return ""; c = .nil
  select case p[1]
    when "TEXT", "DATA", "LIST", "TABLE" then c = self~classNamed(p[3])
    when "NUMBER" then c = self~classNamed("NSNumber"); when "NULL" then c = self~classNamed("NSNull"); when "DATE" then c = self~classNamed("NSDate")
    when "OBJECT" then c = self~archivedFrom(p); when "NODE" then c = p[2]
    otherwise c = self~classNamed(p[2])
  end
  ok = c == .nil; if \ok then do k over classes; if c~under(k) then ok = .true; end
  if \ok then do w over self~plainKinds~makeArray(" ")
    if c~under(self~classNamed(w)) then do; ok = .true; self~note("SECURE_PLIST", "an" w "inside an archive, without" w "among the classes that are allowed: Foundation still lets it through, warns in the log and says that it will not for ever"); leave; end
  end
  if ok & p[1] == "OBJECT" then do; sure = self~finds(c, "supportsSecureCoding", .true); if sure then sure = self~truth(self~send(.OcV~new("#", c), "supportsSecureCoding", .array~new)); if \sure then return "This decoder will only decode classes that adopt NSSecureCoding. Class '" || c~name || "' does not adopt it."; end
  if \ok then return "value for key '" || key || "' was of unexpected class '" || c~name || "'."
  l = .array~new; if p[1] == "LIST" then l = p[2]; if p[1] == "MANY" then l = p[3]; if p[1] == "TABLE" then do x over p[2]; l~append(x[1]); if x[2] \== .nil then l~append(x[2]); end
  if p[1] == "ERROR" then l = .array~new; do x over l; w = self~strangers(x, classes, "NS.objects"); if w \== "" then return w; end; return ""
::method namesFor unguarded
  expose allNames everyName
  use strict arg o, which
  if o == .nil then do; if which == "w" then do; if \var("allNames") then allNames = .identityTable~new; return allNames; end; if \var("everyName") then everyName = .directory~new; return everyName; end
  if \o~data~hasIndex("names") then if which == "w" then o~data["names"] = .identityTable~new; else o~data["names"] = .directory~new; return o~data["names"]

/* ---- property lists: dates, the binary form, and the old one of NeXT, in which .strings files are written ---- */
::method plistDate unguarded
  use strict arg o
  t = self~clockOf(o~data~v, 0); return t[1]~right(4, 0) || "-" || t[2]~right(2, 0) || "-" || t[3]~right(2, 0) || "T" || t[4]~right(2, 0) || ":" || t[5]~right(2, 0) || ":" || t[6]~right(2, 0) || "Z"
::method plistMoment unguarded
  use strict arg s
  parse value s~strip with y "-" m "-" d "T" h ":" i ":" c "Z"; do x over .array~of(y, m, d, h, i, c); if \x~datatype("W") then return .nil; end
  return self~dated(self~daysTo(y, m, d) * 86400 + h * 3600 + i * 60 + c)~v
::method xmlPlain unguarded
  use strict arg s
  if s~pos("&") = 0 & s~pos("<![CDATA[") = 0 then return s; r = .mutableBuffer~new; p = 1
  do forever
    q = s~pos("&", p); c = s~pos("<![CDATA[", p); if c > 0 & (q = 0 | c < q) then do; r~append(s~substr(p, c - p)); e = s~pos("]]>", c); if e = 0 then leave; r~append(s~substr(c + 9, e - c - 9)); p = e + 3; iterate; end
    if q = 0 then do; r~append(s~substr(p)); leave; end; e = s~pos(";", q); if e = 0 then do; r~append(s~substr(p)); leave; end; r~append(s~substr(p, q - p)); w = s~substr(q + 1, e - q - 1); p = e + 1; k = wordpos(w, "lt gt quot apos amp")
    select
      when k > 0 then r~append("<>""'&"~subchar(k)); when w~left(2) == "#x" & w~substr(3)~datatype("X") then r~append(self~utf8(w~substr(3)~x2d))
      when w~left(1) == "#" & w~substr(2)~datatype("W") then r~append(self~utf8(w~substr(2) + 0)); otherwise r~append("&" || w || ";")
    end
  end
  return r~string
/* the object, or .nil; and which of the three forms it was in: 1, 100 or 200 */
::method anyPlist unguarded
  expose form
  use strict arg d, change
  s = d~v~data~string; form = 200; if s~left(8) == "bplist00" then return self~fromBinary(s, change)
  s = self~plainUTF8(s); form = 100; if s~pos("<plist") > 0 then return self~fromPlist:super(s, change)
  if s~strip("L", " " || "090a0d"x)~left(5) == "<?xml" then return .nil; form = 1; return self~fromOld(s, change)
::method plainUTF8 unguarded
  use strict arg s
  if s~left(2) == "fffe"x | s~left(2) == "feff"x then do; s = self~ofEncoding(s, 10); if s == .nil then return ""; end; if s~left(3) == "efbbbf"x then s = s~substr(4); return s
::method fromPlist unguarded
  expose form
  use strict arg s, change
  return self~anyPlist(.OcV~new("@NSData", self~dataOf(s)~v), change)
::method plistForm unguarded
  expose form
  return form
::method plistKind unguarded                               /* arrays, dictionaries and texts that can be changed, or not */
  use strict arg n, change
  if change = 0 | (change = 1 & n == "NSString") then return n; return "NSMutable" || n~substr(3)
::method numberOfBits unguarded
  use strict arg b, t
  return self~numberOf(t, self~unieee(b~c2x~x2d, t))~v
::method fromBinary unguarded
  use strict arg s, change
  numeric digits 40; n = s~length; if n < 40 then return .nil; t = s~right(32); parse var t 7 a 8 b 9 count 17 top 25 at 33; a = a~c2d; b = b~c2d; count = count~c2d; top = top~c2d; at = at~c2d
  if a < 1 | a > 8 | b < 1 | b > 8 | count < 1 | top >= count | at + count * a > n - 32 then return .nil
  l = .array~new; do i = 0 to count - 1; k = s~substr(at + i * a + 1, a)~c2d; if k < 8 | k >= at then return .nil; l~append(k + 1); end
  return self~binaryPart(s, l, top + 1, b, change, .set~new)
::method binaryPart unguarded
  use strict arg s, l, i, b, change, above
  numeric digits 40; if i > l~items then return .nil; if above~hasIndex(i) then return .nil; p = l[i]; c = s~subchar(p)~c2d; k = c % 16; n = c // 16; p = p + 1
  if k = 0 then select; when n = 8 | n = 9 then return self~numberOf("bool", n - 8)~v; otherwise return .nil; end
  if k = 1 then do; if n > 4 then return .nil; v = s~substr(p, 2 ** n)~c2d; if n = 3 & v >= 2 ** 63 then v = v - 2 ** 64; t = "long"; if v >= 2 ** 63 then t = "ulong"; return self~numberOf(t, v)~v; end
  if k = 2 then do; if n = 2 then return self~numberOfBits(s~substr(p, 4), "float"); if n = 3 then return self~numberOfBits(s~substr(p, 8), "double"); return .nil; end
  if k = 3 then return self~dated(self~unieee(s~substr(p, 8)~c2x~x2d, "double") + 978307200)~v
  if n = 15 then do; w = s~subchar(p)~c2d; if w % 16 \= 1 then return .nil; w = 2 ** (w // 16); n = s~substr(p + 1, w)~c2d; p = p + 1 + w; end
  if p + n - 1 > s~length then return .nil
  select case k
    when 4 then return self~dataOf(s~substr(p, n))~v
    when 5 then return self~fresh(self~newString(s~substr(p, n), self~plistKind("NSString", change)))
    when 6 then do; r = .array~new; do j = 0 to n - 1; r~append(s~substr(p + 2 * j, 2)~c2d); end; return self~fresh(self~newString(self~fromUnits(r), self~plistKind("NSString", change))); end
    when 10, 13 then do
      above = above~copy; above~put(i); r = .array~new; m = n * (1 + (k = 13)); do j = 0 to m - 1; x = self~binaryPart(s, l, s~substr(p + j * b, b)~c2d + 1, b, change, above); if x == .nil then return .nil; r~append(x); end
      if k = 10 then return self~arrayOf(r, self~plistKind("NSArray", change))~v; o = self~create(self~plistKind("NSDictionary", change)); o~data = .OcTable~new(self); self~fresh(o); do j = 1 to n; self~tablePut(o, r[j], r[n + j]); end; return o
    end
    otherwise return .nil
  end
::method asBinary unguarded                                /* .nil when something in it does not belong */
  use strict arg o
  l = .array~new; if \self~flatParts(o, l, .directory~new) then return .nil; n = l~items; b = 1; if n > 255 then b = 2; if n > 65535 then b = 4; r = "bplist00"; at = .array~new
  do x over l
    at~append(r~length)
    if x~isA(.array) then do; k = x~items; h = 160; if x[1] == "D" then h = 208; r = r || self~binaryHead(h, x[2]) ; do j = 3 to k; r = r || x[j]~d2c(b); end; end
    else r = r || x
  end
  k = r~length; a = 1; if k > 255 then a = 2; if k > 65535 then a = 4; do x over at; r = r || x~d2c(a); end
  return r || copies("00"x, 6) || a~d2c || b~d2c || n~d2c(8) || 0~d2c(8) || k~d2c(8)
::method binaryHead unguarded
  use strict arg h, n
  if n < 15 then return (h + n)~d2c; return (h + 15)~d2c || self~binaryWhole(n)
::method binaryWhole unguarded
  use strict arg v
  numeric digits 40; if v < 0 then return "13"x || (v + 2 ** 64)~d2c(8); if v < 256 then return "10"x || v~d2c(1); if v < 65536 then return "11"x || v~d2c(2); if v < 2 ** 32 then return "12"x || v~d2c(4); if v < 2 ** 63 then return "13"x || v~d2c(8); return "14"x || v~d2c(16)
::method flatParts unguarded                               /* every object once, a list before what is in it */
  use strict arg o, l, known, spot = .nil
  numeric digits 40; if \o~isA(.OcObject) then return .false
  select
    when self~isText(o) then do; s = o~data~string; if self~ascii(s) then b = self~binaryHead(80, s~length) || s; else do; u = self~unitsOf(s); b = self~binaryHead(96, u~items); do x over u; b = b || x~d2c(2); end; end; end
    when self~boxed(o) then do; x = o~data; if x~t == "bool" then b = (8 + (x~v \= 0))~d2c; else if self~whole(x~t) then b = self~binaryWhole(x~v); else b = "23"x || self~bytesOf(.OcV~new("double", x~v))~reverse; end
    when self~kindOf(o, "NSData") then b = self~binaryHead(64, o~data~string~length) || o~data~string
    when self~kindOf(o, "NSDate") then b = "33"x || self~bytesOf(.OcV~new("double", .OcFloat~round(o~data~v - 978307200)))~reverse
    when self~kindOf(o, "NSArray") then do; p = .array~of("A", o~data~items); l~append(p); if spot \== .nil then spot[1] = l~items - 1; do x over o~data; w = .array~new; if \self~flatParts(x, l, known, w) then return .false; p~append(w[1]); end; return .true; end
    when self~kindOf(o, "NSDictionary") then do
      p = .array~of("D", o~data~keys~items); l~append(p); if spot \== .nil then spot[1] = l~items - 1; q = .array~new; v = .array~new; names = .directory~new
      do i = 1 to o~data~keys~items; if \self~isText(o~data~keys[i]) then return .false; names[o~data~keys[i]~data~string] = i; end
      do n over names~allIndexes~sort; q~append(o~data~keys[names[n]]); v~append(o~data~values[names[n]]); end; do x over q~~appendAll(v); w = .array~new; if \self~flatParts(x, l, known, w) then return .false; p~append(w[1]); end; return .true
    end
    otherwise return .false
  end
  k = b~c2x; if \known~hasIndex(k) then do; l~append(b); known[k] = l~items - 1; end; if spot \== .nil then spot[1] = known[k]; return .true
/* the old form: { a = b; } ( a, b ) <hex> "text" word; and without the braces, a .strings file */
::method fromOld unguarded
  expose os op oc
  use strict arg s, change
  os = s || "00"x; op = 1; oc = change; if \self~oldSkip then return .nil; if op > s~length then return self~oldTable(.true)
  first = op; x = self~oldValue; if x == .nil then return .nil; if \self~oldSkip then return .nil; if op > s~length then return x
  if \self~isText(x) then return .nil; op = first; return self~oldTable(.true)
::method oldSkip unguarded                                 /* blanks and comments; .false: a comment without an end */
  expose os op
  do forever
    do while "20090a0b0c0d"x~pos(os~subchar(op)) > 0; op = op + 1; end
    if os~substr(op, 2) == "//" then do; e = os~verify("0a0d00"x, "M", op); op = e; iterate; end
    if os~substr(op, 2) == "/*" then do; e = os~pos("*/", op + 2); if e = 0 then return .false; op = e + 2; iterate; end
    return .true
  end
::method oldWord unguarded                                 /* a text, quoted or not; .nil */
  expose os op oc
  c = os~subchar(op); if c == '"' | c == "'" then do
    r = .mutableBuffer~new; op = op + 1; half = 0
    do forever
      e = os~verify(c || "\" || "00"x, "M", op); if e = 0 then return .nil; r~append(os~substr(op, e - op)); d = os~subchar(e); op = e + 1; if d == c then leave
      if d == "00"x then if e >= os~length then return .nil; else do; r~append(d); iterate; end
      d = os~subchar(op); op = op + 1; k = "abfnrtv"~pos(d)
      select
        when k > 0 then r~append("07080c0a0d090b"x~subchar(k))
        when d == "U" | d == "u" then do; h = os~substr(op, 4); if \h~datatype("X") | h~pos(" ") > 0 then return .nil; op = op + 4; u = h~x2d; if u >= 55296 & u < 56320 then do; half = u; iterate; end; if u >= 56320 & u < 57344 & half > 0 then do; u = 65536 + (half - 55296) * 1024 + u - 56320; half = 0; end; r~append(self~utf8(u)); end
        when d~datatype("W") & d < 8 then do; h = d; do 2; if os~subchar(op)~datatype("W") then if os~subchar(op) < 8 then do; h = h || os~subchar(op); op = op + 1; end; end; v = 0; do j = 1 to h~length; v = v * 8 + h~subchar(j); end; if v > 127 then self~refuse("NOT_HERE", "\" || h "in a property list: a character of NeXT's own encoding"); r~append(v~d2c); end
        otherwise r~append(d)
      end
    end
    return r~string
  end
  e = os~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$/:.-", "N", op); if e = op then return .nil; w = os~substr(op, e - op); op = e; return w
::method oldValue unguarded
  expose os op oc
  if \self~oldSkip then return .nil; c = os~subchar(op)
  select case c
    when "{" then do; op = op + 1; return self~oldTable(.false); end
    when "(" then do
      op = op + 1; l = .array~new
      do forever; if \self~oldSkip then return .nil; if os~subchar(op) == ")" then leave; x = self~oldValue; if x == .nil then return .nil; l~append(x); if \self~oldSkip then return .nil; if os~subchar(op) == "," then op = op + 1; else if os~subchar(op) \== ")" then return .nil; end
      op = op + 1; return self~arrayOf(l, self~plistKind("NSArray", oc))~v
    end
    when "<" then do; e = os~pos(">", op); if e = 0 then return .nil; h = os~substr(op + 1, e - op - 1)~translate("", "090a0b0c0d"x, " ")~space(0); if h~length // 2 = 1 | (h \== "" & \h~datatype("X")) then return .nil; op = e + 1; return self~dataOf(h~x2c)~v; end
    otherwise nop
  end
  w = self~oldWord; if w == .nil then return .nil; return self~fresh(self~newString(w, self~plistKind("NSString", oc)))
::method oldTable unguarded
  expose os op oc
  use strict arg bare
  o = self~create(self~plistKind("NSDictionary", oc)); o~data = .OcTable~new(self); self~fresh(o)
  do forever
    if \self~oldSkip then return .nil; if bare then do; if op >= os~length then return o; end; else if os~subchar(op) == "}" then do; op = op + 1; return o; end
    w = self~oldWord; if w == .nil then return .nil; k = self~strObj(w); if \self~oldSkip then return .nil; x = self~strObj(w)
    if os~subchar(op) == "=" then do; op = op + 1; x = self~oldValue; if x == .nil then return .nil; if \self~oldSkip then return .nil; end
    if os~subchar(op) \== ";" then return .nil; op = op + 1; self~tablePut(o, k, x)
  end
::method stringsWord unguarded
  use strict arg x
  return '"' || self~plain(x)~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0a"x, "\n") || '"'

/* ---- which protocols the classes of Foundation adopt, as Apple's headers have it: C copying, M mutable copying, K coding, S secure coding, F fast enumeration, L locking ---- */
::constant adoptedOnes "NSArray=CMKSF NSAttributedString=CMKS NSCalendar=CKS NSCharacterSet=CMKS NSCondition=L NSConditionLock=L NSData=CMKS NSDate=CKS NSDateComponents=CKS NSDateInterval=CKS NSDecimalNumberHandler=K NSDictionary=CMKSF NSEnumerator=F NSError=CKS NSException=CKS NSExpression=CKS NSFormatter=CK NSHashTable=CKSF NSISO8601DateFormatter=CKS NSIndexPath=CKS NSIndexSet=CMKS NSLocale=CKS NSLock=L NSMapTable=CKSF NSMeasurement=CKS NSNotification=CK NSNull=CKS NSNumber=CKS NSOrderedSet=CMKSF NSPersonNameComponents=CKS NSPointerArray=CKSF NSPredicate=CKS NSRecursiveLock=L NSRegularExpression=CKS NSScanner=C NSSet=CMKSF NSSortDescriptor=CKS NSString=CMKS NSTextCheckingResult=CKS NSTimeZone=CKS NSURL=CKS NSURLComponents=C NSURLQueryItem=CKS NSURLRequest=CMKS NSUUID=CKS NSUnit=CKS NSUnitConverterLinear=KS NSValue=CKS"
::method follows unguarded
  use strict arg c, p
  if self~follows:super(c, p) then return .true; k = wordpos(p, "NSCopying NSMutableCopying NSCoding NSSecureCoding NSFastEnumeration NSLocking"); if k = 0 then return .false
  do while c \== .nil
    if c~builtin then do; q = (" " || self~adoptedOnes)~pos(" " || c~name || "="); if q > 0 then if self~adoptedOnes~substr(q + c~name~length + 1)~word(1)~pos("CMKSFL"~subchar(k)) > 0 then return .true; end; c = c~up
  end
  return .false
::method unsafeToPack unguarded
  expose packSecure packFault
  use strict arg n
  if var("packSecure") then if packSecure & packFault == "" then packFault = "This decoder will only decode classes that adopt NSSecureCoding. Class '" || n || "' does not adopt it."

/* ---- user defaults watched through a key that depends on them: what is told is that key's value, the old one read after the change too (measured on macOS 26.6.2 by the authors of GNUstep's tests) ---- */
::method didChange unguarded
  expose afterNow
  use strict arg o, key
  was = .false; if var("afterNow") then was = afterNow; afterNow = self~kindOf(o, "NSUserDefaults"); self~didChange:super(o, key); afterNow = was
::method tellWatcher unguarded
  expose afterNow
  use strict arg o, w, old
  if old \== .nil then if var("afterNow") then if afterNow then if w~hasIndex(6) then do; t = self~topOf(w); p = w[5]~data~string; if \(p == w[2] | p~right(w[2]~length + 1) == "." || w[2]) then old = self~valueOf(w[6], p); end
  self~tellWatcher:super(o, w, old)
::method opQueues unguarded
  expose opsOf
  if \var("opsOf") then opsOf = .identityTable~new; return opsOf
::method formatted unguarded                               /* a formatter given an object of the wrong kind says nil */
  use strict arg o, x, kind, sel
  if x~v == .nil then return .OcV~new("@NSString", .nil); if \self~kindOf(x~v, kind) then return .OcV~new("@NSString", .nil); return self~send(.OcV~new("@", o), sel, .array~of(x))
::method readBack unguarded
  use strict arg o, args, sel
  x = self~send(.OcV~new("@", o), sel, .array~of(args[2])); if x~v \== .nil then do; if args[1]~v \== .nil then self~answerAt(args[1], x); return self~bool(.true); end
  if args[3]~v \== .nil then self~answerAt(args[3], self~ns("The value " || "e2809c"x || self~plain(args[2]~v) || "e2809d"x || " is invalid.")); return self~bool(.false)
/* a queue that was suspended starts nothing until it is resumed */
::method runnable unguarded
  use strict arg t
  if t~queue~held > 0 then return .false; return self~runnable:super(t)
::method f_dispatch_sync unguarded
  use strict arg a
  q = self~queueArg(a[1]); if q~held > 0 then self~refuse("DEADLOCK", "dispatch_sync to a queue that is suspended: it waits until somebody resumes it, and nobody else runs"); return self~f_dispatch_sync:super(a)

/* ---- NSDecimal and its C functions: a value of its own type, the digits as text ---- */
::constant decimalNames "NSDecimalAdd NSDecimalSubtract NSDecimalMultiply NSDecimalDivide NSDecimalPower NSDecimalMultiplyByPowerOf10 NSDecimalRound NSDecimalCompare NSDecimalCopy NSDecimalCompact NSDecimalNormalize NSDecimalIsNotANumber NSDecimalString"
::method cFunction unguarded
  use strict arg w
  if wordpos(w, self~decimalNames) > 0 then return .true; return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  k = wordpos(w, self~decimalNames); if k = 0 then return self~callC:super(w, nodes); a = .array~new; do x over nodes; a~append(self~eval(x)); end; n = word("4 4 4 4 4 4 4 2 2 1 3 1 2", k); if a~items \= n then self~refuse("ARGUMENTS", w "takes" n "argument(s) and is given" a~items)
  numeric digits 200
  select case w
    when "NSDecimalCompact" then return self~void
    when "NSDecimalIsNotANumber" then return self~bool(self~figureAt(a[1]) == "NaN")
    when "NSDecimalString" then do; self~plainLocale(a[2]); return self~ns(self~figureText(self~figureAt(a[1]))); end
    when "NSDecimalCopy" then do; self~figurePut(a[1], self~figureAt(a[2])); return self~void; end
    when "NSDecimalNormalize" then do; self~figureAt(a[1]); self~figureAt(a[2]); return .OcV~new("ulong", 0); end
    when "NSDecimalCompare" then do; x = self~figureAt(a[1]); y = self~figureAt(a[2]); if x == "NaN" | y == "NaN" then return .OcV~new("long", (x \== "NaN") - (y \== "NaN")); return .OcV~new("long", (x - y)~sign); end
    when "NSDecimalRound" then do; x = self~figureAt(a[2]); s = self~convert(a[3], "long"); if x \== "NaN" & s \= 32767 then x = self~rounded2(x, s, self~convert(a[4], "ulong")); self~figurePut(a[1], x); return self~void; end
    otherwise nop
  end
  x = self~figureAt(a[2]); mode = self~convert(a[4], "ulong"); e = 0; if k < 5 then y = self~figureAt(a[3]); else y = self~convert(a[3], "long"); if x == "NaN" | y == "NaN" then do; self~figurePut(a[1], "NaN"); return .OcV~new("ulong", 0); end
  select case k
    when 1 then v = x + y; when 2 then v = x - y; when 3 then v = x * y; when 5 then do; if y < 0 | y > 100000 then self~refuse("NOT_HERE", "NSDecimalPower with the power" y); v = x ** y; end; when 6 then v = x * 10 ** y
    otherwise do; if y = 0 then do; self~figurePut(a[1], "NaN"); return .OcV~new("ulong", 4); end; v = x / y; end
  end
  v = self~figureCut(v, mode); if v[2] > 1 then self~figurePut(a[1], "NaN"); else self~figurePut(a[1], v[1]); return .OcV~new("ulong", v[2])
::method figureCut unguarded                               /* to 38 digits: [value, NSCalculationError] */
  use strict arg v, mode
  numeric digits 200; if v = 0 then return .array~of(0, 0); m = abs(v); t = m~format(, , 0); parse var t w "." f; w = w~strip("L", "0"); places = 38 - w~length; if w == "" then places = 38 + f~verify("0") - 1; e = 0
  if places < 0 then do; r = self~rounded2(v / 10 ** (-places), 0, mode) * 10 ** (-places); end; else r = self~rounded2(v, places, mode); if r \= v then e = 1; if abs(r) >= 1E166 then e = 3; else if r = 0 | abs(r) < 1E-128 then e = 2; return .array~of(r, e)
::method figureAt unguarded
  use strict arg p
  c = self~pointed(p); if c~t \== "N" then self~refuse("TYPE", self~words(p~t) "is used as a pointer to an NSDecimal"); v = self~load(c)~v; if v == .nil then return 0; return v
::method figurePut unguarded
  use strict arg p, v
  c = self~pointed(p); if c~t \== "N" then self~refuse("TYPE", self~words(p~t) "is used as a pointer to an NSDecimal"); self~store(c, .OcV~new("N", self~figureText(v))); return
::method figureText unguarded
  use strict arg v
  numeric digits 400; if v == "NaN" then return v; v = (v + 0)~format(, , 0); if v~pos(".") > 0 then v = v~strip("T", "0")~strip("T", "."); if v = 0 then v = 0; return v
