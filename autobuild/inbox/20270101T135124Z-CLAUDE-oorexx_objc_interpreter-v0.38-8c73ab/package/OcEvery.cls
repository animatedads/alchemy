/* OcEvery.cls -- what everyday programs use: input, malloc, C's text and
 *  mathematics here; the rest of Foundation in OcEveryNS.cls.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *  Input is a text given to the engine. Nothing here touches the machine.
 */
::requires "OcMore.cls"
::options digits 60

/* memory from malloc: it has no type until a pointer with one is made of it */
::class OcRaw public subclass OcPtr
::constant module_version "0.38"
::constant module_lastChanged "2026-12-29"
::attribute bytes get unguarded
::attribute line get unguarded
::attribute number get unguarded
::attribute plus unguarded             /* malloc(sizeof(struct s) + n) */
::attribute zeroed unguarded
::attribute run unguarded              /* its cells */
::attribute type unguarded
::attribute freed unguarded
::attribute from get unguarded
::method init unguarded
  expose bytes line number zeroed run type freed from plus
  use strict arg bytes, line, number, zeroed, from
  run = .nil; type = ""; freed = 0; plus = .false
  self~init:super(.array~new, 1)

::class OcEvery public subclass OcMore
::constant module_version "0.38"
::constant module_lastChanged "2026-12-31"
::constant everyNames "NSMaxX NSMaxY NSMinX NSMinY NSMidX NSMidY NSWidth NSHeight CGRectGetMaxX CGRectGetMaxY CGRectGetMinX CGRectGetMinY CGRectGetMidX CGRectGetMidY CGRectGetWidth CGRectGetHeight NSPointInRect CGRectContainsPoint CGRectInset NSInsetRect CGRectOffset NSOffsetRect NSEqualPoints NSEqualSizes NSEqualRects CGPointEqualToPoint CGSizeEqualToSize CGRectEqualToRect CGRectIntersectsRect NSIntersectsRect NSStringFromPoint NSStringFromSize NSStringFromRect NSStringFromCGPoint NSStringFromCGSize NSStringFromCGRect va_start va_end va_copy vprintf vfprintf vsnprintf vsprintf NSLogv fclose feof ferror clearerr ungetc fscanf fread fwrite rewind fseek ftell remove rename perror malloc calloc realloc free strdup memcpy memmove memcmp strncpy strncat strstr strrchr strcspn strspn strtok strtol strtoul strtod atof atol isalnum isupper islower ispunct isxdigit isprint scanf sscanf fgets getchar getc fgetc gets fprintf fputs fputc putc rand srand random srandom arc4random arc4random_uniform time clock qsort exit sin cos tan asin acos atan atan2 sinh cosh tanh exp log log10 log2 cbrt hypot fmax fmin trunc rint lround pow NSStringFromProtocol NSStringFromPoint NSStringFromSize NSEqualRanges NSLocationInRange NSUnionRange NSIntersectionRange NSTemporaryDirectory NSHomeDirectory fopen bsearch"
::constant everySizes "NSStringEnumerationReverse=256 NSStringEnumerationSubstringNotRequired=512 NSStringEnumerationLocalized=1024 EOF=-1 RAND_MAX=2147483647 EXIT_SUCCESS=0 EXIT_FAILURE=1 NSCaseInsensitiveSearch=1 NSLiteralSearch=2 NSBackwardsSearch=4 NSAnchoredSearch=8 NSNumericSearch=64 NSRegularExpressionSearch=1024 NSEnumerationConcurrent=1 NSEnumerationReverse=2 NSSortStable=16 NSStringEnumerationByLines=0 NSStringEnumerationByWords=3 NSStringEnumerationByComposedCharacterSequences=2 NSNumberFormatterNoStyle=0 NSNumberFormatterDecimalStyle=1 NSNumberFormatterCurrencyStyle=2 NSNumberFormatterPercentStyle=3 NSJSONWritingPrettyPrinted=1 NSJSONWritingSortedKeys=2 NSJSONWritingWithoutEscapingSlashes=8 NSJSONWritingFragmentsAllowed=4 NSJSONReadingFragmentsAllowed=4 NSMatchingReportProgress=1 NSMatchingReportCompletion=2 NSMatchingAnchored=4 NSMatchingWithTransparentBounds=8 NSMatchingWithoutAnchoringBounds=16 NSMatchingProgress=1 NSMatchingCompleted=2 NSMatchingHitEnd=4 NSMatchingRequiredEnd=8 NSMatchingInternalError=16 NSJSONReadingMutableContainers=1 NSJSONReadingMutableLeaves=2 NSJSONReadingAllowFragments=4 NSLengthFormatterUnitMillimeter=8 NSLengthFormatterUnitCentimeter=9 NSLengthFormatterUnitMeter=11 NSLengthFormatterUnitKilometer=14 NSLengthFormatterUnitInch=1281 NSLengthFormatterUnitFoot=1282 NSLengthFormatterUnitYard=1283 NSLengthFormatterUnitMile=1284 NSMassFormatterUnitGram=11 NSMassFormatterUnitKilogram=14 NSMassFormatterUnitOunce=1537 NSMassFormatterUnitPound=1538 NSMassFormatterUnitStone=1539 NSEnergyFormatterUnitJoule=11 NSEnergyFormatterUnitKilojoule=14 NSEnergyFormatterUnitCalorie=1793 NSEnergyFormatterUnitKilocalorie=1794 NSFormattingUnitStyleShort=1 NSFormattingUnitStyleMedium=2 NSFormattingUnitStyleLong=3 NSFormattingContextUnknown=0 NSFormattingContextDynamic=1 NSFormattingContextStandalone=2 NSFormattingContextListItem=3 NSFormattingContextBeginningOfSentence=4 NSFormattingContextMiddleOfSentence=5 NSMeasurementFormatterUnitOptionsProvidedUnit=1 NSMeasurementFormatterUnitOptionsNaturalScale=2 NSMeasurementFormatterUnitOptionsTemperatureWithoutUnit=4 NSPersonNameComponentsFormatterStyleDefault=0 NSPersonNameComponentsFormatterStyleShort=1 NSPersonNameComponentsFormatterStyleMedium=2 NSPersonNameComponentsFormatterStyleLong=3 NSPersonNameComponentsFormatterStyleAbbreviated=4 NSPersonNameComponentsFormatterPhonetic=2 NSRelativeDateTimeFormatterStyleNumeric=0 NSRelativeDateTimeFormatterStyleNamed=1 NSRelativeDateTimeFormatterUnitsStyleFull=0 NSRelativeDateTimeFormatterUnitsStyleSpellOut=1 NSRelativeDateTimeFormatterUnitsStyleShort=2 NSRelativeDateTimeFormatterUnitsStyleAbbreviated=3 NSRoundPlain=0 NSRoundDown=1 NSRoundUp=2 NSRoundBankers=3 NSCalculationNoError=0 NSCalculationLossOfPrecision=1 NSCalculationUnderflow=2 NSCalculationOverflow=3 NSCalculationDivideByZero=4 NSDecimalNoScale=32767 NSDecimalMaxSize=8 NSActivityAutomaticTerminationDisabled=32768 NSActivityBackground=255 NSActivityIdleDisplaySleepDisabled=1099511627776 NSActivityIdleSystemSleepDisabled=1048576 NSActivityLatencyCritical=1095216660480 NSActivitySuddenTerminationDisabled=16384 NSActivityUserInitiated=16777215 NSActivityUserInitiatedAllowingIdleSystemSleep=15728639 NSAlignAllEdgesInward=15 NSAlignAllEdgesNearest=983040 NSAlignAllEdgesOutward=3840 NSAlignHeightInward=32 NSAlignHeightNearest=2097152 NSAlignHeightOutward=8192 NSAlignMaxXInward=4 NSAlignMaxXNearest=262144 NSAlignMaxXOutward=1024 NSAlignMaxYInward=8 NSAlignMaxYNearest=524288 NSAlignMaxYOutward=2048 NSAlignMinXInward=1 NSAlignMinXNearest=65536 NSAlignMinXOutward=256 NSAlignMinYInward=2 NSAlignMinYNearest=131072 NSAlignMinYOutward=512 NSAlignRectFlipped=-9223372036854775808 NSAlignWidthInward=16 NSAlignWidthNearest=1048576 NSAlignWidthOutward=4096 NSApplicationScriptsDirectory=23 NSBundleErrorMaximum=5119 NSBundleErrorMinimum=4992 NSBundleExecutableArchitectureI386=7 NSBundleExecutableArchitecturePPC=18 NSBundleExecutableArchitecturePPC64=16777234 NSBundleExecutableArchitectureX86_64=16777223 NSCalendarCalendarUnit=1048576 NSCoderErrorMaximum=4991 NSCoderErrorMinimum=4864 NSCoderInvalidValueError=4866 NSCoderReadCorruptError=4864 NSCoderValueNotFoundError=4865 NSDOICortugueseStringEncoding=2147484693 NSDataReadingMappedAlways=8 NSDataReadingMappedIfSafe=1 NSDataReadingUncached=2 NSDateComponentsFormatterUnitsStyleAbbreviated=1 NSDateComponentsFormatterUnitsStyleBrief=5 NSDateComponentsFormatterUnitsStyleFull=3 NSDateComponentsFormatterUnitsStylePositional=0 NSDateComponentsFormatterUnitsStyleShort=2 NSDateComponentsFormatterUnitsStyleSpellOut=4 NSDateComponentsFormatterZeroFormattingBehaviorDefault=1 NSDateComponentsFormatterZeroFormattingBehaviorDropAll=14 NSDateComponentsFormatterZeroFormattingBehaviorDropLeading=2 NSDateComponentsFormatterZeroFormattingBehaviorDropMiddle=4 NSDateComponentsFormatterZeroFormattingBehaviorDropTrailing=8 NSDateComponentsFormatterZeroFormattingBehaviorNone=0 NSDateComponentsFormatterZeroFormattingBehaviorPad=65536 NSDateFormatterBehavior10_0=1000 NSDateFormatterBehavior10_4=1040 NSDateFormatterBehaviorDefault=0 NSDateIntervalFormatterFullStyle=4 NSDateIntervalFormatterLongStyle=3 NSDateIntervalFormatterMediumStyle=2 NSDateIntervalFormatterNoStyle=0 NSDateIntervalFormatterShortStyle=1 NSExecutableArchitectureMismatchError=3585 NSExecutableErrorMaximum=3839 NSExecutableErrorMinimum=3584 NSExecutableLinkError=3588 NSExecutableLoadError=3587 NSExecutableNotLoadableError=3584 NSExecutableRuntimeMismatchError=3586 NSFeatureUnsupportedError=3328 NSFileErrorMaximum=1023 NSFileErrorMinimum=0 NSFileLockingError=255 NSFileReadInapplicableStringEncodingError=261 NSFileReadInvalidFileNameError=258 NSFileReadNoPermissionError=257 NSFileReadTooLargeError=263 NSFileReadUnknownStringEncodingError=264 NSFileReadUnsupportedSchemeError=262 NSFileWriteFileExistsError=516 NSFileWriteInapplicableStringEncodingError=517 NSFileWriteInvalidFileNameError=514 NSFileWriteOutOfSpaceError=640 NSFileWriteUnsupportedSchemeError=518 NSFileWriteVolumeReadOnlyError=642 NSFormattingErrorMaximum=2559 NSFormattingErrorMinimum=2048 NSHTTPCookieAcceptPolicyAlways=0 NSHTTPCookieAcceptPolicyNever=1 NSHTTPCookieAcceptPolicyOnlyFromMainDocumentDomain=2 NSHashTableCopyIn=65536 NSHashTableZeroingWeakMemory=1 NSISO8601DateFormatWithColonSeparatorInTime=512 NSISO8601DateFormatWithColonSeparatorInTimeZone=1024 NSISO8601DateFormatWithDashSeparatorInDate=256 NSISO8601DateFormatWithDay=16 NSISO8601DateFormatWithFractionalSeconds=2048 NSISO8601DateFormatWithFullDate=275 NSISO8601DateFormatWithFullTime=1632 NSISO8601DateFormatWithMonth=2 NSISO8601DateFormatWithSpaceBetweenDateAndTime=128 NSISO8601DateFormatWithTime=32 NSISO8601DateFormatWithTimeZone=64 NSISO8601DateFormatWithWeekOfYear=4 NSISO8601DateFormatWithYear=1 NSISOArabicStringEncoding=2147484166 NSISOCyrillicStringEncoding=2147484165 NSISOGreekStringEncoding=2147484167 NSISOHebrewStringEncoding=2147484168 NSISOLatin10StringEncoding=2147484176 NSISOThaiStringEncoding=2147484171 NSInputMethodsDirectory=16 NSLocaleLanguageDirectionBottomToTop=4 NSLocaleLanguageDirectionLeftToRight=1 NSLocaleLanguageDirectionRightToLeft=2 NSLocaleLanguageDirectionTopToBottom=3 NSLocaleLanguageDirectionUnknown=0 NSMapTableZeroingWeakMemory=1 NSMappedRead=1 NSNotificationSuspensionBehaviorCoalesce=2 NSNotificationSuspensionBehaviorDeliverImmediately=4 NSNotificationSuspensionBehaviorDrop=1 NSNotificationSuspensionBehaviorHold=3 NSPointerFunctionsCStringPersonality=768 NSPointerFunctionsIntegerPersonality=1280 NSPointerFunctionsMachVirtualMemory=4 NSPointerFunctionsMallocMemory=3 NSPointerFunctionsOpaqueMemory=2 NSPointerFunctionsOpaquePersonality=256 NSPointerFunctionsStructPersonality=1024 NSPointerFunctionsZeroingWeakMemory=1 NSPreferencePanesDirectory=22 NSPrinterDescriptionDirectory=20 NSPropertyListErrorMaximum=4095 NSPropertyListErrorMinimum=3840 NSPropertyListReadStreamError=3842 NSPropertyListReadUnknownVersionError=3841 NSPropertyListWriteStreamError=3851 NSScannedOption=1 NSSharedPublicDirectory=21 NSSortConcurrent=1 NSStringEncodingConversionAllowLossy=1 NSStringEncodingConversionExternalRepresentation=2 NSStringEnumerationByCaretPositions=5 NSStringEnumerationByDeletionClusters=6 NSStringEnumerationByParagraphs=1 NSStringEnumerationBySentences=4 NSTaskTerminationReasonExit=1 NSTaskTerminationReasonUncaughtSignal=2 NSTextCheckingAllCustomTypes=-4294967296 NSTextCheckingAllSystemTypes=4294967295 NSTextCheckingAllTypes=-1 NSTimeZoneCalendarUnit=2097152 NSTimeZoneNameStyleDaylightSaving=2 NSTimeZoneNameStyleShortDaylightSaving=3 NSTimeZoneNameStyleShortStandard=1 NSTimeZoneNameStyleStandard=0 NSURLBookmarkResolutionWithSecurityScope=1024 NSURLBookmarkResolutionWithoutMounting=512 NSURLBookmarkResolutionWithoutUI=256 NSURLCacheStorageAllowed=0 NSURLCacheStorageAllowedInMemoryOnly=1 NSURLCacheStorageNotAllowed=2 NSURLCredentialPersistenceForSession=1 NSURLCredentialPersistenceNone=0 NSURLCredentialPersistencePermanent=2 NSURLCredentialPersistenceSynchronizable=3 NSURLErrorBadServerResponse=-1011 NSURLErrorBadURL=-1000 NSURLErrorCallIsActive=-1019 NSURLErrorCancelled=-999 NSURLErrorCannotCloseFile=-3002 NSURLErrorCannotConnectToHost=-1004 NSURLErrorCannotCreateFile=-3000 NSURLErrorCannotDecodeContentData=-1016 NSURLErrorCannotDecodeRawData=-1015 NSURLErrorCannotFindHost=-1003 NSURLErrorCannotLoadFromNetwork=-2000 NSURLErrorCannotMoveFile=-3005 NSURLErrorCannotOpenFile=-3001 NSURLErrorCannotParseResponse=-1017 NSURLErrorCannotRemoveFile=-3004 NSURLErrorCannotWriteToFile=-3003 NSURLErrorClientCertificateRejected=-1205 NSURLErrorClientCertificateRequired=-1206 NSURLErrorDNSLookupFailed=-1006 NSURLErrorDataLengthExceedsMaximum=-1103 NSURLErrorDataNotAllowed=-1020 NSURLErrorDownloadDecodingFailedMidStream=-3006 NSURLErrorDownloadDecodingFailedToComplete=-3007 NSURLErrorFileDoesNotExist=-1100 NSURLErrorHTTPTooManyRedirects=-1007 NSURLErrorInternationalRoamingOff=-1018 NSURLErrorNetworkConnectionLost=-1005 NSURLErrorNoPermissionsToReadFile=-1102 NSURLErrorNotConnectedToInternet=-1009 NSURLErrorRedirectToNonExistentLocation=-1010 NSURLErrorRequestBodyStreamExhausted=-1021 NSURLErrorResourceUnavailable=-1008 NSURLErrorSecureConnectionFailed=-1200 NSURLErrorServerCertificateHasBadDate=-1201 NSURLErrorServerCertificateHasUnknownRoot=-1203 NSURLErrorServerCertificateNotYetValid=-1204 NSURLErrorServerCertificateUntrusted=-1202 NSURLErrorTimedOut=-1001 NSURLErrorUnknown=-1 NSURLErrorUnsupportedURL=-1002 NSURLErrorUserAuthenticationRequired=-1013 NSURLErrorUserCancelledAuthentication=-1012 NSURLErrorZeroByteResource=-1014 NSURLHandleLoadFailed=3 NSURLHandleLoadInProgress=2 NSURLHandleLoadSucceeded=1 NSURLHandleNotLoaded=0 NSURLNetworkServiceTypeBackground=3 NSURLNetworkServiceTypeCallSignaling=11 NSURLNetworkServiceTypeDefault=0 NSURLNetworkServiceTypeVideo=2 NSURLNetworkServiceTypeVoIP=1 NSURLNetworkServiceTypeVoice=4 NSURLSessionAuthChallengeCancelAuthenticationChallenge=2 NSURLSessionAuthChallengePerformDefaultHandling=1 NSURLSessionAuthChallengeRejectProtectionSpace=3 NSURLSessionAuthChallengeUseCredential=0 NSURLSessionResponseAllow=1 NSURLSessionResponseBecomeDownload=2 NSURLSessionResponseBecomeStream=3 NSURLSessionResponseCancel=0 NSURLSessionTaskStateCanceling=2 NSURLSessionTaskStateCompleted=3 NSURLSessionTaskStateRunning=0 NSURLSessionTaskStateSuspended=1 NSUTF16StringEncoding=10 NSUTF7IMAPStringEncoding=2147486224 NSUTF7StringEncoding=2214592768 NSUbiquitousFileErrorMaximum=4607 NSUbiquitousFileErrorMinimum=4352 NSUbiquitousFileNotUploadedDueToQuotaError=4354 NSUbiquitousFileUbiquityServerNotAvailable=4355 NSUbiquitousFileUnavailableError=4353 NSUncachedRead=2 NSUndefinedDateComponent=9223372036854775807 NSUndoCloseGroupingRunLoopOrdering=350000 NSUserActivityConnectionUnavailableError=4609 NSUserActivityErrorMaximum=4863 NSUserActivityErrorMinimum=4608 NSUserActivityHandoffFailedError=4608 NSUserActivityHandoffUserInfoTooLargeError=4611 NSUserActivityRemoteApplicationTimedOutError=4610 NSUserCancelledError=3072 NSUserNotificationActivationTypeActionButtonClicked=2 NSUserNotificationActivationTypeContentsClicked=1 NSUserNotificationActivationTypeNone=0 NSUserNotificationActivationTypeReplied=3 NSVISCIIStringEncoding=2147486215 NSValidationErrorMaximum=2047 NSValidationErrorMinimum=1024 NSWindowsArabicStringEncoding=2147484934 NSWindowsBalticRimStringEncoding=2147484935 NSWindowsCyrillicStringEncoding=2147484930 NSWindowsGreekStringEncoding=2147484931 NSWindowsHebrewStringEncoding=2147484933 NSWindowsKoreanJohabStringEncoding=2147484944 NSWindowsLatin1StringEncoding=2147484928 NSWindowsLatin2StringEncoding=2147484929 NSWindowsLatin5StringEncoding=2147484932 NSWindowsVietnameseStringEncoding=2147484936 NSWrapCalendarComponents=1 NSXMLAttributeCDATAKind=6 NSXMLAttributeDeclarationKind=10 NSXMLAttributeEntitiesKind=11 NSXMLAttributeEntityKind=10 NSXMLAttributeEnumerationKind=14 NSXMLAttributeIDKind=7 NSXMLAttributeIDRefKind=8 NSXMLAttributeIDRefsKind=9 NSXMLAttributeKind=3 NSXMLAttributeNMTokenKind=12 NSXMLAttributeNMTokensKind=13 NSXMLAttributeNotationKind=15 NSXMLCommentKind=6 NSXMLDTDKind=8 NSXMLDocumentHTMLKind=2 NSXMLDocumentIncludeContentTypeDeclaration=262144 NSXMLDocumentKind=1 NSXMLDocumentTextKind=3 NSXMLDocumentTidyHTML=512 NSXMLDocumentTidyXML=1024 NSXMLDocumentValidate=8192 NSXMLDocumentXHTMLKind=1 NSXMLDocumentXInclude=65536 NSXMLDocumentXMLKind=0 NSXMLElementDeclarationAnyKind=18 NSXMLElementDeclarationElementKind=20 NSXMLElementDeclarationEmptyKind=17 NSXMLElementDeclarationKind=11 NSXMLElementDeclarationMixedKind=19 NSXMLElementDeclarationUndefinedKind=16 NSXMLElementKind=2 NSXMLEntityDeclarationKind=9 NSXMLEntityGeneralKind=1 NSXMLEntityParameterKind=4 NSXMLEntityParsedKind=2 NSXMLEntityPredefined=5 NSXMLEntityUnparsedKind=3 NSXMLInvalidKind=0 NSXMLNamespaceKind=4 NSXMLNodeCompactEmptyElement=4 NSXMLNodeExpandEmptyElement=2 NSXMLNodeIsCDATA=1 NSXMLNodeLoadExternalEntitiesAlways=16384 NSXMLNodeLoadExternalEntitiesNever=524288 NSXMLNodeLoadExternalEntitiesSameOriginOnly=32768 NSXMLNodeOptionsNone=0 NSXMLNodePreserveAll=4293918750 NSXMLNodePreserveAttributeOrder=2097152 NSXMLNodePreserveCDATA=16777216 NSXMLNodePreserveCharacterReferences=134217728 NSXMLNodePreserveDTD=67108864 NSXMLNodePreserveEmptyElements=6 NSXMLNodePreserveEntities=4194304 NSXMLNodePreserveNamespaceOrder=1048576 NSXMLNodePreservePrefixes=8388608 NSXMLNodePreserveQuotes=24 NSXMLNodePreserveWhitespace=33554432 NSXMLNodePrettyPrint=131072 NSXMLNodeUseDoubleQuotes=16 NSXMLNodeUseSingleQuotes=8 NSXMLNotationDeclarationKind=12 NSXMLParserAttributeListNotFinishedError=51 NSXMLParserAttributeListNotStartedError=50 NSXMLParserCDATANotFinishedError=63 NSXMLParserCharacterRefAtEOFError=10 NSXMLParserCharacterRefInDTDError=13 NSXMLParserCharacterRefInEpilogError=12 NSXMLParserCharacterRefInPrologError=11 NSXMLParserCommentContainsDoubleHyphenError=80 NSXMLParserCommentNotFinishedError=45 NSXMLParserConditionalSectionNotFinishedError=59 NSXMLParserConditionalSectionNotStartedError=58 NSXMLParserDOCTYPEDeclNotFinishedError=61 NSXMLParserElementContentDeclNotFinishedError=55 NSXMLParserElementContentDeclNotStartedError=54 NSXMLParserEncodingNotSupportedError=32 NSXMLParserEntityBoundaryError=90 NSXMLParserEntityIsExternalError=29 NSXMLParserEntityIsParameterError=30 NSXMLParserEntityNotFinishedError=37 NSXMLParserEntityNotStartedError=36 NSXMLParserEntityRefAtEOFError=14 NSXMLParserEntityRefInDTDError=17 NSXMLParserEntityRefInEpilogError=16 NSXMLParserEntityRefInPrologError=15 NSXMLParserEntityRefLoopError=89 NSXMLParserEntityReferenceMissingSemiError=23 NSXMLParserEntityReferenceWithoutNameError=22 NSXMLParserEntityValueRequiredError=84 NSXMLParserEqualExpectedError=75 NSXMLParserExternalStandaloneEntityError=82 NSXMLParserExternalSubsetNotFinishedError=60 NSXMLParserExtraContentError=86 NSXMLParserGTRequiredError=73 NSXMLParserInvalidCharacterError=9 NSXMLParserInvalidCharacterInEntityError=87 NSXMLParserInvalidCharacterRefError=8 NSXMLParserInvalidConditionalSectionError=83 NSXMLParserInvalidDecimalCharacterRefError=7 NSXMLParserInvalidEncodingError=81 NSXMLParserInvalidEncodingNameError=79 NSXMLParserInvalidHexCharacterRefError=6 NSXMLParserInvalidURIError=91 NSXMLParserLTRequiredError=72 NSXMLParserLTSlashRequiredError=74 NSXMLParserLessThanSymbolInAttributeError=38 NSXMLParserLiteralNotFinishedError=44 NSXMLParserLiteralNotStartedError=43 NSXMLParserMisplacedCDATAEndStringError=62 NSXMLParserMisplacedXMLDeclarationError=64 NSXMLParserMixedContentDeclNotFinishedError=53 NSXMLParserMixedContentDeclNotStartedError=52 NSXMLParserNAMERequiredError=68 NSXMLParserNMTOKENRequiredError=67 NSXMLParserNamespaceDeclarationError=35 NSXMLParserNoDTDError=94 NSXMLParserNotWellBalancedError=85 NSXMLParserNotationNotFinishedError=49 NSXMLParserNotationNotStartedError=48 NSXMLParserPCDATARequiredError=69 NSXMLParserParsedEntityRefAtEOFError=18 NSXMLParserParsedEntityRefInEpilogError=20 NSXMLParserParsedEntityRefInInternalError=88 NSXMLParserParsedEntityRefInInternalSubsetError=21 NSXMLParserParsedEntityRefInPrologError=19 NSXMLParserParsedEntityRefMissingSemiError=25 NSXMLParserParsedEntityRefNoNameError=24 NSXMLParserProcessingInstructionNotFinishedError=47 NSXMLParserProcessingInstructionNotStartedError=46 NSXMLParserPublicIdentifierRequiredError=71 NSXMLParserSeparatorRequiredError=66 NSXMLParserSpaceRequiredError=65 NSXMLParserStandaloneValueError=78 NSXMLParserStringNotClosedError=34 NSXMLParserStringNotStartedError=33 NSXMLParserURIFragmentError=92 NSXMLParserURIRequiredError=70 NSXMLParserUnknownEncodingError=31 NSXMLParserUnparsedEntityError=28 NSXMLParserXMLDeclNotFinishedError=57 NSXMLParserXMLDeclNotStartedError=56 NSXMLProcessingInstructionKind=5 NSXMLTextKind=7 NSXPCConnectionErrorMaximum=4224 NSXPCConnectionErrorMinimum=4096 NSXPCConnectionInterrupted=4097 NSXPCConnectionInvalid=4099 NSXPCConnectionPrivileged=4096 NSXPCConnectionReplyInvalid=4101 kCFRunLoopRunFinished=1 kCFRunLoopRunStopped=2 kCFRunLoopRunTimedOut=3 kCFRunLoopRunHandledSource=4 NSRegularExpressionCaseInsensitive=1 NSDecimalMaxSize=8 DISPATCH_SOURCE_TYPE_TIMER=1 DISPATCH_SOURCE_TYPE_DATA_ADD=2 DISPATCH_SOURCE_TYPE_DATA_OR=3 DISPATCH_SOURCE_TYPE_DATA_REPLACE=4 DISPATCH_SOURCE_TYPE_SIGNAL=5 DISPATCH_SOURCE_TYPE_READ=6 DISPATCH_SOURCE_TYPE_WRITE=7 DISPATCH_SOURCE_TYPE_PROC=8 DISPATCH_SOURCE_TYPE_VNODE=9 DISPATCH_SOURCE_TYPE_MEMORYPRESSURE=10 DISPATCH_TIMER_STRICT=1 DISPATCH_BLOCK_BARRIER=1 DISPATCH_BLOCK_DETACHED=2 DISPATCH_BLOCK_ASSIGN_CURRENT=4 DISPATCH_BLOCK_NO_QOS_CLASS=8 DISPATCH_BLOCK_INHERIT_QOS_CLASS=16 DISPATCH_BLOCK_ENFORCE_QOS_CLASS=32 DISPATCH_AUTORELEASE_FREQUENCY_INHERIT=0 DISPATCH_AUTORELEASE_FREQUENCY_WORK_ITEM=1 DISPATCH_AUTORELEASE_FREQUENCY_NEVER=2 DISPATCH_QUEUE_SERIAL_INACTIVE=2 DISPATCH_QUEUE_CONCURRENT_INACTIVE=3 DISPATCH_QUEUE_SERIAL_WITH_AUTORELEASE_POOL=0 DISPATCH_QUEUE_CONCURRENT_WITH_AUTORELEASE_POOL=1 DISPATCH_CURRENT_QUEUE_LABEL=0 DISPATCH_TARGET_QUEUE_DEFAULT=0 DISPATCH_APPLY_AUTO=0 DISPATCH_DATA_DESTRUCTOR_DEFAULT=0 DISPATCH_DATA_DESTRUCTOR_FREE=1 DISPATCH_WALLTIME_NOW=18446744073709551614 NSDateComponentsFormatterUnitsStylePositional=0 NSDateComponentsFormatterUnitsStyleAbbreviated=1 NSDateComponentsFormatterUnitsStyleShort=2 NSDateComponentsFormatterUnitsStyleFull=3 NSDateComponentsFormatterUnitsStyleSpellOut=4 NSDateComponentsFormatterUnitsStyleBrief=5 NSDateComponentsFormatterZeroFormattingBehaviorNone=0 NSDateComponentsFormatterZeroFormattingBehaviorDefault=1 NSDateComponentsFormatterZeroFormattingBehaviorDropLeading=2 NSDateComponentsFormatterZeroFormattingBehaviorDropMiddle=4 NSDateComponentsFormatterZeroFormattingBehaviorDropTrailing=8 NSDateComponentsFormatterZeroFormattingBehaviorDropAll=14 NSDateComponentsFormatterZeroFormattingBehaviorPad=65536 NSConstantValueExpressionType=0 NSEvaluatedObjectExpressionType=1 NSVariableExpressionType=2 NSKeyPathExpressionType=3 NSFunctionExpressionType=4 NSUnionSetExpressionType=5 NSIntersectSetExpressionType=6 NSMinusSetExpressionType=7 NSSubqueryExpressionType=13 NSAggregateExpressionType=14 NSAnyKeyExpressionType=15 NSBlockExpressionType=19 NSConditionalExpressionType=20 NSDirectoryEnumerationSkipsSubdirectoryDescendants=1 NSDirectoryEnumerationSkipsPackageDescendants=2 NSDirectoryEnumerationSkipsHiddenFiles=4 NSStreamStatusNotOpen=0 NSStreamStatusOpening=1 NSStreamStatusOpen=2 NSStreamStatusReading=3 NSStreamStatusWriting=4 NSStreamStatusAtEnd=5 NSStreamStatusClosed=6 NSStreamStatusError=7 NSStreamEventNone=0 NSStreamEventOpenCompleted=1 NSStreamEventHasBytesAvailable=2 NSStreamEventHasSpaceAvailable=4 NSStreamEventErrorOccurred=8 NSStreamEventEndEncountered=16 NSURLRequestUseProtocolCachePolicy=0 NSURLRequestReloadIgnoringLocalCacheData=1 NSURLRequestReloadIgnoringCacheData=1 NSURLRequestReturnCacheDataElseLoad=2 NSURLRequestReturnCacheDataDontLoad=3 NSURLRequestReloadIgnoringLocalAndRemoteCacheData=4 NSURLRequestReloadRevalidatingCacheData=5 NSByteCountFormatterCountStyleFile=0 NSByteCountFormatterCountStyleMemory=1 NSByteCountFormatterCountStyleDecimal=2 NSByteCountFormatterCountStyleBinary=3 NSByteCountFormatterUseDefault=0 NSByteCountFormatterUseBytes=1 NSByteCountFormatterUseKB=2 NSByteCountFormatterUseMB=4 NSByteCountFormatterUseGB=8 NSByteCountFormatterUseTB=16 NSByteCountFormatterUsePB=32 NSByteCountFormatterUseEB=64 NSByteCountFormatterUseZB=128 NSByteCountFormatterUseYBOrHigher=65280 NSByteCountFormatterUseAll=65535 NSPostWhenIdle=1 NSPostASAP=2 NSPostNow=3 NSNotificationNoCoalescing=0 NSNotificationCoalescingOnName=1 NSNotificationCoalescingOnSender=2 NSXMLParserInternalError=1 NSXMLParserOutOfMemoryError=2 NSXMLParserDocumentStartError=3 NSXMLParserEmptyDocumentError=4 NSXMLParserPrematureDocumentEndError=5 NSXMLParserUndeclaredEntityError=26 NSXMLParserAttributeNotStartedError=39 NSXMLParserAttributeNotFinishedError=40 NSXMLParserAttributeHasNoValueError=41 NSXMLParserAttributeRedefinedError=42 NSXMLParserTagNameMismatchError=76 NSXMLParserUnfinishedTagError=77 NSXMLParserDelegateAbortedParseError=512 CFByteOrderUnknown=0 CFByteOrderLittleEndian=1 CFByteOrderBigEndian=2 NS_UnknownByteOrder=0 NS_LittleEndian=1 NS_BigEndian=2 OSUnknownByteOrder=0 OSLittleEndian=1 OSBigEndian=2 NSRegularExpressionAllowCommentsAndWhitespace=2 NSRegularExpressionIgnoreMetacharacters=4 NSRegularExpressionUseUnixLineSeparators=32 NSRegularExpressionUseUnicodeWordBoundaries=64 NSRegularExpressionDotMatchesLineSeparators=8 NSRegularExpressionAnchorsMatchLines=16 NSCalendarUnitYear=4 NSCalendarUnitMonth=8 NSCalendarUnitDay=16 NSCalendarUnitHour=32 NSCalendarUnitMinute=64 NSCalendarUnitSecond=128 NSCalendarUnitWeekday=512 NSDataWritingAtomic=1 NSDataWritingWithoutOverwriting=2 CLOCKS_PER_SEC=1000000"
::constant everyReals "M_PI=3.14159265358979323846264338327950288419716939937510582097494 M_PI_2=1.57079632679489661923132169163975144209858469968755291048747 M_E=2.71828182845904523536028747135266249775724709369995957496697 M_SQRT2=1.41421356237309504880168872420969807856967187537694807317668 DBL_EPSILON=2.220446049250313080847263336181640625E-16"
::attribute input unguarded             /* what the program may read */

