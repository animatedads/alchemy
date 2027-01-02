/* OcMore.cls -- the runtime's own functions, key-value observing,
 *  notifications, GCD, locks, and the tools for testing a program.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  GCD here is one thread that says exactly what the many could do wrong. A
 *  block handed over with dispatch_async waits until somebody waits for it.
 *  Who has seen whose work is kept in clocks (one number for each task), and
 *  two uses of one variable that no clock puts in order are a data race,
 *  whether or not it would have shown itself today.
 */
::requires "OcFoundation.cls"
::requires "OcParse.cls"
::options digits 60

/* a Method: its class, the table it stands in, its selector */
::class OcMethodRef public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::method init unguarded
  expose p
  p = arg(1, "A")
::method "==" unguarded                      /* the same Method, asked for twice */
  expose p
  use strict arg o
  if \o~isA(.OcMethodRef) then return .false
  return p[1] == o[1] & p[2] == o[2] & p[3] == o[3]
::method "=" unguarded
  forward message ("==")
::method "\==" unguarded
  use strict arg o
  return \(self == o)
::method "\=" unguarded
  forward message ("\==")
::method items unguarded
  expose p
  return p~items
::method "[]" unguarded
  expose p
  use strict arg i
  return p[i]

::class OcMore public subclass OcFoundation
::constant module_version "0.39"
::constant module_lastChanged "2026-12-31"

::constant I_NSValue "rectValue rangeValue pointValue sizeValue pointerValue nonretainedObjectValue isEqual: isEqualToValue: hash description copy"
::constant C_NSValue "valueWithRect: valueWithRange: valueWithPoint: valueWithSize: valueWithPointer: valueWithNonretainedObject:"
::constant I_NSData "length bytes isEqual: isEqualToData: hash subdataWithRange: copy mutableCopy initWithBytes:length: initWithData: init"
::constant C_NSData "data dataWithBytes:length: dataWithData:"
::constant I_NSMutableData "appendData: appendBytes:length: setLength:"
::constant C_NSMutableData "dataWithLength: dataWithCapacity:"
::constant I_NSDate "timeIntervalSince1970 timeIntervalSinceDate: timeIntervalSinceNow timeIntervalSinceReferenceDate compare: isEqual: isEqualToDate: earlierDate: laterDate: dateByAddingTimeInterval: hash copy init"
::constant C_NSDate "date dateWithTimeIntervalSinceNow: dateWithTimeIntervalSince1970: distantFuture distantPast"
::constant I_NSSortDescriptor "key ascending initWithKey:ascending: initWithKey:ascending:selector:"
::constant C_NSSortDescriptor "sortDescriptorWithKey:ascending: sortDescriptorWithKey:ascending:selector:"
::constant I_NSPredicate "evaluateWithObject:"
::constant C_NSPredicate "predicateWithBlock:"
::constant I_NSNotification "name object userInfo"
::constant C_NSNotification "notificationWithName:object: notificationWithName:object:userInfo:"
::constant I_NSNotificationCenter "addObserver:selector:name:object: addObserverForName:object:queue:usingBlock: postNotification: postNotificationName:object: postNotificationName:object:userInfo: removeObserver: removeObserver:name:object:"
::constant C_NSNotificationCenter "defaultCenter"
::constant I_NSLock "init lock unlock tryLock"
::constant C_NSLock ""
::constant I_NSRecursiveLock "init lock unlock tryLock"
::constant C_NSRecursiveLock ""
::constant I_NSRunLoop "run runUntilDate:"
::constant C_NSRunLoop "mainRunLoop currentRunLoop"
::constant I_NSThread ""
::constant C_NSThread "isMainThread sleepForTimeInterval:"
::constant I_NSOperationQueue "init addOperationWithBlock: waitUntilAllOperationsAreFinished setMaxConcurrentOperationCount: maxConcurrentOperationCount"
::constant C_NSOperationQueue "mainQueue"
::constant I_OS_dispatch_queue ""
::constant C_OS_dispatch_queue ""
::constant I_OS_dispatch_group ""
::constant C_OS_dispatch_group ""
::constant I_OS_dispatch_semaphore ""
::constant C_OS_dispatch_semaphore ""

::constant moreNames "class_getInstanceMethod class_getClassMethod method_exchangeImplementations method_getImplementation method_setImplementation method_getName class_addMethod class_replaceMethod class_getMethodImplementation imp_implementationWithBlock class_getName class_getSuperclass class_respondsToSelector object_getClass object_getClassName objc_getClass sel_getName sel_registerName sel_isEqual objc_setAssociatedObject objc_getAssociatedObject objc_removeAssociatedObjects dispatch_queue_create dispatch_get_main_queue dispatch_get_global_queue dispatch_async dispatch_sync dispatch_barrier_async dispatch_barrier_sync dispatch_after dispatch_apply dispatch_time dispatch_main dispatch_group_create dispatch_group_async dispatch_group_enter dispatch_group_leave dispatch_group_wait dispatch_group_notify dispatch_semaphore_create dispatch_semaphore_wait dispatch_semaphore_signal dispatch_release dispatch_retain dispatch_queue_get_label strcpy strcat strncmp strchr atoi toupper tolower isdigit isalpha isspace snprintf sprintf memset sleep usleep"
::constant moreSizes "OBJC_ASSOCIATION_ASSIGN=0 OBJC_ASSOCIATION_RETAIN_NONATOMIC=1 OBJC_ASSOCIATION_COPY_NONATOMIC=3 OBJC_ASSOCIATION_RETAIN=769 OBJC_ASSOCIATION_COPY=771 NSKeyValueObservingOptionNew=1 NSKeyValueObservingOptionOld=2 NSKeyValueObservingOptionInitial=4 NSKeyValueObservingOptionPrior=8 NSKeyValueChangeSetting=1 DISPATCH_QUEUE_SERIAL=0 DISPATCH_QUEUE_CONCURRENT=1 DISPATCH_TIME_NOW=0 DISPATCH_TIME_FOREVER=18446744073709551615 NSEC_PER_SEC=1000000000 NSEC_PER_MSEC=1000000 NSEC_PER_USEC=1000 DISPATCH_QUEUE_PRIORITY_DEFAULT=0 DISPATCH_QUEUE_PRIORITY_HIGH=2 DISPATCH_QUEUE_PRIORITY_LOW=-2 DISPATCH_QUEUE_PRIORITY_BACKGROUND=-32768 QOS_CLASS_DEFAULT=21 QOS_CLASS_UTILITY=17 QOS_CLASS_BACKGROUND=9 QOS_CLASS_USER_INITIATED=25 QOS_CLASS_USER_INTERACTIVE=33 NSUTF8StringEncoding=4 NSASCIIStringEncoding=1 UINT_MAX=4294967295 CHAR_MAX=127 CHAR_MIN=-128 UCHAR_MAX=255 SHRT_MAX=32767 SHRT_MIN=-32768 ULONG_MAX=18446744073709551615"

/* ---- begin and end of a run ---- */
::method openMore unguarded
  expose threads cur pending nextTask mainQ mainOpen center centerList changes locks allocs hush globalQ clockNow plays impBlocks
  impBlocks = .array~new
  threads = .false; hush = .false; allocs = 0; nextTask = 1; pending = .array~new; changes = .array~new
  center = .nil; centerList = .array~new; locks = .identityTable~new; plays = .directory~new
  cur = .OcTask~new(1, .directory~new, 0); cur~clock[1] = 1
  mainQ = .OcQueue~new("com.apple.main-thread", .true); mainQ~busy = .true; mainQ~owner = "main"; mainOpen = .false
  globalQ = .nil
::method closeMore unguarded
  expose pending centerList
  n = pending~items
  if n > 0 then do t over pending
    if self~timerLeft(t) then iterate
    what = "handed over here"; if t~at > 0 then what = "to run later"
    self~note("NEVER_RUN", "the block" what "had not run when main returned: here it never does, elsewhere it is a matter of luck", t~line)
  end
  do e over centerList
    if e[2]~isA(.OcObject) then self~note("OBSERVER_LEFT", "the block that observes" self~plain(e[3]) "is never removed: it and all it captured stay", e[5])
  end
::method roots unguarded
  expose centerList pending mainQ impBlocks
  r = impBlocks~copy
  do e over centerList; if e[2]~isA(.OcObject) then do; r~append(e[2]); r~append(e[1]); end; end
  do t over pending; if t~block~isA(.OcObject) then r~append(t~block); end
  return r

/* ---- tools for testing a program ---- */
::method dummy unguarded
  expose dummies
  use arg name
  if \var("dummies") then dummies = .directory~new
  dummies[name] = .array~of("ANSWER", arg(2, "A"))
::method dummyThrows unguarded
  expose dummies
  use strict arg name, exception, reason = "a dummy"
  if \var("dummies") then dummies = .directory~new
  dummies[name] = .array~of("THROW", .array~of(exception, reason))
::method anyDummy unguarded
  expose dummies
  return var("dummies")
::method hasDummy unguarded
  expose dummies
  use strict arg name
  if \var("dummies") then return .false
  return dummies~hasIndex(name)
::method playDummy unguarded
  expose dummies plays
  use strict arg name, ret
  d = dummies[name]; n = 1; if plays~hasIndex(name) then n = plays[name] + 1
  plays[name] = n
  if d[1] == "THROW" then self~throwNew(d[2][1], d[2][2])
  if d[2]~items = 0 then return .OcV~new("void", .nil)
  v = d[2][min(n, d[2]~items)]
  select
    when ret == "void" then return .OcV~new("void", .nil)
    when v == .nil then return .OcV~new("@", .nil)
    when v~isA(.OcV) then return v
    when self~objectType(ret) & ret \== "" then do
      if v~datatype("N") & ret \== "@NSString" then do; t = "int"; if \v~datatype("W") then t = "double"; return .OcV~new("@NSNumber", self~newNumber(.OcV~new(t, v))); end
      return .OcV~new("@NSString", self~fresh(self~newString(v)))
    end
    when ret == "cstr" | \v~datatype("N") then return .OcV~new("cstr", v)
    when ret == "" then do; t = "int"; if \v~datatype("W") then t = "double"; return .OcV~new(t, v); end
    otherwise return .OcV~new(ret, v)
  end
/* a fault as it is written down: ALLOC n; THROW step; DUMMY name value ..;
   DUMMYTHROW name exception reason; ANSWER name k value; RAISE name k
   exception reason. The last two are for the k-th call of that name alone */
::method fault unguarded
  expose faults
  use strict arg f
  if \var("faults") then faults = .array~new
  select case f[1]
    when "ALLOC" then self~failAlloc = f[2]
    when "THROW" then self~throwAt = f[2]
    when "DUMMY" then do
      a = .array~of(f[2]); do x over f~section(3); if x == "nil" then a~append(.nil); else a~append(x~substr(2)); end
      self~sendWith("dummy", a)
    end
    when "DUMMYTHROW" then self~dummyThrows(f[2], f[3], f[4])
    when "ANSWER", "RAISE" then do
      if \f[3]~datatype("W") | f~items \= 4 + (f[1] == "RAISE") then raise syntax 88.900 array("a fault like" f~toString("L", " "))
      faults~append(f)
    end
    otherwise raise syntax 88.900 array("no fault is called" f[1])
  end
::method failCall unguarded
  use strict arg name, k, value = "nil"
  self~fault(.array~of("ANSWER", name, k, value))
::method raiseCall unguarded
  use strict arg name, k, exception, reason = "put in"
  self~fault(.array~of("RAISE", name, k, exception, reason))
::method openFaults unguarded
  expose counts
  counts = .directory~new
::method callsWatched unguarded
  expose faults
  if self~keepCalls then return .true
  return var("faults")
/* call by call: .nil when it is to go on as it is. may: what it may answer
   when it fails, "" for a call that is not known to fail */
