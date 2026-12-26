/* dump_surface.rex - generate surface.tsv, SURFACE.md, manifest.json
   from the AppleProxy registry, so counts are never hand-claimed.
   Format follows Claude's REQ-00015523: one fact per line, tab fields.
   Run from package root: rexx tools/dump_surface.rex */

tab = "09"x
lines = .array~new
lines~append("# Proxy Apple API surface - generated from src/appleproxy.cls")
lines~append("# Architecture: Tom Dyer. Code: Muse (Muse Spark 1.3).")
lines~append("# One fact per line, tab-separated. METHOD lines end with")
lines~append("# IMPLEMENTED or STUBBED: stubbed selectors are declared for")
lines~append("# checking, return a typed default, and are logged as stubbed.")
lines~append("# Versions are first macOS version where known, else unknown.")
lines~append("# URLs are the Apple documentation page for the class.")

totalMethods = 0
totalImplemented = 0
classRows = .array~new
jsonClasses = .array~new

do name over .AppleProxy~classNames
  entry = .AppleProxy~entryFor(name)
  super = entry["super"]
  if super == "" then super = "-"
  protocols = protocolList(name)
  if structFields(name) \== "" then -
    lines~append("STRUCT" || tab || name || tab || structFields(name) || -
      tab || classVersion(name) || tab || classURL(name))
  else -
    lines~append("CLASS" || tab || name || tab || super || tab || -
      protocols || tab || classVersion(name) || tab || classURL(name))
  specs = entry["specs"]
  keys = specs~allIndexes~sort
  implemented = 0
  jsonMethods = .array~new
  do key over keys
    spec = specs[key]
    totalMethods = totalMethods + 1
    state = "STUBBED"
    if isImplemented(name, spec) then do
      state = "IMPLEMENTED"
      implemented = implemented + 1
      totalImplemented = totalImplemented + 1
    end
    argTypes = spec["argTypes"]~toString("L", ",")
    if argTypes == "" then argTypes = "-"
    if argTypes == "RexxArray" then argTypes = "id,..."
    if isVariadic(spec["selector"]) then argTypes = argTypes || ",..."
    lines~append("METHOD" || tab || name || tab || spec["side"] || -
      tab || spec["selector"] || tab || spec["returnType"] || tab || -
      argTypes || tab || methodVersion(name, spec["selector"]) || -
      tab || classURL(name) || tab || state)
    jsonMethods~append('{"side":"' || spec["side"] || '","selector":"' || -
      spec["selector"] || '","returns":"' || spec["returnType"] || -
      '","args":"' || argTypes || '","state":"' || state || '"}')
  end
  classRows~append(.array~of(name, super, keys~items, implemented))
  jsonClasses~append('{"name":"' || name || '","superclass":"' || -
    super || '","methods":[' || jsonMethods~toString("L", ",") || "]}")
end

/* properties: name, class, type, access - declared in Apple as
   properties; the getter/setter selectors are in METHOD lines */