::method openMore unguarded
  expose heap heapRuns given at seed strtokAt files singles open reading ends
  open = .directory~new; reading = .nil; ends = .false
  given = 0; heap = .array~new; heapRuns = .identityTable~new; at = 1; seed = 1; strtokAt = .nil
  files = .OcFiles~new; singles = .directory~new
  self~openMore:super
::method files unguarded
  expose files
  return files
::method singles unguarded
  expose singles
  return singles
::method roots unguarded
  expose singles
  r = self~roots:super; r~appendAll(singles~allItems); return r
::method moreConstant unguarded
  use strict arg w
  if wordpos(w, "stdin stdout stderr") > 0 then return self~openedAs(w, .nil)
  if wordpos(w, "NSZeroPoint CGPointZero") > 0 then return .OcV~new("{CGPoint}", self~newStruct("{CGPoint}", .true))
  if wordpos(w, "NSZeroSize CGSizeZero") > 0 then return .OcV~new("{CGSize}", self~newStruct("{CGSize}", .true))
  if wordpos(w, "NSZeroRect CGRectZero") > 0 then return .OcV~new("{CGRect}", self~newStruct("{CGRect}", .true))
  p = (" "self~everySizes" ")~pos(" "w"=")
  if p > 0 then return .OcV~new("int", self~everySizes~substr(p + w~length + 1)~word(1))
  p = (" "self~everyReals" ")~pos(" "w"=")
  if p > 0 then return .OcV~new("double", .OcFloat~round(self~everyReals~substr(p + w~length + 1)~word(1)))
  if w == "kCFRunLoopDefaultMode" then w = "NSDefaultRunLoopMode"; if w == "kCFRunLoopCommonModes" then w = "NSRunLoopCommonModes"
  if wordpos(w, "NSCocoaErrorDomain NSPOSIXErrorDomain NSDefaultRunLoopMode NSRunLoopCommonModes NSRangeException NSInvalidArgumentException NSGenericException NSInternalInconsistencyException NSCalendarIdentifierGregorian NSLocalizedDescriptionKey NSLocalizedFailureReasonErrorKey NSUnderlyingErrorKey") > 0 then do
    t = w; if w == "NSRunLoopCommonModes" then t = "kCFRunLoopCommonModes"; if w == "NSCalendarIdentifierGregorian" then t = "gregorian"; if w == "NSDefaultRunLoopMode" then t = "kCFRunLoopDefaultMode"
    if w == "NSLocalizedDescriptionKey" | w == "NSLocalizedFailureReasonErrorKey" then do; x = self~moreConstant:super(w); if x \== .nil then return x; if w~pos("Reason") > 0 then t = "NSLocalizedFailureReason"; else t = "NSLocalizedDescription"; end
    o = self~newString(t); self~forGood(o); return .OcV~new("@NSString", o)
  end
  return self~moreConstant:super(w)