::method watched unguarded
  expose faults counts
  use strict arg name, ret, args, may
  k = 1; if counts~hasIndex(name) then k = counts[name] + 1
  counts[name] = k
  if self~keepCalls & may \== "" then self~event("CALL", name, k, may)
  if \var("faults") then return .nil
  do f over faults
    if f[2] \== name | f[3] \= k then iterate
    if f[1] == "RAISE" then self~throwNew(f[4], f[5])
    x = f[4]
    if name~right(7) == "error:]" & (x == "nil" | x == "NO") then do          /* it says why, as Cocoa does */
      p = args~lastItem
      if p~v \== .nil then do
        e = self~xc_nserror_errorWithDomain_code_userInfo_(self~builtin("NSError"), .array~of(.OcV~new("@NSString", self~fresh(self~newString("InjectedFault"))), .OcV~new("long", 1), .OcV~new("@", .nil)))
        self~store(self~pointed(p), e)
      end
    end
    select
      when ret == "void" then return .OcV~new("void", .nil)
      when ret \== "" then return self~handValue(.array~of(self~steps, "", "the answer of" name, x), ret, x)
      when x == "nil" | x == "NULL" then return .OcV~new("@", .nil)
      when x == "YES" | x == "NO" then return .OcV~new("bool", x == "YES")
      when x~datatype("W") then return .OcV~new("long", x + 0)
      when x~datatype("N") then return .OcV~new("double", .OcFloat~round(x, 53))
      when x~left(1) == "@" then return self~handValue(.array~of(self~steps, "", "the answer of" name, x), "@NSString", x)
      otherwise return self~handValue(.array~of(self~steps, "", "the answer of" name, x), "cstr", x)
    end
  end
  return .nil
/* all faults, written down */
::method faultsAsked unguarded
  expose faults dummies
  a = .array~new
  if self~failAlloc \= 0 then a~append(.array~of("ALLOC", self~failAlloc))
  if self~throwAt \= 0 then a~append(.array~of("THROW", self~throwAt))
  if var("dummies") then do n over dummies~allIndexes~sort
    d = dummies[n]
    if d[1] == "THROW" then do; a~append(.array~of("DUMMYTHROW", n, d[2][1], d[2][2])); iterate; end
    x = .array~of("DUMMY", n); do v over d[2]; if v == .nil then x~append("nil"); else x~append("=" || v~string); end
    a~append(x)
  end
  if var("faults") then a~appendAll(faults)
  return a
::method unwritable unguarded                    /* a dummy that answers something made in Rexx */
  expose dummies
  if \var("dummies") then return .false
  do d over dummies~allItems; if d[1] \== "THROW" then do v over d[2]; if v~isA(.OcV) then return .true; end; end
  return .false
::method allocFails unguarded
  expose allocs
  allocs = allocs + 1; if self~keepCalls then self~event("CALL", "alloc", allocs, "nil")
  return allocs = self~failAlloc

::method moreConstant unguarded
  use strict arg w
  if wordpos(w, "NSKeyValueChangeNewKey NSKeyValueChangeOldKey NSKeyValueChangeKindKey") > 0 then do
    s = "new"; if w == "NSKeyValueChangeOldKey" then s = "old"; if w == "NSKeyValueChangeKindKey" then s = "kind"
    o = self~newString(s); self~forGood(o); return .OcV~new("@NSString", o)
  end
  if w == "objc_msgSend" then return .OcV~new("!@", .OcFn~new("SEND", .nil)); if w == "objc_msgSendSuper" then return .OcV~new("!@", .OcFn~new("SENDSUPER", .nil))
  p = (" "self~moreSizes" ")~pos(" "w"=")
  if p = 0 then return .nil
  v = self~moreSizes~substr(p + w~length + 1)~word(1); t = "int"
  if v > 4294967295 then t = "ulong"
  else if v > 2147483647 then t = "uint"
  if w~startsWith("NSEC") then t = "ulong"
  return .OcV~new(t, v)

::method cFunction unguarded
  use strict arg w
  if wordpos(w, self~moreNames) > 0 then return .true
  return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  if self~callsWatched then do
    may = ""; if wordpos(w, "NSClassFromString objc_getClass objc_getAssociatedObject class_getInstanceMethod class_getClassMethod") > 0 then may = "nil"
    if wordpos(w, "dispatch_group_wait dispatch_semaphore_wait") > 0 then may = 1
    x = self~watched(w, "", .array~new, may)
    if x \== .nil then do; do y over nodes; self~eval(y); end; return x; end
  end
  if wordpos(w, self~moreNames) = 0 then return self~callC:super(w, nodes)
  a = .array~new
  do x over nodes; a~append(self~eval(x)); end
  signal on nomethod
  if \self~keepJournal then return self~sendWith("f_" || w, .array~of(a))
  do x over a; self~markTouched(x~v); end
  v = self~sendWith("f_" || w, .array~of(a))
  do x over a; self~markTouched(x~v); end
  return v
nomethod: self~refuse("UNSUPPORTED", w)

::method void private unguarded
  return .OcV~new("void", .nil)
::method truthOf private unguarded
  use strict arg b
  return .OcV~new("bool", b)
::method classArg private unguarded
  use strict arg a
  if a~v == .nil then self~refuse("NULL_POINTER", "a runtime function is given no class")
  if \a~v~isA(.OcClass) then self~refuse("TYPE", "a runtime function wants a class and is given" self~words(a~t))
  return a~v

/* ---- the Objective-C runtime ---- */
/* a Method: class, table, selector */
::method lookupOne private unguarded                       /* a class method, of this class alone */
  use strict arg c, sel
  if c~cmeth~hasIndex(sel) then return .OcMethodRef~new(c, c~cmeth, sel)
  if c~builtin then if self~native(c~name, sel, .true) then do
    m = .OcDef~new(sel, "native", self~nativeAnswer(sel), .array~new, .nil, 0); m~cls = c~name; m~prop = .true
    return .OcMethodRef~new(c, c~cmeth, sel, m)
  end
  return .nil
::method lookup private unguarded
  use strict arg c, sel, ofClass
  do while c \== .nil
    if c~isA(.OcMeta) then do; m = self~lookupOne(c~of, sel); if m \== .nil then return m; c = c~up; iterate; end
    t = c~imeth; if ofClass then t = c~cmeth
    if t~hasIndex(sel) then return .OcMethodRef~new(c, t, sel)
    if c~builtin then if self~native(c~name, sel, ofClass) then do
      m = .OcDef~new(sel, "native", self~nativeAnswer(sel), .array~new, .nil, 0); m~cls = c~name; m~prop = ofClass
      return .OcMethodRef~new(c, t, sel, m)
    end
    c = c~up
  end
  return .nil
::method implOf private unguarded
  use strict arg m
  if m[2]~hasIndex(m[3]) then return m[2][m[3]]
  return m[4]
::method f_class_getInstanceMethod private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("M", .nil)
  return .OcV~new("M", self~lookup(self~classArg(a[1]), a[2]~v, .false))
::method f_class_getClassMethod private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("M", .nil)
  return .OcV~new("M", self~lookup(self~classArg(a[1]), a[2]~v, .true))
::method f_method_exchangeImplementations private unguarded
  use strict arg a
  if self~isNull(a[1]) | self~isNull(a[2]) then do; self~note("SWIZZLED_NOTHING", "method_exchangeImplementations is given a Method that is NULL: nothing is exchanged"); return self~void; end
  x = self~implOf(a[1]~v); y = self~implOf(a[2]~v)
  a[1]~v[2][a[1]~v[3]] = y; a[2]~v[2][a[2]~v[3]] = x
  do m over .array~of(a[1]~v, a[2]~v)
    if m[1]~builtin then self~note("SWIZZLED_FOUNDATION", m[1]~name m[3] "now means something else in the whole program")
  end
  return self~void
::method f_method_getName private unguarded
  use strict arg a
  if a[1]~v == .nil then return .OcV~new(":", .nil)
  return .OcV~new(":", a[1]~v[3])
::method impOf private unguarded
  use strict arg m
  if m == .nil then return .nil
  d = self~implOf(m)
  if d~kind == "imp" then return d~body
  return .OcFn~new("METHOD", d, m[1])
::method f_method_getImplementation private unguarded
  use strict arg a
  return .OcV~new("!@", self~impOf(a[1]~v))
::method f_class_getMethodImplementation private unguarded
  use strict arg a
  return .OcV~new("!@", self~impOf(self~lookup(self~classArg(a[1]), a[2]~v, .false)))
::method defFrom private unguarded                      /* an IMP as an entry of a class */
  use strict arg imp, sel, line
  if imp == .nil then self~refuse("NULL_POINTER", "a method is given no implementation")
  if imp~kind == "METHOD" then return imp~def
  ret = "@"; if imp~kind == "FUNCTION" then ret = imp~def~ret
  return .OcDef~new(sel, "imp", ret, .array~new, imp, line)
::method f_method_setImplementation private unguarded
  use strict arg a
  m = a[1]~v; if m == .nil then return .OcV~new("!@", .nil)
  old = self~impOf(m)
  m[2][m[3]] = self~defFrom(self~convert(a[2], "!@"), m[3], self~underLine)
  return .OcV~new("!@", old)
::method f_class_addMethod private unguarded
  use strict arg a
  c = self~classArg(a[1]); s = a[2]~v
  if c~imeth~hasIndex(s) then return self~truthOf(.false)
  c~islots~insert(.array~of(c~imeth, s), .nil); c~imeth[s] = self~defFrom(self~convert(a[3], "!@"), s, self~underLine)
  return self~truthOf(.true)
::method f_class_replaceMethod private unguarded
  use strict arg a
  c = self~classArg(a[1]); s = a[2]~v; old = .nil
  if c~imeth~hasIndex(s) then old = self~impOf(.OcMethodRef~new(c, c~imeth, s)); else c~islots~insert(.array~of(c~imeth, s), .nil)
  c~imeth[s] = self~defFrom(self~convert(a[3], "!@"), s, self~underLine)
  return .OcV~new("!@", old)
::method f_imp_implementationWithBlock private unguarded
  expose impBlocks
  use strict arg a
  self~keep(a[1]~v); impBlocks~append(a[1]~v)
  return .OcV~new("!@", .OcFn~new("BLOCK", a[1]~v))
::method f_class_getName private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("cstr", "nil")
  return .OcV~new("cstr", self~classArg(a[1])~name)
::method f_class_getSuperclass private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("#", .nil)
  return .OcV~new("#", self~classArg(a[1])~up)
::method f_class_respondsToSelector private unguarded
  use strict arg a
  if self~isNull(a[1]) | a[2]~v == .nil then return self~truthOf(.false)
  return self~truthOf(self~lookup(self~classArg(a[1]), a[2]~v, .false) \== .nil)
::method f_object_getClass private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("#", .nil)
  if a[1]~v~isA(.OcClass) then return .OcV~new("#", .OcMeta~make(a[1]~v))
  return .OcV~new("#", a[1]~v~cls)
::method f_object_getClassName private unguarded
  use strict arg a
  return .OcV~new("cstr", self~shownName(a[1]~v))
::method f_objc_getClass private unguarded
  use strict arg a
  return .OcV~new("#", self~classKnown(self~cText(a[1]~v)))
::method f_sel_getName private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("cstr", "<null selector>")
  return .OcV~new("cstr", a[1]~v)
::method f_sel_registerName private unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new(":", .nil)
  return .OcV~new(":", self~cText(a[1]~v))
::method f_sel_isEqual private unguarded
  use strict arg a
  return self~truthOf(a[1]~v == a[2]~v)

::method tieKey private unguarded
  use strict arg k
  if k~isA(.OcPtr) then return k~cells[k~at]
  return k