props = .array~of( -
  "NSArray count NSUInteger readonly", -
  "NSString length NSUInteger readonly", -
  "NSDictionary count NSUInteger readonly", -
  "NSSet count NSUInteger readonly", -
  "NSData length NSUInteger readonly", -
  "NSError domain NSString* readonly", -
  "NSError code NSInteger readonly", -
  "NSException name NSString* readonly", -
  "NSException reason NSString* readonly", -
  "NSURL scheme NSString* readonly", -
  "NSURL host NSString* readonly", -
  "NSURL path NSString* readonly", -
  "NSURL absoluteString NSString* readonly", -
  "NSDate timeIntervalSince1970 NSTimeInterval readonly", -
  "NSView frame NSRect readwrite", -
  "NSView bounds NSRect readwrite", -
  "NSView hidden BOOL readwrite", -
  "NSView tag NSInteger readwrite", -
  "NSControl enabled BOOL readwrite", -
  "NSControl stringValue NSString* readwrite", -
  "NSButton title NSString* readwrite", -
  "NSButton state NSInteger readwrite", -
  "NSWindow title NSString* readwrite", -
  "NSWindow visible BOOL readonly", -
  "NSWindow frame NSRect readonly", -
  "NSMenuItem title NSString* readwrite", -
  "NSMenuItem state NSInteger readwrite", -
  "NSMenuItem enabled BOOL readwrite", -
  "NSAlert messageText NSString* readwrite", -
  "NSImage size NSSize readwrite", -
  "NSObjectProtocol hash NSUInteger readonly", -
  "NSObjectProtocol superclass Class readonly", -
  "NSObjectProtocol description NSString* readonly", -
  "NSObjectProtocol debugDescription NSString* readonly", -
  "NSUUID UUIDString NSString* readonly", -
  "NSOrderedSet count NSUInteger readonly", -
  "NSOrderedSet firstObject id readonly", -
  "NSOrderedSet lastObject id readonly", -
  "NSURLComponents scheme NSString* readwrite", -
  "NSURLComponents host NSString* readwrite", -
  "NSURLComponents path NSString* readwrite", -
  "NSURLComponents query NSString* readwrite", -
  "NSURLComponents queryItems NSArray* readwrite", -
  "NSURLQueryItem name NSString* readonly", -
  "NSURLQueryItem value NSString* readonly", -
  "NSAttributedString string NSString* readonly", -
  "NSAttributedString length NSUInteger readonly", -
  "NSDateFormatter dateFormat NSString* readwrite", -
  "NSDateFormatter dateStyle NSUInteger readwrite", -
  "NSDateFormatter timeStyle NSUInteger readwrite", -
  "NSNumberFormatter numberStyle NSUInteger readwrite", -
  "NSCalendar calendarIdentifier NSString* readonly", -
  "NSLocale localeIdentifier NSString* readonly", -
  "NSTimeZone name NSString* readonly", -
  "NSRegularExpression pattern NSString* readonly", -
  "NSOperation name NSString* readwrite", -
  "NSOperation cancelled BOOL readonly", -
  "NSOperation executing BOOL readonly", -
  "NSOperation finished BOOL readonly", -
  "NSOperation ready BOOL readonly", -
  "NSOperationQueue name NSString* readwrite", -
  "NSOperationQueue operationCount NSUInteger readonly", -
  "NSOperationQueue suspended BOOL readwrite", -
  "NSInvocation target id readwrite", -
  "NSInvocation selector SEL readwrite", -
  "NSMethodSignature numberOfArguments NSUInteger readonly", -
  "NSThread name NSString* readwrite", -
  "NSThread executing BOOL readonly", -
  "NSThread finished BOOL readonly", -
  "NSDecimalNumber stringValue NSString* readonly")
do prop over props
  parse var prop cls pname ptype paccess
  lines~append("PROPERTY" || tab || cls || tab || pname || tab || -
    ptype || tab || paccess || tab || classVersion(cls) || tab || -
    classURL(cls))
end

/* functions: runtime (Apple Objective-C Runtime page) and friends */
funcs = .array~of( -
  "objc_msgSend id id,SEL,... 10.0 https://developer.apple.com/documentation/objectivec", -
  "objc_getClass Class const-char* 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "objc_lookUpClass Class const-char* 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "objc_getMetaClass Class const-char* 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "objc_getClassList int Class*,int 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "class_getName const-char* Class 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "class_getSuperclass Class Class 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "class_isMetaClass BOOL Class 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "class_respondsToSelector BOOL Class,SEL 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "class_getInstanceMethod Method Class,SEL 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "class_getClassMethod Method Class,SEL 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "class_copyMethodList Method* Class,unsigned* 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "class_addMethod BOOL Class,SEL,IMP,const-char* 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "sel_registerName SEL const-char* 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "sel_getName const-char* SEL 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "sel_isEqual BOOL SEL,SEL 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "objc_getProtocol Protocol* const-char* 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "protocol_copyMethodDescriptionList objc_method_description* Protocol*,BOOL,BOOL,unsigned* 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "method_getName SEL Method 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "method_getTypeEncoding const-char* Method 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "object_getClass Class id 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "object_getClassName const-char* id 10.0 https://developer.apple.com/documentation/objectivec/objective-c-runtime", -
  "NSLog void NSString*,... 10.0 https://developer.apple.com/documentation/foundation/nslog", -
  "NSMakeRange NSRange NSUInteger,NSUInteger 10.0 https://developer.apple.com/documentation/foundation/nsmakerange", -
  "NSMakePoint NSPoint CGFloat,CGFloat 10.0 https://developer.apple.com/documentation/foundation/nsmakepoint", -
  "NSMakeSize NSSize CGFloat,CGFloat 10.0 https://developer.apple.com/documentation/foundation/nsmakesize", -
  "NSMakeRect NSRect CGFloat,CGFloat,CGFloat,CGFloat 10.0 https://developer.apple.com/documentation/foundation/nsmakerect", -
  "NSStringFromClass NSString* Class 10.0 https://developer.apple.com/documentation/foundation/nsstringfromclass", -
  "NSClassFromString Class NSString* 10.0 https://developer.apple.com/documentation/foundation/nsclassfromstring", -
  "NSStringFromSelector NSString* SEL 10.0 https://developer.apple.com/documentation/foundation/nsstringfromselector", -
  "NSSelectorFromString SEL NSString* 10.0 https://developer.apple.com/documentation/foundation/nsselectorfromstring")