::method cFunction unguarded
  use strict arg w
  if wordpos(w, self~everyNames) > 0 then return .true
  return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  if wordpos(w, self~everyNames) = 0 then return self~callC:super(w, nodes)
  if self~callsWatched then do
    may = ""; if wordpos(w, "malloc calloc realloc strdup") > 0 then may = "NULL"
    x = self~watched(w, "", .array~new, may)
    if x \== .nil then do; do y over nodes; self~eval(y); end; return x; end
  end
  a = .array~new
  if wordpos(w, "va_start va_end va_copy") > 0 then return self~sendWith("e_" || w, .array~of(nodes))
  do x over nodes; a~append(self~eval(x)); end
  least = ""; k = wordpos(w, "malloc calloc realloc free strdup memcpy memmove memcmp strncpy strncat strstr strrchr strcspn strspn strtok strtol strtoul strtod"); if k > 0 then least = word("1 2 2 1 1 3 3 3 3 3 2 2 2 2 2 3 3 2", k)
  if least == "" then do; least = 1; if wordpos(w, "getchar rand random arc4random clock NSTemporaryDirectory NSHomeDirectory") > 0 then least = 0; if wordpos(w, "vprintf NSLogv ungetc fscanf rename fopen fseek fprintf fputs fputc putc sscanf atan2 hypot fmax fmin pow NSEqualRanges NSLocationInRange NSPointInRect CGRectContainsPoint NSEqualPoints NSEqualSizes NSEqualRects CGPointEqualToPoint CGSizeEqualToSize CGRectEqualToRect CGRectIntersectsRect NSIntersectsRect") > 0 then least = 2; if wordpos(w, "CGRectInset NSInsetRect CGRectOffset NSOffsetRect") > 0 then least = 3; if wordpos(w, "fgets fseek vfprintf vsprintf") > 0 then least = 3; if wordpos(w, "vsnprintf fread fwrite qsort") > 0 then least = 4; if w == "bsearch" then least = 5; end
  if a~items < least then self~refuse("ARGUMENTS", w "is given" a~items "argument(s)")
  j = self~keepJournal
  if j then do x over a; self~markTouched(x~v); end
  v = self~sendWith("e_" || w, .array~of(a))
  if j then do x over a; self~markTouched(x~v); end
  return v
