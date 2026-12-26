/* test_appleproxy.rex - tests for the proxy Apple API v0.1.0
   Architecture: Tom Dyer. Code: Muse (Muse Spark 1.3).
   Run from the package root: rexx tests/test_appleproxy.rex
   Exit code 0 = all pass. */
fails = 0
passes = 0

/* ---- checking dispatch: the anti-blindness core ---- */
s = .NSString~msg("stringWithString:", "hello")
call expect s~msg("length") == 5, "NSString length"
call expect s~msg("uppercaseString")~stringValue == "HELLO", "uppercaseString"
call expect .AppleProxy~check("NSString", "-", "length", .array~new)["ok"], -
  "check length ok"
v = .AppleProxy~check("NSString", "-", "lenght", .array~new)
call expect \v["ok"] & v["suggestions"]~hasItem("length"), -
  "misspelt selector refused with suggestion"
v = .AppleProxy~check("NSArray", "-", "objectAtIndex:", .array~new)
call expect \v["ok"] & v["reason"]~pos("ARGUMENTS") > 0, "arity refused"
v = .AppleProxy~check("NSArray", "-", "objectAtIndex:", .array~of("x"))
call expect \v["ok"] & v["reason"]~pos("TYPE") > 0, "type refused"
v = .AppleProxy~check("NSNope", "-", "length", .array~new)
call expect \v["ok"] & v["reason"]~pos("NOT_HERE") > 0, "unknown class"
call expectRefusal s, "lenght", .array~new, "NSInvalidArgumentException", -
  "send unknown selector raises"

/* nil messaging: no-op, logged */
.AppleProxy~resetLog
r = .AppleProxy~send(.nil, "length", .array~new)
call expect r == .nil, "nil message returns nil"
call expect .AppleProxy~callLog~items == 1, "nil message logged"

/* ---- Foundation behaviour ---- */
a = .NSArray~msg("arrayWithObjects:", .array~of( -
  .NSString~msg("stringWithString:", "a"), -
  .NSString~msg("stringWithString:", "b")))
call expect a~msg("count") == 2, "NSArray count"
call expect a~msg("objectAtIndex:", 1)~stringValue == "b", "objectAtIndex:"
call expectRefusal a, "objectAtIndex:", .array~of(5), "NSRangeException", -
  "objectAtIndex: beyond end raises"
m = a~msg("mutableCopy")
m~msg("addObject:", .NSString~msg("stringWithString:", "c"))
call expect m~msg("count") == 3 & a~msg("count") == 2, "mutableCopy is separate"
call expectRefusal m, "addObject:", .array~of(.nil), "NSInvalidArgumentException", "addObject: nil raises"

d = .NSMutableDictionary~new
d~msg("setObject:forKey:", .NSNumber~msg("numberWithInt:", 42), -
  .NSString~msg("stringWithString:", "answer"))
call expect d~msg("objectForKey:", "answer")~msg("intValue") == 42, -
  "NSDictionary round trip, Rexx string key bridged"
call expect d~msg("objectForKey:", "missing") == .nil, "missing key is nil"

n = .NSNumber~msg("numberWithDouble:", 2.5)
call expect n~msg("intValue") == 2 & n~msg("doubleValue") == 2.5, "NSNumber"
call expect .NSString~msg("stringWithFormat:", "n=%@ d=%d", n, 7)~stringValue -
  == "n=2.5 d=7", "stringWithFormat:"

ms = .NSMutableString~msg("stringWithString:", "ab")
ms~msg("appendString:", "cd")
call expect ms~stringValue == "abcd", "NSMutableString append"
call expect s~msg("rangeOfString:", "ll")~location == 2, "rangeOfString:"
call expect s~msg("rangeOfString:", "zz")~location == -
  .AppleProxy~constant("NSNotFound"), "rangeOfString: not found"

set = .NSSet~msg("setWithArray:", a)
call expect set~msg("count") == 2, "NSSet count"
data = .NSData~msg("dataWithBytes:length:", "abc", 3)
call expect data~msg("length") == 3, "NSData length"
date = .NSDate~msg("dateWithTimeIntervalSince1970:", 1000)
call expect date~msg("dateByAddingTimeInterval:", 60)~msg( -
  "timeIntervalSince1970") == 1060, "NSDate arithmetic"