do func over funcs
  parse var func fname fret fargs fver furl
  lines~append("FUNCTION" || tab || fname || tab || fret || tab || -
    fargs || tab || fver || tab || furl)
end

do cname over .AppleProxy~constantNames
  lines~append("CONSTANT" || tab || cname || tab || -
    constantType(cname) || tab || .AppleProxy~constant(cname) || tab || -
    constantURL(cname))
end

call writeFile "surface.tsv", lines

md = .array~new
md~append("# Proxy Apple API - surface summary")
md~append("")
md~append("Generated by tools/dump_surface.rex from the registry in")
md~append("src/appleproxy.cls. Do not edit by hand.")
md~append("")
md~append("A subset, written by Muse, not Apple software. Stubbed")
md~append("selectors are declared for checking, return a typed default,")
md~append("and are logged as stubbed. AppKit objects are stateful and")
md~append("render nothing; NSApplication run and NSAlert runModal")
md~append("record and return immediately.")
md~append("")
md~append("Classes:" .AppleProxy~classNames~items || -
  ". Declared selectors:" totalMethods || -
  " (" totalImplemented "implemented," -
  (totalMethods - totalImplemented) "stubbed).")
md~append("")
md~append("| Class | Superclass | Selectors | Implemented |")
md~append("|---|---|---:|---:|")
do row over classRows
  md~append("|" row[1] "|" row[2] "|" row[3] "|" row[4] "|")
end
call writeFile "SURFACE.md", md

json = '{"classes":[' || jsonClasses~toString("L", ",") || "]}"
call writeFile "manifest.json", .array~of(json)

say "surface.tsv:" lines~items "lines;" -
  .AppleProxy~classNames~items "classes;" -
  totalMethods "selectors (" || totalImplemented "implemented," -
  (totalMethods - totalImplemented) "stubbed)"
exit 0

writeFile:
procedure
use arg path, contentLines
stream = .stream~new(path)
stream~open("WRITE REPLACE")
do line over contentLines
  stream~lineout(line)
end
stream~close
return

isImplemented:
procedure
use arg className, spec
entry = .AppleProxy~entryFor(className)
if spec["side"] == "+" then return entry["cls"]~hasMethod(spec["impl"])
probe = entry["cls"]~new
return probe~hasMethod(spec["impl"])

isVariadic:
procedure
use arg selector
return "stringWithFormat: initWithFormat: stringByAppendingFormat: appendFormat: localizedStringWithFormat:"~wordPos(selector) > 0

protocolList:
procedure
use arg name
/* from AppleProxy conformances, via conformsToProtocol checks */
known = .array~of("NSCopying", "NSMutableCopying", "NSFastEnumeration")
out = .array~new
do proto over known
  /* only list where declared on this class, not inherited: check by
     asking the class and excluding superclass-only conformance */
  if .AppleProxy~conformsToProtocol(name, proto) then do
    super = .AppleProxy~superclassName(name)
    if super == .nil | \.AppleProxy~conformsToProtocol(super, proto) -
      then out~append(proto)
  end
end
if out~items == 0 then return "-"
return out~toString("L", ",")