::method e_exit private unguarded
  use strict arg a
  self~exitValue = self~convert(a[1], "int"); raise syntax 98.900 array("OCEXIT")
::attribute exitValue unguarded
/* ---- files: they exist inside the run, the same ones NSFileManager has ---- */
::method openedAs private unguarded
  expose open
  use strict arg name, path, mode = "r"
  if open~hasIndex(name) then f = open[name]
  else do; f = .directory~new; f["cell"] = .array~of(.OcCell~new("FILE", name)); f["path"] = path; f["mode"] = mode; f["at"] = 1; f["ends"] = .false; f["shut"] = .false; f["line"] = self~underLine; open[name] = f; end
  return .OcV~new("^FILE", .OcPtr~new(f["cell"], 1))
::method opened private unguarded              /* the file, unless it is one of the three */
  expose open
  use strict arg x, who
  name = self~stream(x, who); if wordpos(name, "stdin stdout stderr") > 0 then return .nil
  f = open[name]; if f["shut"] then self~refuse("USE_AFTER_FREE", who "on" name || ", which is closed")
  return f
::method e_fopen private unguarded
  expose open
  use strict arg a
  p = self~txt(a[1]); m = self~txt(a[2])~changeStr("b", ""); if wordpos(m, "r w a r+ w+ a+") = 0 then self~refuse("ARGUMENTS", "fopen with the mode" m)
  if m~left(1) == "r" then if self~readFile(self~ns(p)~v, self~noFile) == .nil then return .OcV~new("^FILE", .nil)
  if m~left(1) == "w" then if self~writeFile(self~ns(p)~v, "", self~noFile)~v = 0 then return .OcV~new("^FILE", .nil)
  if m~left(1) == "a" & \self~files~hasIndex(p) then if self~writeFile(self~ns(p)~v, "", self~noFile)~v = 0 then return .OcV~new("^FILE", .nil)
  n = 1; do while open~hasIndex("file" || n); n = n + 1; end
  return self~openedAs("file" || n, p, m)
::method noFile private unguarded
  return .OcV~new("^@NSError", .nil)
::method e_fclose private unguarded
  use strict arg a
  if self~stream(a[1], "fclose")~left(3) == "std" then return .OcV~new("int", 0)
  f = a[1]~v~cells[1]~name; o = self~opened(a[1], "fclose"); o["shut"] = .true; return .OcV~new("int", 0)
::method e_feof private unguarded
  expose ends
  use strict arg a
  o = self~opened(a[1], "feof"); if o == .nil then return .OcV~new("int", ends & self~stream(a[1], "feof") == "stdin")
  return .OcV~new("int", o["ends"] + 0)
::method e_ferror private unguarded
  use strict arg a
  o = self~opened(a[1], "ferror"); return .OcV~new("int", 0)
::method e_clearerr private unguarded
  expose ends
  use strict arg a
  o = self~opened(a[1], "clearerr"); if o == .nil then ends = .false; else o["ends"] = .false; return .OcV~new("void", .nil)
::method e_rewind private unguarded
  use strict arg a
  return self~e_fseek(.array~of(a[1], .OcV~new("int", 0), .OcV~new("int", 0)))
::method e_fseek private unguarded
  use strict arg a
  o = self~opened(a[1], "fseek"); if o == .nil then self~refuse("NOT_HERE", "fseek on" self~stream(a[1], "fseek"))
  n = self~convert(a[2], "long"); if a[3]~v = 1 then n = n + o["at"] - 1; if a[3]~v = 2 then n = n + self~files[o["path"]]~length
  if n < 0 then return .OcV~new("int", -1)
  o["at"] = n + 1; o["ends"] = .false; return .OcV~new("int", 0)
::method e_ftell private unguarded
  use strict arg a
  o = self~opened(a[1], "ftell"); if o == .nil then self~refuse("NOT_HERE", "ftell on" self~stream(a[1], "ftell")); return .OcV~new("long", o["at"] - 1)
::method e_ungetc private unguarded
  expose at reading
  use strict arg a
  self~fromInput(a[2], "ungetc"); c = self~wrap(a[1]~v, "uchar")~d2c; if a[1]~v = -1 then return a[1]
  k = at; t = self~input; if reading \== .nil then do; k = reading["at"]; t = self~files[reading["path"]]; end
  if k < 2 then self~refuse("NOT_HERE", "ungetc before anything was read"); if t~subchar(k - 1) \== c then self~refuse("NOT_HERE", "ungetc of another character than the one just read")
  if reading == .nil then at = at - 1; else do; reading["at"] = k - 1; reading["ends"] = .false; end
  return a[1]
::method e_fscanf private unguarded
  use strict arg a
  self~fromInput(a[1], "fscanf"); return self~scanNow(self~txt(a[2]), a, 3)
::method e_fread private unguarded
  use strict arg a
  w = self~convert(a[2], "ulong"); if w \= 1 then self~refuse("UNSUPPORTED", "fread of anything but characters: the bytes of a variable are not modelled")
  self~fromInput(a[4], "fread"); s = self~take(self~convert(a[3], "ulong")); q = self~convert(a[1], "^char"); if q == .nil then self~refuse("NULL_POINTER", "fread into NULL")
  if q~at + s~length - 1 > q~cells~items then self~refuse("OUT_OF_BOUNDS", "fread of" s~length "bytes goes past the end of" q~cells[1]~name)
  do i = 1 to s~length; self~store(q~cells[q~at + i - 1], .OcV~new("int", self~wrap(s~subchar(i)~c2d, "char"))); end
  return .OcV~new("ulong", s~length)
::method e_fwrite private unguarded
  use strict arg a
  w = self~convert(a[2], "ulong"); if w \= 1 then self~refuse("UNSUPPORTED", "fwrite of anything but characters: the bytes of a variable are not modelled")
  n = self~convert(a[3], "ulong"); q = self~convert(a[1], "^char"); if q == .nil then self~refuse("NULL_POINTER", "fwrite from NULL")
  if q~at + n - 1 > q~cells~items then self~refuse("OUT_OF_BOUNDS", "fwrite of" n "bytes goes past the end of" q~cells[1]~name)
  s = ""; do i = 0 to n - 1; s = s || self~wrap(self~load(q~cells[q~at + i])~v, "uchar")~d2c; end
  self~toOutput(a[4], "fwrite", s); return .OcV~new("ulong", n)
::method e_remove private unguarded
  use strict arg a
  p = self~txt(a[1]); if \self~files~hasIndex(p) then return .OcV~new("int", -1); self~files~remove(p); return .OcV~new("int", 0)
::method e_rename private unguarded
  use strict arg a
  p = self~txt(a[1]); if \self~files~hasIndex(p) then return .OcV~new("int", -1); self~files[self~txt(a[2])] = self~files~remove(p); return .OcV~new("int", 0)
::method e_perror private unguarded
  use strict arg a
  s = "No such file or directory"; if \self~isNull(a[1]) then s = self~txt(a[1]) || ":" s; self~errorText(s || "0a"x); return .OcV~new("void", .nil)

/* ---- functions with ... ---- */
::method e_va_start private unguarded
  use strict arg nodes
  if nodes~items < 1 then self~refuse("ARGUMENTS", "va_start needs a va_list")
  l = self~frame~more; if \l~isA(.array) then self~refuse("VA_LIST", "va_start in" self~frame~name || ", which has no ... among what it takes")
  self~put(self~place(nodes[1]), .OcV~new("^va", .OcPtr~new(l, 1))); return .OcV~new("void", .nil)
::method e_va_end private unguarded
  use strict arg nodes
  self~put(self~place(nodes[1]), .OcV~new("^va", .nil)); return .OcV~new("void", .nil)
::method e_va_copy private unguarded
  use strict arg nodes
  self~put(self~place(nodes[1]), self~eval(nodes[2])); return .OcV~new("void", .nil)
::method ofRest unguarded                      /* what is left of a va_list, for a format */
  use strict arg v, who
  if v~t \== "^va" then self~refuse("TYPE", who "wants a va_list and is given" self~words(v~t))
  if v~v == .nil then self~refuse("VA_LIST", who "without va_start before it, or after va_end")
  l = .array~new; do i = v~v~at to v~v~cells~items - 1; l~append(self~load(v~v~cells[i])); end; return l
::method e_vprintf private unguarded
  use strict arg a
  s = self~format(self~txt(a[1]), self~ofRest(a[2], "vprintf"), 1); self~write(s); return .OcV~new("int", s~length)
::method e_vfprintf private unguarded
  use strict arg a
  s = self~format(self~txt(a[2]), self~ofRest(a[3], "vfprintf"), 1); self~toOutput(a[1], "vfprintf", s); return .OcV~new("int", s~length)
::method e_vsnprintf private unguarded
  use strict arg a
  s = self~format(self~txt(a[3]), self~ofRest(a[4], "vsnprintf"), 1); n = self~convert(a[2], "ulong"); if n > 0 then self~putText(a[1], s~left(min(s~length, n - 1)), n); return .OcV~new("int", s~length)
::method e_vsprintf private unguarded
  use strict arg a
  s = self~format(self~txt(a[2]), self~ofRest(a[3], "vsprintf"), 1); self~putText(a[1], s); return .OcV~new("int", s~length)
::method e_NSLogv private unguarded
  use strict arg a
  self~logLine(self~format(self~text(a[1]~v), self~ofRest(a[2], "NSLogv"), 1)); return .OcV~new("void", .nil)

/* ---- points, sizes and rectangles ---- */
::method sides private unguarded               /* x y width height of a rectangle, x y of a point */
  use strict arg a, who
  v = a~v; if \v~isA(.OcStruct) then self~refuse("TYPE", who "is given" self~words(a~t))
  l = .array~new; do c over self~leaves(v~cells[v~order[1]]); l~append(self~load(c)~v); end
  do i = 2 to v~order~items; do c over self~leaves(v~cells[v~order[i]]); l~append(self~load(c)~v); end; end
  return l
::method double private unguarded
  use strict arg n
  return .OcV~new("double", .OcFloat~round(n))
::method alike private unguarded
  use strict arg a
  p = self~sides(a[1], "a comparison"); q = self~sides(a[2], "a comparison"); if p~items \= q~items then self~refuse("TYPE", "a comparison of unlike things")
  do i = 1 to p~items; if p[i] \= q[i] then return self~bool(.false); end
  return self~bool(.true)
::method moved private unguarded
  use strict arg a, l
  m = .array~new; do n over l; m~append(self~double(n)); end; r = self~newStruct("{CGRect}", .true); k = self~leaves(r~cells["origin"]); k~appendAll(self~leaves(r~cells["size"])); do i = 1 to 4; self~store(k[i], m[i]); end; return .OcV~new("{CGRect}", r)
