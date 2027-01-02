/* OcParse.cls -- Objective-C tokens to a tree.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  Types are strings: int uint short ushort char uchar long ulong bool float
 *  double int128 uint128 void; @ (id), @Name, # (Class), : (SEL), cstr
 *  (char *), ^T (pointer), ?R (block answering R), !R (pointer to a function),
 *  ~R (a function), {Name} (struct), [n]T (array; [*] by what it is given,
 *  [?n] worked out when it is met).
 */
::requires "OcLex.cls"
::options digits 60

::class OcN public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute k unguarded
::attribute line unguarded
::attribute a unguarded
::attribute b unguarded
::attribute c unguarded
::attribute d unguarded
::attribute ev get unguarded
::attribute do get unguarded
::attribute deep unguarded          /* a call: how far it stands in its statement */
::attribute walked unguarded
::method init unguarded
  expose k line a b c d ev do deep walked
  use strict arg k, line, a = "", b = "", c = "", d = ""
  deep = 0; walked = .nil; ev = "EV_" || k~upper; do = "DO_" || k~upper        /* what the engine calls for it */

/* what a function takes; more: it ends with ... */
::class OcParams public subclass Array
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute more unguarded
::attribute old unguarded           /* add(a, b) int a, b; { */
::method init unguarded
  expose more old
  more = .false; old = .false; self~init:super

/* the fields of a struct: arrays of type, name, 1 in a union, and bits. A
   struct or union without a name stands in it as a field #n */
::class OcFields public subclass Array
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute packed unguarded
::attribute aligned unguarded
::attribute consts unguarded
::method init unguarded
  expose packed aligned consts
  packed = .false; aligned = 0; consts = .directory~new; self~init:super

/* how many bytes a type has, and where the fields of a struct lie */
::class OcLayout public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::method init unguarded
  expose structs known
  use strict arg structs
  known = .identityTable~new
::method size unguarded
  use strict arg t
  select
    when wordpos(t, "bool char uchar") > 0 then return 1
    when wordpos(t, "short ushort") > 0 then return 2
    when wordpos(t, "int uint float") > 0 then return 4
    when wordpos(t, "int128 uint128") > 0 then return 16
    when t == "N" then return 20
    when t~left(1) == "[" then do; parse var t "[" n "]" of; if n == "*" then n = 0; return n * self~size(of); end
    when t~left(1) == "{" then return self~whole(t)[1]
    when t == "void" | t~left(1) == "~" then return 1
    otherwise return 8
  end
::method align unguarded
  use strict arg t
  if t~left(1) == "[" then return self~align(t~substr(t~pos("]") + 1))
  if t~left(1) == "{" then return self~whole(t)[2]
  return self~size(t)
/* size, alignment, and for each field: its first bit, its bits (0: bytes) */
::method whole unguarded
  expose structs known
  use strict arg t
  l = structs[t~substr(2, t~length - 2)]
  if known~hasIndex(l) then return known[l]
  at = 0; big = 1; end1 = 0; r = .array~new; tight = .false; most = 0; if l~isA(.OcFields) then if l~packed \== .false then do; most = l~packed; tight = most = 1; end
  do f over l
    a = self~align(f[1]); if most > 0 then a = min(a, most); w = 0; if f~items > 3 then w = -1
    if f[3] > 0 then at = 0
    if w < 0 then do                                       /* bits, one after another while they fit into their type */
      u = self~size(f[1]) * 8
      if f[4] = 0 then at = (at + u - 1) % u * u
      else if at // u + f[4] > u & \tight then at = (at + u - 1) % u * u
      if f[2] \== "" then big = max(big, a)
      r~append(.array~of(at, f[4])); at = at + f[4]
    end
    else do
      big = max(big, a); at = (at + a * 8 - 1) % (a * 8) * a * 8; r~append(.array~of(at, 0)); at = at + self~size(f[1]) * 8
    end
    end1 = max(end1, at)
  end
  if l~isA(.OcFields) then big = max(big, l~aligned)
  s = (end1 + 7) % 8; s = (s + big - 1) % big * big
  k = .array~of(s, big, r); if l~items > 0 then known[l] = k
  return k

/* a method or a function */
::class OcDef public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute name unguarded
::attribute kind unguarded          /* code getter setter */
::attribute ret unguarded
::attribute params unguarded        /* arrays of type, name */
::attribute body unguarded
::attribute cls unguarded
::attribute line unguarded
::attribute prop unguarded
::attribute walked unguarded
::attribute when unguarded          /* constructor destructor */
::attribute shown unguarded         /* int main(int, char **) */
::attribute as unguarded            /* what it answers, as @encode tells it */
::attribute told unguarded          /* the types class_addMethod was given, or .nil */
::method init unguarded
  expose name kind ret params body cls line prop walked when as shown told
  walked = .nil; when = ""; as = ""; shown = ""; told = .nil
  use strict arg name, kind, ret, params, body, line
  cls = .nil; prop = .nil
::method more unguarded                        /* takes any number after the named ones */
  expose params
  if params~isA(.OcParams) then return params~more
  return .false

/* a set that keeps its order */
::class OcNames public subclass Array
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::method put unguarded
  use strict arg x
  if \self~hasItem(x) then self~append(x)
::method hasIndex unguarded
  use strict arg x
  return self~hasItem(x)

::class OcClassDecl public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute name unguarded
::attribute superName unguarded
::attribute declared unguarded
::attribute implemented unguarded
::attribute ivars unguarded
::attribute props unguarded
::attribute protocols unguarded
::attribute imeth unguarded
::attribute cmeth unguarded
::attribute synth unguarded
::attribute synths unguarded        /* their names, in order */
::attribute dynamic unguarded
::attribute promised unguarded
::attribute line unguarded
::attribute root unguarded
::attribute bare unguarded          /* a root class that does not say it is meant to be one */
::attribute loads unguarded         /* + load of its categories */
::attribute parts unguarded         /* what each @implementation writes, in order: arrays of sign, name, OcDef; the class's own first */
::method init unguarded
  expose bare loads parts root name superName declared implemented ivars props protocols imeth cmeth synth synths dynamic promised line
  use strict arg name, line
  superName = ""; declared = .false; implemented = .false; root = .false; bare = .false; loads = .array~new; parts = .array~of(.array~new)
  ivars = .array~new; props = .array~new; protocols = .OcNames~new; synths = .array~new
  imeth = .directory~new; cmeth = .directory~new; synth = .directory~new; dynamic = .set~new; promised = .directory~new

::class OcParse public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-31"
::attribute classes get unguarded
::attribute functions get unguarded
::attribute globals get unguarded
::attribute enums get unguarded
::attribute enumKinds get unguarded
::attribute structs get unguarded
::attribute protocols get unguarded
::attribute unit get unguarded                          /* how many files were compiled */
::attribute arc get unguarded
::attribute layout get unguarded
::attribute jumps get unguarded                         /* does it use setjmp? */
::attribute aliases get unguarded
::attribute inner get unguarded                         /* selectors that answer a pointer into their object */
::attribute doubts get unguarded

::constant clibStructs "NSMapTableKeyCallBacks:hash=!ulong isEqual=!bool retain=!void release=!void describe=!@NSString notAKeyMarker=^void;NSMapTableValueCallBacks:retain=!void release=!void describe=!@NSString;NSHashTableCallBacks:hash=!ulong isEqual=!bool retain=!void release=!void describe=!@NSString;NSMapEnumerator:_pi=ulong _si=ulong _bs=^void;NSHashEnumerator:_pi=ulong _si=ulong _bs=^void;objc_super:receiver=@ super_class=#;option:name=cstr has_arg=int flag=^int val=int;objc_property_attribute_t:name=cstr value=cstr;tm:tm_sec=int tm_min=int tm_hour=int tm_mday=int tm_mon=int tm_year=int tm_wday=int tm_yday=int tm_isdst=int tm_gmtoff=long tm_zone=cstr;timeval:tv_sec=long tv_usec=int;timespec:tv_sec=long tv_nsec=long;timezone:tz_minuteswest=int tz_dsttime=int;stat:st_dev=int st_mode=ushort st_nlink=ushort st_ino=ulong st_uid=uint st_gid=uint st_rdev=int st_atimespec={timespec} st_mtimespec={timespec} st_ctimespec={timespec} st_birthtimespec={timespec} st_size=long st_blocks=long st_blksize=int st_flags=uint st_gen=uint st_lspare=int st_qspare=[2]long;mach_timebase_info:numer=uint denom=uint;os_unfair_lock:_os_unfair_lock_opaque=uint;pthread_mutex_t:__sig=long __opaque=[7]long;pthread_cond_t:__sig=long __opaque=[5]long;pthread_rwlock_t:__sig=long __opaque=[24]long;pthread_once_t:__sig=long __opaque=[1]long;pthread_attr_t:__sig=long __opaque=[7]long;pthread_mutexattr_t:__kind=int __more=[3]int"
::constant foundation "NSURLCache NSCachedURLResponse NSXMLNode NSXMLElement NSXMLDocument NSURLSession NSURLSessionConfiguration NSURLSessionTask NSURLSessionDataTask NSURLSessionUploadTask NSURLSessionDownloadTask NSURLResponse NSHTTPURLResponse NSURLConnection NSURLProtocol NSURLProtocolClientBox NSHTTPCookie NSHTTPCookieStorage NSPipe NSTask NSHost NSCalendarDate NSArchiver NSUnarchiver NSInvocationOperation NSDateComponentsFormatter NSDecimalNumberHandler NSFormatter NSUnit NSDimension NSUnitConverter NSUnitConverterLinear NSUnitLength NSUnitMass NSUnitDuration NSUnitEnergy NSUnitPower NSUnitSpeed NSUnitAngle NSUnitTemperature NSUnitPressure NSUnitArea NSUnitVolume NSMeasurement NSMeasurementFormatter NSLengthFormatter NSMassFormatter NSEnergyFormatter NSListFormatter NSRelativeDateTimeFormatter NSPersonNameComponents NSPersonNameComponentsFormatter NSValueTransformer _NSNegateBooleanTransformer _NSIsNilTransformer _NSIsNotNilTransformer NSExpression NSComparisonPredicate NSPointerArray NSPointerFunctions NSDirectoryEnumerator NSKeyValueMutableSet NSDateInterval NSStream NSInputStream NSOutputStream NSUndoManager NSUndoManagerProxy NSProgress NSURLRequest NSMutableURLRequest NSByteCountFormatter NSNotificationQueue NSXMLParser NSCompoundPredicate NSMutableCharacterSet NSObject NSString NSMutableString NSNumber NSArray NSMutableArray NSDictionary NSMutableDictionary NSSet NSMutableSet NSException NSError NSNull NSAutoreleasePool NSCharacterSet NSEnumerator NSZone NSProxy NSValue NSData NSMutableData NSDate NSSortDescriptor NSPredicate NSNotification NSNotificationCenter NSLock NSRecursiveLock NSRunLoop NSThread NSOperationQueue NSIndexSet NSMutableIndexSet NSCountedSet NSOrderedSet NSMutableOrderedSet NSUserDefaults NSUUID NSProcessInfo NSNumberFormatter NSDecimalNumber NSJSONSerialization NSFileHandle NSFileManager NSScanner NSRegularExpression NSTextCheckingResult NSTimeZone NSLocale NSDateFormatter NSCalendar NSDateComponents NSOperation NSBlockOperation NSMethodSignature NSInvocation NSCoder NSKeyedArchiver NSKeyedUnarchiver NSTimer NSCondition NSConditionLock NSCache NSMapTable NSHashTable NSURL NSURLComponents NSURLQueryItem NSPropertyListSerialization NSAttributedString NSMutableAttributedString NSBundle NSKeyValueMutableArray NSISO8601DateFormatter NSIndexPath OS_dispatch_queue OS_dispatch_group OS_dispatch_semaphore OS_dispatch_source"

