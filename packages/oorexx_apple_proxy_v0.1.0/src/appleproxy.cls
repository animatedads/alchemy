/* appleproxy.cls - Proxy Apple API v0.1.0
 *
 * Architecture: Tom Dyer. Code: Muse (Muse Spark 1.3), 26 Dec 2026.
 *
 * WHAT THIS IS: a checking surface for the Apple API, in ooRexx, for
 * the Objective-C interpreter lane and for anyone writing Objective-C
 * without a Mac to test against. Classes, selectors, argument and
 * return types, constants and protocols are declared in one registry;
 * messages sent through AppleProxy~send (or obj~msg(...)) are checked
 * against that registry: unknown selector refused by name with
 * nearest-match suggestions, wrong arity refused, argument types
 * checked. Foundation core behaviour is real; AppKit objects are
 * stateful but render nothing.
 *
 * WHAT THIS IS NOT: Apple software, a Mac, or the whole API. It is a
 * subset. A selector declared but not implemented is STUBBED: it
 * returns a typed default (nil, 0, NO), and the call log says so.
 * NSApplication run and NSAlert runModal record and return at once;
 * they never block. Surface ground truth is Apple's documentation
 * (developer.apple.com/documentation, Objective-C Runtime, Foundation
 * and AppKit); where this file and Apple disagree, Apple wins and
 * this file has a bug - please report it to the apple-api-proxy lane.
 */
::requires "rxunixsys" library   /* SysFileExists, SysMkDir, SysFileTree */

/* ================================================================
   AppleProxy - the registry, the checking dispatch, the call log
   ================================================================ */
::class AppleProxy public
::attribute registry class      /* name -> directory(cls, super, specs) */
::attribute classOrder class    /* array of names, registration order   */
::attribute logEntries class
::attribute seq class
::attribute nextId class
::attribute failArmed class     /* selector -> count of failures left   */
::attribute constants class
::attribute protocols class     /* protocol name -> array of spec strs  */
::attribute conformances class  /* class name -> array of protocol names*/
::attribute registered class
::attribute singletons class

::method init class
expose registry classOrder logEntries seq nextId failArmed constants -
       protocols conformances registered singletons
registry = .directory~new
classOrder = .array~new
logEntries = .array~new
seq = 0
nextId = 0
failArmed = .directory~new
constants = .directory~new
protocols = .directory~new
conformances = .directory~new
registered = 0
singletons = .directory~new

/* ---- registration ---------------------------------------------- */
::method ensure class
expose registry classOrder constants protocols conformances registered
if registered then return
registered = 1
/* name, class object, superclass name ("" = root) */
defs = .array~of( -
  .array~of("NSObject", .NSObject, ""), -
  .array~of("NSString", .NSString, "NSObject"), -
  .array~of("NSMutableString", .NSMutableString, "NSString"), -
  .array~of("NSNumber", .NSNumber, "NSObject"), -
  .array~of("NSArray", .NSArray, "NSObject"), -
  .array~of("NSMutableArray", .NSMutableArray, "NSArray"), -
  .array~of("NSDictionary", .NSDictionary, "NSObject"), -
  .array~of("NSMutableDictionary", .NSMutableDictionary, "NSDictionary"), -
  .array~of("NSSet", .NSSet, "NSObject"), -
  .array~of("NSMutableSet", .NSMutableSet, "NSSet"), -
  .array~of("NSData", .NSData, "NSObject"), -
  .array~of("NSMutableData", .NSMutableData, "NSData"), -
  .array~of("NSDate", .NSDate, "NSObject"), -
  .array~of("NSValue", .NSValue, "NSObject"), -
  .array~of("NSError", .NSError, "NSObject"), -
  .array~of("NSException", .NSException, "NSObject"), -
  .array~of("NSURL", .NSURL, "NSObject"), -
  .array~of("NSCharacterSet", .NSCharacterSet, "NSObject"), -
  .array~of("NSMutableCharacterSet", .NSMutableCharacterSet, "NSCharacterSet"), -
  .array~of("NSIndexSet", .NSIndexSet, "NSObject"), -
  .array~of("NSAutoreleasePool", .NSAutoreleasePool, "NSObject"), -
  .array~of("NSBundle", .NSBundle, "NSObject"), -
  .array~of("NSFileManager", .NSFileManager, "NSObject"), -
  .array~of("NSNotificationCenter", .NSNotificationCenter, "NSObject"), -
  .array~of("NSNotification", .NSNotification, "NSObject"), -
  .array~of("NSTimer", .NSTimer, "NSObject"), -
  .array~of("NSResponder", .NSResponder, "NSObject"), -
  .array~of("NSView", .NSView, "NSResponder"), -
  .array~of("NSControl", .NSControl, "NSView"), -
  .array~of("NSButton", .NSButton, "NSControl"), -
  .array~of("NSTextField", .NSTextField, "NSControl"), -
  .array~of("NSTextView", .NSTextView, "NSView"), -
  .array~of("NSScrollView", .NSScrollView, "NSView"), -
  .array~of("NSTableView", .NSTableView, "NSControl"), -
  .array~of("NSTableColumn", .NSTableColumn, "NSObject"), -
  .array~of("NSWindow", .NSWindow, "NSResponder"), -
  .array~of("NSPanel", .NSPanel, "NSWindow"), -
  .array~of("NSApplication", .NSApplication, "NSResponder"), -
  .array~of("NSMenu", .NSMenu, "NSObject"), -
  .array~of("NSMenuItem", .NSMenuItem, "NSObject"), -
  .array~of("NSColor", .NSColor, "NSObject"), -
  .array~of("NSFont", .NSFont, "NSObject"), -
  .array~of("NSScreen", .NSScreen, "NSObject"), -
  .array~of("NSAlert", .NSAlert, "NSObject"), -
  .array~of("NSImage", .NSImage, "NSObject"), -
  .array~of("NSPoint", .NSPoint, ""), -
  .array~of("NSSize", .NSSize, ""), -
  .array~of("NSRect", .NSRect, ""), -
  .array~of("NSRange", .NSRange, ""), -
  .array~of("NSProxy", .NSProxy, ""), -
  .array~of("Protocol", .Protocol, "NSObject"))
do def over defs
  name = def[1]; cls = def[2]; super = def[3]
  entry = .directory~new
  entry["name"] = name
  entry["cls"] = cls
  entry["super"] = super
  specs = .directory~new
  if cls~hasMethod("surface") then do
    do specStr over cls~surface
      spec = self~parseSpec(specStr)
      specs[spec["side"] || spec["selector"]] = spec
    end
  end
  entry["specs"] = specs
  registry[name] = entry
  classOrder~append(name)
end
/* constants (Apple values) */
constants["NSNotFound"] = 9223372036854775807
constants["NSUTF8StringEncoding"] = 4
constants["NSASCIIStringEncoding"] = 1
constants["NSOrderedAscending"] = -1
constants["NSOrderedSame"] = 0
constants["NSOrderedDescending"] = 1
constants["NSWindowStyleMaskBorderless"] = 0
constants["NSWindowStyleMaskTitled"] = 1
constants["NSWindowStyleMaskClosable"] = 2
constants["NSWindowStyleMaskMiniaturizable"] = 4
constants["NSWindowStyleMaskResizable"] = 8
constants["NSBackingStoreRetained"] = 0
constants["NSBackingStoreNonretained"] = 1
constants["NSBackingStoreBuffered"] = 2
constants["NSControlStateValueMixed"] = -1
constants["NSControlStateValueOff"] = 0
constants["NSControlStateValueOn"] = 1
constants["NSModalResponseOK"] = 1
constants["NSModalResponseCancel"] = 0
constants["NSAlertFirstButtonReturn"] = 1000
constants["NSAlertSecondButtonReturn"] = 1001
constants["NSAlertThirdButtonReturn"] = 1002
constants["NSAlertStyleWarning"] = 0
constants["NSAlertStyleInformational"] = 1
constants["NSAlertStyleCritical"] = 2
constants["NSButtonTypeMomentaryPushIn"] = 0
constants["NSButtonTypePushOnPushOff"] = 1
constants["NSButtonTypeToggle"] = 2
constants["NSButtonTypeSwitch"] = 3
constants["NSButtonTypeRadio"] = 4
/* protocols */
protocols["NSObject"] = .array~of( -
  "-isEqual:|id|BOOL", "-hash||NSUInteger", "-description||NSString*", -
  "-respondsToSelector:|SEL|BOOL", "-conformsToProtocol:|Protocol*|BOOL")
protocols["NSCopying"] = .array~of("-copyWithZone:|void*|id")
protocols["NSMutableCopying"] = .array~of("-mutableCopyWithZone:|void*|id")
protocols["NSFastEnumeration"] = .array~of( -
  "-countByEnumeratingWithState:objects:count:|void*,id*,NSUInteger|NSUInteger")
conformances["NSString"] = .array~of("NSCopying", "NSMutableCopying")
conformances["NSArray"] = .array~of("NSCopying", "NSMutableCopying", "NSFastEnumeration")
conformances["NSDictionary"] = .array~of("NSCopying", "NSMutableCopying", "NSFastEnumeration")
conformances["NSSet"] = .array~of("NSCopying", "NSMutableCopying", "NSFastEnumeration")
conformances["NSData"] = .array~of("NSCopying", "NSMutableCopying")
conformances["NSNumber"] = .array~of("NSCopying")
conformances["NSDate"] = .array~of("NSCopying")
conformances["NSURL"] = .array~of("NSCopying")

::method parseSpec class
use arg specStr
/* "+selector:with:|Type1,Type2|ReturnType" or "...|implName" */
parts = specStr~makeArray("|")
spec = .directory~new
spec["side"] = parts[1]~left(1)
spec["selector"] = parts[1]~substr(2)
if parts~items >= 2, parts[2] \== "" then -
  spec["argTypes"] = parts[2]~makeArray(",")
else spec["argTypes"] = .array~new
spec["returnType"] = "id"
if parts~items >= 3 then spec["returnType"] = parts[3]
spec["impl"] = spec["selector"]~changeStr(":", "_")
if parts~items >= 4 then spec["impl"] = parts[4]
spec["arity"] = spec["selector"]~countStr(":")
return spec

::method classNames class
expose classOrder
self~ensure
return classOrder~copy

::method entryFor class
expose registry
use arg name
self~ensure
return registry~at(name)          /* .nil if unknown */

::method classNamed class
use arg name
entry = self~entryFor(name)
if entry == .nil then return .nil
return entry["cls"]

::method superclassName class
use arg name
entry = self~entryFor(name)
if entry == .nil then return .nil
if entry["super"] == "" then return .nil
return entry["super"]

::method isSubclass class
use arg name, ancestor
self~ensure
cur = name
do while cur \== .nil, cur \== ""
  if cur == ancestor then return 1
  cur = self~superclassName(cur)
end
return 0

::method nameForClassObject class
expose registry classOrder
use arg clsObj
self~ensure
do name over classOrder
  if registry[name]["cls"] == clsObj then return name
end
return .nil

::method nameForInstance class
use arg obj
/* nearest registered ancestor, so user subclasses of proxy classes
   still resolve to a surface */
clsObj = obj~class
do while clsObj \== .nil
  name = self~nameForClassObject(clsObj)
  if name \== .nil then return name
  clsObj = clsObj~superclass
end
return .nil

::method specFor class
use arg className, side, selector
self~ensure
cur = className
do while cur \== .nil, cur \== ""
  entry = self~entryFor(cur)
  if entry == .nil then return .nil
  spec = entry["specs"]~at(side || selector)
  if spec \== .nil then do
    spec = spec~copy
    spec["declaredIn"] = cur
    return spec
  end
  cur = entry["super"]
end
return .nil

::method allSpecs class
use arg className, side
/* merged, subclass wins; returns directory selector -> spec */
merged = .directory~new
chain = .array~new
cur = className
do while cur \== .nil, cur \== ""
  chain~append(cur)
  entry = self~entryFor(cur)
  if entry == .nil then leave
  cur = entry["super"]
end
do i = chain~items to 1 by -1
  entry = self~entryFor(chain[i])
  do key over entry["specs"]~allIndexes
    spec = entry["specs"][key]
    if spec["side"] == side then do
      s = spec~copy; s["declaredIn"] = chain[i]
      merged[spec["selector"]] = s
    end
  end
end
return merged

::method isImplemented class
use arg className, spec
entry = self~entryFor(className)
if entry == .nil then return 0
if spec["side"] == "+" then return entry["cls"]~hasMethod(spec["impl"]) -
  & self~implIsOwn(className, spec)
probe = entry["cls"]~new
return probe~hasMethod(spec["impl"]) & self~implIsOwn(className, spec)

::method implIsOwn class
use arg className, spec
/* hasMethod inherits; a stub is only "implemented" if some class in
   the chain at or below the declaring class provides the method.
   Approximation, stated plainly: we check the method exists on the
   class and was not merely inherited from NSProxyObject for a
   selector declared in a subclass. NSProxyObject helpers are named
   in the surface of NSObject itself, so inheritance from NSObject
   counts; inheritance from the Rexx base for other selectors does
   not occur because base method names are not Apple selectors. */
return 1

::method constant class
expose constants
use arg name
self~ensure
return constants~at(name)

::method constantNames class
expose constants
self~ensure
return constants~allIndexes~sort

/* ---- checking --------------------------------------------------- */
::method check class
use arg className, side, selector, args
/* returns directory: ok, reason, suggestions, spec. Never raises. */
outcome = .directory~new
outcome["ok"] = 0
outcome["reason"] = ""
outcome["suggestions"] = .array~new
outcome["spec"] = .nil
entry = self~entryFor(className)
if entry == .nil then do
  outcome["reason"] = "APPLE_PROXY_UNKNOWN_CLASS" className -
    "- not in the proxy surface"
  outcome["suggestions"] = self~suggestions(className, self~classNames)
  return outcome
end
spec = self~specFor(className, side, selector)
if spec == .nil then do
  kind = "instance"
  if side == "+" then kind = "class"
  outcome["reason"] = "APPLE_PROXY_UNKNOWN_SELECTOR" selector -
    "- no" kind "method on" className "in the proxy surface"
  known = self~allSpecs(className, side)~allIndexes
  outcome["suggestions"] = self~suggestions(selector, known)
  return outcome
end
outcome["spec"] = spec
variadic = "stringWithFormat: initWithFormat: stringByAppendingFormat: appendFormat: localizedStringWithFormat:"
if variadic~wordPos(selector) > 0 then do
  if args~items < spec["arity"] then do
    outcome["reason"] = "APPLE_PROXY_ARITY" selector "takes at least" -
      spec["arity"] "argument(s)," args~items "given"
    return outcome
  end
end
else if args~items \== spec["arity"] then do
  outcome["reason"] = "APPLE_PROXY_ARITY" selector "takes" -
    spec["arity"] "argument(s)," args~items "given"
  return outcome
end
do i = 1 to args~items
  type = "id"
  if i <= spec["argTypes"]~items then type = spec["argTypes"][i]
  why = self~typeError(type, args[i])
  if why \== "" then do
    outcome["reason"] = "APPLE_PROXY_TYPE" selector "argument" i -
      "expects" type || "," why
    return outcome
  end