::method spelt private unguarded
  use strict arg a, who
  l = .array~new; do n over self~sides(a, who); l~append(self~format("%g", .array~of(self~double(n)), 1)); end
  s = "{" || l[1] || "," l[2] || "}"; if l~items = 4 then s = "{" || s || ", {" || l[3] || "," l[4] || "}}"; return self~ns(s)
::method e_NSMaxX private unguarded
  use strict arg a
  l = self~sides(a[1], "NSMaxX"); return self~double(l[1] + l[3])
::method e_CGRectGetMaxX private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectGetMaxX"); return self~double(l[1] + l[3])
::method e_NSMaxY private unguarded
  use strict arg a
  l = self~sides(a[1], "NSMaxY"); return self~double(l[2] + l[4])
::method e_CGRectGetMaxY private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectGetMaxY"); return self~double(l[2] + l[4])
::method e_NSMinX private unguarded
  use strict arg a
  l = self~sides(a[1], "NSMinX"); return self~double(l[1])
::method e_CGRectGetMinX private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectGetMinX"); return self~double(l[1])
::method e_NSMinY private unguarded
  use strict arg a
  l = self~sides(a[1], "NSMinY"); return self~double(l[2])
::method e_CGRectGetMinY private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectGetMinY"); return self~double(l[2])
::method e_NSMidX private unguarded
  use strict arg a
  l = self~sides(a[1], "NSMidX"); return self~double(l[1] + l[3] / 2)
::method e_CGRectGetMidX private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectGetMidX"); return self~double(l[1] + l[3] / 2)
::method e_NSMidY private unguarded
  use strict arg a
  l = self~sides(a[1], "NSMidY"); return self~double(l[2] + l[4] / 2)
::method e_CGRectGetMidY private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectGetMidY"); return self~double(l[2] + l[4] / 2)
::method e_NSWidth private unguarded
  use strict arg a
  l = self~sides(a[1], "NSWidth"); return self~double(l[3])
::method e_CGRectGetWidth private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectGetWidth"); return self~double(l[3])
::method e_NSHeight private unguarded
  use strict arg a
  l = self~sides(a[1], "NSHeight"); return self~double(l[4])
::method e_CGRectGetHeight private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectGetHeight"); return self~double(l[4])
::method e_NSEqualPoints private unguarded
  use strict arg a
  return self~alike(a)
::method e_NSEqualSizes private unguarded
  use strict arg a
  return self~alike(a)
::method e_NSEqualRects private unguarded
  use strict arg a
  return self~alike(a)
::method e_CGPointEqualToPoint private unguarded
  use strict arg a
  return self~alike(a)
::method e_CGSizeEqualToSize private unguarded
  use strict arg a
  return self~alike(a)
::method e_CGRectEqualToRect private unguarded
  use strict arg a
  return self~alike(a)
::method e_NSStringFromPoint private unguarded
  use strict arg a
  return self~spelt(a[1], "NSStringFromPoint")
::method e_NSStringFromSize private unguarded
  use strict arg a
  return self~spelt(a[1], "NSStringFromSize")
::method e_NSStringFromRect private unguarded
  use strict arg a
  return self~spelt(a[1], "NSStringFromRect")
::method e_NSStringFromCGPoint private unguarded
  use strict arg a
  return self~spelt(a[1], "NSStringFromCGPoint")
::method e_NSStringFromCGSize private unguarded
  use strict arg a
  return self~spelt(a[1], "NSStringFromCGSize")
::method e_NSStringFromCGRect private unguarded
  use strict arg a
  return self~spelt(a[1], "NSStringFromCGRect")
::method e_NSPointInRect private unguarded
  use strict arg a
  p = self~sides(a[1], "NSPointInRect"); l = self~sides(a[2], "NSPointInRect"); return self~bool(p[1] >= l[1] & p[1] < l[1] + l[3] & p[2] >= l[2] & p[2] < l[2] + l[4])
::method e_CGRectContainsPoint private unguarded
  use strict arg a
  p = self~sides(a[2], "CGRectContainsPoint"); l = self~sides(a[1], "CGRectContainsPoint"); return self~bool(p[1] >= l[1] & p[1] < l[1] + l[3] & p[2] >= l[2] & p[2] < l[2] + l[4])
::method e_CGRectIntersectsRect private unguarded
  use strict arg a
  p = self~sides(a[1], "CGRectIntersectsRect"); l = self~sides(a[2], "CGRectIntersectsRect"); return self~bool(p[1] < l[1] + l[3] & l[1] < p[1] + p[3] & p[2] < l[2] + l[4] & l[2] < p[2] + p[4])
::method e_NSIntersectsRect private unguarded
  use strict arg a
  p = self~sides(a[1], "NSIntersectsRect"); l = self~sides(a[2], "NSIntersectsRect"); return self~bool(p[3] > 0 & p[4] > 0 & l[3] > 0 & l[4] > 0 & p[1] < l[1] + l[3] & l[1] < p[1] + p[3] & p[2] < l[2] + l[4] & l[2] < p[2] + p[4])
::method e_CGRectInset private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectInset"); x = self~convert(a[2], "double"); y = self~convert(a[3], "double"); return self~moved(a, .array~of(l[1] + x, l[2] + y, l[3] - 2 * x, l[4] - 2 * y))
::method e_NSInsetRect private unguarded
  use strict arg a
  l = self~sides(a[1], "NSInsetRect"); x = self~convert(a[2], "double"); y = self~convert(a[3], "double"); return self~moved(a, .array~of(l[1] + x, l[2] + y, l[3] - 2 * x, l[4] - 2 * y))
::method e_CGRectOffset private unguarded
  use strict arg a
  l = self~sides(a[1], "CGRectOffset"); return self~moved(a, .array~of(l[1] + self~convert(a[2], "double"), l[2] + self~convert(a[3], "double"), l[3], l[4]))
::method e_NSOffsetRect private unguarded
  use strict arg a
  l = self~sides(a[1], "NSOffsetRect"); return self~moved(a, .array~of(l[1] + self~convert(a[2], "double"), l[2] + self~convert(a[3], "double"), l[3], l[4]))

/* ---- malloc ---- */
::method e_malloc private unguarded
  use strict arg a
  return self~grant(self~convert(a[1], "ulong"), .false, "malloc")
::method e_calloc private unguarded
  use strict arg a
  return self~grant(self~convert(a[1], "ulong") * self~convert(a[2], "ulong"), .true, "calloc")
::method grant private unguarded
  expose heap
  use strict arg n, zeroed, from
  if n > 10000000 then self~refuse("MEMORY", from "of" n "bytes is more than this interpreter gives")
  if n = 0 then self~note("MALLOC_ZERO", from || "(0) may give NULL or a pointer that nobody may follow")
  r = .OcRaw~new(n, self~underLine, heap~items + 1, zeroed, from); heap~append(r)
  self~event("ALLOC", "heap" || r~number "(line" r~line || ")", "", n "bytes")
  return .OcV~new("^void", r)