url = .NSURL~msg("URLWithString:", "https://example.com/a/b.txt")
call expect url~msg("host")~stringValue == "example.com", "NSURL host"
call expect url~msg("pathExtension")~stringValue == "txt", "NSURL pathExtension"
err = .NSError~msg("errorWithDomain:code:userInfo:", "TestDomain", 7, .nil)
call expect err~msg("code") == 7, "NSError code"
call expect s~msg("isKindOfClass:", .NSObject) == 1, "isKindOfClass:"
call expect s~msg("respondsToSelector:", "length") == 1, "respondsToSelector:"
call expect s~msg("conformsToProtocol:", "NSCopying") == 1, "conformsToProtocol:"

/* stubbed selector: typed default, logged as stubbed */
.AppleProxy~resetLog
r = .NSArray~new~msg("enumerateObjectsUsingBlock:", .nil)
call expect r == .nil, "stubbed void returns nil"
log = .AppleProxy~callLog
call expect log[log~items]["stubbed"] == 1, "stubbed call logged as stubbed"

/* fault injection (Bench explore) */
.AppleProxy~failNext("length")
call expectRefusal s, "length", .array~new, "FAULT", "failNext raises once"
call expect s~msg("length") == 5, "fault was one-shot"

/* ---- AppKit state, no rendering ---- */
win = .NSWindow~msg("alloc")~msg("initWithContentRect:styleMask:backing:defer:", -
  .array~of(0, 0, 480, 360), 15, 2, 0)
win~msg("setTitle:", "Proxy Window")
call expect win~msg("title")~stringValue == "Proxy Window", "NSWindow title"
call expect win~msg("frame")~width == 480, "NSWindow frame from array struct"
win~msg("makeKeyAndOrderFront:", .nil)
call expect win~msg("isVisible") == 1, "NSWindow visible after order front"
call expect .NSApplication~msg("sharedApplication")~msg("windows")~msg("count") -
  >= 1, "NSApplication windows lists it"

target = .ClickTarget~new
button = .NSButton~msg("alloc")~msg("initWithFrame:", .array~of(10, 10, 80, 24))
button~msg("setTitle:", "Press")
button~msg("setTarget:", target)
button~msg("setAction:", "buttonClicked:")
button~msg("performClick:", .nil)
call expect target~clicks == 1, "target-action delivered on performClick:"
button~msg("setEnabled:", 0)
button~msg("performClick:", .nil)
call expect target~clicks == 1, "disabled button ignores click"

menu = .NSMenu~msg("alloc")~msg("initWithTitle:", "File")
item = menu~msg("addItemWithTitle:action:keyEquivalent:", "Open", "open:", "o")
call expect menu~msg("numberOfItems") == 1 & -
  item~msg("title")~stringValue == "Open", "NSMenu add item"
alert = .NSAlert~new
alert~msg("setMessageText:", "Careful")
alert~msg("addButtonWithTitle:", "OK")
call expect alert~msg("runModal") == 1000, "NSAlert runModal returns, never blocks"

/* ---- runtime functions (Apple Objective-C Runtime page) ---- */
call expect .ObjCRuntime~objc_getClass("NSString") == .NSString, "objc_getClass"
call expect .ObjCRuntime~objc_getClass("NSNope") == .nil, "objc_getClass unknown"
call expect .ObjCRuntime~class_getName(.NSString) == "NSString", "class_getName"
call expect .ObjCRuntime~class_getSuperclass(.NSMutableString) == .NSString, -
  "class_getSuperclass"
call expect .ObjCRuntime~class_respondsToSelector(.NSString, "length") == 1, -
  "class_respondsToSelector"
call expect .ObjCRuntime~sel_isEqual("length", "length") == 1, "sel_isEqual"
spec = .ObjCRuntime~class_getInstanceMethod(.NSArray, "objectAtIndex:")
call expect .ObjCRuntime~method_getName(spec) == "objectAtIndex:", "method_getName"
call expect .ObjCRuntime~method_getTypeEncoding(spec) == "@24@0:8Q16", -
  "method_getTypeEncoding"
call expect .ObjCRuntime~objc_getProtocol("NSCopying") == "NSCopying", -
  "objc_getProtocol"

/* routines */
call expect NSMakeRange(2, 3)~length == 3, "NSMakeRange"
call expect NSClassFromString("NSWindow") == .NSWindow, "NSClassFromString"
call expect NSStringFromClass(.NSWindow)~stringValue == "NSWindow", -
  "NSStringFromClass"