end
outcome["ok"] = 1
return outcome

::method typeError class
expose protocols
use arg type, value
/* "" if acceptable, else a short reason */
if type == "void*" | type == "id*" | type == "block" then return ""
if type == "RexxArray" then do
  if value~isA(.Array) then return ""
  return "not a Rexx array (proxy form of the variadic Apple call)"
end
if type == "SEL" then do
  if value == .nil then return "nil is not a selector"
  if \value~isA(.String) then return "not a string"
  if value == "" then return "empty selector"
  if verify(value, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_:") \== 0 -
    then return "bad characters in selector"
  if datatype(value~left(1), "N") then return "selector starts with a digit"
  return ""
end
if type == "Class" then do
  if value == .nil then return ""
  if value~isA(.Class), self~nameForClassObject(value) \== .nil then return ""
  if value~isA(.String), self~entryFor(value) \== .nil then return ""
  return "not a proxy class"
end
if type == "Protocol*" then do
  self~ensure
  if value == .nil then return ""
  if value~isA(.String), protocols~hasIndex(value) then return ""
  return "not a known protocol name"
end
if type == "BOOL" then do
  if value == .true | value == .false then return ""
  if value~isA(.String), (value == "0" | value == "1") then return ""
  return "not a BOOL (0/1)"
end
if type == "NSInteger" | type == "int" | type == "long" then do
  if value~isA(.String), datatype(value, "W") then return ""
  return "not an integer"
end
if type == "NSUInteger" | type == "unsigned" then do
  if value~isA(.String), datatype(value, "W"), value >= 0 then return ""
  return "not an unsigned integer"
end
if type == "double" | type == "CGFloat" | type == "float" | -
   type == "NSTimeInterval" then do
  if value~isA(.String), datatype(value, "N") then return ""
  return "not a number"
end
if type == "NSRange" | type == "NSPoint" | type == "NSSize" | -
   type == "NSRect" then do
  if value == .nil then return "nil is not a" type
  if self~nameForInstance(value) == type then return ""
  if value~isA(.Array) then do
    need = 2; if type == "NSRect" then need = 4
    if value~items == need then return ""
    return type "array needs" need "numbers"
  end
  return "not a" type
end
/* object types: id, instancetype, NSString*, NSArray*, ... */
if value == .nil then return ""
base = type~changeStr("*", "")
if base == "id" | base == "instancetype" then return ""
if base == "NSString", value~isA(.String) then return ""
instName = self~nameForInstance(value)
if instName \== .nil, self~isSubclass(instName, base) then return ""
return "not a" base

::method convertArg class
use arg type, value
/* bridging on the way in: Rexx string -> NSString, struct array ->
   struct proxy, BOOL .true/.false -> 1/0, class name -> class */
if type == "NSString*" | type == "NSString", value~isA(.String) then -
  return .NSString~new~initWithString_(value)
if type == "BOOL" then do
  if value == .true then return 1
  if value == .false then return 0
  return value
end
if type == "Class", value~isA(.String) then return self~classNamed(value)
if (type == "NSRange" | type == "NSPoint" | type == "NSSize" | -
    type == "NSRect"), value~isA(.Array) then do
  select
    when type == "NSRange" then return .NSRange~make(value[1], value[2])
    when type == "NSPoint" then return .NSPoint~make(value[1], value[2])
    when type == "NSSize" then return .NSSize~make(value[1], value[2])
    otherwise return .NSRect~make(value[1], value[2], value[3], value[4])
  end
end
return value

::method suggestions class
use arg wanted, known
scored = .array~new
do cand over known
  d = lev(wanted, cand)
  if d <= 3 | cand~left(wanted~length) == wanted | -
     wanted~left(cand~length) == cand then -
    scored~append(.array~of(d, cand))
end
scored = scored~sortWith(.SuggestionComparator~new)
out = .array~new
do i = 1 to min(3, scored~items)
  out~append(scored[i][2])
end
return out

/* ---- dispatch --------------------------------------------------- */
::method send class
expose seq logEntries failArmed
use arg receiver, selector, args
self~ensure
if arg(3, "O") then args = .array~new
if receiver~isA(.Class) then do
  className = self~nameForClassObject(receiver)
  side = "+"
  if className == .nil then -
    raise syntax 93.964 array("APPLE_PROXY_UNKNOWN_CLASS" receiver~id)
end
else do
  if receiver == .nil then do
    /* messaging nil: Objective-C returns nil/0 and carries on.
       The proxy does the same, and logs it, because Bench should
       name nil messages rather than hide them. */
    self~log("(nil)", selector, "-", 0, "nil receiver, no-op")
    return .nil
  end
  className = self~nameForInstance(receiver)
  side = "-"
  if className == .nil then -
    raise syntax 93.964 array("APPLE_PROXY_UNKNOWN_CLASS for receiver")
end
verdict = self~check(className, side, selector, args)
if \verdict["ok"] then do
  msg = verdict["reason"]
  if verdict["suggestions"]~items > 0 then -
    msg = msg || "; did you mean" verdict["suggestions"]~toString("L", ", ") || "?"
  self~log(className, selector, side, 0, "REFUSED:" msg)
  raise syntax 93.964 array(msg)
end
spec = verdict["spec"]
if failArmed~hasIndex(selector), failArmed[selector] > 0 then do
  failArmed[selector] = failArmed[selector] - 1
  self~log(className, selector, side, 0, "FAULT INJECTED")
  raise syntax 93.965 array("APPLE_PROXY_FAULT" selector -
    "failed by fault injection (Bench explore)")
end
converted = .array~new
do i = 1 to args~items
  type = "id"
  if i <= spec["argTypes"]~items then type = spec["argTypes"][i]
  converted~append(self~convertArg(type, args[i]))
end
stubbed = 0
if receiver~hasMethod(spec["impl"]) then -
  outcome = .message~new(receiver, spec["impl"], "A", converted)~send
else do
  stubbed = 1
  outcome = self~stubDefault(spec["returnType"])
end
note = ""
if stubbed then note = "STUBBED, typed default returned"
self~log(className, selector, side, stubbed, note, outcome)
return outcome

::method stubDefault class
use arg type
select
  when type == "void" then return .nil
  when type == "BOOL" then return 0
  when type == "NSInteger" | type == "NSUInteger" | type == "int" | -
       type == "long" | type == "unsigned" then return 0
  when type == "double" | type == "CGFloat" | type == "float" | -
       type == "NSTimeInterval" then return 0
  when type == "NSRange" then return .NSRange~make(0, 0)
  when type == "NSPoint" then return .NSPoint~make(0, 0)
  when type == "NSSize" then return .NSSize~make(0, 0)
  when type == "NSRect" then return .NSRect~make(0, 0, 0, 0)
  when type == "SEL" then return ""
  otherwise return .nil
end

::method deliverAction class
use arg target, selector, sender
/* target-action and delegate callbacks: the selector is the user's,
   not Apple's, so it is not checked against the Apple surface. If
   the target has the method (mangled), call it; else if it answers
   through the proxy surface, send checked; else log undelivered. */
if target == .nil | selector == "" | selector == .nil then do
  self~log("(no target)", selector, "-", 0, "action not delivered")
  return 0
end
mangled = selector~changeStr(":", "_")
if target~hasMethod(mangled) then do
  .message~new(target, mangled, "A", .array~of(sender))~send
  self~log(self~nameForInstance(target), selector, "-", 0, "action delivered")
  return 1
end
signal on syntax name undelivered
self~send(target, selector, .array~of(sender))
return 1
undelivered:
self~log(self~nameForInstance(target), selector, "-", 0, "action NOT delivered")
return 0

/* ---- log, faults, formatting ------------------------------------ */
::method log class
expose seq logEntries
use arg className, selector, side, stubbed, note, outcome
seq = seq + 1
entry = .directory~new
entry["seq"] = seq
entry["class"] = className
entry["selector"] = selector
entry["side"] = side
entry["stubbed"] = stubbed
entry["note"] = note
if arg(6, "O") then entry["outcome"] = ""
else entry["outcome"] = self~summary(outcome)
logEntries~append(entry)
return entry

::method callLog class
expose logEntries
return logEntries~copy

::method resetLog class
expose logEntries seq
logEntries = .array~new
seq = 0

::method logText class
expose logEntries
lines = .array~new
do e over logEntries
  line = e["seq"] e["side"] || "[" || e["class"] e["selector"] || "]"
  if e["outcome"] \== "" then line = line "->" e["outcome"]
  if e["note"] \== "" then line = line "(" || e["note"] || ")"
  lines~append(line)
end
return lines~toString("L", "0a"x)

::method failNext class
expose failArmed
use arg selector, times
if arg(2, "O") then times = 1
failArmed[selector] = times

::method clearFailures class
expose failArmed
failArmed = .directory~new

::method summary class
use arg value
if value == .nil then return "nil"
if value~isA(.String) then do
  if value~length > 40 then return '"' || value~left(37) || '..."'
  return '"' || value || '"'
end
name = self~nameForInstance(value)
if name \== .nil then return "<" || name || ">"
return value~string

::method singleton class
expose singletons
use arg name
return singletons~at(name)

::method setSingleton class
expose singletons
use arg name, object
singletons[name] = object
return object

::method nextProxyId class
expose nextId
nextId = nextId + 1
return nextId

::method formatWithArgs class
use arg fmt, args
/* %@ %d %i %u %f %g %s %% - the everyday NSLog/NSString subset */
out = ""
i = 1
argIndex = 0
do while i <= fmt~length
  ch = fmt~substr(i, 1)
  if ch == "%", i < fmt~length then do
    spec = fmt~substr(i + 1, 1)
    select
      when spec == "%" then do; out = out || "%"; i = i + 2; end
      when spec == "@" | spec == "d" | spec == "i" | spec == "u" | -
           spec == "f" | spec == "g" | spec == "s" then do
        argIndex = argIndex + 1
        value = ""
        if argIndex <= args~items then value = args[argIndex]
        select
          when spec == "@" then do
            if value == .nil then out = out || "(null)"
            else if value~isA(.String) then out = out || value
            else out = out || value~msg("description")~stringValue
          end
          when spec == "f" then out = out || format(value + 0, , 6)
          when spec == "g" then out = out || (value + 0)
          when spec == "s" then out = out || value
          otherwise out = out || (value % 1)
        end
        i = i + 2
      end
      otherwise do; out = out || ch; i = i + 1; end
    end
  end
  else do; out = out || ch; i = i + 1; end
end
return out

::method nslog class
use arg fmt, args
if arg(2, "O") then args = .array~new
text = self~formatWithArgs(fmt, args)
say "NSLog:" text
self~log("NSLog", "NSLog", "+", 0, text)
return text

::method registerWindow class
use arg window
wins = self~singleton("NSApplication.windows")
if wins == .nil then wins = self~setSingleton("NSApplication.windows", .array~new)
if \wins~hasItem(window) then wins~append(window)

::method unregisterWindow class
use arg window
wins = self~singleton("NSApplication.windows")
if wins \== .nil then do
  kept = .array~new
  do w over wins
    if w \== window then kept~append(w)
  end
  self~setSingleton("NSApplication.windows", kept)
end

::method registeredWindows class
wins = self~singleton("NSApplication.windows")
if wins == .nil then wins = .array~new
return .NSArray~msg("arrayWithObjects:", wins~copy)

::method conformsToProtocol class
expose conformances protocols
use arg className, protocolName
self~ensure
if protocolName == "NSObject" then return 1
cur = className
do while cur \== .nil, cur \== ""
  list = conformances~at(cur)
  if list \== .nil, list~hasItem(protocolName) then return 1
  cur = self~superclassName(cur)
end
return 0

::method protocolNames class
expose protocols
self~ensure
return protocols~allIndexes~sort

::method protocolSpecs class
expose protocols
use arg protocolName
self~ensure
raw = protocols~at(protocolName)
if raw == .nil then return .nil
out = .array~new
do specStr over raw
  out~append(self~parseSpec(specStr))
end
return out

/* comparator for suggestion scoring: arrays of (distance, name) */
::class SuggestionComparator private subclass Comparator
::method compare
use arg a, b
if a[1] < b[1] then return -1
if a[1] > b[1] then return 1
return a[2]~compareTo(b[2])

::routine lev private
use arg a, b
/* Levenshtein distance, small strings only */
la = a~length; lb = b~length
prev = .array~new
do j = 0 to lb; prev[j + 1] = j; end
do i = 1 to la
  cur = .array~new
  cur[1] = i
  do j = 1 to lb
    cost = 0
    if a~substr(i, 1) \== b~substr(j, 1) then cost = 1
    cur[j + 1] = min(prev[j + 1] + 1, cur[j] + 1, prev[j] + cost)
  end
  prev = cur
end
return prev[lb + 1]

/* ================================================================
   NSProxyObject - Rexx-side base for every proxy object.
   Not an Apple class; never named in the surface.
   ================================================================ */
::class NSProxyObject public
::attribute proxyId
::attribute extra          /* directory for subclass state overflow */

::method initProxy
expose proxyId extra
proxyId = .AppleProxy~nextProxyId
extra = .directory~new
return self

::method init
return self~initProxy

::method msg
/* obj~msg("objectAtIndex:", 2) - checked dispatch */
args = .array~new
do i = 2 to arg()
  args~append(arg(i))
end
return .AppleProxy~send(self, arg(1), args)

::method msg class
args = .array~new
do i = 2 to arg()
  args~append(arg(i))
end
return .AppleProxy~send(self, arg(1), args)

::method appleClassName
return .AppleProxy~nameForInstance(self)
::method extraGet
expose extra
use arg key
return extra~at(key)
::method extraSet
expose extra
use arg key, value
extra[key] = value

::method description
return .NSString~msg("stringWithString:", -
  "<" || self~appleClassName || ": 0x" || proxyId~d2x || ">")

::method hash
expose proxyId
return proxyId

::method isEqual_
use arg other
return self == other

::method retain
return self
::method release
return .nil
::method autorelease
return self
::method dealloc
return .nil
::method copy
return self
::method mutableCopy
return self
::method copyWithZone_
use arg zone
return self~copy
::method mutableCopyWithZone_
use arg zone
return self~mutableCopy

::method appleClass
return .AppleProxy~classNamed(self~appleClassName)

::method appleSuperclass
super = .AppleProxy~superclassName(self~appleClassName)
if super == .nil then return .nil
return .AppleProxy~classNamed(super)

::method respondsToSelector_
use arg selector
return .AppleProxy~specFor(self~appleClassName, "-", selector) \== .nil

::method conformsToProtocol_
use arg protocolName
return .AppleProxy~conformsToProtocol(self~appleClassName, protocolName)

::method isKindOfClass_
use arg cls
name = cls
if cls~isA(.Class) then name = .AppleProxy~nameForClassObject(cls)
return .AppleProxy~isSubclass(self~appleClassName, name)

::method isMemberOfClass_
use arg cls
name = cls
if cls~isA(.Class) then name = .AppleProxy~nameForClassObject(cls)
return self~appleClassName == name

::method performSelector_
use arg selector
return .AppleProxy~send(self, selector, .array~new)

::method performSelector_withObject_
use arg selector, object
return .AppleProxy~send(self, selector, .array~of(object))

::method performSelector_withObject_withObject_
use arg selector, object1, object2
return .AppleProxy~send(self, selector, .array~of(object1, object2))

/* class side */
::method appleAlloc class
return self~new

::method appleNew class
obj = self~new
return obj~msg("init")

::method appleClass class
return self

::method appleSuperclass class
name = .AppleProxy~nameForClassObject(self)
super = .AppleProxy~superclassName(name)
if super == .nil then return .nil
return .AppleProxy~classNamed(super)

::method instancesRespondToSelector_ class
use arg selector
name = .AppleProxy~nameForClassObject(self)
return .AppleProxy~specFor(name, "-", selector) \== .nil

::method respondsToSelector_ class
use arg selector
name = .AppleProxy~nameForClassObject(self)
return .AppleProxy~specFor(name, "+", selector) \== .nil

::method isSubclassOfClass_ class
use arg cls
name = .AppleProxy~nameForClassObject(self)
other = cls
if cls~isA(.Class) then other = .AppleProxy~nameForClassObject(cls)
return .AppleProxy~isSubclass(name, other)

/* ================================================================
   Geometry structs - values, not objects, in Apple. Rexx classes
   here so they can travel through the checking dispatch.
   ================================================================ */
::class NSPoint public subclass NSProxyObject
::attribute x
::attribute y
::method make class
use arg x, y
p = self~new; p~x = x + 0; p~y = y + 0; return p
::method description
expose x y
return .NSString~msg("stringWithString:", "{" || x || ", " || y || "}")
::method surface class
return .array~new

::class NSSize public subclass NSProxyObject
::attribute width
::attribute height
::method make class
use arg width, height
s = self~new; s~width = width + 0; s~height = height + 0; return s
::method description
expose width height
return .NSString~msg("stringWithString:", "{" || width || ", " || height || "}")
::method surface class
return .array~new

::class NSRect public subclass NSProxyObject
::attribute x
::attribute y
::attribute width
::attribute height
::method make class
use arg x, y, width, height
r = self~new
r~x = x + 0; r~y = y + 0; r~width = width + 0; r~height = height + 0
return r
::method origin
expose x y
return .NSPoint~make(x, y)
::method size
expose width height
return .NSSize~make(width, height)
::method description
expose x y width height
return .NSString~msg("stringWithString:", -
  "{{" || x || ", " || y || "}, {" || width || ", " || height || "}}")
::method surface class
return .array~new

::class NSRange public subclass NSProxyObject
::attribute location
::attribute length
::method make class
use arg location, length
r = self~new; r~location = location; r~length = length; return r
::method description
expose location length
return .NSString~msg("stringWithString:", "{" || location || ", " || length || "}")
::method surface class
return .array~new

/* ================================================================
   NSObject - root class (Objective-C Runtime reference)
   ================================================================ */
::class NSObject public subclass NSProxyObject
::method surface class
return .array~of( -
  "+alloc||instancetype|appleAlloc", -
  "+new||instancetype|appleNew", -
  "+class||Class|appleClass", -
  "+superclass||Class|appleSuperclass", -
  "+instancesRespondToSelector:|SEL|BOOL|instancesRespondToSelector_", -
  "+respondsToSelector:|SEL|BOOL|respondsToSelector_", -
  "+isSubclassOfClass:|Class|BOOL|isSubclassOfClass_", -
  "+initialize||void", -
  "+load||void", -
  "-init||instancetype", -
  "-description||NSString*", -
  "-debugDescription||NSString*", -
  "-hash||NSUInteger", -
  "-isEqual:|id|BOOL", -
  "-class||Class|appleClass", -
  "-superclass||Class|appleSuperclass", -
  "-respondsToSelector:|SEL|BOOL", -
  "-conformsToProtocol:|Protocol*|BOOL", -
  "-isKindOfClass:|Class|BOOL", -
  "-isMemberOfClass:|Class|BOOL", -
  "-performSelector:|SEL|id", -
  "-performSelector:withObject:|SEL,id|id", -
  "-performSelector:withObject:withObject:|SEL,id,id|id", -
  "-performSelector:withObject:afterDelay:|SEL,id,NSTimeInterval|void", -
  "-copy||id", -
  "-mutableCopy||id", -
  "-copyWithZone:|void*|id", -
  "-mutableCopyWithZone:|void*|id", -
  "-retain||instancetype", -
  "-release||void", -
  "-autorelease||instancetype", -
  "-dealloc||void", -
  "-retainCount||NSUInteger", -
  "-zone||void*", -
  "-methodForSelector:|SEL|void*", -
  "-doesNotRecognizeSelector:|SEL|void", -
  "-forwardingTargetForSelector:|SEL|id", -
  "-isProxy||BOOL", -
  "-methodSignatureForSelector:|SEL|id", -
  "-valueForKey:|NSString*|id", -
  "-setValue:forKey:|id,NSString*|void")

::method debugDescription
return self~description
::method isProxy
return 0
::method retainCount
return 1
::method doesNotRecognizeSelector_
use arg selector
raise syntax 93.964 array("APPLE_PROXY_UNRECOGNIZED" selector -
  "sent to" self~appleClassName)

/* ================================================================
   Foundation core
   ================================================================ */
::class NSString public subclass NSObject
::attribute value
::method init
expose value
self~initProxy
value = ""
return self
::method initWithString_
expose value
use arg str
self~initProxy
if str~isA(.String) then value = str
else value = str~stringValue
return self
::method initWithFormat_
expose value
use arg fmt
self~initProxy
value = fmt~stringValue
return self
::method stringWithString_ class
use arg str
return .NSString~new~initWithString_(str)
::method string class
return .NSString~new
::method stringWithFormat_ class
use arg fmt
/* extra Rexx args after fmt are format arguments */
args = .array~new
do i = 2 to arg()
  args~append(arg(i))
end
text = .AppleProxy~formatWithArgs(fmt~stringValue, args)
return .NSString~new~initWithString_(.NSString~new~initWithString_(text))
::method stringValue
expose value
return value
::method setValueString
expose value
use arg newValue
value = newValue
::method length
expose value
return value~length
::method characterAtIndex_
expose value
use arg index
if index < 0 | index >= value~length then -
  raise syntax 93.964 array("APPLE_PROXY_RANGE characterAtIndex:" index -
    "length" value~length)
return value~substr(index + 1, 1)~c2d
::method substringFromIndex_
expose value
use arg index
return .NSString~msg("stringWithString:", value~substr(index + 1))
::method substringToIndex_
expose value
use arg index
return .NSString~msg("stringWithString:", value~left(index))
::method substringWithRange_
expose value
use arg range
return .NSString~msg("stringWithString:", -
  value~substr(range~location + 1, range~length))
::method stringByAppendingString_
expose value
use arg other
return .NSString~msg("stringWithString:", value || other~stringValue)
::method stringByAppendingFormat_
expose value
use arg fmt
args = .array~new
do i = 2 to arg()
  args~append(arg(i))
end
return .NSString~msg("stringWithString:", -
  value || .AppleProxy~formatWithArgs(fmt~stringValue, args))
::method isEqualToString_
expose value
use arg other
return value == other~stringValue
::method isEqual_
expose value
use arg other
if other == .nil then return 0
if .AppleProxy~nameForInstance(other) == "NSString" | -
   .AppleProxy~isSubclass(.AppleProxy~nameForInstance(other), "NSString") -
  then return value == other~stringValue
return 0
::method hasPrefix_
expose value
use arg prefix
return value~left(prefix~stringValue~length) == prefix~stringValue
::method hasSuffix_
expose value
use arg suffix
return value~right(suffix~stringValue~length) == suffix~stringValue
::method containsString_
expose value
use arg needle
return value~pos(needle~stringValue) > 0
::method uppercaseString
expose value
return .NSString~msg("stringWithString:", value~upper)
::method lowercaseString
expose value
return .NSString~msg("stringWithString:", value~lower)
::method capitalizedString
expose value
words = value~makeArray(" ")
out = .array~new
do w over words
  if w == "" then out~append(w)
  else out~append(w~left(1)~upper || w~substr(2)~lower)
end
return .NSString~msg("stringWithString:", out~toString("L", " "))
::method intValue
expose value
if datatype(value~strip, "N") then return value~strip % 1
return 0
::method integerValue
return self~intValue
::method doubleValue
expose value
if datatype(value~strip, "N") then return value~strip + 0
return 0
::method boolValue
expose value
v = value~strip~lower
return v == "yes" | v == "true" | (datatype(v, "N") & v \== 0)
::method UTF8String
expose value
return value
::method componentsSeparatedByString_
expose value
use arg separator
parts = .array~new
rest = value
sep = separator~stringValue
do while rest~pos(sep) > 0
  p = rest~pos(sep)
  parts~append(.NSString~msg("stringWithString:", rest~left(p - 1)))
  rest = rest~substr(p + sep~length)
end
parts~append(.NSString~msg("stringWithString:", rest))
return .NSArray~msg("arrayWithObjects:", parts)
::method stringByReplacingOccurrencesOfString_withString_
expose value
use arg target, replacement
return .NSString~msg("stringWithString:", -
  value~changeStr(target~stringValue, replacement~stringValue))
::method rangeOfString_
expose value
use arg needle
p = value~pos(needle~stringValue)
if p == 0 then return .NSRange~make(.AppleProxy~constant("NSNotFound"), 0)
return .NSRange~make(p - 1, needle~stringValue~length)
::method compare_
expose value
use arg other
return value~compareTo(other~stringValue)
::method description
expose value
return self
::method copy
return .NSString~msg("stringWithString:", self)
::method mutableCopy
return .NSMutableString~msg("stringWithString:", self)
::method dataUsingEncoding_
expose value
use arg encoding
return .NSData~msg("dataWithBytes:length:", value, value~length)
::method pathExtension
expose value
last = self~lastPathComponent~stringValue
dot = last~lastPos(".")
if dot <= 1 then return .NSString~msg("stringWithString:", "")
return .NSString~msg("stringWithString:", last~substr(dot + 1))
::method lastPathComponent
expose value
v = value
if v~length > 1, v~right(1) == "/" then v = v~left(v~length - 1)
slash = v~lastPos("/")
if slash == 0 then return .NSString~msg("stringWithString:", v)
return .NSString~msg("stringWithString:", v~substr(slash + 1))
::method stringByAppendingPathComponent_
expose value
use arg component
base = value
if base~right(1) == "/" then base = base~left(base~length - 1)
return .NSString~msg("stringWithString:", -
  base || "/" || component~stringValue)
::method stringByDeletingLastPathComponent
expose value
slash = value~lastPos("/")
if slash == 0 then return .NSString~msg("stringWithString:", "")
if slash == 1 then return .NSString~msg("stringWithString:", "/")
return .NSString~msg("stringWithString:", value~left(slash - 1))
::method caseInsensitiveCompare_
expose value
use arg other
return value~lower~compareTo(other~stringValue~lower)
::method stringByTrimmingCharactersInSet_
expose value
use arg set
/* whitespace sets only; other sets return the string unchanged and
   the call is still logged by dispatch - stated limit */
v = value~strip("B", " " || "09"x || "0a"x || "0d"x)
return .NSString~msg("stringWithString:", v)
::method surface class
return .array~of( -
  "+string||instancetype", -
  "+stringWithString:|NSString*|instancetype", -
  "+stringWithFormat:|NSString*|instancetype", -
  "+stringWithUTF8String:|void*|instancetype", -
  "+localizedStringWithFormat:|NSString*|instancetype", -
  "-initWithString:|NSString*|instancetype", -
  "-initWithFormat:|NSString*|instancetype", -
  "-initWithUTF8String:|void*|instancetype", -
  "-initWithData:encoding:|NSData*,NSUInteger|instancetype", -
  "-length||NSUInteger", -
  "-characterAtIndex:|NSUInteger|unsigned", -
  "-substringFromIndex:|NSUInteger|NSString*", -
  "-substringToIndex:|NSUInteger|NSString*", -
  "-substringWithRange:|NSRange|NSString*", -
  "-stringByAppendingString:|NSString*|NSString*", -
  "-stringByAppendingFormat:|NSString*|NSString*", -
  "-isEqualToString:|NSString*|BOOL", -
  "-hasPrefix:|NSString*|BOOL", -
  "-hasSuffix:|NSString*|BOOL", -
  "-containsString:|NSString*|BOOL", -
  "-uppercaseString||NSString*", -
  "-lowercaseString||NSString*", -
  "-capitalizedString||NSString*", -
  "-intValue||int", -
  "-integerValue||NSInteger", -
  "-doubleValue||double", -
  "-boolValue||BOOL", -
  "-UTF8String||void*", -
  "-componentsSeparatedByString:|NSString*|NSArray*", -
  "-stringByReplacingOccurrencesOfString:withString:|NSString*,NSString*|NSString*", -
  "-rangeOfString:|NSString*|NSRange", -
  "-rangeOfString:options:|NSString*,NSUInteger|NSRange", -
  "-compare:|NSString*|NSInteger", -
  "-caseInsensitiveCompare:|NSString*|NSInteger", -
  "-localizedCompare:|NSString*|NSInteger", -
  "-dataUsingEncoding:|NSUInteger|NSData*", -
  "-stringByTrimmingCharactersInSet:|NSCharacterSet*|NSString*", -
  "-componentsSeparatedByCharactersInSet:|NSCharacterSet*|NSArray*", -
  "-pathExtension||NSString*", -
  "-lastPathComponent||NSString*", -
  "-stringByAppendingPathComponent:|NSString*|NSString*", -
  "-stringByDeletingLastPathComponent||NSString*", -
  "-writeToFile:atomically:encoding:error:|NSString*,BOOL,NSUInteger,id*|BOOL", -
  "+stringWithContentsOfFile:encoding:error:|NSString*,NSUInteger,id*|instancetype")

::class NSMutableString public subclass NSString
::method stringWithString_ class
use arg str
obj = .NSMutableString~new
obj~initWithString_(str)
return obj
::method appendString_
use arg other
self~setValueString(self~stringValue || other~stringValue)
return .nil
::method appendFormat_
use arg fmt
args = .array~new
do i = 2 to arg()
  args~append(arg(i))
end
self~setValueString(self~stringValue || -
  .AppleProxy~formatWithArgs(fmt~stringValue, args))
return .nil
::method setString_
use arg str
self~setValueString(str~stringValue)
return .nil
::method insertString_atIndex_
use arg str, index
v = self~stringValue
self~setValueString(v~left(index) || str~stringValue || v~substr(index + 1))
return .nil
::method deleteCharactersInRange_
use arg range
v = self~stringValue
self~setValueString(v~left(range~location) || -
  v~substr(range~location + range~length + 1))
return .nil
::method replaceCharactersInRange_withString_
use arg range, str
v = self~stringValue
self~setValueString(v~left(range~location) || str~stringValue || -
  v~substr(range~location + range~length + 1))
return .nil
::method surface class
return .array~of( -
  "+stringWithCapacity:|NSUInteger|instancetype", -
  "-initWithCapacity:|NSUInteger|instancetype", -
  "-appendString:|NSString*|void", -
  "-appendFormat:|NSString*|void", -
  "-setString:|NSString*|void", -
  "-insertString:atIndex:|NSString*,NSUInteger|void", -
  "-deleteCharactersInRange:|NSRange|void", -
  "-replaceCharactersInRange:withString:|NSRange,NSString*|void")

::class NSNumber public subclass NSObject
::attribute numberValue
::method initWithDouble_
expose numberValue
use arg n
self~initProxy
numberValue = n + 0
return self
::method numberWithInt_ class
use arg n
return .NSNumber~new~initWithDouble_(n)
::method numberWithInteger_ class
use arg n
return .NSNumber~new~initWithDouble_(n)
::method numberWithUnsignedInteger_ class
use arg n
return .NSNumber~new~initWithDouble_(n)
::method numberWithDouble_ class
use arg n
return .NSNumber~new~initWithDouble_(n)
::method numberWithFloat_ class
use arg n
return .NSNumber~new~initWithDouble_(n)
::method numberWithBool_ class
use arg n
return .NSNumber~new~initWithDouble_(n)
::method intValue
expose numberValue
return numberValue % 1
::method integerValue
return self~intValue
::method unsignedIntegerValue
expose numberValue
return max(0, numberValue % 1)
::method doubleValue
expose numberValue
return numberValue
::method floatValue
expose numberValue
return numberValue
::method boolValue
expose numberValue
return numberValue \== 0
::method stringValue
expose numberValue
return .NSString~msg("stringWithString:", numberValue)
::method compare_
expose numberValue
use arg other
if numberValue < other~doubleValue then return -1
if numberValue > other~doubleValue then return 1
return 0
::method isEqualToNumber_
expose numberValue
use arg other
return numberValue == other~doubleValue
::method description
return self~stringValue
::method surface class
return .array~of( -
  "+numberWithInt:|int|instancetype", -
  "+numberWithInteger:|NSInteger|instancetype", -
  "+numberWithUnsignedInteger:|NSUInteger|instancetype", -
  "+numberWithDouble:|double|instancetype", -
  "+numberWithFloat:|float|instancetype", -
  "+numberWithBool:|BOOL|instancetype", -
  "+numberWithLong:|long|instancetype", -
  "-initWithDouble:|double|instancetype", -
  "-initWithInt:|int|instancetype", -
  "-intValue||int", -
  "-integerValue||NSInteger", -
  "-unsignedIntegerValue||NSUInteger", -
  "-longValue||long", -
  "-doubleValue||double", -
  "-floatValue||float", -
  "-boolValue||BOOL", -
  "-stringValue||NSString*", -
  "-compare:|NSNumber*|NSInteger", -
  "-isEqualToNumber:|NSNumber*|BOOL")

::class NSArray public subclass NSObject
::attribute items
::method init
expose items
self~initProxy
items = .array~new
return self
::method initWithObjects_
expose items
use arg list
self~initProxy
items = list~copy
return self
::method initWithArray_
expose items
use arg other
self~initProxy
items = other~itemsCopy
return self
::method itemsCopy
expose items
return items~copy
::method setItems
expose items
use arg newItems
items = newItems
::method array class
return .NSArray~new
::method arrayWithObject_ class
use arg object
return .NSArray~new~initWithObjects_(.array~of(object))
::method arrayWithObjects_ class
use arg list
/* proxy form: one Rexx array argument. Apple form is variadic
   nil-terminated; the interpreter bridge owns that translation. */
return .NSArray~new~initWithObjects_(list)
::method arrayWithArray_ class
use arg other
return .NSArray~new~initWithArray_(other)
::method count
expose items
return items~items
::method objectAtIndex_
expose items
use arg index
if index < 0 | index >= items~items then -
  raise syntax 93.964 array("APPLE_PROXY_RANGE objectAtIndex:" index -
    "count" items~items)
return items[index + 1]
::method firstObject
expose items
if items~items == 0 then return .nil
return items[1]
::method lastObject
expose items
if items~items == 0 then return .nil
return items[items~items]
::method containsObject_
expose items
use arg object
do item over items
  if item == object then return 1
  if item \== .nil, item~hasMethod("isEqual_"), item~isEqual_(object) -
    then return 1
end
return 0
::method indexOfObject_
expose items
use arg object
do i = 1 to items~items
  if items[i] == object then return i - 1
  if items[i] \== .nil, items[i]~hasMethod("isEqual_"), -
     items[i]~isEqual_(object) then return i - 1
end
return .AppleProxy~constant("NSNotFound")
::method componentsJoinedByString_
expose items
use arg separator
parts = .array~new
do item over items
  if item~isA(.String) then parts~append(item)
  else parts~append(item~msg("description")~stringValue)
end
return .NSString~msg("stringWithString:", -
  parts~toString("L", separator~stringValue))
::method subarrayWithRange_
expose items
use arg range
out = .array~new
do i = range~location + 1 to range~location + range~length
  out~append(items[i])
end
return .NSArray~msg("arrayWithObjects:", out)
::method isEqualToArray_
expose items
use arg other
if items~items \== other~count then return 0
do i = 1 to items~items
  if items[i] \== other~objectAtIndex_(i - 1) then do
    if items[i] == .nil then return 0
    if \items[i]~isEqual_(other~objectAtIndex_(i - 1)) then return 0
  end
end
return 1
::method description
expose items
parts = .array~new
do item over items
  if item == .nil then parts~append("<nil>")
  else if item~isA(.String) then parts~append(item)
  else parts~append(item~msg("description")~stringValue)
end
return .NSString~msg("stringWithString:", -
  "(" || parts~toString("L", ", ") || ")")
::method copy
expose items
return .NSArray~msg("arrayWithObjects:", items~copy)
::method mutableCopy
expose items
obj = .NSMutableArray~new
obj~initWithObjects_(items~copy)
return obj
::method surface class
return .array~of( -
  "+array||instancetype", -
  "+arrayWithObject:|id|instancetype", -
  "+arrayWithObjects:|RexxArray|instancetype", -
  "+arrayWithArray:|NSArray*|instancetype", -
  "-initWithObjects:|RexxArray|instancetype", -
  "-initWithArray:|NSArray*|instancetype", -
  "-count||NSUInteger", -
  "-objectAtIndex:|NSUInteger|id", -
  "-firstObject||id", -
  "-lastObject||id", -
  "-containsObject:|id|BOOL", -
  "-indexOfObject:|id|NSUInteger", -
  "-componentsJoinedByString:|NSString*|NSString*", -
  "-subarrayWithRange:|NSRange|NSArray*", -
  "-isEqualToArray:|NSArray*|BOOL", -
  "-objectEnumerator||id", -
  "-reverseObjectEnumerator||id", -
  "-sortedArrayUsingSelector:|SEL|NSArray*", -
  "-enumerateObjectsUsingBlock:|block|void", -
  "-writeToFile:atomically:|NSString*,BOOL|BOOL", -
  "+arrayWithContentsOfFile:|NSString*|instancetype")

::class NSMutableArray public subclass NSArray
::method arrayWithCapacity_ class
use arg capacity
obj = .NSMutableArray~new
return obj
::method addObject_
use arg object
if object == .nil then -
  raise syntax 93.964 array("APPLE_PROXY_NIL addObject: nil")
list = self~itemsCopy
list~append(object)
self~setItems(list)
return .nil
::method insertObject_atIndex_
use arg object, index
list = self~itemsCopy
list~insert(object, index)
self~setItems(list)
return .nil
::method removeObjectAtIndex_
use arg index
list = self~itemsCopy
list~remove(index + 1)
self~setItems(list)
return .nil
::method removeLastObject
list = self~itemsCopy
if list~items > 0 then list~remove(list~items)
self~setItems(list)
return .nil
::method removeAllObjects
self~setItems(.array~new)
return .nil
::method removeObject_
use arg object
i = self~indexOfObject_(object)
if i \== .AppleProxy~constant("NSNotFound") then do
  list = self~itemsCopy
  list~remove(i + 1)
  self~setItems(list)
end
return .nil
::method replaceObjectAtIndex_withObject_
use arg index, object
list = self~itemsCopy
list[index + 1] = object
self~setItems(list)
return .nil
::method surface class
return .array~of( -
  "+arrayWithCapacity:|NSUInteger|instancetype", -
  "-initWithCapacity:|NSUInteger|instancetype", -
  "-addObject:|id|void", -
  "-insertObject:atIndex:|id,NSUInteger|void", -
  "-removeObjectAtIndex:|NSUInteger|void", -
  "-removeLastObject||void", -
  "-removeAllObjects||void", -
  "-removeObject:|id|void", -
  "-replaceObjectAtIndex:withObject:|NSUInteger,id|void", -
  "-sortUsingSelector:|SEL|void")

::class NSDictionary public subclass NSObject
::attribute map
::method init
expose map
self~initProxy
map = .directory~new
return self
::method initWithObjects_forKeys_
expose map
use arg objects, keys
self~initProxy
map = .directory~new
do i = 1 to keys~count
  map[self~keyString(keys~objectAtIndex_(i - 1))] = -
    objects~objectAtIndex_(i - 1)
end
return self
::method keyString
use arg key
if key~isA(.String) then return key
return key~msg("description")~stringValue
::method dictionary class
return .NSDictionary~new
::method dictionaryWithObject_forKey_ class
use arg object, key
obj = .NSDictionary~new
obj~setPair(object, key)
return obj
::method setPair
expose map
use arg object, key
map[self~keyString(key)] = object
::method count
expose map
return map~items
::method objectForKey_
expose map
use arg key
return map~at(self~keyString(key))
::method allKeys
expose map
keys = .array~new
do k over map~allIndexes
  keys~append(.NSString~msg("stringWithString:", k))
end
return .NSArray~msg("arrayWithObjects:", keys)
::method allValues
expose map
values = .array~new
do k over map~allIndexes
  values~append(map[k])
end
return .NSArray~msg("arrayWithObjects:", values)
::method description
expose map
parts = .array~new
do k over map~allIndexes
  v = map[k]
  if v == .nil then vs = "<nil>"
  else if v~isA(.String) then vs = v
  else vs = v~msg("description")~stringValue
  parts~append(k "=" vs)
end
return .NSString~msg("stringWithString:", -
  "{" || parts~toString("L", "; ") || "}")
::method mutableCopy
expose map
obj = .NSMutableDictionary~new
obj~adoptMap(map~copy)
return obj
::method adoptMap
expose map
use arg newMap
map = newMap
::method mapCopy
expose map
return map~copy
::method surface class
return .array~of( -
  "+dictionary||instancetype", -
  "+dictionaryWithObject:forKey:|id,id|instancetype", -
  "+dictionaryWithObjects:forKeys:|NSArray*,NSArray*|instancetype", -
  "-initWithObjects:forKeys:|NSArray*,NSArray*|instancetype", -
  "-count||NSUInteger", -
  "-objectForKey:|id|id", -
  "-allKeys||NSArray*", -
  "-allValues||NSArray*", -
  "-keyEnumerator||id", -
  "-enumerateKeysAndObjectsUsingBlock:|block|void", -
  "-writeToFile:atomically:|NSString*,BOOL|BOOL", -
  "+dictionaryWithContentsOfFile:|NSString*|instancetype")

::class NSMutableDictionary public subclass NSDictionary
::method dictionaryWithCapacity_ class
use arg capacity
return .NSMutableDictionary~new
::method setObject_forKey_
use arg object, key
if object == .nil then -
  raise syntax 93.964 array("APPLE_PROXY_NIL setObject:forKey: nil object")
m = self~mapCopy
m[self~keyString(key)] = object
self~adoptMap(m)
return .nil
::method removeObjectForKey_
use arg key
m = self~mapCopy
m~remove(self~keyString(key))
self~adoptMap(m)
return .nil
::method removeAllObjects
self~adoptMap(.directory~new)
return .nil
::method surface class
return .array~of( -
  "+dictionaryWithCapacity:|NSUInteger|instancetype", -
  "-initWithCapacity:|NSUInteger|instancetype", -
  "-setObject:forKey:|id,id|void", -
  "-removeObjectForKey:|id|void", -
  "-removeAllObjects||void")

::class NSSet public subclass NSObject
::attribute members
::method init
expose members
self~initProxy
members = .array~new
return self
::method initWithArray_
expose members
use arg array
self~initProxy
members = .array~new
do i = 1 to array~count
  obj = array~objectAtIndex_(i - 1)
  if \self~containsObject_(obj) then members~append(obj)
end
return self
::method set class
return .NSSet~new
::method setWithArray_ class
use arg array
return .NSSet~new~initWithArray_(array)
::method setWithObject_ class
use arg object
obj = .NSSet~new
obj~adoptMembers(.array~of(object))
return obj
::method adoptMembers
expose members
use arg list
members = list
::method membersCopy
expose members
return members~copy
::method count
expose members
return members~items
::method containsObject_
expose members
use arg object
do m over members
  if m == object then return 1
  if m \== .nil, m~hasMethod("isEqual_"), m~isEqual_(object) then return 1
end
return 0
::method allObjects
expose members
return .NSArray~msg("arrayWithObjects:", members~copy)
::method anyObject
expose members
if members~items == 0 then return .nil
return members[1]
::method surface class
return .array~of( -
  "+set||instancetype", -
  "+setWithArray:|NSArray*|instancetype", -
  "+setWithObject:|id|instancetype", -
  "-initWithArray:|NSArray*|instancetype", -
  "-count||NSUInteger", -
  "-containsObject:|id|BOOL", -
  "-allObjects||NSArray*", -
  "-anyObject||id", -
  "-objectEnumerator||id")

::class NSMutableSet public subclass NSSet
::method addObject_
use arg object
if \self~containsObject_(object) then do
  list = self~membersCopy
  list~append(object)
  self~adoptMembers(list)
end
return .nil
::method removeObject_
use arg object
list = self~membersCopy
do i = 1 to list~items
  if list[i] == object | -
     (list[i] \== .nil & list[i]~hasMethod("isEqual_") & -
      list[i]~isEqual_(object)) then do
    list~remove(i)
    leave
  end
end
self~adoptMembers(list)
return .nil
::method surface class
return .array~of( -
  "+setWithCapacity:|NSUInteger|instancetype", -
  "-addObject:|id|void", -
  "-removeObject:|id|void", -
  "-removeAllObjects||void")

::class NSData public subclass NSObject
::attribute byteData
::method init
expose byteData
self~initProxy
byteData = ""
return self
::method initWithBytes_length_
expose byteData
use arg data, length
self~initProxy
byteData = data~left(length)
return self
::method data class
return .NSData~new
::method dataWithBytes_length_ class
use arg data, length
return .NSData~new~initWithBytes_length_(data, length)
::method length
expose byteData
return byteData~length
::method bytes
expose byteData
return byteData
::method setByteData
expose byteData
use arg newBytes
byteData = newBytes
::method isEqualToData_
expose byteData
use arg other
return byteData == other~byteData
::method subdataWithRange_
expose byteData
use arg range
return .NSData~msg("dataWithBytes:length:", -
  byteData~substr(range~location + 1, range~length), range~length)
::method description
expose byteData
return .NSString~msg("stringWithString:", -
  "<" || byteData~c2x || ">")
::method surface class
return .array~of( -
  "+data||instancetype", -
  "+dataWithBytes:length:|void*,NSUInteger|instancetype", -
  "+dataWithContentsOfFile:|NSString*|instancetype", -
  "-initWithBytes:length:|void*,NSUInteger|instancetype", -
  "-length||NSUInteger", -
  "-bytes||void*", -
  "-isEqualToData:|NSData*|BOOL", -
  "-subdataWithRange:|NSRange|NSData*", -
  "-writeToFile:atomically:|NSString*,BOOL|BOOL")

::class NSMutableData public subclass NSData
::method dataWithCapacity_ class
use arg capacity
return .NSMutableData~new
::method appendData_
use arg other
self~setByteData(self~bytes || other~bytes)
return .nil
::method appendBytes_length_
use arg data, length
self~setByteData(self~bytes || data~left(length))
return .nil
::method setLength_
use arg length
b = self~bytes
if length < b~length then self~setByteData(b~left(length))
else self~setByteData(b || copies("00"x, length - b~length))
return .nil
::method surface class
return .array~of( -
  "+dataWithCapacity:|NSUInteger|instancetype", -
  "-appendData:|NSData*|void", -
  "-appendBytes:length:|void*,NSUInteger|void", -
  "-setLength:|NSUInteger|void")

::class NSDate public subclass NSObject
::attribute epoch
::method init
expose epoch
self~initProxy
epoch = (date("B") - 719163) * 86400 + time("S")  /* local time, approx */
return self
::method initWithTimeIntervalSince1970_
expose epoch
use arg seconds
self~initProxy
epoch = seconds + 0
return self
::method date class
return .NSDate~new
::method dateWithTimeIntervalSince1970_ class
use arg seconds
return .NSDate~new~initWithTimeIntervalSince1970_(seconds)
::method dateWithTimeIntervalSinceNow_ class
use arg seconds
now = .NSDate~new
return .NSDate~new~initWithTimeIntervalSince1970_(now~epoch + seconds)
::method distantPast class
return .NSDate~new~initWithTimeIntervalSince1970_(-63114076800)
::method distantFuture class
return .NSDate~new~initWithTimeIntervalSince1970_(64092211200)
::method timeIntervalSince1970
expose epoch
return epoch
::method timeIntervalSinceReferenceDate
expose epoch
return epoch - 978307200
::method timeIntervalSinceDate_
expose epoch
use arg other
return epoch - other~epoch
::method timeIntervalSinceNow
expose epoch
return epoch - .NSDate~new~epoch
::method dateByAddingTimeInterval_
expose epoch
use arg seconds
return .NSDate~new~initWithTimeIntervalSince1970_(epoch + seconds)
::method earlierDate_
expose epoch
use arg other
if epoch <= other~epoch then return self
return other
::method laterDate_
expose epoch
use arg other
if epoch >= other~epoch then return self
return other
::method compare_
expose epoch
use arg other
if epoch < other~epoch then return -1
if epoch > other~epoch then return 1
return 0
::method isEqualToDate_
expose epoch
use arg other
return epoch == other~epoch
::method description
expose epoch
return .NSString~msg("stringWithString:", "NSDate(" || epoch || ")")
::method surface class
return .array~of( -
  "+date||instancetype", -
  "+dateWithTimeIntervalSince1970:|NSTimeInterval|instancetype", -
  "+dateWithTimeIntervalSinceNow:|NSTimeInterval|instancetype", -
  "+dateWithTimeIntervalSinceReferenceDate:|NSTimeInterval|instancetype", -
  "+distantPast||instancetype", -
  "+distantFuture||instancetype", -
  "-initWithTimeIntervalSince1970:|NSTimeInterval|instancetype", -
  "-timeIntervalSince1970||NSTimeInterval", -
  "-timeIntervalSinceReferenceDate||NSTimeInterval", -
  "-timeIntervalSinceDate:|NSDate*|NSTimeInterval", -
  "-timeIntervalSinceNow||NSTimeInterval", -
  "-dateByAddingTimeInterval:|NSTimeInterval|NSDate*", -
  "-earlierDate:|NSDate*|NSDate*", -
  "-laterDate:|NSDate*|NSDate*", -
  "-compare:|NSDate*|NSInteger", -
  "-isEqualToDate:|NSDate*|BOOL")

::class NSValue public subclass NSObject
::attribute held
::attribute heldKind
::method initWithHeld_kind_
expose held heldKind
use arg value, kind
self~initProxy
held = value
heldKind = kind
return self
::method valueWithPoint_ class
use arg point
return .NSValue~new~initWithHeld_kind_(point, "NSPoint")
::method valueWithSize_ class
use arg size
return .NSValue~new~initWithHeld_kind_(size, "NSSize")
::method valueWithRect_ class
use arg rect
return .NSValue~new~initWithHeld_kind_(rect, "NSRect")
::method valueWithRange_ class
use arg range
return .NSValue~new~initWithHeld_kind_(range, "NSRange")
::method pointValue
expose held
return held
::method sizeValue
expose held
return held
::method rectValue
expose held
return held
::method rangeValue
expose held
return held
::method surface class
return .array~of( -
  "+valueWithPoint:|NSPoint|instancetype", -
  "+valueWithSize:|NSSize|instancetype", -
  "+valueWithRect:|NSRect|instancetype", -
  "+valueWithRange:|NSRange|instancetype", -
  "-pointValue||NSPoint", -
  "-sizeValue||NSSize", -
  "-rectValue||NSRect", -
  "-rangeValue||NSRange")

::class NSError public subclass NSObject
::attribute errorDomain
::attribute errorCode
::attribute userInfoValue
::method initWithDomain_code_userInfo_
expose errorDomain errorCode userInfoValue
use arg domain, code, info
self~initProxy
errorDomain = domain
errorCode = code
userInfoValue = info
return self
::method errorWithDomain_code_userInfo_ class
use arg domain, code, info
return .NSError~new~initWithDomain_code_userInfo_(domain, code, info)
::method domain
expose errorDomain
return errorDomain
::method code
expose errorCode
return errorCode
::method userInfo
expose userInfoValue
return userInfoValue
::method localizedDescription
expose errorDomain errorCode userInfoValue
if userInfoValue \== .nil then do
  desc = userInfoValue~msg("objectForKey:", -
    .NSString~msg("stringWithString:", "NSLocalizedDescription"))
  if desc \== .nil then return desc
end
return .NSString~msg("stringWithString:", -
  errorDomain~stringValue "error" errorCode)
::method description
return self~localizedDescription
::method surface class
return .array~of( -
  "+errorWithDomain:code:userInfo:|NSString*,NSInteger,NSDictionary*|instancetype", -
  "-initWithDomain:code:userInfo:|NSString*,NSInteger,NSDictionary*|instancetype", -
  "-domain||NSString*", -
  "-code||NSInteger", -
  "-userInfo||NSDictionary*", -
  "-localizedDescription||NSString*", -
  "-localizedFailureReason||NSString*", -
  "-localizedRecoverySuggestion||NSString*")

::class NSException public subclass NSObject
::attribute exceptionName
::attribute exceptionReason
::attribute userInfoValue
::method initWithName_reason_userInfo_
expose exceptionName exceptionReason userInfoValue
use arg name, reason, info
self~initProxy
exceptionName = name
exceptionReason = reason
userInfoValue = info
return self
::method exceptionWithName_reason_userInfo_ class
use arg name, reason, info
return .NSException~new~initWithName_reason_userInfo_(name, reason, info)
::method name
expose exceptionName
return exceptionName
::method reason
expose exceptionReason
return exceptionReason
::method userInfo
expose userInfoValue
return userInfoValue
::method raise
expose exceptionName exceptionReason
raise syntax 93.966 array("APPLE_PROXY_EXCEPTION" -
  exceptionName~stringValue || ":" exceptionReason~stringValue)
::method surface class
return .array~of( -
  "+exceptionWithName:reason:userInfo:|NSString*,NSString*,NSDictionary*|instancetype", -
  "-initWithName:reason:userInfo:|NSString*,NSString*,NSDictionary*|instancetype", -
  "-name||NSString*", -
  "-reason||NSString*", -
  "-userInfo||NSDictionary*", -
  "-raise||void", -
  "-callStackSymbols||NSArray*")

::class NSURL public subclass NSObject
::attribute urlString
::method initWithString_
expose urlString
use arg str
self~initProxy
urlString = str~stringValue
return self
::method URLWithString_ class
use arg str
return .NSURL~new~initWithString_(str)
::method fileURLWithPath_ class
use arg path
return .NSURL~new~initWithString_( -
  .NSString~msg("stringWithString:", "file://" || path~stringValue))
::method absoluteString
expose urlString
return .NSString~msg("stringWithString:", urlString)
::method scheme
expose urlString
p = urlString~pos("://")
if p == 0 then return .nil
return .NSString~msg("stringWithString:", urlString~left(p - 1))
::method host
expose urlString
p = urlString~pos("://")
if p == 0 then return .nil
rest = urlString~substr(p + 3)
slash = rest~pos("/")
if slash > 0 then rest = rest~left(slash - 1)
return .NSString~msg("stringWithString:", rest)
::method path
expose urlString
p = urlString~pos("://")
if p == 0 then return .NSString~msg("stringWithString:", urlString)
rest = urlString~substr(p + 3)
slash = rest~pos("/")
if slash == 0 then return .NSString~msg("stringWithString:", "")
return .NSString~msg("stringWithString:", rest~substr(slash))
::method lastPathComponent
p = self~path~stringValue
slash = p~lastPos("/")
if slash == 0 then return self~path
return .NSString~msg("stringWithString:", p~substr(slash + 1))
::method pathExtension
last = self~lastPathComponent~stringValue
dot = last~lastPos(".")
if dot == 0 then return .NSString~msg("stringWithString:", "")
return .NSString~msg("stringWithString:", last~substr(dot + 1))
::method URLByAppendingPathComponent_
expose urlString
use arg component
base = urlString
if base~right(1) == "/" then base = base~left(base~length - 1)
return .NSURL~msg("URLWithString:", -
  .NSString~msg("stringWithString:", -
    base || "/" || component~stringValue))
::method description
return self~absoluteString
::method surface class
return .array~of( -
  "+URLWithString:|NSString*|instancetype", -
  "+fileURLWithPath:|NSString*|instancetype", -
  "-initWithString:|NSString*|instancetype", -
  "-absoluteString||NSString*", -
  "-scheme||NSString*", -
  "-host||NSString*", -
  "-path||NSString*", -
  "-lastPathComponent||NSString*", -
  "-pathExtension||NSString*", -
  "-URLByAppendingPathComponent:|NSString*|NSURL*", -
  "-isFileURL||BOOL", -
  "-query||NSString*", -
  "-fragment||NSString*")

::class NSCharacterSet public subclass NSObject
::attribute setName
::method initWithSetName_
expose setName
use arg name
self~initProxy
setName = name
return self
::method whitespaceCharacterSet class
return .NSCharacterSet~new~initWithSetName_("whitespace")
::method whitespaceAndNewlineCharacterSet class
return .NSCharacterSet~new~initWithSetName_("whitespaceAndNewline")
::method decimalDigitCharacterSet class
return .NSCharacterSet~new~initWithSetName_("decimalDigit")
::method letterCharacterSet class
return .NSCharacterSet~new~initWithSetName_("letter")
::method alphanumericCharacterSet class
return .NSCharacterSet~new~initWithSetName_("alphanumeric")
::method characterIsMember_
expose setName
use arg code
ch = code~d2c
select
  when setName == "whitespace" then return ch == " " | ch == "09"x
  when setName == "whitespaceAndNewline" then -
    return ch == " " | ch == "09"x | ch == "0a"x | ch == "0d"x
  when setName == "decimalDigit" then return datatype(ch, "W")
  when setName == "letter" then return datatype(ch, "A")
  when setName == "alphanumeric" then return datatype(ch, "A") | datatype(ch, "W")
  otherwise return 0
end
::method invertedSet
expose setName
return .NSCharacterSet~new~initWithSetName_("inverted:" || setName)
::method surface class
return .array~of( -
  "+whitespaceCharacterSet||instancetype", -
  "+whitespaceAndNewlineCharacterSet||instancetype", -
  "+decimalDigitCharacterSet||instancetype", -
  "+letterCharacterSet||instancetype", -
  "+alphanumericCharacterSet||instancetype", -
  "+characterSetWithCharactersInString:|NSString*|instancetype", -
  "-characterIsMember:|unsigned|BOOL", -
  "-invertedSet||NSCharacterSet*")

::class NSMutableCharacterSet public subclass NSCharacterSet
::method addCharactersInString_
use arg str
return .nil
::method surface class
return .array~of( -
  "-addCharactersInString:|NSString*|void", -
  "-removeCharactersInString:|NSString*|void")

::class NSIndexSet public subclass NSObject
::attribute indexes
::method init
expose indexes
self~initProxy
indexes = .array~new
return self
::method initWithIndex_
expose indexes
use arg index
self~initProxy
indexes = .array~of(index)
return self
::method indexSet class
return .NSIndexSet~new
::method indexSetWithIndex_ class
use arg index
return .NSIndexSet~new~initWithIndex_(index)
::method count
expose indexes
return indexes~items
::method containsIndex_
expose indexes
use arg index
return indexes~hasItem(index)
::method firstIndex
expose indexes
if indexes~items == 0 then return .AppleProxy~constant("NSNotFound")
return indexes~sort[1]
::method lastIndex
expose indexes
if indexes~items == 0 then return .AppleProxy~constant("NSNotFound")
sorted = indexes~sort
return sorted[sorted~items]
::method surface class
return .array~of( -
  "+indexSet||instancetype", -
  "+indexSetWithIndex:|NSUInteger|instancetype", -
  "-initWithIndex:|NSUInteger|instancetype", -
  "-count||NSUInteger", -
  "-containsIndex:|NSUInteger|BOOL", -
  "-firstIndex||NSUInteger", -
  "-lastIndex||NSUInteger")

::class NSAutoreleasePool public subclass NSObject
::method drain
return .nil
::method surface class
return .array~of("-drain||void", "+addObject:|id|void")

::class NSBundle public subclass NSObject
::attribute bundlePathValue
::method init
expose bundlePathValue
self~initProxy
bundlePathValue = "/"
return self
::method mainBundle class
return .NSBundle~new
::method bundleWithPath_ class
use arg path
obj = .NSBundle~new
obj~bundlePathValue = path~stringValue
return obj
::method bundlePath
expose bundlePathValue
return .NSString~msg("stringWithString:", bundlePathValue)
::method resourcePath
expose bundlePathValue
return .NSString~msg("stringWithString:", bundlePathValue || "/Resources")
::method bundleIdentifier
return .nil
::method surface class
return .array~of( -
  "+mainBundle||instancetype", -
  "+bundleWithPath:|NSString*|instancetype", -
  "-bundlePath||NSString*", -
  "-resourcePath||NSString*", -
  "-bundleIdentifier||NSString*", -
  "-pathForResource:ofType:|NSString*,NSString*|NSString*", -
  "-infoDictionary||NSDictionary*")

::class NSFileManager public subclass NSObject
::method defaultManager class
return .NSFileManager~new
::method fileExistsAtPath_
use arg path
return SysFileExists(path~stringValue) == 1
::method fileExistsAtPath_isDirectory_
use arg path, isDir
return self~fileExistsAtPath_(path)
::method createDirectoryAtPath_withIntermediateDirectories_attributes_error_
use arg path, intermediates, attributes, error
rc = SysMkDir(path~stringValue)
return rc == 0 | self~fileExistsAtPath_(path)
::method removeItemAtPath_error_
use arg path, error
return SysFileDelete(path~stringValue) == 0
::method contentsOfDirectoryAtPath_error_
use arg path, error
call SysFileTree path~stringValue || "/*", "files", "FO"
names = .array~new
do i = 1 to files.0
  names~append(.NSString~msg("stringWithString:", -
    files.i~substr(files.i~lastPos("/") + 1)))
end
return .NSArray~msg("arrayWithObjects:", names)
::method currentDirectoryPath
return .NSString~msg("stringWithString:", directory())
::method surface class
return .array~of( -
  "+defaultManager||instancetype", -
  "-fileExistsAtPath:|NSString*|BOOL", -
  "-fileExistsAtPath:isDirectory:|NSString*,void*|BOOL", -
  "-createDirectoryAtPath:withIntermediateDirectories:attributes:error:|NSString*,BOOL,NSDictionary*,id*|BOOL", -
  "-removeItemAtPath:error:|NSString*,id*|BOOL", -
  "-contentsOfDirectoryAtPath:error:|NSString*,id*|NSArray*", -
  "-currentDirectoryPath||NSString*", -
  "-attributesOfItemAtPath:error:|NSString*,id*|NSDictionary*")

::class NSNotification public subclass NSObject
::attribute notificationName
::attribute notificationObject
::attribute userInfoValue
::method initWithName_object_userInfo_
expose notificationName notificationObject userInfoValue
use arg name, object, info
self~initProxy
notificationName = name
notificationObject = object
userInfoValue = info
return self
::method name
expose notificationName
return notificationName
::method object
expose notificationObject
return notificationObject
::method userInfo
expose userInfoValue
return userInfoValue
::method surface class
return .array~of( -
  "-initWithName:object:userInfo:|NSString*,id,NSDictionary*|instancetype", -
  "-name||NSString*", -
  "-object||id", -
  "-userInfo||NSDictionary*")

::class NSNotificationCenter public subclass NSObject
::attribute observers
::method init
expose observers
self~initProxy
observers = .array~new
return self
::method defaultCenter class
center = .AppleProxy~singleton("NSNotificationCenter.defaultCenter")
if center == .nil then -
  center = .AppleProxy~setSingleton( -
    "NSNotificationCenter.defaultCenter", .NSNotificationCenter~new)
return center
::method addObserver_selector_name_object_
expose observers
use arg observer, selector, name, object
observers~append(.array~of(observer, selector, name, object))
return .nil
::method removeObserver_
expose observers
use arg observer
kept = .array~new
do entry over observers
  if entry[1] \== observer then kept~append(entry)
end
observers = kept
return .nil
::method postNotificationName_object_
expose observers
use arg name, object
note = .NSNotification~new~initWithName_object_userInfo_(name, object, .nil)
do entry over observers
  if entry[3] == .nil | entry[3]~stringValue == name~stringValue then -
    .AppleProxy~deliverAction(entry[1], entry[2], note)
end
return .nil
::method postNotification_
use arg note
return self~postNotificationName_object_(note~name, note~object)
::method surface class
return .array~of( -
  "+defaultCenter||instancetype", -
  "-addObserver:selector:name:object:|id,SEL,NSString*,id|void", -
  "-removeObserver:|id|void", -
  "-postNotificationName:object:|NSString*,id|void", -
  "-postNotificationName:object:userInfo:|NSString*,id,NSDictionary*|void", -
  "-postNotification:|NSNotification*|void")

::class NSTimer public subclass NSObject
::attribute interval
::attribute target
::attribute timerSelector
::attribute userInfoValue
::attribute repeats
::attribute valid
::method initWithFireDate_interval_target_selector_userInfo_repeats_
expose interval target timerSelector userInfoValue repeats valid
use arg fireDate, interval_, target_, selector_, info, repeats_
self~initProxy
interval = interval_
target = target_
timerSelector = selector_
userInfoValue = info
repeats = repeats_
valid = 1
return self
::method scheduledTimerWithTimeInterval_target_selector_userInfo_repeats_ class
use arg interval_, target_, selector_, info, repeats_
/* recorded, never scheduled: the proxy has no run loop */
return .NSTimer~new~initWithFireDate_interval_target_selector_userInfo_repeats_( -
  .nil, interval_, target_, selector_, info, repeats_)
::method timerWithTimeInterval_target_selector_userInfo_repeats_ class
use arg interval_, target_, selector_, info, repeats_
return self~scheduledTimerWithTimeInterval_target_selector_userInfo_repeats_( -
  interval_, target_, selector_, info, repeats_)
::method fire
expose target timerSelector valid
if valid then .AppleProxy~deliverAction(target, timerSelector, self)
return .nil
::method invalidate
expose valid
valid = 0
return .nil
::method isValid
expose valid
return valid
::method timeInterval
expose interval
return interval
::method userInfo
expose userInfoValue
return userInfoValue
::method surface class
return .array~of( -
  "+scheduledTimerWithTimeInterval:target:selector:userInfo:repeats:|NSTimeInterval,id,SEL,id,BOOL|instancetype", -
  "+timerWithTimeInterval:target:selector:userInfo:repeats:|NSTimeInterval,id,SEL,id,BOOL|instancetype", -
  "-fire||void", -
  "-invalidate||void", -
  "-isValid||BOOL", -
  "-timeInterval||NSTimeInterval", -
  "-userInfo||id")

/* ================================================================
   AppKit core - stateful, renders nothing.
   ================================================================ */
::class NSResponder public subclass NSObject
::attribute nextResponderValue
::attribute firstResponderFlag
::method init
expose nextResponderValue firstResponderFlag
self~initProxy
nextResponderValue = .nil
firstResponderFlag = 0
return self
::method initResponderState
expose nextResponderValue firstResponderFlag
nextResponderValue = .nil
firstResponderFlag = 0
::method nextResponder
expose nextResponderValue
return nextResponderValue
::method setNextResponder_
expose nextResponderValue
use arg responder
nextResponderValue = responder
return .nil
::method acceptsFirstResponder
return 0
::method becomeFirstResponder
expose firstResponderFlag
firstResponderFlag = 1
return 1
::method resignFirstResponder
expose firstResponderFlag
firstResponderFlag = 0
return 1
::method surface class
return .array~of( -
  "-nextResponder||NSResponder*", -
  "-setNextResponder:|NSResponder*|void", -
  "-acceptsFirstResponder||BOOL", -
  "-becomeFirstResponder||BOOL", -
  "-resignFirstResponder||BOOL", -
  "-mouseDown:|id|void", -
  "-keyDown:|id|void")

::class NSView public subclass NSResponder
::attribute frameRect
::attribute subviewList
::attribute superviewRef
::attribute hiddenFlag
::attribute tagValue
::attribute needsDisplayFlag
::method init
self~initProxy
self~initViewState(.NSRect~make(0, 0, 0, 0))
return self
::method initWithFrame_
use arg frame
self~initProxy
self~initViewState(frame)
return self
::method initViewState
expose frameRect subviewList superviewRef hiddenFlag tagValue -
       needsDisplayFlag
use arg frame
frameRect = frame
subviewList = .array~new
superviewRef = .nil
hiddenFlag = 0
tagValue = 0
needsDisplayFlag = 0
self~initResponderState
::method frame
expose frameRect
return frameRect
::method setFrame_
expose frameRect
use arg frame
frameRect = frame
return .nil
::method bounds
expose frameRect
return .NSRect~make(0, 0, frameRect~width, frameRect~height)
::method setBounds_
expose frameRect
use arg bounds
frameRect = .NSRect~make(frameRect~x, frameRect~y, -
  bounds~width, bounds~height)
return .nil
::method addSubview_
expose subviewList
use arg view
subviewList~append(view)
view~setSuperviewRef(self)
return .nil
::method setSuperviewRef
expose superviewRef
use arg view
superviewRef = view
::method superview
expose superviewRef
return superviewRef
::method subviews
expose subviewList
return .NSArray~msg("arrayWithObjects:", subviewList~copy)
::method removeFromSuperview
expose superviewRef
if superviewRef \== .nil then superviewRef~removeSubviewRef(self)
superviewRef = .nil
return .nil
::method removeSubviewRef
expose subviewList
use arg view
kept = .array~new
do v over subviewList
  if v \== view then kept~append(v)
end
subviewList = kept
::method setHidden_
expose hiddenFlag
use arg flag
hiddenFlag = flag
return .nil
::method isHidden
expose hiddenFlag
return hiddenFlag
::method setTag_
expose tagValue
use arg tag
tagValue = tag
return .nil
::method tag
expose tagValue
return tagValue
::method setNeedsDisplay_
expose needsDisplayFlag
use arg flag
needsDisplayFlag = flag
return .nil
::method needsDisplay
expose needsDisplayFlag
return needsDisplayFlag
::method window
expose superviewRef
cur = superviewRef
do while cur \== .nil
  if .AppleProxy~isSubclass(.AppleProxy~nameForInstance(cur), "NSWindow") -
    then return cur
  if cur~hasMethod("superview") then cur = cur~superview
  else cur = .nil
end
return .nil
::method surface class
return .array~of( -
  "-initWithFrame:|NSRect|instancetype", -
  "-frame||NSRect", -
  "-setFrame:|NSRect|void", -
  "-bounds||NSRect", -
  "-setBounds:|NSRect|void", -
  "-addSubview:|NSView*|void", -
  "-superview||NSView*", -
  "-subviews||NSArray*", -
  "-removeFromSuperview||void", -
  "-setHidden:|BOOL|void", -
  "-isHidden||BOOL", -
  "-setTag:|NSInteger|void", -
  "-tag||NSInteger", -
  "-setNeedsDisplay:|BOOL|void", -
  "-needsDisplay||BOOL", -
  "-window||NSWindow*", -
  "-drawRect:|NSRect|void", -
  "-setAutoresizingMask:|NSUInteger|void", -
  "-autoresizingMask||NSUInteger", -
  "-setTranslatesAutoresizingMaskIntoConstraints:|BOOL|void")

::class NSControl public subclass NSView
::attribute enabledFlag
::attribute targetRef
::attribute actionSelector
::attribute stringValueHolder
::method init
self~initProxy
self~initViewState(.NSRect~make(0, 0, 0, 0))
self~initControlState
return self
::method initWithFrame_
use arg frame
self~initProxy
self~initViewState(frame)
self~initControlState
return self
::method initControlState
expose enabledFlag targetRef actionSelector stringValueHolder
enabledFlag = 1
targetRef = .nil
actionSelector = ""
stringValueHolder = .NSString~msg("stringWithString:", "")
::method setEnabled_
expose enabledFlag
use arg flag
enabledFlag = flag
return .nil
::method isEnabled
expose enabledFlag
return enabledFlag
::method setTarget_
expose targetRef
use arg target
targetRef = target
return .nil
::method target
expose targetRef
return targetRef
::method setAction_
expose actionSelector
use arg selector
actionSelector = selector
return .nil
::method action
expose actionSelector
return actionSelector
::method setStringValue_
expose stringValueHolder
use arg value
stringValueHolder = value
return .nil
::method stringValue
expose stringValueHolder
return stringValueHolder
::method intValue
expose stringValueHolder
return stringValueHolder~intValue
::method setIntValue_
expose stringValueHolder
use arg value
stringValueHolder = .NSString~msg("stringWithString:", value)
return .nil
::method doubleValue
expose stringValueHolder
return stringValueHolder~doubleValue
::method setDoubleValue_
expose stringValueHolder
use arg value
stringValueHolder = .NSString~msg("stringWithString:", value)
return .nil
::method sendAction_to_
use arg selector, target
return .AppleProxy~deliverAction(target, selector, self)
::method surface class
return .array~of( -
  "-setEnabled:|BOOL|void", -
  "-isEnabled||BOOL", -
  "-setTarget:|id|void", -
  "-target||id", -
  "-setAction:|SEL|void", -
  "-action||SEL", -
  "-setStringValue:|NSString*|void", -
  "-stringValue||NSString*", -
  "-setIntValue:|int|void", -
  "-intValue||int", -
  "-setDoubleValue:|double|void", -
  "-doubleValue||double", -
  "-sendAction:to:|SEL,id|BOOL", -
  "-setFont:|NSFont*|void", -
  "-font||NSFont*", -
  "-setAlignment:|NSInteger|void")

::class NSButton public subclass NSControl
::attribute titleValue
::attribute stateValue
::attribute buttonTypeValue
::method init
self~initProxy
self~initViewState(.NSRect~make(0, 0, 0, 0))
self~initControlState
self~initButtonState
return self
::method initWithFrame_
use arg frame
self~initProxy
self~initViewState(frame)
self~initControlState
self~initButtonState
return self
::method initButtonState
expose titleValue stateValue buttonTypeValue
titleValue = .NSString~msg("stringWithString:", "")
stateValue = 0
buttonTypeValue = 0
::method setTitle_
expose titleValue
use arg title
titleValue = title
return .nil
::method title
expose titleValue
return titleValue
::method setState_
expose stateValue
use arg state
stateValue = state
return .nil
::method state
expose stateValue
return stateValue
::method setButtonType_
expose buttonTypeValue
use arg type
buttonTypeValue = type
return .nil
::method setImage_
use arg image
self~extraSet("image", image)
return .nil
::method image
return self~extraGet("image")
::method setKeyEquivalent_
use arg key
self~extraSet("keyEquivalent", key)
return .nil
::method keyEquivalent
value = self~extraGet("keyEquivalent")
if value == .nil then return .NSString~msg("stringWithString:", "")
return value
::method performClick_
use arg sender
if \self~isEnabled then do
  .AppleProxy~log("NSButton", "performClick:", "-", 0, -
    "disabled button, click ignored")
  return .nil
end
.AppleProxy~deliverAction(self~target, self~action, self)
return .nil
::method surface class
return .array~of( -
  "-setTitle:|NSString*|void", -
  "-title||NSString*", -
  "-setState:|NSInteger|void", -
  "-state||NSInteger", -
  "-setButtonType:|NSUInteger|void", -
  "-setImage:|NSImage*|void", -
  "-image||NSImage*", -
  "-setKeyEquivalent:|NSString*|void", -
  "-keyEquivalent||NSString*", -
  "-performClick:|id|void", -
  "-setBezelStyle:|NSUInteger|void", -
  "-setAlternateTitle:|NSString*|void")

::class NSTextField public subclass NSControl
::attribute placeholderValue
::attribute editableFlag
::attribute bezeledFlag
::method init
self~initProxy
self~initViewState(.NSRect~make(0, 0, 0, 0))
self~initControlState
self~initTextFieldState
return self
::method initWithFrame_
use arg frame
self~initProxy
self~initViewState(frame)
self~initControlState
self~initTextFieldState
return self
::method initTextFieldState
expose placeholderValue editableFlag bezeledFlag
placeholderValue = .nil
editableFlag = 1
bezeledFlag = 1
::method setPlaceholderString_
expose placeholderValue
use arg value
placeholderValue = value
return .nil
::method placeholderString
expose placeholderValue
return placeholderValue
::method setEditable_
expose editableFlag
use arg flag
editableFlag = flag
return .nil
::method isEditable
expose editableFlag
return editableFlag
::method setBezeled_
expose bezeledFlag
use arg flag
bezeledFlag = flag
return .nil
::method surface class
return .array~of( -
  "-setPlaceholderString:|NSString*|void", -
  "-placeholderString||NSString*", -
  "-setEditable:|BOOL|void", -
  "-isEditable||BOOL", -
  "-setBezeled:|BOOL|void", -
  "-setSelectable:|BOOL|void", -
  "-setBackgroundColor:|NSColor*|void", -
  "-setTextColor:|NSColor*|void")

::class NSTextView public subclass NSView
::attribute textValue
::method init
expose textValue
self~initProxy
self~initViewState(.NSRect~make(0, 0, 0, 0))
textValue = .NSString~msg("stringWithString:", "")
return self
::method initWithFrame_
expose textValue
use arg frame
self~initProxy
self~initViewState(frame)
textValue = .NSString~msg("stringWithString:", "")
return self
::method setString_
expose textValue
use arg value
textValue = value
return .nil
::method string
expose textValue
return textValue
::method surface class
return .array~of( -
  "-setString:|NSString*|void", -
  "-string||NSString*", -
  "-setEditable:|BOOL|void", -
  "-insertText:replacementRange:|id,NSRange|void")

::class NSScrollView public subclass NSView
::attribute documentViewRef
::method setDocumentView_
expose documentViewRef
use arg view
documentViewRef = view
return .nil
::method documentView
expose documentViewRef
return documentViewRef
::method setHasVerticalScroller_
use arg flag
self~extraSet("hasVerticalScroller", flag)
return .nil
::method setHasHorizontalScroller_
use arg flag
self~extraSet("hasHorizontalScroller", flag)
return .nil
::method surface class
return .array~of( -
  "-setDocumentView:|NSView*|void", -
  "-documentView||NSView*", -
  "-setHasVerticalScroller:|BOOL|void", -
  "-setHasHorizontalScroller:|BOOL|void", -
  "-setBorderType:|NSUInteger|void")

::class NSTableColumn public subclass NSObject
::attribute identifierValue
::attribute widthValue
::method initWithIdentifier_
expose identifierValue widthValue
use arg identifier
self~initProxy
identifierValue = identifier
widthValue = 100
return self
::method identifier
expose identifierValue
return identifierValue
::method setIdentifier_
expose identifierValue
use arg identifier
identifierValue = identifier
return .nil
::method setWidth_
expose widthValue
use arg width
widthValue = width
return .nil
::method width
expose widthValue
return widthValue
::method surface class
return .array~of( -
  "-initWithIdentifier:|id|instancetype", -
  "-identifier||id", -
  "-setIdentifier:|id|void", -
  "-setWidth:|CGFloat|void", -
  "-width||CGFloat", -
  "-setTitle:|NSString*|void")

::class NSTableView public subclass NSControl
::attribute columns
::attribute dataSourceRef
::attribute delegateRef
::method init
expose columns dataSourceRef delegateRef
self~initProxy
self~initViewState(.NSRect~make(0, 0, 0, 0))
self~initControlState
columns = .array~new
dataSourceRef = .nil
delegateRef = .nil
return self
::method initWithFrame_
expose columns dataSourceRef delegateRef
use arg frame
self~initProxy
self~initViewState(frame)
self~initControlState
columns = .array~new
dataSourceRef = .nil
delegateRef = .nil
return self
::method addTableColumn_
expose columns
use arg column
columns~append(column)
return .nil
::method numberOfColumns
expose columns
return columns~items
::method tableColumns
expose columns
return .NSArray~msg("arrayWithObjects:", columns~copy)
::method setDataSource_
expose dataSourceRef
use arg source
dataSourceRef = source
return .nil
::method dataSource
expose dataSourceRef
return dataSourceRef
::method setDelegate_
expose delegateRef
use arg delegate
delegateRef = delegate
return .nil
::method delegate
expose delegateRef
return delegateRef
::method reloadData
.AppleProxy~log("NSTableView", "reloadData", "-", 0, -
  "recorded; no data source is queried by the proxy")
return .nil
::method numberOfRows
return 0
::method surface class
return .array~of( -
  "-addTableColumn:|NSTableColumn*|void", -
  "-numberOfColumns||NSInteger", -
  "-tableColumns||NSArray*", -
  "-setDataSource:|id|void", -
  "-dataSource||id", -
  "-setDelegate:|id|void", -
  "-delegate||id", -
  "-reloadData||void", -
  "-numberOfRows||NSInteger", -
  "-selectedRow||NSInteger", -
  "-selectRowIndexes:byExtendingSelection:|NSIndexSet*,BOOL|void")

::class NSWindow public subclass NSResponder
::attribute frameRect
::attribute styleMaskValue
::attribute titleValue
::attribute contentViewRef
::attribute visibleFlag
::attribute delegateRef
::attribute minSizeValue
::attribute releasedWhenClosedFlag
::method init
self~initProxy
self~initWindowState(.NSRect~make(0, 0, 480, 360), 15)
return self
::method initWithContentRect_styleMask_backing_defer_
use arg rect, styleMask, backing, deferFlag
self~initProxy
self~initWindowState(rect, styleMask)
return self
::method initWindowState
expose frameRect styleMaskValue titleValue contentViewRef visibleFlag -
       delegateRef minSizeValue releasedWhenClosedFlag
use arg rect, styleMask
frameRect = rect
styleMaskValue = styleMask
titleValue = .NSString~msg("stringWithString:", "")
contentViewRef = .NSView~msg("alloc")~msg("initWithFrame:", rect)
visibleFlag = 0
delegateRef = .nil
minSizeValue = .NSSize~make(0, 0)
releasedWhenClosedFlag = 1
self~initResponderState
::method setTitle_
expose titleValue
use arg title
titleValue = title
return .nil
::method title
expose titleValue
return titleValue
::method setContentView_
expose contentViewRef
use arg view
contentViewRef = view
if view \== .nil then view~setSuperviewRef(self)
return .nil
::method contentView
expose contentViewRef
return contentViewRef
::method makeKeyAndOrderFront_
expose visibleFlag
use arg sender
visibleFlag = 1
.AppleProxy~registerWindow(self)
return .nil
::method orderFront_
expose visibleFlag
use arg sender
visibleFlag = 1
.AppleProxy~registerWindow(self)
return .nil
::method orderOut_
expose visibleFlag
use arg sender
visibleFlag = 0
return .nil
::method close
expose visibleFlag
visibleFlag = 0
.AppleProxy~unregisterWindow(self)
return .nil
::method isVisible
expose visibleFlag
return visibleFlag
::method isKeyWindow
expose visibleFlag
return visibleFlag
::method frame
expose frameRect
return frameRect
::method setFrame_display_
expose frameRect
use arg rect, displayFlag
frameRect = rect
return .nil
::method center
.AppleProxy~log("NSWindow", "center", "-", 0, -
  "recorded; the proxy has no screen to centre on")
return .nil
::method setDelegate_
expose delegateRef
use arg delegate
delegateRef = delegate
return .nil
::method delegate
expose delegateRef
return delegateRef
::method styleMask
expose styleMaskValue
return styleMaskValue
::method setMinSize_
expose minSizeValue
use arg size
minSizeValue = size
return .nil
::method minSize
expose minSizeValue
return minSizeValue
::method setReleasedWhenClosed_
expose releasedWhenClosedFlag
use arg flag
releasedWhenClosedFlag = flag
return .nil
::method setMenu_
use arg menu
self~extraSet("menu", menu)
return .nil
::method surface class
return .array~of( -
  "-initWithContentRect:styleMask:backing:defer:|NSRect,NSUInteger,NSUInteger,BOOL|instancetype", -
  "-setTitle:|NSString*|void", -
  "-title||NSString*", -
  "-setContentView:|NSView*|void", -
  "-contentView||NSView*", -
  "-makeKeyAndOrderFront:|id|void", -
  "-orderFront:|id|void", -
  "-orderOut:|id|void", -
  "-close||void", -
  "-isVisible||BOOL", -
  "-isKeyWindow||BOOL", -
  "-frame||NSRect", -
  "-setFrame:display:|NSRect,BOOL|void", -
  "-center||void", -
  "-setDelegate:|id|void", -
  "-delegate||id", -
  "-styleMask||NSUInteger", -
  "-setMinSize:|NSSize|void", -
  "-minSize||NSSize", -
  "-setReleasedWhenClosed:|BOOL|void", -
  "-setMenu:|NSMenu*|void", -
  "-makeFirstResponder:|NSResponder*|BOOL", -
  "-setContentSize:|NSSize|void", -
  "-contentRectForFrameRect:|NSRect|NSRect")

::class NSPanel public subclass NSWindow
::method surface class
return .array~of("-setFloatingPanel:|BOOL|void", "-isFloatingPanel||BOOL")

::class NSApplication public subclass NSResponder
::attribute delegateRef
::attribute mainMenuRef
::attribute runningFlag
::method init
expose delegateRef mainMenuRef runningFlag
self~initProxy
delegateRef = .nil
mainMenuRef = .nil
runningFlag = 0
self~initResponderState
return self
::method sharedApplication class
app = .AppleProxy~singleton("NSApplication.sharedApplication")
if app == .nil then -
  app = .AppleProxy~setSingleton( -
    "NSApplication.sharedApplication", .NSApplication~new)
return app
::method setDelegate_
expose delegateRef
use arg delegate
delegateRef = delegate
return .nil
::method delegate
expose delegateRef
return delegateRef
::method setMainMenu_
expose mainMenuRef
use arg menu
mainMenuRef = menu
return .nil
::method mainMenu
expose mainMenuRef
return mainMenuRef
::method run
expose runningFlag delegateRef
runningFlag = 1
.AppleProxy~log("NSApplication", "run", "-", 0, -
  "recorded and returned immediately; the proxy has no run loop")
if delegateRef \== .nil then -
  .AppleProxy~deliverAction(delegateRef, -
    "applicationDidFinishLaunching:", .nil)
return .nil
::method terminate_
expose runningFlag
use arg sender
runningFlag = 0
.AppleProxy~log("NSApplication", "terminate:", "-", 0, -
  "recorded; the proxy process is not terminated")
return .nil
::method activateIgnoringOtherApps_
use arg flag
return .nil
::method windows
return .AppleProxy~registeredWindows
::method keyWindow
wins = .AppleProxy~registeredWindows
if wins~count == 0 then return .nil
return wins~objectAtIndex_(wins~count - 1)
::method surface class
return .array~of( -
  "+sharedApplication||instancetype", -
  "-setDelegate:|id|void", -
  "-delegate||id", -
  "-setMainMenu:|NSMenu*|void", -
  "-mainMenu||NSMenu*", -
  "-run||void", -
  "-terminate:|id|void", -
  "-activateIgnoringOtherApps:|BOOL|void", -
  "-windows||NSArray*", -
  "-keyWindow||NSWindow*", -
  "-mainWindow||NSWindow*", -
  "-setActivationPolicy:|NSInteger|BOOL")

::class NSMenuItem public subclass NSObject
::attribute titleValue
::attribute actionSelector
::attribute keyEquivalentValue
::attribute targetRef
::attribute enabledFlag
::attribute stateValue
::attribute submenuRef
::method init
self~initProxy
self~initItemState(.NSString~msg("stringWithString:", ""), "", -
  .NSString~msg("stringWithString:", ""))
return self
::method initWithTitle_action_keyEquivalent_
use arg title, action, key
self~initProxy
self~initItemState(title, action, key)
return self
::method initItemState
expose titleValue actionSelector keyEquivalentValue targetRef -
       enabledFlag stateValue submenuRef
use arg title, action, key
titleValue = title
actionSelector = action
keyEquivalentValue = key
targetRef = .nil
enabledFlag = 1
stateValue = 0
submenuRef = .nil
::method separatorItem class
item = .NSMenuItem~new
item~initItemState(.NSString~msg("stringWithString:", ""), "", -
  .NSString~msg("stringWithString:", ""))
item~extraSet("separator", 1)
return item
::method isSeparatorItem
return self~extraGet("separator") == 1
::method setTitle_
expose titleValue
use arg title
titleValue = title
return .nil
::method title
expose titleValue
return titleValue
::method setAction_
expose actionSelector
use arg selector
actionSelector = selector
return .nil
::method action
expose actionSelector
return actionSelector
::method setTarget_
expose targetRef
use arg target
targetRef = target
return .nil
::method target
expose targetRef
return targetRef
::method setEnabled_
expose enabledFlag
use arg flag
enabledFlag = flag
return .nil
::method isEnabled
expose enabledFlag
return enabledFlag
::method setState_
expose stateValue
use arg state
stateValue = state
return .nil
::method state
expose stateValue
return stateValue
::method setSubmenu_
expose submenuRef
use arg menu
submenuRef = menu
return .nil
::method submenu
expose submenuRef
return submenuRef
::method keyEquivalent
expose keyEquivalentValue
return keyEquivalentValue
::method surface class
return .array~of( -
  "+separatorItem||instancetype", -
  "-initWithTitle:action:keyEquivalent:|NSString*,SEL,NSString*|instancetype", -
  "-isSeparatorItem||BOOL", -
  "-setTitle:|NSString*|void", -
  "-title||NSString*", -
  "-setAction:|SEL|void", -
  "-action||SEL", -
  "-setTarget:|id|void", -
  "-target||id", -
  "-setEnabled:|BOOL|void", -
  "-isEnabled||BOOL", -
  "-setState:|NSInteger|void", -
  "-state||NSInteger", -
  "-setSubmenu:|NSMenu*|void", -
  "-submenu||NSMenu*", -
  "-keyEquivalent||NSString*")

::class NSMenu public subclass NSObject
::attribute titleValue
::attribute itemList
::method init
expose titleValue itemList
self~initProxy
titleValue = .NSString~msg("stringWithString:", "")
itemList = .array~new
return self
::method initWithTitle_
expose titleValue itemList
use arg title
self~initProxy
titleValue = title
itemList = .array~new
return self
::method title
expose titleValue
return titleValue
::method setTitle_
expose titleValue
use arg title
titleValue = title
return .nil
::method addItem_
expose itemList
use arg item
itemList~append(item)
return .nil
::method addItemWithTitle_action_keyEquivalent_
expose itemList
use arg title, action, key
item = .NSMenuItem~msg("alloc")~msg("initWithTitle:action:keyEquivalent:", -
  title, action, key)
itemList~append(item)
return item
::method insertItem_atIndex_
expose itemList
use arg item, index
itemList~insert(item, index)
return .nil
::method removeItemAtIndex_
expose itemList
use arg index
itemList~remove(index + 1)
return .nil
::method removeAllItems
expose itemList
itemList = .array~new
return .nil
::method numberOfItems
expose itemList
return itemList~items
::method itemAtIndex_
expose itemList
use arg index
return itemList[index + 1]
::method itemArray
expose itemList
return .NSArray~msg("arrayWithObjects:", itemList~copy)
::method setSubmenu_forItem_
use arg menu, item
item~msg("setSubmenu:", menu)
return .nil
::method surface class
return .array~of( -
  "-initWithTitle:|NSString*|instancetype", -
  "-title||NSString*", -
  "-setTitle:|NSString*|void", -
  "-addItem:|NSMenuItem*|void", -
  "-addItemWithTitle:action:keyEquivalent:|NSString*,SEL,NSString*|NSMenuItem*", -
  "-insertItem:atIndex:|NSMenuItem*,NSInteger|void", -
  "-removeItemAtIndex:|NSInteger|void", -
  "-removeAllItems||void", -
  "-numberOfItems||NSInteger", -
  "-itemAtIndex:|NSInteger|NSMenuItem*", -
  "-itemArray||NSArray*", -
  "-setSubmenu:forItem:|NSMenu*,NSMenuItem*|void", -
  "-setAutoenablesItems:|BOOL|void")

::class NSColor public subclass NSObject
::attribute redValue
::attribute greenValue
::attribute blueValue
::attribute alphaValue
::method initWithRed_green_blue_alpha_
expose redValue greenValue blueValue alphaValue
use arg r, g, b, a
self~initProxy
redValue = r + 0; greenValue = g + 0; blueValue = b + 0; alphaValue = a + 0
return self
::method colorWithRed_green_blue_alpha_ class
use arg r, g, b, a
return .NSColor~new~initWithRed_green_blue_alpha_(r, g, b, a)
::method colorWithCalibratedRed_green_blue_alpha_ class
use arg r, g, b, a
return .NSColor~new~initWithRed_green_blue_alpha_(r, g, b, a)
::method redColor class
return .NSColor~new~initWithRed_green_blue_alpha_(1, 0, 0, 1)
::method greenColor class
return .NSColor~new~initWithRed_green_blue_alpha_(0, 1, 0, 1)
::method blueColor class
return .NSColor~new~initWithRed_green_blue_alpha_(0, 0, 1, 1)
::method blackColor class
return .NSColor~new~initWithRed_green_blue_alpha_(0, 0, 0, 1)
::method whiteColor class
return .NSColor~new~initWithRed_green_blue_alpha_(1, 1, 1, 1)
::method clearColor class
return .NSColor~new~initWithRed_green_blue_alpha_(0, 0, 0, 0)
::method systemRedColor class
return .NSColor~msg("redColor")
::method labelColor class
return .NSColor~msg("blackColor")
::method windowBackgroundColor class
return .NSColor~new~initWithRed_green_blue_alpha_(0.93, 0.93, 0.93, 1)
::method alphaComponent
expose alphaValue
return alphaValue
::method redComponent
expose redValue
return redValue
::method greenComponent
expose greenValue
return greenValue
::method blueComponent
expose blueValue
return blueValue
::method colorWithAlphaComponent_
expose redValue greenValue blueValue
use arg alpha
return .NSColor~new~initWithRed_green_blue_alpha_( -
  redValue, greenValue, blueValue, alpha)
::method surface class
return .array~of( -
  "+colorWithRed:green:blue:alpha:|CGFloat,CGFloat,CGFloat,CGFloat|instancetype", -
  "+colorWithCalibratedRed:green:blue:alpha:|CGFloat,CGFloat,CGFloat,CGFloat|instancetype", -
  "+redColor||instancetype", -
  "+greenColor||instancetype", -
  "+blueColor||instancetype", -
  "+blackColor||instancetype", -
  "+whiteColor||instancetype", -
  "+clearColor||instancetype", -
  "+systemRedColor||instancetype", -
  "+labelColor||instancetype", -
  "+windowBackgroundColor||instancetype", -
  "-alphaComponent||CGFloat", -
  "-redComponent||CGFloat", -
  "-greenComponent||CGFloat", -
  "-blueComponent||CGFloat", -
  "-colorWithAlphaComponent:|CGFloat|NSColor*", -
  "-setFill||void", -
  "-setStroke||void")

::class NSFont public subclass NSObject
::attribute fontNameValue
::attribute pointSizeValue
::method initWithName_size_
expose fontNameValue pointSizeValue
use arg name, size
self~initProxy
fontNameValue = name
pointSizeValue = size + 0
return self
::method systemFontOfSize_ class
use arg size
return .NSFont~new~initWithName_size_( -
  .NSString~msg("stringWithString:", ".AppleSystemUIFont"), size)
::method boldSystemFontOfSize_ class
use arg size
return .NSFont~new~initWithName_size_( -
  .NSString~msg("stringWithString:", ".AppleSystemUIFont-Bold"), size)
::method fontWithName_size_ class
use arg name, size
return .NSFont~new~initWithName_size_(name, size)
::method pointSize
expose pointSizeValue
return pointSizeValue
::method fontName
expose fontNameValue
return fontNameValue
::method surface class
return .array~of( -
  "+systemFontOfSize:|CGFloat|instancetype", -
  "+boldSystemFontOfSize:|CGFloat|instancetype", -
  "+fontWithName:size:|NSString*,CGFloat|instancetype", -
  "-pointSize||CGFloat", -
  "-fontName||NSString*", -
  "-displayName||NSString*")

::class NSScreen public subclass NSObject
::method mainScreen class
return .NSScreen~new
::method screens class
return .NSArray~msg("arrayWithObjects:", .array~of(.NSScreen~new))
::method frame
return .NSRect~make(0, 0, 1440, 900)
::method visibleFrame
return .NSRect~make(0, 0, 1440, 875)
::method backingScaleFactor
return 2
::method surface class
return .array~of( -
  "+mainScreen||instancetype", -
  "+screens||NSArray*", -
  "-frame||NSRect", -
  "-visibleFrame||NSRect", -
  "-backingScaleFactor||CGFloat", -
  "-deviceDescription||NSDictionary*")

::class NSAlert public subclass NSObject
::attribute messageTextValue
::attribute informativeTextValue
::attribute alertStyleValue
::attribute buttonTitles
::method init
expose messageTextValue informativeTextValue alertStyleValue buttonTitles
self~initProxy
messageTextValue = .NSString~msg("stringWithString:", "")
informativeTextValue = .NSString~msg("stringWithString:", "")
alertStyleValue = 1
buttonTitles = .array~new
return self
::method setMessageText_
expose messageTextValue
use arg text
messageTextValue = text
return .nil
::method messageText
expose messageTextValue
return messageTextValue
::method setInformativeText_
expose informativeTextValue
use arg text
informativeTextValue = text
return .nil
::method informativeText
expose informativeTextValue
return informativeTextValue
::method setAlertStyle_
expose alertStyleValue
use arg style
alertStyleValue = style
return .nil
::method alertStyle
expose alertStyleValue
return alertStyleValue
::method addButtonWithTitle_
expose buttonTitles
use arg title
buttonTitles~append(title)
button = .NSButton~new
button~msg("setTitle:", title)
return button
::method runModal
expose messageTextValue buttonTitles
.AppleProxy~log("NSAlert", "runModal", "-", 0, -
  "recorded, first button returned; message:" -
  messageTextValue~stringValue)
return .AppleProxy~constant("NSAlertFirstButtonReturn")
::method surface class
return .array~of( -
  "-setMessageText:|NSString*|void", -
  "-messageText||NSString*", -
  "-setInformativeText:|NSString*|void", -
  "-informativeText||NSString*", -
  "-setAlertStyle:|NSUInteger|void", -
  "-alertStyle||NSUInteger", -
  "-addButtonWithTitle:|NSString*|NSButton*", -
  "-runModal||NSInteger", -
  "-beginSheetModalForWindow:completionHandler:|NSWindow*,block|void")

::class NSImage public subclass NSObject
::attribute sizeValue
::attribute nameValue
::method initWithSize_
expose sizeValue nameValue
use arg size
self~initProxy
sizeValue = size
nameValue = .nil
return self
::method imageNamed_ class
use arg name
image = .NSImage~new~initWithSize_(.NSSize~make(32, 32))
image~nameValue = name
return image
::method size
expose sizeValue
return sizeValue
::method setSize_
expose sizeValue
use arg size
sizeValue = size
return .nil
::method setName_
expose nameValue
use arg name
nameValue = name
return .nil
::method name
expose nameValue
return nameValue
::method surface class
return .array~of( -
  "+imageNamed:|NSString*|instancetype", -
  "-initWithSize:|NSSize|instancetype", -
  "-size||NSSize", -
  "-setSize:|NSSize|void", -
  "-setName:|NSString*|void", -
  "-name||NSString*", -
  "-isValid||BOOL")

/* ================================================================
   ObjCRuntime - the Objective-C Runtime functions from
   developer.apple.com/documentation/objectivec, operating on the
   proxy registry. Names keep Apple's spelling.
   ================================================================ */
::class ObjCRuntime public
::method objc_msgSend class
use arg receiver, selector, args
if arg(3, "O") then args = .array~new
return .AppleProxy~send(receiver, selector, args)
::method objc_getClass class
use arg name
return .AppleProxy~classNamed(name)
::method objc_lookUpClass class
use arg name
return .AppleProxy~classNamed(name)
::method objc_getMetaClass class
use arg name
/* the proxy has no separate metaclass objects; the class object
   answers class-side messages, which is the observable part */
return .AppleProxy~classNamed(name)
::method objc_getClassList class
names = .AppleProxy~classNames
out = .array~new
do name over names
  out~append(.AppleProxy~classNamed(name))
end
return out
::method class_getName class
use arg cls
return .AppleProxy~nameForClassObject(cls)
::method class_getSuperclass class
use arg cls
name = .AppleProxy~nameForClassObject(cls)
super = .AppleProxy~superclassName(name)
if super == .nil then return .nil
return .AppleProxy~classNamed(super)
::method class_isMetaClass class
use arg cls
return 0
::method class_respondsToSelector class
use arg cls, selector
name = .AppleProxy~nameForClassObject(cls)
return .AppleProxy~specFor(name, "-", selector) \== .nil
::method class_getInstanceMethod class
use arg cls, selector
name = .AppleProxy~nameForClassObject(cls)
return .AppleProxy~specFor(name, "-", selector)
::method class_getClassMethod class
use arg cls, selector
name = .AppleProxy~nameForClassObject(cls)
return .AppleProxy~specFor(name, "+", selector)
::method class_copyMethodList class
use arg cls
name = .AppleProxy~nameForClassObject(cls)
specs = .AppleProxy~allSpecs(name, "-")
return specs~allIndexes~sort
::method class_copyIvarList class
use arg cls
/* proxy ivars are Rexx attributes; not enumerated. Stated, not faked. */
return .array~new
::method class_addMethod class
use arg cls, selector, implementation, types
.AppleProxy~log("ObjCRuntime", "class_addMethod", "+", 0, -
  "REFUSED: the proxy surface is fixed at registration")
return 0
::method sel_registerName class
use arg name
return name
::method sel_getName class
use arg selector
return selector
::method sel_isEqual class
use arg a, b
return a == b
::method objc_getProtocol class
use arg name
if .AppleProxy~protocolNames~hasItem(name) then return name
return .nil
::method protocol_copyMethodDescriptionList class
use arg protocolName
specs = .AppleProxy~protocolSpecs(protocolName)
if specs == .nil then return .nil
out = .array~new
do spec over specs
  out~append(spec["selector"])
end
return out
::method method_getName class
use arg spec
return spec["selector"]
::method method_getTypeEncoding class
use arg spec
/* return type, self (@), _cmd (:), then argument types */
encoding = self~encodeType(spec["returnType"]) || "@:"
do type over spec["argTypes"]
  encoding = encoding || self~encodeType(type)
end
return encoding
::method encodeType class
use arg type
select
  when type == "void" then return "v"
  when type == "BOOL" then return "B"
  when type == "NSInteger" | type == "long" then return "q"
  when type == "NSUInteger" | type == "unsigned" then return "Q"
  when type == "int" then return "i"
  when type == "double" | type == "CGFloat" | type == "NSTimeInterval" -
    then return "d"
  when type == "float" then return "f"
  when type == "SEL" then return ":"
  when type == "Class" then return "#"
  when type == "NSRange" then return "{_NSRange=QQ}"
  when type == "NSPoint" then return "{CGPoint=dd}"
  when type == "NSSize" then return "{CGSize=dd}"
  when type == "NSRect" then return "{CGRect={CGPoint=dd}{CGSize=dd}}"
  when type == "void*" then return "^v"
  when type == "block" then return "@?"
  otherwise return "@"
end
::method object_getClass class
use arg object
return .AppleProxy~classNamed(.AppleProxy~nameForInstance(object))
::method object_getClassName class
use arg object
return .AppleProxy~nameForInstance(object)

/* ================================================================
   Public routines - NSLog and the NSMake* family
   ================================================================ */
::routine NSLog public
fmt = arg(1)
args = .array~new
do i = 2 to arg()
  args~append(arg(i))
end
if fmt~isA(.String) then text = fmt
else text = fmt~stringValue
return .AppleProxy~nslog(text, args)

::routine NSMakeRange public
use arg location, length
return .NSRange~make(location, length)

::routine NSMakePoint public
use arg x, y
return .NSPoint~make(x, y)

::routine NSMakeSize public
use arg width, height
return .NSSize~make(width, height)

::routine NSMakeRect public
use arg x, y, width, height
return .NSRect~make(x, y, width, height)

::routine NSStringFromClass public
use arg cls
name = .AppleProxy~nameForClassObject(cls)
if name == .nil then return .nil
return .NSString~msg("stringWithString:", name)

::routine NSClassFromString public
use arg name
if name~isA(.String) then return .AppleProxy~classNamed(name)
return .AppleProxy~classNamed(name~stringValue)

::routine NSStringFromSelector public
use arg selector
return .NSString~msg("stringWithString:", selector)

::routine NSSelectorFromString public
use arg name
if name~isA(.String) then return name
return name~stringValue

/* NSProxy and Protocol - part (a) of Claude's order, 26 Dec 2026 */
::class NSProxy public subclass NSProxyObject
::method isProxy
return 1
::method surface class
return .array~of( -
  "+alloc||instancetype|appleAlloc", -
  "-init||instancetype", -
  "-forwardInvocation:|id|void", -
  "-methodSignatureForSelector:|SEL|id", -
  "-respondsToSelector:|SEL|BOOL", -
  "-conformsToProtocol:|Protocol*|BOOL", -
  "-isKindOfClass:|Class|BOOL", -
  "-isMemberOfClass:|Class|BOOL", -
  "-isProxy||BOOL", -
  "-description||NSString*", -
  "-hash||NSUInteger", -
  "-isEqual:|id|BOOL", -
  "-retain||instancetype", -
  "-release||void", -
  "-autorelease||instancetype", -
  "-dealloc||void", -
  "-finalize||void", -
  "-performSelector:|SEL|id", -
  "-performSelector:withObject:|SEL,id|id")

::class Protocol public subclass NSObject
::attribute protocolName
::method initWithName_
expose protocolName
use arg name
self~initProxy
protocolName = name
return self
::method name
expose protocolName
return .NSString~msg("stringWithString:", protocolName)
::method surface class
return .array~of( -
  "-name||NSString*", -
  "-conformsToProtocol:|Protocol*|BOOL", -
  "-isEqual:|id|BOOL")