/* the engine asks when a pointer to raw memory gets a type */
::method shaped unguarded
  expose heapRuns given
  use strict arg r, t
  if t == "cstr" then t = "^char"
  if t~left(1) \== "^" | t == "^void" then return r
  of = t~substr(2)
  if r~type == "" then do
    w = self~evSize(of)
    if r~bytes < w & r~bytes > 0 then self~refuse("OUT_OF_BOUNDS", r~from "gave" r~bytes "bytes on line" r~line || ", and" self~words(of) "needs" w)
    if r~bytes // w \= 0 then if \self~endsOpen(of) & \self~endsOne(of) then self~note("MALLOC_SIZE", r~from "gives" r~bytes "bytes, which is no whole number of" self~words(of) "(" || w "bytes each)")
    r~type = of;
    m = 0; k = r~bytes % w                                 /* a struct that ends in name[]: one, and the rest of the bytes is for that */
    if of~left(1) == "{" then do; l = self~fieldsOf(of~substr(2, of~length - 2)); if self~endsOpen(of) | ((r~bytes // w \= 0 | r~plus) & r~bytes > w & l~lastItem[1]~left(3) == "[1]") then do; k = 1; e = l~lastItem[1]~substr(4); m = max(0, (r~bytes - self~layoutOf(of~substr(2, of~length - 2))[3]~lastItem[1] % 8) % self~evSize(e)); end; end
    given = given + k; if given > self~cellLimit then self~refuse("MEMORY", "malloc has given" given "elements in all, more than this interpreter gives (cellLimit" self~cellLimit || ")")
    r~run = self~newArray("[" || k || "]" || of, "heap" || r~number, r~zeroed, m); r~run~owner = r; heapRuns[r~run] = r
  end
  else if r~type \== of then return self~retype(r, of)
  return .OcPtr~new(r~run, 1)
::method endsOne private unguarded                          /* as it was written before C had [ ] there */
  use strict arg t
  if t~left(1) \== "{" then return .false; l = self~fieldsOf(t~substr(2, t~length - 2)); if l~items < 2 then return .false; return l~lastItem[1]~left(3) == "[1]"
::method endsOpen private unguarded                         /* struct { int n; char text[]; } */
  use strict arg t
  if t~left(1) \== "{" then return .false; l = self~fieldsOf(t~substr(2, t~length - 2)); if l~items = 0 then return .false; return l~lastItem[1]~left(3) == "[*]" | l~lastItem[1]~left(3) == "[0]"
::method rawOf private unguarded
  expose heapRuns
  use strict arg p, who
  v = p~v
  if v~isA(.OcRaw) then return v
  if \v~isA(.OcPtr) then self~refuse("BAD_FREE", who "is given what did not come from malloc")
  if \heapRuns~hasIndex(v~cells) then self~refuse("BAD_FREE", who "is given a pointer to" v~cells[1]~name || ", which did not come from malloc")
  r = heapRuns[v~cells]
  if v~at \= 1 then self~refuse("BAD_FREE", who "is given a pointer into the middle of heap" || r~number)
  return r
::method e_free private unguarded
  use strict arg a
  if self~isNull(a[1]) then return self~void
  r = self~rawOf(a[1], "free")
  if r~freed > 0 then self~refuse("DOUBLE_FREE", "heap" || r~number || ", from" r~from "on line" r~line || ", was freed on line" r~freed "already")
  self~giveBack(r); return self~void
::method giveBack private unguarded
  use strict arg r
  r~freed = max(self~underLine, 1); self~event("FREE", "heap" || r~number "(line" r~line || ")")
  if r~run \== .nil then self~kill(r~run)
::method kill private unguarded
  use strict arg cells
  do c over cells
    c~alive = .false
    if c~v~isA(.array) then self~kill(c~v); if c~v~isA(.OcStruct) then self~kill(c~v~cells~allItems)
  end
::method gone unguarded                     /* words for a place that is no more */
  expose heap
  use strict arg c
  if c~name~startsWith("heap") then do
    n = c~name~substr(5); n = n~left(n~verify("0123456789", "N") - 1)
    if n \== "" then if heap~hasIndex(n) then if heap[n]~freed > 0 then self~refuse("USE_AFTER_FREE", c~name || ", from" heap[n]~from "on line" heap[n]~line || ", was freed on line" heap[n]~freed "and is used now")
  end
  do r over heap                    /* a field of a struct in there has a name of its own */
    if r~freed > 0 & r~run \== .nil then if self~holdsCell(r~run, c) then self~refuse("USE_AFTER_FREE", c~name "in heap" || r~number || ", from" r~from "on line" r~line || ", was freed on line" r~freed "and is used now")
  end
  o = c~home
  if o~isA(.OcObject) & c~name~startsWith("the bytes of an NS") then do
    if o~dead then self~refuse("USE_AFTER_FREE", "a pointer to" c~name "made on line" o~line "is used after that object was freed")
    self~refuse("DANGLING", "a pointer to" c~name "is used after the data got another length; ask for mutableBytes again")
  end
  self~refuse("DANGLING", "a pointer to" c~name || ", which is gone: its block has ended")
::method holdsCell private unguarded
  use strict arg cells, c
  do x over cells
    if x == c then return .true
    if x~v~isA(.OcStruct) then if self~holdsCell(x~v~cells~allItems, c) then return .true
    if x~v~isA(.array) then if self~holdsCell(x~v, c) then return .true
  end
  return .false
::method e_realloc private unguarded
  use strict arg a
  n = self~convert(a[2], "ulong")
  if self~isNull(a[1]) then return self~grant(n, .false, "realloc")
  r = self~rawOf(a[1], "realloc")
  if r~freed > 0 then self~refuse("USE_AFTER_FREE", "heap" || r~number || ", freed on line" r~freed || ", is given to realloc")
  x = self~grant(n, .false, "realloc")
  if r~type \== "" then do
    p = self~shaped(x~v, "^" || r~type)
    do i = 1 to min(p~cells~items, r~run~items); self~moveCell(r~run[i], p~cells[i]); end
  end
  self~giveBack(r); return x
/* a value as it is, one that was never given included */
::method moveCell private unguarded
  use strict arg from, to
  if from~v~isA(.OcStruct) then do; if from~v \== to~v then self~pour(from~v, to~v); return; end
  if from~v~isA(.array) & from~t~left(1) == "[" then do; self~pourAll(from~v, to~v); return; end
  if from~home2 \== .nil then if \from~set then self~fromUnion(from)
  if from~home2 \== .nil & from~siblings == .nil then do; self~sharePart(from, to); to~set = from~set; to~v = from~v; end
  else if from~set then self~store(to, .OcV~new(from~t, from~v))
  else if to~set then do; to~set = .false; to~v = .nil; end
::method e_strdup private unguarded
  use strict arg a
  s = self~txt(a[1]); x = self~grant(s~length + 1, .false, "strdup"); p = .OcV~new("^char", self~shaped(x~v, "^char"))
  self~putText(p, s); return .OcV~new("cstr", p~v)
::method closeMore unguarded
  expose heap open
  do name over open~allIndexes~sort; f = open[name]; if name~left(3) \== "std" & \f["shut"] then self~note("FILE_OPEN", f["path"] || ", opened on line" f["line"] || ", is never closed", f["line"]); end
  self~closeMore:super
  do r over heap
    if r~freed = 0 then self~note("MEMORY_LEAK", r~bytes "bytes from" r~from "are never freed", r~line)
  end
::method runs private unguarded               /* two pointers as elements of one kind */
  use strict arg a, who
  if self~isNull(a[1]) | self~isNull(a[2]) then self~refuse("NULL_POINTER", who "is given NULL")
  p = a[1]; q = a[2]
  if q~t == "cstr" then q = .OcV~new("^char", self~convert(q, "^char"))
  if p~t == "cstr" then p = .OcV~new("^char", self~convert(p, "^char"))
  if q~v~isA(.OcRaw) & \p~v~isA(.OcRaw) then q = .OcV~new(p~t, self~shaped(q~v, "^" || p~v~cells[p~v~at]~t))
  if p~v~isA(.OcRaw) & \q~v~isA(.OcRaw) then p = .OcV~new(q~t, self~shaped(p~v, "^" || q~v~cells[q~v~at]~t))
  if p~v~isA(.OcRaw) then self~refuse("UNSUPPORTED", who "on memory that never had a type")
  n = self~convert(a[3], "ulong"); t = q~v~cells[q~v~at]~t; w = self~evSize(t)
  if p~v~cells[p~v~at]~t \== t then self~refuse("UNSUPPORTED", who "from" self~words(t) "to" self~words(p~v~cells[p~v~at]~t))
  if n // w \= 0 then self~refuse("UNSUPPORTED", who "of" n "bytes, which is no whole number of" self~words(t))
  do x over .array~of(p~v, q~v); if x~at + n % w - 1 > x~cells~items then self~refuse("OUT_OF_BOUNDS", who "of" n % w "element(s) goes past the end of" x~cells[1]~name || ", which has" x~cells~items - x~at + 1); end
  return .array~of(p~v, q~v, n % w)
::method e_memcpy private unguarded
  use strict arg a, who = "memcpy"
  r = self~runs(a, who); n = r[3]
  if who == "memcpy" & r[1]~cells == r[2]~cells & abs(r[1]~at - r[2]~at) < n then self~refuse("UB_OVERLAP", "memcpy between places that overlap: memmove allows it")
  back = r[1]~cells == r[2]~cells & r[1]~at > r[2]~at
  do i = 0 to n - 1; k = i; if back then k = n - 1 - i; self~moveCell(r[2]~cells[r[2]~at + k], r[1]~cells[r[1]~at + k]); end
  return a[1]
::method e_memmove private unguarded
  use strict arg a
  return self~e_memcpy(a, "memmove")
::method e_memcmp private unguarded
  use strict arg a
  r = self~runs(a, "memcmp")
  if self~evSize(r[1]~cells[r[1]~at]~t) \= 1 then self~refuse("UNSUPPORTED", "memcmp of anything but characters")
  do i = 0 to r[3] - 1
    d = self~wrap(self~load(r[1]~cells[r[1]~at + i])~v, "uchar") - self~wrap(self~load(r[2]~cells[r[2]~at + i])~v, "uchar"); if d \= 0 then return .OcV~new("int", d)
  end
  return .OcV~new("int", 0)
::method e_bsearch private unguarded
  use strict arg a
  p = a[2]~v; if \p~isA(.OcPtr) then self~refuse("NULL_POINTER", "bsearch in NULL")
  n = self~convert(a[3], "ulong"); if n = 0 then return .OcV~new("^void", .nil); t = p~cells[p~at]~t
  if self~convert(a[4], "ulong") \= self~evSize(t) then self~refuse("OUT_OF_BOUNDS", "bsearch is told that an element has" a[4]~v "bytes, and" self~words(t) "has" self~evSize(t))
  if p~at + n - 1 > p~cells~items then self~refuse("OUT_OF_BOUNDS", "bsearch among" n "elements of" p~cells~items - p~at + 1)
  f = self~convert(a[5], "!int"); lo = 0
  do while n > 0
    m = lo + n % 2; q = .OcV~new("^void", .OcPtr~new(p~cells, p~at + m)); v = self~callFn(f, .array~of(.OcV~new("^void", a[1]~v), q))~v
    if v = 0 then return q; if v > 0 then do; lo = m + 1; n = n - 1; end; n = n % 2
  end
  return .OcV~new("^void", .nil)
::method e_qsort private unguarded
  use strict arg a
  p = a[1]~v; if \p~isA(.OcPtr) then self~refuse("NULL_POINTER", "qsort of NULL")
  n = self~convert(a[2], "ulong"); t = p~cells[p~at]~t
  if self~convert(a[3], "ulong") \= self~evSize(t) then self~refuse("OUT_OF_BOUNDS", "qsort is told that an element has" a[3]~v "bytes, and" self~words(t) "has" self~evSize(t))
  if p~at + n - 1 > p~cells~items then self~refuse("OUT_OF_BOUNDS", "qsort of" n "elements of" p~cells~items - p~at + 1)
  f = self~convert(a[4], "!int"); l = .array~new
  tmp = self~newArray("[" || n || "]" || t, "qsort's copy"); do i = 1 to n; self~moveCell(p~cells[p~at + i - 1], tmp[i]); l~append(i); end
  l = self~merged(l, tmp, f)
  do i = 1 to n; self~moveCell(tmp[l[i]], p~cells[p~at + i - 1]); end
  return self~void
::method merged private unguarded
  use strict arg l, cells, f
  if l~items < 2 then return l
  m = l~items % 2; x = self~merged(l~section(1, m), cells, f); y = self~merged(l~section(m + 1), cells, f); r = .array~new; i = 1; j = 1
  do while i <= x~items & j <= y~items
    v = self~callFn(f, .array~of(.OcV~new("^void", .OcPtr~new(cells, x[i])), .OcV~new("^void", .OcPtr~new(cells, y[j]))))
    if v~v > 0 then do; r~append(y[j]); j = j + 1; end; else do; r~append(x[i]); i = i + 1; end
  end
  do i = i to x~items; r~append(x[i]); end; do j = j to y~items; r~append(y[j]); end
  return r

/* ---- C text ---- */
::method e_strncpy private unguarded
  use strict arg a
  s = self~txt(a[2]); n = self~convert(a[3], "ulong"); q = self~convert(a[1], "^char"); if q == .nil then self~refuse("NULL_POINTER", "strncpy to NULL")
  if q~at + n - 1 > q~cells~items then self~refuse("OUT_OF_BOUNDS", "strncpy writes" n "characters to" q~cells[1]~name || ", which has room for" q~cells~items - q~at + 1)
  ends = .false; if q~at + n <= q~cells~items then if q~cells[q~at + n]~isA(.OcCell) then if q~cells[q~at + n]~set then ends = q~cells[q~at + n]~v = 0      /* sizeof - 1, and a zero behind it */
  if s~length >= n & \ends then self~note("NO_ROOM_FOR_ZERO", "strncpy of" s~length "characters into" n "leaves no zero at the end")
  t = s~left(n, "00"x); do i = 1 to n; self~store(q~cells[q~at + i - 1], .OcV~new("int", t~subchar(i)~c2d)); end
  return a[1]
::method e_strncat private unguarded
  use strict arg a
  s = self~txt(a[2]); self~putText(a[1], self~txt(a[1]) || s~left(min(s~length, self~convert(a[3], "ulong")))); return a[1]
::method onward private unguarded             /* a place in a C text, or NULL */
  use strict arg x, p
  if p = 0 then return .OcV~new("cstr", .nil)
  return self~arith("+", .OcV~new("cstr", self~convert(x, "cstr")), .OcV~new("long", p - 1))
::method e_strstr private unguarded
  use strict arg a
  f = self~txt(a[2]); if f == "" then return a[1]
  return self~onward(a[1], self~txt(a[1])~pos(f))
::method e_strrchr private unguarded
  use strict arg a
  return self~onward(a[1], (self~txt(a[1]) || "00"x)~lastPos(self~wrap(a[2]~v, "uchar")~d2c(1)))
::method e_strcspn private unguarded
  use strict arg a
  s = self~txt(a[1]); f = self~txt(a[2]); if f == "" then return .OcV~new("ulong", s~length)
  p = s~verify(f, "M"); if p = 0 then p = s~length + 1; return .OcV~new("ulong", p - 1)
::method e_strspn private unguarded
  use strict arg a
  s = self~txt(a[1]); f = self~txt(a[2]); if f == "" then return .OcV~new("ulong", 0)
  p = s~verify(f); if p = 0 then p = s~length + 1; return .OcV~new("ulong", p - 1)
::method e_strtok private unguarded
  expose strtokAt
  use strict arg a
  x = a[1]; if x~v == .nil then x = strtokAt
  if x == .nil then return .OcV~new("cstr", .nil)
  s = self~txt(x); f = self~txt(a[2]); p = s~verify(f)
  if p = 0 then do; strtokAt = .nil; return .OcV~new("cstr", .nil); end
  start = self~onward(x, p); e = s~verify(f, "M", p)
  if e = 0 then do; strtokAt = .nil; return start; end
  q = self~convert(x, "^char"); if q~cells[q~at]~const then self~refuse("CONST", "strtok writes into a string literal")
  self~store(q~cells[q~at + e - 1], .OcV~new("int", 0)); strtokAt = .OcV~new("cstr", .OcPtr~new(q~cells, q~at + e))
  return start
::method numberAt private unguarded           /* text, base: value and length of what was read */
  use strict arg s, base = 10
  p = s~verify(" " || "090a0b0c0d"x); if p = 0 then return .array~of("", 0)
  q = p; sign = ""; if "+-"~pos(s~substr(q, 1)) > 0 & q <= s~length then do; sign = s~subchar(q); q = q + 1; end
  if (base = 16 | base = 0) & s~substr(q, 2)~lower == "0x" & "0123456789abcdef"~pos(s~substr(q + 2, 1)~lower) > 0 & s~length > q + 1 then do; q = q + 2; base = 16; end
  else if base = 0 then do; base = 10; if s~substr(q, 1) == "0" then base = 8; end
  digits = "0123456789abcdefghijklmnopqrstuvwxyz"~left(base); n = 0; e = q
  do while e <= s~length; d = digits~pos(s~subchar(e)~lower); if d = 0 then leave; n = n * base + d - 1; e = e + 1; end
  if e = q then return .array~of("", 0)
  if sign == "-" then n = -n
  return .array~of(n, e - 1)
::method realAt private unguarded
  use strict arg s
  p = s~verify(" " || "090a0b0c0d"x); if p = 0 then return .array~of("", 0)
  q = p; if "+-"~pos(s~substr(q, 1)) > 0 then q = q + 1
  if s~substr(q, 2)~lower == "0x" then do              /* a number written in base 16, 0x1.8p3 */
    h = "0123456789abcdef"; e = q + 2; v = 0; k = 0; n = 0; numeric digits 60
    do while e <= s~length
      c = s~subchar(e)~lower; if c == "." & k = 0 then do; k = 1; e = e + 1; iterate; end
      if h~pos(c) = 0 then leave
      v = v * 16 + h~pos(c) - 1; n = n + 1; if k > 0 then k = k * 16; e = e + 1
    end
    if n > 0 then do
      if k > 0 then v = v / k
      if s~substr(e, 1)~lower == "p" then do
        x = e + 1; if "+-"~pos(s~substr(x, 1)) > 0 then x = x + 1; y = x
        do while "0123456789"~pos(s~substr(y, 1)) > 0 & y <= s~length; y = y + 1; end
        if y > x then do; w = s~substr(e + 1, y - e - 1); if abs(w) > 1100 then self~refuse("UNSUPPORTED", "a number with p" || w); v = v * 2 ** w; e = y; end
      end
      if q > p then if s~subchar(q - 1) == "-" then v = -v
      return .array~of(v, e - 1)
    end
  end
  h = s~substr(q, 8)~lower; g = ""; if q > p then if s~subchar(p) == "-" then g = "-"     /* inf, infinity, nan */
  if h == "infinity" then return .array~of(g"INF", q + 7)
  if h~left(3) == "inf" then return .array~of(g"INF", q + 2)
  if h~left(3) == "nan" then return .array~of("NAN", q + 2)
  e = q; do while s~substr(e, 1)~datatype("W") & s~substr(e, 1) \== " "; e = e + 1; end; n = e - q
  if s~substr(e, 1) == "." then do; e = e + 1; do while s~substr(e, 1)~datatype("W") & s~substr(e, 1) \== " "; e = e + 1; n = n + 1; end; end
  if n = 0 then return .array~of("", 0)
  if s~substr(e, 1)~lower == "e" then do
    x = e + 1; if "+-"~pos(s~substr(x, 1)) > 0 then x = x + 1
    if s~substr(x, 1)~datatype("W") & s~substr(x, 1) \== " " then do; do while s~substr(x, 1)~datatype("W") & s~substr(x, 1) \== " "; x = x + 1; end; e = x; end
  end
  t = s~substr(p, e - p); if t~right(1) == "." then t = t || "0"
  if t = 0 & t~left(1) == "-" then return .array~of("-0", e - 1)
  return .array~of(t + 0, e - 1)
::method toNumber private unguarded
  use strict arg a, t, base
  s = self~txt(a[1]); r = self~numberAt(s, base); n = r[1]; if n == "" then n = 0
  if a~items > 1 then if \self~isNull(a[2]) then self~store(self~pointed(a[2]), self~onward(a[1], r[2] + 1))
  l = .OcInt~range(t); if n < l[1] then n = l[1]; if n > l[2] then n = l[2]
  return .OcV~new(t, n)
::method e_strtol private unguarded
  use strict arg a
  return self~toNumber(a, "long", self~convert(a[3], "int"))
::method e_strtoul private unguarded
  use strict arg a
  return self~toNumber(a, "ulong", self~convert(a[3], "int"))
::method e_atol private unguarded
  use strict arg a
  return self~toNumber(a~section(1, 1), "long", 10)
::method e_strtod private unguarded
  use strict arg a
  s = self~txt(a[1]); r = self~realAt(s); n = r[1]; if n == "" then n = 0
  if a~items > 1 then if \self~isNull(a[2]) then self~store(self~pointed(a[2]), self~onward(a[1], r[2] + 1))
  return .OcV~new("double", .OcFloat~round(n))
::method e_atof private unguarded
  use strict arg a
  return self~e_strtod(a~section(1, 1))
::method kindOfChar private unguarded
  use strict arg a, set
  v = a[1]~v; if v < 0 | v > 127 then return .OcV~new("int", 0)
  return .OcV~new("int", set~pos(v~d2c) > 0)
::constant upperOnes "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
::constant lowerOnes "abcdefghijklmnopqrstuvwxyz"
::constant digitOnes "0123456789"
::method e_isalnum private unguarded
  use strict arg a
  return self~kindOfChar(a, self~upperOnes || self~lowerOnes || self~digitOnes)
::method e_isupper private unguarded
  use strict arg a
  return self~kindOfChar(a, self~upperOnes)
::method e_islower private unguarded
  use strict arg a
  return self~kindOfChar(a, self~lowerOnes)
::method e_isxdigit private unguarded
  use strict arg a
  return self~kindOfChar(a, self~digitOnes || "abcdefABCDEF")
::method e_ispunct private unguarded
  use strict arg a
  return self~kindOfChar(a, xrange("!", "/") || xrange(":", "@") || xrange("[", "`") || xrange("{", "~"))
::method e_isprint private unguarded
  use strict arg a
  return self~kindOfChar(a, xrange(" ", "~"))

/* ---- input and output ---- */
::method inputLeft unguarded
  expose at reading
  if reading \== .nil then return self~files[reading["path"]]~substr(reading["at"])
  return self~input~substr(at)
::method take unguarded
  expose at reading ends
  use strict arg n
  s = self~inputLeft; if n > s~length then do; if reading == .nil then ends = .true; else reading["ends"] = .true; end
  s = s~left(min(n, s~length)); if reading == .nil then at = at + s~length; else reading["at"] = reading["at"] + s~length
  return s
::method stream private unguarded             /* which of the three */
  use strict arg x, who
  if x~t \== "^FILE" then self~refuse("TYPE", who "is given" self~words(x~t) "for a file")
  if x~v == .nil then self~refuse("NULL_POINTER", who "on a file that is NULL")
  return x~v~cells[1]~name
::method fromInput private unguarded
  expose reading
  use strict arg x, who
  reading = self~opened(x, who)
  if reading == .nil then do; if self~stream(x, who) \== "stdin" then self~refuse("TYPE", who "from" self~stream(x, who)); return; end
  if reading["mode"] == "w" | reading["mode"] == "a" then self~refuse("TYPE", who "from a file opened only for writing")
::method toOutput private unguarded
  use strict arg x, who, s
  select case self~stream(x, who)
    when "stdout" then self~write(s)
    when "stderr" then self~errorText(s)
    when "stdin" then self~refuse("TYPE", who "to stdin")
    otherwise do
      f = self~opened(x, who); if f["mode"] == "r" then self~refuse("TYPE", who "to a file opened only for reading")
      t = self~files[f["path"]]; if f["mode"]~left(1) == "a" then f["at"] = t~length + 1
      self~files[f["path"]] = t~left(f["at"] - 1) || s || t~substr(f["at"] + s~length); f["at"] = f["at"] + s~length
    end
  end
::method errorText private unguarded          /* the log takes whole lines */
  expose errorLine
  use strict arg s
  if \var("errorLine") then errorLine = ""
  errorLine = errorLine || s
  do while errorLine~pos("0a"x) > 0; parse var errorLine l "0a"x errorLine; self~logLine(l); end
::method e_getchar private unguarded
  expose reading
  use strict arg a
  reading = .nil; return self~nextChar
::method nextChar private unguarded
  s = self~take(1); if s == "" then return .OcV~new("int", -1)
  return .OcV~new("int", s~c2d)
::method e_getc private unguarded
  use strict arg a
  self~fromInput(a[1], "getc"); return self~nextChar
::method e_fgetc private unguarded
  use strict arg a
  self~fromInput(a[1], "fgetc"); return self~nextChar
::method e_gets private unguarded
  use strict arg a
  self~refuse("OUT_OF_BOUNDS", "gets cannot know how much room there is, and is gone from C since 2011: fgets does")
::method e_fgets private unguarded
  use strict arg a
  self~fromInput(a[3], "fgets"); n = self~convert(a[2], "int"); l = self~inputLeft
  if l == "" | n < 2 then do; self~take(1); return .OcV~new("cstr", .nil); end
  p = l~pos("0a"x); if p = 0 then p = l~length + 1
  s = self~take(min(p, n - 1)); self~putText(a[1], s, n); return .OcV~new("cstr", self~convert(a[1], "cstr"))
::method e_fputs private unguarded
  use strict arg a
  self~toOutput(a[2], "fputs", self~txt(a[1])); return .OcV~new("int", 1)
::method e_fputc private unguarded
  use strict arg a
  self~toOutput(a[2], "fputc", self~wrap(a[1]~v, "uchar")~d2c); return a[1]
::method e_putc private unguarded
  use strict arg a
  return self~e_fputc(a)
::method e_fprintf private unguarded
  use strict arg a
  s = self~format(self~txt(a[2]), a, 3); self~toOutput(a[1], "fprintf", s); return .OcV~new("int", s~length)
::method e_scanf private unguarded
  expose reading
  use strict arg a
  reading = .nil; return self~scanNow(self~txt(a[1]), a, 2)
::method scanNow private unguarded
  use strict arg f, a, from
  l = self~inputLeft; r = self~scanned(l, f, a, from); n = r[2]; if n >= l~length & (f~right(1) \== "c" | l == "") then n = l~length + 1; self~take(n); return .OcV~new("int", r[1])
::method e_sscanf private unguarded
  use strict arg a
  return .OcV~new("int", self~scanned(self~txt(a[1]), self~txt(a[2]), a, 3)[1])
/* how many were read, and how far */
::method scanned private unguarded
  use strict arg s, f, args, next
  sp = " " || "090a0b0c0d"x; p = 1; i = 1; got = 0; n = s~length
  do while i <= f~length
    c = f~subchar(i)
    if sp~pos(c) > 0 then do; p = self~skipped(s, p, sp); i = i + 1; iterate; end
    if c \== "%" then do; if s~substr(p, 1) \== c | p > n then return .array~of(self~ended(got, p, n), p - 1); p = p + 1; i = i + 1; iterate; end
    i = i + 1; mute = .false; if f~substr(i, 1) == "*" then do; mute = .true; i = i + 1; end
    e = f~verify("0123456789", "N", i); if e = 0 then self~refuse("FORMAT", "a % at the end of the format"); width = f~substr(i, e - i); i = e
    l = ""; do while "hlLqzj"~pos(f~substr(i, 1)) > 0 & i <= f~length; l = l || f~subchar(i); i = i + 1; end
    c = f~substr(i, 1); i = i + 1; set = ""; out = .false
    if c == "%" then do; p = self~skipped(s, p, sp); if s~substr(p, 1) \== "%" then return .array~of(got, p - 1); p = p + 1; iterate; end
    if c == "[" then do
      if f~substr(i, 1) == "^" then do; out = .true; i = i + 1; end
      e = f~pos("]", i + 1); if e = 0 then self~refuse("FORMAT", "%[ without ]"); set = self~spelled(f~substr(i, e - i)); i = e + 1
    end
    if c \== "c" & c \== "[" & c \== "n" then p = self~skipped(s, p, sp)
    if p > n & c \== "n" then return .array~of(self~ended(got, p, n), p - 1)
    rest = s~substr(p); if width \== "" then rest = rest~left(min(width, rest~length)); v = ""; used = 0
    select
      when "diuxXo"~pos(c) > 0 then do; base = 10; if c~lower == "x" then base = 16; if c == "o" then base = 8; if c == "i" then base = 0; r = self~numberAt(rest, base); v = r[1]; used = r[2]; end
      when "feEgG"~pos(c) > 0 then do; r = self~realAt(rest); v = r[1]; used = r[2]; end
      when c == "s" then do; e = rest~verify(sp, "M"); if e = 0 then e = rest~length + 1; v = rest~left(e - 1); used = e - 1; end
      when c == "c" then do; w = 1; if width \== "" then w = width; v = rest~left(w); used = w; end
      when c == "[" then do; e = rest~verify(set); if out then e = rest~verify(set, "M"); if e = 0 then e = rest~length + 1; v = rest~left(e - 1); used = e - 1; end
      when c == "n" then v = p - 1
      otherwise self~refuse("FORMAT", "%" || c "is not a format of scanf that this interpreter has")
    end
    if used = 0 & c \== "n" then return .array~of(got, p - 1)
    p = p + used
    if mute then iterate
    if next > args~items then self~refuse("FORMAT", "scanf's format asks for more places than it is given")
    x = args[next]; next = next + 1
    if x~t~left(1) \== "^" & x~t \== "cstr" then self~refuse("FORMAT", "scanf wants a pointer for %" || l || c "and is given" self~words(x~t) || ": the & is missing")
    if c == "s" | c == "[" then do
      if width == "" then self~note("NO_WIDTH", "%" || c "in scanf without a width writes as much as there is, however little room")
      self~putText(x, v)
    end
    else if c == "c" then do; q = self~convert(x, "^char"); if q~at + used - 1 > q~cells~items then self~refuse("OUT_OF_BOUNDS", "%c writes past the end of" q~cells[1]~name); do k = 1 to used; self~store(q~cells[q~at + k - 1], .OcV~new("int", v~subchar(k)~c2d)); end; end
    else do
      cell = self~pointed(x); t = "int"; if l == "l" | l == "ll" | "qzj"~pos(l) > 0 & l \== "" then t = "long"; if l == "h" then t = "short"; if l == "hh" then t = "char"
      if "uxXo"~pos(c) > 0 then t = "u" || t
      if "feEgG"~pos(c) > 0 then do; t = "float"; if l == "l" then t = "double"; end
      if self~evSize(cell~t) \= self~evSize(t) | self~whole(cell~t) \= self~whole(t) then self~refuse("FORMAT", "scanf's %" || l || c "writes" self~words(t) || ", and" cell~name "is" self~words(cell~t))
      if self~whole(t) then self~store(cell, .OcV~new(t, self~wrap(v, t)))
      else do; bits = 53; if t == "float" then bits = 24; self~store(cell, .OcV~new(t, .OcFloat~round(v, bits))); end
    end
    if c \== "n" then got = got + 1
  end
  return .array~of(got, p - 1)
::method skipped private unguarded
  use strict arg s, p, sp
  if p > s~length then return p
  q = s~verify(sp, "N", p); if q = 0 then q = s~length + 1
  return q
::method ended private unguarded
  use strict arg got, p, n
  if got = 0 & p > n then return -1
  return got
::method spelled private unguarded            /* a-z in a set */
  use strict arg x
  r = ""; i = 1
  do while i <= x~length
    if x~substr(i + 1, 1) == "-" & i + 2 <= x~length then do; r = r || xrange(x~subchar(i), x~subchar(i + 2)); i = i + 3; end
    else do; r = r || x~subchar(i); i = i + 1; end
  end
  return r

/* ---- chance and time: made up, and the same in every run ---- */
::method chance unguarded
  expose seed
  use strict arg n
  self~note("RANDOM", "numbers by chance are made up here and the same in every run")
  seed = (seed * 48271 + 11) // 2147483647
  return seed // n
::method e_rand private unguarded
  use strict arg a
  return .OcV~new("int", self~chance(2147483647))
::method e_random private unguarded
  use strict arg a
  return .OcV~new("long", self~chance(2147483647))
::method e_srand private unguarded
  expose seed
  use strict arg a
  seed = a[1]~v // 2147483647; if seed <= 0 then seed = 1; return self~void
::method e_srandom private unguarded
  use strict arg a
  return self~e_srand(a)
::method e_arc4random private unguarded
  use strict arg a
  return .OcV~new("uint", self~chance(2147483647) * 2 + self~chance(2))
::method e_arc4random_uniform private unguarded
  use strict arg a
  n = self~convert(a[1], "uint"); if n < 2 then return .OcV~new("uint", 0)
  return .OcV~new("uint", self~chance(2147483647) // n)
::method e_time private unguarded
  use strict arg a
  v = self~xc_nsdate_date(.nil, .array~new)~v~data~v~floor
  if a~items > 0 then if \self~isNull(a[1]) then self~store(self~pointed(a[1]), .OcV~new("long", v))
  return .OcV~new("long", v)
::method e_clock private unguarded
  use strict arg a
  if self~clockIsReal then return .OcV~new("ulong", self~clockWorked); self~note("CLOCK", "the time here is made up: it is counted in the steps of the program"); return .OcV~new("ulong", self~steps)

/* ---- mathematics: worked out to 50 digits, then rounded once ---- */
::constant PI "3.14159265358979323846264338327950288419716939937510582097494459230781640628620899"
::constant LN2 "0.693147180559945309417232121458176568075500134360255254120680009493393621969694716"
::method real private unguarded
  use strict arg a, i = 1
  return self~convert(a[i], "double")
::method dbl2 private unguarded
  use strict arg v
  return .OcV~new("double", .OcFloat~round(v))
::method outside2 private unguarded
  use strict arg what
  self~refuse("FLOAT_RANGE", what "is not a number (NaN) or infinite, which this interpreter does not have")
::method exp2 private unguarded
  use strict arg x
  numeric digits 70
  if x > 709.8 then self~outside2("exp of so large a number")
  if x < -745 then return 0
  k = (x / self~LN2)~format(, 0); r = x - k * self~LN2; s = 1; t = 1
  do i = 1 to 80; t = t * r / i; s = s + t; if abs(t) < 1e-65 then leave; end
  if k < 0 then return s / 2 ** (-k)
  return s * 2 ** k
::method ln private unguarded
  use strict arg x
  numeric digits 70
  k = 0; m = x
  if m > 1 then do while m > 1.5; m = m / 2; k = k + 1; end
  else do while m < 0.75; m = m * 2; k = k - 1; end
  z = (m - 1) / (m + 1); q = z * z; s = 0; t = z
  do i = 1 by 2 to 400; s = s + t / i; t = t * q; if abs(t) < 1e-65 then leave; end
  return 2 * s + k * self~LN2
::method sine private unguarded
  use strict arg x
  numeric digits 90
  p = self~PI; k = (x / (2 * p))~format(, 0); r = x - k * 2 * p; s = 0; t = r
  if abs(x) > 1e15 then self~refuse("UNSUPPORTED", "sin and cos of numbers beyond 1e15")
  do i = 1 to 120; s = s + t; t = -t * r * r / ((2 * i) * (2 * i + 1)); if abs(t) < 1e-70 then leave; end
  return s
::method arcTan private unguarded
  use strict arg x
  numeric digits 70
  h = 1; do while abs(x) > 0.1; x = x / (1 + self~sqrt2(1 + x * x)); h = h * 2; end
  s = 0; t = x; q = x * x
  do i = 1 by 2 to 400; s = s + t / i; t = -t * q; if abs(t) < 1e-66 then leave; end
  return s * h
::method sqrt2 private unguarded
  use strict arg v
  numeric digits 75
  if v = 0 then return 0
  parse value format(v, 1, 5, , 0) with "E" e; if e == "" then e = 0
  x = 10 ** (e % 2); do 200; y = (x + v / x) / 2; if abs(y - x) <= abs(y) * 1e-70 then leave; x = y; end
  return y
::method e_sin private unguarded
  use strict arg a
  return self~dbl2(self~sine(self~real(a)))
::method e_cos private unguarded
  use strict arg a
  numeric digits 90; return self~dbl2(self~sine(self~real(a) + self~PI / 2))
::method e_tan private unguarded
  use strict arg a
  numeric digits 90; return self~dbl2(self~sine(self~real(a)) / self~sine(self~real(a) + self~PI / 2))
::method e_atan private unguarded
  use strict arg a
  return self~dbl2(self~arcTan(self~real(a)))
::method e_atan2 private unguarded
  use strict arg a
  numeric digits 70; y = self~real(a); x = self~real(a, 2)
  select
    when x = 0 & y = 0 then return self~dbl2(0)
    when x > 0 then return self~dbl2(self~arcTan(y / x))
    when x = 0 then return self~dbl2(y~sign * self~PI / 2)
    when y >= 0 then return self~dbl2(self~arcTan(y / x) + self~PI)
    otherwise return self~dbl2(self~arcTan(y / x) - self~PI)
  end
::method e_asin private unguarded
  use strict arg a
  numeric digits 70; x = self~real(a); if abs(x) > 1 then self~outside2("asin beyond 1")
  if abs(x) = 1 then return self~dbl2(x * self~PI / 2)
  return self~dbl2(self~arcTan(x / self~sqrt2(1 - x * x)))
::method e_acos private unguarded
  use strict arg a
  numeric digits 70; x = self~real(a); if abs(x) > 1 then self~outside2("acos beyond 1")
  if abs(x) = 1 then return self~dbl2((1 - x) * self~PI / 2)
  return self~dbl2(self~PI / 2 - self~arcTan(x / self~sqrt2(1 - x * x)))
::method e_exp private unguarded
  use strict arg a
  return self~dbl2(self~exp2(self~real(a)))
::method e_sinh private unguarded
  use strict arg a
  numeric digits 70; x = self~real(a); return self~dbl2((self~exp2(x) - self~exp2(-x)) / 2)
::method e_cosh private unguarded
  use strict arg a
  numeric digits 70; x = self~real(a); return self~dbl2((self~exp2(x) + self~exp2(-x)) / 2)
::method e_tanh private unguarded
  use strict arg a
  numeric digits 70; x = self~real(a); if abs(x) > 40 then return self~dbl2(x~sign); u = self~exp2(x); v = self~exp2(-x); return self~dbl2((u - v) / (u + v))
::method lnOf private unguarded
  use strict arg a, w
  x = self~real(a); if x <= 0 then self~outside2(w "of" x)
  return self~ln(x)
::method e_log private unguarded
  use strict arg a
  return self~dbl2(self~lnOf(a, "log"))
::method e_log10 private unguarded
  use strict arg a
  numeric digits 70; return self~dbl2(self~lnOf(a, "log10") / self~ln(10))
::method e_log2 private unguarded
  use strict arg a
  numeric digits 70; return self~dbl2(self~lnOf(a, "log2") / self~LN2)
::method e_pow private unguarded
  use strict arg a
  numeric digits 70; x = self~real(a); y = self~real(a, 2)
  if y = 0 then return self~dbl2(1)
  if x = 0 & y < 0 then self~outside2("0 to a negative power")
  if x = 0 then return self~dbl2(0)
  if y = y % 1 & abs(y) <= 1000 then do; numeric digits 420; return self~dbl2(x ** (y % 1)); end
  if x < 0 & y \= y % 1 then self~outside2("a negative number to a fraction")
  s = 1; if x < 0 then if (y % 1) // 2 \= 0 then s = -1
  return self~dbl2(s * self~exp2(y * self~ln(abs(x))))
::method e_cbrt private unguarded
  use strict arg a
  numeric digits 70; x = self~real(a); if x = 0 then return self~dbl2(0)
  return self~dbl2(x~sign * self~exp2(self~ln(abs(x)) / 3))
::method e_hypot private unguarded
  use strict arg a
  numeric digits 70; return self~dbl2(self~sqrt2(self~real(a) ** 2 + self~real(a, 2) ** 2))
::method e_fmax private unguarded
  use strict arg a
  return .OcV~new("double", max(self~real(a), self~real(a, 2)))
::method e_fmin private unguarded
  use strict arg a
  return .OcV~new("double", min(self~real(a), self~real(a, 2)))
::method e_trunc private unguarded
  use strict arg a
  numeric digits 420; x = self~real(a); return .OcV~new("double", x % 1)
::method e_rint private unguarded
  use strict arg a
  numeric digits 420; x = self~real(a); i = x % 1; r = abs(x - i)
  if r > 0.5 | (r = 0.5 & i // 2 \= 0) then i = i + x~sign;
  return .OcV~new("double", i)
::method e_lround private unguarded
  use strict arg a
  numeric digits 420; x = self~real(a); i = x % 1; if abs(x - i) >= 0.5 then i = i + x~sign
  return .OcV~new("long", i)

/* ---- small things of Foundation ---- */
::method e_NSStringFromProtocol private unguarded
  use strict arg a
  return .OcV~new("@NSString", self~strObj(a[1]~v~string))
::method e_NSEqualRanges private unguarded
  use strict arg a
  return .OcV~new("bool", self~field(a[1]~v, "location") = self~field(a[2]~v, "location") & self~field(a[1]~v, "length") = self~field(a[2]~v, "length"))
::method e_NSLocationInRange private unguarded
  use strict arg a
  l = self~field(a[2]~v, "location"); x = self~convert(a[1], "ulong"); return .OcV~new("bool", x >= l & x < l + self~field(a[2]~v, "length"))
::method e_NSUnionRange private unguarded
  use strict arg a
  l1 = self~field(a[1]~v, "location"); l2 = self~field(a[2]~v, "location"); s = min(l1, l2); e = max(l1 + self~field(a[1]~v, "length"), l2 + self~field(a[2]~v, "length")); return self~range2(s, e - s)
::method e_NSIntersectionRange private unguarded
  use strict arg a
  l1 = self~field(a[1]~v, "location"); l2 = self~field(a[2]~v, "location"); s = max(l1, l2); e = min(l1 + self~field(a[1]~v, "length"), l2 + self~field(a[2]~v, "length")); if e <= s then return self~range2(0, 0); return self~range2(s, e - s)
::method e_NSTemporaryDirectory private unguarded
  use strict arg a
  return .OcV~new("@NSString", self~strObj("/tmp/"))
::method e_NSHomeDirectory private unguarded
  use strict arg a
  return .OcV~new("@NSString", self~strObj("/home/user"))

/* ---- the files of a run ---- the current directory is /home/user: u.txt, ./u.txt and /home/user/u.txt are one file. Code: Claude (Sonnet 5.6), v0.36 */
::class OcFiles subclass directory public
::method key
  use strict arg p
  if \p~isA(.string) then return p
  if p~left(11) == "/home/user/" & p~length > 11 then p = p~substr(12)
  do while p~left(2) == "./" & p~length > 2; p = p~substr(3); end
  if p == "/home/user" | p == "/home/user/" | p == "./" then return "."
  return p
::method under                                             /* what follows folder p in key k; "" for p itself; .nil if k is not in it */
  use strict arg k, p
  q = self~key(p)
  if q == "." then do; if k~left(1) == "/" then return .nil; return k; end
  if k == q then return ""
  if k~startsWith(q || "/") then return k~substr(q~length + 2)
  return .nil
::method put
  use strict arg v, k
  self~put:super(v, self~key(k))
::method "[]="
  use strict arg v, k
  self~put:super(v, self~key(k))
::method at
  use strict arg k
  return self~at:super(self~key(k))
::method "[]"
  use strict arg k
  return self~at:super(self~key(k))
::method hasIndex
  use strict arg k
  return self~hasIndex:super(self~key(k))
::method remove
  use strict arg k
  return self~remove:super(self~key(k))
