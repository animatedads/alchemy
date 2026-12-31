/* OcWide.cls -- everyday methods of the classes that were here already, and NSNumberFormatter
 *  with all its settings.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-26.
 *  Which methods were wanted: the names in the headers of gnustep-base, 1,053 of which were not
 *  here in v0.14. Old ones and those of protocols are left out. */
::requires "OcMeasure.cls"
::options digits 60

::class OcWide public subclass OcMeasure
::constant module_version "0.36"
::constant module_lastChanged "2026-12-26"
::constant WI_NSArray "initWithContentsOfURL: writeToURL:atomically: indexOfObjectIdenticalTo:inRange: firstObjectCommonWithArray: pathsMatchingExtensions: descriptionWithLocale:indent: enumerateObjectsAtIndexes:options:usingBlock: indexOfObjectWithOptions:passingTest: indexOfObjectAtIndexes:options:passingTest: indexOfObject:inSortedRange:options:usingComparator: addObserver:toObjectsAtIndexes:forKeyPath:options:context: removeObserver:fromObjectsAtIndexes:forKeyPath: removeObserver:fromObjectsAtIndexes:forKeyPath:context: indexesOfObjectsWithOptions:passingTest: indexesOfObjectsAtIndexes:options:passingTest: descriptionWithLocale:"
::constant WC_NSArray "arrayWithContentsOfURL:"
::constant WI_NSMutableArray "replaceObjectsAtIndexes:withObjects: replaceObjectsInRange:withObjectsFromArray: replaceObjectsInRange:withObjectsFromArray:range: removeObject:inRange: removeObjectIdenticalTo:inRange: sortWithOptions:usingComparator:"
::constant WI_NSAttributedString "attributesAtIndex:longestEffectiveRange:inRange: attribute:atIndex:longestEffectiveRange:inRange: copyWithZone:"
::constant WI_NSDateComponents "leapMonth"
::constant WC_NSCharacterSet "illegalCharacterSet"
::constant WI_NSObject "className classForCoder classForKeyedArchiver classForArchiver awakeAfterUsingCoder: replacementObjectForCoder: validateValue:forKeyPath:error: mutableArrayValueForKeyPath: mutableSetValueForKeyPath: isEqualTo: isNotEqualTo: isLessThan: isLessThanOrEqualTo: isGreaterThan: isGreaterThanOrEqualTo: doesContain: isLike: isCaseInsensitiveLike: willChangeValueForKey:withSetMutation:usingObjects: didChangeValueForKey:withSetMutation:usingObjects: performSelector:withObject:afterDelay:inModes:"
::constant WC_NSObject "version setVersion: copyWithZone: mutableCopyWithZone:"
::constant WC_NSData "dataWithBytesNoCopy:length: dataWithBytesNoCopy:length:freeWhenDone: dataWithContentsOfURL: dataWithContentsOfURL:options:error:"
::constant WI_NSData "initWithBytesNoCopy:length: initWithBytesNoCopy:length:freeWhenDone: initWithBytesNoCopy:length:deallocator: initWithContentsOfURL: initWithContentsOfFile:options:error: initWithContentsOfURL:options:error: getBytes: getBytes:range: writeToURL:atomically: writeToFile:options:error: writeToURL:options:error:"
::constant WI_NSMutableData "initWithCapacity: initWithLength: increaseLengthBy: setData:"
::constant WC_NSDate "now"
::constant WI_NSDate "addTimeInterval: descriptionWithLocale:"
::constant WI_NSNumber "descriptionWithLocale:"
::constant WC_NSDictionary "dictionaryWithContentsOfURL:"
::constant WI_NSDictionary "initWithContentsOfURL: writeToURL:atomically: descriptionWithLocale:indent: getObjects:andKeys:count: getObjects:andKeys: initWithDictionary:copyItems: keysOfEntriesWithOptions:passingTest: keysSortedByValueWithOptions:usingComparator: fileModificationDate fileCreationDate filePosixPermissions fileOwnerAccountName fileGroupOwnerAccountName fileOwnerAccountID fileGroupOwnerAccountID fileIsImmutable fileIsAppendOnly fileExtensionHidden descriptionWithLocale:"
::constant WC_NSException "raise:format:arguments:"
::constant WI_NSFileHandle "writeData:error: readDataUpToLength:error: readDataToEndOfFileAndReturnError: seekToOffset:error: getOffset:error: seekToEndReturningOffset:error: truncateAtOffset:error:"
::constant WI_NSFileManager "copyItemAtURL:toURL:error: moveItemAtURL:toURL:error: removeItemAtURL:error: createDirectoryAtURL:withIntermediateDirectories:attributes:error: displayNameAtPath: createSymbolicLinkAtPath:withDestinationPath:error: changeCurrentDirectoryPath: createFileAtPath:contents:attributes: createDirectoryAtPath:withIntermediateDirectories:attributes:error:"
::constant WI_NSFormatter "isPartialStringValid:newEditingString:errorDescription: attributedStringForObjectValue:withDefaultAttributes: copyWithZone:"
::constant WI_NSHashTable "unionHashTable: minusHashTable: intersectHashTable: intersectsHashTable: isSubsetOfHashTable: isEqualToHashTable: copyWithZone:"
::constant WC_NSIndexPath "indexPathForRow:inSection: indexPathForItem:inSection:"
::constant WI_NSIndexPath "row item section getIndexes: initWithIndexes:length: copyWithZone:"
::constant WI_NSIndexSet "initWithIndexSet: containsIndexes: countOfIndexesInRange: intersectsIndexesInRange: enumerateIndexesInRange:options:usingBlock: enumerateIndexesWithOptions:usingBlock: indexPassingTest: indexWithOptions:passingTest: indexInRange:options:passingTest: indexesPassingTest: enumerateRangesUsingBlock: enumerateRangesWithOptions:usingBlock: enumerateRangesInRange:options:usingBlock: indexGreaterThanOrEqualToIndex: indexLessThanOrEqualToIndex: getIndexes:maxCount:inIndexRange: copyWithZone: indexesWithOptions:passingTest: indexesInRange:options:passingTest:"
::constant WI_NSMutableIndexSet "removeIndexes: shiftIndexesStartingAtIndex:by:"
::constant WC_NSKeyedArchiver "archiveRootObject:toFile:"
::constant WC_NSKeyedUnarchiver "unarchiveObjectWithFile: unarchivedArrayOfObjectsOfClass:fromData:error: unarchivedArrayOfObjectsOfClasses:fromData:error: unarchivedDictionaryWithKeysOfClass:objectsOfClass:fromData:error:"
::constant WC_NSString "stringWithContentsOfURL:encoding:error: stringWithContentsOfURL:usedEncoding:error: stringWithContentsOfFile:usedEncoding:error: defaultCStringEncoding localizedNameOfStringEncoding: stringWithCString:encoding: stringWithContentsOfFile:encoding:error:"
::constant WI_NSString "initWithContentsOfURL:encoding:error: initWithContentsOfFile:usedEncoding:error: writeToURL:atomically:encoding:error: initWithBytes:length:encoding: initWithBytesNoCopy:length:encoding:freeWhenDone: initWithCharactersNoCopy:length:freeWhenDone: initWithFormat:locale: initWithFormat:locale:arguments: rangeOfCharacterFromSet:options: rangeOfCharacterFromSet:options:range: rangeOfString:options:range:locale: compare:options:range: compare:options:range:locale: getCString:maxLength:encoding: dataUsingEncoding:allowLossyConversion: fastestEncoding smallestEncoding fileSystemRepresentation getFileSystemRepresentation:maxLength: stringByExpandingTildeInPath stringByAbbreviatingWithTildeInPath stringsByAppendingPaths: lineRangeForRange: paragraphRangeForRange: getLineStart:end:contentsEnd:forRange: getParagraphStart:end:contentsEnd:forRange: rangeOfComposedCharacterSequencesForRange: getCharacters: enumerateLinesUsingBlock: dataUsingEncoding: initWithData:encoding: initWithCString:encoding: initWithUTF8String: cStringUsingEncoding: lengthOfBytesUsingEncoding: maximumLengthOfBytesUsingEncoding: canBeConvertedToEncoding: writeToFile:atomically:encoding:error: initWithContentsOfFile:encoding:error: rangeOfString: containsString: localizedCaseInsensitiveContainsString: localizedStandardContainsString: localizedStandardRangeOfString: compare: caseInsensitiveCompare: compare:options: uppercaseStringWithLocale: lowercaseStringWithLocale: capitalizedStringWithLocale: decomposedStringWithCanonicalMapping precomposedStringWithCanonicalMapping enumerateSubstringsInRange:options:usingBlock: stringByFoldingWithOptions:locale:"
::constant WC_NSLocale "autoupdatingCurrentLocale preferredLanguages canonicalLocaleIdentifierFromString:"
::constant WI_NSLocale "languageCode countryCode objectForKey: copyWithZone:"
::constant WI_NSLock "lockBeforeDate:"
::constant WI_NSRecursiveLock "lockBeforeDate: name setName:"
::constant WC_NSOrderedSet "orderedSetWithObjects:count: orderedSetWithArray:range:copyItems: orderedSetWithSet:copyItems: supportsSecureCoding"
::constant WI_NSOrderedSet "initWithObjects:count: initWithArray:copyItems: initWithArray:range:copyItems: initWithSet:copyItems: initWithOrderedSet:copyItems: indexOfObject:inSortedRange:options:usingComparator: indexOfObjectAtIndexes:options:passingTest: indexesOfObjectsAtIndexes:options:passingTest: getObjects:range: descriptionWithLocale:"
::constant WI_NSMutableOrderedSet "replaceObjectsAtIndexes:withObjects: addObjects:count: sortRange:options:usingComparator:"
::constant WC_NSPredicate "predicateWithFormat:arguments:"
::constant WI_NSMutableSet "filterUsingPredicate: setSet:"
::constant WC_NSSet "setWithSet:"
::constant WI_NSSet "initWithObjects:count: initWithSet:copyItems: makeObjectsPerformSelector:withObject: enumerateObjectsWithOptions:usingBlock: objectsWithOptions:passingTest: descriptionWithLocale:"
::constant WI_NSProcessInfo "hostName setProcessName: beginActivityWithOptions:reason: endActivity: performActivityWithOptions:reason:usingBlock: disableSuddenTermination enableSuddenTermination"
::constant WI_NSProgress "setUserInfoObject:forKey: userInfo kind setKind: performAsCurrentWithPendingUnitCount:usingBlock:"
::constant WC_NSPropertyListSerialization "dataFromPropertyList:format:errorDescription: propertyListFromData:mutabilityOption:format:errorDescription:"
::constant WI_NSRegularExpression "options replaceMatchesInString:options:range:withTemplate: replacementStringForResult:inString:offset:template: copyWithZone:"
::constant WC_NSRegularExpression "escapedPatternForString:"
::constant WI_NSTextCheckingResult "resultByAdjustingRangesWithOffset: copyWithZone:"
::constant WI_NSRunLoop "currentMode cancelPerformSelectorsWithTarget: cancelPerformSelector:target:argument: addTimer:forMode: runMode:beforeDate: performSelector:target:argument:order:modes:"
::constant WI_NSScanner "charactersToBeSkipped caseSensitive setCaseSensitive: setLocale: locale scanHexLongLong:"
::constant WC_NSScanner "localizedScannerWithString:"
::constant WI_NSOutputStream "initToBuffer:capacity:"
::constant WI_NSTimeZone "localizedName:locale: copyWithZone:"
::constant WC_NSURL "fileURLWithPathComponents: fileURLWithPath:relativeToURL:"
::constant WI_NSURL "initWithString:relativeToURL: initWithScheme:host:path: standardizedURL URLByStandardizingPath URLByResolvingSymlinksInPath filePathURL isFileReferenceURL checkResourceIsReachableAndReturnError: resourceSpecifier copyWithZone:"
::constant WI_NSURLComponents "initWithURL:resolvingAgainstBaseURL: URLRelativeToURL: percentEncodedFragment percentEncodedHost percentEncodedUser percentEncodedPassword setPercentEncodedFragment: setPercentEncodedHost: setPercentEncodedUser: setPercentEncodedPassword: setPercentEncodedPath: setPercentEncodedQuery: percentEncodedQueryItems setPercentEncodedQueryItems: copyWithZone:"
::constant WI_NSURLRequest "mainDocumentURL"
::constant WI_NSMutableURLRequest "setMainDocumentURL:"
::constant WI_NSUUID "getUUIDBytes: initWithUUIDBytes: compare: copyWithZone:"
::constant WI_NSUserDefaults "dataForKey: stringArrayForKey: URLForKey: setURL:forKey: registerDefaults: dictionaryRepresentation"
::constant WI_NSValue "initWithBytes:objCType: copyWithZone:"
::constant WI_NSPointerArray "countByEnumeratingWithState:objects:count:"
::constant WI_NSComparisonPredicate "customSelector"
::constant WI_NSISO8601DateFormatter "timeZone formatOptions"
::constant WC_NSISO8601DateFormatter "stringFromDate:timeZone:formatOptions:"
::constant WC_NSNumberFormatter "defaultFormatterBehavior setDefaultFormatterBehavior:"
::constant WC_NSDateFormatter "defaultFormatterBehavior setDefaultFormatterBehavior:"
::constant WI_NSDateFormatter "formatterBehavior standaloneMonthSymbols shortStandaloneMonthSymbols standaloneWeekdaySymbols shortStandaloneWeekdaySymbols veryShortMonthSymbols veryShortStandaloneMonthSymbols veryShortWeekdaySymbols veryShortStandaloneWeekdaySymbols eraSymbols longEraSymbols quarterSymbols shortQuarterSymbols standaloneQuarterSymbols shortStandaloneQuarterSymbols"
::constant WI_NSDateComponentsFormatter "stringFromTimeInterval: stringFromDate:toDate: stringFromDateComponents: stringForObjectValue: getObjectValue:forString:errorDescription:"
::constant WC_NSDateComponentsFormatter "localizedStringFromDateComponents:unitsStyle:"
::constant WI_NSCharacterSet "copyWithZone: mutableCopyWithZone:"
::constant WI_NSNotification "copyWithZone: init"
::constant WI_NSNull "copyWithZone:"
::constant WI_NSException "copyWithZone:"
::constant WI_NSURLQueryItem "copyWithZone:"
::constant WI_NSCalendar "copyWithZone: dateByAddingComponents:toDate:options:"
::constant WI_NSPredicate "copyWithZone:"
::constant WI_NSMapTable "copyWithZone:"
::constant WI_NSMutableCharacterSet "copyWithZone:"
::constant WI_NSCountedSet "copyWithZone: copy mutableCopy mutableCopyWithZone:"
::constant WC_NSJSONSerialization "JSONObjectWithData:options:error:"
::constant WC_NSURLComponents "componentsWithURL:resolvingAgainstBaseURL:"
::constant WI_NSNotificationQueue "enqueueNotification:postingStyle:coalesceMask:forModes:"
::constant WC_NSPersonNameComponentsFormatter "localizedStringFromPersonNameComponents:style:options:"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "WI_"; if ofClass then k = "WC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  return l
::constant wideAnswers "writeToURL:atomically:=bool indexOfObjectIdenticalTo:inRange:=ulong enumerateObjectsAtIndexes:options:usingBlock:=void indexOfObjectWithOptions:passingTest:=ulong indexOfObjectAtIndexes:options:passingTest:=ulong indexOfObject:inSortedRange:options:usingComparator:=ulong addObserver:toObjectsAtIndexes:forKeyPath:options:context:=void removeObserver:fromObjectsAtIndexes:forKeyPath:=void removeObserver:fromObjectsAtIndexes:forKeyPath:context:=void replaceObjectsAtIndexes:withObjects:=void replaceObjectsInRange:withObjectsFromArray:=void replaceObjectsInRange:withObjectsFromArray:range:=void removeObject:inRange:=void removeObjectIdenticalTo:inRange:=void sortWithOptions:usingComparator:=void leapMonth=bool version=long setVersion:=void classForCoder=# classForKeyedArchiver=# classForArchiver=# validateValue:forKeyPath:error:=bool isEqualTo:=bool isNotEqualTo:=bool isLessThan:=bool isLessThanOrEqualTo:=bool isGreaterThan:=bool isGreaterThanOrEqualTo:=bool doesContain:=bool isLike:=bool isCaseInsensitiveLike:=bool willChangeValueForKey:withSetMutation:usingObjects:=void didChangeValueForKey:withSetMutation:usingObjects:=void getBytes:=void getBytes:range:=void increaseLengthBy:=void setData:=void getObjects:andKeys:count:=void getObjects:andKeys:=void filePosixPermissions=ulong fileIsImmutable=bool fileIsAppendOnly=bool fileExtensionHidden=bool raise:format:arguments:=void writeData:error:=bool seekToOffset:error:=bool getOffset:error:=bool seekToEndReturningOffset:error:=bool truncateAtOffset:error:=bool copyItemAtURL:toURL:error:=bool moveItemAtURL:toURL:error:=bool removeItemAtURL:error:=bool createDirectoryAtURL:withIntermediateDirectories:attributes:error:=bool createSymbolicLinkAtPath:withDestinationPath:error:=bool changeCurrentDirectoryPath:=bool isPartialStringValid:newEditingString:errorDescription:=bool unionHashTable:=void minusHashTable:=void intersectHashTable:=void intersectsHashTable:=bool isSubsetOfHashTable:=bool isEqualToHashTable:=bool row=long item=long section=long getIndexes:=void containsIndexes:=bool countOfIndexesInRange:=ulong intersectsIndexesInRange:=bool enumerateIndexesInRange:options:usingBlock:=void enumerateIndexesWithOptions:usingBlock:=void indexPassingTest:=ulong indexWithOptions:passingTest:=ulong indexInRange:options:passingTest:=ulong enumerateRangesUsingBlock:=void enumerateRangesWithOptions:usingBlock:=void enumerateRangesInRange:options:usingBlock:=void indexGreaterThanOrEqualToIndex:=ulong indexLessThanOrEqualToIndex:=ulong getIndexes:maxCount:inIndexRange:=ulong removeIndexes:=void shiftIndexesStartingAtIndex:by:=void archiveRootObject:toFile:=bool writeToURL:atomically:encoding:error:=bool rangeOfCharacterFromSet:options:={NSRange} rangeOfCharacterFromSet:options:range:={NSRange} rangeOfString:options:range:locale:={NSRange} compare:options:range:=long compare:options:range:locale:=long getCString:maxLength:encoding:=bool defaultCStringEncoding=ulong fastestEncoding=ulong smallestEncoding=ulong fileSystemRepresentation=cstr getFileSystemRepresentation:maxLength:=bool lineRangeForRange:={NSRange} paragraphRangeForRange:={NSRange} getLineStart:end:contentsEnd:forRange:=void getParagraphStart:end:contentsEnd:forRange:=void rangeOfComposedCharacterSequencesForRange:={NSRange} getCharacters:=void lockBeforeDate:=bool setName:=void supportsSecureCoding=bool addObjects:count:=void sortRange:options:usingComparator:=void filterUsingPredicate:=void setSet:=void makeObjectsPerformSelector:withObject:=void enumerateObjectsWithOptions:usingBlock:=void setProcessName:=void endActivity:=void performActivityWithOptions:reason:usingBlock:=void disableSuddenTermination=void enableSuddenTermination=void setUserInfoObject:forKey:=void setKind:=void performAsCurrentWithPendingUnitCount:usingBlock:=void options=ulong replaceMatchesInString:options:range:withTemplate:=ulong cancelPerformSelectorsWithTarget:=void cancelPerformSelector:target:argument:=void caseSensitive=bool setCaseSensitive:=void setLocale:=void scanHexLongLong:=bool isFileReferenceURL=bool checkResourceIsReachableAndReturnError:=bool setPercentEncodedFragment:=void setPercentEncodedHost:=void setPercentEncodedUser:=void setPercentEncodedPassword:=void setPercentEncodedPath:=void setPercentEncodedQuery:=void setPercentEncodedQueryItems:=void setMainDocumentURL:=void getUUIDBytes:=void compare:=long setURL:forKey:=void countByEnumeratingWithState:objects:count:=ulong customSelector=: formatOptions=ulong getObjects:range:=void defaultFormatterBehavior=ulong setDefaultFormatterBehavior:=void formatterBehavior=ulong enumerateLinesUsingBlock:=void getObjectValue:forString:errorDescription:=bool registerDefaults:=void cStringUsingEncoding:=cstr lengthOfBytesUsingEncoding:=ulong maximumLengthOfBytesUsingEncoding:=ulong canBeConvertedToEncoding:=bool writeToFile:atomically:encoding:error:=bool rangeOfString:={NSRange} containsString:=bool localizedCaseInsensitiveContainsString:=bool localizedStandardContainsString:=bool localizedStandardRangeOfString:={NSRange} caseInsensitiveCompare:=long compare:options:=long enumerateSubstringsInRange:options:usingBlock:=void writeToFile:options:error:=bool writeToURL:options:error:=bool addTimer:forMode:=void runMode:beforeDate:=bool performSelector:withObject:afterDelay:inModes:=void performSelector:target:argument:order:modes:=void enqueueNotification:postingStyle:coalesceMask:forModes:=void createFileAtPath:contents:attributes:=bool createDirectoryAtPath:withIntermediateDirectories:attributes:error:=bool"
::method nativeAnswer unguarded
  use strict arg sel
  p = (" "self~wideAnswers" ")~pos(" "sel"="); if p > 0 then return self~wideAnswers~substr(p + sel~length + 1)~word(1)
  return self~nativeAnswer:super(sel)

::method xi_nsarray_initWithContentsOfURL_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithContentsOfFile:", .array~of(self~wayOf(args[1])))
::method xc_nsarray_arrayWithContentsOfURL_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "arrayWithContentsOfFile:", .array~of(self~wayOf(args[1])))
::method xi_nsarray_writeToURL_atomically_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "writeToFile:atomically:", .array~of(self~wayOf(args[1]), args[2]))
::method xi_nsarray_indexOfObjectIdenticalTo_inRange_ unguarded
  use strict arg o, args
  r = self~rangeIn(args[2], o~data~items, "-[NSArray indexOfObjectIdenticalTo:inRange:]"); do i = 1 to r[2]; if o~data[r[1] + i] == args[1]~v then return .OcV~new("ulong", r[1] + i - 1); end; return .OcV~new("ulong", 9223372036854775807)
::method xi_nsarray_firstObjectCommonWithArray_ unguarded
  use strict arg o, args
  do x over o~data; do y over args[1]~v~data; if self~same(x, y) then return .OcV~new("@", x); end; end; return self~nilObject
::method xi_nsarray_pathsMatchingExtensions_ unguarded
  use strict arg o, args
  l = .array~new; do x over o~data; e = self~text(self~send(.OcV~new("@", x), "pathExtension", .array~new)~v); do y over args[1]~v~data; if self~text(y) == e then do; l~append(x); leave; end; end; end; return self~arrayOf(l)
::method xi_nsarray_descriptionWithLocale_indent_ unguarded
  use strict arg o, args
  return self~ns(self~shown(o, self~convert(args[2], "ulong")))
::method xi_nsarray_enumerateObjectsAtIndexes_options_usingBlock_ unguarded
  use strict arg o, args
  self~overThem(o, self~placed(o, args[1]~v, "enumerateObjectsAtIndexes:options:usingBlock:"), self~convert(args[2], "ulong"), args[3]~v, "each"); return self~void
::method xi_nsarray_indexOfObjectWithOptions_passingTest_ unguarded
  use strict arg o, args
  return self~firstOf(self~overThem(o, self~upTo(o~data~items), self~convert(args[1], "ulong"), args[2]~v, "one"))
::method xi_nsarray_indexOfObjectAtIndexes_options_passingTest_ unguarded
  use strict arg o, args
  return self~firstOf(self~overThem(o, self~placed(o, args[1]~v, "indexOfObjectAtIndexes:options:passingTest:"), self~convert(args[2], "ulong"), args[3]~v, "one"))
::method xi_nsarray_indexOfObject_inSortedRange_options_usingComparator_ unguarded
  use strict arg o, args
  return self~sortedPlace(o, args)
::method xi_nsarray_addObserver_toObjectsAtIndexes_forKeyPath_options_context_ unguarded
  use strict arg o, args
  do i over self~placed(o, args[2]~v, "addObserver:toObjectsAtIndexes:forKeyPath:options:context:"); self~send(.OcV~new("@", o~data[i + 1]), "addObserver:forKeyPath:options:context:", .array~of(args[1], args[3], args[4], args[5])); end; return self~void
::method xi_nsarray_removeObserver_fromObjectsAtIndexes_forKeyPath_ unguarded
  use strict arg o, args
  do i over self~placed(o, args[2]~v, "removeObserver:fromObjectsAtIndexes:forKeyPath:"); self~send(.OcV~new("@", o~data[i + 1]), "removeObserver:forKeyPath:", .array~of(args[1], args[3])); end; return self~void
::method xi_nsarray_removeObserver_fromObjectsAtIndexes_forKeyPath_context_ unguarded
  use strict arg o, args
  do i over self~placed(o, args[2]~v, "removeObserver:fromObjectsAtIndexes:forKeyPath:context:"); self~send(.OcV~new("@", o~data[i + 1]), "removeObserver:forKeyPath:context:", .array~of(args[1], args[3], args[4])); end; return self~void
::method xi_nsmutablearray_replaceObjectsAtIndexes_withObjects_ unguarded
  use strict arg o, args
  if self~isLinked(o) then return self~onCopy(o, "replaceObjectsAtIndexes:withObjects:", args); l = self~placed(o, args[1]~v, "replaceObjectsAtIndexes:withObjects:"); n = args[2]~v~data~copy; if n~items \= l~items then self~throwNew("NSInvalidArgumentException", "*** -[__NSArrayM replaceObjectsAtIndexes:withObjects:]: count of array (" || n~items || ") differs from count of index set (" || l~items || ")"); do i = 1 to l~items; self~send(.OcV~new("@", o), "replaceObjectAtIndex:withObject:", .array~of(.OcV~new("ulong", l[i]), .OcV~new("@", n[i]))); end; return self~void
::method xi_nsmutablearray_replaceObjectsInRange_withObjectsFromArray_ unguarded
  use strict arg o, args
  if self~isLinked(o) then return self~onCopy(o, "replaceObjectsInRange:withObjectsFromArray:", args); r = self~rangeIn(args[1], o~data~items, "-[__NSArrayM replaceObjectsInRange:withObjectsFromArray:]"); n = args[2]~v~data~copy; do x over n; self~keep(x); end; self~send(.OcV~new("@", o), "removeObjectsInRange:", .array~of(args[1])); do i = 1 to n~items; self~send(.OcV~new("@", o), "insertObject:atIndex:", .array~of(.OcV~new("@", n[i]), .OcV~new("ulong", r[1] + i - 1))); self~drop(n[i]); end; return self~void
::method xi_nsmutablearray_replaceObjectsInRange_withObjectsFromArray_range_ unguarded
  use strict arg o, args
  if self~isLinked(o) then return self~onCopy(o, "replaceObjectsInRange:withObjectsFromArray:range:", args); return self~send(.OcV~new("@", o), "replaceObjectsInRange:withObjectsFromArray:", .array~of(args[1], self~send(args[2], "subarrayWithRange:", .array~of(args[3]))))