::method f_objc_setAssociatedObject private unguarded
  use strict arg a
  o = a[1]~v; if o == .nil then return self~void
  if o~tied == .nil then o~tied = .OcTied~new
  k = self~tieKey(a[2]~v); x = self~convert(a[3], "@"); how = a[4]~v; kept = how \= 0
  old = .nil; if o~tied~hasIndex(k) then old = o~tied[k]
  if x \== .nil then do
    if how // 256 = 3 then x = self~copyOf(x)
    if kept then do; if how // 256 \= 3 | self~arc then self~keep(x); end
    else self~note("ASSOCIATED_UNKEPT", "OBJC_ASSOCIATION_ASSIGN keeps nothing and is not cleared when the object goes")
    o~tied[k] = .array~of(x, kept)
  end
  else o~tied~remove(k)
  self~markTouched(o); if old \== .nil then if old[2] then self~drop(old[1])
  return self~void
::method f_objc_getAssociatedObject private unguarded
  use strict arg a
  o = a[1]~v; if o == .nil then return .OcV~new("@", .nil)
  if o~tied == .nil then return .OcV~new("@", .nil)
  k = self~tieKey(a[2]~v); if \o~tied~hasIndex(k) then return .OcV~new("@", .nil)
  self~living(o~tied[k][1])
  return .OcV~new("@", o~tied[k][1])
::method f_objc_removeAssociatedObjects private unguarded
  use strict arg a
  o = a[1]~v; if o == .nil then return self~void
  t = o~tied; o~tied = .nil
  if t \== .nil then do x over t~allItems; if x[2] then self~drop(x[1]); end
  return self~void

/* ---- C text ---- */
::method putText private unguarded
  use strict arg p, s, room = 1000000000
  q = self~convert(p, "^char")
  if q == .nil then self~refuse("NULL_POINTER", "text is written to NULL")
  if q~cells[q~at]~const then self~refuse("CONST", "a string literal is written to")
  if s~length + 1 > room then s = s~left(max(room - 1, 0))
  if room < 1 then return
  if q~at + s~length > q~cells~items then self~refuse("OUT_OF_BOUNDS", s~length + 1 "characters, the zero among them, are written to" q~cells[1]~name || ", which has room for" q~cells~items - q~at + 1)
  do i = 1 to s~length; self~store(q~cells[q~at + i - 1], .OcV~new("int", s~subchar(i)~c2d)); end
  self~store(q~cells[q~at + s~length], .OcV~new("int", 0))
::method txt private unguarded
  use strict arg x
  v = self~cText(self~convert(x, "cstr"))
  if v == .nil then self~refuse("NULL_POINTER", "a NULL string is read")
  return v
::method f_strcpy private unguarded
  use strict arg a
  self~putText(a[1], self~txt(a[2])); return a[1]
::method f_strcat private unguarded
  use strict arg a
  self~putText(a[1], self~txt(a[1]) || self~txt(a[2])); return a[1]
::method f_strncmp private unguarded
  use strict arg a
  n = a[3]~v; return .OcV~new("int", self~txt(a[1])~left(n, "00"x)~compareTo(self~txt(a[2])~left(n, "00"x)))
::method f_strchr private unguarded
  use strict arg a
  p = (self~txt(a[1]) || "00"x)~pos(self~wrap(a[2]~v, "uchar")~d2c(1)); if p = 0 then return .OcV~new("cstr", .nil)
  return self~arith("+", .OcV~new("cstr", self~convert(a[1], "cstr")), .OcV~new("long", p - 1))
::method f_atoi private unguarded
  use strict arg a
  v = self~toNumber(a~section(1, 1), "long", 10)~v; w = self~wrap(v, "int")
  if w \= v then self~note("ATOI_CUT", "atoi of a number too big for an int: C does not say what happens; Apple's library cuts it, as here")
  return .OcV~new("int", w)
::method f_toupper private unguarded
  use strict arg a
  v = a[1]~v; if v >= 97 & v <= 122 then v = v - 32
  return .OcV~new("int", v)
::method f_tolower private unguarded
  use strict arg a
  v = a[1]~v; if v >= 65 & v <= 90 then v = v + 32
  return .OcV~new("int", v)
::method f_isdigit private unguarded
  use strict arg a
  return .OcV~new("int", a[1]~v >= 48 & a[1]~v <= 57)
::method f_isalpha private unguarded
  use strict arg a
  v = a[1]~v; return .OcV~new("int", (v >= 65 & v <= 90) | (v >= 97 & v <= 122))
::method f_isspace private unguarded
  use strict arg a
  v = a[1]~v; return .OcV~new("int", v = 32 | (v >= 9 & v <= 13))
::method f_snprintf private unguarded
  use strict arg a
  s = self~format(self~txt(a[3]), a, 4); self~putText(a[1], s, a[2]~v); return .OcV~new("int", s~length)
::method f_sprintf private unguarded
  use strict arg a
  s = self~format(self~txt(a[2]), a, 3); self~putText(a[1], s); return .OcV~new("int", s~length)
::method f_memset private unguarded
  use strict arg a
  p = a[1]~v; if \p~isA(.OcPtr) then self~refuse("NULL_POINTER", "memset without memory")
  l = .array~new; left = self~convert(a[3], "ulong"); k = p~at; x = self~wrap(a[2]~v, "uchar"); b1 = self~wrap(a[2]~v, "char")
  do while left > 0
    if k > p~cells~items then self~refuse("OUT_OF_BOUNDS", "memset past the end of" p~cells[p~at]~name)
    do c over self~leaves(p~cells[k]) while left > 0; w = self~evSize(c~t); left = left - w; l~append(c); end; k = k + 1
  end
  if left < 0 then self~refuse("UNSUPPORTED", "memset of part of an element")
  do c over l
    select
      when x = 0 then do; self~zero(c); if \self~number(c~t) then do; self~touch(c, .true); iterate; end; end
      when self~evSize(c~t) = 1 & self~whole(c~t) then nop
      when x = 255 & self~whole(c~t) then b1 = -1
      otherwise self~refuse("UNSUPPORTED", "memset of" self~words(c~t) "to anything but 0")
    end
    self~store(c, .OcV~new("int", b1))
  end
  return a[1]
::method f_sleep private unguarded
  use strict arg a
  self~slept; return .OcV~new("int", 0)
::method f_usleep private unguarded
  use strict arg a
  self~slept; return .OcV~new("int", 0)

/* ---- key-value observing ---- */
::method keyOf private unguarded
  use strict arg sel
  if \sel~startsWith("set") | sel~length < 5 | sel~right(1) \== ":" | sel~countStr(":") \= 1 then return ""
  return sel~substr(4, 1)~lower || sel~substr(5, sel~length - 5)
::method watching private unguarded                      /* the watchers a change of key concerns */
  use strict arg o, key
  r = .array~new
  if o~watchers == .nil then return r
  do w over o~watchers
    if w[2] == key then do; r~append(w); iterate; end
    if w[2]~pos(".") = 0 then if self~affecting(o~cls, w[2])~hasIndex(key) then r~append(w)
  end
  return r
/* every key that a key depends on, through others too: what the class says, asked once */
::method affecting private unguarded
  expose depends
  use strict arg c, k
  if \var("depends") then depends = .directory~new; if depends~hasIndex(c~name k) then return depends[c~name k]
  all = .set~new; todo = .array~of(k); done = .set~new; s2 = "keyPathsForValuesAffectingValueForKey:"; every = self~lookupOwn(c, s2)
  do while todo~items > 0
    q = todo~delete(1); if done~hasIndex(q) | q~pos(".") > 0 then iterate; done~put(q); s = "keyPathsForValuesAffecting" || q~left(1)~upper || q~substr(2); a = .nil
    if every then a = self~send(.OcV~new("#", c), s2, .array~of(self~ns(q)))~v; else if self~lookupOwn(c, s) then a = self~send(.OcV~new("#", c), s, .array~new)~v
    if a \== .nil then do x over a~data~keys; p = self~plain(x); all~put(p); todo~append(p); end
  end
  all~remove(k); depends[c~name k] = all; return all
::method lookupOwn private unguarded
  use strict arg c, s
  do while c \== .nil; if c~cmeth~hasIndex(s) then return .true; c = c~up; end
  return .false
::method tells unguarded                           /* does a class tell of a key by itself? */
  use strict arg c, k
  s = "automaticallyNotifiesObserversForKey:"; if self~lookupOwn(c, s) then return self~truth(self~send(.OcV~new("#", c), s, .array~of(self~ns(k))))
  s = "automaticallyNotifiesObserversOf" || k~left(1)~upper || k~substr(2); if self~lookupOwn(c, s) then return self~truth(self~send(.OcV~new("#", c), s, .array~new))
  return .true
::method watchedSetter unguarded
  use strict arg o, sel
  k = self~keyOf(sel); if k == "" then return ""
  if self~watching(o, k)~items = 0 then return ""; if \self~tells(o~cls, k) then return ""
  return k
::method toldSetter unguarded
  use strict arg r, c, m, args, sel
  k = self~keyOf(sel); o = r~v
  self~willChange(o, k)
  v = self~sendUser(r, c, m, args, sel, "-")
  self~didChange(o, k)
  return v
::method valueOf private unguarded
  use strict arg o, key
  how = "valueForKey:"; if key~pos(".") > 0 then how = "valueForKeyPath:"; v = self~send(.OcV~new("@", o), how, .array~of(.OcV~new("@NSString", self~fresh(self~newString(key)))))
  if v~v == .nil then return self~xc_nsnull_null(.nil, .nil)~v
  return v~v
::method willChange unguarded
  expose changes telling
  use strict arg o, key, kind = 1, spots = .nil
  if o~watchers == .nil then return
  if changes~items > 0 then do e over changes; if e[1] == o & e[2] == key then do; self~note("CHANGE_NESTED", "a change of" key "inside another change of it, which is told twice here; systems differ in this"); leave; end; end
  l = .array~new
  do w over self~watching(o, key)
    was = kind; if kind > 1 then if \self~asWhole(w, key) then was = 1                  /* an operator has a new value, whatever its list went through */
    old = .nil; if w[3] % 2 // 2 = 1 then do; if w~hasIndex(6) then old = self~valueOf(w[6], w[5]~data~string); else if was = 1 & kind > 1 then old = self~valueOf(o, w[2]); else if kind = 3 | kind = 4 then old = self~valueAt(o, w[2], spots); else if kind = 1 then old = self~valueOf(o, w[2]); if old \== .nil then self~keep(old); end
    if w[3] % 8 // 2 = 1 then do; if was = 1 then telling = .array~of(1, .nil, .true); else telling = .array~of(kind, spots, .true); self~tellWatcher(o, w, old); end
    l~append(.array~of(w, old))
  end
  if spots \== .nil then self~keep(spots); changes~append(.array~of(o, key, l, kind, spots))
::method asWhole private unguarded                       /* the list itself is watched, not what depends on it */
  use strict arg w, key
  p = w[5]~data~string; return p == key | p~right(key~length + 1) == "." || key
::method didChange unguarded
  expose changes telling
  use strict arg o, key
  if o~watchers == .nil then return
  do i = changes~items to 1 by -1
    e = changes[i]; if e[1] \== o | e[2] \== key then iterate
    changes~delete(i)
    do x over e[3]
      if e[4] > 1 then if self~asWhole(x[1], key) then telling = .array~of(e[4], e[5], .false)
      if self~stillWatched(o, x[1]) then self~tellWatcher(o, x[1], x[2])
      if x[2] \== .nil then self~drop(x[2])
    end
    if e[5] \== .nil then self~drop(e[5])
    return
  end
  self~note("DIDCHANGE_ALONE", "didChangeValueForKey: without willChangeValueForKey: before it")
::method valueAt private unguarded                  /* the objects of an array at some places */
  use strict arg o, key, spots
  if self~kindOf(spots, "NSSet") then return spots                    /* a change of a set: its members */
  v = self~valueOf(o, key); if \v~isA(.OcObject) then return v
  return self~send(.OcV~new("@", v), "objectsAtIndexes:", .array~of(.OcV~new("@", spots)))~v