::method init unguarded
  expose enumKinds T p types classes functions globals enums structs protocols arc uses names gotos labels bound clash unit layout jumps aliases cases leaps count consts doubts turns said marks inner firstOf
  use strict arg tokens, asked = ""              /* asked: "arc" or "mrc" if the host has said which; else the source decides */
  clash = .set~new; unit = 0;
  T = tokens; p = 1; uses = .nil; bound = .array~of(.set~new); firstOf = 0; gotos = .nil; labels = .nil
  classes = .directory~new; functions = .directory~new; globals = .array~new; enums = .directory~new; enumKinds = .directory~new
  inner = ""; structs = .directory~new; protocols = .directory~new; names = .array~new; layout = .OcLayout~new(structs); jumps = .false; aliases = .directory~new; cases = .array~new; leaps = 0; count = 0; consts = .set~new; doubts = .array~new; turns = 0; said = .directory~new; marks = .directory~new
  types = .directory~new
  do w over "void=void int=int BOOL=bool bool=bool _Bool=bool char=char short=short long=long float=float double=double signed=int unsigned=uint id=@ instancetype=@ Class=# SEL=: NSInteger=long NSUInteger=ulong CGFloat=double NSTimeInterval=double unichar=ushort size_t=ulong int8_t=char uint8_t=uchar int16_t=short uint16_t=ushort int32_t=int uint32_t=uint int64_t=long uint64_t=ulong NSComparisonResult=long NSComparator=?long NSRange={NSRange} CGPoint={CGPoint} NSPoint={CGPoint} CGSize={CGSize} NSSize={CGSize} CGRect={CGRect} NSRect={CGRect} ptrdiff_t=long intmax_t=long uintmax_t=ulong off_t=long wchar_t=int int_fast8_t=char int_fast16_t=long int_fast32_t=long int_fast64_t=long uint_fast8_t=uchar uint_fast16_t=ulong uint_fast32_t=ulong uint_fast64_t=ulong int_least8_t=char int_least16_t=short int_least32_t=int int_least64_t=long uint_least8_t=uchar uint_least16_t=ushort uint_least32_t=uint uint_least64_t=ulong useconds_t=uint suseconds_t=long pid_t=int Boolean=uchar UInt8=uchar UInt16=ushort UInt32=uint UInt64=ulong SInt8=char SInt16=short SInt32=int SInt64=long Float32=float Float64=double CFIndex=long rsize_t=ulong errno_t=int NSHashTableOptions=ulong NSMapTableOptions=ulong NSDataReadingOptions=ulong NSDataWritingOptions=ulong NSRoundingMode=ulong NSExceptionName=@NSString dispatch_qos_class_t=uint qos_class_t=uint __int128=int128 __int128_t=int128 __uint128_t=uint128 uuid_t=[16]uchar jmp_buf=[1]J sigjmp_buf=[1]J __builtin_va_list=^va max_align_t=double char16_t=ushort char32_t=uint wint_t=int UniChar=ushort UTF8Char=uchar Byte=uchar UTF32Char=uint OSStatus=int FourCharCode=uint atomic_int=int atomic_uint=uint atomic_long=long atomic_ulong=ulong atomic_llong=long atomic_ullong=ulong atomic_bool=bool atomic_char=char atomic_uchar=uchar atomic_short=short atomic_ushort=ushort atomic_size_t=ulong atomic_intptr_t=long atomic_uintptr_t=ulong atomic_int_fast32_t=long atomic_flag=bool memory_order=int OSType=uint uint=uint mode_t=ushort u_int8_t=uchar u_int16_t=ushort u_int32_t=uint u_int64_t=ulong u_char=uchar u_short=ushort u_int=uint u_long=ulong sig_atomic_t=int clockid_t=uint uid_t=uint gid_t=uint dev_t=int ino_t=ulong nlink_t=ushort NSFileAttributeKey=@NSString NSFileAttributeType=@NSString NSLocaleKey=@NSString NSStringTransform=@NSString NSByteOrder=long pthread=pthread pthread_t=^pthread pthread_key_t=ulong pthread_mutex_t={pthread_mutex_t} pthread_cond_t={pthread_cond_t} pthread_rwlock_t={pthread_rwlock_t} pthread_once_t={pthread_once_t} pthread_attr_t={pthread_attr_t} pthread_mutexattr_t={pthread_mutexattr_t} pthread_condattr_t={pthread_mutexattr_t} pthread_rwlockattr_t={pthread_mutexattr_t} os_unfair_lock={os_unfair_lock} os_unfair_lock_s={os_unfair_lock} os_unfair_lock_t=^{os_unfair_lock} OSSpinLock=int mach_timebase_info_data_t={mach_timebase_info} mach_timebase_info_t=^{mach_timebase_info} sig_t=!void objc_property_attribute_t={objc_property_attribute_t}"~makeArray(" ")
    parse var w a "=" b; types[a] = b
  end
  do c over self~foundation~makeArray(" "); types[c] = "C:" || c; end
  types["dispatch_once_t"] = "long"
  do w over "NSXMLNodeKind=ulong NSXMLNodeOptions=ulong NSXMLDocumentContentKind=ulong NSURLSessionResponseDisposition=long NSURLSessionTaskState=long NSHTTPCookieAcceptPolicy=ulong NSURLCacheStoragePolicy=ulong NSHTTPCookiePropertyKey=@NSString NSMapTableKeyCallBacks={NSMapTableKeyCallBacks} NSMapTableValueCallBacks={NSMapTableValueCallBacks} NSHashTableCallBacks={NSHashTableCallBacks} NSMapEnumerator={NSMapEnumerator} NSHashEnumerator={NSHashEnumerator} CFTypeRef=^void CFLocaleRef=^void CFCharacterSetRef=^void CFMutableCharacterSetRef=^void CFBundleRef=^void CFTimeZoneRef=^void CFComparatorFunction=!long CFArrayApplierFunction=!void CFDictionaryApplierFunction=!void CFSetApplierFunction=!void CFCharacterSetPredefinedSet=long CFURLPathStyle=long CFErrorDomain=^void CFStringRef=^void CFMutableStringRef=^void CFArrayRef=^void CFMutableArrayRef=^void CFDictionaryRef=^void CFMutableDictionaryRef=^void CFSetRef=^void CFMutableSetRef=^void CFNumberRef=^void CFBooleanRef=^void CFDataRef=^void CFMutableDataRef=^void CFDateRef=^void CFURLRef=^void CFUUIDRef=^void CFErrorRef=^void CFAllocatorRef=^void CFNullRef=^void CFPropertyListRef=^void CFTypeID=ulong CFHashCode=ulong CFOptionFlags=ulong CFStringEncoding=uint CFNumberType=long CFComparisonResult=long CFStringCompareFlags=ulong CFRange={CFRange} CFRunLoopRef=@ CFRunLoopTimerRef=@ CFRunLoopMode=@NSString CFRunLoopRunResult=int dispatch_queue_t=@ dispatch_group_t=@ dispatch_semaphore_t=@ NSDecimal=N dispatch_source_t=@ dispatch_object_t=@ dispatch_data_t=@ dispatch_workloop_t=@ dispatch_queue_main_t=@ dispatch_queue_global_t=@ dispatch_queue_serial_t=@ dispatch_queue_concurrent_t=@ dispatch_function_t=!void dispatch_source_type_t=ulong dispatch_block_flags_t=ulong dispatch_source_timer_flags_t=ulong dispatch_autorelease_frequency_t=ulong dispatch_data_applier_t=?bool qos_class_t=uint dispatch_time_t=ulong dispatch_block_t=?void dispatch_queue_attr_t=long NSPropertyListFormat=ulong NSPropertyListMutabilityOptions=ulong NSPointerFunctionsOptions=ulong NSAttributedStringKey=@NSString NSRunLoopMode=@NSString NSOperationQueuePriority=long NSAttributedStringEnumerationOptions=ulong Ivar=V objc_property_t=Y NSFastEnumerationState={NSFastEnumerationState} NSDataBase64EncodingOptions=ulong NSDataBase64DecodingOptions=ulong Method=M IMP=!@ objc_AssociationPolicy=ulong NSKeyValueObservingOptions=ulong NSKeyValueChange=ulong NSKeyValueChangeKey=@NSString NSNotificationName=@NSString NSStringEncoding=ulong NSErrorDomain=@NSString CFAbsoluteTime=double CFTimeInterval=double NSErrorUserInfoKey=@NSString va_list=^va fpos_t=long FILE=FILE time_t=long ssize_t=long clock_t=ulong intptr_t=long uintptr_t=ulong NSStringCompareOptions=ulong NSEnumerationOptions=ulong NSStringEnumerationOptions=ulong NSJSONWritingOptions=ulong NSJSONReadingOptions=ulong NSNumberFormatterStyle=ulong NSSortOptions=ulong NSRegularExpressionOptions=ulong NSRoundingMode=ulong NSCalculationError=ulong NSLengthFormatterUnit=long NSMassFormatterUnit=long NSEnergyFormatterUnit=long NSFormattingUnitStyle=long NSFormattingContext=long NSMeasurementFormatterUnitOptions=ulong NSPersonNameComponentsFormatterStyle=long NSPersonNameComponentsFormatterOptions=ulong NSRelativeDateTimeFormatterStyle=long NSRelativeDateTimeFormatterUnitsStyle=long NSDateComponentsFormatterUnitsStyle=long NSDateComponentsFormatterZeroFormattingBehavior=ulong NSValueTransformerName=@NSString NSPointerFunctionsOptions=ulong NSSearchPathDirectory=ulong NSURLResourceKey=@NSString NSStreamStatus=ulong NSStreamEvent=ulong NSURLRequestCachePolicy=ulong NSByteCountFormatterCountStyle=long NSByteCountFormatterUnits=ulong NSPostingStyle=ulong NSNotificationCoalescing=ulong NSXMLParserError=long NSStreamPropertyKey=@NSString NSProgressKind=@NSString NSCalendarOptions=ulong NSComparisonPredicateModifier=ulong NSComparisonPredicateOptions=ulong NSCompoundPredicateType=ulong NSDataSearchOptions=ulong NSDateFormatterBehavior=ulong NSDateFormatterStyle=ulong NSDirectoryEnumerationOptions=ulong NSKeyValueSetMutationKind=ulong NSNumberFormatterBehavior=ulong NSNumberFormatterPadPosition=ulong NSNumberFormatterRoundingMode=ulong NSPredicateOperatorType=ulong NSPropertyListReadOptions=ulong NSPropertyListWriteOptions=ulong NSSearchPathDomainMask=ulong NSStringEncodingConversionOptions=ulong NSRectEdge=ulong NSLocaleLanguageDirection=ulong NSExpressionType=ulong NSFormattingContext=ulong NSFormattingUnitStyle=ulong NSISO8601DateFormatOptions=ulong NSTimeZoneNameStyle=long NSMatchingOptions=ulong NSMatchingFlags=ulong NSCalendarUnit=ulong NSCalendarIdentifier=@NSString NSSearchPathDirectory=ulong NSQualityOfService=long NSRangePointer=^{NSRange} NSZonePointer=^void Protocol=C:Protocol div_t={div_t} ldiv_t={ldiv_t} lldiv_t={ldiv_t}"~makeArray(" ")
    parse var w n "=" v; types[n] = v
  end
  structs["CFRange"] = .array~of(.array~of("long", "location", 0), .array~of("long", "length", 0))
  structs["NSRange"] = .array~of(.array~of("ulong", "location", 0), .array~of("ulong", "length", 0))
  structs["NSFastEnumerationState"] = .array~of(.array~of("ulong", "state", 0), .array~of("^@", "itemsPtr", 0), .array~of("^ulong", "mutationsPtr", 0), .array~of("[5]ulong", "extra", 0))
  structs["CGPoint"] = .array~of(.array~of("double", "x", 0), .array~of("double", "y", 0))
  structs["CGSize"] = .array~of(.array~of("double", "width", 0), .array~of("double", "height", 0))
  types["NSEdgeInsets"] = "{NSEdgeInsets}"
  structs["NSEdgeInsets"] = .array~of(.array~of("double", "top", 0), .array~of("double", "left", 0), .array~of("double", "bottom", 0), .array~of("double", "right", 0))
  structs["CGRect"] = .array~of(.array~of("{CGPoint}", "origin", 0), .array~of("{CGSize}", "size", 0))
  structs["objc_method_description"] = .array~of(.array~of(":", "name", 0), .array~of("cstr", "types", 0)); types["NSUncaughtExceptionHandler"] = "~void"
  structs["div_t"] = .array~of(.array~of("int", "quot", 0), .array~of("int", "rem", 0)); structs["ldiv_t"] = .array~of(.array~of("long", "quot", 0), .array~of("long", "rem", 0))
  do w over self~clibStructs~makeArray(";"); parse var w n ":" l; f = .array~new; do x over l~makeArray(" "); parse var x fn "=" ft; f~append(.array~of(ft, fn, 0)); end; structs[n] = f; end
  do w over "NO=0 YES=1 false=0 true=1 NSOrderedAscending=-1 NSOrderedSame=0 NSOrderedDescending=1"~makeArray(" ")
    parse var w a "=" b; enums[a] = b
  end
  protocols["NSCopying"] = .array~of(.set~new, .set~of("copyWithZone:")); protocols["NSObject"] = .array~of(.set~new, .set~new)
  protocols["NSMutableCopying"] = .array~of(.set~new, .set~new); protocols["NSFastEnumeration"] = .array~of(.set~new, .set~new); protocols["NSCoding"] = .array~of(.set~new, .set~new); protocols["NSDecimalNumberBehaviors"] = .array~of(.set~new, .set~new); protocols["NSSecureCoding"] = .array~of(.set~new, .set~new)
  /* retain, release or autorelease sent anywhere: the retain counts are the author's */
  arc = .true; sent = "retain release autorelease retainCount drain"       /* a program may have a drain of its own */
  do i = 2 to T~items - 1; if T[i]~v == "drain" & T[i]~k == "id" then if T[i - 1]~v == ")" & wordpos(T[i + 1]~v, "{ ;") > 0 then sent = "retain release autorelease retainCount"; end
  do i = 2 to T~items - 1
    if T[i]~k == "id" & T[i + 1]~v == "]" & T[i + 1]~k == "op" then if wordpos(T[i]~v, sent) > 0 then arc = .false
    if T[i]~v == "dealloc" & T[i + 1]~v == "]" then if T[i - 1]~v == "super" then arc = .false
  end
  if asked == "arc" then arc = .true; else if asked == "mrc" then arc = .false
  self~program

::method forget unguarded                          /* the words are not needed once the tree is made; a µMI is glad of the room */
  expose T names bound
  T = .array~of(T~lastItem)
::method fail private unguarded
  expose T p
  use strict arg what, code = "PARSE"
  .OcRefusal~at(code, T[min(p, T~items)]~line, what)

::method is private unguarded
  expose T p
  use strict arg v
  return T[p]~v == v & wordpos(T[p]~k, "op at id") > 0

::method ahead private unguarded
  expose T p
  use strict arg n, v
  if p + n > T~items then return .false
  return T[p + n]~v == v & wordpos(T[p + n]~k, "op at id") > 0

::method take private unguarded
  expose T p
  t1 = T[p]
  if t1~k \== "end" then p = p + 1
  return t1

::method accept private unguarded
  expose p
  use strict arg v
  if \self~is(v) then return .false
  p = p + 1
  return .true

::method need private unguarded
  expose T p
  use strict arg v
  if \self~accept(v) then do
    f = T[p]~v; if T[p]~k == "end" then f = "the end of the text"
    self~fail("expected" v "and found" f)
  end

::method ident private unguarded
  expose T p
  if T[p]~k \== "id" then self~fail("expected a name and found" T[p]~v)
  p = p + 1
  return T[p - 1]~v

/* a name that is given to something: a word of C cannot be one, but it can be a part of a selector */
::method newName private unguarded
  expose T p
  if T[p]~k == "id" then if self~words~hasIndex(T[p]~v) then self~fail("the word" T[p]~v "belongs to C and cannot be a name")
  return self~ident
::method words private unguarded
  expose words
  if \var("words") then words = .set~of("auto", "break", "case", "char", "const", "continue", "default", "do", "double", "else", "enum", "extern", "float", "for", "goto", "if", "inline", "int", "long", "register", "restrict", "return", "short", "signed", "sizeof", "static", "struct", "switch", "typedef", "union", "unsigned", "void", "volatile", "while", "_Bool")
  return words