::method xi_nsmutablearray_removeObject_inRange_ unguarded
  use strict arg o, args
  if self~isLinked(o) then return self~onCopy(o, "removeObject:inRange:", args); r = self~rangeIn(args[2], o~data~items, "-[__NSArrayM removeObject:inRange:]"); x = args[1]~v; do i = r[1] + r[2] to r[1] + 1 by -1; if self~same(o~data[i], x) then self~send(.OcV~new("@", o), "removeObjectAtIndex:", .array~of(.OcV~new("ulong", i - 1))); end; return self~void
::method xi_nsmutablearray_removeObjectIdenticalTo_inRange_ unguarded
  use strict arg o, args
  if self~isLinked(o) then return self~onCopy(o, "removeObjectIdenticalTo:inRange:", args); r = self~rangeIn(args[2], o~data~items, "-[__NSArrayM removeObjectIdenticalTo:inRange:]"); x = args[1]~v; do i = r[1] + r[2] to r[1] + 1 by -1; if o~data[i] == x then self~send(.OcV~new("@", o), "removeObjectAtIndex:", .array~of(.OcV~new("ulong", i - 1))); end; return self~void
::method xi_nsmutablearray_sortWithOptions_usingComparator_ unguarded
  use strict arg o, args
  if self~isLinked(o) then return self~onCopy(o, "sortWithOptions:usingComparator:", args); return self~send(.OcV~new("@", o), "sortUsingComparator:", .array~of(args[2]))
::method xi_nsattributedstring_attributesAtIndex_longestEffectiveRange_inRange_ unguarded
  use strict arg o, args
  return self~longestRun(o, args[1], args[2], args[3], .nil)
::method xi_nsattributedstring_attribute_atIndex_longestEffectiveRange_inRange_ unguarded
  use strict arg o, args
  return self~longestRun(o, args[2], args[3], args[4], args[1]~v)
::method xi_nsdatecomponents_leapMonth unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "isLeapMonth", .array~new)
::method xc_nscharacterset_illegalCharacterSet unguarded
  use strict arg c, args
  self~refuse("NOT_HERE", "illegalCharacterSet: the characters that Unicode has not given out yet")
::method xi_nsobject_className unguarded
  use strict arg o, args
  return self~ns(o~cls~name)
::method xc_nsobject_version unguarded
  use strict arg c, args
  v = 0; if self~versions~hasIndex(c) then v = self~versions[c]; return .OcV~new("long", v)
::method xc_nsobject_setVersion_ unguarded
  use strict arg c, args
  self~versions[c] = self~convert(args[1], "long"); return self~void
::method xi_nsobject_classForCoder unguarded
  use strict arg o, args
  return .OcV~new("#", o~cls)
::method xi_nsobject_classForKeyedArchiver unguarded
  use strict arg o, args
  return .OcV~new("#", o~cls)
::method xi_nsobject_classForArchiver unguarded
  use strict arg o, args
  return .OcV~new("#", o~cls)
::method xi_nsobject_awakeAfterUsingCoder_ unguarded
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsobject_replacementObjectForCoder_ unguarded
  use strict arg o, args
  return .OcV~new("@", o)
::method xi_nsobject_validateValue_forKeyPath_error_ unguarded
  use strict arg o, args
  p = self~text(args[2]~v); if p~pos(".") = 0 then return self~send(.OcV~new("@", o), "validateValue:forKey:error:", .array~of(args[1], args[2], args[3])); i = p~lastPos("."); x = self~send(.OcV~new("@", o), "valueForKeyPath:", .array~of(self~ns(p~left(i - 1)))); return self~send(x, "validateValue:forKey:error:", .array~of(args[1], self~ns(p~substr(i + 1)), args[3]))
::method xi_nsobject_mutableArrayValueForKeyPath_ unguarded
  use strict arg o, args
  return self~farValue(o, args[1], "mutableArrayValueForKey:")
::method xi_nsobject_mutableSetValueForKeyPath_ unguarded
  use strict arg o, args
  return self~farValue(o, args[1], "mutableSetValueForKey:")
::method xi_nsobject_isEqualTo_ unguarded
  use strict arg o, args
  return self~bool(self~truth(self~send(.OcV~new("@", o), "isEqual:", .array~of(args[1]))))
::method xi_nsobject_isNotEqualTo_ unguarded
  use strict arg o, args
  return self~bool(\self~truth(self~send(.OcV~new("@", o), "isEqual:", .array~of(args[1]))))
::method xi_nsobject_isLessThan_ unguarded
  use strict arg o, args
  return self~bool(self~send(.OcV~new("@", o), "compare:", .array~of(args[1]))~v < 0)
::method xi_nsobject_isLessThanOrEqualTo_ unguarded
  use strict arg o, args
  return self~bool(self~send(.OcV~new("@", o), "compare:", .array~of(args[1]))~v <= 0)
::method xi_nsobject_isGreaterThan_ unguarded
  use strict arg o, args
  return self~bool(self~send(.OcV~new("@", o), "compare:", .array~of(args[1]))~v > 0)
::method xi_nsobject_isGreaterThanOrEqualTo_ unguarded
  use strict arg o, args
  return self~bool(self~send(.OcV~new("@", o), "compare:", .array~of(args[1]))~v >= 0)
::method xi_nsobject_doesContain_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "containsObject:", .array~of(args[1]))
::method xi_nsobject_isLike_ unguarded
  use strict arg o, args
  return self~likeThis(o, args[1], "LIKE")
::method xi_nsobject_isCaseInsensitiveLike_ unguarded
  use strict arg o, args
  return self~likeThis(o, args[1], "LIKE[c]")
::method xi_nsobject_willChangeValueForKey_withSetMutation_usingObjects_ unguarded
  use strict arg o, args
  self~setTold(o, args[1], self~convert(args[2], "ulong"), args[3]~v); return self~void
::method xi_nsobject_didChangeValueForKey_withSetMutation_usingObjects_ unguarded
  use strict arg o, args
  self~didChange(o, self~text(args[1]~v)); return self~void
::method xc_nsdata_dataWithBytesNoCopy_length_ unguarded
  use strict arg c, args
  return self~taken(args[1], args[2], .true)
::method xc_nsdata_dataWithBytesNoCopy_length_freeWhenDone_ unguarded
  use strict arg c, args
  return self~taken(args[1], args[2], self~truth(args[3]))
::method xi_nsdata_initWithBytesNoCopy_length_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "initWithBytes:length:", .array~of(args[1], args[2])); self~taken(args[1], args[2], .true); return v
::method xi_nsdata_initWithBytesNoCopy_length_freeWhenDone_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "initWithBytes:length:", .array~of(args[1], args[2])); self~taken(args[1], args[2], self~truth(args[3])); return v
::method xi_nsdata_initWithBytesNoCopy_length_deallocator_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "initWithBytes:length:", .array~of(args[1], args[2])); if args[3]~v \== .nil then self~callBlock(args[3]~v, .array~of(args[1], args[2])); return v
::method xc_nsdata_dataWithContentsOfURL_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "dataWithContentsOfFile:", .array~of(self~wayOf(args[1])))
::method xc_nsdata_dataWithContentsOfURL_options_error_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "dataWithContentsOfFile:options:error:", .array~of(self~wayOf(args[1]), args[2], args[3]))
::method xi_nsdata_initWithContentsOfURL_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithContentsOfFile:", .array~of(self~wayOf(args[1])))
::method xi_nsdata_initWithContentsOfFile_options_error_ unguarded
  use strict arg o, args
  s = self~readFile(args[1]~v, args[3]); if s == .nil then return .OcV~new("@NSData", .nil); o~data = .mutableBuffer~new(s); return .OcV~new("@NSData", o)
::method xi_nsdata_initWithContentsOfURL_options_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithContentsOfFile:options:error:", .array~of(self~wayOf(args[1]), args[2], args[3]))
::method xi_nsdata_getBytes_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "getBytes:length:", .array~of(args[1], .OcV~new("ulong", o~data~length)))
::method xi_nsdata_getBytes_range_ unguarded
  use strict arg o, args
  d = self~send(.OcV~new("@", o), "subdataWithRange:", .array~of(args[2])); return self~send(d, "getBytes:length:", .array~of(args[1], .OcV~new("ulong", d~v~data~length)))
::method xi_nsdata_writeToURL_atomically_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "writeToFile:atomically:", .array~of(self~wayOf(args[1]), args[2]))
::method xi_nsmutabledata_initWithCapacity_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new; return .OcV~new("@NSMutableData", o)
::method xi_nsmutabledata_initWithLength_ unguarded
  use strict arg o, args
  n = self~convert(args[1], "ulong"); if n > self~cellLimit then self~refuse("MEMORY", n "bytes are wanted, more than this interpreter gives"); o~data = .mutableBuffer~new("00"x~copies(n)); return .OcV~new("@NSMutableData", o)
::method xi_nsmutabledata_increaseLengthBy_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "setLength:", .array~of(.OcV~new("ulong", o~data~length + self~convert(args[1], "ulong"))))
::method xi_nsmutabledata_setData_ unguarded
  use strict arg o, args
  s = args[1]~v~data~string; self~send(.OcV~new("@", o), "setLength:", .array~of(.OcV~new("ulong", 0))); return self~send(.OcV~new("@", o), "appendData:", .array~of(self~dataOf(s)))
::method xc_nsdate_now unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "date", .array~new)
::method xi_nsdate_addTimeInterval_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "dateByAddingTimeInterval:", .array~of(args[1]))
::method xi_nsdate_descriptionWithLocale_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return self~send(.OcV~new("@", o), "description", .array~new); f = self~newOne("NSDateFormatter"); self~send(f, "setLocale:", .array~of(args[1])); self~send(f, "setDateStyle:", .array~of(.OcV~new("ulong", 4))); self~send(f, "setTimeStyle:", .array~of(.OcV~new("ulong", 4))); return self~send(f, "stringFromDate:", .array~of(.OcV~new("@", o)))
::method xi_nsnumber_descriptionWithLocale_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then if self~text(self~send(args[1], "localeIdentifier", .array~new)~v)~left(2) \== "en" then self~refuse("NOT_HERE", "a number in the words of another language than English"); return self~send(.OcV~new("@", o), "description", .array~new)
::method xc_nsdictionary_dictionaryWithContentsOfURL_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "dictionaryWithContentsOfFile:", .array~of(self~wayOf(args[1])))
::method xi_nsdictionary_initWithContentsOfURL_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithContentsOfFile:", .array~of(self~wayOf(args[1])))
::method xi_nsdictionary_writeToURL_atomically_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "writeToFile:atomically:", .array~of(self~wayOf(args[1]), args[2]))
::method xi_nsdictionary_descriptionWithLocale_indent_ unguarded
  use strict arg o, args
  return self~ns(self~shown(o, self~convert(args[2], "ulong")))
::method xi_nsdictionary_getObjects_andKeys_count_ unguarded
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); n = min(self~convert(args[3], "ulong"), o~data~keys~items); self~pourOut(args[1], o~data~values~section(1, n)); self~pourOut(args[2], o~data~keys~section(1, n)); return self~void
::method xi_nsdictionary_getObjects_andKeys_ unguarded
  use strict arg o, args
  self~unordered(o, "an NSDictionary"); self~pourOut(args[1], o~data~values); self~pourOut(args[2], o~data~keys); return self~void
::method xi_nsdictionary_initWithDictionary_copyItems_ unguarded
  use strict arg o, args
  if \self~truth(args[2]) then return self~send(.OcV~new("@", o), "initWithDictionary:", .array~of(args[1])); d = self~freshTable(.nil); t = args[1]~v~data; do i = 1 to t~keys~items; c = self~copyOf(t~values[i]); self~tablePut(d, t~keys[i], c); if \self~arc then self~drop(c); end; v = self~send(.OcV~new("@", o), "initWithDictionary:", .array~of(.OcV~new("@", d))); self~fromPool(d); return v
::method xi_nsdictionary_keysOfEntriesWithOptions_passingTest_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "keysOfEntriesPassingTest:", .array~of(args[2]))
::method xi_nsdictionary_keysSortedByValueWithOptions_usingComparator_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "keysSortedByValueUsingComparator:", .array~of(args[2]))
::method xi_nsdictionary_fileModificationDate unguarded
  use strict arg o, args
  return self~ofAttr(o, "NSFileModificationDate")
::method xi_nsdictionary_fileCreationDate unguarded
  use strict arg o, args
  return self~ofAttr(o, "NSFileCreationDate")
::method xi_nsdictionary_filePosixPermissions unguarded
  use strict arg o, args
  v = self~ofAttr(o, "NSFilePosixPermissions"); if v~v == .nil then return .OcV~new("ulong", 0); return self~send(v, "unsignedIntegerValue", .array~new)
::method xi_nsdictionary_fileOwnerAccountName unguarded
  use strict arg o, args
  return self~ofAttr(o, "NSFileOwnerAccountName")
::method xi_nsdictionary_fileGroupOwnerAccountName unguarded
  use strict arg o, args
  return self~ofAttr(o, "NSFileGroupOwnerAccountName")
::method xi_nsdictionary_fileOwnerAccountID unguarded
  use strict arg o, args
  return self~ofAttr(o, "NSFileOwnerAccountID")
::method xi_nsdictionary_fileGroupOwnerAccountID unguarded
  use strict arg o, args
  return self~ofAttr(o, "NSFileGroupOwnerAccountID")
::method xi_nsdictionary_fileIsImmutable unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsdictionary_fileIsAppendOnly unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsdictionary_fileExtensionHidden unguarded
  use strict arg o, args
  return self~bool(.false)
::method xc_nsexception_raise_format_arguments_ unguarded
  use strict arg c, args
  m = self~send(.OcV~new("@NSString", self~fresh(self~create("NSString"))), "initWithFormat:arguments:", .array~of(args[2], args[3])); self~throwNew(self~text(args[1]~v), self~text(m~v))
::method xi_nsfilehandle_writeData_error_ unguarded
  use strict arg o, args
  self~send(.OcV~new("@", o), "writeData:", .array~of(args[1])); return self~bool(.true)
::method xi_nsfilehandle_readDataUpToLength_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "readDataOfLength:", .array~of(args[1]))
::method xi_nsfilehandle_readDataToEndOfFileAndReturnError_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "readDataToEndOfFile", .array~new)
::method xi_nsfilehandle_seekToOffset_error_ unguarded
  use strict arg o, args
  self~send(.OcV~new("@", o), "seekToFileOffset:", .array~of(args[1])); return self~bool(.true)
::method xi_nsfilehandle_getOffset_error_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "offsetInFile", .array~new); if args[1]~v \== .nil then self~store(self~pointed(args[1]), .OcV~new("ulong", v~v)); return self~bool(.true)
::method xi_nsfilehandle_seekToEndReturningOffset_error_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "seekToEndOfFile", .array~new); if args[1]~v \== .nil then self~store(self~pointed(args[1]), .OcV~new("ulong", v~v)); return self~bool(.true)
::method xi_nsfilehandle_truncateAtOffset_error_ unguarded
  use strict arg o, args
  self~send(.OcV~new("@", o), "truncateFileAtOffset:", .array~of(args[1])); return self~bool(.true)
::method xi_nsfilemanager_copyItemAtURL_toURL_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "copyItemAtPath:toPath:error:", .array~of(self~wayOf(args[1]), self~wayOf(args[2]), args[3]))
::method xi_nsfilemanager_moveItemAtURL_toURL_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "moveItemAtPath:toPath:error:", .array~of(self~wayOf(args[1]), self~wayOf(args[2]), args[3]))
::method xi_nsfilemanager_removeItemAtURL_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "removeItemAtPath:error:", .array~of(self~wayOf(args[1]), args[2]))
::method xi_nsfilemanager_createDirectoryAtURL_withIntermediateDirectories_attributes_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "createDirectoryAtPath:withIntermediateDirectories:attributes:error:", .array~of(self~wayOf(args[1]), args[2], args[3], args[4]))
::method xi_nsfilemanager_displayNameAtPath_ unguarded
  use strict arg o, args
  p = self~text(args[1]~v)~strip("T", "/"); return self~ns(p~substr(p~lastPos("/") + 1))
::method xi_nsfilemanager_createSymbolicLinkAtPath_withDestinationPath_error_ unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "symbolic links: the files of a run are plain ones")
::method xi_nsfilemanager_changeCurrentDirectoryPath_ unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "changing the current folder")
::method xi_nsformatter_isPartialStringValid_newEditingString_errorDescription_ unguarded
  use strict arg o, args
  return self~bool(.true)
::method xi_nsformatter_attributedStringForObjectValue_withDefaultAttributes_ unguarded
  use strict arg o, args
  return self~nilObject
::method xi_nshashtable_unionHashTable_ unguarded
  use strict arg o, args
  do x over self~walk(args[1]~v); self~send(.OcV~new("@", o), "addObject:", .array~of(.OcV~new("@", x))); end; return self~void
::method xi_nshashtable_minusHashTable_ unguarded
  use strict arg o, args
  do x over self~walk(args[1]~v); self~send(.OcV~new("@", o), "removeObject:", .array~of(.OcV~new("@", x))); end; return self~void
::method xi_nshashtable_intersectHashTable_ unguarded
  use strict arg o, args
  do x over self~walk(o); if \self~truth(self~send(args[1], "containsObject:", .array~of(.OcV~new("@", x)))) then self~send(.OcV~new("@", o), "removeObject:", .array~of(.OcV~new("@", x))); end; return self~void
::method xi_nshashtable_intersectsHashTable_ unguarded
  use strict arg o, args
  do x over self~walk(o); if self~truth(self~send(args[1], "containsObject:", .array~of(.OcV~new("@", x)))) then return self~bool(.true); end; return self~bool(.false)
::method xi_nshashtable_isSubsetOfHashTable_ unguarded
  use strict arg o, args
  do x over self~walk(o); if \self~truth(self~send(args[1], "containsObject:", .array~of(.OcV~new("@", x)))) then return self~bool(.false); end; return self~bool(.true)
::method xi_nshashtable_isEqualToHashTable_ unguarded
  use strict arg o, args
  if self~walk(o)~items \= self~walk(args[1]~v)~items then return self~bool(.false); return self~send(.OcV~new("@", o), "isSubsetOfHashTable:", .array~of(args[1]))
::method xc_nsindexpath_indexPathForRow_inSection_ unguarded
  use strict arg c, args
  return self~pathOf(.array~of(self~convert(args[2], "long"), self~convert(args[1], "long")))
::method xc_nsindexpath_indexPathForItem_inSection_ unguarded
  use strict arg c, args
  return self~pathOf(.array~of(self~convert(args[2], "long"), self~convert(args[1], "long")))
::method xi_nsindexpath_row unguarded
  use strict arg o, args
  return self~stepOf(o, 2, "row")
::method xi_nsindexpath_item unguarded
  use strict arg o, args
  return self~stepOf(o, 2, "item")
::method xi_nsindexpath_section unguarded
  use strict arg o, args
  return self~stepOf(o, 1, "section")
::method xi_nsindexpath_getIndexes_ unguarded
  use strict arg o, args
  do i = 1 to o~data["l"]~items; self~putCell(args[1], i - 1, "ulong", o~data["l"][i]); end; return self~void
::method xi_nsindexpath_initWithIndexes_length_ unguarded
  use strict arg o, args
  l = .array~new; do i = 1 to self~convert(args[2], "ulong"); l~append(self~getCell(args[1], i - 1)); end; return self~pathOf(l, o)
::method xi_nsindexset_initWithIndexSet_ unguarded
  use strict arg o, args
  return self~setAt(o, self~atOf(args[1]~v)~copy)
::method xi_nsindexset_containsIndexes_ unguarded
  use strict arg o, args
  l = self~atOf(o); do x over self~atOf(args[1]~v); if \l~hasItem(x) then return self~bool(.false); end; return self~bool(.true)
::method xi_nsindexset_countOfIndexesInRange_ unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~atIn(o, args[1])~items)
::method xi_nsindexset_intersectsIndexesInRange_ unguarded
  use strict arg o, args
  return self~bool(self~atIn(o, args[1])~items > 0)
::method xi_nsindexset_enumerateIndexesInRange_options_usingBlock_ unguarded
  use strict arg o, args
  self~overAt(self~atIn(o, args[1]), self~convert(args[2], "ulong"), args[3]~v, "each"); return self~void
::method xi_nsindexset_enumerateIndexesWithOptions_usingBlock_ unguarded
  use strict arg o, args
  self~overAt(self~atOf(o), self~convert(args[1], "ulong"), args[2]~v, "each"); return self~void
::method xi_nsindexset_indexPassingTest_ unguarded
  use strict arg o, args
  return self~firstOf(self~overAt(self~atOf(o), 0, args[1]~v, "one"))
::method xi_nsindexset_indexWithOptions_passingTest_ unguarded
  use strict arg o, args
  return self~firstOf(self~overAt(self~atOf(o), self~convert(args[1], "ulong"), args[2]~v, "one"))
::method xi_nsindexset_indexInRange_options_passingTest_ unguarded
  use strict arg o, args
  return self~firstOf(self~overAt(self~atIn(o, args[1]), self~convert(args[2], "ulong"), args[3]~v, "one"))
::method xi_nsindexset_indexesPassingTest_ unguarded
  use strict arg o, args
  return self~indexes(self~overAt(self~atOf(o), 0, args[1]~v, "all"))
::method xi_nsindexset_enumerateRangesUsingBlock_ unguarded
  use strict arg o, args
  self~overRuns(self~atOf(o), 0, args[1]~v); return self~void
::method xi_nsindexset_enumerateRangesWithOptions_usingBlock_ unguarded
  use strict arg o, args
  self~overRuns(self~atOf(o), self~convert(args[1], "ulong"), args[2]~v); return self~void
::method xi_nsindexset_enumerateRangesInRange_options_usingBlock_ unguarded
  use strict arg o, args
  self~overRuns(self~atIn(o, args[1]), self~convert(args[2], "ulong"), args[3]~v); return self~void
::method xi_nsindexset_indexGreaterThanOrEqualToIndex_ unguarded
  use strict arg o, args
  n = self~convert(args[1], "ulong"); do x over self~atOf(o); if x >= n then return .OcV~new("ulong", x); end; return .OcV~new("ulong", 9223372036854775807)
::method xi_nsindexset_indexLessThanOrEqualToIndex_ unguarded
  use strict arg o, args
  n = self~convert(args[1], "ulong"); r = 9223372036854775807; do x over self~atOf(o); if x <= n then r = x; end; return .OcV~new("ulong", r)
::method xi_nsindexset_getIndexes_maxCount_inIndexRange_ unguarded
  use strict arg o, args
  l = self~atOf(o); if args[3]~v \== .nil then l = self~atIn(o, self~pointed(args[3])); n = min(l~items, self~convert(args[2], "ulong")); do i = 1 to n; self~putCell(args[1], i - 1, "ulong", l[i]); end; return .OcV~new("ulong", n)
::method xi_nsmutableindexset_removeIndexes_ unguarded
  use strict arg o, args
  do x over self~atOf(args[1]~v)~copy; self~send(.OcV~new("@", o), "removeIndex:", .array~of(.OcV~new("ulong", x))); end; return self~void
::method xi_nsmutableindexset_shiftIndexesStartingAtIndex_by_ unguarded
  use strict arg o, args
  return self~shiftAt(o, self~convert(args[1], "ulong"), self~convert(args[2], "long"))
::method xc_nskeyedarchiver_archiveRootObject_toFile_ unguarded
  use strict arg c, args
  return self~send(self~send(.OcV~new("#", c), "archivedDataWithRootObject:", .array~of(args[1])), "writeToFile:atomically:", .array~of(args[2], .OcV~new("bool", 1)))
::method xc_nskeyedunarchiver_unarchiveObjectWithFile_ unguarded
  use strict arg c, args
  s = self~readFile(args[1]~v, self~noError); if s == .nil then return self~nilObject; return self~send(.OcV~new("#", c), "unarchiveObjectWithData:", .array~of(self~dataOf(s)))
::method xc_nskeyedunarchiver_unarchivedArrayOfObjectsOfClass_fromData_error_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "unarchivedObjectOfClasses:fromData:error:", .array~of(self~classSet(args[1], "NSArray"), args[2], args[3]))
::method xc_nskeyedunarchiver_unarchivedArrayOfObjectsOfClasses_fromData_error_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "unarchivedObjectOfClasses:fromData:error:", .array~of(self~classSet(args[1], "NSArray"), args[2], args[3]))
::method xc_nskeyedunarchiver_unarchivedDictionaryWithKeysOfClass_objectsOfClass_fromData_error_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "unarchivedObjectOfClasses:fromData:error:", .array~of(self~classSet(args[1], "NSDictionary", args[2]), args[3], args[4]))
::method xc_nsstring_stringWithContentsOfURL_encoding_error_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "stringWithContentsOfFile:encoding:error:", .array~of(self~wayOf(args[1]), args[2], args[3]))
::method xc_nsstring_stringWithContentsOfURL_usedEncoding_error_ unguarded
  use strict arg c, args
  if args[2]~v \== .nil then self~store(self~pointed(args[2]), .OcV~new("ulong", 4)); return self~send(.OcV~new("#", c), "stringWithContentsOfFile:encoding:error:", .array~of(self~wayOf(args[1]), .OcV~new("ulong", 4), args[3]))
::method xc_nsstring_stringWithContentsOfFile_usedEncoding_error_ unguarded
  use strict arg c, args
  if args[2]~v \== .nil then self~store(self~pointed(args[2]), .OcV~new("ulong", 4)); return self~send(.OcV~new("#", c), "stringWithContentsOfFile:encoding:error:", .array~of(args[1], .OcV~new("ulong", 4), args[3]))
::method xi_nsstring_initWithContentsOfURL_encoding_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "initWithContentsOfFile:encoding:error:", .array~of(self~wayOf(args[1]), args[2], args[3]))
::method xi_nsstring_initWithContentsOfFile_usedEncoding_error_ unguarded
  use strict arg o, args
  if args[2]~v \== .nil then self~store(self~pointed(args[2]), .OcV~new("ulong", 4)); return self~send(.OcV~new("@", o), "initWithContentsOfFile:encoding:error:", .array~of(args[1], .OcV~new("ulong", 4), args[3]))
::method xi_nsstring_writeToURL_atomically_encoding_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "writeToFile:atomically:encoding:error:", .array~of(self~wayOf(args[1]), args[2], args[3], args[4]))
::method xi_nsstring_initWithBytes_length_encoding_ unguarded
  use strict arg o, args
  d = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", .array~of(args[1], args[2])); return self~send(.OcV~new("@", o), "initWithData:encoding:", .array~of(d, args[3]))