::method tellWatcher private unguarded
  expose telling
  use strict arg o, w, old
  kind = 1; spots = .nil; prior = .false; if var("telling") then if telling \== .nil then do; kind = telling[1]; spots = telling[2]; prior = telling[3]; telling = .nil; end
  if w[1]~isA(.OcObject) then if w[1]~dead then self~refuse("USE_AFTER_FREE", "the observer of" w[2] || "," self~article(w[1]~cls~name) "made on line" w[1]~line || ", was freed without removeObserver:forKeyPath: and is told now")
  d = self~create("NSDictionary"); d~data = .OcTable~new(self); self~fresh(d)
  self~tablePut(d, self~strObj("kind"), self~numberOf("ulong", kind)~v)
  if prior then self~tablePut(d, self~strObj("notificationIsPrior"), self~numberOf("bool", 1)~v)
  if spots \== .nil then if \self~kindOf(spots, "NSSet") then self~tablePut(d, self~strObj("indexes"), spots)
  if w[3] // 2 = 1 & \prior & kind \= 3 then do; if kind = 1 then v = self~valueOf(o, w[2]); else v = self~valueAt(o, w[2], spots); self~tablePut(d, self~strObj("new"), v); end
  if old \== .nil then self~tablePut(d, self~strObj("old"), old)
  w1 = w[1]; self~keep(w1)                             /* it lives until it has been told */
  self~send(.OcV~new("@", w1), "observeValueForKeyPath:ofObject:change:context:", .array~of(.OcV~new("@", w[5]), .OcV~new("@", o), .OcV~new("@", d), .OcV~new("^void", w[4])))
  self~drop(w1)
::method strObj private unguarded
  use strict arg s
  return self~fresh(self~newString(s))
::method xi_nsobject_addObserver_forKeyPath_options_context_ unguarded
  use strict arg o, args
  k = self~text(args[2]~v); if k~pos(".") > 0 then self~refuse("NOT_HERE", "observing the key path" k "with a dot in it")
  if o~watchers == .nil then o~watchers = .array~new
  if self~isText(o) | self~kindOf(o, "NSArray") | self~kindOf(o, "NSSet") then self~throwNew("NSInvalidArgumentException", "[" || self~shownName(o) "addObserver:forKeyPath:options:context:] is not supported. Key path:" k)
  p = self~newString(k); self~forGood(p)
  w = .array~of(args[1]~v, k, args[3]~v, args[4]~v, p); o~watchers~append(w); self~hookOn(o, w)
  if args[3]~v % 4 // 2 = 1 then self~tellWatcher(o, w, .nil)
  return self~void