/* a class or a protocol that is asked for above its declaration. Whether there is one shows later: then it is refused, on the line that asked.
   mode "class" is a name in an expression, "whole" one that @class alone does not make known, "protocol" one between < and > */
::method early private unguarded
  expose T p types protocols early ahead
  use strict arg n, mode
  if \var("early") then early = .directory~new
  if early~hasIndex(n) then return
  known = types~hasIndex(n) | (mode == "protocol" & (protocols~hasIndex(n) | self~forward("protocol" n))); if mode == "whole" then known = known & \self~forward("class" n)
  if \known then early[n] = .array~of(T[max(1, min(p, T~items) - 1)]~line, mode)
::method forward private unguarded                          /* only @class or @protocol P; so far */
  expose ahead
  use strict arg n, now = .nil
  if \var("ahead") then ahead = .set~new
  if now \== .nil then do; if now then ahead~put(n); else ahead~remove(n); end
  return ahead~hasIndex(n)
::method declaredNow private unguarded
  expose early T p
  use strict arg n, kind
  call = self~forward(kind n, .false)
  if var("early") then if early~hasIndex(n) then do; e = early[n]; if (kind == "protocol") == (e[2] == "protocol") | e[2] == "protocol" then .OcRefusal~at("DECLARED_LATER", e[1], "the" kind n "is asked for here and declared only on line" T[p]~line); end

/* ---- types ---- */
::method isType private unguarded
  expose T p types bound
  use strict arg at = (p)
  if at > T~items then return .false
  if T[at]~k \== "id" then return .false
  v = T[at]~v
  if types~hasIndex(v) then do
    if types[v]~left(2) == "C:" then if at < T~items then if T[at + 1]~v == "." & T[at + 1]~k == "op" then return .false
    if at > 1 then if T[at - 1]~k == "op" & T[at - 1]~v == "->" then return .false
    do i = bound~items to 1 by -1; if bound[i]~hasIndex(v) then return .false; end        /* a variable of that name hides the type */
    return .true
  end
  return wordpos(v, "struct union enum typeof __typeof __typeof__ __auto_type unsigned signed __signed__ __signed _Atomic _Alignas alignas _Complex const static extern volatile register inline __weak __strong __block __unsafe_unretained __autoreleasing nullable nonnull _Nullable _Nonnull __nullable __nonnull __kindof restrict __restrict __restrict__ __const __const__ __volatile __volatile__ __inline __inline__ _Noreturn _Thread_local __thread auto __extension__ _Null_unspecified null_unspecified null_resettable __always_inline") > 0
/* the words before a declarator: (type, attributes) */
::method specifiers private unguarded
  expose T p types structs enums enumOf enumMark marks
  attrs = .set~new; base = ""; uns = .false; longs = 0; auto = .false
  do forever
    if T[p]~tags \== .nil then do x over T[p]~tags; attrs~put("(" || x[1] x[2]); end
    if T[p]~k \== "id" then leave
    v = T[p]~v
    select
      when wordpos(v, "const static extern volatile register inline __weak __strong __block __unsafe_unretained __autoreleasing nullable nonnull _Nullable _Nonnull __nullable __nonnull __kindof restrict __restrict __restrict__ __const __const__ __volatile __volatile__ __inline __inline__ _Noreturn _Thread_local __thread auto __extension__ _Null_unspecified null_unspecified null_resettable __always_inline inout oneway bycopy byref") > 0 then do
        if v == "auto" then auto = .true
        k = wordpos(v, "__const __const__ _Thread_local __thread"); if k > 0 then v = word("const const static static", k)
        attrs~put(v); p = p + 1; iterate
      end
      when v == "_Atomic" then do; p = p + 1; if self~is("(") & base == "" then do; p = p + 1; base = self~typeName; self~need(")"); end; iterate; end
      when v == "_Alignas" | v == "alignas" then do; p = p + 1; self~need("("); if self~isType then self~typeName; else self~ternary; self~need(")"); iterate; end
      when v == "_Complex" | v == "__complex__" | (v == "complex" & base \== "") then self~fail("complex numbers", "UNSUPPORTED")
      when (v == "struct" | v == "union") & base == "" then do; p = p + 1; base = self~structType; end
      when wordpos(v, "typeof __typeof __typeof__ __auto_type") > 0 & base == "" then do
        p = p + 1; base = "auto"                          /* the type of what it is given first */
        if v \== "__auto_type" then do
          self~need("("); base = "@"
          if self~is("self") & self~ahead(1, ")") then p = p + 1
          else if self~isType then base = self~typeName
          else do; n = structs~items; base = "typeof#" || n || "#"; structs[base] = self~unasked; end      /* worked out when it is met */
          self~need(")")
        end
      end
      when v == "enum" & base == "" then do; p = p + 1; self~enumBody; if enumMark \== "" then attrs~put(enumMark); base = "int"; if enumOf \== "" then base = enumOf; end
      when v == "unsigned" then do; uns = .true; p = p + 1; if base == "" then base = "int"; iterate; end
      when wordpos(v, "signed __signed__ __signed") > 0 then do; p = p + 1; if base == "" then base = "int"; iterate; end
      when v == "long" & wordpos(base, "int long double") + (base == "") > 0 then do; longs = longs + 1; p = p + 1; if base == "" | base == "int" then base = "long"; iterate; end
      when v == "double" & base == "long" & longs = 1 then do; base = "double"; attrs~put("#D"); p = p + 1; end      /* as on Apple silicon */
      when v == "int" & wordpos(base, "int long short") > 0 & (uns | longs > 0 | base == "short" | base == "int") then p = p + 1
      when wordpos(v, "char short __int128") > 0 & base == "int" then do; base = v; if v == "__int128" then base = "int128"; p = p + 1; end
      when types~hasIndex(v) & base == "" then do
        base = types[v]; p = p + 1; if marks~hasIndex(v) then do w over marks[v]~makeArray(" "); attrs~put(w); end
        if self~is("<") & (base~left(1) == "@" | base~left(2) == "C:" | base == "#") then do; x = self~angle; if x \== "" then attrs~put("#" || x); end
      end
      otherwise leave
    end
  end
  if base == "" & auto then base = "auto"
  if base == "" then do
    if T[p]~k == "id" then self~fail("the type" T[p]~v "is not known here", "UNKNOWN_TYPE")
    self~fail("expected a type and found" T[p]~v)
  end
  if uns then base = "u" || base
  if attrs~hasIndex("const") then attrs~put("#c")
  return .array~of(base, attrs)
/* how a declaration is written, where @encode tells more than our types keep:
   r| a pointer to something const, an enum is an int, long double, <P> and the
   size of an array parameter. "" when there is nothing to tell */
::method spelled private unguarded
  use strict arg s, d
  a = s[2]; if a~items = 0 then if d[1]~left(1) \== "[" then return ""
  t = d[1]; k = t~left(1)
  if a~hasIndex("#e") then if t~right(4) == "uint" then t = t~left(t~length - 4) || "int"
  if a~hasIndex("#D") then if t~right(6) == "double" then t = t~left(t~length - 6) || "longdouble"
  if a~hasIndex("#f") then do                              /* an enum of bytes is no text */
    if t~right(5) == "uchar" then t = t~left(t~length - 5) || "ubyte"
    if t~right(4) == "cstr" then t = t~left(t~length - 4) || "^sbyte"
  end
  if k == "@" then do w over a; if w~left(2) == "#<" then t = t || w~substr(2); end
  if k == "^" | k == "!" | t == "cstr" then do
    if s[1] == d[1] then r = a~hasIndex("#c")
    else if s[1]~left(1) == "^" | s[1]~left(1) == "!" | s[1] == ":" | s[1] == "cstr" then r = a~hasIndex("#r")
    else r = a~hasIndex("#c") & k \== "!"
    x = d[1]~strip("L", "^"); if x~left(1) == "[" & s[1] \== d[1] then do; do while x~left(1) == "["; x = x~substr(x~pos("]") + 1); end; r = a~hasIndex("#c") & x == s[1]; end
    if r then t = "r|" || t
  end
  if t~left(3) == "[*]" then if a~hasIndex("#c") then t = "r|" || t
  if t == d[1] & k \== "[" then return ""
  return t

/* <NSCopying, B>  or  <NSString *> : read past, protocols and generics */
::method angle private unguarded
  expose T p types protocols
  depth = 0; r = ""
  do forever
    v = self~take; r = r || v~v; if v~k == "id" then self~early(v~v, "protocol"); if v~v == "*" | (v~k == "id" & types~hasIndex(v~v) & \protocols~hasIndex(v~v)) then r = "?"
    if v~k == "end" then self~fail("a < in a type is not closed")
    if v~v == "<" then depth = depth + 1
    if v~v == ">" then depth = depth - 1
    if v~v == ">>" then depth = depth - 2
    if depth <= 0 then leave
  end
  if r~pos("?") > 0 then return ""
  return r~changeStr(",", "><")

::method structType private unguarded
  expose T p structs types count
  name = ""
  union = T[p - 1]~v == "union"; tags = .array~new
  if T[p]~tags \== .nil then tags~appendAll(T[p]~tags)
  if T[p]~k == "id" then name = self~newName
  if self~is("{") then do
    if T[p]~tags \== .nil then tags~appendAll(T[p]~tags); p = p + 1
    if name == "" then do; count = count + 1; name = "anonymous" || T[p]~line || "_" || count; end
    before = .nil; if structs~hasIndex(name) then before = structs[name]; at = T[p]~line
    f = .OcFields~new; if before == .nil then structs[name] = f; hidden = 0          /* it may point to itself */
    do while \self~accept("}")
      if self~accept(";") then iterate
      if self~asserted then iterate
      s = self~specifiers
      if self~is(";") then do                              /* without a name: its fields are ours */
        if s[1]~left(1) \== "{" then self~fail("a field without a name"); p = p + 1
        hidden = hidden + 1; f~append(.array~of(s[1], "#" || hidden, union + 0)); iterate
      end
      do until \self~accept(",")
        if self~is(":") then d = .array~of(s[1], ""); else d = self~declarator(s)
        if d~items > 2 then self~fail("a function in a struct")
        if self~accept(":") then do                        /* a bit field: how many bits */
          n = self~constant(self~ternary); most = 0; k = wordpos(d[1], "bool char uchar short ushort int uint long ulong"); if k > 0 then most = word("1 8 8 16 16 32 32 64 64", k)
          if n < 0 | n > most | (n = 0 & d[2] \== "") then self~fail("a bit field of" n "bits in" d[1])
          f~append(.array~of(d[1], d[2], union + 0, n))
        end
        else do; if d[1]~pos("[?") > 0 then self~fail("the size of an array in a struct must be a constant"); f~append(.array~of(d[1], d[2], union + 0)); end
        x = self~spelled(s, d); if x \== "" then f~consts[d[2]] = x
      end
      self~need(";")
    end
    if T[p]~tags \== .nil then tags~appendAll(T[p]~tags)
    do x over tags
      if x[1] == "packed" then do; f~packed = 1; if x[2]~datatype("W") then f~packed = x[2]; end
      if x[1] == "aligned" then do; if x[2] == "" then x = .array~of("", 16); if \x[2]~datatype("W") then self~fail("aligned(" || x[2] || ")", "UNSUPPORTED"); f~aligned = x[2]; end
    end
    if before == .nil then structs[name] = f
    else if self~shape(before) == self~shape(f) then nop
    else do                                                /* another one, inside a function */
      count = count + 1; new = name || "'" || count; structs[new] = f; self~setType("struct" name, "{" || new || "}"); return "{" || new || "}"
    end
    return "{" || name || "}"
  end
  if types~hasIndex("struct" name) then return types["struct" name]
  return "{" || name || "}"

::method shape private unguarded
  use strict arg f
  s = ""; do x over f; y = x~toString("L", ","); if y~pos("{anonymous") > 0 then y = y~substr(y~pos("}")); s = s || y || ";"; end; return s
::method enumBody private unguarded
  expose T p enums types enumOf enumMark marks enumKinds
  use strict arg fixed = ""                                /* the type that all of its names have */
  enumOf = ""; tag = ""; enumMark = "#e"
  if T[p]~k == "id" & \self~is("{") then do; tag = T[p]~v; p = p + 1; if types~hasIndex(tag) then enumOf = types[tag]; else self~setType(tag, "int"); end
  if tag \== "" then if \self~is(":") & \self~is("{") & marks~hasIndex(tag) then enumMark = marks[tag]
  if self~accept(":") then do; s = self~specifiers; enumMark = "#f"; enumOf = s[1]; fixed = s[1]; if tag \== "" then self~setType(tag, enumOf); end
  if tag \== "" then marks[tag] = enumMark
  e = enumOf
  if \self~accept("{") then return
  next = 0; under = .false; first = tag \== "" & e == "int"
  do while \self~accept("}")
    n = self~newName
    if self~accept("=") then next = self~constant(self~ternary, .true)
    if enums~hasIndex(n) then if \enums[n]~isA(.OcN) & \next~isA(.OcN) then if enums[n] \= next then self~fail("the name" n "stands for" enums[n] "and for" next || ": one name for two numbers in one program", "UNSUPPORTED")
    if fixed \== "" then do; if \next~isA(.OcN) then next = self~within(next, fixed); enumKinds[n] = fixed; end
    if \next~isA(.OcN) then if next < 0 then under = .true
    enums[n] = next; if next~isA(.OcN) then next = .OcN~new("bin", next~line, "+", next, .OcN~new("num", next~line, "int", 1)); else next = next + 1
    if \self~accept(",") then do; self~need("}"); leave; end
  end
  if e == "" & \under then e = "uint"                       /* without a negative one, clang and gcc take unsigned int */
  if first & \under then e = "uint"
  if tag \== "" & e \== "" then self~setType(tag, e)
  enumOf = e

/* a whole-number constant known while reading; when it is not and may be so,
   the expression itself */
::method constant private unguarded
  use strict arg x, open = .false
  v = self~known(x); if v \== "" then return v
  if open then return x
  self~fail("a constant is needed here")