::method xi_nsstring_initWithBytesNoCopy_length_encoding_freeWhenDone_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "initWithBytes:length:encoding:", .array~of(args[1], args[2], args[3])); self~taken(args[1], args[2], self~truth(args[4])); return v
::method xi_nsstring_initWithCharactersNoCopy_length_freeWhenDone_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "initWithCharacters:length:", .array~of(args[1], args[2])); if self~truth(args[3]) then self~taken(args[1], .OcV~new("ulong", 2 * self~convert(args[2], "ulong")), .true); return v
::method xi_nsstring_initWithFormat_locale_ unguarded
  use strict arg o, args
  self~plainLocale(args[2]); return self~send(.OcV~new("@", o), "initWithFormat:", args~section(1, 1)~~appendAll(args~section(3)))
::method xi_nsstring_initWithFormat_locale_arguments_ unguarded
  use strict arg o, args
  self~plainLocale(args[2]); return self~send(.OcV~new("@", o), "initWithFormat:arguments:", .array~of(args[1], args[3]))
::method xi_nsstring_rangeOfCharacterFromSet_options_ unguarded
  use strict arg o, args
  return self~setIn(o, args[1], self~convert(args[2], "ulong"), 0, self~units(o~data~string))
::method xi_nsstring_rangeOfCharacterFromSet_options_range_ unguarded
  use strict arg o, args
  n = self~units(o~data~string); r = self~rangeIn(args[3], n, "-[NSString rangeOfCharacterFromSet:options:range:]"); return self~setIn(o, args[1], self~convert(args[2], "ulong"), r[1], r[2])
::method xi_nsstring_rangeOfString_options_range_locale_ unguarded
  use strict arg o, args
  self~plainLocale(args[4]); return self~send(.OcV~new("@", o), "rangeOfString:options:range:", .array~of(args[1], args[2], args[3]))
::method xi_nsstring_compare_options_range_ unguarded
  use strict arg o, args
  return self~send(self~send(.OcV~new("@", o), "substringWithRange:", .array~of(args[3])), "compare:options:", .array~of(args[1], args[2]))
::method xi_nsstring_compare_options_range_locale_ unguarded
  use strict arg o, args
  self~plainLocale(args[4]); return self~send(self~send(.OcV~new("@", o), "substringWithRange:", .array~of(args[3])), "compare:options:", .array~of(args[1], args[2]))
::method xi_nsstring_getCString_maxLength_encoding_ unguarded
  use strict arg o, args
  return self~cOut(o, args[1], self~convert(args[2], "ulong"), self~convert(args[3], "ulong"))
::method xi_nsstring_dataUsingEncoding_allowLossyConversion_ unguarded
  use strict arg o, args
  d = self~send(.OcV~new("@", o), "dataUsingEncoding:", .array~of(args[1])); if d~v \== .nil | \self~truth(args[2]) then return d; if self~convert(args[1], "ulong") \= 1 then self~refuse("NOT_HERE", "a lossy conversion to another encoding than ASCII"); s = ""; do u over self~unitsOf(self~bare(o~data~string)); if u < 128 then s = s || d2c(u); else if u < 56320 | u > 57343 then s = s || "?"; end; return self~dataOf(s)
::method xc_nsstring_defaultCStringEncoding unguarded
  use strict arg c, args
  return .OcV~new("ulong", 4)
::method xc_nsstring_localizedNameOfStringEncoding_ unguarded
  use strict arg c, args
  n = self~convert(args[1], "ulong"); w = ""; if n = 4 then w = "Unicode (UTF-8)"; if n = 1 then w = "Western (ASCII)"; if n = 5 then w = "Western (ISO Latin 1)"; if n = 10 then w = "Unicode (UTF-16)"; if w == "" then self~refuse("NOT_HERE", "the name of encoding" n); return self~ns(w)
::method xi_nsstring_fastestEncoding unguarded
  use strict arg o, args
  if self~ascii(o~data~string) then return .OcV~new("ulong", 1); return .OcV~new("ulong", 10)
::method xi_nsstring_smallestEncoding unguarded
  use strict arg o, args
  if self~ascii(o~data~string) then return .OcV~new("ulong", 1); return .OcV~new("ulong", 10)
::method xi_nsstring_fileSystemRepresentation unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "UTF8String", .array~new)
::method xi_nsstring_getFileSystemRepresentation_maxLength_ unguarded
  use strict arg o, args
  return self~cOut(o, args[1], self~convert(args[2], "ulong"), 4)
::method xi_nsstring_stringByExpandingTildeInPath unguarded
  use strict arg o, args
  s = o~data~string; if s == "~" | s~left(2) == "~/" then s = self~homeWay || s~substr(2); s = s~strip("T", "/"); if s == "" & o~data~length > 0 then s = "/"; return self~ns(s)
::method xi_nsstring_stringByAbbreviatingWithTildeInPath unguarded
  use strict arg o, args
  s = o~data~string; h = self~homeWay; if s == h | s~left(h~length + 1) == h"/" then s = "~" || s~substr(h~length + 1); return self~ns(s)
::method xi_nsstring_stringsByAppendingPaths_ unguarded
  use strict arg o, args
  l = .array~new; do x over args[1]~v~data; l~append(self~send(.OcV~new("@", o), "stringByAppendingPathComponent:", .array~of(.OcV~new("@", x)))~v); end; return self~arrayOf(l)
::method xi_nsstring_lineRangeForRange_ unguarded
  use strict arg o, args
  r = self~linesAt(o, args[1], .false); return self~range2(r[1], r[2] - r[1])
::method xi_nsstring_paragraphRangeForRange_ unguarded
  use strict arg o, args
  r = self~linesAt(o, args[1], .true); return self~range2(r[1], r[2] - r[1])
::method xi_nsstring_getLineStart_end_contentsEnd_forRange_ unguarded
  use strict arg o, args
  r = self~linesAt(o, args[4], .false); self~putOne(args[1], r[1]); self~putOne(args[2], r[2]); self~putOne(args[3], r[3]); return self~void
::method xi_nsstring_getParagraphStart_end_contentsEnd_forRange_ unguarded
  use strict arg o, args
  r = self~linesAt(o, args[4], .true); self~putOne(args[1], r[1]); self~putOne(args[2], r[2]); self~putOne(args[3], r[3]); return self~void
::method xi_nsstring_rangeOfComposedCharacterSequencesForRange_ unguarded
  use strict arg o, args
  r = args[1]~v~cells; l = r["location"]~v; n = r["length"]~v; if n = 0 then return self~send(.OcV~new("@", o), "rangeOfComposedCharacterSequenceAtIndex:", .array~of(.OcV~new("ulong", l))); a = self~send(.OcV~new("@", o), "rangeOfComposedCharacterSequenceAtIndex:", .array~of(.OcV~new("ulong", l)))~v~cells; b = self~send(.OcV~new("@", o), "rangeOfComposedCharacterSequenceAtIndex:", .array~of(.OcV~new("ulong", l + n - 1)))~v~cells; return self~range2(a["location"]~v, b["location"]~v + b["length"]~v - a["location"]~v)
::method xi_nsstring_getCharacters_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "getCharacters:range:", .array~of(args[1], self~range2(0, self~units(o~data~string))))
::method xc_nslocale_autoupdatingCurrentLocale unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "currentLocale", .array~new)
::method xc_nslocale_preferredLanguages unguarded
  use strict arg c, args
  return self~textsOf(.array~of("en-US"))
::method xc_nslocale_canonicalLocaleIdentifierFromString_ unguarded
  use strict arg c, args
  return self~ns(self~text(args[1]~v)~changeStr("-", "_"))
::method xi_nslocale_languageCode unguarded
  use strict arg o, args
  parse value self~text(self~send(.OcV~new("@", o), "localeIdentifier", .array~new)~v)~changeStr("-", "_") with l "_"; return self~ns(l)
::method xi_nslocale_countryCode unguarded
  use strict arg o, args
  parse value self~text(self~send(.OcV~new("@", o), "localeIdentifier", .array~new)~v)~changeStr("-", "_") with "_" k "@"; if k~length > 2 then parse var k . "_" k; if k == "" then return .OcV~new("@NSString", .nil); return self~ns(k~word(1)~left(2))
::method xi_nslocale_objectForKey_ unguarded
  use strict arg o, args
  return self~localeKnows(o, self~text(args[1]~v))
::method xi_nslock_lockBeforeDate_ unguarded
  use strict arg o, args
  return self~lockBy(o, "tryLock", .array~new, args[1])
::method xi_nsrecursivelock_lockBeforeDate_ unguarded
  use strict arg o, args
  return self~lockBy(o, "tryLock", .array~new, args[1])
::method xi_nsrecursivelock_name unguarded
  use strict arg o, args
  self~slots(o); return self~held2(o, "name")
::method xi_nsrecursivelock_setName_ unguarded
  use strict arg o, args
  self~slots(o); self~putCopy(o, "name", args[1]~v); return self~void
::method xc_nsorderedset_orderedSetWithObjects_count_ unguarded
  use strict arg c, args
  l = .array~new; do i = 1 to self~convert(args[2], "ulong"); l~append(self~getCell(args[1], i - 1)); end; return self~inOrder(c, l)
::method xc_nsorderedset_orderedSetWithArray_range_copyItems_ unguarded
  use strict arg c, args
  l = self~send(args[1], "subarrayWithRange:", .array~of(args[2]))~v~data; return self~inOrder(c, self~maybeCopies(l, args[3]))
::method xc_nsorderedset_orderedSetWithSet_copyItems_ unguarded
  use strict arg c, args
  return self~inOrder(c, self~maybeCopies(self~partsOf2(args[1]~v), args[2]))
::method xi_nsorderedset_initWithObjects_count_ unguarded
  use strict arg o, args
  l = .array~new; do i = 1 to self~convert(args[2], "ulong"); l~append(self~getCell(args[1], i - 1)); end; return self~orderly(o, l)
::method xi_nsorderedset_initWithArray_copyItems_ unguarded
  use strict arg o, args
  l = self~maybeCopies(args[1]~v~data~copy, args[2]); v = self~orderly(o, l); self~copiesGone(l, args[2]); return v
::method xi_nsorderedset_initWithArray_range_copyItems_ unguarded
  use strict arg o, args
  l = self~maybeCopies(self~send(args[1], "subarrayWithRange:", .array~of(args[2]))~v~data, args[3]); v = self~orderly(o, l); self~copiesGone(l, args[3]); return v
::method xi_nsorderedset_initWithSet_copyItems_ unguarded
  use strict arg o, args
  l = self~maybeCopies(self~partsOf2(args[1]~v), args[2]); v = self~orderly(o, l); self~copiesGone(l, args[2]); return v
::method xi_nsorderedset_initWithOrderedSet_copyItems_ unguarded
  use strict arg o, args
  l = self~maybeCopies(self~partsOf2(args[1]~v), args[2]); v = self~orderly(o, l); self~copiesGone(l, args[2]); return v
::method xi_nsorderedset_indexOfObject_inSortedRange_options_usingComparator_ unguarded
  use strict arg o, args
  return self~sortedPlace(self~asArray(o)~v, args)
::method xc_nsorderedset_supportsSecureCoding unguarded
  use strict arg c, args
  return self~bool(.true)
::method xi_nsmutableorderedset_replaceObjectsAtIndexes_withObjects_ unguarded
  use strict arg o, args
  a = self~asArray(o, "NSMutableArray"); self~send(a, "replaceObjectsAtIndexes:withObjects:", args); return self~reorder(o, a~v~data)
::method xi_nsmutableorderedset_addObjects_count_ unguarded
  use strict arg o, args
  l = .array~new; do i = 1 to self~convert(args[2], "ulong"); l~append(self~getCell(args[1], i - 1)); end; self~orderly(o, l); self~changed(o); return self~void
::method xi_nsmutableorderedset_sortRange_options_usingComparator_ unguarded
  use strict arg o, args
  r = self~rangeIn(args[1], o~data~items, "-[__NSOrderedSetM sortRange:options:usingComparator:]"); m = self~arrayOf(o~data~section(r[1] + 1, r[2])); s = self~send(m, "sortedArrayUsingComparator:", .array~of(args[3]))~v~data; return self~reorder(o, o~data~section(1, r[1])~~appendAll(s)~~appendAll(o~data~section(r[1] + r[2] + 1)))
::method xc_nspredicate_predicateWithFormat_arguments_ unguarded
  use strict arg c, args
  l = self~ofRest(args[2], "predicateWithFormat:arguments:"); return self~send(.OcV~new("#", c), "predicateWithFormat:", .array~of(args[1])~~appendAll(l))
::method xi_nsmutableset_filterUsingPredicate_ unguarded
  use strict arg o, args
  if self~isLinked(o) then return self~onCopy(o, "filterUsingPredicate:", args); l = self~walk(o); do x over l; if \self~holds(args[1]~v, x) then self~send(.OcV~new("@", o), "removeObject:", .array~of(.OcV~new("@", x))); end; return self~void
::method xi_nsmutableset_setSet_ unguarded
  use strict arg o, args
  if self~isLinked(o) then return self~onCopy(o, "setSet:", args); l = self~partsOf2(args[1]~v); do x over l; self~keep(x); end; self~send(.OcV~new("@", o), "removeAllObjects", .array~new); do x over l; self~send(.OcV~new("@", o), "addObject:", .array~of(.OcV~new("@", x))); self~drop(x); end; return self~void
::method xc_nsset_setWithSet_ unguarded
  use strict arg c, args
  v = self~send(self~send(.OcV~new("#", c), "alloc", .array~new), "initWithSet:", args); if \self~arc then self~later(v~v); return v
::method xi_nsset_initWithObjects_count_ unguarded
  use strict arg o, args
  l = .array~new; do i = 1 to self~convert(args[2], "ulong"); l~append(self~getCell(args[1], i - 1)); end; return self~send(.OcV~new("@", o), "initWithArray:", .array~of(self~arrayOf(l)))
::method xi_nsset_initWithSet_copyItems_ unguarded
  use strict arg o, args
  l = self~maybeCopies(self~partsOf2(args[1]~v), args[2]); b = self~arrayOf(l); v = self~send(.OcV~new("@", o), "initWithArray:", .array~of(b)); self~fromPool(b~v); self~copiesGone(l, args[2]); return v
::method xi_nsset_makeObjectsPerformSelector_withObject_ unguarded
  use strict arg o, args
  do x over self~walk(o); self~send(.OcV~new("@", x), args[1]~v, .array~of(args[2])); end; return self~void
::method xi_nsset_enumerateObjectsWithOptions_usingBlock_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "enumerateObjectsUsingBlock:", .array~of(args[2]))
::method xi_nsset_objectsWithOptions_passingTest_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "objectsPassingTest:", .array~of(args[2]))
::method xi_nsprocessinfo_hostName unguarded
  use strict arg o, args
  self~note("MACHINE", "the name of the machine is made up here"); return self~ns("localhost")
::method xi_nsprocessinfo_setProcessName_ unguarded
  use strict arg o, args
  self~procName(self~text(args[1]~v)); return self~void
::method xi_nsprocessinfo_beginActivityWithOptions_reason_ unguarded
  use strict arg o, args
  return .OcV~new("@", self~fresh(self~create("NSObject")))
::method xi_nsprocessinfo_endActivity_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsprocessinfo_performActivityWithOptions_reason_usingBlock_ unguarded
  use strict arg o, args
  self~callBlock(args[3]~v, .array~new); return self~void
::method xi_nsprocessinfo_disableSuddenTermination unguarded
  use strict arg o, args
  return self~void
::method xi_nsprocessinfo_enableSuddenTermination unguarded
  use strict arg o, args
  return self~void
::method xi_nsprogress_setUserInfoObject_forKey_ unguarded
  use strict arg o, args
  d = self~progressKnows(o); if args[1]~v == .nil then self~send(d, "removeObjectForKey:", .array~of(args[2])); else self~send(d, "setObject:forKey:", args); return self~void
::method xi_nsprogress_userInfo unguarded
  use strict arg o, args
  return self~send(self~progressKnows(o), "copy", .array~new)
::method xi_nsprogress_kind unguarded
  use strict arg o, args
  return self~held2(o, "kind")
::method xi_nsprogress_setKind_ unguarded
  use strict arg o, args
  self~putCopy(o, "kind", args[1]~v); return self~void
::method xi_nsprogress_performAsCurrentWithPendingUnitCount_usingBlock_ unguarded
  use strict arg o, args
  self~send(.OcV~new("@", o), "becomeCurrentWithPendingUnitCount:", .array~of(args[1])); self~callBlock(args[2]~v, .array~new); return self~send(.OcV~new("@", o), "resignCurrent", .array~new)
::method xc_nspropertylistserialization_dataFromPropertyList_format_errorDescription_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "dataWithPropertyList:format:options:error:", .array~of(args[1], args[2], .OcV~new("ulong", 0), self~noError))
::method xc_nspropertylistserialization_propertyListFromData_mutabilityOption_format_errorDescription_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "propertyListWithData:options:format:error:", .array~of(args[1], args[2], args[3], self~noError))
::method xi_nsregularexpression_options unguarded
  use strict arg o, args
  v = 0; if o~data~hasIndex("options") then v = o~data["options"]; return .OcV~new("ulong", v)
::method xc_nsregularexpression_escapedPatternForString_ unguarded
  use strict arg c, args
  s = self~text(args[1]~v); r = ""; do i = 1 to s~length; x = s~subchar(i); if "*?+[(){}^$|\./"~pos(x) > 0 then r = r || "\"; r = r || x; end; return self~ns(r)
::method xi_nsregularexpression_replaceMatchesInString_options_range_withTemplate_ unguarded
  use strict arg o, args
  n = self~send(.OcV~new("@", o), "numberOfMatchesInString:options:range:", .array~of(args[1], args[2], args[3])); s = self~send(.OcV~new("@", o), "stringByReplacingMatchesInString:options:range:withTemplate:", .array~of(args[1], args[2], args[3], args[4])); self~send(args[1], "setString:", .array~of(s)); return n
::method xi_nsregularexpression_replacementStringForResult_inString_offset_template_ unguarded
  use strict arg o, args
  return self~filledIn(o, args)
::method xi_nstextcheckingresult_resultByAdjustingRangesWithOffset_ unguarded
  use strict arg o, args
  n = self~convert(args[1], "long"); r = self~boxFor("NSTextCheckingResult"); do k over o~data~allIndexes; r~data[k] = o~data[k]; if r~data[k]~isA(.OcObject) then self~keep(r~data[k]); end; m = .array~new; do i = 1 to o~data["m"]~items; x = o~data["m"][i]; if x~isA(.array) then if x~items > 1 then x = .array~of(x[1] + n)~~appendAll(x~section(2)); m[i] = x; end; r~data["m"] = m; return .OcV~new("@NSTextCheckingResult", r)
::method xi_nsrunloop_currentMode unguarded
  use strict arg o, args
  return self~nilObject
::method xi_nsrunloop_cancelPerformSelectorsWithTarget_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("#", self~classNamed("NSObject")), "cancelPreviousPerformRequestsWithTarget:", args)
::method xi_nsrunloop_cancelPerformSelector_target_argument_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("#", self~classNamed("NSObject")), "cancelPreviousPerformRequestsWithTarget:selector:object:", .array~of(args[2], args[1], args[3]))
::method xi_nsscanner_charactersToBeSkipped unguarded
  use strict arg o, args
  if o~data~hasIndex("skipped") then return self~held2(o, "skipped"); return self~send(.OcV~new("#", self~classNamed("NSCharacterSet")), "whitespaceAndNewlineCharacterSet", .array~new)
::method xi_nsscanner_caseSensitive unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsscanner_setCaseSensitive_ unguarded
  use strict arg o, args
  if self~truth(args[1]) then self~refuse("NOT_HERE", "an NSScanner that minds the case of letters"); return self~void
::method xi_nsscanner_setLocale_ unguarded
  use strict arg o, args
  self~plainLocale(args[1]); self~put2(o, "locale", args[1]~v); return self~void
::method xi_nsscanner_locale unguarded
  use strict arg o, args
  return self~held2(o, "locale")
::method xc_nsscanner_localizedScannerWithString_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "scannerWithString:", .array~of(args[1]))
::method xi_nsscanner_scanHexLongLong_ unguarded
  use strict arg o, args
  return self~hexScan(o, args[1])
::method xi_nsoutputstream_initToBuffer_capacity_ unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "a stream that writes into a buffer of the program's own")
::method xi_nstimezone_localizedName_locale_ unguarded
  use strict arg o, args
  return self~zoneSays(o, self~convert(args[1], "long"), args[2])
::method xc_nsurl_fileURLWithPathComponents_ unguarded
  use strict arg c, args
  return self~send(.OcV~new("#", c), "fileURLWithPath:", .array~of(self~send(.OcV~new("#", self~classNamed("NSString")), "pathWithComponents:", args)))
::method xc_nsurl_fileURLWithPath_relativeToURL_ unguarded
  use strict arg c, args
  return self~fileUnder(c, args[1], args[2])
::method xi_nsurl_initWithString_relativeToURL_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("#", self~classNamed("NSURL")), "URLWithString:relativeToURL:", .array~of(args[1], args[2])); if v~v == .nil then return v; o~data = .directory~new; o~data["text"] = v~v~data["text"]; if v~v~data~hasIndex("base") then self~put2(o, "base", v~v~data["base"]); return .OcV~new("@NSURL", o)
::method xi_nsurl_initWithScheme_host_path_ unguarded
  use strict arg o, args
  h = ""; if args[2]~v \== .nil then h = self~text(args[2]~v); return self~urlOf(self~text(args[1]~v) || "://" || h || self~percent(self~text(args[3]~v), self~pathOnes), o)
::method xi_nsurl_standardizedURL unguarded
  use strict arg o, args
  return self~tidyUrl(o)
::method xi_nsurl_URLByStandardizingPath unguarded
  use strict arg o, args
  return self~tidyUrl(o)
::method xi_nsurl_URLByResolvingSymlinksInPath unguarded
  use strict arg o, args
  return self~tidyUrl(o)
::method xi_nsurl_filePathURL unguarded
  use strict arg o, args
  if \self~truth(self~send(.OcV~new("@", o), "isFileURL", .array~new)) then return self~nilObject; self~keep(o); self~later(o); return .OcV~new("@NSURL", o)
::method xi_nsurl_isFileReferenceURL unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsurl_checkResourceIsReachableAndReturnError_ unguarded
  use strict arg o, args
  p = self~urlPath(o); if self~files~hasIndex(p) | self~isFolder(p) then return self~bool(.true); self~failed(args[1], "NSCocoaErrorDomain", 260, "The file couldn" || "e28099"x || "t be opened because there is no such file."); return self~bool(.false)
::method xi_nsurl_resourceSpecifier unguarded
  use strict arg o, args
  s = self~text(self~send(.OcV~new("@", o), "absoluteString", .array~new)~v); return self~ns(s~substr(s~pos(":") + 1))
::method xi_nsurlcomponents_initWithURL_resolvingAgainstBaseURL_ unguarded
  use strict arg o, args
  u = args[1]; if self~truth(args[2]) then u = self~send(args[1], "absoluteURL", .array~new); return self~send(.OcV~new("@", o), "initWithString:", .array~of(self~send(u, "absoluteString", .array~new)))
::method xi_nsurlcomponents_URLRelativeToURL_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("#", self~classNamed("NSURL")), "URLWithString:relativeToURL:", .array~of(self~send(.OcV~new("@", o), "string", .array~new), args[1]))
::method xi_nsurlcomponents_percentEncodedFragment unguarded
  use strict arg o, args
  return self~rawPart(o, "fragment")
::method xi_nsurlcomponents_percentEncodedHost unguarded
  use strict arg o, args
  return self~rawPart(o, "host")
::method xi_nsurlcomponents_percentEncodedUser unguarded
  use strict arg o, args
  return self~rawPart(o, "user")
::method xi_nsurlcomponents_percentEncodedPassword unguarded
  use strict arg o, args
  return self~rawPart(o, "password")
::method xi_nsurlcomponents_setPercentEncodedFragment_ unguarded
  use strict arg o, args
  return self~putRaw(o, "fragment", args[1])
::method xi_nsurlcomponents_setPercentEncodedHost_ unguarded
  use strict arg o, args
  return self~putRaw(o, "host", args[1])
::method xi_nsurlcomponents_setPercentEncodedUser_ unguarded
  use strict arg o, args
  return self~putRaw(o, "user", args[1])
::method xi_nsurlcomponents_setPercentEncodedPassword_ unguarded
  use strict arg o, args
  return self~putRaw(o, "password", args[1])
::method xi_nsurlcomponents_setPercentEncodedPath_ unguarded
  use strict arg o, args
  return self~putRaw(o, "path", args[1])
::method xi_nsurlcomponents_setPercentEncodedQuery_ unguarded
  use strict arg o, args
  return self~putRaw(o, "query", args[1])
::method xi_nsurlcomponents_percentEncodedQueryItems unguarded
  use strict arg o, args
  return self~rawItems(o)
::method xi_nsurlcomponents_setPercentEncodedQueryItems_ unguarded
  use strict arg o, args
  return self~putRawItems(o, args[1])
::method xi_nsurlrequest_mainDocumentURL unguarded
  use strict arg o, args
  return self~held2(o, "main")
::method xi_nsmutableurlrequest_setMainDocumentURL_ unguarded
  use strict arg o, args
  self~put2(o, "main", args[1]~v); return self~void
::method xi_nsuuid_getUUIDBytes_ unguarded
  use strict arg o, args
  s = self~text(self~send(.OcV~new("@", o), "UUIDString", .array~new)~v)~changeStr("-", "")~x2c; do i = 1 to 16; self~putCell(args[1], i - 1, "uchar", s~subchar(i)~c2d); end; return self~void
::method xi_nsuuid_initWithUUIDBytes_ unguarded
  use strict arg o, args
  s = ""; do i = 1 to 16; s = s || d2c(self~getCell(args[1], i - 1) // 256); end; h = s~c2x; return self~send(.OcV~new("@", o), "initWithUUIDString:", .array~of(self~ns(h~left(8)"-"h~substr(9, 4)"-"h~substr(13, 4)"-"h~substr(17, 4)"-"h~substr(21))))
::method xi_nsuuid_compare_ unguarded
  use strict arg o, args
  return self~send(self~send(.OcV~new("@", o), "UUIDString", .array~new), "compare:", .array~of(self~send(args[1], "UUIDString", .array~new)))
::method xi_nsuserdefaults_dataForKey_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "objectForKey:", .array~of(args[1])); if self~kindOf(v~v, "NSData") then return v; return self~nilObject
::method xi_nsuserdefaults_stringArrayForKey_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "arrayForKey:", .array~of(args[1])); if v~v \== .nil then do x over v~v~data; if \self~isText(x) then return self~nilObject; end; return v
::method xi_nsuserdefaults_URLForKey_ unguarded
  use strict arg o, args
  v = self~send(.OcV~new("@", o), "objectForKey:", .array~of(args[1])); if v~v == .nil then return self~nilObject; if self~isText(v~v) then return self~send(.OcV~new("#", self~classNamed("NSURL")), "fileURLWithPath:", .array~of(self~send(v, "stringByExpandingTildeInPath", .array~new))); return self~send(.OcV~new("#", self~classNamed("NSKeyedUnarchiver")), "unarchiveObjectWithData:", .array~of(v))