/* ---- part (c): formatters, calendar, predicate, regex, JSON ---- */
epoch0 = .NSDate~msg("dateWithTimeIntervalSince1970:", 0)
cal = .NSCalendar~msg("currentCalendar")
comp = cal~msg("components:fromDate:", 252, epoch0)
call expect comp~msg("year") == 1970 & comp~msg("month") == 1 & -
  comp~msg("day") == 1 & comp~msg("weekday") == 5, "NSCalendar epoch components"
call expect cal~msg("component:fromDate:", 4, epoch0) == 1970, "component:fromDate:"
later = cal~msg("dateByAddingUnit:value:toDate:options:", 16, 1, epoch0, 0)
call expect later~msg("timeIntervalSince1970") == 86400, "dateByAddingUnit day"
fmt = .NSDateFormatter~new
fmt~msg("setDateFormat:", "yyyy-MM-dd")
call expect fmt~msg("stringFromDate:", epoch0)~stringValue == "1970-01-01", -
  "NSDateFormatter stringFromDate:"
call expect fmt~msg("dateFromString:", "2026-12-26")~msg( -
  "timeIntervalSince1970") == 1798243200, "NSDateFormatter dateFromString:"
nf = .NSNumberFormatter~new
nf~msg("setNumberStyle:", 1)
call expect nf~msg("stringFromNumber:", -
  .NSNumber~msg("numberWithDouble:", 1234567.5))~stringValue == "1,234,567.5", -
  "NSNumberFormatter grouping"
call expect nf~msg("numberFromString:", "1,234.5")~msg("doubleValue") == 1234.5, -
  "NSNumberFormatter numberFromString:"
pred = .NSPredicate~msg("predicateWithFormat:", "SELF > 2")
call expect pred~msg("evaluateWithObject:", -
  .NSNumber~msg("numberWithInt:", 5)) == 1, "NSPredicate SELF >"
regex = .NSRegularExpression~msg( -
  "regularExpressionWithPattern:options:error:", "[0-9]+", 0, .nil)
call expect regex~msg("numberOfMatchesInString:options:range:", -
  "a1b22c333", 0, .array~of(0, 8)) == 3, "NSRegularExpression count"
first = regex~msg("firstMatchInString:options:range:", "a1b22", 0, -
  .array~of(0, 5))
call expect first~msg("range")~location == 1 & -
  first~msg("range")~length == 1, "NSRegularExpression first match"
call expect .NSRegularExpression~msg( -
  "regularExpressionWithPattern:options:error:", "(?=x)", 0, .nil) == .nil, -
  "NSRegularExpression lookaround refused as nil"
jsonText = '{"name":"muse","n":42,"list":[1,true,null]}'
jsonData = .NSData~msg("dataWithBytes:length:", jsonText, jsonText~length)
parsed = .NSJSONSerialization~msg("JSONObjectWithData:options:error:", -
  jsonData, 0, .nil)
call expect parsed~msg("objectForKey:", "name")~stringValue == "muse", -
  "NSJSONSerialization parse object"
call expect parsed~msg("objectForKey:", "list")~msg("count") == 3, -
  "NSJSONSerialization parse array"
written = .NSJSONSerialization~msg("dataWithJSONObject:options:error:", -
  parsed, 0, .nil)
reparsed = .NSJSONSerialization~msg("JSONObjectWithData:options:error:", -
  written, 0, .nil)
call expect reparsed~msg("objectForKey:", "n")~msg("intValue") == 42, -
  "NSJSONSerialization round trip"
call expect .NSJSONSerialization~msg("isValidJSONObject:", parsed) == 1, -
  "isValidJSONObject:"


/* ---- part (d): invocation, operations, coding ---- */
sig = .NSMethodSignature~msg("signatureWithObjCTypes:", "@24@0:8Q16")
call expect sig~msg("numberOfArguments") == 3, "NSMethodSignature arguments"
call expect sig~msg("methodReturnType")~stringValue == "@", -
  "NSMethodSignature return type"
inv = .NSInvocation~msg("invocationWithMethodSignature:", sig)
inv~msg("setTarget:", .NSArray~msg("arrayWithObjects:", .array~of("a", "b")))
inv~msg("setSelector:", "objectAtIndex:")
inv~msg("setArgument:atIndex:", 1, 2)
inv~msg("invoke")
call expect inv~msg("getReturnValue:", .nil)~stringValue == "b", -
  "NSInvocation invoke"