::method known private unguarded
  expose enums layout structs
  use strict arg x
  select case x~k
    when "num" then if x~a \== "double" & x~a \== "float" then return x~b
    when "id" then do; if enums~hasIndex(x~a) then do; if enums[x~a]~isA(.OcN) then return ""; return enums[x~a]; end; return .OcCondition~standing(x~a); end
    when "sizeof", "alignof" then do
      if \x~a~isA(.string) then return ""
      if x~a~pos("#") > 0 | x~a~pos("?") > 0 then if x~a~pos("typeof#") > 0 | x~a~pos("[?") > 0 then return ""
      if x~a~pos("{") > 0 then do; w = x~a~substr(x~a~pos("{") + 1); if x~a~left(1) \== "^" & \structs~hasIndex(w~left(w~length - 1)) then return ""; end
      if x~k == "alignof" then return layout~align(x~a); return layout~size(x~a)
    end
    when "cast" then do; if x~b~k == "ilist" then return ""; if wordpos(x~a, "uchar ushort uint ulong") > 0 then do; v = self~known(x~b); if v == "" then return ""; return self~within(v, x~a); end; if wordpos(x~a, "int long ulong uint short char uchar ushort bool") = 0 then return ""; v = self~known(x~b); if v == "" then return ""; if v >= 0 & v <= 127 | (v < 0 & v >= -128 & x~a~left(1) \== "u") then return v; return ""; end
    when "call" then if x~a~k == "id" then if x~a~a == "__builtin_constant_p" & x~b~items = 1 then return self~known(x~b[1]) \== ""
    when "offset" then do
      at = 0; w = x~a
      do y over x~b
        if y~isA(.array) then do; v = self~known(y[1]); if v == "" | w~left(1) \== "[" then return ""; w = w~substr(w~pos("]") + 1); at = at + v * layout~size(w); iterate; end
        if w~left(1) \== "{" then return ""; if \structs~hasIndex(w~substr(2, w~length - 2)) then return ""
        hit = 0; l = structs[w~substr(2, w~length - 2)]; do i = 1 to l~items; if l[i][2] == y then hit = i; end; if hit = 0 then return ""
        at = at + layout~whole(w)[3][hit][1] % 8; w = l[hit][1]
      end
      return at
    end
    when "cond" then do; v = self~known(x~a); if v == "" then return ""; if v \= 0 then return self~known(x~b); return self~known(x~c); end
    when "un" then do
      a = self~known(x~b); if a == "" then return ""
      t = self~kindOf(x~b); select case x~a
        when "-" then return self~within(-a, t)
        when "+" then return a
        when "!" then return a = 0
        otherwise return self~within(-a - 1, t)
      end
    end
    when "logic", "bin" then do
      a = self~known(x~b); b = self~known(x~c); if a == "" | b == "" then return ""
      t = "int"; if x~k == "bin" then do; t = self~kindOf(x~b); if x~a \== "<<" & x~a \== ">>" then do; t = self~common(t, self~kindOf(x~c)); a = self~within(a, t); b = self~within(b, t); end; end
      select case x~a
        when "<<" then return self~within(a * 2 ** b, t)
        when ">>" then return (a - a // 2 ** b) % 2 ** b
        when "+" then return self~within(a + b, t)
        when "-" then return self~within(a - b, t)
        when "*" then return self~within(a * b, t)
        when "/" then if b \= 0 then return a % b
        when "%" then if b \= 0 then return a // b
        when "|" then return a~d2x(32)~x2c~bitOr(b~d2x(32)~x2c)~c2x~x2d(32)
        when "&" then return a~d2x(32)~x2c~bitAnd(b~d2x(32)~x2c)~c2x~x2d(32)
        when "^" then return a~d2x(32)~x2c~bitXor(b~d2x(32)~x2c)~c2x~x2d(32)
        when "==" then return a = b
        when "!=" then return a \= b
        when "<" then return a < b
        when ">" then return a > b
        when "<=" then return a <= b
        when ">=" then return a >= b
        when "&&" then return a \= 0 & b \= 0
        when "||" then return a \= 0 | b \= 0
        otherwise nop
      end
    end
    otherwise nop
  end
  return ""

/* the type of a whole-number constant, promoted; and the two together */
::method kindOf private unguarded
  expose enums enumKinds
  use strict arg x
  t = "int"
  select case x~k
    when "num" then t = x~a
    when "id" then if enumKinds~hasIndex(x~a) then t = enumKinds[x~a]; else do; v = self~known(x); if v \== "" then if v > 9223372036854775807 then return "ulong"; else if v > 2147483647 | v < -2147483648 then return "long"; end
    when "sizeof", "alignof", "offset" then return "ulong"
    when "cast" then t = x~a
    when "un" then if x~a \== "!" then return self~kindOf(x~b)
    when "cond" then return self~common(self~kindOf(x~b), self~kindOf(x~c))
    when "bin" then do; if wordpos(x~a, "== != < > <= >=") > 0 then return "int"; if x~a == "<<" | x~a == ">>" then return self~kindOf(x~b); return self~common(self~kindOf(x~b), self~kindOf(x~c)); end
    otherwise nop
  end
  if wordpos(t, "uint long ulong") > 0 then return t
  return "int"
::method common private unguarded
  use strict arg a, b
  do t over .array~of("ulong", "long", "uint"); if a == t | b == t then return t; end
  return "int"
::method within private unguarded                          /* unsigned types go round; what does not fit a signed one stays as it is */
  use strict arg v, t
  k = wordpos(t, "uchar ushort uint ulong"); if k = 0 then return v
  m = 2 ** (4 * 2 ** k); v = v // m; if v < 0 then v = v + m; return v

/* C reads a declarator from the name outwards: (type, name), and for a
   function (what it answers, name, what it takes). name "" where none stands */
::method declarator private unguarded
  expose T p
  use strict arg s
  d = self~direct(self~stars(s[1], s[2]), s)
  if T[p]~tags \== .nil then do x over T[p]~tags; s[2]~put("(" || x[1] x[2]); end
  if T[p]~k == "id" & wordpos(T[p]~v, "asm __asm __asm__") > 0 then self~fail("assembler", "UNSUPPORTED")
  if d[1]~left(2) == "C:" then self~fail("an object is held by a pointer:" d[1]~substr(3) "*" || d[2], "STATIC_OBJECT")
  return d
::method direct private unguarded
  expose T p
  use strict arg type, s
  if self~is("(") then if self~nested then do
    from = p; deep = 0
    do forever; if T[p]~k == "end" then self~fail("a ( is not closed"); if T[p]~k == "op" then do; if T[p]~v == "(" then deep = deep + 1; if T[p]~v == ")" then deep = deep - 1; end; p = p + 1; if deep = 0 then leave; end
    if self~is("(") then do; self~params; type = "~" || self~after(type); end
    else type = self~after(type)
    after = p; p = from + 1
    d = self~direct(self~stars(type, s[2]), s); self~need(")"); p = after
    return d
  end
  name = ""; if T[p]~tags \== .nil then do x over T[p]~tags; s[2]~put("(" || x[1] x[2]); end
  if T[p]~k == "id" then name = self~newName
  if self~is("(") & \(name == "" & \self~holdsTypes) then do; ps = self~params; return .array~of(self~after(type), name, ps); end
  return .array~of(self~after(type), name)
/* the [ ] and ( ) behind a name */
::method after private unguarded
  expose T p structs
  use strict arg type
  if self~is("(") & type~left(2) \== "C:" then do; self~params; return "~" || self~after(type); end
  if \self~accept("[") then return type
  do while T[p]~k == "id" & wordpos(T[p]~v, "static const restrict __restrict volatile") > 0; p = p + 1; end
  if self~accept("]") then n = "*"
  else if self~is("*") & self~ahead(1, "]") then do; p = p + 2; n = "*"; end
  else do
    x = self~assignment; n = self~constant(x, .true); self~need("]")
    if n~isA(.OcN) then do; k = "?" || structs~items; structs[k] = n; n = k; end
    else if n < 0 then self~fail("an array of" n "elements")
  end
  return "[" || n || "]" || self~after(type)
/* is this ( the beginning of a declarator inside, or of what a function takes? */
::method nested private unguarded
  expose T p
  x = T[p + 1]
  if x~k == "op" then do
    if x~v == "*" | x~v == "^" then return .true
    if x~v == "(" then do; p = p + 1; y = self~nested; p = p - 1; return y; end
    if x~v == "[" then return .true
    return .false
  end
  if x~k \== "id" then return .false
  if wordpos(x~v, "__weak __strong __block __unsafe_unretained __autoreleasing nullable nonnull _Nullable _Nonnull") > 0 then return .true
  return \self~isType(p + 1) & (self~ahead(2, ")") | self~ahead(2, "[") | self~ahead(2, "("))
::method holdsTypes private unguarded
  expose p
  return self~ahead(1, ")") | self~ahead(1, "...") | self~isType(p + 1)
/* _Static_assert(..); */
::method asserted private unguarded
  expose T p
  if T[p]~k \== "id" then return .false
  if wordpos(T[p]~v, "_Static_assert static_assert") = 0 | \self~ahead(1, "(") then return .false
  line = T[p]~line; p = p + 2; x = self~ternary; m = ""; if self~accept(",") then m = self~primary~a; self~need(")"); self~accept(";")
  if self~known(x) == "0" then .OcRefusal~at("STATIC_ASSERT", line, "_Static_assert does not hold:" m)
  return .true

/* @available(macOS 10.15, *): the system here counts as macOS 14, iOS 17 */
::method standsOn private unguarded
  expose T p
  use strict arg line
  self~need("("); yes = 1
  do while \self~accept(")")
    k = wordpos(T[p]~v, "macOS macos macosx macOSX macOSApplicationExtension iOS ios tvOS watchOS visionOS"); if T[p]~k == "end" then self~fail("expected )")
    if k > 0 & k <= 5 & T[p + 1]~k == "num" then if T[p + 1]~v~makeArray(".")[1] > 14 then yes = 0
    p = p + 1
  end
  return .OcN~new("num", line, "int", yes)
::method stars private unguarded
  expose T p
  use strict arg type, attrs
  do forever
    if self~accept("*") then do
      if attrs~hasIndex("#t") then attrs~remove("#t")
      select
        when type == "C:Protocol" then type = "P"
        when type~left(2) == "C:" then type = "@" || type~substr(3)
        when type == "char" then type = "cstr"
        when type~left(1) == "~" then type = "!" || type~substr(2)
        otherwise type = "^" || type
      end
    end
    else if self~is("^") & type~left(1) == "~" then do; p = p + 1; type = "?" || type~substr(2); end
    else if T[p]~k == "id" & wordpos(T[p]~v, "const __weak __strong __block __autoreleasing __unsafe_unretained nullable nonnull _Nullable _Nonnull __nullable __nonnull _Null_unspecified restrict __restrict __restrict__ volatile __const __volatile__ _Atomic __kindof") > 0 then do; attrs~put(T[p]~v); if T[p]~v == "const" then attrs~put("#t"); p = p + 1; end
    else leave
  end
  return type

/* a type in brackets, without a name */
::method typeName private unguarded
  expose lately
  s = self~specifiers; d = self~declarator(s); lately = self~spelled(s, d)
  if d~items > 2 then return "~" || d[1]
  return d[1]

/* ( int a, NSString *b ) */
::method params private unguarded
  expose T p turns
  self~need("(")
  out = .OcParams~new
  if self~accept(")") then return out
  if self~is("void") & self~ahead(1, ")") then do; p = p + 2; return out; end
  if T[p]~k == "id" & \self~isType & (self~ahead(1, ",") | self~ahead(1, ")")) then do      /* only the names, as K&R wrote it */
    out~old = .true; do until \self~accept(","); out~append(.array~of("int", self~newName, .set~new)); end; self~need(")"); return out
  end
  do until \self~accept(",")
    if self~accept("...") then do; out~more = .true; leave; end
    was = turns; s = self~specifiers; d = self~declarator(s)
    type = d[1]; if d~items > 2 then type = "!" || type
    if turns > was & type~pos("[?") > 0 then self~fail("the size of an array parameter that changes a variable", "UNSUPPORTED")
    if type~left(1) == "[" then type = "^" || type~substr(type~pos("]") + 1)
    if type~left(1) == "~" then type = "!" || type~substr(2)
    out~append(.array~of(type, d[2], s[2]))
  end
  self~need(")")
  return out

/* ---- the file ---- */
/* a static name another file has too is this file's own */
::method own private unguarded
  expose clash unit
  use strict arg w
  if clash~hasIndex(w) then return w || "@" || unit
  return w
::method define private unguarded
  expose functions said
  use strict arg f, attrs
  k = self~own(f~name); if said~hasIndex(k) then do w over said[k]; attrs~put(w); end
  do w over attrs; if w~left(1) == "(" then do; parse var w "(" w .; if w == "constructor" | w == "destructor" then f~when = w; if w == "overloadable" then .OcRefusal~at("UNSUPPORTED", f~line, "__attribute__((overloadable))"); end; end
  if functions~hasIndex(k) then .OcRefusal~at("DUPLICATE", f~line, "the function" f~name "is defined twice, here and on line" functions[k]~line)
  functions[k] = f
::method variable private unguarded
  expose globals clash given unit globalKinds
  use strict arg line, list
  if \var("given") then given = .directory~new
  do d over list
    n = d[1]; d[1] = self~own(n); outside = \d[4]~hasIndex("extern") | d[3] \== .nil
    if outside & \d[4]~hasIndex("static") then do
      if given~hasIndex(n) then if given[n][1] \= unit | (given[n][2] & d[3] \== .nil) then .OcRefusal~at("DUPLICATE", line, "the variable" n "is defined twice, here and on line" given[n][3])
      given[n] = .array~of(unit, d[3] \== .nil | (given~hasIndex(n) & given[n] \== .nil), line)
    end
  end
  do d over list; if d[2]~isA(.string) then if d[2]~length > 1 & d[2]~left(1) == "@" then do; if \var("globalKinds") then globalKinds = .directory~new; globalKinds[d[1]] = d[2]~substr(2); end; end
  globals~append(.OcN~new("decl", line, list))
/* one declaration inside @interface or @protocol */
::method outsideOne private unguarded
  expose T p types
  if self~accept("typedef") then do; self~typedef; return; end
  s = self~specifiers; if self~accept(";") then return
  line = T[p]~line; list = .array~new
  do until \self~accept(","); d = self~declarator(s); if d~items = 2 then if d[1]~left(1) \== "~" then list~append(.array~of(d[2], d[1], .nil, s[2])); end
  self~need(";"); if list~items > 0 then self~variable(line, list)
::method program private unguarded
  expose T p types functions globals classes clash unit said fnKinds
  do while T[p]~k \== "end"
    if self~accept(";") then iterate
    if T[p]~k == "unit" then do; clash = T[p]~m; unit = unit + 1; p = p + 1; iterate; end
    if T[p]~k == "at" then do; self~directive; iterate; end
    if self~asserted then iterate
    if self~is("__extension__") then p = p + 1
    if self~accept("typedef") then do; self~typedef; iterate; end
    if self~is("NS_ASSUME_NONNULL_BEGIN") | self~is("NS_ASSUME_NONNULL_END") then do; p = p + 1; iterate; end
    if self~is("NS_OPTIONS") then self~fail("NS_OPTIONS without typedef"); if self~is("NS_ENUM") then do                      /* NS_ENUM(NSInteger) { .. }: an enum without a name */
      p = p + 1; self~need("("); s = self~specifiers; if \self~accept(")") then self~fail("NS_ENUM without typedef")
      self~enumBody(s[1]); self~need(";"); iterate
    end
    line = T[p]~line; from = p
    s = self~specifiers
    if self~accept(";") then iterate
    d = self~declarator(s)
    if d[2] == "" then self~fail("a declaration without a name")
    if d~items > 2 then do
      ps = d[3]; if ps~old then self~oldStyle(ps)
      if d[1]~isA(.string) then if d[1]~length > 1 & d[1]~left(1) == "@" then do; if \var("fnKinds") then fnKinds = .directory~new; fnKinds[self~own(d[2])] = d[1]~substr(2); end      /* the class it answers */
      if \self~is("{") then do                              /* only said */
        do w over s[2]; if w~left(1) == "(" then do; k = self~own(d[2]); if \said~hasIndex(k) then said[k] = .set~new; said[k]~put(w); end; end
        do while self~accept(","); self~declarator(s); end; self~need(";"); iterate
      end
      f = .OcDef~new(d[2], "code", d[1], ps, .nil, line); f~shown = self~written(from, p - 1, d[2], ps)
      self~define(f, s[2])
      f~body = self~body(ps)
      iterate
    end
    if d[1]~left(1) == "~" then do; do while self~accept(","); self~declarator(s); end; self~need(";"); iterate; end
    list = .array~new
    do forever
      x = .nil; if self~accept("=") then x = self~initializer
      list~append(.array~of(d[2], d[1], x, s[2]))
      if \self~accept(",") then leave
      d = self~declarator(s)
    end
    self~need(";")
    self~variable(line, list)
  end

/* int main(int, const char **) : what __PRETTY_FUNCTION__ says of a function */
::method written private unguarded
  expose T p arc
  use strict arg from, upto, name, ps
  r = ""; was = ""; seen = .false; names = .directory~new; do x over ps; names[x[2]] = x[1]; end; start = 0
  do i = from to upto
    x = T[i]; v = x~v; if x~k \== "id" & x~k \== "op" then iterate
    if x~k == "id" then do
      if wordpos(v, "static extern inline __inline __inline__ register _Noreturn __block") > 0 then iterate
      if seen & names~hasIndex(v) & wordpos(T[i + 1]~v, ", ) [") > 0 then do
        if arc & names[v]~left(1) == "@" & names[v]~pos("^") = 0 then if was == "*" then r = r || "__strong"; else r = r~left(start) || "__strong" r~substr(start + 1)
        iterate
      end
      if was == "id" | was == "," then r = r || " "; r = r || v; was = "id"; if v == name then do; seen = .true; was = "name"; end
      iterate
    end
    if v == "[" then do; if was == "id" then r = r || " "; r = r || "*"; do i = i while T[i]~v \== "]"; end; was = "*"; iterate; end
    if (v == "*" | v == "^") & (was == "id" | was == "," | was == ">") then r = r || " "
    if v == "(" & (was == "id" | was == ",") then r = r || " "
    if v == "..." & was == "," then r = r || " "
    r = r || v; was = v; if v == "(" then start = r~length; if v == "," then start = r~length + 1
  end
  return r
::method oldStyle private unguarded
  use strict arg ps
  do while \self~is("{")
    s = self~specifiers
    do until \self~accept(",")
      d = self~declarator(s); type = d[1]; if type~left(1) == "[" then type = "^" || type~substr(type~pos("]") + 1)
      do q over ps; if q[2] == d[2] then q[1] = type; end
    end
    self~need(";")
  end

/* a type's name; inside a block it is gone with the block */
::method setType private unguarded
  expose types undo
  use strict arg n, t
  if \var("undo") then undo = .array~new
  if undo~items > 0 then undo~lastItem~append(.array~of(n, types[n]))
  types[n] = t
::method typedef private unguarded
  expose T p types open marks
  open = .array~new
  if self~is("NS_ENUM") | self~is("NS_OPTIONS") then do
    p = p + 1; self~need("(")
    s = self~specifiers; self~need(","); n = self~ident; self~need(")")
    self~setType(n, s[1]); marks~remove(n)
    self~enumBody(s[1]); self~need(";")
    return
  end
  s = self~specifiers
  do until \self~accept(",")
    save = s[1]
    if save~left(2) == "C:" & \self~is("*") then do; self~setType(self~ident, save); iterate; end
    d = self~declarator(s); if d~items > 2 then d[1] = "~" || d[1]
    self~setType(d[2], d[1]); m = ""
    if s[2]~hasIndex("#t") then m = m "#c"
    do w over s[2]; if w == "#e" | w == "#f" | w == "#D" | w~left(2) == "#<" then m = m w; end
    if d[1] == s[1] & s[2]~hasIndex("#c") then m = m "#c"
    x = d[1]~left(1); if x == "^" | d[1] == "cstr" then if (d[1] \== s[1] & s[2]~hasIndex("#c") & s[1]~left(1) \== "^" & s[1] \== "cstr") | s[2]~hasIndex("#r") then m = m "#r"
    if m == "" then marks~remove(d[2]); else marks[d[2]] = m~strip
    if d[1]~pos("[?") > 0 then open~append(d[1])
  end
  self~need(";")

::method directive private unguarded
  expose T p types classes protocols aliases
  root = T[p]~tags; w = self~take~v
  select case w
    when "@class" then do
      do until \self~accept(","); n = self~newName; self~oneMore(n); types[n] = "C:" || n; if self~is("<") then self~angle; end
      self~need(";")
    end
    when "@compatibility_alias" then do; n = self~ident; c = self~ident; t2 = "C:" || c; if types~hasIndex(c) then if types[c]~left(2) == "C:" then t2 = types[c]; types[n] = t2; self~need(";"); end
    when "@import" then do until self~accept(";"); p = p + 1; end
    when "@interface" then do; r = .false; if root \== .nil then do x over root; if x[1] == "objc_root_class" then r = .true; end; self~interface(r); end
    when "@implementation" then self~implementation
    when "@protocol" then do
      n = self~newName
      if self~is(";") | self~is(",") then self~forward("protocol" n, \protocols~hasIndex(n))
      if self~accept(";") then return
      if self~accept(",") then do
        do while \self~is(";") & T[p]~k == "id"; self~forward("protocol" T[p]~v, \protocols~hasIndex(T[p]~v)); p = p + 1; self~accept(","); end
        self~accept(";")
        return
      end
      above = .OcNames~new; if self~accept("<") then do; do until \self~accept(","); x = self~ident; self~early(x, "protocol"); above~put(x); end; self~need(">"); end
      self~declaredNow(n, "protocol")
      must = .set~new; may = .set~new; now = must; told = .array~new; mine = .OcClassDecl~new(n, T[p]~line)
      do while \self~accept("@end")
        select
          when self~accept("@optional") then now = may
          when self~accept("@required") then now = must
          when self~is("-") | self~is("+") then do; m = self~methodHead; now~put(m[1]~name); told~append(.array~of(m[2], m[1], now == must)); self~need(";"); end
          when self~accept("@property") then do; x = mine~props~items; self~property(mine); if now == may then do i = x + 1 to mine~props~items; mine~props[i]["attrs"]["=may"] = 1; end; end
          when self~is("typedef") | self~isType then self~outsideOne
          when self~accept(";") then nop
          otherwise self~fail("in a protocol:" T[p]~v)
        end
      end
      protocols[n] = .array~of(must, may, above, mine~props, told)
    end
    otherwise self~fail(w "does not belong here")
  end

::method classOf private unguarded
  expose classes types T p
  use strict arg n
  if \classes~hasIndex(n) then classes[n] = .OcClassDecl~new(n, T[p]~line)
  types[n] = "C:" || n
  return classes[n]

::method oneMore private unguarded                          /* @class n */
  expose types early T p
  use strict arg n
  if types~hasIndex(n) then return
  if var("early") then if early~hasIndex(n) then if early[n][2] \== "whole" then self~declaredNow(n, "class")
  self~forward("class" n, .true)
::method protocolList private unguarded
  use strict arg c
  if \self~accept("<") then return
  do until \self~accept(","); x = self~ident; self~early(x, "protocol"); c~protocols~put(x); end
  self~need(">")

::method interface private unguarded
  expose T p types extending classes
  use strict arg root
  extending = 0; named = .false; if T[p]~k == "id" & self~ahead(1, "(") then if \types~hasIndex(T[p]~v) then self~early(T[p]~v, "class")
  c = self~classOf(self~newName)
  if self~is("<") then do                                  /* NSArray<T> (More) : a category names the types too, and here they only stand for objects */
    q = p; deep = 0; do until deep <= 0 | T[q]~k == "end"; if T[q]~v == "<" then deep = deep + 1; if T[q]~v == ">" then deep = deep - 1; if T[q]~v == ">>" then deep = deep - 2; q = q + 1; end
    if T[q]~v == "(" then do; do i = p + 1 to q - 1; if T[i]~k == "id" & \types~hasIndex(T[i]~v) then if T[i - 1]~v == "<" | T[i - 1]~v == "," | T[i - 1]~v == "__covariant" | T[i - 1]~v == "__contravariant" then types[T[i]~v] = "@"; end; p = q; end
  end
  if self~accept("(") then do
    if \self~accept(")") then do; self~ident; self~need(")"); named = .true; end; else extending = 1
  end
  else do
    self~declaredNow(c~name, "class"); c~declared = .true; c~line = T[p]~line
    if self~is("<") then do                                /* Stack<T> : its own types stand for any object */
      q = p; deep = 0; do until deep <= 0 | T[q]~k == "end"; if T[q]~v == "<" then deep = deep + 1; if T[q]~v == ">" then deep = deep - 1; if T[q]~v == ">>" then deep = deep - 2; q = q + 1; end
      if T[q]~v == ":" then do; do i = p + 1 to q - 1; if T[i]~k == "id" & \types~hasIndex(T[i]~v) & T[i - 1]~v \== ":" then types[T[i]~v] = "@"; end; p = q; end
    end
    if self~accept(":") then do; c~superName = self~ident; self~early(c~superName, "whole"); end
    else do; c~root = .true; c~bare = \root; end
  end
  self~protocolList(c)
  if self~is("{") then self~ivarBlock(c, extending = 0)
  do while \self~accept("@end")
    select
      when self~accept("@property") then do; n = c~props~items; self~property(c); if named then do i = n + 1 to c~props~items; c~props[i]["category"] = .true; end; end
      when self~is("-") | self~is("+") then do
        m = self~methodHead; self~need(";")
        c~promised[m[2] || m[1]~name] = m[1]
      end
      when self~accept("@optional") | self~accept("@required") then nop
      when self~accept(";") then nop
      when self~is("typedef") | self~isType then self~outsideOne
      otherwise self~fail("in @interface" c~name || ":" T[p]~v)
    end
  end

::method ivarBlock private unguarded
  expose T p
  use strict arg c, first = .false, inside = .true
  self~need("{")
  do while \self~accept("}")
    if T[p]~k == "at" then do; p = p + 1; iterate; end          /* @private and its like */
    s = self~specifiers
    do until \self~accept(",")
      if self~is(":") then d = .array~of(s[1], ""); else d = self~declarator(s); if d~items > 2 then self~fail("a function among the ivars")
      bits = 0; if self~accept(":") then bits = self~constant(self~ternary)
      x = self~spelled(s, d); at = s[2]~copy; if first then at~put("#i"); if x \== "" then at~put("=" || x); c~ivars~append(.array~of(d[2], d[1], at, bits))
    end
    self~need(";")
  end
  if inside then if c~ivars~items > 0 then if c~ivars~lastItem[4] > 0 then c~ivars~lastItem[3]~put("#last")      /* what follows begins on a byte of its own */

::method property private unguarded
  expose T p extending
  if \var("extending") then extending = 0
  use strict arg c
  attrs = .directory~new
  if self~accept("(") then do
    do until \self~accept(",")
      n = self~ident; v = 1
      if self~accept("=") then do; v = self~ident; if self~accept(":") then v = v || ":"; end
      attrs[n] = v
    end
    self~need(")")
  end
  s = self~specifiers
  do until \self~accept(",")
    d = self~declarator(s); a = attrs~copy; x = self~spelled(s, d); if x \== "" then do; a["=said"] = x; if s[1] == d[1] & x~left(2) == "r|" & \s[2]~hasIndex("#r") then x = x~substr(3); a["=made"] = x; end      /* an accessor drops the const of a typedef */
    if s[2]~hasIndex("__weak") then a["weak"] = 1
    if c \== .nil then do
      found = .false
      do q over c~props
        if q["name"] \== d[2] then iterate
        found = .true; q["attrs"] = a; q["ext"] = extending; if extending > 0 then extending = extending + 1      /* readwrite again in a class extension */
      end
      if \found then do
        q = .directory~new; q["name"] = d[2]; q["type"] = d[1]; q["attrs"] = a; q["line"] = T[p]~line; q["ext"] = extending; if extending > 0 then extending = extending + 1
        c~props~append(q)
      end
    end
  end
  self~need(";")

/* - (int)add:(int)a to:(int)b   ->   (OcDef without body, - or +) */
/* in out inout oneway bycopy byref, before the type in a method */
::method ways private unguarded
  expose T p
  r = ""
  do while T[p]~k == "id"
    k = wordpos(T[p]~v, "in out inout oneway bycopy byref"); if k = 0 then leave
    r = r || word("n o N V O R", k); p = p + 1
  end
  return r
::method methodHead private unguarded
  expose T p lately
  sign = self~take~v; line = T[p]~line
  ret = "@"
  as = ""
  if self~accept("(") then do
    w = self~ways; lately = ""; if \self~is(")") then ret = self~typeName; as = lately; self~need(")")
    if w \== "" then do; if as~left(2) == "r|" then do; if w~right(1) == "n" then as = w~left(w~length - 1) || "rn" || as~substr(2); else as = w || as; end; else as = w || "|" || word(as ret, 1); end
  end
  sel = ""; ps = .OcParams~new
  if T[p]~k == "id" & \self~ahead(1, ":") then do; m = .OcDef~new(self~ident, "code", ret, ps, .nil, line); m~as = as; self~pointsInside(m~name); return .array~of(m, sign); end
  mas = as
  do while (T[p]~k == "id" & self~ahead(1, ":")) | self~is(":")
    if T[p]~k == "id" then sel = sel || self~ident
    self~need(":"); sel = sel || ":"
    type = "@"; at = .set~new
    if self~accept("(") then do
      w = self~ways; if self~is(")") then do; s = .array~of("@", .set~new); d = .array~of("@", ""); end; else do; s = self~specifiers; d = self~declarator(s); end
      type = d[1]; as = self~spelled(s, d); if d~items > 2 then type = "!" || type; at = s[2]; self~need(")")
      if w \== "" then do; if as~left(2) == "r|" then do; if w~right(1) == "n" then as = w~left(w~length - 1) || "rn" || as~substr(2); else as = w || as; end; else as = w || "|" || word(as type, 1); end
      if as \== "" then at~put("=" || as)
      if type~left(1) == "[" then type = "^" || type~substr(type~pos("]") + 1); end
    if type~left(1) == "~" then type = "!" || type~substr(2)
    ps~append(.array~of(type, self~newName, at))
  end
  do while self~accept(",")                                /* more, as C writes them */
    if self~accept("...") then do; ps~more = .true; leave; end
    s = self~specifiers; d = self~declarator(s); type = d[1]; if type~left(1) == "[" then type = "^" || type~substr(type~pos("]") + 1); if d~items > 2 then type = "!" || type
    ps~append(.array~of(type, d[2], s[2]))
  end
  self~pointsInside(sel); m = .OcDef~new(sel, "code", ret, ps, .nil, line); m~as = mas; return .array~of(m, sign)

/* NS_RETURNS_INNER_POINTER: ARC keeps who was asked until the pool ends */
::method pointsInside private unguarded
  expose T p inner
  use strict arg sel
  if T[p]~tags == .nil then return
  do x over T[p]~tags; if x[1] == "objc_returns_inner_pointer" then if wordpos(sel, inner) = 0 then inner = strip(inner sel); end

::method implementation private unguarded
  expose T p functions globals nowClass
  c = self~classOf(self~newName); nowClass = c
  extra = .false; if self~accept("(") then do; self~ident; self~need(")"); extra = .true; end
  else do
    if c~implemented then .OcRefusal~at("DUPLICATE", T[p]~line, "the class" c~name "is implemented twice")
    c~implemented = .true
    if self~accept(":") then c~superName = self~ident
  end
  if extra then do; part = .array~new; c~parts~append(part); end; else part = c~parts[1]; here = .set~new
  if self~is("{") then self~ivarBlock(c, .false, .false)
  do while \self~accept("@end")
    select
      when self~accept(";") then nop
      when self~accept("@synthesize") then do
        do until \self~accept(",")
          n = self~ident; v = n
          if self~accept("=") then v = self~ident
          c~synth[n] = v; c~synths~append(n)
        end
        self~need(";")
      end
      when self~accept("@dynamic") then do
        do until \self~accept(","); c~dynamic~put(self~ident); end
        self~need(";")
      end
      when self~is("-") | self~is("+") then do
        m = self~methodHead; self~accept(";")
        m[1]~body = self~body(m[1]~params)
        n = m[1]~name; if here~hasItem(m[2] || n) then .OcRefusal~at("DUPLICATE", m[1]~line, "the method" m[2] || n "is written twice in one @implementation of" c~name)
        here~put(m[2] || n); part~append(.array~of(m[2], n, m[1])); table = c~cmeth; if m[2] == "-" then table = c~imeth
        if extra & m[2] == "+" & n == "load" then c~loads~append(m[1])
        else if extra | \table~hasIndex(n) | (m[2] == "+" & n == "load") then table[n] = m[1]      /* a category wins, though it is written above the class */
      end
      when self~is("typedef") | self~is("struct") & self~ahead(2, "{") then self~outsideOne
      when self~isType then do                       /* a static or a C function among the methods */
        line = T[p]~line; s = self~specifiers; d = self~declarator(s)
        if d~items > 2 then do
          if self~accept(";") then iterate
          f = .OcDef~new(d[2], "code", d[1], d[3], .nil, line); self~define(f, s[2]); f~body = self~body(d[3])
        end
        else do
          x = .nil; if self~accept("=") then x = self~initializer
          self~need(";")
          self~variable(line, .array~of(.array~of(d[2], d[1], x, s[2])))
        end
      end
      otherwise self~fail("in @implementation" c~name || ":" T[p]~v)
    end
  end
  nowClass = .nil

/* ---- statements ---- */
/* names of a block's own: what it says of them is not taken from outside */
::method bind private unguarded
  expose bound kinds
  use strict arg w, type = ""
  if w \== "" then bound~lastItem~put(w)
  if type~length > 1 then if type~left(1) == "@" then do              /* its class, as declared */
    if \var("kinds") then kinds = .identityTable~new
    if \kinds~hasIndex(bound~lastItem) then kinds[bound~lastItem] = .directory~new
    kinds[bound~lastItem][w] = type~substr(2)
  end
/* the class that a receiver is declared to have: a cast, a local, an ivar or property of the class at hand, a global, self, or a property of one of these. "" if not known */
::method saidClass private unguarded
  expose bound kinds nowClass globalKinds classes types fnKinds
  use strict arg x
  select case x~k
    when "cast" then do; if x~a~isA(.string) then if x~a~left(1) == "@" then return x~a~substr(2); return ""; end
    when "id" then do
      w = x~a
      do i = bound~items to 1 by -1
        if bound[i]~hasIndex(w) then do; if var("kinds") then if kinds~hasIndex(bound[i]) then if kinds[bound[i]]~hasIndex(w) then return kinds[bound[i]][w]; return ""; end
      end
      if var("nowClass") then if nowClass \== .nil then do
        if w == "self" then return nowClass~name
        do v over nowClass~ivars; if v[1] == w then do; if v[2]~isA(.string) then if v[2]~left(1) == "@" then return v[2]~substr(2); return ""; end; end
        if w~left(1) == "_" then do; t = self~propClass(nowClass~name, w~substr(2)); if t \== "" then return t; end
      end
      if var("globalKinds") then if globalKinds~hasIndex(w) then return globalKinds[w]
      return ""
    end
    when "call" then do; if x~a~isA(.OcN) then if x~a~k == "id" then if var("fnKinds") then if fnKinds~hasIndex(x~a~a) then if \self~isBound(x~a~a) then return fnKinds[x~a~a]; return ""; end
    when "dot" then do; c = self~saidClass(x~a); if c == "" then return ""; return self~propClass(c, x~b); end
    when "msg" then do
      if \x~a~isA(.OcN) then return ""; side = "-"; c = ""
      if x~a~k == "id" then if \self~isBound(x~a~a) then if types~hasIndex(x~a~a) then if types[x~a~a] == "C:" || x~a~a then do; c = x~a~a; side = "+"; end
      if c == "" then c = self~saidClass(x~a); if c == "" then return ""
      if side == "-" & x~c~items = 0 then do; t = self~propClass(c, x~b); if t \== "" then return t; end
      return self~methodClass(c, side, x~b)
    end
    otherwise return ""
  end
/* the class that a method of the class c is declared to answer. id and instancetype from alloc, new, init.., retain, autorelease and self are c itself, as clang has it */
::method methodClass private unguarded
  expose classes
  use strict arg c0, side, sel
  c = c0; ret = .nil
  do 50 while classes~hasIndex(c) & ret == .nil
    d = classes[c]; m = .nil
    if d~promised~hasIndex(side || sel) then m = d~promised[side || sel]
    else if side == "-" then do; if d~imeth~hasIndex(sel) then m = d~imeth[sel]; end
    else if d~cmeth~hasIndex(sel) then m = d~cmeth[sel]
    if m \== .nil then ret = m~ret
    c = d~superName; if \c~isA(.string) then leave
  end
  if ret == .nil then ret = "@"
  if \ret~isA(.string) then return ""
  if ret == "@" then do
    family = (side == "+" & (sel == "alloc" | sel == "new")) | (side == "-" & (sel~left(4) == "init" | wordpos(sel, "retain autorelease self") > 0))
    if family then return c0; return ""
  end
  if ret~left(1) == "@" then return ret~substr(2)
  return ""
::method propClass private unguarded            /* the class of the property n of the class c or of one above it */
  expose classes
  use strict arg c, n
  do 50 while classes~hasIndex(c)
    do q over classes[c]~props; if q["name"] == n then do; if q["type"]~isA(.string) then if q["type"]~left(1) == "@" then return q["type"]~substr(2); return ""; end; end
    c = classes[c]~superName; if \c~isA(.string) then leave
  end
  return ""
/* that class, if only @class has named it up to here */
::method onlyNamed private unguarded
  use strict arg x
  c = self~saidClass(x)
  if c \== "" then if self~forward("class" c) then return c
  return ""
::method isBound private unguarded
  expose bound
  use strict arg w
  do s over bound; if s~hasIndex(w) then return .true; end
  return .false
::method unasked private unguarded                          /* typeof and sizeof take the type of a name and not the thing */
  expose uses
  use strict arg how = "expression"
  outer = uses; if outer \== .nil then uses = .set~new
  x = self~sendWith(how, .array~new)
  if outer \== .nil then do; mine = uses; uses = outer; do u over mine; if u~left(1) \== "=" then u = "=" || u; uses~put(u); end; end
  return x
::method block private unguarded
  expose T bound types undo
  if \var("undo") then undo = .array~new
  line = self~take
  if line~v \== "{" then self~fail("expected { and found" line~v)
  list = .array~new; bound~append(.set~new); undo~append(.array~new)
  do while \self~accept("}")
    list~append(self~statement)
  end
  bound~delete(bound~items); l = undo~lastItem; undo~delete(undo~items)
  do i = l~items to 1 by -1; if l[i][2] == .nil then types~remove(l[i][1]); else types[l[i][1]] = l[i][2]; end
  return .OcN~new("block", line~line, list)

::method body private unguarded                 /* a goto must have its label in the same body */
  expose gotos labels p bound cases leaps firstOf
  use strict arg ps = .nil
  was = firstOf
  g = gotos; l = labels; c = cases; q = leaps; gotos = .array~new; labels = .set~new; cases = .array~new; leaps = 0
  if ps \== .nil then do; bound~append(.set~new); do x over ps; self~bind(x[2], x[1]); end; end
  firstOf = bound~items + 1; b = self~block; firstOf = was
  if ps \== .nil then bound~delete(bound~items)
  do x over gotos; if \labels~hasIndex(x[1]) then do; p = x[2]; self~fail("goto" x[1] || ": there is no label" x[1] "in this function"); end; end
  gotos = g; labels = l; cases = c; leaps = q; return b
/* the statement after if, else, while: a label there stands with what follows it */
::method branch private unguarded
  l = .array~new
  do until wordpos(l~lastItem~k, "label case default") = 0; l~append(self~statement); end
  if l~items = 1 then return l[1]
  return .OcN~new("block", l[1]~line, l)
/* a statement out of whose ({ }) return, break, continue or goto may lead */
::method statement private unguarded
  expose leaps inside
  if \var("inside") then inside = 0
  old = leaps; leaps = 0; mine = inside; n = self~plainStatement
  if leaps > mine then do; if n~k \== "block" then n = .OcN~new("leap", n~line, n); leaps = mine; end
  leaps = max(leaps, old); return n
::method plainStatement private unguarded
  expose T p types gotos labels bound cases leaps inside open
  if \var("inside") then inside = 0
  t1 = T[p]; line = t1~line
  if t1~k == "end" then self~fail("the text ends inside a block")
  if t1~k == "op" then do
    if t1~v == "{" then return self~block
    if t1~v == ";" then do; p = p + 1; return .OcN~new("empty", line); end
  end
  if t1~k == "at" then select case t1~v
    when "@autoreleasepool" then do; p = p + 1; return .OcN~new("pool", line, self~block); end
    when "@synchronized" then do; p = p + 1; self~need("("); x = self~expression; self~need(")"); return .OcN~new("sync", line, x, self~block); end
    when "@throw" then do; p = p + 1; x = ""; if \self~is(";") then x = self~expression; self~need(";"); return .OcN~new("throw", line, x); end
    when "@try" then do
      p = p + 1; b = self~block; cs = .array~new; f = ""
      do while self~accept("@catch")
        self~need("("); type = "..."; n = ""
        if \self~accept("...") then do; s = self~specifiers; d = self~declarator(s); type = d[1]; n = d[2]; end
        self~need(")"); bound~append(.set~new); self~bind(n)
        cs~append(.array~of(type, n, self~block)); bound~delete(bound~items)
      end
      if self~accept("@finally") then f = self~block
      return .OcN~new("try", line, b, cs, f)
    end
    otherwise nop
  end
  if t1~k == "id" then select case t1~v
    when "if" then do
      p = p + 1; self~need("("); x = self~expression; self~need(")"); a = self~branch; b = ""
      if self~accept("else") then b = self~branch; else self~setterTest(x, a)
      return .OcN~new("if", line, x, a, b)
    end
    when "while" then do; p = p + 1; self~need("("); x = self~expression; self~need(")"); return .OcN~new("while", line, x, self~askedAgain(x~k \== "num")); end
    when "do" then do
      p = p + 1; b = self~askedAgain(.true); self~need("while"); self~need("("); x = self~expression; self~need(")"); self~need(";")
      return .OcN~new("do", line, x, b)
    end
    when "for" then return self~forStatement
    when "switch" then do
      p = p + 1; self~need("("); x = self~expression; self~need(")")
      cases~append(.array~new); list = .array~new; deep = .false; bound~append(.set~new)
      if self~accept("{") then do while \self~accept("}"); list~append(self~statement); end
      else list~append(self~branch)
      bound~delete(bound~items); mine = cases~lastItem; cases~delete(cases~items); n = 0
      do y over list; if y~k == "case" | y~k == "default" then n = n + 1; end
      if n = mine~items then return .OcN~new("switch", line, x, list)
      return .OcN~new("switch", line, x, list, mine)       /* some stand inside other statements */
    end
    when "case", "default" then do
      if cases~items = 0 then self~fail(t1~v "outside of a switch")
      p = p + 1; v = ""; w = ""; if t1~v == "case" then do; v = self~ternary; if self~accept("...") then w = self~ternary; end
      self~need(":"); n = .OcN~new(t1~v, line, v, w, t1~v || "#" || p); cases~lastItem~append(n); return n
    end
    when "break", "continue" then do; leaps = max(leaps, inside); p = p + 1; self~need(";"); return .OcN~new(t1~v, line); end
    when "return" then do; leaps = max(leaps, inside); p = p + 1; x = ""; if \self~is(";") then x = self~expression; self~need(";"); return .OcN~new("return", line, x); end
    when "goto" then do; leaps = max(leaps, inside); p = p + 1; if self~accept("*") then do; x = self~expression; self~need(";"); return .OcN~new("goto", line, "", x); end; gotos~append(.array~of(T[p]~v, p)); w = self~ident; self~need(";"); return .OcN~new("goto", line, w); end
    when "typedef" then do; p = p + 1; self~typedef; if open~items > 0 then return .OcN~new("fix", line, open); return .OcN~new("empty", line); end
    when "_Static_assert", "static_assert" then if self~asserted then return .OcN~new("empty", line)
    when "asm", "__asm__", "__asm" then do                    /* asm("" ...) only keeps a compiler from moving things */
      p = p + 1; do while T[p]~k == "id" & wordpos(T[p]~v, "volatile __volatile__ __volatile inline goto") > 0; p = p + 1; end
      self~need("("); s = ""; do while T[p]~k == "str"; s = s || T[p]~v; p = p + 1; end
      if s~strip("B", " " || "090a"x) \== "" & s~strip \== "nop" then self~fail("assembler", "UNSUPPORTED")
      outs = .array~new; l = .array~new; part = 0             /* what stands behind is still worked out, and "0" gives an output its value */
      do while \self~accept(")")
        if T[p]~k == "end" then self~fail("asm is not closed")
        if self~accept(":") then do; part = part + 1; iterate; end
        if self~accept(",") then iterate
        if self~accept("[") then do; self~ident; self~need("]"); iterate; end
        if T[p]~k == "str" then do
          c = self~take~v; if part > 2 | \self~is("(") then iterate
          self~need("("); x = self~expression; self~need(")")
          if part = 1 then do; outs~append(x); if c~pos("=") = 0 & x~k \== "id" then l~append(.OcN~new("expr", line, x)); end
          else if c~datatype("W") then do; if c < outs~items then l~append(.OcN~new("expr", line, .OcN~new("asgn", line, "", outs[c + 1], x))); end
          else if wordpos(x~k, "id num str") = 0 then l~append(.OcN~new("expr", line, x))
          iterate
        end
        p = p + 1
      end
      self~need(";"); if l~items = 0 then return .OcN~new("empty", line); return .OcN~new("block", line, l)
    end
    when "__label__" then do; do until self~accept(";"); p = p + 1; end; return .OcN~new("empty", line); end
    otherwise nop
  end
  if t1~k == "id" & self~ahead(1, ":") & T[p + 1]~k == "op" then do; p = p + 2; labels~put(t1~v); return .OcN~new("label", line, t1~v); end
  if self~isType then do; d = self~declaration; self~need(";"); return d; end
  /* Name *x : a class nobody has declared */
  if t1~k == "id" & T[p + 1]~k == "id" then self~fail("the type" t1~v "is not known here", "UNKNOWN_TYPE")
  if t1~k == "id" & self~ahead(1, "*") & T[p + 2]~k == "id" & (self~ahead(3, "=") | self~ahead(3, ";")) & t1~v~left(1)~datatype("U") then self~fail("the type" t1~v "is not known here", "UNKNOWN_TYPE")
  x = self~expression
  self~need(";")
  return .OcN~new("expr", line, x)

::method declaration private unguarded
  expose T p bound firstOf
  line = T[p]~line
  s = self~specifiers
  list = .array~new
  if self~is(";") then return .OcN~new("empty", line)
  do until \self~accept(",")
    d = self~declarator(s)
    if d[2] == "" then self~fail("a declaration without a name")
    if d~items > 2 | d[1]~left(1) == "~" then iterate       /* a function, only said */
    if bound~lastItem~hasIndex(d[2]) & \s[2]~hasIndex("extern") then .OcRefusal~at("DUPLICATE", line, "the variable" d[2] "is defined twice in the same block")
    if firstOf == bound~items then if bound[firstOf - 1]~hasIndex(d[2]) then .OcRefusal~at("DUPLICATE", line, "the variable" d[2] "has the name of a parameter")
    self~bind(d[2], d[1]); self~constText(d, s); x = .nil; if self~accept("=") then x = self~initializer
    list~append(.array~of(d[2], d[1], x, s[2]~copy))
  end
  return .OcN~new("decl", line, list)

/* const char *s: only _Generic and @encode ask */
::method constText private unguarded
  expose consts
  use strict arg d, s
  if s[2]~hasIndex("const") then consts~put(d[2]); else consts~remove(d[2])
::method initializer private unguarded
  expose T p
  if \self~is("{") then return self~assignment
  line = T[p]~line; p = p + 1; list = .array~new
  do while \self~accept("}")
    if T[p]~k == "id" & self~ahead(1, ":") & T[p + 1]~k == "op" then do; way = .array~of(self~ident); p = p + 1; list~append(.OcN~new("at", line, way, self~initializer)); end      /* x: 1, as gcc had it first */
    else if self~designates then do                             /* .a.b[3] = 7, and no message */
      way = .array~new
      do while \self~is("=")
        if self~accept(".") then way~append(self~ident)
        else do
          self~need("["); lo = self~ternary; hi = lo; if self~accept("...") then hi = self~ternary; self~need("]")
          way~append(.array~of(lo, hi))
        end
      end
      p = p + 1; list~append(.OcN~new("at", line, way, self~initializer))
    end
    else list~append(self~initializer)
    if \self~accept(",") then do; self~need("}"); leave; end
  end
  return .OcN~new("ilist", line, list)
::method designates private unguarded
  expose T p
  if \self~is(".") & \self~is("[") then return .false
  i = p
  do while i < T~items
    if T[i]~k \== "op" then return .false
    if T[i]~v == "=" then return .true
    if T[i]~v == "." then i = i + 2
    else if T[i]~v == "[" then do
      d = 0
      do i = i to T~items; if T[i]~k == "op" then do; if wordpos(T[i]~v, "[ @[") > 0 then d = d + 1; if T[i]~v == "]" then d = d - 1; if d = 0 then leave; end; end
      i = i + 1
    end
    else return .false
  end
  return .false

::method forStatement private unguarded
  expose bound
  bound~append(.set~new); x = self~forWhole; bound~delete(bound~items); return x
::method forWhole private unguarded
  expose T p
  line = self~take~line
  self~need("(")
  init = ""
  if self~isType then do
    q = p; s = self~specifiers; d = self~declarator(s)
    if self~accept("in") then do
      x = self~expression; self~need(")"); self~bind(d[2], d[1])
      f = .OcN~new("forin", line, .array~of(d[2], d[1], s[2]), x, self~branch); if self~onlySums(f~c) then f~d = "sums"; return f
    end
    p = q
    init = self~declaration
  end
  else if \self~is(";") then do
    x = self~expression
    if self~accept("in") then do; y = self~expression; self~need(")"); f = .OcN~new("forin", line, x, y, self~branch); if self~onlySums(f~c) then f~d = "sums"; return f; end
    init = .OcN~new("expr", line, x)
  end
  self~need(";")
  test = ""; if \self~is(";") then test = self~expression
  self~need(";")
  step = ""; if \self~is(")") then step = self~expression
  self~need(")")
  return .OcN~new("for", line, init, test, "", .array~of(step, self~branch))

/* ---- expressions ---- */
::method expression private unguarded
  expose T p
  x = self~assignment
  do while self~is(",")
    line = self~take~line; x = .OcN~new("comma", line, x, self~assignment)
  end
  return x

::method assignment private unguarded
  expose T p turns
  was = turns; x = self~ternary
  if T[p]~k == "op" then if wordpos(T[p]~v, "= += -= *= /= %= &= |= ^= <<= >>=") > 0 then do
    t1 = self~take
    if wordpos(x~k, "id index deref dot arrow cast") = 0 then self~fail("only a place can be assigned to")
    y = self~assignment; if turns > was then self~order(x, y, .true); turns = turns + 1
    return .OcN~new("asgn", t1~line, t1~v~left(t1~v~length - 1), x, y)
  end
  return x

::method ternary private unguarded
  expose T p
  x = self~binary(1)
  if \self~is("?") then return x
  line = self~take~line
  if self~accept(":") then return .OcN~new("elvis", line, x, self~ternary)
  a = self~expression; self~need(":")
  return .OcN~new("cond", line, x, a, self~ternary)

::method level class unguarded
  use strict arg op
  select case op
    when "||" then return 1
    when "&&" then return 2
    when "|" then return 3
    when "^" then return 4
    when "&" then return 5
    when "==", "!=" then return 6
    when "<", ">", "<=", ">=" then return 7
    when "<<", ">>" then return 8
    when "+", "-" then return 9
    when "*", "/", "%" then return 10
    otherwise return 0
  end

/* is something changed on one side and used on the other? */
::method order private unguarded
  expose doubts
  use strict arg x, y, gives
  if gives then do
    if y~k == "comma" | y~k == "pre" then return
    a = .set~new; b = self~changed(y, .set~new); if b~items = 0 then return
    if x~k == "id" then a~put(x~a); else self~used(x, a)
    hit = a~intersection(b)
  end
  else do; a = self~changed(x, .set~new); b = self~changed(y, .set~new); if a~items + b~items = 0 then return; hit = a~intersection(self~used(y, .set~new))~union(b~intersection(self~used(x, .set~new))); end
  do w over hit; doubts~append(.array~of(x~line, w)); leave; end
::method changed private unguarded
  use strict arg n, s
  if n~isA(.array) then do; do x over n; self~changed(x, s); end; return s; end
  if \n~isA(.OcN) then return s; if wordpos(n~k, "blk sizeof alignof within generic") > 0 then return s
  if wordpos(n~k, "asgn pre post") > 0 then if n~b~k == "id" then s~put(n~b~a)
  do x over .array~of(n~a, n~b, n~c); if \x~isA(.string) then self~changed(x, s); end
  return s
::method used private unguarded
  use strict arg n, s
  if n~isA(.array) then do; do x over n; self~used(x, s); end; return s; end
  if \n~isA(.OcN) then return s; if wordpos(n~k, "blk sizeof alignof within generic") > 0 then return s
  if n~k == "id" then s~put(n~a)
  do x over .array~of(n~a, n~b, n~c); if \x~isA(.string) then self~used(x, s); end
  return s
::method binary private unguarded
  expose T p turns
  use strict arg least
  was = turns; x = self~unary
  do forever
    if T[p]~k \== "op" then leave
    l = .OcParse~level(T[p]~v)
    if l < least | l = 0 then leave
    t1 = self~take
    y = self~binary(l + 1)
    if l <= 2 then do; if t1~v == "||" then self~sameOrEqual(x, y); x = .OcN~new("logic", t1~line, t1~v, x, y); end
    else do; if turns > was then self~order(x, y, .false); x = .OcN~new("bin", t1~line, t1~v, x, y); end
  end
  return x

::method unary private unguarded
  expose T p turns
  t1 = T[p]; line = t1~line
  if t1~k == "op" then do
    if wordpos(t1~v, "- + ! ~") > 0 then do; p = p + 1; return .OcN~new("un", line, t1~v, self~unary); end
    if wordpos(t1~v, "++ --") > 0 then do; turns = turns + 1; p = p + 1; return .OcN~new("pre", line, t1~v, self~unary); end
    if t1~v == "*" then do; p = p + 1; return .OcN~new("deref", line, self~unary); end
    if t1~v == "&" then if T[p + 1]~v~left(6) == "kCFTyp" & T[p + 1]~v~right(9) == "CallBacks" then do; p = p + 2; return .OcN~new("cast", line, "^void", .OcN~new("num", line, "long", 1)); end      /* they keep what they are given */
    if t1~v == "&" then do; p = p + 1; return .OcN~new("addr", line, self~unary); end
    if t1~v == "&&" & T[p + 1]~k == "id" then do; p = p + 2; return .OcN~new("labelof", line, T[p - 1]~v); end
    if t1~v == "(" then if self~isType(p + 1) then do
      p = p + 1; type = self~typeName; self~need(")")
      if self~is("{") then return self~postfix(.OcN~new("cast", line, type, self~initializer))
      return .OcN~new("cast", line, type, self~unary)
    end
    if t1~v == "(" & (self~ahead(1, "__bridge") | self~ahead(1, "__bridge_transfer") | self~ahead(1, "__bridge_retained")) then do
      how = T[p + 1]~v; p = p + 2; type = self~typeName; self~need(")")
      if how \== "__bridge" then do; f = "CFBridgingRetain"; if how == "__bridge_transfer" then f = "CFBridgingRelease"; return .OcN~new("cast", line, type, .OcN~new("call", line, .OcN~new("id", line, f), .array~of(self~unary))); end
      return .OcN~new("cast", line, type, self~unary)
    end
  end
  if t1~k == "id" then select case t1~v
    when "__extension__" then do; p = p + 1; return self~unary; end
    when "va_arg", "__builtin_va_arg" then do
      p = p + 1; self~need("("); x = self~assignment; self~need(","); type = self~typeName; self~need(")")
      return self~postfix(.OcN~new("vaarg", line, x, type))
    end
    when "sizeof", "_Alignof", "alignof", "__alignof__", "__alignof" then do
      p = p + 1; k = "alignof"; if t1~v == "sizeof" then k = "sizeof"
      if self~is("(") then if self~isType(p + 1) then do
        p = p + 1; x = self~typeName; self~need(")")
        if self~is("{") then x = self~postfix(.OcN~new("cast", line, x, self~initializer))
        return .OcN~new(k, line, x)
      end
      return .OcN~new(k, line, self~unasked("unary"))
    end
    when "_Generic" then return self~postfix(self~generic(line))
    when "__builtin_types_compatible_p" then do; p = p + 1; self~need("("); x = self~typeName; self~need(","); y = self~typeName; self~need(")"); return .OcN~new("sametype", line, x, y); end
    when "__builtin_choose_expr" then do; p = p + 1; self~need("("); c = self~constant(self~assignment); self~need(","); x = self~assignment; self~need(","); y = self~assignment; self~need(")"); if c \= 0 then return self~postfix(x); return self~postfix(y); end
    otherwise nop
  end
  return self~postfix(self~primary)

/* _Generic(x, int: a, default: b): chosen where it is met, by the type of x */
::method generic private unguarded
  expose T p consts
  use strict arg line
  p = p + 1; self~need("("); x = self~unasked("assignment"); l = .array~new
  do while self~accept(",")
    if self~accept("default") then of = ""
    else do; s = self~specifiers; d = self~declarator(s); of = d[1]; if d~items > 2 then of = "~" || of; if s[2]~hasIndex("const") & (of == "cstr" | of~left(1) == "^") then of = "const" of; end
    self~need(":"); l~append(.array~of(of, self~assignment))
  end
  self~need(")"); c = .false; if x~k == "id" then c = consts~hasIndex(x~a)
  return .OcN~new("generic", line, x, l, c)

::method postfix private unguarded
  expose T p turns
  use strict arg x
  do forever
    t1 = T[p]; if t1~k \== "op" then leave
    select case t1~v
      when "(" then do
        p = p + 1; args = .array~new; was = turns
        if \self~accept(")") then do
          do until \self~accept(","); args~append(self~assignment); end
          self~need(")"); if turns > was & args~items > 1 then do i = 1 to args~items - 1; do j = i + 1 to args~items; self~order(args[i], args[j], .false); end; end
        end
        x = .OcN~new("call", t1~line, x, args); if x~a~k == "id" then if self~inAsking then if wordpos(x~a~a, "sleep usleep") > 0 then x~d = "sorted"
      end
      when "[" then do; p = p + 1; i = self~expression; self~need("]"); x = .OcN~new("index", t1~line, x, i); end
      when "." then do; p = p + 1; c = self~onlyNamed(x); if c \== "" then self~early(c, "whole"); x = .OcN~new("dot", t1~line, x, self~ident); end
      when "->" then do; p = p + 1; x = .OcN~new("arrow", t1~line, x, self~ident); end
      when "++", "--" then do; turns = turns + 1; p = p + 1; x = .OcN~new("post", t1~line, t1~v, x); end
      otherwise leave
    end
  end
  return x

::method primary private unguarded
  expose T p uses enums types aliases inside jumps
  t1 = self~take; line = t1~line; v = t1~v
  select case t1~k
    when "num" then do
      parse var v n s
      real = n~pos(".") > 0 | (n~upper~pos("E") > 0); odd = s~pos("x") > 0; s = s~changeStr("x", "")
      if real then do
        if s == "f" then return .OcN~new("num", line, "float", n)
        return .OcN~new("num", line, "double", n)
      end
      type = "int"; if s~pos("u") > 0 then type = "uint"
      if n > 18446744073709551615 then self~fail("the number" n "is too large for C")
      if s~pos("l") > 0 then type = type~changeStr("int", "long")
      if type == "int" & n > 2147483647 then do; type = "long"; if odd & n <= 4294967295 then type = "uint"; end      /* 0xFFFFFFFF is unsigned, 4294967295 a long */
      if type == "uint" & n > 4294967295 then type = "ulong"
      if n > 9223372036854775807 then type = "ulong"
      return .OcN~new("num", line, type, n)
    end
    when "chr" then return .OcN~new("num", line, "int", v)
    when "str", "ostr" then do
      do while T[p]~k == "str" | (T[p]~k == "ostr" & t1~k == "ostr"); v = v || self~take~v; end
      return .OcN~new(t1~k, line, v)
    end
    when "wstr" then do; do while T[p]~k == "wstr" | T[p]~k == "str"; v = v || self~take~v; end; return .OcN~new("wstr", line, v, t1~m); end
    when "id" then do
      if types~hasIndex(v) then if types[v]~left(2) == "C:" then if types[v]~substr(3) \== v then if \self~isBound(v) then v = types[v]~substr(3)      /* another name for a class */
      if self~is("<") then if types~hasIndex(v) then if types[v]~left(2) == "C:" then self~angle      /* [Stack<NSString *> new] */
      if wordpos(v, "setjmp _setjmp sigsetjmp") > 0 & self~is("(") then jumps = .true
      if v == "super" & self~is(".") then do                 /* super.name, super.name = x */
        if uses \== .nil then uses~put("self")
        p = p + 1; w = self~ident; sup = .OcN~new("super", line)
        return .OcN~new("dot", line, sup, w)
      end
      if (v == "offsetof" | v == "__builtin_offsetof") & self~is("(") then do
        p = p + 1; w = self~typeName; self~need(","); l = .array~of(self~ident)
        do forever; if self~accept(".") then l~append(self~ident); else if self~accept("[") then do; l~append(.array~of(self~expression)); self~need("]"); end; else leave; end; self~need(")")
        return .OcN~new("offset", line, w, l)
      end
      if self~words~hasIndex(v) then do; p = p - 1; self~fail("the word" v "belongs to C and cannot be a name"); end
      if uses \== .nil then if \self~isBound(v) then uses~put(v)
      if \types~hasIndex(v) then if \self~isBound(v) then self~early(v, "class")
      return .OcN~new("id", line, self~own(v))
    end
    when "at" then select case v
      when "@available" then return self~standsOn(line)
      when "@encode" then do
        self~need("("); s = self~specifiers; if s[1]~left(2) == "C:" & self~is(")") then do; p = p + 1; return .OcN~new("encode", line, s[1], ""); end; d = self~declarator(s); self~need(")"); if d~items > 2 then d[1] = "~" || d[1]
        x = ""; if d~items = 2 then x = self~spelled(s, d); return .OcN~new("encode", line, d[1], x)
      end
      when "@selector" then do
        self~need("("); s = ""
        do until self~accept(")"); s = s || self~take~v; end
        return .OcN~new("sel", line, s)
      end
      when "@protocol" then do; self~need("("); n = self~ident; self~need(")"); return .OcN~new("proto", line, n); end
      otherwise self~fail(v, "UNSUPPORTED")
    end
    when "op" then select case v
      when "(" then do
        if self~is("{") then do; if \var("inside") then inside = 0; inside = inside + 1; x = self~block; inside = inside - 1; self~need(")"); return .OcN~new("within", line, x); end      /* ({ .. }) : its value is that of its last statement */
        x = self~expression; self~need(")"); if x~k == "asgn" then x~d = "meant"; return x; end
      when "[" then return self~message(line)
      when "@[" then do
        list = .array~new
        do while \self~accept("]"); list~append(self~assignment); if \self~accept(",") then do; self~need("]"); leave; end; end
        return .OcN~new("oarr", line, list)
      end
      when "@{" then do
        list = .array~new
        do while \self~accept("}")
          k = self~assignment; self~need(":"); list~append(.array~of(k, self~assignment))
          if \self~accept(",") then do; self~need("}"); leave; end
        end
        return .OcN~new("odict", line, list)
      end
      when "@(" then do; x = self~expression; self~need(")"); return .OcN~new("box", line, x); end
      when "@" then do
        if self~is("YES") | self~is("NO") | self~is("true") | self~is("false") then return .OcN~new("box", line, .OcN~new("cast", line, "bool", self~primary))
        if T[p]~k == "str" then do; t1 = self~primary; return .OcN~new("ostr", line, t1~a); end      /* @NAME, and NAME is a text */
        if T[p]~k == "chr" then return .OcN~new("box", line, .OcN~new("cast", line, "char", self~primary))
        if self~accept("-") then return .OcN~new("box", line, .OcN~new("un", line, "-", self~primary))
        return .OcN~new("box", line, self~primary)
      end
      when "^" then return self~blockLiteral(line)
      otherwise nop
    end
    otherwise nop
  end
  p = p - (t1~k \== "end")
  if t1~k == "end" then v = "the end of the text"
  self~fail("an expression cannot begin with" v)

::method alike private unguarded                           /* the same variable, field or property, as written */
  use strict arg x, y, deep
  if \x~isA(.OcN) | \y~isA(.OcN) then return x~isA(.string) & y~isA(.string) & x == y
  if x~k \== y~k | wordpos(x~k, "id arrow dot") = 0 | deep > 4 then return .false
  if x~k == "id" then return x~a == y~a; return self~alike(x~a, y~a, deep + 1) & x~b == y~b
::method sameOrEqual private unguarded                     /* a == b || [a isEqual..: b] : the text is compared as well */
  use strict arg x, y
  if x~k \== "bin" | y~k \== "msg" then return; if x~a \== "==" | y~b~left(7) \== "isEqual" then return
  if y~c~items \= 1 then return
  if (self~alike(x~b, y~a, 0) & self~alike(x~c, y~c[1], 0)) | (self~alike(x~c, y~a, 0) & self~alike(x~b, y~c[1], 0)) then x~d = "setter"
::method onlySums private unguarded                       /* a body that adds up, and no more: the order does not show */
  use strict arg s
  if \s~isA(.OcN) then return s == ""
  select case s~k
    when "block" then do; do x over s~a; if \self~onlySums(x) then return .false; end; return .true; end
    when "if" then return self~onlySums(s~b) & self~onlySums(s~c)
    when "expr" then do
      x = s~a; if \x~isA(.OcN) then return .false; if x~k == "pre" | x~k == "post" then return .true
      return x~k == "asgn" & x~a \== "" & x~a~isA(.string) & wordpos(x~a, "+ - * | & ^") > 0
    end
    otherwise return .false
  end
::method setterTest private unguarded                      /* if (_t != t) { .. _t = t; } and if (_t == t) return; mean the object, not the text */
  use strict arg x, a
  if \x~isA(.OcN) | \a~isA(.OcN) then return
  if x~k \== "bin" then return
  l = .array~of(a); if a~k == "block" then l = a~a
  if x~a == "==" then do; if l~items = 1 then if l[1]~isA(.OcN) then if l[1]~k == "return" then if \l[1]~a~isA(.OcN) then x~d = "setter"; return; end
  if x~a \== "!=" then return
  do s over l
    if \s~isA(.OcN) then iterate; if s~k == "expr" then s = s~a; if \s~isA(.OcN) then iterate; if s~k \== "asgn" then iterate
    y = s~b; if \y~isA(.OcN) then iterate
    do z over .array~of(x~b, x~c); if z~isA(.OcN) then if self~alike(z, y, 0) then x~d = "setter"; end
  end
/* the body of a loop that asks again and again: who sleeps in it does not count on the sleep */
::method askedAgain private unguarded
  expose asking
  use strict arg really
  if \var("asking") then asking = 0; asking = asking + really; b = self~branch; asking = asking - really; return b
::method inAsking private unguarded
  expose asking
  if \var("asking") then return .false; return asking > 0
::method message private unguarded
  expose T p uses arc
  use strict arg line
  if uses \== .nil & self~is("super") then uses~put("self")
  if self~accept("super") then r = .OcN~new("super", line)
  else do; r = self~expression; if arc then if r~k == "id" then if self~forward("class" r~a) then if \self~isBound(r~a) then self~early(r~a, "whole"); if arc then do; c = self~onlyNamed(r); if c \== "" then self~early(c, "whole"); end; end      /* under ARC @class alone does not do, for the class or for one of its objects */
  sel = ""; args = .array~new
  if T[p]~k == "id" & \self~ahead(1, ":") then do; sel = self~ident; self~need("]"); return .OcN~new("msg", line, r, sel, args); end
  do while T[p]~k == "id" | self~is(":")
    if T[p]~k == "id" then sel = sel || self~ident
    self~need(":"); sel = sel || ":"
    args~append(self~assignment)
    do while self~accept(","); args~append(self~assignment); end
  end
  if sel == "" then self~fail("a message without a name")
  self~need("]")
  if sel == "sleepForTimeInterval:" | sel == "sleepUntilDate:" then if self~inAsking then do; x = .OcN~new("msg", line, r, sel, args); x~d = "sorted"; return x; end
  if sel~left(6) == "sorted" then if wordpos(r~k, "msg dot") > 0 then if wordpos(r~b, "allKeys allValues allObjects contentsOfDirectoryAtPath:error: subpathsOfDirectoryAtPath:error: subpathsAtPath:") > 0 then r~d = "sorted"
  return .OcN~new("msg", line, r, sel, args)

/* ^int (int a) { ... } */
::method blockLiteral private unguarded
  expose T p uses bound inside
  use strict arg line
  ret = ""; ps = .array~new
  if \self~is("(") & \self~is("{") then do; s = self~specifiers; ret = self~stars(s[1], s[2]); end
  if self~is("(") then ps = self~params
  if \var("inside") then inside = 0; deep = inside; inside = 0
  outer = uses; uses = .set~new; around = bound; bound = .array~of(.set~new); do x over ps; self~bind(x[2], x[1]); end
  b = self~body
  mine = uses; uses = outer; bound = around; inside = deep
  if outer \== .nil then do u over mine; if \self~isBound(u~strip("L", "=")) then outer~put(u); end
  return .OcN~new("blk", line, ret, ps, b, mine)