::method xi_nsuserdefaults_setURL_forKey_ unguarded
  use strict arg o, args
  if self~truth(self~send(args[1], "isFileURL", .array~new)) then return self~send(.OcV~new("@", o), "setObject:forKey:", .array~of(self~send(args[1], "path", .array~new), args[2])); return self~send(.OcV~new("@", o), "setObject:forKey:", .array~of(self~send(.OcV~new("#", self~classNamed("NSKeyedArchiver")), "archivedDataWithRootObject:", .array~of(args[1])), args[2]))
::method xi_nsvalue_initWithBytes_objCType_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("#", self~classNamed("NSValue")), "valueWithBytes:objCType:", .array~of(args[1], args[2]))
::method xi_nspointerarray_countByEnumeratingWithState_objects_count_ unguarded
  use strict arg o, args
  return self~counted2(o, args)
::method xi_nscomparisonpredicate_customSelector unguarded
  use strict arg o, args
  if o~data~hasIndex("custom") then return .OcV~new(":", o~data["custom"]); return .OcV~new(":", .nil)
::method xi_nsiso8601dateformatter_timeZone unguarded
  use strict arg o, args
  return self~isoZone(o)
::method xi_nsiso8601dateformatter_formatOptions unguarded
  use strict arg o, args
  return self~isoOptions(o)
::method xc_nsiso8601dateformatter_stringFromDate_timeZone_formatOptions_ unguarded
  use strict arg c, args
  f = self~newOne("NSISO8601DateFormatter"); self~send(f, "setTimeZone:", .array~of(args[2])); self~send(f, "setFormatOptions:", .array~of(args[3])); return self~send(f, "stringFromDate:", .array~of(args[1]))
::method xi_nsorderedset_indexOfObjectAtIndexes_options_passingTest_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "indexOfObjectAtIndexes:options:passingTest:", args)
::method xi_nsorderedset_indexesOfObjectsAtIndexes_options_passingTest_ unguarded
  use strict arg o, args
  return self~send(self~asArray(o), "indexesOfObjectsAtIndexes:options:passingTest:", args)
::method xi_nsorderedset_getObjects_range_ unguarded
  use strict arg o, args
  r = self~rangeIn(args[2], self~asArray(o)~v~data~items, "-[NSOrderedSet getObjects:range:]"); self~pourOut(args[1], o~data~section(r[1] + 1, r[2])); return self~void
::method xc_nsnumberformatter_defaultFormatterBehavior unguarded
  use strict arg c, args
  return .OcV~new("ulong", 1040)
::method xc_nsnumberformatter_setDefaultFormatterBehavior_ unguarded
  use strict arg c, args
  if self~convert(args[1], "ulong") = 1000 then self~refuse("NOT_HERE", "number formatters as they were in macOS 10.0"); return self~void
::method xc_nsdateformatter_defaultFormatterBehavior unguarded
  use strict arg c, args
  return .OcV~new("ulong", 1040)
::method xc_nsdateformatter_setDefaultFormatterBehavior_ unguarded
  use strict arg c, args
  if self~convert(args[1], "ulong") = 1000 then self~refuse("NOT_HERE", "date formatters as they were in macOS 10.0"); return self~void
::method xi_nsdateformatter_formatterBehavior unguarded
  use strict arg o, args
  return .OcV~new("ulong", 1040)
::method xi_nsdateformatter_standaloneMonthSymbols unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "monthSymbols", .array~new)
::method xi_nsdateformatter_shortStandaloneMonthSymbols unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "shortMonthSymbols", .array~new)
::method xi_nsdateformatter_standaloneWeekdaySymbols unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "weekdaySymbols", .array~new)
::method xi_nsdateformatter_shortStandaloneWeekdaySymbols unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "shortWeekdaySymbols", .array~new)
::method xi_nsdateformatter_veryShortMonthSymbols unguarded
  use strict arg o, args
  return self~textsOf("J F M A M J J A S O N D"~makeArray(" "))
::method xi_nsdateformatter_veryShortStandaloneMonthSymbols unguarded
  use strict arg o, args
  return self~textsOf("J F M A M J J A S O N D"~makeArray(" "))
::method xi_nsdateformatter_veryShortWeekdaySymbols unguarded
  use strict arg o, args
  return self~textsOf("S M T W T F S"~makeArray(" "))
::method xi_nsdateformatter_veryShortStandaloneWeekdaySymbols unguarded
  use strict arg o, args
  return self~textsOf("S M T W T F S"~makeArray(" "))
::method xi_nsdateformatter_eraSymbols unguarded
  use strict arg o, args
  return self~textsOf(.array~of("BC", "AD"))
::method xi_nsdateformatter_longEraSymbols unguarded
  use strict arg o, args
  return self~textsOf(.array~of("Before Christ", "Anno Domini"))
::method xi_nsdateformatter_quarterSymbols unguarded
  use strict arg o, args
  return self~textsOf(.array~of("1st quarter", "2nd quarter", "3rd quarter", "4th quarter"))
::method xi_nsdateformatter_shortQuarterSymbols unguarded
  use strict arg o, args
  return self~textsOf(.array~of("Q1", "Q2", "Q3", "Q4"))
::method xi_nsdateformatter_standaloneQuarterSymbols unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "quarterSymbols", .array~new)
::method xi_nsdateformatter_shortStandaloneQuarterSymbols unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "shortQuarterSymbols", .array~new)
::method xi_nsstring_enumerateLinesUsingBlock_ unguarded
  use strict arg o, args
  s = o~data~string~changeStr("0d0a"x, "0a"x)~changeStr("0d"x, "0a"x)~changeStr("c285"x, "0a"x)~changeStr("e280a8"x, "0a"x)~changeStr("e280a9"x, "0a"x); stop = self~blockStop; do while s \== ""; parse var s l "0a"x s; self~callBlock(args[1]~v, .array~of(self~ns(l), self~stopArg(stop))); if stop~v \= 0 then leave; end; return self~void
::method xi_nsdatecomponentsformatter_stringFromTimeInterval_ unguarded
  use strict arg o, args
  t = self~convert(args[1], "double"); return self~spanText(o, 0, .OcFloat~round(t, 53))
::method xi_nsdatecomponentsformatter_stringFromDate_toDate_ unguarded
  use strict arg o, args
  a = args[1]~v; b = args[2]~v; return self~spanText(o, a, b)
::method xi_nsdatecomponentsformatter_stringFromDateComponents_ unguarded
  use strict arg o, args
  return self~spanText(o, 0, args[1]~v)
::method xi_nsdatecomponentsformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  if self~kindOf(args[1]~v, "NSDateComponents") then return self~spanText(o, 0, args[1]~v); return self~nilObject
::method xi_nsdatecomponentsformatter_getObjectValue_forString_errorDescription_ unguarded
  use strict arg o, args
  return self~bool(.false)
::method xc_nsdatecomponentsformatter_localizedStringFromDateComponents_unitsStyle_ unguarded
  use strict arg c, args
  f = self~newOne("NSDateComponentsFormatter"); self~send(f, "setUnitsStyle:", .array~of(args[2])); return self~send(f, "stringFromDateComponents:", .array~of(args[1]))
::method xi_nslocale_copyWithZone_ unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nscharacterset_copyWithZone_ unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nsuuid_copyWithZone_ unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nsregularexpression_copyWithZone_ unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nsnotification_copyWithZone_ unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nsnull_copyWithZone_ unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nsexception_copyWithZone_ unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nstextcheckingresult_copyWithZone_ unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nsurlqueryitem_copyWithZone_ unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nscalendar_copyWithZone_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "copy", .array~new)
::method xi_nstimezone_copyWithZone_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "copy", .array~new)
::method xi_nsindexset_copyWithZone_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "copy", .array~new)
::method xi_nsindexpath_copyWithZone_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "copy", .array~new)
::method xi_nsurl_copyWithZone_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "copy", .array~new)
::method xi_nspredicate_copyWithZone_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "copy", .array~new)
::method xi_nsattributedstring_copyWithZone_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "copy", .array~new)
::method xi_nsvalue_copyWithZone_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "copy", .array~new)
::method xi_nsformatter_copyWithZone_ unguarded
  use strict arg o, args
  return self~copyOut(self~twin(o))
::method xi_nsurlcomponents_copyWithZone_ unguarded
  use strict arg o, args
  return self~copyOut(self~twin(o))
::method xi_nsmaptable_copyWithZone_ unguarded
  use strict arg o, args
  return self~copyOut(self~twin(o))
::method xi_nshashtable_copyWithZone_ unguarded
  use strict arg o, args
  return self~copyOut(self~twin(o))
::method xi_nsmutablecharacterset_copyWithZone_ unguarded
  use strict arg o, args
  x = self~create("NSCharacterSet"); x~data = o~data; self~fresh(x); return self~copyOut(.OcV~new("@NSCharacterSet", x))
::method xi_nscharacterset_mutableCopyWithZone_ unguarded
  use strict arg o, args
  x = self~create("NSMutableCharacterSet"); x~data = o~data; self~fresh(x); return self~copyOut(.OcV~new("@NSMutableCharacterSet", x))
::method xi_nscountedset_copyWithZone_ unguarded
  use strict arg o, args
  return self~bagTwin(o)
::method xi_nscountedset_copy unguarded
  use strict arg o, args
  return self~bagTwin(o)
::method xi_nscountedset_mutableCopy unguarded
  use strict arg o, args
  return self~bagTwin(o)
::method xi_nscountedset_mutableCopyWithZone_ unguarded
  use strict arg o, args
  return self~bagTwin(o)
::method xi_nsuserdefaults_registerDefaults_ unguarded
  use strict arg o, args
  self~send(self~single("NSUserDefaults registered", .nil), "addEntriesFromDictionary:", .array~of(args[1])); return self~void
::method xi_nsuserdefaults_dictionaryRepresentation unguarded
  use strict arg o, args
  self~note("DEFAULTS_ALL", "on a Mac there are the settings of the system in it too"); d = self~send(.OcV~new("#", self~classNamed("NSMutableDictionary")), "dictionary", .array~new); s = self~singles; if s~hasIndex("NSUserDefaults registered") then self~send(d, "addEntriesFromDictionary:", .array~of(.OcV~new("@", s["NSUserDefaults registered"]))); t = o~data; do i = 1 to t~keys~items; self~tablePut(d~v, t~keys[i], t~values[i]); end; return d
::method xi_nsstring_dataUsingEncoding_ unguarded
  use strict arg o, args
  s = self~inBytes(o~data, self~convert(args[1], "ulong")); if s == .nil then return .OcV~new("@NSData", .nil); return self~dataOf(s)
::method xi_nsstring_initWithData_encoding_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then do; self~note("NIL_DATA", "initWithData: is given nil: the text is empty"); return self~intoString(o, ""); end; return self~intoString(o, self~ofEncoding(args[1]~v~data, self~convert(args[2], "ulong")))
::method xi_nsstring_initWithCString_encoding_ unguarded
  use strict arg o, args
  return self~intoString(o, self~ofEncoding(self~narrow(args[1], args[2]), self~convert(args[2], "ulong")))
::method xc_nsstring_stringWithCString_encoding_ unguarded
  use strict arg c, args
  return self~asString(self~ofEncoding(self~narrow(args[1], args[2]), self~convert(args[2], "ulong")))
::method xi_nsstring_initWithUTF8String_ unguarded
  use strict arg o, args
  s = self~txt(args[1]); if \self~isUTF8(s) then s = .nil; return self~intoString(o, s)
::method xi_nsstring_cStringUsingEncoding_ unguarded
  use strict arg o, args
  self~narrow(.nil, args[1]); s = self~inBytes(o~data, self~convert(args[1], "ulong")); return .OcV~new("cstr", s)
::method xi_nsstring_lengthOfBytesUsingEncoding_ unguarded
  use strict arg o, args
  s = self~inBytes(o~data, self~convert(args[1], "ulong"), .false); if s == .nil then s = ""; return .OcV~new("ulong", s~length)
::method xi_nsstring_maximumLengthOfBytesUsingEncoding_ unguarded
  use strict arg o, args
  n = self~units(o~data~string); e = self~convert(args[1], "ulong"); w = self~wideOf(e); if e = 4 then n = n * 3; if w \== "" then n = n * w~word(1); return .OcV~new("ulong", n)
::method xi_nsstring_canBeConvertedToEncoding_ unguarded
  use strict arg o, args
  return self~bool(self~inBytes(o~data, self~convert(args[1], "ulong")) \== .nil)
::method xi_nsstring_writeToFile_atomically_encoding_error_ unguarded
  use strict arg o, args
  e = self~convert(args[3], "ulong"); s = self~inBytes(o~data, e); if s \== .nil then return self~writeFile(args[1]~v, s, args[4]); n = self~text(args[1]~v); self~failed(args[4], "NSCocoaErrorDomain", 517, "The file" "e2809c"x || n~substr(n~lastPos("/") + 1) || "e2809d"x "couldn" || "e28099"x || "t be saved using text encoding" self~text(self~xc_nsstring_localizedNameOfStringEncoding_(.nil, .array~of(args[3]))~v) || "."); return self~bool(.false)
::method xc_nsstring_stringWithContentsOfFile_encoding_error_ unguarded
  use strict arg c, args
  return self~asString(self~fileAsText(args[1]~v, self~convert(args[2], "ulong"), args[3]))
::method xi_nsstring_initWithContentsOfFile_encoding_error_ unguarded
  use strict arg o, args
  return self~intoString(o, self~fileAsText(args[1]~v, self~convert(args[2], "ulong"), args[3]))
::method xc_nsobject_copyWithZone_ unguarded
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsobject_mutableCopyWithZone_ unguarded
  use strict arg c, args
  return .OcV~new("#", c)
::method xc_nsjsonserialization_JSONObjectWithData_options_error_ unguarded
  use strict arg c, args
  return self~xc_nsjsonserialization_JSONObjectWithData_options_error_:super(c, .array~of(self~asUTF8(args[1]), args[2], args[3]))
::method xi_nsstring_rangeOfString_ unguarded
  use strict arg o, args
  f = self~text(args[1]~v); if args[1]~v \== .nil then if \self~ascii(o~data~string) & \self~ascii(f) | (\self~ascii(o~data~string)) then return self~send(.OcV~new("@", o), "rangeOfString:options:", .array~of(args[1], .OcV~new("ulong", 0))); return self~xi_nsstring_rangeOfString_:super(o, args)
::method xi_nsstring_containsString_ unguarded
  use strict arg o, args
  self~needText(args, 1, "-[NSString containsString:]"); return self~bool(self~send(.OcV~new("@", o), "rangeOfString:", .array~of(args[1]))~v~cells["location"]~v \= 9223372036854775807)
::method xi_nsstring_localizedCaseInsensitiveContainsString_ unguarded
  use strict arg o, args
  return self~bool(self~send(.OcV~new("@", o), "rangeOfString:options:", .array~of(args[1], .OcV~new("ulong", 1)))~v~cells["location"]~v \= 9223372036854775807)
::method xi_nsstring_localizedStandardContainsString_ unguarded
  use strict arg o, args
  return self~bool(self~send(.OcV~new("@", o), "rangeOfString:options:", .array~of(args[1], .OcV~new("ulong", 129)))~v~cells["location"]~v \= 9223372036854775807)
::method xi_nsstring_localizedStandardRangeOfString_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "rangeOfString:options:", .array~of(args[1], .OcV~new("ulong", 129)))
::method xi_nsstring_compare_ unguarded
  use strict arg o, args
  return .OcV~new("long", self~placedAlike(o~data~string, self~needText(args, 1, "compare:"), 0))
::method xi_nsstring_caseInsensitiveCompare_ unguarded
  use strict arg o, args
  return .OcV~new("long", self~placedAlike(o~data~string, self~needText(args, 1, "caseInsensitiveCompare:"), 1))
::method xi_nsstring_compare_options_ unguarded
  use strict arg o, args
  return .OcV~new("long", self~placedAlike(o~data~string, self~needText(args, 1, "compare:options:"), self~convert(args[2], "ulong")))
::method xi_nsstring_uppercaseStringWithLocale_ unguarded
  use strict arg o, args
  self~englishHere(args[1]); return self~send(.OcV~new("@", o), "uppercaseString", .array~new)
::method xi_nsstring_lowercaseStringWithLocale_ unguarded
  use strict arg o, args
  self~englishHere(args[1]); return self~send(.OcV~new("@", o), "lowercaseString", .array~new)
::method xi_nsstring_capitalizedStringWithLocale_ unguarded
  use strict arg o, args
  self~englishHere(args[1]); return self~send(.OcV~new("@", o), "capitalizedString", .array~new)
::method xi_nsstring_decomposedStringWithCanonicalMapping unguarded
  use strict arg o, args
  s = ""; do u over self~parted(self~pointsOf(o~data~string)); s = s || self~utf8(u); end; return self~ns(s)
::method xi_nsstring_precomposedStringWithCanonicalMapping unguarded
  use strict arg o, args
  return self~ns(self~joined2(o~data~string))
::method xi_nsstring_enumerateSubstringsInRange_options_usingBlock_ unguarded
  use strict arg o, args
  s = self~plainText(o~data~string); g = self~rangeIn(args[1], s~length, "enumerateSubstringsInRange:options:usingBlock:"); how = self~convert(args[2], "ulong"); return self~cutAndTold(s, g, how, args[3]~v)
::method xi_nsdata_writeToFile_options_error_ unguarded
  use strict arg o, args
  h = self~convert(args[2], "ulong"); p = self~text(args[1]~v); if h % 2 // 2 = 1 then if self~files~hasIndex(p) then do; self~failed(args[3], "NSCocoaErrorDomain", 516, "The file" "e2809c"x || p~substr(p~lastPos("/") + 1) || "e2809d"x "couldn" || "e28099"x || "t be saved because a file with the same name already exists."); return self~bool(.false); end; return self~writeFile(args[1]~v, o~data~string, args[3])
::method xi_nsdata_writeToURL_options_error_ unguarded
  use strict arg o, args
  return self~send(.OcV~new("@", o), "writeToFile:options:error:", .array~of(self~wayOf(args[1]), args[2], args[3]))
::method xi_nsarray_indexesOfObjectsWithOptions_passingTest_ unguarded
  use strict arg o, args
  return self~indexes(self~upward(self~overThem(o, self~upTo(o~data~items), self~convert(args[1], "ulong"), args[2]~v, "all")))
::method xi_nsarray_indexesOfObjectsAtIndexes_options_passingTest_ unguarded
  use strict arg o, args
  return self~indexes(self~upward(self~overThem(o, self~placed(o, args[1]~v, "indexesOfObjectsAtIndexes:options:passingTest:"), self~convert(args[2], "ulong"), args[3]~v, "all")))
::method xi_nsindexset_indexesWithOptions_passingTest_ unguarded
  use strict arg o, args
  return self~indexes(self~upward(self~overAt(self~atOf(o), self~convert(args[1], "ulong"), args[2]~v, "all")))
::method xi_nsarray_descriptionWithLocale_ unguarded
  use strict arg o, args
  self~plainLocale(args[1]); return self~send(.OcV~new("@", o), "description", .array~new)
::method xi_nsdictionary_descriptionWithLocale_ unguarded
  use strict arg o, args
  self~plainLocale(args[1]); return self~send(.OcV~new("@", o), "description", .array~new)
::method xi_nsset_descriptionWithLocale_ unguarded
  use strict arg o, args
  self~plainLocale(args[1]); return self~send(.OcV~new("@", o), "description", .array~new)
::method xi_nsorderedset_descriptionWithLocale_ unguarded
  use strict arg o, args
  self~plainLocale(args[1]); return self~send(.OcV~new("@", o), "description", .array~new)
::method xc_nsurlcomponents_componentsWithURL_resolvingAgainstBaseURL_ unguarded
  use strict arg c, args
  if self~truth(args[2]) then return self~xc_nsurlcomponents_componentsWithURL_resolvingAgainstBaseURL_:super(c, args); return self~send(.OcV~new("#", c), "componentsWithString:", .array~of(self~send(args[1], "relativeString", .array~new)))
::method xi_nsrunloop_addTimer_forMode_ unguarded
  use strict arg o, args
  t = args[1]~v; if t \== .nil then do; if \t~data~hasIndex("modes") | \t~data["set"] then t~data["modes"] = .array~new; t~data["modes"]~append(self~text(args[2]~v)); end; return self~xi_nsrunloop_addTimer_forMode_:super(o, args)
::method xi_nsrunloop_runMode_beforeDate_ unguarded
  use strict arg o, args
  was = self~modeNow; self~inMode(self~text(args[1]~v)); v = self~xi_nsrunloop_runMode_beforeDate_:super(o, args); self~inMode(was); return v
::method xi_nscalendar_dateByAddingComponents_toDate_options_ unguarded
  use strict arg o, args
  if self~convert(args[3], "ulong") // 2 = 0 | args[1]~v == .nil then return self~xi_nscalendar_dateByAddingComponents_toDate_options_:super(o, args); z = self~offsetOf(o); at = self~dateArg(args[2], "dateByAddingComponents:toDate:options:"); d = args[1]~v~data; do w over .array~of("year", "month", "day", "hour", "minute", "second", "weekOfYear", "weekOfMonth", "quarter", "yearForWeekOfYear", "weekday", "weekdayOrdinal"); if d~hasIndex(w) then if d[w]~datatype("W") then if d[w] \= 0 then at = self~wrapped(z, at, w, d[w]); end; return self~dated(at)
::method xi_nsobject_performSelector_withObject_afterDelay_inModes_ unguarded
  use strict arg o, args
  return self~laterIn(o, args~section(1, 3), args[4])
::method xi_nsrunloop_performSelector_target_argument_order_modes_ unguarded
  use strict arg o, args
  return self~laterIn(args[2]~v, .array~of(args[1], args[3], .OcV~new("double", 0)), args[5])
::method xi_nsindexset_indexesInRange_options_passingTest_ unguarded
  use strict arg o, args
  return self~indexes(self~upward(self~overAt(self~atIn(o, args[1]), self~convert(args[2], "ulong"), args[3]~v, "all")))
::method xi_nsstring_stringByFoldingWithOptions_locale_ unguarded
  use strict arg o, args
  h = self~convert(args[1], "ulong"); if h // 2 = 1 then self~englishHere(args[2]); s = o; if h % 256 // 2 = 1 then do; s = ""; do u over self~pointsOf(o~data~string); if u >= 65281 & u <= 65374 then u = u - 65248; if u = 12288 then u = 32; s = s || self~utf8(u); end; s = self~ns(s)~v; end; return self~xi_nsstring_stringByFoldingWithOptions_locale_:super(s, args)
::method xi_nsnotificationqueue_enqueueNotification_postingStyle_coalesceMask_forModes_ unguarded
  use strict arg o, args
  m = self~modesOf(args[4]); if m~items > 0 then if \m~hasItem(self~usualMode) & \m~hasItem("kCFRunLoopCommonModes") then self~refuse("NOT_HERE", "a notification that waits for a run loop mode other than the default one"); return self~xi_nsnotificationqueue_enqueueNotification_postingStyle_coalesceMask_forModes_:super(o, args)
::method xc_nspersonnamecomponentsformatter_localizedStringFromPersonNameComponents_style_options_ unguarded
  use strict arg c, args
  if self~convert(args[3], "ulong") \= 0 then self~refuse("NOT_HERE", "names by their phonetic form"); return self~xc_nspersonnamecomponentsformatter_localizedStringFromPersonNameComponents_style_options_:super(c, args)
::method xi_nsfilemanager_createFileAtPath_contents_attributes_ unguarded
  use strict arg o, args
  if args[3]~v \== .nil then self~note("FILE_ATTRIBUTES", "of a file here only its size and kind are known: the attributes given for a new one are not kept"); return self~xi_nsfilemanager_createFileAtPath_contents_attributes_:super(o, args)
::method xi_nsfilemanager_createDirectoryAtPath_withIntermediateDirectories_attributes_error_ unguarded
  use strict arg o, args
  if args[3]~v \== .nil then self~note("FILE_ATTRIBUTES", "of a file here only its size and kind are known: the attributes given for a new one are not kept"); return self~xi_nsfilemanager_createDirectoryAtPath_withIntermediateDirectories_attributes_error_:super(o, args)

/* ---- helpers ---- */
::method wayOf private unguarded                       /* the path of a file URL, as a value */
  use strict arg x
  if x~v == .nil then return .OcV~new("@NSString", .nil)
  if \self~truth(self~send(x, "isFileURL", .array~new)) then self~refuse("NOT_HERE", "reading or writing an address that is not a file: there is no network here"); return self~send(x, "path", .array~new)
::method newOne private unguarded                      /* alloc and init, let go at the end */
  use strict arg cls
  o = self~create(cls); self~fresh(o); return self~send(.OcV~new("@" || cls, o), "init", .array~new)
::method upTo private unguarded
  use strict arg n
  l = .array~new; do i = 0 to n - 1; l~append(i); end; return l
::method overThem private unguarded                    /* the block of these places of an array: each, all that pass, or the first one */
  use strict arg o, places, opt, b, how
  a = o~data~copy; stop = self~blockStop; r = .array~new; before = o~mut; step = 1; from = 1; last = places~items; if opt % 2 // 2 = 1 then do; step = -1; from = last; last = 1; end
  do i = from to last by step
    v = self~callBlock(b, .array~of(.OcV~new("@", a[places[i] + 1]), .OcV~new("ulong", places[i]), self~stopArg(stop)))
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || o~cls~name || "> was mutated while being enumerated.")
    if how \== "each" then if self~truth(v) then do; if how == "one" then return .array~of(places[i]); r~append(places[i]); end
    if stop~v \= 0 then leave
  end
  return r
::method overAt private unguarded                      /* the same with the numbers of an index set */
  use strict arg l, opt, b, how
  l = l~copy; stop = self~blockStop; r = .array~new; step = 1; from = 1; last = l~items; if opt % 2 // 2 = 1 then do; step = -1; from = last; last = 1; end
  do i = from to last by step
    v = self~callBlock(b, .array~of(.OcV~new("ulong", l[i]), self~stopArg(stop)))
    if how \== "each" then if self~truth(v) then do; if how == "one" then return .array~of(l[i]); r~append(l[i]); end
    if stop~v \= 0 then leave
  end
  return r
::method overRuns private unguarded
  use strict arg l, opt, b
  runs = .array~new; i = 1; do while i <= l~items; j = i; do while j < l~items; if l[j + 1] \= l[j] + 1 then leave; j = j + 1; end; runs~append(.array~of(l[i], j - i + 1)); i = j + 1; end
  stop = self~blockStop; do i over self~backwards(runs~items, opt); self~callBlock(b, .array~of(self~range2(runs[i][1], runs[i][2]), self~stopArg(stop))); if stop~v \= 0 then leave; end
::method firstOf private unguarded
  use strict arg l
  if l~items = 0 then return .OcV~new("ulong", 9223372036854775807); return .OcV~new("ulong", l[1])
::method atIn private unguarded
  use strict arg o, r
  l = self~field(r~v, "location"); n = self~field(r~v, "length"); a = .array~new; do x over self~atOf(o); if x >= l & x < l + n then a~append(x); end; return a
::method setAt private unguarded
  use strict arg o, l
  self~atOf(o); o~data["at"] = l; return .OcV~new("@" || o~cls~name, o)