queue = .NSOperationQueue~new
op = .NSOperation~new
queue~msg("addOperation:", op)
call expect op~msg("isFinished") == 1 & queue~msg("operationCount") == 0, -
  "NSOperationQueue runs at once"
queue~msg("setSuspended:", 1)
op2 = .NSOperation~new
queue~msg("addOperation:", op2)
call expect queue~msg("operationCount") == 1 & op2~msg("isFinished") == 0, -
  "suspended queue holds"
queue~msg("cancelAllOperations")
queue~msg("setSuspended:", 0)
call expect op2~msg("isCancelled") == 1 & op2~msg("isFinished") == 1, -
  "cancelled operation finishes without main"
coder = .NSCoder~new
coder~msg("encodeObject:forKey:", "value", "k")
call expect coder~msg("decodeObjectForKey:", "k")~stringValue == "value", -
  "NSCoder round trip"
archived = .NSKeyedArchiver~msg( -
  "archivedDataWithRootObject:requiringSecureCoding:error:", -
  .NSDictionary~msg("dictionaryWithObject:forKey:", "v", "k"), 1, .nil)
restored = .NSKeyedUnarchiver~msg( -
  "unarchivedObjectOfClass:fromData:error:", .nil, archived, .nil)
call expect restored~msg("objectForKey:", "k")~stringValue == "v", -
  "NSKeyedArchiver round trip (internal form)"


/* ---- everyday Foundation beyond (a)-(d) ---- */
uuid = .NSUUID~msg("UUID")
call expect uuid~msg("UUIDString")~stringValue~length == 36, "NSUUID string"
counted = .NSCountedSet~new~initWithArray_( -
  .NSArray~msg("arrayWithObjects:", .array~of("a", "a", "b")))
call expect counted~msg("countForObject:", "a") == 2 & -
  counted~msg("count") == 2, "NSCountedSet counts"
ordered = .NSOrderedSet~msg("orderedSetWithArray:", -
  .NSArray~msg("arrayWithObjects:", .array~of("b", "a", "b")))
call expect ordered~msg("count") == 2 & -
  ordered~msg("objectAtIndex:", 0)~stringValue == "b", "NSOrderedSet order"
decimal = .NSDecimalNumber~msg("decimalNumberWithString:", "0.1")
sum = decimal~msg("decimalNumberByAdding:", -
  .NSDecimalNumber~msg("decimalNumberWithString:", "0.2"))
call expect sum~msg("stringValue")~stringValue == "0.3", -
  "NSDecimalNumber 0.1+0.2"
components = .NSURLComponents~msg("componentsWithString:", -
  "https://example.com/path?a=1&b=2")
call expect components~msg("host")~stringValue == "example.com" & -
  components~msg("queryItems")~msg("count") == 2, "NSURLComponents"
call expect .NSThread~msg("isMainThread") == 1, "NSThread main"
lock = .NSLock~new
call expect lock~msg("tryLock") == 1 & lock~msg("tryLock") == 0, -
  "NSLock tryLock"
indexes = .NSMutableIndexSet~new
indexes~msg("addIndex:", 3)
indexes~msg("addIndexesInRange:", .array~of(5, 2))
call expect indexes~msg("count") == 3 & -
  indexes~msg("containsIndex:", 6) == 1, "NSMutableIndexSet"

say "appleproxy tests:" passes "passed," fails "failed"
if fails > 0 then exit 1
exit 0

expect:
use arg condition, label
if condition then passes = passes + 1
else do
  fails = fails + 1
  say "FAIL:" label
end
return

expectRefusal:
use arg receiver, selector, args, needle, label
signal on syntax name refusalCaught
.AppleProxy~send(receiver, selector, args)
fails = fails + 1
say "FAIL (no refusal):" label
return
refusalCaught:
info = condition("O")["ADDITIONAL"][1]
if info~pos(needle) > 0 then passes = passes + 1
else do
  fails = fails + 1
  say "FAIL (wrong refusal):" label "-" info
end
return

::class ClickTarget subclass NSObject
::attribute clicks
::method init
expose clicks
self~initProxy
clicks = 0
return self
::method buttonClicked_
expose clicks
use arg sender
clicks = clicks + 1

::requires "../src/appleproxy.cls"