::method unwatch private unguarded
  use strict arg o, args, context
  k = self~text(args[2]~v)
  if o~watchers \== .nil then do i = o~watchers~items to 1 by -1
    w = o~watchers[i]
    if w[1] == args[1]~v & w[2] == k & \w~hasIndex(6) then do; o~watchers~delete(i); self~unhook(o, w); return self~void; end
  end
  self~throwNew("NSRangeException", "Cannot remove an observer <" || self~shownName(args[1]~v) || "> for the key path """ || k || """ from <" || o~cls~name || "> because it is not registered as an observer.")
::method xi_nsobject_removeObserver_forKeyPath_ unguarded
  use strict arg o, args
  return self~unwatch(o, args, .nil)
::method xi_nsobject_removeObserver_forKeyPath_context_ unguarded
  use strict arg o, args
  return self~unwatch(o, args, args[3]~v)
::method xi_nsobject_willChangeValueForKey_ unguarded
  use strict arg o, args
  self~willChange(o, self~text(args[1]~v)); return self~void
::method xi_nsobject_didChangeValueForKey_ unguarded
  use strict arg o, args
  self~didChange(o, self~text(args[1]~v)); if self~kindOf(o, "NSOperation") then self~opTells(o, self~text(args[1]~v)); return self~void
::method xi_nsobject_observeValueForKeyPath_ofObject_change_context_ unguarded
  use strict arg o, args
  self~throwNew("NSInternalInconsistencyException", "<" || o~cls~name || ">: An -observeValueForKeyPath:ofObject:change:context: message was received but not handled. Key path:" self~plain(args[1]~v))

/* ---- notifications ---- */
::method xc_nsnotificationcenter_defaultCenter unguarded
  expose center
  use strict arg c, args
  if center == .nil then do; center = self~create("NSNotificationCenter"); self~forGood(center); end
  return .OcV~new("@NSNotificationCenter", center)
::method xi_nsnotificationcenter_addObserver_selector_name_object_ unguarded
  expose centerList
  use strict arg o, args
  n = args[3]~v; if n \== .nil then self~keep(n)
  centerList~append(.array~of(args[1]~v, args[2]~v, n, args[4]~v, self~underLine)); return self~void
::method xi_nsnotificationcenter_addObserverForName_object_queue_usingBlock_ unguarded
  expose centerList
  use strict arg o, args
  t = self~create("NSObject"); b = self~copyOf(args[4]~v); if self~arc then self~keep(b)
  n = args[1]~v; if n \== .nil then self~keep(n)
  centerList~append(.array~of(t, b, n, args[2]~v, self~underLine, args[3]~v))
  self~keep(t); self~later(t)
  return .OcV~new("@", t)
::method note2 private unguarded
  use strict arg name, object, info
  o = self~create("NSNotification"); d = .directory~new; o~data = d; self~fresh(o)
  if name \== .nil then do; self~keep(name); d["name"] = name; end
  if object \== .nil then do; self~keep(object); d["object"] = object; end
  if info \== .nil then do; self~keep(info); d["userInfo"] = info; end
  return .OcV~new("@NSNotification", o)
::method xc_nsnotification_notificationWithName_object_ unguarded
  use strict arg c, args
  return self~note2(args[1]~v, args[2]~v, .nil)
::method xc_nsnotification_notificationWithName_object_userInfo_ unguarded
  use strict arg c, args
  return self~note2(args[1]~v, args[2]~v, args[3]~v)
::method part private unguarded
  use strict arg o, k, t
  if o~data~hasIndex(k) then return .OcV~new(t, o~data[k])
  return .OcV~new(t, .nil)
::method xi_nsnotification_name unguarded
  use strict arg o, args
  return self~part(o, "name", "@NSString")
::method xi_nsnotification_object unguarded
  use strict arg o, args
  return self~part(o, "object", "@")
::method xi_nsnotification_userInfo unguarded
  use strict arg o, args
  return self~part(o, "userInfo", "@NSDictionary")
::method toldOn private unguarded                         /* the block of an observer, on its queue; who posts waits for it */
  expose mainQ cur
  use strict arg o, b, n
  q = .nil; if o \== .nil then q = o~data["q"]
  if q == .nil then do; self~callBlock(b, .array~of(n)); return; end
  if cur~queue == q | (q == mainQ & cur~id = 1) | (q~serial & q~busy & q \== mainQ) then do; self~callBlock(b, .array~of(n)); return; end
  w = self~work("tell", b, n~v); if q == mainQ then do; self~f_dispatch_sync(.array~of(.OcV~new("@", q), .OcV~new("@", w))); return; end
  self~submit(q, w, .nil); self~emptyQueue(q)
::method xi_nsnotificationcenter_postNotification_ unguarded
  expose centerList
  use strict arg o, args
  n = args[1]~v; name = self~plain(self~part(n, "name", "@")~v); from = self~part(n, "object", "@")~v
  do e over centerList~copy
    if \centerList~hasItem(e) then iterate
    if e[3] \== .nil then if self~plain(e[3]) \== name then iterate
    if e[4] \== .nil & e[4] \== from then iterate
    if e[2]~isA(.OcObject) then do; self~toldOn(e[6], e[2], args[1]); iterate; end
    if e[1]~isA(.OcObject) then if e[1]~dead then do
      self~note("OBSERVER_GONE", "the observer added on line" e[5] "is freed and was never removed: here and on newer systems it is passed over, on older ones the program crashes"); iterate
    end
    a = .array~new; if e[2]~countStr(":") = 1 then a~append(args[1])
    self~send(.OcV~new("@", e[1]), e[2], a)
  end
  return self~void
::method xi_nsnotificationcenter_postNotificationName_object_ unguarded
  use strict arg o, args
  return self~xi_nsnotificationcenter_postNotification_(o, .array~of(self~note2(args[1]~v, args[2]~v, .nil)))
::method xi_nsnotificationcenter_postNotificationName_object_userInfo_ unguarded
  use strict arg o, args
  n = self~note2(args[1]~v, args[2]~v, args[3]~v); self~xi_nsnotificationcenter_postNotification_(o, .array~of(n)); self~fromPool(n~v); return self~void
::method unlisten private unguarded
  expose centerList
  use strict arg who, name = .nil, object = .nil
  do i = centerList~items to 1 by -1
    e = centerList[i]; if e[1] \== who then iterate
    if name \== .nil then do; if e[3] == .nil then iterate; if self~plain(e[3]) \== name then iterate; end
    if object \== .nil & e[4] \== object then iterate
    centerList~delete(i)
    if e[3] \== .nil then self~drop(e[3])
    if e[2]~isA(.OcObject) then do; self~drop(e[2]); self~drop(e[1]); end
  end
  return self~void
::method xi_nsnotificationcenter_removeObserver_ unguarded
  use strict arg o, args
  return self~unlisten(args[1]~v)
::method xi_nsnotificationcenter_removeObserver_name_object_ unguarded
  use strict arg o, args
  n = args[2]~v; if n \== .nil then n = self~plain(n)
  return self~unlisten(args[1]~v, n, args[3]~v)

/* ---- who has seen whose work ---- */
::method join private unguarded
  use strict arg into, other
  do i over other~allIndexes
    if \into~hasIndex(i) then into[i] = other[i]
    else if other[i] > into[i] then into[i] = other[i]
  end
::method queueOpens unguarded                                  /* a queue is let run: what waits in it comes after this */
  expose pending cur
  use strict arg q
  do t over pending
    x = t~queue; do while x \== .nil; if x == q then do; self~join(t~clock, cur~clock); leave; end; x = x~target; end
  end
  self~tickOn
::method tickOn private unguarded
  expose cur
  cur~clock[cur~id] = cur~clock[cur~id] + 1
::method quiet unguarded
  expose hush
  use strict arg b
  hush = b
::method touch unguarded
  expose threads cur hush
  use strict arg c, write
  if \threads | hush then return
  self~meet(c, write, c~name)
::method meet private unguarded
  expose cur
  use strict arg c, write, name, more = ""
  k = cur~clock; me = cur~id; ln = self~underLine
  w = c~lastW
  if w \== .nil then if w[1] \= me then if \self~seen(k, w[1], w[2]) then self~race(name, w[3], ln, "written", write, more)
  if write then do
    if c~reads \== .nil then do i over c~reads~allIndexes
      x = c~reads[i]; if i \= me then if \self~seen(k, i, x[1]) then self~race(name, x[2], ln, "read", .true, more)
    end
    c~lastW = .array~of(me, k[me], ln); c~reads = .nil
  end
  else do
    if c~reads == .nil then c~reads = .directory~new
    c~reads[me] = .array~of(k[me], ln)
  end
::method seen private unguarded
  use strict arg k, id, n
  if \k~hasIndex(id) then return .false
  return k[id] >= n
::method race private unguarded
  use strict arg name, l1, l2, did, write, more
  now = "read"; if write then now = "written"
  self~note("DATA_RACE", name "is" did "on line" l1 "and" now "here, and nothing puts the two in order" || more, l2)
::method touchObject unguarded
  expose threads
  use strict arg o, write
  if \threads then return
  if \o~isA(.OcObject) then return
  if o~cls~name~pos("Mutable") = 0 then return
  if o~guard == .nil then o~guard = .OcCell~new("int", "guard")
  self~meet(o~guard, write, "the contents of the" o~cls~name "made on line" o~line, ": Foundation's mutable collections are not safe to share")
/* a += 1 on an atomic property: two steps, each atomic, not one */
::method together unguarded
  expose threads
  use strict arg p
  if \threads then return
  if p~isA(.OcCell) then return
  if p[2] \== "property" then return
  o = p[1]~v; if \o~isA(.OcObject) then return
  c = o~cls
  do while c \== .nil
    if c~props~hasIndex(p[3]) then do
      q = c~props[p[3]]; if \q["atomic"] | \q~hasIndex("ivar") then return
      if \o~ivars~hasIndex(q["ivar"]) then return
      self~meet(o~ivars[q["ivar"]], .true, "the property" p[3], ": atomic covers the read and the write, not the step between them")
      return
    end
    c = c~up
  end

/* ---- GCD ---- */
::method dispatchObject private unguarded
  use strict arg cls, q
  o = self~create(cls); o~data = q
  if self~arc then self~later(o)
  return .OcV~new("@", o)
::method queueArg private unguarded
  use strict arg x, what = "a queue"
  if x~v == .nil then self~refuse("NULL_POINTER", "GCD is given NULL for" what || ": the program would crash here")
  if \x~v~isA(.OcObject) then self~refuse("TYPE", "GCD is given" self~words(x~t) "for" what)
  self~living(x~v)
  if \x~v~data~isA(.OcQueue) then self~refuse("TYPE", "GCD is given" self~article(x~v~cls~name) "for" what)
  return x~v~data
::method f_dispatch_queue_create private unguarded
  use strict arg a
  l = self~cText(self~convert(a[1], "cstr")); if l == .nil then l = "a queue without a name"
  return self~dispatchObject("OS_dispatch_queue", .OcQueue~new(l, \self~truth(a[2])))
::method f_dispatch_get_main_queue private unguarded
  expose mainQ mainObj
  use strict arg a
  new = \var("mainObj"); if \new then new = mainQ \== mainObj~data
  if new then do; mainObj = self~create("OS_dispatch_queue"); mainObj~data = mainQ; self~forGood(mainObj); end
  return .OcV~new("@", mainObj)
::method f_dispatch_get_global_queue private unguarded
  expose globalQ
  use strict arg a
  if globalQ == .nil then do; globalQ = self~create("OS_dispatch_queue"); globalQ~data = .OcQueue~new("the global queue", .false); self~forGood(globalQ); end
  return .OcV~new("@", globalQ)
::method f_dispatch_queue_get_label private unguarded
  use strict arg a
  return .OcV~new("cstr", self~queueArg(a[1])~label)
::method f_dispatch_retain private unguarded
  use strict arg a
  self~keep(a[1]~v); return self~void
::method f_dispatch_release private unguarded
  use strict arg a
  self~drop(a[1]~v); return self~void

::method queueHere unguarded                               /* the queue whose block this is */
  expose cur mainQ
  if cur~inside~items > 0 then return cur~inside~lastItem; if cur~id = 1 then return mainQ; return cur~queue
::method taskNow unguarded
  expose cur
  return cur
::method joinNow unguarded
  expose cur
  use strict arg into
  self~join(into, cur~clock); self~tickOn
::method clockHere unguarded
  expose clockNow
  return clockNow
::method dropSources unguarded
  expose pending
  do t over pending~section(1); b = t~block; if b~isA(.OcObject) then if b~data~isA(.directory) then if b~data["work"]~left(6) == "source" then do; if b~data~hasIndex("s") then b~data["s"]~v~data~remove("task"); self~withdraw(t); end; end
::method withdraw unguarded                                /* work that waits is taken back */
  expose pending
  use strict arg t
  do i = 1 to pending~items; if pending[i] == t then do; pending~delete(i); b = t~block; t~block = .nil; self~drop(b); if t~group \== .nil then self~leave(t~group); return .true; end; end; return .false
::method queueNow3 unguarded
  expose cur
  if cur~id = 1 then return .nil; return cur~queue
::method retime unguarded                                  /* a timer that waits already, for another moment */
  expose pending
  use strict arg o, at
  do t over pending; d = t~block; if d~isA(.OcObject) then do; d = d~data; if d~isA(.directory) then if d["work"] == "timer" then if d["a"] == o then t~at = max(1, at); end; end
::method takenOver unguarded
  use strict arg o, drop = .true
::method submit private unguarded
  expose threads cur pending nextTask
  use strict arg q, b, group = .nil, at = 0, barrier = .false
  if b == .nil then self~refuse("NIL_BLOCK", "GCD is given a block that is nil: the program would crash here")
  threads = .true; nextTask = nextTask + 1
  t = .OcTask~new(nextTask, cur~clock~copy, self~underLine); t~clock[nextTask] = 1
  self~tickOn
  self~keep(b); self~takenOver(b); t~block = b; t~queue = q; t~group = group; t~at = at
  if barrier then q~after~append(t)
  if group \== .nil then group~count = group~count + 1
  pending~append(t)
  return t
::method f_dispatch_async private unguarded
  use strict arg a
  self~submit(self~queueArg(a[1]), a[2]~v); return self~void
::method f_dispatch_barrier_async private unguarded
  use strict arg a
  self~submit(self~queueArg(a[1]), a[2]~v, .nil, 0, .true); return self~void
::method f_dispatch_group_async private unguarded
  use strict arg a
  self~submit(self~queueArg(a[2]), a[3]~v, self~queueArg(a[1], "a group")); return self~void
::method f_dispatch_after private unguarded
  use strict arg a
  self~submit(self~queueArg(a[2]), a[3]~v, .nil, max(a[1]~v, 1)); return self~void
::method f_dispatch_time private unguarded
  use strict arg a
  if a[1]~v > 9000000000000000000 then return a[1]
  return .OcV~new("ulong", self~wrap(a[1]~v + a[2]~v + self~clockRead + 1, "ulong"))

::method runnable private unguarded
  expose mainQ mainOpen pending
  use strict arg t
  q = t~queue
  if q == mainQ & \mainOpen then return .false
  if q~serial then return \q~busy
  /* a barrier waits for what came before it, and the rest waits for it */
  if q~after~items = 0 then return .true
  do u over pending
    if u == t then return .true
    if u~queue == q then if q~after~hasItem(t) | q~after~hasItem(u) then return .false
  end
  return .true
::method nextAt unguarded                                  /* when the next piece of work could begin: now, later, or .nil */
  expose pending clockNow
  use strict arg until
  best = .nil; do t over pending; if \self~runnable(t) then iterate; if t~at <= clockNow then return clockNow; if t~at > until then iterate; if best == .nil then best = t~at; else best = min(best, t~at); end; return best
::method anybodyListens unguarded
  expose centerList
  return centerList~items > 0
::method seenSoFar unguarded                               /* what this thread has done and seen, for others to have seen it too */
  expose cur
  c = cur~clock~copy; self~tickOn; return c
::method curNow unguarded
  expose cur
  use strict arg new = .nil
  old = cur; if new \== .nil then cur = new; return old
::method runOne private unguarded
  expose pending clockNow
  use strict arg until = (10 ** 30)
  best = .nil; at = 0; if pending~items > 0 | until < 10 ** 27 then self~clockRead
  do i = 1 to pending~items
    t = pending[i]; if \self~runnable(t) then iterate
    if t~at = 0 | t~at <= clockNow then do; best = t; at = i; leave; end
    if t~at > until then iterate
    if best == .nil then do; best = t; at = i; end
    else if t~at < best~at then do; best = t; at = i; end
  end
  if best == .nil then return .false
  if self~anyRanks then do; at = self~foremost(at); best = pending[at]; end
  pending~delete(at); if best~at > clockNow then self~clockTo(best~at)
  self~runTask(best)
  return .true
::method anyRanks unguarded                                 /* has any operation a priority? */
  return .false
::method rankOf unguarded
  use strict arg b
  return ""
::method foremost private unguarded                       /* of the operations of one queue that could start, the one of the highest priority */
  expose pending
  use strict arg at
  t = pending[at]; p = self~rankOf(t~block); if p == "" | t~at > 0 then return at
  do i = at + 1 to pending~items
    u = pending[i]; if u~queue \== t~queue | u~at > 0 then iterate; r = self~rankOf(u~block); if r == "" then iterate
    if r > p then if self~runnable(u) then do; at = i; p = r; end
  end
  return at
::method runTask private unguarded
  expose cur
  use strict arg t
  q = t~queue; saved = cur; cur = t; barrier = q~after~hasItem(t)
  above = q~target; do while above \== .nil; if above~serial then do; above~busy = .true; self~join(t~clock, above~clock); end; above = above~target; end
  if q~serial then do; q~busy = .true; self~join(t~clock, q~clock); end
  else do
    if barrier then self~join(t~clock, q~clock)
    if q~owner \== .nil then self~join(t~clock, q~owner)
  end
  mark = self~tempMark
  signal on syntax name thrownOut
  self~callBlock(t~block, .array~new)
  self~settle(mark)
  signal off syntax
  self~join(q~clock, t~clock)
  if barrier then do; q~owner = t~clock~copy; do i = q~after~items to 1 by -1; if q~after[i] == t then q~after~delete(i); end; end
  if q~serial then q~busy = .false
  above = q~target; do while above \== .nil; if above~serial then do; above~busy = .false; self~join(above~clock, t~clock); end; above = above~target; end
  if t~group \== .nil then do; self~join(t~group~clock, t~clock); self~leave(t~group); end
  b = t~block; t~block = .nil; self~drop(b)
  cur = saved
  return
thrownOut:
  self~fatal
  do; self~remember(condition("O")); raise propagate; end

/* the block is run here and now, in the name of whoever asked */
::method inline private unguarded
  expose cur
  use strict arg q, b, args = (.array~new)
  self~join(cur~clock, q~clock)
  if \q~serial & q~owner \== .nil then if q~owner~isA(.directory) then self~join(cur~clock, q~owner)
  was = q~busy; q~busy = .true; above = .array~new; x = q~target
  do while x \== .nil; if x~serial then do; above~append(.array~of(x, x~busy)); x~busy = .true; self~join(cur~clock, x~clock); end; x = x~target; end
  me = cur; me~inside~append(q); signal on syntax name out
  self~callBlock(b, args)
  signal off syntax; me~inside~delete(me~inside~items)
  q~busy = was; do x over above; x[1]~busy = x[2]; self~join(x[1]~clock, cur~clock); end
  self~join(q~clock, cur~clock); self~tickOn; if args~items = 0 then self~takenOver(b); return
out:
  me~inside~delete(me~inside~items); q~busy = was; do x over above; x[1]~busy = x[2]; end; do; self~remember(condition("O")); raise propagate; end
::method f_dispatch_sync private unguarded
  expose mainQ pending
  use strict arg a
  q = self~queueArg(a[1])
  if q~serial then do
    if q~busy then do
      if q == mainQ then self~refuse("DEADLOCK", "dispatch_sync to the main queue, and main itself is waiting or running: neither can go on")
      self~refuse("DEADLOCK", "dispatch_sync to" q~label "from work that this very queue is carrying out: the queue waits for the block and the block for the queue")
    end
    self~emptyQueue(q)
  end
  else if q~after~items > 0 then self~emptyQueue(q)
  self~inline(q, a[2]~v)
  return self~void
::method emptyQueue private unguarded
  expose pending
  use strict arg q
  do forever
    found = .false
    do i = 1 to pending~items
      t = pending[i]; if t~queue \== q | t~at > 0 then iterate
      if \self~runnable(t) then iterate
      pending~delete(i); self~runTask(t); found = .true; do while q~serial & q~busy; if \self~runOne then self~stuck("dispatch_sync waits for" q~label); end; leave
    end
    if \found then return
  end
::method f_dispatch_barrier_sync private unguarded
  use strict arg a
  q = self~queueArg(a[1]); self~emptyQueue(q); self~inline(q, a[2]~v)
  if \q~serial then q~owner = q~clock~copy
  return self~void
::method f_dispatch_apply private unguarded
  expose cur nextTask threads
  use strict arg a
  if self~isNull(a[2]) then return self~applyOn(.nil, a)
  return self~applyOn(self~queueArg(a[2]), a)
::method applyOn private unguarded
  expose cur nextTask threads
  use strict arg q, a
  threads = .true; me = cur; base = cur~clock~copy; self~tickOn; all = .directory~new
  do i = 0 to a[1]~v - 1
    nextTask = nextTask + 1; t = .OcTask~new(nextTask, base~copy, self~underLine); t~clock[nextTask] = 1
    cur = t; if q \== .nil then if q~serial then self~join(t~clock, q~clock)
    self~callBlock(a[3]~v, .array~of(.OcV~new("ulong", i)))
    self~join(all, t~clock); if q \== .nil then if q~serial then self~join(q~clock, t~clock)
  end
  cur = me; self~join(cur~clock, all)
  return self~void

::method stuck private unguarded
  expose cur
  use strict arg what
  if cur~id > 1 then self~refuse("DEADLOCK", what "that nobody left to run can end. Other work is waiting further down the stack: with real threads it might come to an end, here it cannot be told")
  self~refuse("DEADLOCK", what "that nobody left to run can end: the program would stand still for ever")
::method limitOf private unguarded
  expose clockNow
  use strict arg x
  if x~v >= 9000000000000000000 then return 10 ** 30
  return max(x~v, clockNow)
::method f_dispatch_group_create private unguarded
  use strict arg a
  return self~dispatchObject("OS_dispatch_group", .OcQueue~new("a group", .false))
::method f_dispatch_group_enter private unguarded
  use strict arg a
  g = self~queueArg(a[1], "a group"); g~count = g~count + 1; return self~void
::method f_dispatch_group_leave private unguarded
  expose cur
  use strict arg a
  g = self~queueArg(a[1], "a group"); self~join(g~clock, cur~clock); self~tickOn; self~leave(g); return self~void
::method leave private unguarded
  use strict arg g
  if g~count = 0 then self~refuse("GROUP_LEFT_TWICE", "dispatch_group_leave without a dispatch_group_enter: the program would crash here")
  g~count = g~count - 1
  if g~count = 0 then do
    l = g~after; g~after = .array~new
    do n over l; t = self~submit(n[1], n[2]); self~join(t~clock, g~clock); if n~items > 2 then self~join(t~clock, n[3]); self~drop(n[2]); end
  end
::method f_dispatch_group_notify private unguarded
  use strict arg a
  g = self~queueArg(a[1], "a group"); q = self~queueArg(a[2])
  if g~count = 0 then do; t = self~submit(q, a[3]~v); self~join(t~clock, g~clock); end
  else do; self~keep(a[3]~v); self~takenOver(a[3]~v); g~after~append(.array~of(q, a[3]~v, self~taskNow~clock~copy)); self~tickOn; end
  return self~void
::method f_dispatch_group_wait private unguarded
  expose cur
  use strict arg a
  g = self~queueArg(a[1], "a group"); u = self~limitOf(a[2])
  do while g~count > 0
    if \self~runOne(u) then do
      if u < 10 ** 30 then do; self~clockTo(u); return .OcV~new("long", 49); end
      self~stuck("dispatch_group_wait waits for" g~count "more")
    end
  end
  self~join(cur~clock, g~clock)
  return .OcV~new("long", 0)
::method f_dispatch_semaphore_create private unguarded
  use strict arg a
  if a[1]~v < 0 then return .OcV~new("@", .nil)
  return self~dispatchObject("OS_dispatch_semaphore", .OcQueue~new("a semaphore", .false, a[1]~v))
::method f_dispatch_semaphore_signal private unguarded
  expose cur
  use strict arg a
  s = self~queueArg(a[1], "a semaphore"); s~count = s~count + 1; self~join(s~clock, cur~clock); self~tickOn
  return .OcV~new("long", 0)
::method f_dispatch_semaphore_wait private unguarded
  expose cur
  use strict arg a
  s = self~queueArg(a[1], "a semaphore"); u = self~limitOf(a[2])
  do while s~count = 0
    if \self~runOne(u) then do
      if u < 10 ** 30 then do; self~clockTo(u); return .OcV~new("long", 49); end
      self~stuck("dispatch_semaphore_wait waits for a signal")
    end
  end
  s~count = s~count - 1; self~join(cur~clock, s~clock)
  return .OcV~new("long", 0)
::method runLoop private unguarded
  expose mainOpen mainQ clockNow cur halted heeds
  use strict arg until = (10 ** 30), once = .false
  if \var("halted") then halted = .false; was = halted; halted = .false; mind = heeds == .true; heeds = .false      /* only who asked for it is stopped by CFRunLoopStop */
  mine = cur~id = 1 | cur~queue == mainQ; if mine then do; self~join(mainQ~clock, cur~clock); self~tickOn; end      /* what the loop runs comes after what this thread did, and before what it does next */
  mainOpen = .true; mainQ~busy = .false; ran = .false; stopped = .false
  do while self~runOne(until); if \self~wokenIdly then ran = .true; if halted then do; halted = .false; if mind then do; stopped = .true; leave; end; end; if once & ran then leave; end
  mainOpen = .false; mainQ~busy = .true; if mine then self~join(cur~clock, mainQ~clock)
  halted = was; if stopped then do; halted = "told"; return ran; end
  if until < 10 ** 27 & \(once & ran) then self~clockTo(until)
  return ran
::method heedStop unguarded                                /* the next loop ends when it is told to */
  expose heeds
  heeds = .true
::method haltLoop unguarded
  expose halted
  halted = .true
::method wasHalted unguarded                               /* did the last one end so? asked once */
  expose halted
  r = halted == "told"; if r then halted = .false; return r
::method clockAt unguarded
  expose clockNow
  return clockNow
/* ---- where the time comes from: made up, from a start that the host gave, from the host's own clock, or from what a recording says that clock told ---- */
::attribute clock unguarded                                /* .nil, or an object with now (seconds since 1970) and wait(seconds): .OcHostClock */
::attribute clockStart unguarded                           /* "", or seconds since 1970 */
::attribute clockReadings unguarded                        /* "", or what a recording of a run with a clock says */
::attribute clockBase get unguarded
::method clockBegin unguarded                              /* before anything runs; answers the start, "" if it is the usual one */
  expose clock clockStart clockReadings clockBase clockNow told read rested ranOut waits
  clockNow = 0; waits = 0; rested = 0; read = .array~new; told = .nil; ranOut = .false; clockBase = 1798113600
  if clock \== .nil & clockReadings \== "" then raise syntax 88.900 array("a run has a clock of the host or the readings of an earlier run, not both")
  if clockStart \== "" then do; if \clockStart~datatype("N") then raise syntax 88.900 array("the start of the clock is a number, seconds since 1970"); if clockStart < -62135769600 | clockStart > 64092211200 then raise syntax 88.900 array("the start of the clock is outside the years 1 to 4001"); clockBase = clockStart + 0; end
  else if clock \== .nil then clockBase = clock~now + 0
  if clockReadings \== "" then do; if clockStart == "" then raise syntax 88.900 array("readings of a clock need its start"); told = clockReadings~makeArray(" "); do x over told; if \x~datatype("W") then raise syntax 88.900 array("a reading of the clock is a whole number:" x); if x < 0 then raise syntax 88.900 array("a clock does not go back:" x); end; end
  if clock \== .nil then do; self~clockZero = clock~now; if clockStart == "" then clockBase = self~clockZero; end
  if clock == .nil & clockStart == "" then return ""; return clockBase
::attribute clockZero private unguarded                    /* what the host's clock said when the run began */
::method clockRest private unguarded                       /* how much later it is than clockNow, in billionths of a second */
  expose clock clockNow told read ranOut
  use strict arg from = (-1)
  if from < 0 then from = clockNow
  if clock \== .nil then n = max(0, (clock~now - self~clockZero) * 1000000000 % 1 - from)
  else if told \== .nil then do
    if read~items < told~items then n = told[read~items + 1]
    else do; if \ranOut then do; ranOut = .true; self~note("CLOCK_READINGS", "the program asks for the time more often than in the run that was recorded: from here on the time is made up"); end; return 0; end
  end
  else return 0
  read~append(n); return n
::method clockRead unguarded                               /* the program, or its run loop, looks at the clock */
  expose clockNow waits
  n = self~clockRest; if n > 0 then clockNow = clockNow + n; return clockNow + waits * 1000
::method clockTo unguarded                                 /* nobody has anything to do until then */
  expose clock clockNow rested waits
  use strict arg until
  until = until~ceiling; if until <= clockNow then return; if \self~clockIsReal then waits = waits + 1      /* whoever waits comes back a little late: a made-up thousandth of a millisecond, so that it is never too early */
  if clock \== .nil then clock~wait((until - clockNow) / 1000000000 - ((clock~now - self~clockZero) - clockNow / 1000000000))
  n = self~clockRest(until); rested = rested + until - clockNow + n; clockNow = until + n
::method clockIsReal unguarded
  expose clock told
  return clock \== .nil | told \== .nil
::method clockTold unguarded                               /* for the recording */
  expose read
  if \var("read") then return ""; return read~toString("L", " ")
::method clockWorked unguarded                             /* without the time that was waited, in millionths of a second */
  expose clockNow rested
  self~clockRead; return (clockNow - rested) % 1000
::method clockNote unguarded
  expose clockStart
  if self~clockIsReal then return
  if clockStart \== "" then self~note("CLOCK", "the time here is made up: it begins at the moment that the host gave, and moves while the program waits (sleep, run loop, timers), not while it reckons")
  else self~note("CLOCK", "the time here is made up: it begins at the same moment in every run, and moves while the program waits (sleep, run loop, timers), not while it reckons")
::method taskId unguarded
  expose cur
  return cur~id
::method f_dispatch_main private unguarded
  use strict arg a
  self~runLoop
  self~refuse("NOTHING_LEFT", "dispatch_main never returns, and there is nothing left to run")
::method slept private unguarded
  expose pending clockNow cur                             /* work that sleeps is no guess: only who began it all can wait for the others so */
  use strict arg until = (10 ** 30)
  meant = self~anyOrder; self~sorting(.false); done = 0; do i = 1 to pending~items + 100; if \self~runOne(until) then leave; done = done + 1; end
  if until < 10 ** 27 then self~clockTo(until)
  if done > 0 & \meant & cur~id = 1 then self~note("SLEEP_IS_NOT_WAITING", "sleeping until other work is surely done: here it is, elsewhere it is a guess")

/* ---- locks ---- */
::method lockOf unguarded
  expose locks
  use strict arg o
  if o == .nil then return .nil
  if \locks~hasIndex(o) then locks[o] = .OcQueue~new("a lock", .true)
  return locks[o]
::method lock unguarded
  expose cur
  use strict arg q, again
  if q == .nil then return
  if q~owner == cur then do
    if again then do; q~count = q~count + 1; return; end
    self~refuse("DEADLOCK", "an NSLock is locked a second time by whoever holds it: it waits for itself. NSRecursiveLock allows it")
  end
  do while q~owner \== .nil; if \self~runOne then self~stuck("a lock is waited for"); end
  q~owner = cur; q~count = 1; self~join(cur~clock, q~clock)
::method unlock unguarded
  expose cur
  use strict arg q
  if q == .nil then return
  if q~owner \== cur then do; self~note("UNLOCK_NOT_HELD", "a lock is opened by somebody who does not hold it"); if q~owner == .nil then return; end
  q~count = q~count - 1
  if q~count = 0 then do; q~owner = .nil; q~clock = cur~clock~copy; self~tickOn; end
::method newLock private unguarded
  use strict arg o
  o~data = .OcQueue~new("a lock", .true)
  return .OcV~new("@", o)
::method xi_nslock_init unguarded
  use strict arg o, args
  return self~newLock(o)
::method xi_nsrecursivelock_init unguarded
  use strict arg o, args
  return self~newLock(o)
::method xi_nslock_lock unguarded
  use strict arg o, args
  self~lock(o~data, .false); return self~void
::method xi_nsrecursivelock_lock unguarded
  use strict arg o, args
  self~lock(o~data, .true); return self~void
::method xi_nslock_unlock unguarded
  use strict arg o, args
  self~unlock(o~data); return self~void
::method xi_nsrecursivelock_unlock unguarded
  use strict arg o, args
  self~unlock(o~data); return self~void
::method xi_nslock_tryLock unguarded
  use strict arg o, args
  if o~data~owner \== .nil then return self~truthOf(.false)
  self~lock(o~data, .false); return self~truthOf(.true)
::method xi_nsrecursivelock_tryLock unguarded
  expose cur
  use strict arg o, args
  if o~data~owner \== .nil & o~data~owner \== cur then return self~truthOf(.false)
  self~lock(o~data, .true); return self~truthOf(.true)

::method xc_nsrunloop_mainRunLoop unguarded
  expose mainLoop
  use strict arg c, args
  if \mainLoop~isA(.OcObject) then do; mainLoop = self~create("NSRunLoop"); self~forGood(mainLoop); end
  return .OcV~new("@NSRunLoop", mainLoop)
::method xc_nsrunloop_currentRunLoop unguarded
  use strict arg c, args
  if self~truth(self~xc_nsthread_isMainThread(c, args)) then return self~xc_nsrunloop_mainRunLoop(c, args)
  o = self~create("NSRunLoop"); return .OcV~new("@NSRunLoop", self~fresh(o))
::method xi_nsrunloop_run unguarded
  use strict arg o, args
  self~runLoop; return self~void
::method xi_nsrunloop_runUntilDate_ unguarded
  use strict arg o, args
  self~runLoop; return self~void
::method xc_nsthread_isMainThread unguarded
  expose cur mainQ
  use strict arg c, args
  if cur~id = 1 then return self~truthOf(.true)
  return self~truthOf(cur~queue == mainQ)
::method xc_nsthread_sleepForTimeInterval_ unguarded
  use strict arg c, args
  self~slept; return self~void

::method xi_nsoperationqueue_init unguarded
  use strict arg o, args
  d = .directory~new; d["q"] = .OcQueue~new("an NSOperationQueue", .false); d["g"] = .OcQueue~new("its operations", .false); d["n"] = -1
  o~data = d; return .OcV~new("@", o)
::method xc_nsoperationqueue_mainQueue unguarded
  expose mainQ
  use strict arg c, args
  o = self~create("NSOperationQueue"); d = .directory~new; d["q"] = mainQ; d["g"] = .OcQueue~new("its operations", .false); d["n"] = 1
  o~data = d; return .OcV~new("@", self~fresh(o))
::method xi_nsoperationqueue_addOperationWithBlock_ unguarded
  use strict arg o, args
  self~submit(o~data["q"], args[1]~v, o~data["g"]); return self~void
::method xi_nsoperationqueue_setMaxConcurrentOperationCount_ unguarded
  use strict arg o, args
  o~data["n"] = args[1]~v; o~data["q"]~serial = args[1]~v = 1; return self~void
::method xi_nsoperationqueue_maxConcurrentOperationCount unguarded
  use strict arg o, args
  return .OcV~new("long", o~data["n"])
::method xi_nsoperationqueue_waitUntilAllOperationsAreFinished unguarded
  expose cur
  use strict arg o, args
  g = o~data["g"]
  do while g~count > 0; if \self~runOne then do; l = .array~new; if o~data~hasIndex("all") then l = o~data["all"]; self~stuck(self~neverTold(l)); end; end
  self~join(cur~clock, g~clock); return self~void

/* ---- more collections and values ---- */
::method valued private unguarded
  use strict arg k, v
  o = self~create("NSValue"); d = .directory~new; d["kind"] = k; d["v"] = .array~of(v); o~data = d
  return .OcV~new("@NSValue", self~fresh(o))
::method kindOfStruct private unguarded
  use strict arg t
  p = wordpos(t, "{NSRange} {CGPoint} {CGSize} {CGRect}"); if p > 0 then return "a" word("range point size rectangle", p)
  return "a struct" t~substr(2, t~length - 2)
::method boxStruct unguarded                    /* what key-value coding makes of a struct */
  use strict arg v
  return self~valued(self~kindOfStruct(v~t), self~copyStruct(v~v))
::method unboxStruct unguarded
  use strict arg o, t
  if \self~kindOf(o, "NSValue") | self~boxed(o) then self~refuse("TYPE", self~article(o~cls~name) "is given by key where" self~words(t) "is kept")
  return self~unvalued(o, self~kindOfStruct(t), t)
::method xc_nsvalue_valueWithRect_ unguarded
  use strict arg c, args
  return self~valued("a rectangle", args[1]~v)
::method xi_nsvalue_rectValue unguarded
  use strict arg o, args
  return self~unvalued(o, "a rectangle", "{CGRect}")
::method unvalued private unguarded
  use strict arg o, k, t
  if o~data["kind"] \== k then self~refuse("TYPE", "an NSValue made with" o~data["kind"] "is asked for" k)
  return .OcV~new(t, o~data["v"][1])
::method xc_nsvalue_valueWithRange_ unguarded
  use strict arg c, args
  return self~valued("a range", args[1]~v)
::method xi_nsvalue_rangeValue unguarded
  use strict arg o, args
  return self~unvalued(o, "a range", "{NSRange}")
::method xc_nsvalue_valueWithPoint_ unguarded
  use strict arg c, args
  return self~valued("a point", args[1]~v)
::method xi_nsvalue_pointValue unguarded
  use strict arg o, args
  return self~unvalued(o, "a point", "{CGPoint}")
::method xc_nsvalue_valueWithSize_ unguarded
  use strict arg c, args
  return self~valued("a size", args[1]~v)
::method xi_nsvalue_sizeValue unguarded
  use strict arg o, args
  return self~unvalued(o, "a size", "{CGSize}")
::method xc_nsvalue_valueWithPointer_ unguarded
  use strict arg c, args
  return self~valued("a pointer", args[1]~v)
::method xi_nsvalue_pointerValue unguarded
  use strict arg o, args
  return self~unvalued(o, "a pointer", "^void")
::method xc_nsvalue_valueWithNonretainedObject_ unguarded
  use strict arg c, args
  return self~valued("an object", args[1]~v)
::method xi_nsvalue_nonretainedObjectValue unguarded
  use strict arg o, args
  return self~unvalued(o, "an object", "@")
::method xi_nsvalue_isEqual_ unguarded
  use strict arg o, args
  b = args[1]~v; if \self~kindOf(b, "NSValue") then return self~truthOf(.false)
  if self~boxed(b) then return self~truthOf(.false)
  x = o~data["v"][1]; y = b~data["v"][1]
  if x~isA(.OcObject) | y~isA(.OcObject) then return self~truthOf(x == y)
  if x~isA(.OcPtr) & y~isA(.OcPtr) then do; if x~at \= y~at then return self~truthOf(.false); return self~truthOf(x~cells[1] == y~cells[1]); end
  return self~truthOf(self~sayValue("", o~data["v"][1]) == self~sayValue("", b~data["v"][1]))
::method xi_nsvalue_isEqualToValue_ unguarded
  use strict arg o, args
  return self~xi_nsvalue_isEqual_(o, args)
::method xi_nsvalue_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", 1)
::method xi_nsvalue_description unguarded
  use strict arg o, args
  x = o~data["v"][1]
  if o~data["kind"] \== "a range" then self~refuse("NOT_HERE", "the description of an NSValue with" o~data["kind"])
  return .OcV~new("@NSString", self~strObj("NSRange: {" || x~cells["location"]~v || "," x~cells["length"]~v || "}"))
::method xi_nsvalue_copy unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return .OcV~new("@NSValue", o)

::method xc_nsdate_date unguarded
  use strict arg c, args
  self~clockNote; return self~dated(self~clockBase + self~clockRead / 1000000000)
::method dated private unguarded
  use strict arg n
  o = self~create("NSDate"); o~data = self~stamp(n); return .OcV~new("@NSDate", self~fresh(o))
::method stamp unguarded                            /* as on a Mac a double counted from 2001; with the seconds from 1970 added, not rounded again */
  use strict arg n
  if \n~datatype("N") then return .OcV~new("double", n)
  r = .OcFloat~round(n - 978307200); if \r~datatype("N") then return .OcV~new("double", r)
  return .OcV~new("double", r + 978307200)
::method xc_nsdate_dateWithTimeIntervalSince1970_ unguarded
  use strict arg c, args
  return self~dated(self~convert(args[1], "double"))
::method xc_nsdate_dateWithTimeIntervalSinceNow_ unguarded
  use strict arg c, args
  return self~dated(self~clockBase + self~clockRead / 1000000000 + self~convert(args[1], "double"))
::method xc_nsdate_distantFuture unguarded
  use strict arg c, args
  return self~dated(64092211200)
::method xc_nsdate_distantPast unguarded
  use strict arg c, args
  return self~dated(-62135769600)
::method dbl private unguarded
  use strict arg v
  return .OcV~new("double", .OcFloat~round(v))
::method xi_nsdate_timeIntervalSince1970 unguarded
  use strict arg o, args
  return self~dbl(o~data~v)
::method xi_nsdate_timeIntervalSinceReferenceDate unguarded
  use strict arg o, args
  return self~dbl(self~shifted(o~data~v, -978307200))
::method xi_nsdate_timeIntervalSinceNow unguarded
  use strict arg o, args
  return self~dbl(o~data~v - .OcFloat~round(self~clockBase + self~clockRead / 1000000000))      /* now is an NSDate too, and as exact as one */
::method xi_nsdate_timeIntervalSinceDate_ unguarded
  use strict arg o, args
  return self~dbl(self~reach(o~data~v) - self~reach(args[1]~v~data~v))
::method xi_nsdate_dateByAddingTimeInterval_ unguarded
  use strict arg o, args
  return self~dated(self~reach(o~data~v) + self~reach(self~convert(args[1], "double")))
::method xi_nsdate_compare_ unguarded
  use strict arg o, args
  return .OcV~new("long", (self~reach(o~data~v) - self~reach(args[1]~v~data~v))~sign)
::method xi_nsdate_isEqual_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSDate") then return self~truthOf(.false)
  return self~truthOf(self~reach(o~data~v) = self~reach(args[1]~v~data~v))
::method xi_nsdate_isEqualToDate_ unguarded
  use strict arg o, args
  return self~xi_nsdate_isEqual_(o, args)
::method xi_nsdate_earlierDate_ unguarded
  use strict arg o, args
  if self~reach(o~data~v) <= self~reach(args[1]~v~data~v) then return .OcV~new("@NSDate", o)
  return args[1]
::method xi_nsdate_laterDate_ unguarded
  use strict arg o, args
  if self~reach(o~data~v) >= self~reach(args[1]~v~data~v) then return .OcV~new("@NSDate", o)
  return args[1]
::method reach private unguarded                       /* the ends of time as numbers that can be compared and taken away */
  use strict arg n
  if n == "INF" then return 1E400; if n == "-INF" then return -1E400; return n
::method shifted unguarded                          /* from one beginning of time to the other; INF and NaN stay */
  use strict arg n, by
  if \n~datatype("N") then return n; return n + by
::method xi_nsdate_hash unguarded
  use strict arg o, args
  v = o~data~v; if \v~datatype("N") then return .OcV~new("ulong", v~length); numeric digits 400
  h = (v * 1000000) % 1 // 18446744073709551557; if h < 0 then h = h + 18446744073709551557; return .OcV~new("ulong", h)      /* dates of one second apart too */
::method xi_nsdate_init unguarded
  use strict arg o, args
  o~data = self~stamp(self~clockBase + self~clockRead / 1000000000); return .OcV~new("@NSDate", o)
::method xi_nsdate_copy unguarded
  use strict arg o, args
  self~keep(o); if self~arc then self~later(o); return .OcV~new("@NSDate", o)

::method described private unguarded
  use strict arg o, key, up, sel
  d = .directory~new; if key \== .nil then do; self~keep(key); d["key"] = key; end      /* without a key: the objects themselves */
  d["up"] = up; d["sel"] = sel; o~data = d
  return .OcV~new("@NSSortDescriptor", o)
::method xi_nssortdescriptor_initWithKey_ascending_ unguarded
  use strict arg o, args
  return self~described(o, args[1]~v, self~truth(args[2]), "compare:")
::method xi_nssortdescriptor_initWithKey_ascending_selector_ unguarded
  use strict arg o, args
  return self~described(o, args[1]~v, self~truth(args[2]), args[3]~v)
::method xc_nssortdescriptor_sortDescriptorWithKey_ascending_ unguarded
  use strict arg c, args
  o = self~create("NSSortDescriptor"); self~fresh(o); return self~described(o, args[1]~v, self~truth(args[2]), "compare:")
::method xc_nssortdescriptor_sortDescriptorWithKey_ascending_selector_ unguarded
  use strict arg c, args
  o = self~create("NSSortDescriptor"); self~fresh(o); return self~described(o, args[1]~v, self~truth(args[2]), args[3]~v)
::method xi_nssortdescriptor_key unguarded
  use strict arg o, args
  return .OcV~new("@NSString", o~data["key"])
::method xi_nssortdescriptor_ascending unguarded
  use strict arg o, args
  return self~truthOf(o~data["up"])
::method byOne private unguarded                       /* two values, by the method or the block of the descriptor */
  use strict arg d, x, y
  if d~data~hasIndex("by") then return self~callBlock(d~data["by"], .array~of(x, y))~v; return self~send(x, d~data["sel"], .array~of(y))~v
::method byDescriptors private unguarded
  use strict arg a, ds
  if a~items < 2 then return a
  m = a~items % 2; l = self~byDescriptors(a~section(1, m), ds); r = self~byDescriptors(a~section(m + 1), ds); out = .array~new; i = 1; j = 1
  do while i <= l~items & j <= r~items
    c = 0
    do d over ds~data
      k = .array~of(.OcV~new("@NSString", d~data["key"]))
      if d~data["key"] == .nil then do; x = .OcV~new("@", l[i]); y = .OcV~new("@", r[j]); end
      else do; x = self~send(.OcV~new("@", l[i]), "valueForKeyPath:", k); y = self~send(.OcV~new("@", r[j]), "valueForKeyPath:", k); end
      if x~v == .nil | y~v == .nil then c = (y~v == .nil) - (x~v == .nil)
      else c = self~byOne(d, x, y)
      if \d~data["up"] then c = -c
      if c \= 0 then leave
    end
    if c > 0 then do; out~append(r[j]); j = j + 1; end
    else do; out~append(l[i]); i = i + 1; end
  end
  do i = i to l~items; out~append(l[i]); end
  do j = j to r~items; out~append(r[j]); end
  return out
::method xi_nsarray_sortedArrayUsingDescriptors_ unguarded
  use strict arg o, args
  return .OcV~new("@NSArray", self~fresh(self~newArrayObject(self~byDescriptors(o~data, args[1]~v), "NSArray")))
::method xi_nsmutablearray_sortUsingDescriptors_ unguarded
  use strict arg o, args
  o~data = self~byDescriptors(o~data, args[1]~v); return self~void

::method xc_nspredicate_predicateWithBlock_ unguarded
  use strict arg c, args
  o = self~create("NSPredicate"); b = self~copyOf(args[1]~v); if self~arc then self~keep(b)
  o~data = .array~of(b); return .OcV~new("@NSPredicate", self~fresh(o))
::method holds private unguarded
  use strict arg p, x
  return self~truth(self~callBlock(p~data[1], .array~of(.OcV~new("@", x), .OcV~new("@", .nil))))
::method xi_nspredicate_evaluateWithObject_ unguarded
  use strict arg o, args
  return self~truthOf(self~holds(o, args[1]~v))
::method xi_nsarray_filteredArrayUsingPredicate_ unguarded
  use strict arg o, args
  a = .array~new; do x over o~data~copy; if self~holds(args[1]~v, x) then a~append(x); end
  return .OcV~new("@NSArray", self~fresh(self~newArrayObject(a, "NSArray")))
::method xi_nsmutablearray_filterUsingPredicate_ unguarded
  use strict arg o, args
  a = .array~new; gone = .array~new
  do x over o~data~copy; if self~holds(args[1]~v, x) then a~append(x); else gone~append(x); end
  o~data = a; do x over gone; self~drop(x); end
  self~touchObject(o, .true); o~mut = o~mut + 1; return self~void

/* ---- bytes ---- */
::method dataOf private unguarded
  use strict arg s, cls = "NSData"
  o = self~create(cls); o~data = .mutableBuffer~new(s); return .OcV~new("@" || cls, self~fresh(o))
::method bytesAt private unguarded
  use strict arg p, n
  if n = 0 then return ""
  q = p~v; if q~isA(.string) then do                         /* a literal, also through a cast to void * */
    if n > q~length + 1 then self~refuse("OUT_OF_BOUNDS", n "bytes of a text of" q~length + 1)
    return (q || "00"x)~left(n)
  end
  if \q~isA(.OcPtr) then self~refuse("NULL_POINTER", "bytes from NULL")
  if wordpos(q~cells[q~at]~t, "char uchar") = 0 then self~refuse("UNSUPPORTED", "the bytes of" self~words(q~cells[q~at]~t))
  if q~at + n - 1 > q~cells~items then self~refuse("OUT_OF_BOUNDS", n "bytes from" q~cells[1]~name || ", which has" q~cells~items - q~at + 1)
  r = .mutableBuffer~new; do i = 0 to n - 1; c = self~load(q~cells[q~at + i]); r~append(self~wrap(c~v, "uchar")~d2c); end
  return r~string
::method xc_nsdata_data unguarded
  use strict arg c, args
  return self~dataOf("", c~name)
::method xc_nsdata_dataWithBytes_length_ unguarded
  use strict arg c, args
  return self~dataOf(self~bytesAt(args[1], args[2]~v), c~name)
::method xc_nsdata_dataWithData_ unguarded
  use strict arg c, args
  return self~dataOf(args[1]~v~data~string, c~name)
::method xc_nsmutabledata_dataWithLength_ unguarded
  use strict arg c, args
  return self~dataOf(copies("00"x, args[1]~v), c~name)
::method xc_nsmutabledata_dataWithCapacity_ unguarded
  use strict arg c, args
  return self~dataOf("", c~name)
::method xi_nsdata_init unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new; return .OcV~new("@", o)
::method xi_nsdata_initWithBytes_length_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(self~bytesAt(args[1], args[2]~v)); return .OcV~new("@", o)
::method xi_nsdata_initWithData_ unguarded
  use strict arg o, args
  o~data = .mutableBuffer~new(args[1]~v~data~string); return .OcV~new("@", o)
::method xi_nsdata_length unguarded
  use strict arg o, args
  if o~data~length = 16 then self~looksInto(o)
  return .OcV~new("ulong", o~data~length)
::method xi_nsdata_bytes unguarded
  use strict arg o, args
  if self~kindOf(o, "NSMutableData") then return self~bytesLent(o, "r")
  return self~bytesLent(o, "c")
/* a pointer to the bytes of o: good until o is freed or grows. "c" they never change, "r" to read, "w" to write */
::method bytesLent unguarded
  use strict arg o, kind
  self~lasting(o); n = o~data~length; if n = 16 then self~looksInto(o)
  if o~loans == .nil then o~loans = .array~new
  do l over o~loans; if l[1] == kind & l[2] = n then return .OcV~new("^void", .OcPtr~new(l[3], 1)); end
  a = .array~new
  if kind == "c" then do; s = o~data~string; do i = 1 to n; c = .OcCell~new("uchar", "the bytes of an NSData"); c~v = s~subchar(i)~c2d; c~set = .true; c~const = .true; a~append(c); end; end
  else do i = 1 to n; a~append(self~liveByte(o~data, i, kind == "r")); end
  r = self~asRun("uchar", a); o~loans~append(.array~of(kind, n, r, a))
  return .OcV~new("^void", .OcPtr~new(r, 1))
/* o gets n bytes, or is freed: 0. What is cut off is gone; what grows may have moved */
::method unlend unguarded
  use strict arg o, n
  if o~loans == .nil then return
  k = n; if n > o~data~length then k = 0
  do l over o~loans; do i = k + 1 to l[4]~items; c = l[4][i]; c~alive = .false; c~home = o; end; end
  if k = 0 then o~loans = .nil
::method xi_nsdata_isEqual_ unguarded
  use strict arg o, args
  if \self~kindOf(args[1]~v, "NSData") then return self~truthOf(.false)
  if o \== args[1]~v then if o~data~length = 16 then self~looksInto(o)
  return self~truthOf(o~data~string == args[1]~v~data~string)
::method xi_nsdata_isEqualToData_ unguarded
  use strict arg o, args
  return self~xi_nsdata_isEqual_(o, args)
::method xi_nsdata_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data~length)
::method xi_nsdata_subdataWithRange_ unguarded
  use strict arg o, args
  a = args[1]~v~cells["location"]~v; n = args[1]~v~cells["length"]~v
  if a + n > o~data~length then self~throwNew("NSRangeException", "*** -[NSData subdataWithRange:]: range {" || a || "," n || "} exceeds data length" o~data~length)
  return self~dataOf(o~data~string~substr(a + 1, n))
::method xi_nsdata_copy unguarded
  use strict arg o, args
  n = self~create("NSData"); n~data = .mutableBuffer~new(o~data~string); if self~arc then self~later(n); return .OcV~new("@NSData", n)
::method xi_nsdata_mutableCopy unguarded
  use strict arg o, args
  n = self~create("NSMutableData"); n~data = .mutableBuffer~new(o~data~string); if self~arc then self~later(n); return .OcV~new("@NSMutableData", n)
::method xi_nsmutabledata_appendData_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then do; s = args[1]~v~data~string; if s \== "" then self~unlend(o, o~data~length + s~length); o~data~append(s); end
  self~touchObject(o, .true); return self~void
::method xi_nsmutabledata_appendBytes_length_ unguarded
  use strict arg o, args
  s = self~bytesAt(args[1], args[2]~v); if s \== "" then self~unlend(o, o~data~length + s~length); o~data~append(s); self~touchObject(o, .true); return self~void
::method xi_nsmutabledata_setLength_ unguarded
  use strict arg o, args
  n = args[1]~v; k = o~data~length; if n = k then return self~void
  if \o~data~isA(.mutableBuffer) then o~data = .mutableBuffer~new(o~data~string)
  self~unlend(o, n); if n < k then o~data~delete(n + 1); else o~data~append("00"x~copies(n - k))
  self~touchObject(o, .true); return self~void
::method xi_nsstring_dataUsingEncoding_ unguarded
  use strict arg o, args
  s = o~data~string
  if args[1]~v = 1 & s~verify(xrange("00"x, "7f"x)) > 0 then return .OcV~new("@NSData", .nil)
  if wordpos(args[1]~v, "1 4") = 0 then self~refuse("NOT_HERE", "the string encoding" args[1]~v)
  return self~dataOf(s)
::method xi_nsstring_initWithData_encoding_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then do; self~note("NIL_DATA", "initWithData: is given nil: the text is empty"); o~data = .mutableBuffer~new; return .OcV~new("@NSString", o); end
  o~data = .mutableBuffer~new(args[1]~v~data~string); return .OcV~new("@NSString", o)