::method shiftAt private unguarded
  use strict arg o, from, by
  a = .array~new; do x over self~atOf(o); if x < from then do; if by >= 0 | x < from + by then a~append(x); end; else a~append(x + by); end; o~data["at"] = a; self~changed(o); return self~void
::method sortedPlace private unguarded                 /* found by halving, as the header asks: first, last, or where to put it in */
  use strict arg o, args
  r = self~rangeIn(args[2], o~data~items, "-[NSArray indexOfObject:inSortedRange:options:usingComparator:]"); opt = self~convert(args[3], "ulong"); x = args[1]; b = args[4]~v; a = o~data
  if opt % 256 // 2 = 1 & opt % 512 // 2 = 1 then self~throwNew("NSInvalidArgumentException", "*** -[NSArray indexOfObject:inSortedRange:options:usingComparator:]: Cannot specify both NSBinarySearchingFirstEqual and NSBinarySearchingLastEqual at the same time")
  lo = r[1]; hi = r[1] + r[2]; do while lo < hi; m = (lo + hi) % 2; if self~callBlock(b, .array~of(.OcV~new("@", a[m + 1]), x))~v < 0 then lo = m + 1; else hi = m; end; first = lo
  hi = r[1] + r[2]; do while lo < hi; m = (lo + hi) % 2; if self~callBlock(b, .array~of(.OcV~new("@", a[m + 1]), x))~v <= 0 then lo = m + 1; else hi = m; end; past = lo
  if opt % 1024 // 2 = 1 then do; if opt % 512 // 2 = 1 then return .OcV~new("ulong", past); return .OcV~new("ulong", first); end
  if first = past then return .OcV~new("ulong", 9223372036854775807); if opt % 512 // 2 = 1 then return .OcV~new("ulong", past - 1); return .OcV~new("ulong", first)
::method alikeOr private unguarded
  use strict arg a, b
  if a == .nil | b == .nil then return a == b; return self~same(a, b)
::method longestRun private unguarded                  /* runs that are alike are one already; for a single attribute they are put together here */
  use strict arg o, at, p, within, name
  i = self~convert(at, "ulong"); n = self~units(o~data["s"]); r = self~rangeIn(within, n, "-[NSAttributedString attributesAtIndex:longestEffectiveRange:inRange:]"); d = self~send(.OcV~new("@", o), "attributesAtIndex:effectiveRange:", .array~of(at, .OcV~new("^{NSRange}", .nil)))
  spot = 0; l = .array~new; here = 0; do x over o~data["runs"]; v = x[2]; if name \== .nil then do; j = x[2]~data~at(name); if j = 0 then v = .nil; else v = x[2]~data~values[j]; end; l~append(.array~of(spot, spot + x[1], v)); if i >= spot & i < spot + x[1] then here = l~items; spot = spot + x[1]; end
  v = l[here][3]; a = here; b = here; if name \== .nil then do; do while a > 1; if \self~alikeOr(l[a - 1][3], v) then leave; a = a - 1; end; do while b < l~items; if \self~alikeOr(l[b + 1][3], v) then leave; b = b + 1; end; end
  if p~v \== .nil then do; f = max(l[a][1], r[1]); t = min(l[b][2], r[1] + r[2]); self~store(self~pointed(p), self~range2(f, t - f)); end
  if name == .nil then return d; return .OcV~new("@", v)
::method versions private unguarded
  expose versions
  if \var("versions") then versions = .table~new; return versions
::method farValue private unguarded
  use strict arg o, path, sel
  p = self~text(path~v); if p~pos(".") = 0 then return self~send(.OcV~new("@", o), sel, .array~of(path)); i = p~lastPos("."); return self~send(self~send(.OcV~new("@", o), "valueForKeyPath:", .array~of(self~ns(p~left(i - 1)))), sel, .array~of(self~ns(p~substr(i + 1))))
::method likeThis private unguarded
  use strict arg o, x, w
  p = self~send(.OcV~new("#", self~classNamed("NSPredicate")), "predicateWithFormat:", .array~of(self~ns("SELF" w "%@"), x)); return self~bool(self~holds(p~v, o))
::method taken private unguarded                       /* memory handed over: its bytes are copied, and it is freed when it was given away */
  use strict arg p, n, free
  d = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", .array~of(p, n)); if free then self~callC("free", .array~of(.OcN~new("ready", 0, p))); return d
::method pourOut private unguarded
  use strict arg p, l
  if p~v == .nil then return; do i = 1 to l~items; self~store(self~pointed(self~shift(p, .OcV~new("long", i - 1))), .OcV~new("@", l[i])); end
::method putCell private unguarded
  use strict arg p, i, t, v
  if p~t \== "^" || t then p = .OcV~new("^" || t, self~convert(p, "^" || t)); self~store(self~pointed(self~shift(p, .OcV~new("long", i))), .OcV~new(t, v))
::method getCell private unguarded
  use strict arg p, i
  return self~load(self~pointed(self~shift(p, .OcV~new("long", i))))~v
::method putOne private unguarded
  use strict arg p, v
  if p~v \== .nil then self~store(self~pointed(p), .OcV~new("ulong", v))
::method ofAttr private unguarded
  use strict arg o, k
  return self~send(.OcV~new("@", o), "objectForKey:", .array~of(self~ns(k)))
::method classSet private unguarded
  use strict arg a, more, b = .nil
  l = .array~of(self~classNamed(more)); do x over .array~of(a, b); if x == .nil then iterate; if x~v~isA(.OcClass) then l~append(x~v); else l~appendAll(self~walk(x~v)); end
  s = self~create("NSMutableSet"); s~data = .OcTable~new(self); self~fresh(s); self~setOf(s, l); return .OcV~new("@NSSet", s)
::method plainLocale private unguarded
  use strict arg l
  if l~v == .nil then return; if self~kindOf(l~v, "NSLocale") then if self~text(self~send(l, "localeIdentifier", .array~new)~v)~left(2) \== "en" then self~refuse("NOT_HERE", "a language other than English in this place")
::method setIn private unguarded
  use strict arg o, set, opt, from, n
  s = self~send(.OcV~new("@", o), "substringWithRange:", .array~of(self~range2(from, n))); if opt % 4 // 2 = 0 then do; r = self~send(s, "rangeOfCharacterFromSet:", .array~of(set)); l = r~v~cells["location"]~v; if l = 9223372036854775807 then return r; return self~range2(from + l, r~v~cells["length"]~v); end
  u = self~unitsOf(s~v~data~string); do i = u~items to 1 by -1; one = self~fromUnits(u~section(i, 1)); w = 1; if u[i] >= 56320 & u[i] <= 57343 & i > 1 then do; i = i - 1; w = 2; one = self~fromUnits(u~section(i, 2)); end
    if self~send(self~ns(one), "rangeOfCharacterFromSet:", .array~of(set))~v~cells["location"]~v = 0 then return self~range2(from + i - 1, w); end
  return self~range2(9223372036854775807, 0)
::method cOut private unguarded
  use strict arg o, p, room, code
  s = o~data~string; if code \= 4 & \self~ascii(s) then do; d = self~send(.OcV~new("@", o), "dataUsingEncoding:", .array~of(.OcV~new("ulong", code))); if d~v == .nil then return self~bool(.false); s = d~v~data~string; end
  if s~length + 1 > room then return self~bool(.false); s = s || "00"x; do i = 1 to s~length; c = s~subchar(i)~c2d; if c > 127 then c = c - 256; self~store(self~pointed(self~shift(p, .OcV~new("long", i - 1))), .OcV~new("char", c)); end; return self~bool(.true)
::method homeWay private unguarded
  return "/home/user"
::method linesAt private unguarded                     /* start, end, end without the line's end; a paragraph is not ended by U+2028 */
  use strict arg o, range, para
  u = self~unitsOf(o~data~string); r = self~rangeIn(range, u~items, "-[NSString getLineStart:end:contentsEnd:forRange:]"); a = r[1]
  do while a > 0; c = u[a]; if self~lineEnd(c, para) then do; if c = 13 & a < u~items then if u[a + 1] = 10 then do; a = a - 1; iterate; end; leave; end; a = a - 1; end
  e = r[1] + r[2]; if r[2] > 0 then e = e - 1; if e > 0 & e < u~items then if u[e + 1] = 10 then if u[e] = 13 then e = e - 1
  do while e < u~items; if self~lineEnd(u[e + 1], para) then leave; e = e + 1; end; body = e
  if e < u~items then do; e = e + 1; if u[e] = 13 & e < u~items then if u[e + 1] = 10 then e = e + 1; end; return .array~of(a, e, body)
::method lineEnd private unguarded
  use strict arg c, para
  if c = 10 | c = 13 | c = 8233 then return .true; return (c = 133 | c = 8232) & \para
::method localeKnows private unguarded
  use strict arg o, k
  a = .OcV~new("@", o); id = self~text(self~send(a, "localeIdentifier", .array~new)~v)
  select case k
    when "kCFLocaleIdentifierKey" then return self~ns(id); when "kCFLocaleLanguageCodeKey" then return self~send(a, "languageCode", .array~new); when "kCFLocaleCountryCodeKey" then return self~send(a, "countryCode", .array~new)
    otherwise nop
  end
  if id~left(2) \== "en" then self~refuse("NOT_HERE", "what the locale" id "knows of" k); gb = id~pos("GB") > 0
  select case k
    when "kCFLocaleDecimalSeparatorKey" then return self~ns("."); when "kCFLocaleGroupingSeparatorKey" then return self~ns(",")
    when "kCFLocaleCurrencySymbolKey" then do; if gb then return self~ns("c2a3"x); if id~pos("US") > 0 | id == "en" then return self~ns("$"); end
    when "kCFLocaleCurrencyCodeKey" then do; if gb then return self~ns("GBP"); if id~pos("US") > 0 then return self~ns("USD"); end
    when "kCFLocaleUsesMetricSystemKey" then return self~numberOf("bool", id~pos("US") = 0)
    otherwise nop
  end
  self~refuse("NOT_HERE", "what the locale" id "knows of" k)
::method copiesGone private unguarded                      /* whatever they were made for keeps them now */
  use strict arg l, yes
  if \self~arc then if self~truth(yes) then do i = l~items to 1 by -1; self~fromPool(l[i]); end
::method maybeCopies private unguarded
  use strict arg l, yes
  if \self~truth(yes) then return l; r = .array~new; do x over l; y = self~copyOf(x); if \self~arc then self~later(y); r~append(y); end; return r
::method procName private unguarded
  expose title
  use strict arg s = ""
  if s \== "" then title = s; if var("title") then return title; return "program"
::method xi_nsprocessinfo_processName unguarded
  use strict arg o, args
  return self~ns(self~procName)
::method progressKnows private unguarded
  use strict arg o
  if o~data~hasIndex("info") then return .OcV~new("@", o~data["info"]); d = self~create("NSMutableDictionary"); d~data = .OcTable~new(self); self~fresh(d); self~put2(o, "info", d); return .OcV~new("@", d)
::method filledIn private unguarded                    /* $1 of a template, for one result */
  use strict arg o, args
  t = self~text(args[4]~v); n = self~convert(args[3], "long"); r = ""; m = args[1]; i = 1
  do while i <= t~length
    c = t~subchar(i); if c == "\" & i < t~length then do; r = r || t~subchar(i + 1); i = i + 2; iterate; end
    if c == "$" & i < t~length then if t~subchar(i + 1)~datatype("W") then do
      g = t~subchar(i + 1); x = self~send(m, "rangeAtIndex:", .array~of(.OcV~new("ulong", g)))~v~cells; if x["location"]~v \= 9223372036854775807 then r = r || self~text(self~send(args[2], "substringWithRange:", .array~of(self~range2(x["location"]~v + n, x["length"]~v)))~v); i = i + 2; iterate
    end
    r = r || c; i = i + 1
  end
  return self~ns(r)
::method hexScan private unguarded
  use strict arg o, p
  at = self~skipOn(o); r = self~numberAt(o~data["text"]~substr(at), 16); if r[1] == "" then return self~bool(.false); o~data["at"] = at + r[2]; self~answerAt(p, .OcV~new("ulong", min(r[1], 18446744073709551615))); return self~bool(.true)
::method xi_nsscanner_setCharactersToBeSkipped_ unguarded
  use strict arg o, args
  r = self~xi_nsscanner_setCharactersToBeSkipped_:super(o, args); self~put2(o, "skipped", args[1]~v); if args[1]~v == .nil then o~data["skipped"] = .nil; return r