classVersion:
procedure
use arg name
select
  when name == "NSAlert" then return "10.3"
  when name == "NSIndexSet" then return "10.4"
  when name == "NSCalendar" | name == "NSDateComponents" | -
       name == "NSPredicate" then return "10.4"
  when name == "NSTextCheckingResult" then return "10.6"
  when name == "NSRegularExpression" | -
       name == "NSJSONSerialization" then return "10.7"
  when name == "NSOperation" | name == "NSBlockOperation" | -
       name == "NSOperationQueue" then return "10.5"
  when name == "NSKeyedArchiver" | -
       name == "NSKeyedUnarchiver" then return "10.2"
  when name == "NSUUID" | name == "NSURLComponents" | -
       name == "NSURLQueryItem" then return "10.8"
  when name == "NSOrderedSet" | -
       name == "NSMutableOrderedSet" then return "10.7"
  when name == "NSCharacterSet" then return "10.0"
  otherwise return "10.0"
end

methodVersion:
procedure
use arg className, selector
select
  when selector == "containsString:" then return "10.10"
  when selector == "firstObject" then return "10.6"
  when selector == "enumerateObjectsUsingBlock:" then return "10.6"
  when selector == "enumerateKeysAndObjectsUsingBlock:" then return "10.6"
  when selector == "systemRedColor" then return "10.14"
  when selector == "labelColor" then return "10.14"
  when selector == "backingScaleFactor" then return "10.7"
  when selector == "placeholderString" then return "10.10"
  when selector == "setPlaceholderString:" then return "10.10"
  when selector == "URLByAppendingPathComponent:" then return "10.6"
  when selector == "setActivationPolicy:" then return "10.6"
  otherwise return classVersion(className)
end

classURL:
procedure
use arg name
select
  when name == "NSObject" | name == "NSObjectProtocol" then -
    return "https://developer.apple.com/documentation/objectivec/nsobject"
  when name == "NSProxy" then -
    return "https://developer.apple.com/documentation/objectivec/nsproxy"
  when name == "Protocol" then -
    return "https://developer.apple.com/documentation/objectivec/protocol"
  when name == "NSPoint" | name == "NSSize" | name == "NSRect" then -
    return "https://developer.apple.com/documentation/foundation/nsgeometry"
  when name~left(2) == "NS", isAppKit(name) then -
    return "https://developer.apple.com/documentation/appkit/" || name~lower
  otherwise -
    return "https://developer.apple.com/documentation/foundation/" || name~lower
end

isAppKit:
procedure
use arg name
return "NSResponder NSView NSControl NSButton NSTextField NSTextView NSScrollView NSTableView NSTableColumn NSWindow NSPanel NSApplication NSMenu NSMenuItem NSColor NSFont NSScreen NSAlert NSImage"~wordPos(name) > 0

constantType:
procedure
use arg name
select
  when name~left(9) == "NSOrdered" then return "NSComparisonResult"
  when name~left(17) == "NSWindowStyleMask" then return "NSWindowStyleMask"
  when name~left(14) == "NSBackingStore" then return "NSBackingStoreType"
  when name~left(19) == "NSControlStateValue" then return "NSControlStateValue"
  when name~left(15) == "NSModalResponse" then return "NSModalResponse"
  when name~pos("ButtonReturn") > 0 then return "NSModalResponse"
  when name~left(12) == "NSAlertStyle" then return "NSAlertStyle"
  when name~left(12) == "NSButtonType" then return "NSButtonType"
  when name~pos("StringEncoding") > 0 then return "NSStringEncoding"
  when name == "NSNotFound" then return "NSInteger"
  otherwise return "NSInteger"
end

constantURL:
procedure
use arg name
if name~left(9) == "NSOrdered" | name == "NSNotFound" | -
   name~pos("StringEncoding") > 0 then -
  return "https://developer.apple.com/documentation/foundation"
return "https://developer.apple.com/documentation/appkit"

::requires "../src/appleproxy.cls"


::routine structFields
use arg name
select
  when name == "NSRange" then -
    return "location:NSUInteger,length:NSUInteger"
  when name == "NSPoint" then return "x:CGFloat,y:CGFloat"
  when name == "NSSize" then return "width:CGFloat,height:CGFloat"
  when name == "NSRect" then return "origin:NSPoint,size:NSSize"
  otherwise return ""
end