::method zoneSays private unguarded
  use strict arg o, style, loc
  self~plainLocale(loc); z = self~specOf(o); if z~datatype("W") then return self~ns(self~gmtShort(z, style // 2 = 0)); if style > 3 then self~refuse("NOT_HERE", "the name of a time zone without summer or winter"); now = self~dateNow
  want = style > 1; at = now; do 6; if .OcZones~at(z, at)[2] = want then leave; n = .OcZones~nextAfter(z, at); if n == "" then leave; at = n; end; return self~ns(self~zoneWords(z, at, style // 2 = 0))
::method fileUnder private unguarded
  use strict arg c, p, base
  s = self~text(p~v); if base~v == .nil | s~left(1) == "/" then return self~send(.OcV~new("#", c), "fileURLWithPath:", .array~of(p))
  return self~send(.OcV~new("#", c), "URLWithString:relativeToURL:", .array~of(self~ns(self~percent(s, self~pathOnes)), base))
::method tidyUrl private unguarded                     /* . and .. are worked out */
  use strict arg o
  a = self~send(.OcV~new("@", o), "absoluteString", .array~new)~v; s = self~text(a); parse var s w "?" q; parse var w w "#" f; i = w~pos("://"); if i = 0 then return .OcV~new("@NSURL", o); j = w~pos("/", i + 3); if j = 0 then return .OcV~new("@NSURL", o)
  l = .array~new; p = w~substr(j); do x over p~substr(2)~makeArray("/"); if x == "." then iterate; if x == ".." then do; if l~items > 0 then l~delete(l~items); iterate; end; l~append(x); end; t = "/" || l~toString("L", "/"); if wordpos(p~substr(p~lastPos("/") + 1), ". ..") > 0 | p~right(1) == "/" then if t~right(1) \== "/" then t = t || "/"
  return self~urlOf(w~left(j - 1) || t || s~substr(w~length + 1))
::method rawPart private unguarded
  use strict arg o, k
  if \o~data["d"]~hasIndex(k) then return self~nilObject; return self~ns(o~data["d"][k])
::method putRaw private unguarded
  use strict arg o, k, x
  if x~v == .nil then do; o~data["d"]~remove(k); if k == "path" then o~data["d"][k] = ""; return self~void; end; s = self~text(x~v)
  i = 1; do while i <= s~length; c = s~subchar(i); if c == "%" then do; if \s~substr(i + 1, 2)~datatype("X") | s~substr(i + 1, 2)~pos(" ") > 0 then leave; i = i + 3; iterate; end; if (self~plainOnes || "/?:@")~pos(c) = 0 then leave; i = i + 1; end
  if i <= s~length then self~throwNew("NSInvalidArgumentException", "*** -[NSURLComponents setPercentEncoded" || k~left(1)~upper || k~substr(2) || ":]: invalid characters in percentEncoded" || k~left(1)~upper || k~substr(2)); o~data["d"][k] = s; return self~void
::method rawItems private unguarded
  use strict arg o
  if \o~data["d"]~hasIndex("query") then return .OcV~new("@NSArray", .nil); l = .array~new
  do q over o~data["d"]["query"]~makeArray("&"); if q~pos("=") > 0 then do; parse var q n "=" v; v = self~ns(v); end; else do; n = q; v = .OcV~new("@NSString", .nil); end; l~append(self~send(.OcV~new("#", self~classNamed("NSURLQueryItem")), "queryItemWithName:value:", .array~of(self~ns(n), v))~v); end; return self~arrayOf(l)
::method putRawItems private unguarded
  use strict arg o, x
  if x~v == .nil then do; o~data["d"]~remove("query"); return self~void; end; s = ""
  do q over x~v~data; a = .OcV~new("@", q); w = self~text(self~send(a, "name", .array~new)~v); v = self~send(a, "value", .array~new)~v; if v \== .nil then w = w || "=" || self~text(v); if s \== "" then s = s || "&"; s = s || w; end; return self~putRaw(o, "query", self~ns(s))
::method xi_nsregularexpression_initWithPattern_options_error_ unguarded
  use strict arg o, args
  r = self~xi_nsregularexpression_initWithPattern_options_error_:super(o, args); if r~v \== .nil then if o~data~isA(.directory) then o~data["options"] = self~convert(args[2], "ulong"); return r

/* ---- memory from malloc that has no type yet ---- */
::method typedNow private unguarded
  use strict arg p
  q = p~v; if \q~isA(.OcRaw) then return p; q = self~memory(p, "a method that is given bytes"); if q~run == .nil then q = self~shaped(q, "^char"); else q = .OcPtr~new(q~run, 1); return .OcV~new("^char", q)
::method bytesAt unguarded
  use strict arg p, n
  return self~bytesAt:super(self~typedNow(p), n)
::method xi_nsdata_getBytes_length_ unguarded
  use strict arg o, args
  return self~xi_nsdata_getBytes_length_:super(o, .array~of(self~typedNow(args[1]), args[2]))
::method readFile unguarded
  use strict arg path, err
  if path == .nil then path = self~strObj(""); return self~readFile:super(path, err)
::method dateMoment unguarded
  use strict arg d
  if d == 0 then d = .nil; return self~dateMoment:super(d)
::method xi_nsnotification_init unguarded
  use strict arg o, args
  self~throwNew("NSInvalidArgumentException", "*** initialization method -init cannot be sent to an abstract object of class NSNotification: Create a concrete instance!")

/* ---- a set that is changed by hand, told as what really comes and goes ---- */
::method setTold private unguarded
  use strict arg o, key, how, given
  now = self~send(.OcV~new("@", o), "valueForKey:", .array~of(key))~v; have = .array~new; if now \== .nil then have = self~partsOf2(now); l = .array~new
  if how = 4 then do; g = self~partsOf2(given); gone = .array~new; do x over have; if \self~hasOne(g, x) then gone~append(x); end; do x over g; if \self~hasOne(have, x) then l~append(x); end; c = self~setGiven(l)~v; self~pairUp(c, self~setGiven(gone)~v); self~willChange(o, self~text(key~v), 4, c); return; end
  if how = 3 then do; g = self~partsOf2(given); do x over have; if \self~hasOne(g, x) then l~append(x); end; end; else do x over self~partsOf2(given); if self~hasOne(have, x) = (how = 2) then l~append(x); end
  self~willChange(o, self~text(key~v), word("2 3 3", how), self~setGiven(l)~v)

/* ---- a list lent by key-value coding: changed as a whole on a copy, so that it is told once ---- */
::method onCopy private unguarded
  use strict arg o, sel, args
  if o~data~isA(.array) then do; t = self~arr(o~data~copy, "NSMutableArray"); self~send(t, sel, args); new = t~v~data~copy; do x over new; self~keep(x); end; old = o~data; o~data = new; do x over old; self~drop(x); end; return self~void; end
  t = self~create("NSMutableSet"); t~data = .OcTable~new(self); self~fresh(t); self~setOf(t, o~data~keys); self~send(.OcV~new("@", t), sel, args); was = o~data; o~data = .OcTable~new(self); self~setOf(o, t~data~keys); do x over was~keys; self~drop(x); end; do x over was~values; self~drop(x); end; return self~void

/* what came into a set and what went out of it in one change */
::method pairUp unguarded
  expose pairs
  use strict arg came, went
  if \var("pairs") then pairs = .identityTable~new; self~keep(went); self~later(went); pairs[came] = went
::method willChange unguarded
  expose stage
  use strict arg o, key, kind = 1, spots = .nil
  was = .false; if var("stage") then was = stage; stage = .true; self~willChange:super(o, key, kind, spots); stage = was
::method valueAt unguarded
  expose pairs stage
  use strict arg o, key, spots
  if var("pairs") then if pairs~hasIndex(spots) then if stage then return pairs[spots]; return self~valueAt:super(o, key, spots)

::method xc_nsobject_hash unguarded                    /* classes are numbered as they are asked */
  expose numbered
  use strict arg c, args
  if \var("numbered") then numbered = .table~new; if \numbered~hasIndex(c) then numbered[c] = 4295000000 + 80 * numbered~items; return .OcV~new("ulong", numbered[c])
::method xi_nsvalue_description unguarded              /* a pointer: its eight bytes, the lowest first */
  use strict arg o, args
  if o~data["kind"] \== "a pointer" then return self~xi_nsvalue_description:super(o, args); p = o~data["v"][1]; if p == .nil | p == 0 then return self~ns("<00000000 00000000>"); self~note("ADDRESS", "the description of an NSValue holds its pointer: it is made up here, and differs from run to run elsewhere")
  return self~ns("<" || d2c(105553116266496 + o~id * 16, 8)~reverse~c2x~lower~insert(" ", 8) || ">")

/* ---- who runs the program ---- */
::method cFunction unguarded
  use strict arg w
  if wordpos(w, "NSUserName NSFullUserName NSHomeDirectoryForUser") > 0 then return .true; return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  if wordpos(w, "NSUserName NSFullUserName NSHomeDirectoryForUser") = 0 then return self~callC:super(w, nodes)
  self~note("MACHINE", "the name of the user is made up here"); if w == "NSUserName" then return self~ns("user"); if w == "NSFullUserName" then return self~ns("User"); n = self~text(self~eval(nodes[1])~v); if n == "user" | n == .nil then return self~ns(self~homeWay); return .OcV~new("@NSString", .nil)

/* ---- ISO 8601 with its options ---- */
::method isoOptions private unguarded
  use strict arg o
  if o~data~isA(.directory) then if o~data~hasIndex("iso options") then return .OcV~new("ulong", o~data["iso options"]); return .OcV~new("ulong", 1907)
::method isoZone private unguarded
  use strict arg o
  z = 0; if self~inner(o)~data~hasIndex("off") then z = self~inner(o)~data["off"]; return self~zoneFor(z)
::method xi_nsiso8601dateformatter_setFormatOptions_ unguarded
  use strict arg o, args
  self~inner(o); v = self~convert(args[1], "ulong"); if v % 4 // 2 = 1 then self~refuse("NOT_HERE", "weeks of the year in ISO 8601"); o~data["iso options"] = v; return self~void
::method isoForm private unguarded                     /* the pattern the options stand for */
  use strict arg n
  dash = ""; if n % 256 // 2 = 1 then dash = "-"; colon = ""; if n % 512 // 2 = 1 then colon = ":"; d = ""
  if n // 2 = 1 then d = "yyyy"; if n % 2 // 2 = 1 then do; if d \== "" then d = d || dash; d = d || "MM"; end; if n % 16 // 2 = 1 then do; if d \== "" then d = d || dash; if n % 2 // 2 = 1 then d = d || "dd"; else d = d || "DDD"; end
  if n % 32 // 2 = 1 then do; if d \== "" then if n % 128 // 2 = 1 then d = d || " "; else d = d || "'T'"; d = d || "HH" || colon || "mm" || colon || "ss"; if n % 2048 // 2 = 1 then d = d || ".SSS"; end
  if n % 64 // 2 = 1 then if n % 1024 // 2 = 1 then d = d || "XXX"; else d = d || "XX"; return d
::method isoInner private unguarded
  use strict arg o
  f = self~newOne("NSDateFormatter"); self~send(f, "setLocale:", .array~of(self~send(.OcV~new("#", self~classNamed("NSLocale")), "localeWithLocaleIdentifier:", .array~of(self~ns("en_US_POSIX"))))); self~send(f, "setTimeZone:", .array~of(self~isoZone(o))); self~send(f, "setDateFormat:", .array~of(self~ns(self~isoForm(self~isoOptions(o)~v)))); return f
::method xi_nsiso8601dateformatter_stringFromDate_ unguarded
  use strict arg o, args
  if self~isoOptions(o)~v = 1907 then return self~xi_nsiso8601dateformatter_stringFromDate_:super(o, args); return self~send(self~isoInner(o), "stringFromDate:", args)
::method xi_nsiso8601dateformatter_dateFromString_ unguarded
  use strict arg o, args
  if self~isoOptions(o)~v = 1907 then return self~xi_nsiso8601dateformatter_dateFromString_:super(o, args); return self~send(self~isoInner(o), "dateFromString:", args)

/* ---- NSNumberFormatter: what is set, the locale, and the style, in this order ---- */
::constant SLOTS_NSNumberFormatter "numberStyle=ulong minimumFractionDigits=ulong maximumFractionDigits=ulong minimumIntegerDigits=ulong maximumIntegerDigits=ulong groupingSize=ulong secondaryGroupingSize=ulong usesGroupingSeparator=bool groupingSeparator=copy decimalSeparator=copy currencySymbol=copy currencyCode=copy internationalCurrencySymbol=copy currencyDecimalSeparator=copy currencyGroupingSeparator=copy percentSymbol=copy perMillSymbol=copy minusSign=copy plusSign=copy exponentSymbol=copy zeroSymbol=copy nilSymbol=copy notANumberSymbol=copy positiveInfinitySymbol=copy negativeInfinitySymbol=copy positivePrefix=copy positiveSuffix=copy negativePrefix=copy negativeSuffix=copy paddingCharacter=copy paddingPosition=ulong formatWidth=ulong roundingMode=ulong roundingIncrement=copy multiplier=copy usesSignificantDigits=bool minimumSignificantDigits=ulong maximumSignificantDigits=ulong alwaysShowsDecimalSeparator=bool generatesDecimalNumbers=bool allowsFloats=bool minimum=copy maximum=copy formatterBehavior=ulong lenient=bool partialStringValidationEnabled=bool"
::constant HI_NSNumberFormatter "isLenient isPartialStringValidationEnabled positiveFormat setPositiveFormat: negativeFormat setNegativeFormat: format setFormat: stringFromNumber: numberFromString: stringForObjectValue: getObjectValue:forString:errorDescription:"
::constant HC_NSNumberFormatter "localizedStringFromNumber:numberStyle:"
::method slot unguarded
  use strict arg l, sel, o, args
  if self~kindOf(o, "NSNumberFormatter") then if args~items = 0 then if (" "l)~pos(" "sel"=") > 0 then do; self~slots(o); if \o~data~hasIndex(sel) then return self~figureUsual(o, sel); end
  return self~slot:super(l, sel, o, args)
::method figureUsual private unguarded                 /* what a formatter answers when nothing was set */
  use strict arg o, k
  if o~data~hasIndex("pattern") then if o~data["pattern"]~hasIndex(k) then return self~asSlot(o~data["pattern"][k], k); s = 0; if o~data~hasIndex("numberStyle") then s = o~data["numberStyle"]; id = self~figureTongue(o); money = wordpos(s, "2 8 9 10") > 0
  select case k
    when "numberStyle", "maximumSignificantDigits", "secondaryGroupingSize", "formatWidth", "paddingPosition" then v = 0
    when "minimumFractionDigits" then do; v = 0; if money then v = self~coinDigits(self~coinOf(o)); end
    when "maximumFractionDigits" then do; v = 0; if s = 1 then v = 3; if money then v = self~coinDigits(self~coinOf(o)); if s = 4 then v = 2147483647; end
    when "minimumIntegerDigits" then v = (s \= 0)
    when "maximumIntegerDigits" then do; v = 2000000000; if s = 4 then v = 1; end
    when "groupingSize" then do; v = 0; if s = 1 | s = 3 | money then v = 3; end
    when "usesGroupingSeparator" then v = s = 1 | s = 3 | money
    when "roundingMode" then v = 4; when "minimumSignificantDigits" then v = 1; when "formatterBehavior" then v = 1040; when "allowsFloats" then v = .true; when "usesSignificantDigits", "alwaysShowsDecimalSeparator", "generatesDecimalNumbers", "lenient", "partialStringValidationEnabled" then v = .false
    when "groupingSeparator", "currencyGroupingSeparator" then v = ","; when "decimalSeparator", "currencyDecimalSeparator" then v = "."; when "percentSymbol" then v = "%"; when "perMillSymbol" then v = "e280b0"x; when "minusSign" then v = "-"; when "plusSign" then v = "+"
    when "exponentSymbol" then v = "E"; when "notANumberSymbol" then v = "NaN"; when "positiveInfinitySymbol" then v = "+e2889e"~left(1) || "e2889e"x; when "negativeInfinitySymbol" then v = "-" || "e2889e"x; when "paddingCharacter" then v = " "
    when "currencyCode", "internationalCurrencySymbol" then v = self~coinOf(o); when "currencySymbol" then v = self~coinSign(self~coinOf(o), id)
    when "positivePrefix" then v = self~aroundIt(o, .false)[1]; when "positiveSuffix" then v = self~aroundIt(o, .false)[2]; when "negativePrefix" then v = self~aroundIt(o, .true)[1]; when "negativeSuffix" then v = self~aroundIt(o, .true)[2]
    when "multiplier" then do; if s = 3 then return self~numberOf("int", 100); return self~nilObject; end
    otherwise return self~nilObject
  end
  return self~asSlot(v, k)
::method asSlot private unguarded
  use strict arg v, k
  parse value (" "self~SLOTS_NSNumberFormatter" ") with (" "k"=") t " "; if t == "copy" then return self~ns(v); if t == "bool" then return self~bool(v); return .OcV~new(t, v)
::method figureTongue private unguarded
  use strict arg o
  id = "en_US"; if o~data~hasIndex("locale") then id = self~text(self~send(.OcV~new("@", o~data["locale"]), "localeIdentifier", .array~new)~v); if id~left(2) \== "en" then self~refuse("NOT_HERE", "numbers in the language" id); return id
::method coinOf private unguarded
  use strict arg o
  if o~data~hasIndex("currencyCode") then if o~data["currencyCode"] \== .nil then return self~text(o~data["currencyCode"]); id = self~figureTongue(o); parse var id . "_" r
  p = wordpos(r~left(2), "US GB AU CA NZ IE IN ZA"); if p = 0 then return "USD"; return word("USD GBP AUD CAD NZD EUR INR ZAR", p)
::method coinDigits private unguarded
  use strict arg c
  if wordpos(c, "JPY KRW VND CLP ISK PYG UGX XAF XOF XPF BIF DJF GNF KMF RWF VUV") > 0 then return 0; if wordpos(c, "BHD IQD JOD KWD LYD OMR TND") > 0 then return 3; return 2
::method coinSign private unguarded                    /* as American English writes it; a dollar at home is $ */
  use strict arg c, id
  parse var id . "_" r; home = word("USD GBP AUD CAD NZD EUR INR ZAR USD", max(1, wordpos(r~left(2), "US GB AU CA NZ IE IN ZA"))); if c == home & c~right(1) == "D" then return "$"; if c == "USD" & r~left(2) \== "US" & r \== "" & r \== "US_POSIX" then return "US$"
  p = wordpos(c, "USD EUR GBP JPY AUD CAD NZD INR KRW ILS VND BRL MXN CNY HKD TWD XCD PHP"); if p = 0 then return c; return .array~of("$", "e282ac"x, "c2a3"x, "c2a5"x, "A$", "CA$", "NZ$", "e282b9"x, "e282a9"x, "e282aa"x, "e282ab"x, "R$", "MX$", "CNc2a5"~left(2) || "c2a5"x, "HK$", "NT$", "EC$", "e282b1"x)[p]
::method figureOf private unguarded                    /* a slot, set or usual, as Rexx has it */
  use strict arg o, k
  if o~data~hasIndex(k) then do; v = o~data[k]; if v~isA(.OcObject) then return self~plain(v); if v == .nil then return ""; return v; end; v = self~figureUsual(o, k)~v; if v~isA(.OcObject) then return self~plain(v); if v == .nil then return ""; return v
::method aroundIt private unguarded                    /* what stands before and after the figures */
  use strict arg o, below
  s = self~figureOf(o, "numberStyle"); a = ""; b = ""; id = self~figureTongue(o); minus = self~figureOf(o, "minusSign")
  if o~data~hasIndex("pattern") then do; p = o~data["pattern"]; a = self~signsIn(o, p["before"]); b = self~signsIn(o, p["after"]); if \below then return .array~of(a, b); if p~hasIndex("before2") then return .array~of(self~signsIn(o, p["before2"]), self~signsIn(o, p["after2"])); return .array~of(minus || a, b); end
  if s = 2 | s = 10 then do; a = self~figureOf(o, "currencySymbol"); if a \== "" then if a~right(1)~datatype("M") then a = a || "c2a0"x; end; if s = 8 then a = self~coinOf(o) || "c2a0"x; if s = 3 then b = self~figureOf(o, "percentSymbol")
  if below then if s = 10 then do; a = "(" || a; b = b || ")"; end; else a = minus || a; return .array~of(a, b)
::method signsIn private unguarded
  use strict arg o, s
  s = s~changeStr("c2a4c2a4"x, self~coinOf(o)); s = s~changeStr("c2a4"x, self~figureOf(o, "currencySymbol")); s = s~changeStr("%", self~figureOf(o, "percentSymbol")); r = ""; q = .false
  do i = 1 to s~length; c = s~subchar(i); if c == "'" then do; if s~substr(i + 1, 1) == "'" then do; r = r || c; i = i + 1; end; else q = \q; iterate; end; if c == "-" & \q then c = self~figureOf(o, "minusSign"); r = r || c; end; return r
::method putPattern private unguarded                  /* #,##0.00;(#,##0.00) */
  use strict arg o, s
  self~slots(o); if s == "" then do; o~data~remove("pattern"); return; end; p = .directory~new; parse var s s ";" t; x = self~patternPart(s); p["before"] = x[1]; p["after"] = x[3]; f = x[2]; if t \== "" then do; y = self~patternPart(t); p["before2"] = y[1]; p["after2"] = y[3]; end
  if f~pos("E") > 0 | f~pos("@") > 0 | f~pos("*") > 0 then self~refuse("NOT_HERE", "the number format" s "with E, @ or *"); parse var f w "." d; i = w~lastPos(","); p["usesGroupingSeparator"] = i > 0; g = 0; if i > 0 then g = w~length - i; p["groupingSize"] = g; j = 0; if i > 1 then j = w~lastPos(",", i - 1); if j > 0 then if i - j - 1 \= g then p["secondaryGroupingSize"] = i - j - 1
  p["minimumIntegerDigits"] = w~countStr("0"); p["minimumFractionDigits"] = d~countStr("0"); p["maximumFractionDigits"] = d~length; m = ""; if (x[1] || x[3])~pos("%") > 0 then m = 100; if (x[1] || x[3])~pos("e280b0"x) > 0 then m = 1000; p["times"] = m; p["text"] = s; p["text2"] = t; if d~verify("0#") > 0 | w~verify("0#,") > 0 then self~refuse("NOT_HERE", "the number format" s); o~data["pattern"] = p
::method patternPart private unguarded
  use strict arg s
  q = .false; a = 0; b = 0; do i = 1 to s~length; c = s~subchar(i); if c == "'" then do; q = \q; iterate; end; if \q & "#0,.@E*"~pos(c) > 0 then do; if a = 0 then a = i; b = i; end; end; if a = 0 then return .array~of(s, "", ""); return .array~of(s~left(a - 1), s~substr(a, b - a + 1), s~substr(b + 1))
::method xi_nsnumberformatter_setPositiveFormat_ unguarded
  use strict arg o, args
  s = ""; if args[1]~v \== .nil then s = self~text(args[1]~v); parse var s s ";" .; if self~slots(o)~hasIndex("pattern") then if o~data["pattern"]["text2"] \== "" then s = s || ";" || o~data["pattern"]["text2"]; self~putPattern(o, s); return self~void
::method xi_nsnumberformatter_setNegativeFormat_ unguarded
  use strict arg o, args
  s = ""; if args[1]~v \== .nil then s = self~text(args[1]~v); t = "#"; if self~slots(o)~hasIndex("pattern") then t = o~data["pattern"]["text"]; if s \== "" then t = t || ";" || s; self~putPattern(o, t); return self~void
::method xi_nsnumberformatter_setFormat_ unguarded
  use strict arg o, args
  parse value self~text(args[1]~v) with a ";" b ";" c; if c \== "" then b = c; if b \== "" then a = a || ";" || b; self~putPattern(o, a); return self~void
::method xi_nsnumberformatter_positiveFormat unguarded
  use strict arg o, args
  if self~slots(o)~hasIndex("pattern") then return self~ns(o~data["pattern"]["text"]); s = self~figureOf(o, "numberStyle"); p = wordpos(s, "0 1 2 3 4"); if p = 0 then self~refuse("NOT_HERE", "the format of number style" s); return self~ns(word("# #,##0.### X #,##0% #E0", p)~changeStr("X", "c2a4"x || "#,##0.00"))
::method xi_nsnumberformatter_negativeFormat unguarded
  use strict arg o, args
  if self~slots(o)~hasIndex("pattern") then if o~data["pattern"]["text2"] \== "" then return self~ns(o~data["pattern"]["text2"]); return self~ns("-" || self~text(self~xi_nsnumberformatter_positiveFormat(o, args)~v))
::method xi_nsnumberformatter_format unguarded
  use strict arg o, args
  a = self~text(self~xi_nsnumberformatter_positiveFormat(o, args)~v); return self~ns(a || ";" || self~text(self~xi_nsnumberformatter_negativeFormat(o, args)~v))
::method xi_nsnumberformatter_isLenient unguarded
  use strict arg o, args
  self~slots(o); return self~flagAt(o, "lenient")
::method xi_nsnumberformatter_isPartialStringValidationEnabled unguarded
  use strict arg o, args
  self~slots(o); return self~flagAt(o, "partialStringValidationEnabled")
::method xc_nsnumberformatter_localizedStringFromNumber_numberStyle_ unguarded
  use strict arg c, args
  f = self~newOne("NSNumberFormatter"); self~send(f, "setNumberStyle:", .array~of(args[2])); return self~send(f, "stringFromNumber:", .array~of(args[1]))
::method xi_nsnumberformatter_stringForObjectValue_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then if \self~kindOf(args[1]~v, "NSNumber") then return .OcV~new("@NSString", .nil); return self~xi_nsnumberformatter_stringFromNumber_(o, args)
::method decimalWords private unguarded                /* the digits of a number as a plain decimal, or NaN, inf, -inf */
  use strict arg x
  numeric digits 400; if self~kindOf(x, "NSDecimalNumber") then return x~data["n"]; v = x~data~v; if v~datatype("W") & wordpos(x~data~t, "double float") = 0 then return v; w = .OcFloat~named(v); if w \== "" then return w; return .OcFloat~shortest(v)~format(, , 0)
::method rounded3 private unguarded                    /* a value above 0 to so many places */
  use strict arg x, places, mode, below
  numeric digits 700; y = x * 10 ** places; i = y % 1; r = y - i; if r = 0 then return i / 10 ** places
  select case mode; when 0 then up = \below; when 1 then up = below; when 2 then up = .false; when 3 then up = .true; when 4 then up = r > 0.5 | (r = 0.5 & i // 2 \= 0); when 5 then up = r > 0.5; when 6 then up = r >= 0.5; otherwise self~refuse("ARGUMENTS", mode "is not a rounding mode"); end; return (i + up) / 10 ** places
::method xi_nsnumberformatter_stringFromNumber_ unguarded
  use strict arg o, args
  numeric digits 700; self~slots(o); x = args[1]~v; if x == .nil then do; n = self~figureOf(o, "nilSymbol"); if o~data~hasIndex("nilSymbol") then return self~ns(n); return .OcV~new("@NSString", .nil); end
  v = self~decimalWords(x); if v~lower == "nan" then return self~ns(self~figureOf(o, "notANumberSymbol")); if v~lower~pos("inf") > 0 then do; if v~left(1) == "-" then return self~ns("-" || "e2889e"x); return self~ns("e2889e"x); end
  if v = 0 & o~data~hasIndex("zeroSymbol") then if o~data["zeroSymbol"] \== .nil then return self~ns(self~figureOf(o, "zeroSymbol")); s = self~figureOf(o, "numberStyle"); if \o~data~hasIndex("pattern") then if s = 5 then return self~ns(self~spelledOut(v)); if s = 6 & \o~data~hasIndex("pattern") then return self~ns(self~inOrderOf(v)); if s = 9 then self~refuse("NOT_HERE", "the names of currencies in the plural")
  below = v < 0; m = ""; if o~data~hasIndex("multiplier") then m = self~figureOf(o, "multiplier"); else if o~data~hasIndex("pattern") then m = o~data["pattern"]["times"]; else if s = 3 then m = 100; if m \== "" then v = v * m; y = abs(v); mode = self~figureOf(o, "roundingMode")
  min = self~figureOf(o, "minimumFractionDigits"); max = self~figureOf(o, "maximumFractionDigits"); if max < min then if o~data~hasIndex("maximumFractionDigits") then min = max; else max = min; e = ""
  if o~data~hasIndex("roundingIncrement") then do; q = self~figureOf(o, "roundingIncrement"); if q \= 0 then y = self~rounded3(y / q, 0, mode, below) * q; end
  if s = 4 & \o~data~hasIndex("pattern") then do; e = 0; if y > 0 then do; do while y >= 10; y = y / 10; e = e + 1; end; do while y < 1; y = y * 10; e = e - 1; end; end; max = min(max, 340); end
  if self~figureOf(o, "usesSignificantDigits") then do; a = self~figureOf(o, "minimumSignificantDigits"); b = self~figureOf(o, "maximumSignificantDigits"); if b = 0 then b = 6; if b < a then b = a; d = 0; if y > 0 then do; z = y; do while z >= 10; z = z / 10; d = d + 1; end; do while z < 1; z = z * 10; d = d - 1; end; end; y = self~rounded3(y, b - 1 - d, mode, below); min = max(0, a - 1 - d); max = max(0, b - 1 - d); end
  else y = self~rounded3(y, max, mode, below)
  if e \== "" then if y >= 10 then do; y = y / 10; e = e + 1; end; t = y~format(, , 0); if t~pos("E") > 0 then t = t~format(, , 0); parse var t w "." f; f = f~strip("T", "0"); if f~length < min then f = f~left(min, "0"); if w = 0 then w = 0; w = w~strip("L", "0"); w = w~right(max(w~length, self~figureOf(o, "minimumIntegerDigits")), "0"); most = self~figureOf(o, "maximumIntegerDigits"); if w~length > most & e == "" then w = w~right(most)
  if w == "" & f == "" then w = "0"; money = wordpos(s, "2 8 10") > 0; comma = self~figureOf(o, "groupingSeparator"); point = self~figureOf(o, "decimalSeparator"); if money then do; if \o~data~hasIndex("groupingSeparator") then comma = self~figureOf(o, "currencyGroupingSeparator"); if \o~data~hasIndex("decimalSeparator") then point = self~figureOf(o, "currencyDecimalSeparator"); end
  g = self~figureOf(o, "groupingSize"); if self~figureOf(o, "usesGroupingSeparator") & e == "" then do; if g = 0 then g = 3; g2 = self~figureOf(o, "secondaryGroupingSize"); if g2 = 0 then g2 = g; r = ""; do while w~length > g; r = comma || w~right(g) || r; w = w~left(w~length - g); g = g2; end; w = w || r; end
  if f \== "" | self~figureOf(o, "alwaysShowsDecimalSeparator") then w = w || point || f; if e \== "" then w = w || self~figureOf(o, "exponentSymbol") || e; if below then do; a = self~figureOf(o, "negativePrefix"); b = self~figureOf(o, "negativeSuffix"); end; else do; a = self~figureOf(o, "positivePrefix"); b = self~figureOf(o, "positiveSuffix"); end
  w = self~widened(o, a, w, b); return self~ns(w)
::method widened private unguarded
  use strict arg o, a, w, b
  n = self~figureOf(o, "formatWidth"); k = n - self~units(a || w || b); if n = 0 | k <= 0 then return a || w || b; p = self~figureOf(o, "paddingCharacter")~copies(k); select case self~figureOf(o, "paddingPosition"); when 0 then return p || a || w || b; when 1 then return a || p || w || b; when 2 then return a || w || p || b; otherwise return a || w || b || p; end
::constant smallOnes "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen"
::constant tensOnes "x x twenty thirty forty fifty sixty seventy eighty ninety"
::method spelledOut private unguarded
  use strict arg v
  if v < 0 then return "minus" self~spelledOut(-v); parse value v~format(, , 0) with w "." f; if w == "" then w = 0; r = self~spelledWhole(w); if f \== "" & f \= 0 then do; r = r "point"; do i = 1 to f~length; r = r self~smallOnes~word(f~subchar(i) + 1); end; end; return r
::method spelledWhole private unguarded
  use strict arg n
  numeric digits 40; if n >= 1000000000000000000 then self~refuse("NOT_HERE", "a number as large as that in words"); if n < 20 then return self~smallOnes~word(n + 1); if n < 100 then do; r = self~tensOnes~word(n % 10 + 1); if n // 10 > 0 then r = r || "-" || self~smallOnes~word(n // 10 + 1); return r; end
  if n < 1000 then do; u = 100; k = "hundred"; end; else do; u = 1000; k = 1; do while n >= u * 1000; u = u * 1000; k = k + 1; end; k = word("thousand million billion trillion quadrillion", k); end; r = self~spelledWhole(n % u) k; if n // u > 0 then r = r self~spelledWhole(n // u); return r
::method inOrderOf private unguarded
  use strict arg v
  n = self~rounded3(abs(v), 0, 4, v < 0); k = "th"; if n // 100 < 11 | n // 100 > 13 then if n // 10 >= 1 & n // 10 <= 3 then k = word("st nd rd", n // 10); r = n~strip; g = ""; do while r~length > 3; g = "," || r~right(3) || g; r = r~left(r~length - 3); end; r = r || g || k; if v < 0 then r = "e28892"x || r; return r
::method xi_nsnumberformatter_numberFromString_ unguarded
  use strict arg o, args
  numeric digits 60; self~slots(o); none = .OcV~new("@NSNumber", .nil); if args[1]~v == .nil then return none; s = self~text(args[1]~v); k = self~figureOf(o, "numberStyle"); if wordpos(k, "4 5 6 8 9") > 0 & \o~data~hasIndex("pattern") then self~refuse("NOT_HERE", "a number read from the text of style" k)
  s = s~strip; if s == "" then return none; a = self~figureOf(o, "negativePrefix"); b = self~figureOf(o, "negativeSuffix"); below = .false; p = self~figureOf(o, "positivePrefix"); q = self~figureOf(o, "positiveSuffix")
  if a \== "" & s~left(a~length) == a & s~right(b~length) == b & s~length > a~length + b~length then do; below = .true; s = s~substr(a~length + 1, s~length - a~length - b~length); end; else if s~left(p~length) == p & s~right(q~length) == q & s~length > p~length + q~length then s = s~substr(p~length + 1, s~length - p~length - q~length)
  else if self~figureOf(o, "lenient") then do; if s~left(1) == "-" then do; below = .true; s = s~substr(2); end; if p \== "" & s~left(p~length) == p then s = s~substr(p~length + 1); end; else return none
  comma = self~figureOf(o, "groupingSeparator"); point = self~figureOf(o, "decimalSeparator"); if self~figureOf(o, "usesGroupingSeparator") | self~figureOf(o, "lenient") then if comma \== "" then s = s~changeStr(comma, ""); if point \== "." then do; if s~pos(".") > 0 then return none; s = s~changeStr(point, "."); end
  if s~verify("0123456789.") > 0 | s~countStr(".") > 1 | s~verify("0123456789", "M") = 0 then do; i = s~upper~pos("E"); if i < 2 | \s~datatype("N") | s~pos(" ") > 0 then return none; end; whole = s~pos(".") = 0 & s~upper~pos("E") = 0; if \self~figureOf(o, "allowsFloats") & \whole then return none; v = s + 0; m = ""; if o~data~hasIndex("multiplier") then m = self~figureOf(o, "multiplier"); else if o~data~hasIndex("pattern") then m = o~data["pattern"]["times"]; else if k = 3 then m = 100; if m \== "" then do; v = v / m; whole = v = v % 1 & whole; end; if below then v = -v
  if o~data~hasIndex("minimum") then if v < self~figureOf(o, "minimum") then return none; if o~data~hasIndex("maximum") then if v > self~figureOf(o, "maximum") then return none; if self~figureOf(o, "generatesDecimalNumbers") then return self~decimal(v)
  if whole then if abs(v) < 9223372036854775808 then return self~numberOf("long", v~format(, , 0)); return self~numberOf("double", .OcFloat~round(v))
::method xi_nsnumberformatter_getObjectValue_forString_errorDescription_ unguarded
  use strict arg o, args
  v = self~xi_nsnumberformatter_numberFromString_(o, .array~of(args[2])); if v~v == .nil then do; if args[3]~v \== .nil then self~store(self~pointed(args[3]), self~ns("Invalid number")); return self~bool(.false); end; if args[1]~v \== .nil then self~store(self~pointed(args[1]), v); return self~bool(.true)

/* ---- NSDateComponentsFormatter: a span of time in words ---- */
::method spanSlot private unguarded
  use strict arg o, k, def
  self~slots(o); if o~data~hasIndex(k) then return o~data[k]; return def
::method spanText private unguarded                          /* from 0 (the reference date) to seconds, a date or components */
  use strict arg o, a, b
  if self~spanSlot(o, "collapsesLargestUnit", .false) then self~refuse("NOT_HERE", "collapsesLargestUnit: Apple does not say from which amount on a unit is given in the smaller one")
  if self~spanSlot(o, "allowsFractionalUnits", .false) then self~refuse("NOT_HERE", "allowsFractionalUnits: Apple does not say how many digits there are")
  ask = self~spanSlot(o, "allowedUnits", 0); usual = ask = 0; if usual then ask = 4 + 8 + 16 + 32 + 64 + 128
  units = "4 8 4096 16 32 64 128"; sels = "year month weekOfMonth day hour minute second"; rest = ask
  do u over units~makeArray(" "); if ask % u // 2 = 1 then rest = rest - u; end
  if rest \= 0 then self~throwNew("NSInvalidArgumentException", "Specifying positional units other than year, month, week, day, hour, minute and second is not supported")
  cal = self~spanSlot(o, "calendar", .nil); if cal == .nil then c = self~send(.OcV~new("#", self~classNamed("NSCalendar")), "currentCalendar", .array~new); else c = .OcV~new("@NSCalendar", cal)
  if cal == .nil & a == 0 then do; c = self~send(.OcV~new("#", self~classNamed("NSCalendar")), "calendarWithIdentifier:", .array~of(self~ns("gregorian"))); self~send(c, "setTimeZone:", .array~of(self~zoneFor(0))); end      /* a span has no zone */
  if a == 0 then do; r = self~spanSlot(o, "referenceDate", .nil); if r == .nil then from = self~dateAt(0); else from = .OcV~new("@NSDate", r); end
  else do; if a == .nil | b == .nil then return self~nilObject; from = .OcV~new("@NSDate", a); end
  select
    when b == .nil then return self~nilObject
    when \b~isA(.OcObject) then to = self~send(from, "dateByAddingTimeInterval:", .array~of(.OcV~new("double", b)))
    when self~kindOf(b, "NSDateComponents") then to = self~send(c, "dateByAddingComponents:toDate:options:", .array~of(.OcV~new("@", b), from, .OcV~new("ulong", 0)))
    otherwise to = .OcV~new("@NSDate", b)
  end
  minus = ""; if self~send(from, "compare:", .array~of(to))~v = 1 then do; minus = "-"; x = from; from = to; to = x; end
  d = self~send(c, "components:fromDate:toDate:options:", .array~of(.OcV~new("ulong", ask), from, to, .OcV~new("ulong", 0)))
  l = .array~new; do i = 1 to 7; if ask % units~word(i) // 2 = 1 then l~append(.array~of(i, self~send(d, sels~word(i), .array~new)~v)); end
  style = self~spanSlot(o, "unitsStyle", 0); zero = self~spanSlot(o, "zeroFormattingBehavior", 1); most = self~spanSlot(o, "maximumUnitCount", 0)
  if usual then do x over l; if x[1] = 4 & x[2] >= 7 then self~note("SPAN_UNITS", "with allowedUnits not set, Apple does not say whether weeks are among the units; here they are not"); end
  first = 0; last = 0; do i = 1 to l~items; if l[i][2] \= 0 then do; if first = 0 then first = i; last = i; end; end
  clock = 0; do x over l; if x[1] >= 5 then clock = clock + 1; end
  if style = 0 & clock < l~items & clock < 2 then style = 1                  /* no clock without two of its places */
  drop = zero; if zero // 2 = 1 then drop = 14
  keep = .array~new
  do i = 1 to l~items
    x = l[i]
    if x[2] = 0 then select
      when first = 0 then if drop // 4 % 2 + drop // 16 % 8 > 0 & i < l~items then iterate; else nop
      when i < first then if drop // 4 % 2 = 1 then iterate; else nop
      when i > last then if drop // 16 % 8 = 1 then if style > 0 | x[1] < 5 then iterate; else nop; else nop
      otherwise if drop // 8 % 4 = 1 then if style > 0 | x[1] < 5 then iterate; else nop; else nop
    end
    keep~append(x)
  end
  if most > 0 & keep~items > most then do
    self~note("SPAN_ROUNDED", "maximumUnitCount cuts the span to" most "unit(s): here the rest is dropped, and Apple does not say whether it is rounded")
    do while keep~items > most; keep~delete(keep~items); end
  end
  w = .array~new; hands = ""; n = 0; big = keep~items > 0; if big then big = keep[1][1] < 5
  do x over keep
    if style = 0 & x[1] >= 5 then do
      n = n + 1; v = x[2]; if n > 1 & zero > 0 | zero >= 65536 & \big then v = v~right(max(2, v~length), "0"); if n > 1 then hands = hands || ":" || v; else hands = v; iterate
    end
    w~append(self~spanWord(x[1], x[2], style))
  end
  sep = word(". . , , , .", style + 1); if sep == "." then sep = " "; else sep = ", "
  s = w~toString("L", sep); if hands \== "" then s = (s hands)~strip; s = minus || s
  if self~spanSlot(o, "includesTimeRemainingPhrase", .false) then s = s "remaining"
  if self~spanSlot(o, "includesApproximationPhrase", .false) then s = "About" s
  return self~ns(s)
::method spanWord private unguarded
  use strict arg i, n, style
  one = n = 1
  select
    when style <= 1 then do; if i = 2 then self~note("SPAN_NAME", "how Apple shortens month is not in its documentation; here it is mo"); return n || word("y mo w d h m s", i); end
    when style = 3 | style = 4 then do; w = word("year month week day hour minute second", i); if \one then w = w || "s"; if style = 4 then n = self~spelledWhole(n); return n w; end
    otherwise
      if i <= 4 then self~note("SPAN_NAME", "how Apple shortens" word("year month week day", i) "is not in its documentation; here it is as in the Unicode tables for English")
      if one then w = word("yr mth wk day hr min sec", i); else w = word("yrs mths wks days hr min sec", i)
      if style = 5 then return n || w; return n w
  end

/* another object with the same settings: what it keeps is kept once more */
::method twin private unguarded
  use strict arg o
  n = self~create(o~cls~name); self~fresh(n); n~data = o~data
  if o~data~isA(.directory) then do
    n~data = self~twinOf(o~data)
    if o~data~hasIndex("cells") then do
      n~data["cells"] = .array~new; self~row(o, .nil)
      do r over o~data["cells"]; t = .array~new; do c over r; t~append(self~holder(c~v, c~weak)); end; n~data["cells"]~append(t); end
    end
    if o~data~hasIndex("f") then do; x = o~data["f"]; m = self~create(x~cls~name); m~data = self~twinOf(x~data); self~drop(x); n~data["f"] = m; end
  end
  return .OcV~new("@" || o~cls~name, n)
::method twinOf private unguarded
  use strict arg d
  if d~isA(.OcObject) then do; self~keep(d); return d; end
  if d~isA(.array) then do; r = .array~new; do x over d; r~append(self~twinOf(x)); end; return r; end
  if \d~isA(.directory) then return d
  r = .directory~new; do k over d~allIndexes; if k == "cells" then iterate; r[k] = self~twinOf(d[k]); end
  return r
::method stepOf private unguarded                          /* row, item, section: there must be two of them */
  use strict arg o, i, what
  l = o~data["l"]; if l~items \= 2 then self~throwNew("NSInternalInconsistencyException", "Invalid index path for use with" what || ": it must have two indexes and has" l~items); return .OcV~new("long", l[i])
::method bagTwin private unguarded
  use strict arg o
  n = self~newOne("NSCountedSet"); self~bag(n~v); do x over self~bag(o)~keys~copy; do self~send(.OcV~new("@", o), "countForObject:", .array~of(.OcV~new("@", x)))~v; self~send(n, "addObject:", .array~of(.OcV~new("@", x))); end; end; return self~copyOut(n)
::method kept unguarded                                    /* what was set, or else what was registered */
  use strict arg o, key
  v = self~kept:super(o, key); if v \== .nil then return v
  s = self~singles; if \s~hasIndex("NSUserDefaults registered") then return .nil
  return self~kept:super(s["NSUserDefaults registered"], key)
::method single unguarded
  use strict arg cls, data = .nil
  if cls \== "NSUserDefaults registered" then return self~single:super(cls, data)
  s = self~singles; if \s~hasIndex(cls) then do; x = self~send(.OcV~new("#", self~classNamed("NSMutableDictionary")), "dictionary", .array~new)~v; self~keep(x); s[cls] = x; end; return .OcV~new("@NSMutableDictionary", s[cls])
::method keySaid unguarded
  use strict arg o
  if o~data["key"] == .nil then return "(null)"; return self~text(o~data["key"])

/* ---- encodings: code points of the bytes 80 to FF, 0000 for none. Made from Python's codecs ---- */
::constant BYTES_5 "0080008100820083008400850086008700880089008a008b008c008d008e008f0090009100920093009400950096009700980099009a009b009c009d009e009f00a000a100a200a300a400a500a600a700a800a900aa00ab00ac00ad00ae00af00b000b100b200b300b400b500b600b700b800b900ba00bb00bc00bd00be00bf00c000c100c200c300c400c500c600c700c800c900ca00cb00cc00cd00ce00cf00d000d100d200d300d400d500d600d700d800d900da00db00dc00dd00de00df00e000e100e200e300e400e500e600e700e800e900ea00eb00ec00ed00ee00ef00f000f100f200f300f400f500f600f700f800f900fa00fb00fc00fd00fe00ff"
::constant BYTES_9 "0080008100820083008400850086008700880089008a008b008c008d008e008f0090009100920093009400950096009700980099009a009b009c009d009e009f00a0010402d8014100a4013d015a00a700a80160015e0164017900ad017d017b00b0010502db014200b4013e015b02c700b80161015f0165017a02dd017e017c015400c100c2010200c40139010600c7010c00c9011800cb011a00cd00ce010e01100143014700d300d4015000d600d70158016e00da017000dc00dd016200df015500e100e2010300e4013a010700e7010d00e9011900eb011b00ed00ee010f01110144014800f300f4015100f600f70159016f00fa017100fc00fd016302d9"
::constant BYTES_11 "04020403201a0453201e20262020202120ac203004092039040a040c040b040f045220182019201c201d202220132014000021220459203a045a045c045b045f00a0040e045e040800a4049000a600a7040100a9040400ab00ac00ad00ae040700b000b104060456049100b500b600b704512116045400bb04580405045504570410041104120413041404150416041704180419041a041b041c041d041e041f0420042104220423042404250426042704280429042a042b042c042d042e042f0430043104320433043404350436043704380439043a043b043c043d043e043f0440044104420443044404450446044704480449044a044b044c044d044e044f"
::constant BYTES_12 "20ac0000201a0192201e20262020202102c620300160203901520000017d0000000020182019201c201d20222013201402dc21220161203a01530000017e017800a000a100a200a300a400a500a600a700a800a900aa00ab00ac00ad00ae00af00b000b100b200b300b400b500b600b700b800b900ba00bb00bc00bd00be00bf00c000c100c200c300c400c500c600c700c800c900ca00cb00cc00cd00ce00cf00d000d100d200d300d400d500d600d700d800d900da00db00dc00dd00de00df00e000e100e200e300e400e500e600e700e800e900ea00eb00ec00ed00ee00ef00f000f100f200f300f400f500f600f700f800f900fa00fb00fc00fd00fe00ff"
::constant BYTES_13 "20ac0000201a0192201e20262020202100002030000020390000000000000000000020182019201c201d202220132014000021220000203a000000000000000000a00385038600a300a400a500a600a700a800a9000000ab00ac00ad00ae201500b000b100b200b3038400b500b600b703880389038a00bb038c00bd038e038f0390039103920393039403950396039703980399039a039b039c039d039e039f03a003a1000003a303a403a503a603a703a803a903aa03ab03ac03ad03ae03af03b003b103b203b303b403b503b603b703b803b903ba03bb03bc03bd03be03bf03c003c103c203c303c403c503c603c703c803c903ca03cb03cc03cd03ce0000"
::constant BYTES_14 "20ac0000201a0192201e20262020202102c62030016020390152000000000000000020182019201c201d20222013201402dc21220161203a015300000000017800a000a100a200a300a400a500a600a700a800a900aa00ab00ac00ad00ae00af00b000b100b200b300b400b500b600b700b800b900ba00bb00bc00bd00be00bf00c000c100c200c300c400c500c600c700c800c900ca00cb00cc00cd00ce00cf011e00d100d200d300d400d500d600d700d800d900da00db00dc0130015e00df00e000e100e200e300e400e500e600e700e800e900ea00eb00ec00ed00ee00ef011f00f100f200f300f400f500f600f700f800f900fa00fb00fc0131015f00ff"
::constant BYTES_15 "20ac0000201a0000201e2026202020210000203001602039015a0164017d0179000020182019201c201d202220132014000021220161203a015b0165017e017a00a002c702d8014100a4010400a600a700a800a9015e00ab00ac00ad00ae017b00b000b102db014200b400b500b600b700b80105015f00bb013d02dd013e017c015400c100c2010200c40139010600c7010c00c9011800cb011a00cd00ce010e01100143014700d300d4015000d600d70158016e00da017000dc00dd016200df015500e100e2010300e4013a010700e7010d00e9011900eb011b00ed00ee010f01110144014800f300f4015100f600f70159016f00fa017100fc00fd016302d9"
::constant BYTES_30 "00c400c500c700c900d100d600dc00e100e000e200e400e300e500e700e900e800ea00eb00ed00ec00ee00ef00f100f300f200f400f600f500fa00f900fb00fc202000b000a200a300a7202200b600df00ae00a9212200b400a8226000c600d8221e00b12264226500a500b522022211220f03c0222b00aa00ba03a900e600f800bf00a100ac221a01922248220600ab00bb202600a000c000c300d50152015320132014201c201d2018201900f725ca00ff0178204420ac2039203afb01fb02202100b7201a201e203000c200ca00c100cb00c800cd00ce00cf00cc00d300d4f8ff00d200da00db00d9013102c602dc00af02d802d902da00b802dd02db02c7"
::method wideOf private unguarded                         /* bytes for each unit, B or L first, with a mark? "" for other encodings */
  use strict arg e
  select case e
    when 10 then return "2 L 1"; when 2415919360 then return "2 B 0"; when 2483028224 then return "2 L 0"
    when 2348810496 then return "4 L 1"; when 2550137088 then return "4 B 0"; when 2617245952 then return "4 L 0"
    otherwise return ""
  end
::method bytesTable private unguarded
  use strict arg e
  if \self~hasMethod("BYTES_" || e) then self~refuse("NOT_HERE", "the encoding" e)
  return self~sendWith("BYTES_" || e, .array~new)
::method pointsOf private unguarded                       /* the characters of a text, as numbers */
  use strict arg s
  l = .array~new; u = self~unitsOf(s); i = 1
  do while i <= u~items
    c = u[i]; i = i + 1; if c >= 55296 & c < 56320 & i <= u~items then do; c = 65536 + (c - 55296) * 1024 + u[i] - 56320; i = i + 1; end; l~append(c)
  end
  return l
::method inBytes unguarded                                 /* a text as bytes of an encoding, .nil when it has something else in it */
  use strict arg s, e, mark = .true
  s = s~string; if e = 4 then return s; plain = self~ascii(s); if e = 1 then if plain then return s; else return .nil
  w = self~wideOf(e); r = .mutableBuffer~new
  if w \== "" then do
    parse var w n first bom; l = self~pointsOf(s); if n = 2 then l = self~unitsOf(s); if bom & mark then l~insert(65279, .nil)
    do c over l; x = c~d2c(n); if first == "L" then x = x~reverse; r~append(x); end; return r~string
  end
  t = self~bytesTable(e); if plain then return s
  do c over self~pointsOf(s)
    if c < 128 then do; r~append(c~d2c); iterate; end
    if c > 65535 then return .nil
    h = c~d2x(4)~lower; p = 0; do until p = 0 | p // 4 = 1; p = t~pos(h, p + 1); end; if p = 0 then return .nil; r~append((128 + p % 4)~d2c)
  end
  return r~string
::method ofEncoding unguarded                              /* the text that bytes are, .nil when they are none */
  use strict arg b, e
  b = b~string; if e = 4 then if self~isUTF8(b) then return b; else return .nil
  plain = self~ascii(b); if e = 1 then if plain then return b; else return .nil
  w = self~wideOf(e); r = .mutableBuffer~new
  if w \== "" then do
    parse var w n first bom; if b~length // n \= 0 then return .nil
    if bom then do
      if b~left(n) == "fffe0000"x~left(n) then b = b~substr(n + 1); else if b~left(n) == "0000feff"x~right(n) then do; b = b~substr(n + 1); first = "B"; end
      else if b \== "" then self~note("NO_BYTE_ORDER_MARK", "bytes of UTF-" || 8 * n "without a mark of their order: here the low byte is taken to be first, as this machine has it")
    end
    l = .array~new; do i = 1 to b~length by n; x = b~substr(i, n); if first == "L" then x = x~reverse; l~append(x~c2d); end
    if n = 4 then do c over l; if c > 1114111 | (c >= 55296 & c < 57344) then return .nil; r~append(self~utf8(c)); end
    else do; do i = 1 to l~items; c = l[i]; if c < 55296 | c > 57343 then iterate; if c > 56319 | i = l~items then return .nil; if l[i + 1] < 56320 | l[i + 1] > 57343 then return .nil; i = i + 1; end; return self~fromUnits(l); end
    return r~string
  end
  t = self~bytesTable(e); if plain then return b
  do i = 1 to b~length
    c = b~subchar(i); if c <<= "7f"x then do; r~append(c); iterate; end
    h = t~substr((c~c2d - 128) * 4 + 1, 4); if h == "0000" then return .nil; r~append(self~utf8(h~x2d))
  end
  return r~string
::method asString private unguarded
  use strict arg s
  if s == .nil then return .OcV~new("@NSString", .nil); return self~ns(s)
::method intoString private unguarded
  use strict arg o, s
  if s == .nil then return .OcV~new("@NSString", .nil); o~data = .mutableBuffer~new(s); return .OcV~new("@NSString", o)
::method fileAsText private unguarded
  use strict arg path, e, err
  s = self~readFile(path, err); if s == .nil then return .nil; t = self~ofEncoding(s, e); if t \== .nil then return t
  n = self~text(path); n = n~substr(n~lastPos("/") + 1); c = 261; if e = 4 & \self~ascii(s) then c = 261
  self~failed(err, "NSCocoaErrorDomain", c, "The file" "e2809c"x || n || "e2809d"x "couldn" || "e28099"x || "t be opened using text encoding" self~text(self~xc_nsstring_localizedNameOfStringEncoding_(.nil, .array~of(.OcV~new("ulong", e)))~v) || "."); return .nil
::method hexDouble private unguarded                       /* %a */
  use strict arg v, prec, wide
  numeric digits 60
  b = self~bytesOf(.OcV~new("double", v))~reverse~c2d; m = b // 2 ** 52; e = b % 2 ** 52 // 2048; sign = ""; if b >= 2 ** 63 then sign = "-"
  if e = 0 & m = 0 then do; e = 0; lead = 0; end
  else if e = 0 then do; e = -1022; do while m < 2 ** 52; m = m * 2; e = e - 1; end; m = m - 2 ** 52; lead = 1; end
  else do; lead = 1; e = e - 1023; end
  if prec \== "" then if prec < 13 then do
    k = 16 ** (13 - prec); n = lead * 2 ** 52 + m; q = n % k; r = n // k; if r * 2 > k | (r * 2 = k & q // 2 = 1) then q = q + 1; n = q * k; lead = n % 2 ** 52; m = n // 2 ** 52
  end
  h = m~d2x(13)~lower; if prec == "" then h = h~strip("T", "0"); else h = h~left(max(prec, 13), "0")~left(prec); if h \== "" | wide then h = "." || h
  if e >= 0 then e = "+" || e; return sign || "0x" || lead || h || "p" || e
::method openMore unguarded
  self~openMore:super; self~unitsForgotten
::method narrow private unguarded                         /* a C text in an encoding: one byte for a character, or UTF-8 */
  use strict arg p, e
  if self~wideOf(self~convert(e, "ulong")) \== "" then self~refuse("NOT_HERE", "a C text in UTF-16 or UTF-32: a zero byte would end it at once; dataUsingEncoding: and initWithData:encoding: take them")
  if p == .nil then return ""; return self~txt(p)
::method asUTF8 private unguarded                         /* JSON begins with an ASCII character: its zero bytes tell the encoding */
  use strict arg d
  if \self~kindOf(d~v, "NSData") then return d
  b = d~v~data~string; h = b~left(4, "01"x); z = "00"x; e = 0
  select
    when h == "fffe0000"x | h == "0000feff"x then e = 2348810496
    when h~left(2) == "fffe"x | h~left(2) == "feff"x then e = 10
    when h~left(3) == copies(z, 3) then e = 2550137088
    when h~right(3) == copies(z, 3) & b~length > 3 then e = 2617245952
    when h~left(1) == z then e = 2415919360
    when h~substr(2, 1) == z then e = 2483028224
    otherwise return d
  end
  s = self~ofEncoding(b, e); if s == .nil then return d; return self~dataOf(s)

/* ---- letters and their accents: what a character is made of, from Python's Unicode data; and the marks that stand on another ---- */
::constant madeOf "c0:41.300 c1:41.301 c2:41.302 c3:41.303 c4:41.308 c5:41.30a c7:43.327 c8:45.300 c9:45.301 ca:45.302 cb:45.308 cc:49.300 cd:49.301 ce:49.302 cf:49.308 d1:4e.303 d2:4f.300 d3:4f.301 d4:4f.302 d5:4f.303 d6:4f.308 d9:55.300 da:55.301 db:55.302 dc:55.308 dd:59.301 e0:61.300 e1:61.301 e2:61.302 e3:61.303 e4:61.308 e5:61.30a e7:63.327 e8:65.300 e9:65.301 ea:65.302 eb:65.308 ec:69.300 ed:69.301 ee:69.302 ef:69.308 f1:6e.303 f2:6f.300 f3:6f.301 f4:6f.302 f5:6f.303 f6:6f.308 f9:75.300 fa:75.301 fb:75.302 fc:75.308 fd:79.301 ff:79.308 100:41.304 101:61.304 102:41.306 103:61.306 104:41.328 105:61.328 106:43.301 107:63.301 108:43.302 109:63.302 10a:43.307 10b:63.307 10c:43.30c 10d:63.30c 10e:44.30c 10f:64.30c 112:45.304 113:65.304 114:45.306 115:65.306 116:45.307 117:65.307 118:45.328 119:65.328 11a:45.30c 11b:65.30c 11c:47.302 11d:67.302 11e:47.306 11f:67.306 120:47.307 121:67.307 122:47.327 123:67.327 124:48.302 125:68.302 128:49.303 129:69.303 12a:49.304 12b:69.304 12c:49.306 12d:69.306 12e:49.328 12f:69.328 130:49.307 134:4a.302 135:6a.302 136:4b.327 137:6b.327 139:4c.301 13a:6c.301 13b:4c.327 13c:6c.327 13d:4c.30c 13e:6c.30c 143:4e.301 144:6e.301 145:4e.327 146:6e.327 147:4e.30c 148:6e.30c 14c:4f.304 14d:6f.304 14e:4f.306 14f:6f.306 150:4f.30b 151:6f.30b 154:52.301 155:72.301 156:52.327 157:72.327 158:52.30c 159:72.30c 15a:53.301 15b:73.301 15c:53.302 15d:73.302 15e:53.327 15f:73.327 160:53.30c 161:73.30c 162:54.327 163:74.327 164:54.30c 165:74.30c 168:55.303 169:75.303 16a:55.304 16b:75.304 16c:55.306 16d:75.306 16e:55.30a 16f:75.30a 170:55.30b 171:75.30b 172:55.328 173:75.328 174:57.302 175:77.302 176:59.302 177:79.302 178:59.308 179:5a.301 17a:7a.301 17b:5a.307 17c:7a.307 17d:5a.30c 17e:7a.30c 1a0:4f.31b 1a1:6f.31b 1af:55.31b 1b0:75.31b 1cd:41.30c 1ce:61.30c 1cf:49.30c 1d0:69.30c 1d1:4f.30c 1d2:6f.30c 1d3:55.30c 1d4:75.30c 1d5:55.308.304 1d6:75.308.304 1d7:55.308.301 1d8:75.308.301 1d9:55.308.30c 1da:75.308.30c 1db:55.308.300 1dc:75.308.300 1de:41.308.304 1df:61.308.304 1e0:41.307.304 1e1:61.307.304 1e2:c6.304 1e3:e6.304 1e6:47.30c 1e7:67.30c 1e8:4b.30c 1e9:6b.30c 1ea:4f.328 1eb:6f.328 1ec:4f.328.304 1ed:6f.328.304 1ee:1b7.30c 1ef:292.30c 1f0:6a.30c 1f4:47.301 1f5:67.301 1f8:4e.300 1f9:6e.300 1fa:41.30a.301 1fb:61.30a.301 1fc:c6.301 1fd:e6.301 1fe:d8.301 1ff:f8.301 200:41.30f 201:61.30f 202:41.311 203:61.311 204:45.30f 205:65.30f 206:45.311 207:65.311 208:49.30f 209:69.30f 20a:49.311 20b:69.311 20c:4f.30f 20d:6f.30f 20e:4f.311 20f:6f.311 210:52.30f 211:72.30f 212:52.311 213:72.311 214:55.30f 215:75.30f 216:55.311 217:75.311 218:53.326 219:73.326 21a:54.326 21b:74.326 21e:48.30c 21f:68.30c 226:41.307 227:61.307 228:45.327 229:65.327 22a:4f.308.304 22b:6f.308.304 22c:4f.303.304 22d:6f.303.304 22e:4f.307 22f:6f.307 230:4f.307.304 231:6f.307.304 232:59.304 233:79.304 340:300 341:301 343:313 344:308.301 374:2b9 37e:3b 385:a8.301 386:391.301 387:b7 388:395.301 389:397.301 38a:399.301 38c:39f.301 38e:3a5.301 38f:3a9.301 390:3b9.308.301 3aa:399.308 3ab:3a5.308 3ac:3b1.301 3ad:3b5.301 3ae:3b7.301 3af:3b9.301 3b0:3c5.308.301 3ca:3b9.308 3cb:3c5.308 3cc:3bf.301 3cd:3c5.301 3ce:3c9.301 3d3:3d2.301 3d4:3d2.308 400:415.300 401:415.308 403:413.301 407:406.308 40c:41a.301 40d:418.300 40e:423.306 419:418.306 439:438.306 450:435.300 451:435.308 453:433.301 457:456.308 45c:43a.301 45d:438.300 45e:443.306 476:474.30f 477:475.30f 4c1:416.306 4c2:436.306 4d0:410.306 4d1:430.306 4d2:410.308 4d3:430.308 4d6:415.306 4d7:435.306 4da:4d8.308 4db:4d9.308 4dc:416.308 4dd:436.308 4de:417.308 4df:437.308 4e2:418.304 4e3:438.304 4e4:418.308 4e5:438.308 4e6:41e.308 4e7:43e.308 4ea:4e8.308 4eb:4e9.308 4ec:42d.308 4ed:44d.308 4ee:423.304 4ef:443.304 4f0:423.308 4f1:443.308 4f2:423.30b 4f3:443.30b 4f4:427.308 4f5:447.308 4f8:42b.308 4f9:44b.308 622:627.653 623:627.654 624:648.654 625:627.655 626:64a.654 6c0:6d5.654 6c2:6c1.654 6d3:6d2.654 929:928.93c 931:930.93c 934:933.93c 958:915.93c 959:916.93c 95a:917.93c 95b:91c.93c 95c:921.93c 95d:922.93c 95e:92b.93c 95f:92f.93c 9cb:9c7.9be 9cc:9c7.9d7 9dc:9a1.9bc 9dd:9a2.9bc 9df:9af.9bc a33:a32.a3c a36:a38.a3c a59:a16.a3c a5a:a17.a3c a5b:a1c.a3c a5e:a2b.a3c b48:b47.b56 b4b:b47.b3e b4c:b47.b57 b5c:b21.b3c b5d:b22.b3c b94:b92.bd7 bca:bc6.bbe bcb:bc7.bbe bcc:bc6.bd7 c48:c46.c56 cc0:cbf.cd5 cc7:cc6.cd5 cc8:cc6.cd6 cca:cc6.cc2 ccb:cc6.cc2.cd5 d4a:d46.d3e d4b:d47.d3e d4c:d46.d57 dda:dd9.dca ddc:dd9.dcf ddd:dd9.dcf.dca dde:dd9.ddf f43:f42.fb7 f4d:f4c.fb7 f52:f51.fb7 f57:f56.fb7 f5c:f5b.fb7 f69:f40.fb5 f73:f71.f72 f75:f71.f74 f76:fb2.f80 f78:fb3.f80 f81:f71.f80 f93:f92.fb7 f9d:f9c.fb7 fa2:fa1.fb7 fa7:fa6.fb7 fac:fab.fb7 fb9:f90.fb5 1026:1025.102e 1b06:1b05.1b35 1b08:1b07.1b35 1b0a:1b09.1b35 1b0c:1b0b.1b35 1b0e:1b0d.1b35 1b12:1b11.1b35 1b3b:1b3a.1b35 1b3d:1b3c.1b35 1b40:1b3e.1b35 1b41:1b3f.1b35 1b43:1b42.1b35 1e00:41.325 1e01:61.325 1e02:42.307 1e03:62.307 1e04:42.323 1e05:62.323 1e06:42.331 1e07:62.331 1e08:43.327.301 1e09:63.327.301 1e0a:44.307 1e0b:64.307 1e0c:44.323 1e0d:64.323 1e0e:44.331 1e0f:64.331 1e10:44.327 1e11:64.327 1e12:44.32d 1e13:64.32d 1e14:45.304.300 1e15:65.304.300 1e16:45.304.301 1e17:65.304.301 1e18:45.32d 1e19:65.32d 1e1a:45.330 1e1b:65.330 1e1c:45.327.306 1e1d:65.327.306 1e1e:46.307 1e1f:66.307 1e20:47.304 1e21:67.304 1e22:48.307 1e23:68.307 1e24:48.323 1e25:68.323 1e26:48.308 1e27:68.308 1e28:48.327 1e29:68.327 1e2a:48.32e 1e2b:68.32e 1e2c:49.330 1e2d:69.330 1e2e:49.308.301 1e2f:69.308.301 1e30:4b.301 1e31:6b.301 1e32:4b.323 1e33:6b.323 1e34:4b.331 1e35:6b.331 1e36:4c.323 1e37:6c.323 1e38:4c.323.304 1e39:6c.323.304 1e3a:4c.331 1e3b:6c.331 1e3c:4c.32d 1e3d:6c.32d 1e3e:4d.301 1e3f:6d.301 1e40:4d.307 1e41:6d.307 1e42:4d.323 1e43:6d.323 1e44:4e.307 1e45:6e.307 1e46:4e.323 1e47:6e.323 1e48:4e.331 1e49:6e.331 1e4a:4e.32d 1e4b:6e.32d 1e4c:4f.303.301 1e4d:6f.303.301 1e4e:4f.303.308 1e4f:6f.303.308 1e50:4f.304.300 1e51:6f.304.300 1e52:4f.304.301 1e53:6f.304.301 1e54:50.301 1e55:70.301 1e56:50.307 1e57:70.307 1e58:52.307 1e59:72.307 1e5a:52.323 1e5b:72.323 1e5c:52.323.304 1e5d:72.323.304 1e5e:52.331 1e5f:72.331 1e60:53.307 1e61:73.307 1e62:53.323 1e63:73.323 1e64:53.301.307 1e65:73.301.307 1e66:53.30c.307 1e67:73.30c.307 1e68:53.323.307 1e69:73.323.307 1e6a:54.307 1e6b:74.307 1e6c:54.323 1e6d:74.323 1e6e:54.331 1e6f:74.331 1e70:54.32d 1e71:74.32d 1e72:55.324 1e73:75.324 1e74:55.330 1e75:75.330 1e76:55.32d 1e77:75.32d 1e78:55.303.301 1e79:75.303.301 1e7a:55.304.308 1e7b:75.304.308 1e7c:56.303 1e7d:76.303 1e7e:56.323 1e7f:76.323 1e80:57.300 1e81:77.300 1e82:57.301 1e83:77.301 1e84:57.308 1e85:77.308 1e86:57.307 1e87:77.307 1e88:57.323 1e89:77.323 1e8a:58.307 1e8b:78.307 1e8c:58.308 1e8d:78.308 1e8e:59.307 1e8f:79.307 1e90:5a.302 1e91:7a.302 1e92:5a.323 1e93:7a.323 1e94:5a.331 1e95:7a.331 1e96:68.331 1e97:74.308 1e98:77.30a 1e99:79.30a 1e9b:17f.307 1ea0:41.323 1ea1:61.323 1ea2:41.309 1ea3:61.309 1ea4:41.302.301 1ea5:61.302.301 1ea6:41.302.300 1ea7:61.302.300 1ea8:41.302.309 1ea9:61.302.309 1eaa:41.302.303 1eab:61.302.303 1eac:41.323.302 1ead:61.323.302 1eae:41.306.301 1eaf:61.306.301 1eb0:41.306.300 1eb1:61.306.300 1eb2:41.306.309 1eb3:61.306.309 1eb4:41.306.303 1eb5:61.306.303 1eb6:41.323.306 1eb7:61.323.306 1eb8:45.323 1eb9:65.323 1eba:45.309 1ebb:65.309 1ebc:45.303 1ebd:65.303 1ebe:45.302.301 1ebf:65.302.301 1ec0:45.302.300 1ec1:65.302.300 1ec2:45.302.309 1ec3:65.302.309 1ec4:45.302.303 1ec5:65.302.303 1ec6:45.323.302 1ec7:65.323.302 1ec8:49.309 1ec9:69.309 1eca:49.323 1ecb:69.323 1ecc:4f.323 1ecd:6f.323 1ece:4f.309 1ecf:6f.309 1ed0:4f.302.301 1ed1:6f.302.301 1ed2:4f.302.300 1ed3:6f.302.300 1ed4:4f.302.309 1ed5:6f.302.309 1ed6:4f.302.303 1ed7:6f.302.303 1ed8:4f.323.302 1ed9:6f.323.302 1eda:4f.31b.301 1edb:6f.31b.301 1edc:4f.31b.300 1edd:6f.31b.300 1ede:4f.31b.309 1edf:6f.31b.309 1ee0:4f.31b.303 1ee1:6f.31b.303 1ee2:4f.31b.323 1ee3:6f.31b.323 1ee4:55.323 1ee5:75.323 1ee6:55.309 1ee7:75.309 1ee8:55.31b.301 1ee9:75.31b.301 1eea:55.31b.300 1eeb:75.31b.300 1eec:55.31b.309 1eed:75.31b.309 1eee:55.31b.303 1eef:75.31b.303 1ef0:55.31b.323 1ef1:75.31b.323 1ef2:59.300 1ef3:79.300 1ef4:59.323 1ef5:79.323 1ef6:59.309 1ef7:79.309 1ef8:59.303 1ef9:79.303 1f00:3b1.313 1f01:3b1.314 1f02:3b1.313.300 1f03:3b1.314.300 1f04:3b1.313.301 1f05:3b1.314.301 1f06:3b1.313.342 1f07:3b1.314.342 1f08:391.313 1f09:391.314 1f0a:391.313.300 1f0b:391.314.300 1f0c:391.313.301 1f0d:391.314.301 1f0e:391.313.342 1f0f:391.314.342 1f10:3b5.313 1f11:3b5.314 1f12:3b5.313.300 1f13:3b5.314.300 1f14:3b5.313.301 1f15:3b5.314.301 1f18:395.313 1f19:395.314 1f1a:395.313.300 1f1b:395.314.300 1f1c:395.313.301 1f1d:395.314.301 1f20:3b7.313 1f21:3b7.314 1f22:3b7.313.300 1f23:3b7.314.300 1f24:3b7.313.301 1f25:3b7.314.301 1f26:3b7.313.342 1f27:3b7.314.342 1f28:397.313 1f29:397.314 1f2a:397.313.300 1f2b:397.314.300 1f2c:397.313.301 1f2d:397.314.301 1f2e:397.313.342 1f2f:397.314.342 1f30:3b9.313 1f31:3b9.314 1f32:3b9.313.300 1f33:3b9.314.300 1f34:3b9.313.301 1f35:3b9.314.301 1f36:3b9.313.342 1f37:3b9.314.342 1f38:399.313 1f39:399.314 1f3a:399.313.300 1f3b:399.314.300 1f3c:399.313.301 1f3d:399.314.301 1f3e:399.313.342 1f3f:399.314.342 1f40:3bf.313 1f41:3bf.314 1f42:3bf.313.300 1f43:3bf.314.300 1f44:3bf.313.301 1f45:3bf.314.301 1f48:39f.313 1f49:39f.314 1f4a:39f.313.300 1f4b:39f.314.300 1f4c:39f.313.301 1f4d:39f.314.301 1f50:3c5.313 1f51:3c5.314 1f52:3c5.313.300 1f53:3c5.314.300 1f54:3c5.313.301 1f55:3c5.314.301 1f56:3c5.313.342 1f57:3c5.314.342 1f59:3a5.314 1f5b:3a5.314.300 1f5d:3a5.314.301 1f5f:3a5.314.342 1f60:3c9.313 1f61:3c9.314 1f62:3c9.313.300 1f63:3c9.314.300 1f64:3c9.313.301 1f65:3c9.314.301 1f66:3c9.313.342 1f67:3c9.314.342 1f68:3a9.313 1f69:3a9.314 1f6a:3a9.313.300 1f6b:3a9.314.300 1f6c:3a9.313.301 1f6d:3a9.314.301 1f6e:3a9.313.342 1f6f:3a9.314.342 1f70:3b1.300 1f71:3b1.301 1f72:3b5.300 1f73:3b5.301 1f74:3b7.300 1f75:3b7.301 1f76:3b9.300 1f77:3b9.301 1f78:3bf.300 1f79:3bf.301 1f7a:3c5.300 1f7b:3c5.301 1f7c:3c9.300 1f7d:3c9.301 1f80:3b1.313.345 1f81:3b1.314.345 1f82:3b1.313.300.345 1f83:3b1.314.300.345 1f84:3b1.313.301.345 1f85:3b1.314.301.345 1f86:3b1.313.342.345 1f87:3b1.314.342.345 1f88:391.313.345 1f89:391.314.345 1f8a:391.313.300.345 1f8b:391.314.300.345 1f8c:391.313.301.345 1f8d:391.314.301.345 1f8e:391.313.342.345 1f8f:391.314.342.345 1f90:3b7.313.345 1f91:3b7.314.345 1f92:3b7.313.300.345 1f93:3b7.314.300.345 1f94:3b7.313.301.345 1f95:3b7.314.301.345 1f96:3b7.313.342.345 1f97:3b7.314.342.345 1f98:397.313.345 1f99:397.314.345 1f9a:397.313.300.345 1f9b:397.314.300.345 1f9c:397.313.301.345 1f9d:397.314.301.345 1f9e:397.313.342.345 1f9f:397.314.342.345 1fa0:3c9.313.345 1fa1:3c9.314.345 1fa2:3c9.313.300.345 1fa3:3c9.314.300.345 1fa4:3c9.313.301.345 1fa5:3c9.314.301.345 1fa6:3c9.313.342.345 1fa7:3c9.314.342.345 1fa8:3a9.313.345 1fa9:3a9.314.345 1faa:3a9.313.300.345 1fab:3a9.314.300.345 1fac:3a9.313.301.345 1fad:3a9.314.301.345 1fae:3a9.313.342.345 1faf:3a9.314.342.345 1fb0:3b1.306 1fb1:3b1.304 1fb2:3b1.300.345 1fb3:3b1.345 1fb4:3b1.301.345 1fb6:3b1.342 1fb7:3b1.342.345 1fb8:391.306 1fb9:391.304 1fba:391.300 1fbb:391.301 1fbc:391.345 1fbe:3b9 1fc1:a8.342 1fc2:3b7.300.345 1fc3:3b7.345 1fc4:3b7.301.345 1fc6:3b7.342 1fc7:3b7.342.345 1fc8:395.300 1fc9:395.301 1fca:397.300 1fcb:397.301 1fcc:397.345 1fcd:1fbf.300 1fce:1fbf.301 1fcf:1fbf.342 1fd0:3b9.306 1fd1:3b9.304 1fd2:3b9.308.300 1fd3:3b9.308.301 1fd6:3b9.342 1fd7:3b9.308.342 1fd8:399.306 1fd9:399.304 1fda:399.300 1fdb:399.301 1fdd:1ffe.300 1fde:1ffe.301 1fdf:1ffe.342 1fe0:3c5.306 1fe1:3c5.304 1fe2:3c5.308.300 1fe3:3c5.308.301 1fe4:3c1.313 1fe5:3c1.314 1fe6:3c5.342 1fe7:3c5.308.342 1fe8:3a5.306 1fe9:3a5.304 1fea:3a5.300 1feb:3a5.301 1fec:3a1.314 1fed:a8.300 1fee:a8.301 1fef:60 1ff2:3c9.300.345 1ff3:3c9.345 1ff4:3c9.301.345 1ff6:3c9.342 1ff7:3c9.342.345 1ff8:39f.300 1ff9:39f.301 1ffa:3a9.300 1ffb:3a9.301 1ffc:3a9.345 1ffd:b4 2000:2002 2001:2003 2126:3a9 212a:4b 212b:41.30a 219a:2190.338 219b:2192.338 21ae:2194.338 21cd:21d0.338 21ce:21d4.338 21cf:21d2.338 2204:2203.338 2209:2208.338 220c:220b.338 2224:2223.338 2226:2225.338 2241:223c.338 2244:2243.338 2247:2245.338 2249:2248.338 2260:3d.338 2262:2261.338 226d:224d.338 226e:3c.338 226f:3e.338 2270:2264.338 2271:2265.338 2274:2272.338 2275:2273.338 2278:2276.338 2279:2277.338 2280:227a.338 2281:227b.338 2284:2282.338 2285:2283.338 2288:2286.338 2289:2287.338 22ac:22a2.338 22ad:22a8.338 22ae:22a9.338 22af:22ab.338 22e0:227c.338 22e1:227d.338 22e2:2291.338 22e3:2292.338 22ea:22b2.338 22eb:22b3.338 22ec:22b4.338 22ed:22b5.338 2329:3008 232a:3009 2adc:2add.338"
::constant marksAt "768.112 1155.7 1425.45 1471.1 1473.2 1476.2 1479.1 1552.11 1611.21 1648.1 1750.7 1759.6 1767.2 1770.4 1809.1 1840.27 1958.11 2027.9 2045.1 2070.4 2075.9 2085.3 2089.5 2137.3 2200.8 2250.24 2275.33 2362.3 2366.18 2385.7 2402.2 2433.3 2492.1 2494.7 2503.2 2507.3 2519.1 2530.2 2558.1 2561.3 2620.1 2622.5 2631.2 2635.3 2641.1 2672.2 2677.1 2689.3 2748.1 2750.8 2759.3 2763.3 2786.2 2810.6 2817.3 2876.1 2878.7 2887.2 2891.3 2901.3 2914.2 2946.1 3006.5 3014.3 3018.4 3031.1 3072.5 3132.1 3134.7 3142.3 3146.4 3157.2 3170.2 3201.3 3260.1 3262.7 3270.3 3274.4 3285.2 3298.2 3315.1 3328.4 3387.2 3390.7 3398.3 3402.4 3415.1 3426.2 3457.3 3530.1 3535.6 3542.1 3544.8 3570.2 3633.1 3636.7 3655.8 3761.1 3764.9 3784.7 3864.2 3893.1 3895.1 3897.1 3902.2 3953.20 3974.2 3981.11 3993.36 4038.1 4139.20 4182.4 4190.3 4194.3 4199.7 4209.4 4226.12 4239.1 4250.4 4957.3 5906.4 5938.3 5970.2 6002.2 6068.32 6109.1 6155.3 6159.1 6277.2 6313.1 6432.12 6448.12 6679.5 6741.10 6752.29 6783.1 6832.31 6912.5 6964.17 7019.9 7040.3 7073.13 7142.14 7204.20 7376.3 7380.21 7405.1 7412.1 7415.3 7616.64 8400.33 11503.3 11647.1 11744.32 12330.6 12441.2 42607.4 42612.10 42654.2 42736.2 43010.1 43014.1 43019.1 43043.5 43052.1 43136.2 43188.18 43232.18 43263.1 43302.8 43335.13 43392.4 43443.14 43493.1 43561.14 43587.1 43596.2 43643.3 43696.1 43698.3 43703.2 43710.2 43713.1 43755.5 43765.2 44003.8 44012.2 64286.1 65024.16 65056.16"
::method parted private unguarded                         /* units of a text, each taken apart */
  expose apart marks
  use strict arg l
  if \var("apart") then do; apart = .directory~new; do w over self~madeOf~makeArray(" "); parse var w a ":" b; b = b~makeArray("."); do i = 1 to b~items; b[i] = b[i]~x2d; end; apart[a~x2d] = b; end; end
  r = .array~new
  do u over l
    if u < 192 then r~append(u); else if apart~hasIndex(u) then r~appendAll(apart[u])
    else if u >= 44032 & u <= 55203 then do; k = u - 44032; r~append(4352 + k % 588); r~append(4449 + k // 588 % 28); if k // 28 > 0 then r~append(4519 + k // 28); end
    else r~append(u)
  end
  return r
::method isMark private unguarded
  expose marks
  use strict arg u
  if u < 768 then return .false
  if \var("marks") then do; marks = .array~new; do w over self~marksAt~makeArray(" "); parse var w a "." n; marks~append(.array~of(a + 0, a + n - 1)); end; end
  a = 1; b = marks~items; do while a <= b; m = (a + b) % 2; if u < marks[m][1] then b = m - 1; else if u > marks[m][2] then a = m + 1; else return .true; end
  return .false
::method unitsIn private unguarded                        /* of a text that may stand in the bytes of the book */
  use strict arg s
  if \self~coding then return self~unitsOf(s); l = .array~new; do i = 1 to s~length; l~append(self~unitOf(s~subchar(i))); end; return l
::method likened private unguarded                        /* units made ready for a comparison: 1 case, 128 accents, 256 width */
  use strict arg l, opt
  r = .array~new
  do u over l
    if opt % 256 // 2 = 1 & u >= 65281 & u <= 65374 then u = u - 65248; if opt // 2 = 1 then u = self~lower1(u)
    if opt % 128 // 2 = 1 then if self~isMark(u) then iterate; r~append(u)
  end
  return r
::method lumps private unguarded                          /* what a reader sees as one: its key, where, how long; literally: each unit */
  use strict arg l, opt
  r = .array~new; i = 1; n = l~items; whole = opt % 2 // 2 = 1
  do while i <= n
    j = i + 1; if \whole then do; if l[i] >= 55296 & l[i] < 56320 & j <= n then j = j + 1; do while j <= n; if \self~isMark(l[j]) then leave; j = j + 1; end; end
    k = l~section(i, j - i); if \whole | opt % 128 // 2 = 1 then k = self~parted(k); k = self~likened(k, opt); r~append(.array~of(k~toString("L", "."), i - 1, j - i)); i = j
  end
  return r
::method seek unguarded
  use strict arg s, f, opt, l, n
  if opt % 1024 // 2 = 1 then do
    r = self~seek:super(s, f, opt, l, n); if opt % 8 // 2 = 1 & r[1] \= l then return .array~of(-1, 0); return r
  end
  if (self~ascii(s) & self~ascii(f)) | f == "" then return self~seek:super(s, f, opt, l, n)
  h = self~lumps(self~unitsIn(s)~section(l + 1, n), opt); k = self~lumps(self~unitsIn(f), opt); m = k~items; last = h~items - m + 1; if last < 1 then return .array~of(-1, 0)
  i1 = 1; i2 = last; step = 1; if opt % 4 // 2 = 1 then do; i1 = last; i2 = 1; step = -1; end; if opt % 8 // 2 = 1 then i2 = i1
  do i = i1 to i2 by step
    do j = 1 to m; if h[i + j - 1][1] \== k[j][1] then iterate i; end
    e = h[i + m - 1]; return .array~of(l + h[i][2], e[2] + e[3] - h[i][2])
  end
  return .array~of(-1, 0)
::method replaced unguarded
  use strict arg o, args
  opt = self~convert(args[3], "ulong"); if opt % 1024 // 2 = 1 then do; if opt % 8 // 2 = 0 then return self~replaced:super(o, args)
    s = self~plainText(o~data~string); r = self~rangeIn(args[4], s~length, "-[__NSCFString replaceOccurrencesOfString:withString:options:range:]"); p = self~seek(s, self~needText(args, 1, "replaceOccurrences.."), opt, r[1], r[2])
    if p[1] < 0 then return .array~of(s, 0); return self~replaced:super(o, .array~of(args[1], args[2], .OcV~new("ulong", opt - 8), self~range2(p[1], p[2])))      /* held to the beginning: that one alone */
  end
  s = self~plainText(o~data~string); f = self~needText(args, 1, "replaceOccurrences.."); t = self~needText(args, 2, "replaceOccurrences..")
  r = self~rangeIn(args[4], s~length, "-[__NSCFString replaceOccurrencesOfString:withString:options:range:]"); a = r[1]; e = a + r[2]; hits = .array~new
  if f \== "" then do forever
    p = self~seek(s, f, opt, a, e - a); if p[1] < 0 | p[2] = 0 then leave
    if opt % 4 // 2 = 1 then do; hits~insert(p, .nil); e = p[1]; end; else do; hits~append(p); a = p[1] + p[2]; end
  end
  out = ""; at = 0; do p over hits; out = out || s~substr(at + 1, p[1] - at) || t; at = p[1] + p[2]; end
  return .array~of(out || s~substr(at + 1), hits~items)
::method placedAlike private unguarded                    /* which of two texts comes first, by the options of a search */
  use strict arg a, b, opt
  if a == b then return 0; x = a; y = b
  if self~ascii(a) & self~ascii(b) then do; if opt // 2 = 1 then do; x = x~lower; y = y~lower; end; end
  else do
    p = self~pointsOf(a); q = self~pointsOf(b); if opt % 2 // 2 = 0 | opt % 128 // 2 = 1 then do; p = self~parted(p); q = self~parted(q); end
    x = ""; do u over self~likened(p, opt); x = x || self~utf8(u); end; y = ""; do u over self~likened(q, opt); y = y || self~utf8(u); end
  end
  if opt % 64 // 2 = 1 then c = self~natural(x, y); else c = x~compareTo(y)
  if c = 0 & opt % 512 // 2 = 1 then c = a~compareTo(b); return c
::method cutUp private unguarded                          /* the pieces of a range: start and length, and where what follows it ends */
  use strict arg s, l, n, kind
  e = l + n; r = .array~new; u = self~unitsIn(s)
  select case kind
    when 0, 1 then do
      i = l
      do while i < e
        j = i; do while j < e; if self~lineEnd(u[j + 1], kind = 1) then leave; j = j + 1; end
        k = j; if k < e then do; k = k + 1; if u[j + 1] = 13 & k < e then if u[k + 1] = 10 then k = k + 1; end; r~append(.array~of(i, j - i, k)); i = k
      end
    end
    when 4 then do
      self~note("SENTENCES", "where a sentence ends is a guess: here after . ? ! and what closes them, before a blank or a line's end, unless a small letter follows"); i = l
      do while i < e
        j = i; do while j < e
          c = u[j + 1]; j = j + 1; if self~lineEnd(c, .true) then leave; if wordpos(c, "46 33 63 8230") = 0 then iterate
          do while j < e; if wordpos(u[j + 1], "46 33 63 34 39 41 93 8217 8221 187") = 0 then leave; j = j + 1; end
          if j < e then if wordpos(u[j + 1], "32 9 160") = 0 & \self~lineEnd(u[j + 1], .true) then iterate
          k = j; do while k < e; if wordpos(u[k + 1], "32 9 160") = 0 then leave; k = k + 1; end
          if k < e then if self~lineEnd(u[k + 1], .true) then do; j = k + 1; if u[k + 1] = 13 & j < e then if u[j + 1] = 10 then j = j + 1; leave; end
          if k < e then if self~isLetter(u[k + 1]) & self~upper1(u[k + 1]) \= u[k + 1] then iterate; j = k; leave
        end
        r~append(.array~of(i, j - i, j)); i = j
      end
    end
    when 2, 3 then do
      p = self~pieces(s, l, n, kind); do i = 1 to p~items; k = e; if i < p~items then k = p[i + 1][1]; r~append(.array~of(p[i][1], p[i][2], k)); end
    end
    otherwise self~refuse("NOT_HERE", "enumerateSubstrings by" kind)
  end
  return r
::method runnable unguarded                               /* a timer waits for the run loop to run in one of its modes */
  use strict arg t
  if \self~runnable:super(t) then return .false; d = t~block; if \d~isA(.OcObject) then return .true; d = d~data; if \d~isA(.directory) then return .true
  if d["work"] == "timer" then d = d["a"]~data; else if d["work"] \== "perform" | \d~hasIndex("modes") then return .true
  m = .array~of(self~usualMode); if d~hasIndex("modes") then m = d["modes"]
  return self~servedNow(m)
::method servedNow unguarded
  use strict arg m
  now = self~modeNow; if m~hasItem(now) then return .true; return m~hasItem("kCFRunLoopCommonModes") & wordpos(now, self~usualMode "NSEventTrackingRunLoopMode NSModalPanelRunLoopMode UITrackingRunLoopMode") > 0
::constant usualMode "kCFRunLoopDefaultMode"
::method modeNow private unguarded
  expose mode
  if var("mode") then return mode; return self~usualMode
::method inMode private unguarded
  expose mode
  use strict arg m
  mode = m
::method wrapped private unguarded                        /* a date with one unit gone round within the next larger one */
  use strict arg z, at, k, n
  numeric digits 40; t = self~wall(z, at); y = t[1]; m = t[2]; d = t[3]; h = t[4]; i = t[5]; s = t[6]; part = at - at~trunc; if part < 0 then part = part + 1
  mod = .context~package~findRoutine("roundIn")
  select case k
    when "year" then y = y + n
    when "month" then m = mod~call(m - 1 + n, 12) + 1
    when "day" then d = mod~call(d - 1 + n, self~daysTo(y, m + 1, 1) - self~daysTo(y, m, 1)) + 1
    when "hour" then h = mod~call(h + n, 24)
    when "minute" then i = mod~call(i + n, 60)
    when "second" then s = mod~call(s~trunc + n, 60)
    otherwise self~refuse("NOT_HERE", "NSCalendarWrapComponents with" k)
  end
  d = min(d, self~daysTo(y, m + 1, 1) - self~daysTo(y, m, 1)); return self~timeOf(z, self~daysTo(y, m, d) * 86400 + h * 3600 + i * 60 + s~trunc) + part
::method englishHere private unguarded                    /* capitals follow other rules in Turkish, Azeri and Lithuanian */
  use strict arg l
  if self~kindOf(l~v, "NSLocale") then do; i = self~text(self~send(l, "localeIdentifier", .array~new)~v)~left(2); if wordpos(i, "tr az lt") > 0 then self~refuse("NOT_HERE", "capitals and small letters by the rules of the language" i); end
::method upward private unguarded
  use strict arg l
  return l~sortWith(.OcByPlace~new)
::method joined2 private unguarded                        /* a letter and its accents as one character, where there is one */
  expose one
  use strict arg s
  if self~ascii(s) then return s
  if \var("one") then do; one = .directory~new; do w over self~madeOf~makeArray(" "); parse var w a ":" b; b = b~makeArray("."); if b~items = 1 then iterate; e = b~lastItem; b~delete(b~items); k = b~toString("L", "."); one[k "." e] = a~x2d; end; end
  l = self~parted(self~pointsOf(s)); r = ""; i = 1
  do while i <= l~items
    k = l[i]~d2x~lower; u = l[i]; j = i + 1; kept = .array~new
    do while j <= l~items; if \self~isMark(l[j]) then leave; e = l[j]~d2x~lower; if kept~items = 0 & one~hasIndex(k "." e) then do; u = one[k "." e]; k = k || "." || e; end; else kept~append(l[j]); j = j + 1; end
    if u >= 4352 & u <= 4370 & j <= l~items then if l[j] >= 4449 & l[j] <= 4469 then do; u = 44032 + (u - 4352) * 588 + (l[j] - 4449) * 28; j = j + 1; if j <= l~items then if l[j] > 4519 & l[j] <= 4546 then do; u = u + l[j] - 4519; j = j + 1; end; end
    r = r || self~utf8(u); do x over kept; r = r || self~utf8(x); end; i = j
  end
  return r
::method cutAndTold private unguarded                     /* as NSString.h has it: each character is in one enclosing range, the first one takes what stands before */
  use strict arg s, g, how, b
  l = self~cutUp(s, g[1], g[2], how // 256); stop = self~blockStop; from = g[1]; e = g[1] + g[2]
  do i = 1 to l~items; p = l[i]; p~append(from); from = p[3]; end; order = .array~new; do i = 1 to l~items; if how % 256 // 2 = 1 then order~insert(l[i], .nil); else order~append(l[i]); end
  do p over order
    t = .OcV~new("@NSString", .nil); if how % 512 // 2 = 0 then t = self~ns(s~substr(p[1] + 1, p[2]))
    self~callBlock(b, .array~of(t, self~range2(p[1], p[2]), self~range2(p[4], p[3] - p[4]), self~stopArg(stop))); if stop~v \= 0 then leave
  end
  return self~void
::method uncommented private unguarded                    /* a pattern without its blanks and comments: # to the end of the line, but for classes and after a backslash */
  use strict arg p
  r = ""; i = 1; deep = 0
  do while i <= p~length
    c = p~subchar(i); if c == "\" then do; r = r || p~substr(i, 2); i = i + 2; iterate; end
    if c == "[" then deep = deep + 1; if c == "]" & deep > 0 then deep = deep - 1
    if deep = 0 then do; if c == "#" then do; q = p~pos("0a"x, i); if q = 0 then leave; i = q + 1; iterate; end; if " "~pos(c) > 0 | (c >= "09"x & c <= "0d"x) then do; i = i + 1; iterate; end; end
    r = r || c; i = i + 1
  end
  return r~strip("T", "00"x)
::method modesOf private unguarded
  use strict arg l
  r = .array~new; if l~v \== .nil then do x over l~v~data; r~append(self~text(x)); end; return r
::method laterIn private unguarded                        /* performSelector.. in the modes named alone */
  use strict arg o, args, modes
  self~xi_nsobject_performSelector_withObject_afterDelay_(o, args); w = self~lastWork; if w \== .nil then w~data["modes"] = self~modesOf(modes); return self~void
::routine roundIn
  use arg a, n
  return ((a // n) + n) // n
::class OcByPlace mixinclass Comparator
::method compare unguarded
  use strict arg a, b
  return (a - b)~sign
