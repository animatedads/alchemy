/* OcEngine.cls -- runs Objective-C, and says what it did behind your back.
 *  Architecture: Tom Dyer (Rexxmas: undefined behaviour is refused in words a
 *    person can read).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  .OcEngine~new~run(source [, "arc" | "mrc"]) -> Directory
 *    outcome  RETURN (value), REFUSE (code, line, what) or EXCEPTION (name,
 *             reason: thrown and never caught)
 *    output   what printf wrote;  log: what NSLog wrote, one item a line
 *    notes    arrays of code, line, what: legal, silent, and seldom meant
 *    steps    statements carried out; the same every time
 *
 *  Before run, for tests of a program:
 *    dummy(name, value, ..)  answers for a C function or "-[Class sel]",
 *                            in turn, the last one for ever
 *    dummyThrows(name, exception, reason)
 *    failAlloc = n           the n-th alloc answers nil
 *    throwAt = n             an exception out of nowhere at step n
 *    stopAt = n              outcome STOPPED before step n, with "state"
 *                            and "objects"
 *    change(n, function, variable, text)
 *                            before step n the variable gets the value: 5,
 *                            2.5, YES, nil, @"text" or "text"
 *    keepTrace = .true       "trace": the state before every step, in one
 *                            run; "events": every read, write, retain, ..
 *    keepJournal = .true     "recording": the same for any number of steps,
 *                            as changes; see OcRecord.cls
 *    keepLedger = .true      ledger: every write; and each object's counts
 *    hook = object           told before(kind, line, what) of each statement,
 *                            message and write; .false answered stops the run
 *
 *  Nothing is compiled and nothing outside the program is touched: no files,
 *  no clock, no network. ARC is assumed unless the source sends retain,
 *  release or autorelease itself.
 */
::requires "OcParse.cls"
::requires "OcRuntime.cls"
::requires "OcShare.cls"
::requires "OcRecord.cls"
::options digits 60

::class OcEngine public subclass OcShare
::constant module_version "0.38"
::constant module_lastChanged "2026-12-29"
::attribute stepLimit unguarded
::attribute depthLimit unguarded
::attribute arc get unguarded
::attribute failAlloc unguarded
::attribute throwAt unguarded
::attribute stopAt unguarded
::attribute keepLedger unguarded
::attribute ledger get unguarded
::attribute hook unguarded
::attribute keepTrace unguarded
::attribute traceLimit unguarded
::attribute keepJournal unguarded
::attribute writer unguarded          /* an .OcWriter: the journal goes there as text */
::attribute keepCalls unguarded       /* events of kind CALL: what may answer nil or throw */
::attribute byId unguarded            /* objects in texts as ids, for the journal */
::attribute steps get unguarded
::attribute line get unguarded

::method init unguarded
  expose levelLimit stepLimit depthLimit failAlloc throwAt stopAt keepLedger hook keepTrace traceLimit asked keepJournal byId touched fluid wordsOf
  self~writer = .nil; self~keepCalls = .false; self~input = ""; self~clock = .nil; self~clockStart = ""; self~clockReadings = ""; self~programs = .nil; self~programAnswers = .nil; self~hosts = ""; self~web = .nil; self~webAnswers = .nil
  keepJournal = .false; byId = .false; touched = .identityTable~new; fluid = .identityTable~new; wordsOf = .directory~new
  keepTrace = .false; traceLimit = 20000; asked = .array~new
  stepLimit = 1000000; depthLimit = 2000; levelLimit = 0; parse source where .; if where~startsWith("REXXOS") then levelLimit = 640
  failAlloc = 0; throwAt = 0; stopAt = 0; keepLedger = .false; hook = .nil

::method run unguarded
  expose enumKinds apartTexts idle jumps entering leap level callDeep others text promises hook writes asThrow keepJournal recorder touched fluid uncatchable ledger trace events keepLedger keepTrace passed out log notes noted steps depth line thrown parse classes functions enums structs globals frames temps pools arc live nextId statics numbers
  use strict arg source, mode = ""
  out = .mutableBuffer~new; log = .array~new; notes = .array~new; noted = .set~new
  if keepJournal | self~writer \== .nil then do; keepJournal = .true; keepTrace = .false; end; asThrow = self~throwAt; steps = 0; depth = 0; line = 0; thrown = .nil; nextId = 0; uncatchable = .false; writes = 0; ledger = .array~new; trace = .array~new; events = .array~new; if keepTrace | keepJournal then keepLedger = .true; self~openFaults; recorder = .OcRecorder~new; if self~writer \== .nil then do; keepJournal = .true; recorder = self~writer; end; touched~empty; fluid~empty; numbers = .directory~new
  self~lastWord = .nil; classes = .directory~new; globals = .directory~new; frames = .array~new; temps = .array~new; pools = .array~new
  live = .identityTable~new; passed = .identityTable~new; statics = .identityTable~new
  r = .directory~new
  r["outcome"] = "RETURN"; r["value"] = 0
  about = .directory~new; about["source"] = source; about["mode"] = mode; about["until"] = self~stopAt; about["changes"] = self~changes; about["calls"] = self~keepCalls + 0; about["input"] = self~input; about["clock"] = self~clockBegin; self~childBegin; self~webBegin; about["hosts"] = self~hosts
  if mode == "" then about["mode"] = "auto"
  about["faults"] = self~faultsAsked; about["setUp"] = "plain"; if about["faults"]~items > 0 then about["setUp"] = "faults"
  if hook \== .nil | self~unwritable then about["setUp"] = "hook"
  if self~writer \== .nil then recorder~begin(.OcRecording~beginning(about))
  signal on syntax name stopped
  level = 0; callDeep = 4; others = 0; text = source; promises = .directory~new; parse = .OcParse~new(.OcLex~scan(source, self~shelf), mode); parse~forget
  functions = parse~functions; enums = parse~enums; enumKinds = parse~enumKinds; if var("apartTexts") then if apartTexts == .true then enumKinds = .directory~new; structs = parse~structs
  arc = parse~arc; jumps = parse~jumps; entering = .false; leap = ""; idle = .nil
  if mode == "arc" then arc = .true
  if mode == "mrc" then arc = .false
  self~openMore
  do x over parse~doubts; self~note("UNSEQUENCED", x[2] "is changed and used in one expression, and C does not say which comes first: another compiler may give another result", x[1]); end
  self~build
  if \functions~hasIndex("main") then .OcRefusal~at("NO_MAIN", 1, "there is no main")
  f = .OcFrame~new("main", .nil, .nil); frames~append(f)
  do g over parse~globals
    self~declare(g, globals)
    if parse~unit > 1 then do d over g~a
      if \d[4]~hasIndex("static") | d[4]~hasIndex("const") | self~objectType(d[2]) then iterate
      if .OcLex~header(.OcProject~place(text, g~line)[1]) then self~note("STATIC_IN_HEADER", "in a compiled program every file that reads this header has its own" d[1] || "; here there is one for all", g~line)
    end
  end
  order = .array~new; do d over parse~classes~allItems; if d~implemented then order~append(d~line~right(10, "0") d~name); end      /* a superclass before those under it, then the categories */
  done = .set~new; do w over order~sort; self~loadClass(w~word(2), done); end
  do w over order~sort; c = classes[w~word(2)]; do m over parse~classes[w~word(2)]~loads; m~cls = c; self~callMethod(.OcV~new("#", c), c, m, .array~new); end; end
  do w over functions~allIndexes~sort; if functions[w]~when == "constructor" then self~callFunction(functions[w], .array~new); end
  args = .array~new
  if functions["main"]~params~items > 0 then do; a0 = .OcCell~new("cstr", "argv[0]"); a0~v = "program"; a0~set = .true; a1 = .OcCell~new("cstr", "argv[1]"); a1~set = .true; args = .array~of(.OcV~new("int", 1), .OcV~new("^cstr", .OcPtr~new(.array~of(a0, a1), 1))); end
  v = self~callFunction(functions["main"], args)
  r["value"] = v~v
  self~leaveProgram
ended:
  signal on syntax name stopped
  self~closeMore
  if \self~crewLeft then self~leftBehind
finish:
  r["ledger"] = ledger; r["trace"] = trace; r["events"] = events; r["output"] = out~string; r["log"] = log; r["notes"] = notes; r["steps"] = steps
  r["mode"] = "mrc"; if arc == .true then r["mode"] = "arc"
  if self~clockTold \== "" then r["readings"] = self~clockTold
  b = self~webTold; if b~items > 0 then r["web"] = b
  b = self~childTold; if b~items > 0 then r["programs"] = b
  b = self~shareTold; if b~items > 0 then r["library"] = b
  if self~writer \== .nil then do; b = .array~new; .OcRecording~ending(b, r); recorder~begin(b); end
  else if keepJournal then do; r["events"] = recorder~events; r["recording"] = .OcRecording~new(recorder, r, about); end
  self~crewEnd
  return r
stopped:
  c = condition("O"); m = ""; if r~hasIndex("telling") then do; r["state"] = .array~new; r["objects"] = .array~new; signal finish; end
  if c~additional~isA(.array) then if c~additional~items > 0 then if c~additional[1]~isA(.string) then m = c~additional[1]
  if thrown \== .nil & self~lastWord \== .nil then do     /* objc_setUncaughtExceptionHandler */
    h = self~lastWord; self~lastWord = .nil; was = thrown; thrown = .nil
    signal on syntax name stopped; self~callFn(h, .array~of(.OcV~new("@", was[1]))); thrown = was
  end
  if thrown \== .nil then do
    r["outcome"] = "EXCEPTION"; r["line"] = thrown[2]
    r["name"] = self~plain(thrown[1]); r["reason"] = r["name"]
    if thrown[1]~isA(.OcObject) then if self~kindOf(thrown[1], "NSException") then do
      r["name"] = self~text(thrown[1]~data["name"]); r["reason"] = self~text(thrown[1]~data["reason"])
    end
    r["what"] = r["name"] || ":" r["reason"]
  end
  else if m == "OCSTOP" then do
    r["outcome"] = "STOPPED"; r["line"] = line; r["what"] = "stopped before step" steps
    if steps \= self~stopAt then do; r["code"] = "RECORDING_FULL"; r["what"] = r["what"] || ": the recording is as long as was asked for"; end
  end
  else if m == "OCEXIT" then do
    r["value"] = self~exitValue; signal on syntax name stopped; self~leaveProgram      /* atexit, or another exit out of it */
    signal finish
  end
  else if m~left(8) == "OCREFUSE" then do
    parse var m . "1f"x code "1f"x l "1f"x w
    r["outcome"] = "REFUSE"; r["code"] = code; r["line"] = l; r["what"] = w
  end
  else do
    r["outcome"] = "REFUSE"; r["line"] = line
    r["code"] = "INTERNAL"; r["what"] = c~message "(line" c~position "of" c~program~changeStr("\", "/")~makeArray("/")~lastItem || ")"
    where = self~deepSeen(c~stackFrames)
    if c~code = 97.1 | c~code~left(3) == "93." then do f over where          /* an object that nobody filled: the program's fault, not ours */
      if \f~arguments~isA(.array) then iterate; if f~arguments~items = 0 then iterate; o = f~arguments[1]; if \o~isA(.OcObject) then iterate
      if (o~data == .nil | o~cls~name == "NSDirectoryEnumerator") & o~cls~name \== "NSObject" then do; r["code"] = "NOT_FILLED"; r["what"] = self~article(self~shownName(o)) "(line" o~line || ") was made without the init.. or the class method that gives it what it is about, and is used as if it had that"; end
      leave
    end
    if r["code"] == "INTERNAL" then do f over where       /* nil where Apple's header wants an object, and what comes of it is not said */
      if wordpos(f~name~left(3), "XI_ XC_") = 0 | \f~arguments~isA(.array) then iterate; if f~arguments~items \= 2 then iterate; a = f~arguments[2]; if \a~isA(.array) then iterate
      k = 0; do i = 1 to a~items; if a[i]~isA(.OcV) then if a[i]~v == .nil then do; k = i; leave; end; end
      if k = 0 then do i = 1 to a~items; if a[i]~isA(.OcV) then if a[i]~t == "int" then if a[i]~v == 0 then do; k = i; leave; end; end
      if k > 0 then do; n = f~name; r["code"] = "NIL_ARGUMENT"; r["what"] = "argument" k "of" self~nativeSaid(n) "is nil: Apple's header does not allow it, and what a Mac does then is not known here"; end
      else do i = 1 to a~items; if a[i]~isA(.OcV) then if a[i]~v~isA(.OcObject) then if a[i]~v~cls~builtin then do; r["code"] = "WRONG_ARGUMENT"; r["what"] = "argument" i "of" self~nativeSaid(f~name) "is" self~article(a[i]~v~cls~name) || ", and nothing can be done with that here (" || r["what"] || ")"; leave; end; end
      leave
    end
    if m == "OCRANGE" then do; r["code"] = "FLOAT_RANGE"; r["what"] = "a double too large or too small for this interpreter"; end
    if c~code~string~left(1) == "5" then do; r["code"] = "MEMORY"; r["what"] = "no memory is left for this interpreter"; end
    if c~code~left(2) == "11" | c~code = 5.1 then do; r["code"] = "STACK_DEPTH"; r["what"] = "calls too deep for this interpreter"; end
  end
  signal on syntax name stopped; r["telling"] = 1                /* what fails while it is told must not begin all over */
  r["value"] = ""; r["state"] = self~state; r["objects"] = self~objectState
  signal finish

/* XI_NSARRAY_OBJECTSATINDEXES_ as it is written */
::method nativeSaid private unguarded
  use strict arg n
  parse var n k "_" c "_" s; do w over .OcParse~foundation~makeArray(" "); if w~upper == c then do; c = w; leave; end; end
  if self~foundation2(c) then do x over self~nativeList(c, k == "XC"); if x~changeStr(":", "_")~upper == s then do; s = x; leave; end; end
  return word("+ -", (k == "XI") + 1) || "[" || c s || "]"
::method foundation2 private unguarded
  use strict arg c
  return wordpos(c, .OcParse~foundation) > 0

::method loadClass private unguarded
  expose classes
  use strict arg n, done
  if done~hasIndex(n) | \classes~hasIndex(n) then return
  c = classes[n]; done~put(n); if c~up \== .nil then self~loadClass(c~up~name, done)
  if c~cmeth~hasIndex("load") then self~callMethod(.OcV~new("#", c), c, c~cmeth["load"], .array~new)
::method leaveProgram private unguarded
  expose functions
  self~programDone
  do w over functions~allIndexes~sort~section(1); if functions[w]~when == "destructor" then do; functions[w]~when = "done"; self~callFunction(functions[w], .array~new); end; end
::method asThrow private unguarded
  expose asThrow
  return asThrow
::method changes private unguarded
  expose asked
  return asked
/* an object that may look different from here on */
::method markTouched private unguarded
  expose keepJournal touched
  use strict arg o
  if keepJournal then if o~isA(.OcObject) then touched[o] = 1
/* what the journal is told before a step */
::method journalled unguarded
  expose recorder steps line touched fluid writes out log notes
  self~byId = .true
  shown = self~state; seen = .array~new
  do o over fluid~allIndexes; touched[o] = 1; end
  do o over touched~allIndexes~sortWith(.OcById~new); seen~append(self~forJournal(o)); end
  self~byId = .false; touched~empty
  recorder~step(steps, line, shown, seen, .array~of(writes, recorder~count, out~length, log~items, notes~items))
::method forJournal unguarded
  expose live
  use strict arg o
  self~byId = .false; t = self~sayValue("@", o); self~byId = .true
  if \live~hasIndex(o) | o~cls~name == "NSAutoreleasePool" then return .array~of(o~id, t, "")
  d = o~data; k = 0
  if d~isA(.array) & o~cls~builtin & o~tied == .nil then do          /* only what is new in it gets new words */
    h = .array~new(d~items); was = o~heldBefore; if was == .nil then was = .array~of(.array~new, .array~new); old = was[1]; words = was[2]
    do i = 1 to d~items
      x = d[i]; if \x~isA(.OcObject) then iterate; k = k + 1
      if old~hasIndex(k) then if old[k] == x then do; h~append(words[k]); iterate; end
      h~append(.array~of(x~id, "item"))
    end
    items = .array~new(d~items); do x over d; if x~isA(.OcObject) then items~append(x); end; o~heldBefore = .array~of(items, h)
  end
  else do; h = .array~new; do e over self~edges(o); h~append(.array~of(e[1]~id, e[2])); end; end
  return .array~of(o~id, t, o~cls~name || "00"x || o~line || "00"x || o~rc, self~ivarsShown(o), h)
::method ivarsShown private unguarded
  use strict arg o
  iv = .array~new; c = o~cls
  do while c \== .nil
    do v over c~ivars; iv~append(self~shownCell(v[1], o~ivars[v[1]])); end
    c = c~up
  end
  return iv

::method refuse unguarded
  expose line
  use strict arg code, what, at = (line)
  .OcRefusal~at(code, at, what)

/* legal, silent, and seldom meant: told once for each place */
::method note unguarded
  expose notes noted line
  use strict arg code, what, at = (line)
  if noted~hasIndex(code at) then return
  noted~put(code at)
  notes~append(.array~of(code, at, what))

/* ---- classes ---- */
::method build private unguarded
  expose parse classes arc
  do n over .OcParse~foundation~makeArray(" "); self~builtin(n); end
  todo = parse~classes~allIndexes
  do n over todo; self~make(n); end

::method builtin private unguarded
  expose classes
  use strict arg n
  if classes~hasIndex(n) then return classes[n]
  top = .nil
  if n \== "NSObject" & n \== "NSProxy" then do
    up = "NSObject"
    if n~left(9) == "NSMutable" then up = "NS" || n~substr(10)
    top = self~builtin(up)
  end
  up = ""; if n == "NSCountedSet" then up = "NSMutableSet"; if n == "NSDecimalNumber" then up = "NSNumber"; if n == "NSBlockOperation" then up = "NSOperation"; if n == "NSCompoundPredicate" | n == "NSComparisonPredicate" then up = "NSPredicate"; if n == "NSDirectoryEnumerator" then up = "NSEnumerator"; if n~left(6) == "NSUnit" & n \== "NSUnit" then up = "NSDimension"; if n == "NSUnitConverter" then up = ""; if n == "NSUnitConverterLinear" then up = "NSUnitConverter"; if n == "NSDimension" then up = "NSUnit"; if n~left(1) == "_" then up = "NSValueTransformer"; if n~right(9) == "Formatter" & n \== "NSFormatter" then up = "NSFormatter"; if n == "NSKeyValueMutableSet" then up = "NSMutableSet"; if n == "NSInputStream" | n == "NSOutputStream" then up = "NSStream"; if wordpos(n, "NSURLSessionDataTask NSURLSessionDownloadTask") > 0 then up = "NSURLSessionTask"; if n == "NSURLSessionUploadTask" then up = "NSURLSessionDataTask"; if n == "NSHTTPURLResponse" then up = "NSURLResponse"; if n == "NSMutableURLRequest" then up = "NSURLRequest"; if wordpos(n, "NSKeyedArchiver NSKeyedUnarchiver NSArchiver NSUnarchiver") > 0 then up = "NSCoder"; if n == "NSInvocationOperation" then up = "NSOperation"; if n == "NSCalendarDate" then up = "NSDate"; if n == "NSXMLElement" | n == "NSXMLDocument" then up = "NSXMLNode"; if n == "NSUndoManagerProxy" then up = "NSProxy"; if n == "NSMutableAttributedString" then up = "NSAttributedString"; if n == "NSKeyValueMutableArray" then up = "NSMutableArray"
  if up \== "" then top = self~builtin(up)
  c = .OcClass~new(n, top, .true); classes[n] = c
  if n \== "NSObject" & wordpos(n, "NSString NSMutableString NSNumber NSArray NSMutableArray NSDictionary NSMutableDictionary NSSet NSMutableSet NSNull NSException NSError") > 0 then c~protocols~put("NSCopying")
  if n == "NSObject" then c~protocols~put("NSObject")
  if n == "NSXMLNode" then c~protocols~put("NSCopying")
  if wordpos(n, "NSPredicate NSExpression NSUnit NSMeasurement NSPersonNameComponents NSSortDescriptor") > 0 then do p over .array~of("NSCopying", "NSCoding", "NSSecureCoding"); c~protocols~put(p); end
  return c

::method make private unguarded
  expose parse classes arc
  use strict arg n
  d = parse~classes[n]
  if d == .nil then self~refuse("UNKNOWN_TYPE", "the class" n "is not known here")
  if classes~hasIndex(n) then do
    c = classes[n]
    if \c~builtin then return c
    if d~declared then self~refuse("PARSE", "a class named" n "exists already", d~line)
  end
  else do
    if \d~declared & \d~implemented then return .nil
    if \d~implemented then do; self~note("NOT_IMPLEMENTED", "the class" n "has no @implementation", d~line); end
    if d~bare then self~note("NO_SUPERCLASS", "the class" n "has no superclass: it has no alloc, no init and nothing else of NSObject. Is : NSObject missing?", d~line)
    if d~root then top = .nil; else top = self~make2(d~superName)
    if top \== .nil then if top~builtin then if wordpos(top~name, self~clusterNames) > 0 then self~clustered = .true
    else if wordpos(top~name, "NSObject NSURLProtocol NSException NSError NSProxy NSEnumerator NSOperation NSThread NSValueTransformer NSFormatter NSUnit NSDimension NSUnitConverter NSUnitConverterLinear") = 0 & \self~hasMethod("UNITS_" || top~name) then self~refuse("UNSUPPORTED", "a class of one's own under" top~name, d~line)
    c = .OcClass~new(n, top, .false); classes[n] = c
  end
  do p over d~protocols; if \c~direct~hasItem(p) then c~direct~append(p); c~protocols~put(p); do x over self~protocolsAbove(p); c~protocols~put(x); end; end
  do v over d~ivars
    b2 = 0; if v~items > 3 then b2 = v[4]
    c~ivars~append(.array~of(v[1], v[2], v[3], self~objectType(v[2]) & arc & \v[3]~hasIndex("__weak") & \v[3]~hasIndex("__unsafe_unretained"), v[3]~hasIndex("__weak"), b2))
  end
  do s over d~imeth~allIndexes; c~imeth[s] = d~imeth[s]; d~imeth[s]~cls = c; end
  do s over d~cmeth~allIndexes; c~cmeth[s] = d~cmeth[s]; d~cmeth[s]~cls = c; end
  do i = d~parts~items to 2 by -1; self~slotsOf(c, d~parts[i]); end; self~slotsOf(c, d~parts[1])        /* the last category stands first */
  own = .directory~new; do q over d~props; own[q["name"]] = q; end; there = c~props~allIndexes
  wanted = .array~new; if d~protocols~items > 0 then do; done = .OcNames~new; do p over d~protocols; self~asksFor(p, wanted, done); end; end
  do n2 over d~synths                                      /* @synthesize first: so the ivars stand */
    if own~hasIndex(n2) then self~property(c, d, own[n2])
    else do q over wanted; if q~isA(.directory) then if q["name"] == n2 & \c~props~hasIndex(n2) then self~property(c, d, q, .true); end
  end
  do q over d~props; if \d~synth~hasIndex(q["name"]) then self~property(c, d, q); end
  do q over wanted; if q~isA(.directory) then if \c~props~hasIndex(q["name"]) then self~property(c, d, q, .true); end      /* what a protocol asks for: known, and made only where @synthesize says so */
  at = there~items                                         /* the order of class_copyPropertyList: the extension, the class, the protocols */
  l = .array~new; do q over d~props; if q["ext"] > 0 then l[q["ext"]] = q; end; do q over d~props; if q["ext"] = 0 then l~append(q); end
  do q over l; n2 = q["name"]; if c~props~hasIndex(n2) then if \there~hasItem(n2) then do; at = at + 1; c~props[n2]["at"] = at; there~append(n2); end; end
  do q over wanted
    if q == "NSObject" then do; at = at + 1; c~rootAt = at; iterate; end
    n2 = q["name"]; if c~props~hasIndex(n2) then if \there~hasItem(n2) then do; at = at + 1; c~props[n2]["at"] = at; there~append(n2); end
  end
  do n2 over d~synth~allIndexes                            /* @synthesize of a property of a class above */
    if c~props~hasIndex(n2) then iterate; u = c~up
    do while u \== .nil; if u~props~hasIndex(n2) then do; self~property(c, d, u~props[n2]["said"]); leave; end; u = u~up; end
  end
  do s over d~promised~allIndexes
    m = d~promised[s]
    if d~implemented then if \self~finds(c, m~name, s~left(1) == "+") then self~note("NOT_IMPLEMENTED", s~left(1) || "[" || n m~name || "] is declared and not written", m~line)
  end
  if d~implemented then do pn over c~protocols
    if \parse~protocols~hasIndex(pn) then iterate
    do s over parse~protocols[pn][1]
      if \self~finds(c, s, .false) & \self~finds(c, s, .true) then self~note("PROTOCOL_GAP", n "says it follows" pn "and has no" s, d~line)
    end
  end
  return c

::method asksFor private unguarded                         /* the properties of a protocol, then those above it */
  expose parse
  use strict arg p, wanted, done
  if done~hasIndex(p) then return
  done~put(p); if p == "NSObject" then do; wanted~append(p); return; end
  if \parse~protocols~hasIndex(p) then return
  x = parse~protocols[p]
  if x~hasIndex(4) then do q over x[4]; wanted~append(q); end
  if x~hasIndex(3) then do a over x[3]; self~asksFor(a, wanted, done); end
::method protocolsAbove private unguarded                  /* those a protocol itself follows */
  expose parse
  use strict arg p, seen = (.OcNames~new)
  if parse~protocols~hasIndex(p) then if parse~protocols[p]~hasIndex(3) then do x over parse~protocols[p][3]
    if seen~hasIndex(x) then iterate
    seen~put(x); self~protocolsAbove(x, seen)
  end
  return seen
::method make2 private unguarded
  expose classes
  use strict arg n
  if classes~hasIndex(n) then return classes[n]
  c = self~make(n)
  if c == .nil then self~refuse("UNKNOWN_TYPE", "the class" n "is not known here")
  return c

::method finds private unguarded
  use strict arg c, sel, ofClass
  do while c \== .nil
    if ofClass then do; if c~cmeth~hasIndex(sel) then return .true; end
    else if c~imeth~hasIndex(sel) then return .true
    if c~builtin then if self~native(c~name, sel, ofClass) then return .true
    c = c~up
  end
  return .false

/* the accessors a property asks for, where the author wrote none */
::method property private unguarded
  expose arc
  use strict arg c, d, q, asked = .false
  n = q["name"]; a = q["attrs"]
  if a~hasIndex("class") then return                     /* its accessors are the author's */
  object = self~objectType(q["type"])
  g = n; if a~hasIndex("getter") then g = a["getter"]
  s = "set" || n~left(1)~upper || n~substr(2) || ":"; if a~hasIndex("setter") then s = a["setter"]
  rule = "assign"
  if object then do
    if arc then rule = "strong"
    do r over .array~of("strong", "retain", "copy", "weak", "assign", "unsafe_unretained"); if a~hasIndex(r) then rule = r; end
    if rule == "retain" then rule = "strong"
    if rule == "unsafe_unretained" then rule = "assign"
    if rule == "assign" & q["type"]~left(1) \== "#" & arc then self~note("UNSAFE_PROPERTY", "the property" n "keeps an object without owning it and is not cleared when the object goes: weak would be", q["line"])
    if rule == "strong" & q["type"] == "@NSString" & \a~hasIndex("readonly") then self~note("STRING_NOT_COPIED", "the property" n "is an NSString held strong: a mutable string put in it can change later; copy is the usual form", q["line"])
    if rule == "copy" & q["type"]~left(10) == "@NSMutable" then self~note("COPY_OF_MUTABLE", "the property" n "copies, and a copy is not mutable: changing it will fail", q["line"])
  end
  p = .directory~new
  p["said"] = q; p["name"] = n; p["type"] = q["type"]; p["getter"] = g; p["setter"] = s; p["rule"] = rule; p["readonly"] = a~hasIndex("readonly"); p["atomic"] = \a~hasIndex("nonatomic")
  p["at"] = c~props~items; c~props[n] = p
  p["dynamic"] = d~dynamic~hasIndex(n)
  if p["dynamic"] | \d~implemented then return
  if asked & \d~synth~hasIndex(n) then return
  hasG = c~imeth~hasIndex(g); hasS = c~imeth~hasIndex(s)
  if q~hasIndex("category") then do; if \d~synth~hasIndex(n) then return; end      /* clang makes nothing for a property of a category */
  else if hasG | hasS then do; hasG = .false; hasS = .false; do x over d~parts[1]; if x[1] == "-" then do; if x[2] == g then hasG = .true; if x[2] == s then hasS = .true; end; end; end
  iv = "_" || n; if d~synth~hasIndex(n) then iv = d~synth[n]
  if hasG & (hasS | p["readonly"]) & \d~synth~hasIndex(n) then return
  p["ivar"] = iv
  there = .false
  do v over c~ivars; if v[1] == iv then there = .true; end
  at = .set~new; made = ""; if a~hasIndex("=said") then do; at~put("=" || a["=said"]); made = a["=made"]; end
  if \there then do                                       /* the made ones stand behind the written ones, the smaller first */
    w = self~evSize(q["type"]); i = c~ivars~items; do while i > 0; v = c~ivars[i]; if \v[3]~hasIndex("#made") then leave; if self~evSize(v[2]) <= w then leave; i = i - 1; end
    at~put("#made"); v = .array~of(iv, q["type"], at, object & (rule == "strong" | rule == "copy") & arc, rule == "weak"); if i = 0 then c~ivars~insert(v, .nil); else c~ivars~insert(v, i)
  end
  if \hasG then do; m = .OcDef~new(g, "getter", q["type"], .array~new, .nil, q["line"]); m~as = made; m~cls = c; m~prop = p; self~madeFor(c, m); end
  if \hasS & \p["readonly"] then do; m = .OcDef~new(s, "setter", "void", .array~of(.array~of(q["type"], n, .set~of("=" || word(made q["type"], 1)))), .nil, q["line"]); m~cls = c; m~prop = p; self~madeFor(c, m); end

::method slotsOf private unguarded
  use strict arg c, part
  do x over part
    if x[1] == "-" then do; t = c~imeth; l = c~islots; end; else do; t = c~cmeth; l = c~cslots; end
    n = x[2]; live = .false; if t~hasIndex(n) then live = t[n] == x[3]
    if \live then do; t = .directory~new; t[n] = x[3]; x[3]~cls = c; end
    l~append(.array~of(t, n))
  end
/* a method made for a property: the class's own, so one of a category goes before it */
::method madeFor private unguarded
  use strict arg c, m
  n = m~name; t = c~imeth; if t~hasIndex(n) then t = .directory~new; t[n] = m; c~islots~append(.array~of(t, n))

::method classNamed unguarded
  expose classes
  use strict arg n
  return classes[n]

::method addClass unguarded
  expose classes
  use strict arg c
  classes[c~name] = c
::method objectType unguarded
  use strict arg t
  return "@?"~pos(t~left(1)) > 0

/* ---- objects and who keeps them ---- */
::method create unguarded
  expose live nextId line
  use strict arg cls
  if cls~isA(.string) then cls = self~classNamed(cls)
  nextId = nextId + 1
  o = .OcObject~new(cls, line, nextId)
  live[o] = 1; self~markTouched(o); self~event("ALLOC", self~called(o), "", 1)
  c = cls
  do while c \== .nil
    do v over c~ivars
      x = .OcCell~new(v[2], v[1]); x~owned = v[4]; x~weak = v[5]; if v~items > 5 then x~bits = v[6]; self~zero(x); x~home = o; if self~keepJournal then if "{^"~pos(v[2]~left(1)) > 0 then self~flows(o)
      o~ivars[v[1]] = x; if v[1] == "isa" & v[2] == "#" then x~v = cls
    end
    c = c~up
  end
  return o

/* its text hangs on places that others write */
::method flows private unguarded
  expose fluid
  use strict arg o
  fluid[o] = 1

/* created here for someone else: gone with the statement or the pool,
   unless kept */
::method fresh unguarded
  use strict arg o
  self~later(o)
  return o

::method later unguarded
  expose arc temps pools
  use strict arg o
  if \o~isA(.OcObject) then return
  if o~rc < 0 then return
  if arc then temps~append(o)
  else do
    if pools~items = 0 then do; self~note("NO_POOL", "autoreleased with no @autoreleasepool round it: it is never freed"); return; end
    pools~lastItem~append(o)
  end

::method fromPool unguarded                               /* without ARC: out of the pool again, and let go */
  expose pools
  use strict arg o
  if \o~isA(.OcObject) then return; if self~arc | pools~items = 0 then return; q = pools~lastItem
  do i = q~items to 1 by -1; if q[i] == o then do; q~delete(i); self~drop(o); return; end; end
::method untilPool private unguarded                       /* __autoreleasing under ARC */
  expose pools
  use strict arg o
  if o~rc < 0 | pools~items = 0 then return
  pools~lastItem~append(o)
/* a pointer into it was asked for: ARC keeps it until the pool ends, and without one for ever */
::method lasting unguarded
  expose arc
  use strict arg o
  if \arc | \o~isA(.OcObject) then return
  if o~rc < 0 | o~dead | o~dying then return
  self~keep(o); self~untilPool(o)
::method keep unguarded
  expose arc
  use strict arg o
  if \o~isA(.OcObject) then return
  if o~rc < 0 then return
  if o~dying & \o~dead then return
  if o~dead then self~refuse("USE_AFTER_FREE", "retain sent to" self~article(o~cls~name) "that is already gone")
  o~rc = o~rc + 1
  self~counted(o, "kept")
  if \arc then if o~data~isA(.OcBlock) then if o~data~stack == "literal" then self~risen(o)

::method drop unguarded
  expose arc
  use strict arg o
  if \o~isA(.OcObject) then return
  if o~rc < 0 then return
  if o~dying & \o~dead then return
  if o~dead then self~refuse("OVER_RELEASE", "release sent to" self~article(o~cls~name) "made on line" o~line "that is already gone: one release too many")
  o~rc = o~rc - 1
  self~counted(o, "let go")
  if o~rc = 0 then self~destroy(o)
  else if \arc then if o~rc = 1 then if o~data~isA(.OcBlock) then if o~data~stack == "copied" then self~fallen(o)

::method counted private unguarded
  expose keepLedger steps line
  use strict arg o, what
  self~markTouched(o)
  if self~keepTrace | self~keepJournal then do; k = "RETAIN"; was = o~rc - 1; if what == "let go" then do; k = "RELEASE"; was = o~rc + 1; end; self~event(k, self~called(o), was, o~rc); end
  if o~counts == .nil then o~counts = .array~new
  if keepLedger | o~counts~items < 40 then o~counts~append(.array~of(steps, line, what, o~rc))

::method destroy private unguarded
  expose live arc
  use strict arg o
  if o~weakCells~items > 0 then self~clearWeak(o)
  o~dying = .true; if \o~cls~builtin then if self~keepJournal then do; if self~inCall~isA(.array) then self~markTouched(self~inCall[1]); end
  if o~watchers \== .nil then if o~watchers~items > 0 then self~note("OBSERVED_TO_THE_END", self~article(o~cls~name) "made on line" o~line "is freed while" o~watchers~items "observer(s) still watch it: older systems throw here")
  if arc then do
    c = o~cls
    do while c \== .nil
      if c~imeth~hasIndex("dealloc") then self~callMethod(.OcV~new("@", o), c, c~imeth["dealloc"], .array~new)
      c = c~up
    end
    self~finish(o)
  end
  else do
    m = .nil; c = o~cls
    do while c \== .nil; if c~imeth~hasIndex("dealloc") then do; m = c~imeth["dealloc"]; leave; end; c = c~up; end
    if m == .nil then self~finish(o)
    else do
      self~callMethod(.OcV~new("@", o), c, m, .array~new)
      if \o~dead then do; self~note("NO_SUPER_DEALLOC", "-[" || c~name "dealloc] does not end with [super dealloc]: the memory is never given back", m~line); self~finish(o); end
    end
  end

::method clearWeak private unguarded
  use strict arg o
  do c over o~weakCells; if c~v == o then do; c~v = .nil; self~markTouched(c~home); end; end
  o~weakCells = .array~new

/* the object's own holdings let go */
::method finish unguarded
  expose live arc fluid
  use strict arg o
  if o~dead then return; if o~cls~builtin then self~finishing(o)
  fluid~remove(o); self~markTouched(o)
  o~dead = .true; live~remove(o); self~event("FREE", self~called(o)); self~unlend(o, 0)
  if arc then do
    c = o~cls
    do while c \== .nil
      do v over c~ivars; self~letGo(o~ivars[v[1]]); end
      c = c~up
    end
  end
  do x over self~parts(o); self~drop(x); end
  if o~tied \== .nil then do x over o~tied~allItems; if x[2] then self~drop(x[1]); end

/* what the data of a Foundation object or a block keeps */
::method parts unguarded
  use strict arg o
  r = .array~new; d = o~data
  select
    when d~isA(.OcBlock) then do
      do c over d~cells~allItems
        if c~shared then do; c~holds = c~holds - 1; if c~holds = 0 then self~letGo(c); end
        else if c~owned then if c~v \== .nil then r~append(c~v)
      end
    end
    when d~isA(.array) & o~cls~name \== "NSAutoreleasePool" then do x over d; r~append(x); end
    when d~isA(.OcTable) then do; do x over d~keys; r~append(x); end; do x over d~values; r~append(x); end; end
    when d~isA(.directory) then do
      do x over d~allItems; if x~isA(.OcObject) then r~append(x); end
      if d~hasIndex("held") then r~appendAll(d["held"])
      if d~hasIndex("cells") then do w over d["cells"]; seen = .nil; do c over w; if c \== seen & c~owned & c~v~isA(.OcObject) then r~append(c~v); seen = c; end; end
      if o~cls~name == "NSInvocation" then if d["kept"] then do                /* retainArguments */
        if d["target"]~v~isA(.OcObject) then r~append(d["target"]~v)
        do x over d["args"]; if x~isA(.OcV) then if x~v~isA(.OcObject) then r~append(x~v); end
      end
    end
    otherwise nop
  end
  r~appendAll(self~partsMore(o)); return r

::method letGo private unguarded
  use strict arg c
  if \c~alive then return
  c~alive = .false
  if c~v~isA(.array) then if "{["~pos(c~t~left(1)) > 0 then do x over c~v; self~letGo(x); end
  if c~v~isA(.OcStruct) then do x over c~v~cells~allItems; self~letGo(x); end
  if c~owned & c~v~isA(.OcObject) then do; o = c~v; self~drop(o); end

/* ---- places ---- */
::method zero unguarded
  use strict arg c
  c~set = .true; k = c~t~left(1)
  select
    when k == "{" then if c~v == .nil then self~seat(c, self~newStruct(c~t, .true)); else do; c~v~pad = .directory~new; do f over c~v~order; self~zero(c~v~cells[f]); end; if c~v~pool \== .nil then self~clearPool(c~v); end
    when k == "[" then if c~v == .nil then self~seat(c, self~newArray(c~t, c~name, .true)); else do x over c~v; self~zero(x); end
    when "@?#:^!MPVY"~pos(k) > 0 | c~t == "cstr" then do; c~v = .nil; if c~home2 \== .nil then self~toUnion(c); end
    otherwise do; c~v = 0; if c~home2 \== .nil then self~toUnion(c); end
  end

/* an array or a struct becomes the value of its cell */
::method seat unguarded
  use strict arg c, v
  c~v = v; v~owner = c; c~set = .true
::method layoutOf unguarded
  expose parse
  use strict arg n
  return parse~layout~whole("{" || n || "}")
::method newStruct unguarded
  expose structs arc
  use strict arg t, zeroed = .false, many = 0
  n = t~substr(2, t~length - 2); s = .OcStruct~new(n); groups = .directory~new; i = 0; if zeroed then s~pad = .directory~new
  do f over self~fieldsOf(n)
    i = i + 1
    if f~items > 3 then if f[2] == "" then iterate         /* bits that only keep a distance */
    of = f[1]; if many > 0 then if (of~left(3) == "[1]" | of~left(3) == "[0]") & i = self~fieldsOf(n)~items then of = "[*]" || of~substr(4)      /* char text[1]; at the end, and more memory */
    if of~pos("#") > 0 | of~left(3) == "[*]" then do; if of~pos("typeof#") > 0 then of = self~settledType(of); if of~left(3) == "[*]" then of = "[" || many || "]" || of~substr(4); end
    c = .OcCell~new(of, f[2]); c~within = s; c~nth = i; c~owned = arc & self~objectType(of); if f~items > 3 then c~bits = f[4]
    if zeroed | c~owned then self~zero(c)
    else if "{["~pos(of~left(1)) > 0 then self~seat(c, self~blank(of, f[2]))
    s~add(c)
    if f[2]~left(1) == "#" then do w over c~v~cells~allIndexes; if \s~cells~hasIndex(w) then s~cells[w] = c~v~cells[w]; end      /* its fields are ours */
    if f[3] > 0 then do
      if arc then if "@?"~pos(f[1]~left(1)) > 0 then self~refuse("UNSUPPORTED", "a union with" self~words(f[1]) "in it")
      if \groups~hasIndex(f[3]) then groups[f[3]] = .array~new; groups[f[3]]~append(c)
    end
  end
  do g over groups~allItems; do c over g
    o = .array~new; do x over g; if x \== c then o~appendAll(self~leaves(x)); end
    do x over self~leaves(c); if x~siblings == .nil then x~siblings = o; else x~siblings = x~siblings~union(o); end
  end; end
  if groups~items > 0 then self~united(s)
  return s

::method leaves private unguarded
  use strict arg c
  if "{["~pos(c~t~left(1)) = 0 then return .array~of(c)
  r = .array~new; l = c~v; if l~isA(.OcStruct) then do; l = .array~new; do n over c~v~order; l~append(c~v~cells[n]); end; end
  do x over l; r~appendAll(self~leaves(x)); end
  return r
::method newArray private unguarded
  expose arc
  use strict arg t, name, zeroed = .false, many = 0
  parse var t "[" n "]" of
  a = .OcRun~make(of); if n == "*" then n = many
  if n > 1000 then do; w = n; x = of; do while x~left(1) == "["; parse var x "[" k "]" x; if k \== "*" then w = w * k; end; if w > self~cellLimit then self~refuse("MEMORY", name "with" w "elements is more than this interpreter gives (cellLimit" self~cellLimit || ")"); end
  do i = 1 to n
    c = .OcCell~new(of, name || "[" || (i - 1) || "]"); c~within = a; c~nth = i; c~owned = arc & self~objectType(of)
    if zeroed | c~owned then do; if many > 0 & of~left(1) == "{" then self~seat(c, self~newStruct(of, zeroed, many)); else self~zero(c); end
    else if of~left(1) == "{" then self~seat(c, self~newStruct(of, .false, many))
    else if of~left(1) == "[" then self~seat(c, self~newArray(of, c~name))
    a~append(c)
  end
  return a

::method blank private unguarded
  use strict arg t, name
  if t~left(1) == "{" then return self~newStruct(t)
  return self~newArray(t, name)

::method load unguarded
  expose keepTrace keepJournal
  use strict arg c
  if \c~alive then self~gone(c)
  if c~set then nop
  else do
    if c~home2 \== .nil then self~fromUnion(c)
    if \c~set then if c~siblings \== .nil then do x over c~siblings; if x~set then do; v = self~asBytes(c); if v \== .nil then return v; end; end
    if \c~set then self~refuse("UNINITIALIZED", c~name "is read before it is given a value")
  end
  self~touch(c, .false)
  if keepTrace | keepJournal then do
    w = c~name; if c~home \== .nil then w = c~home~cls~name || "(line" c~home~line || ")." || c~name
    x = self~say(c); self~event("READ", w, x, x)
  end
  if c~t~left(1) == "[" then return .OcV~new("^" || c~t~substr(c~t~pos("]") + 1), .OcPtr~new(c~v, 1))
  if c~bits > 0 & c~bits < 33 then if \(c~bits = 32 & c~t~left(1) == "u") then return .OcV~new("int", c~v)      /* C makes an int of it */
  return .OcV~new(c~t, c~v)

::method store unguarded
  expose arc
  use strict arg c, x
  if \c~alive then self~gone(c)
  v = self~convert(x, c~t); if c~bits > 0 then v = self~cutTo(c, v)
  if c~siblings \== .nil then do u over c~siblings; u~set = .false; u~v = .nil; end
  self~touch(c, .true); self~wrote(c, v); self~markTouched(c~home)
  if c~t~left(1) == "{" then do
    if c~v == .nil then self~seat(c, self~copyStruct(v))
    else if c~v \== v then self~pour(v, c~v)               /* the cells stay: a pointer may stand on one */
    c~set = .true; return
  end
  if v~isA(.array) then do                              /* an array inside a struct */
    do i = 1 to v~items; if v[i]~set then self~store(c~v[i], .OcV~new(v[i]~t, v[i]~v)); end
    return
  end
  old = c~v
  if c~owned & v~isA(.OcObject) then self~keep(v)
  if c~weak & v~isA(.OcObject) then do
    if v~dying then v = .nil
    else do; self~living(v); v~weakCells~append(c); end
  end
  c~v = v; c~set = .true
  if c~home2 \== .nil then self~toUnion(c)
  if c~owned & old~isA(.OcObject) then self~drop(old)

::method cutTo private unguarded                       /* a bit field keeps its low bits */
  use strict arg c, v
  w = v // 2 ** c~bits; if w < 0 then w = w + 2 ** c~bits
  if c~t~left(1) \== "u" & c~t \== "bool" then if w >= 2 ** (c~bits - 1) then w = w - 2 ** c~bits
  if w \= v then self~note("BITS_CUT", c~name "has" c~bits "bits:" v "becomes" w)
  return w
::method copyStruct private unguarded
  use strict arg s
  n = self~newStruct("{" || s~name || "}")
  self~pour(s, n)
  return n
/* the values of one struct into the cells of another */
::method pour private unguarded
  use strict arg from, to
  to~pad = .nil; if from~pad \== .nil then to~pad = from~pad~copy
  if from~pool \== .nil & to~pool \== .nil then do             /* a union goes as its bytes */
    a = from~pool; b = to~pool; b[1]~overlay(a[1]~string, 1); b[2]~overlay(a[2]~string, 1)
    do i = 1 to a[3]~items; c = a[3][i][1]; d = b[3][i][1]; if c~set then self~wrote(d, c~v); self~markTouched(d~home); d~set = c~set; d~v = c~v; end
    return
  end
  do f over from~order
    c = from~cells[f]; d = to~cells[f]; if c~home2 \== .nil then if \c~set then self~fromUnion(c)      /* a member of a union that was not looked at yet */
    if c~home2 \== .nil & c~siblings == .nil then do; self~sharePart(c, d); d~set = c~set; d~v = c~v; end
    else if c~set then do; if c~t~left(1) == "[" then self~pourAll(c~v, d~v); else self~store(d, .OcV~new(c~t, c~v)); end
    else if d~set & d~siblings == .nil then do; d~set = .false; d~v = .nil; end
  end
::method sharePart private unguarded                        /* a cell of which only some bytes are known */
  use strict arg c, d
  h = c~home2; d~home2 = .array~of(.mutableBuffer~new(h[1]~string), h[2], .mutableBuffer~new(h[3]~string)); d~set = .false; d~v = .nil
::method pourAll private unguarded
  use strict arg from, to
  do i = 1 to min(from~items, to~items)
    c = from[i]; d = to[i]; if c~home2 \== .nil then if \c~set then self~fromUnion(c)
    if c~t~left(1) == "[" then self~pourAll(c~v, d~v)
    else if c~t~left(1) == "{" then self~pour(c~v, d~v)
    else if c~home2 \== .nil & c~siblings == .nil then do; self~sharePart(c, d); d~set = c~set; d~v = c~v; end
    else if c~set then self~store(d, .OcV~new(c~t, c~v))
    else if d~set then do; d~set = .false; d~v = .nil; end
  end
/* a member of a union, out of the bytes of the one written last */
::method asBytes private unguarded
  use strict arg c
  if c~within == .nil then return .nil
  r = self~rootOf(.OcPtr~new(.array~of(c), 1)); g = self~gather(r[1], r[2], self~evSize(c~t))
  if g[2]~verify("1") > 0 then return .nil
  return .OcV~new(c~t, self~ofBytes(g[1], c~t))

::method living unguarded
  use strict arg o
  if o~isA(.OcObject) then if o~dead then self~refuse("USE_AFTER_FREE", self~article(o~cls~name) "made on line" o~line "is used after it was freed")

/* ---- types ---- */
::method whole unguarded
  use strict arg t
  return wordpos(t, "int long bool ulong uint char uchar short ushort int128 uint128") > 0

::method number unguarded
  use strict arg t
  return self~whole(t) | t == "double" | t == "float"

/* a whole number brought into a type: C keeps the low bits */
::method wrap unguarded
  use strict arg v, t
  r = .OcInt~range(t)
  if v >= r[1] & v <= r[2] then return v
  size = r[2] - r[1] + 1
  v = (v - r[1]) // size
  if v < 0 then v = v + size
  return v + r[1]

::method convert unguarded
  use strict arg x, t
  f = x~t; v = x~v
  if v~isA(.OcRaw) then do; v = self~shaped(v, t); if \v~isA(.OcRaw) then return v; end
  if f == t then return v
  k = t~left(1)
  if self~number(t) then do
    if v == .nil then return 0
    if \self~number(f) then do
      if t == "bool" then return 1          /* a pointer that is not nil is true */
      self~refuse("TYPE", self~words(f) "is used as" self~words(t))
    end
    if t == "bool" then do
      if self~whole(f) & v \= 0 & v // 256 = 0 then self~note("BOOL_NARROWED", "BOOL is made from" v || ": where BOOL is a char, as on older Apple systems, only the low byte stays, and that is NO")
      return v \= 0
    end
    if t == "double" then do; if self~whole(f) then if abs(v) > 9007199254740992 then return .OcFloat~round(v); return v; end
    if t == "float" then return .OcFloat~round(v, 24)
    if self~whole(f) then return self~wrap(v, t)
    if wordpos(v, "INF -INF NAN") > 0 then self~refuse("UB_CONVERSION", "the double" .OcFloat~named(v) "does not fit" self~words(t) || ", and C does not say what happens")
    numeric digits 1100; v = v % 1; numeric digits 60; r = .OcInt~range(t)
    if v < r[1] | v > r[2] then self~refuse("UB_CONVERSION", "the double" .OcFloat~shortest(x~v) "does not fit" self~words(t) || ", and C does not say what happens")
    return v
  end
  if "@?#"~pos(k) > 0 then do
    if v == .nil then return .nil
    if v~isA(.OcObject) | v~isA(.OcClass) then return v
    if self~number(f) then if v = 0 then return .nil
    self~refuse("TYPE", self~words(f) "is used as an object" || ": @(..) would box it")
  end
  if k == "{" then self~refuse("TYPE", self~words(f) "is used as" self~words(t))
  if v == .nil then if t == "M" | t == "V" | t == "Y" | t == "P" then return .nil      /* NULL for a Method, an Ivar, a property, a protocol */
  if k == "!" then do
    if v == .nil then return .nil
    if v~isA(.OcFn) then return v
    if self~number(f) then do; if v = 0 then return .nil; if v = 1 | v = -1 then return .OcWild~new(v // 2 ** 64); end      /* SIG_IGN, SIG_ERR */
    if v~isA(.OcWild) then return v
    self~refuse("TYPE", self~words(f) "is used as a pointer to a function")
  end
  if t == ":" then do; if v == .nil | f == ":" then return v; self~refuse("TYPE", self~words(f) "is used as a selector"); end
  if t == "cstr" | k == "^" then do
    if v == .nil then return .nil
    if self~number(f) then if v = 0 then return .nil
    if v~isA(.OcPtr) then do                                /* the cells must be of the type it says */
      if t == "^void" then return v
      of = t~substr(2); if t == "cstr" then of = "char"; e = self~elemOf(v)
      if e == of | e == "" | (t == "cstr" & e == "uchar") then return v
      return self~retype(v, of)
    end
    if v~isA(.OcFn) then do; if t == "^void" | f == "^void" then return v; self~refuse("TYPE", "a pointer to a function is used as" self~words(t)); end
    if t == "^void" then return v
    if v~isA(.string) & t == "cstr" & f == "^void" then return v
    if v~isA(.string) & \self~number(f) & f \== ":" & f \== "P" then return self~retype(self~asPointer(v), t~substr(2))      /* a text, perhaps by way of void * */
    if f == "^void" then return v
    self~refuse("TYPE", self~words(f) "is used as" self~words(t))
  end
  if t == "void" then return .nil
  self~refuse("TYPE", self~words(f) "is used as" self~words(t))

::method words unguarded
  use strict arg t
  k = t~left(1)
  select
    when t == "@" then return "an object"
    when k == "@" then return self~article(t~substr(2))
    when k == "?" then return "a block"
    when k == "~" then return "a function"
    when k == "#" then return "a class"
    when t == ":" then return "a selector"
    when k == "!" then return "a pointer to a function"
    when t == "M" then return "a Method"
    when t == "N" then return "an NSDecimal"
    when t == "cstr" then return "a C string"
    when k == "^" then return "a pointer"
    when k == "{" then do; n = t~substr(2, t~length - 2); if n~left(9) == "anonymous" then return "a struct without a name"; if n~pos("'") > 0 then n = n~left(n~pos("'") - 1); return "a struct" n; end
    when k == "[" then return "a C array"
    when t == "void" then return "nothing (void)"
    when t == "bool" then return "a BOOL"
    when k == "u" then return "an unsigned" t~substr(2)
    otherwise return self~article(t)
  end

::method article unguarded
  use strict arg w
  if "aeioAEIO"~pos(w~left(1)) > 0 | w~left(2) == "NS" then return "an" w
  return "a" w

::method truth unguarded
  use strict arg x
  if x~v == .nil then return .false
  if self~number(x~t) then return x~v \= 0
  if x~t == "void" then self~refuse("TYPE", "a condition with no value")
  return .true

/* ---- calls ---- */
::method callFunction unguarded
  expose frames depth depthLimit
  use strict arg f, args
  if self~hasDummy(f~name) then return self~playDummy(f~name, f~ret)
  if self~callsWatched then do; x = self~watched(f~name, f~ret, args, ""); if x \== .nil then return x; end
  if f~more & args~items > f~params~items then nop
  else if args~items \= f~params~items then self~refuse("ARGUMENTS", f~name "takes" f~params~items "argument(s) and is given" args~items)
  return self~enter(f, .nil, .nil, args)

::method callMethod unguarded
  expose frames line
  use strict arg r, c, m, args, sel = (m~name)
  if m~kind == "native" then return self~callNative(m~cls, m~name, r, args, m~prop)
  if m~kind == "imp" then do
    a = .array~of(r, .OcV~new(":", sel)); a~appendAll(args)
    return self~callFn(m~body, a)
  end
  if m~kind == "getter" then do
    x = r~v~ivars[m~prop["ivar"]]
    if x == .nil then self~refuse("INTERNAL", "no ivar" m~prop["ivar"])
    self~quiet(m~prop["atomic"]); v = self~load(x); self~quiet(.false)
    if v~v~isA(.OcObject) then do
      self~heldBriefly(v~v)
      if m~prop["atomic"] & \self~arc then do; self~keep(v~v); self~later(v~v); end      /* an atomic one: [[x retain] autorelease] */
    end
    return v
  end
  if m~kind == "setter" then do; self~quiet(m~prop["atomic"]); self~setProperty(r~v, m~prop, args[1]); self~quiet(.false); return .OcV~new("void", .nil); end
  if m~body == .nil then self~refuse("NOT_IMPLEMENTED", m~name "has no body")
  if m~cls~isA(.OcClass) then c = m~cls
  return self~enter(m, r, c, args, sel)

/* ARC keeps what a strong property answers until the statement is done */
::method heldBriefly private unguarded
  expose arc temps
  use strict arg o
  if \arc then return
  if o~rc < 0 | o~dying | o~dead then return
  o~rc = o~rc + 1; temps~append(o); self~markTouched(o)

::method setProperty private unguarded
  expose arc
  use strict arg o, p, x
  c = o~ivars[p["ivar"]]
  v = self~convert(x, c~t)
  if v == .nil then nop
  else if p["rule"] == "copy" then do
    v = self~copyOf(v)
    if arc then self~store(c, .OcV~new(c~t, v))
    else do; old = c~v; c~v = v; self~markTouched(o); self~drop(old); end
    return
  end
  if arc | \self~objectType(c~t) | p["rule"] == "assign" | p["rule"] == "weak" then do; self~store(c, .OcV~new(c~t, v)); return; end
  self~keep(v); old = c~v; c~v = v; self~markTouched(o); self~drop(old)

/* a copy its receiver owns: ARC has it in the statement's keeping as well */
::method copyOf unguarded
  use strict arg o
  r = self~send(.OcV~new("@", o), "copy", .array~new)
  return r~v

::method enter private unguarded
  expose frames depth depthLimit arc line temps level levelLimit callDeep idle
  use strict arg f, r, c, args, sel = (f~name)
  unused = idle == 1; idle = .nil
  if levelLimit > 0 then if level + callDeep > levelLimit then if self~roomElsewhere then do; if unused then idle = 1; return self~onward2("ENTER", .array~of(f, r, c, args, sel)); end
  began = level; level = level + callDeep + 7; callDeep = 4
  if levelLimit > 0 then if f~walked == .nil then do; f~walked = .true; self~sound(f~body, 0); end
  depth = depth + 1
  if depth > depthLimit then self~refuse("STACK_DEPTH", "more than" depthLimit "calls deep, where this interpreter stops")
  fr = .OcFrame~new(f~name, r, c); fr~ret = f~ret; fr~sel = sel; from = line; fr~calledAt = line
  frames~append(fr)
  s = fr~open
  if r \== .nil then do
    x = .OcCell~new("@", "self"); x~owned = arc; s~add(x); self~store(x, r)
  end
  i = 0
  do p over f~params
    i = i + 1; of = p[1]; if of~pos("?") > 0 then if of~pos("[?") > 0 then of = self~settledType(of)
    x = .OcCell~new(of, p[2]); x~owned = arc & self~objectType(of)
    s~add(x); self~store(x, args[i])
  end
  if f~more then self~restOf(fr, s, args, i)
  how = self~exec(f~body)
  if how == "G" then self~refuse("UNSUPPORTED", "goto" fr~target || ": there is no such label around it")
  v = .OcV~new("void", .nil)
  if how == "R" then v = fr~value
  else if f~ret \== "void" & f~name \== "main" then do; fr~missing = .true; end
  if f~name == "main" & how \== "R" then v = .OcV~new("int", 0)
  self~closeTo(fr, 0); level = began
  if fr~borrowed \== .nil then do x over fr~borrowed; self~giveBack(x); end
  frames~delete(frames~items); depth = depth - 1; line = from
  if fr~missing then if \unused then self~refuse("NO_RETURN", "the end of" f~name "is reached without a return, and it owes" self~words(f~ret))
  if arc & v~v~isA(.OcObject) then if v~v~rc >= 0 & \v~v~dying then temps~append(v~v)
  return v

::method restOf private unguarded                          /* what ... stands for, as C hands it over */
  expose arc
  use strict arg fr, s, args, i
  fr~more = .array~new
  do i = i + 1 to args~items
    a = args[i]; t = a~t; if t == "float" then t = "double"; if wordpos(t, "bool char uchar short ushort") > 0 then t = "int"
    x = .OcCell~new(t, "..." || i); x~owned = arc & self~objectType(t); s~add(x); self~store(x, a); fr~more~append(x)
  end
  fr~more~append(.OcCell~new("int", "...end"))
::method callBlock unguarded
  use strict arg b, args
  if b \== .nil then if b~data~isA(.directory) then if b~data~hasIndex("work") then return self~carryCalled(b, args)
  was = self~coding; self~coding = .false; v = self~runBlock(b, args); self~coding = was
  return v
::method runBlock private unguarded
  expose frames depth depthLimit arc line temps level levelLimit callDeep
  use strict arg b, args
  if levelLimit > 0 then if level + callDeep + 8 > levelLimit then if self~roomElsewhere then return self~onward2("RUNBLOCK", .array~of(b, args))
  if b == .nil then self~refuse("NIL_BLOCK", "a block that is nil is called: the program would crash here. Sending a message to nil is harmless, calling a nil block is not")
  self~living(b)
  if \b~data~isA(.OcBlock) then self~refuse("TYPE", self~article(b~cls~name) "is called as a block")
  k = b~data; n = k~node
  more = .false; if n~b~isA(.OcParams) then more = n~b~more
  if args~items \= n~b~items & \(more & args~items > n~b~items) then self~refuse("ARGUMENTS", "a block that takes" n~b~items "argument(s) is given" args~items)
  began = level; level = level + callDeep + 12; callDeep = 4
  if levelLimit > 0 then if n~walked == .nil then do; n~walked = .true; self~sound(n~c, 0); end
  depth = depth + 1
  if depth > depthLimit then self~refuse("STACK_DEPTH", "more than" depthLimit "calls deep, where this interpreter stops")
  from = line
  me = .nil; if k~cells~hasIndex("self") then me = .OcV~new("@", k~cells["self"]~v)
  fr = .OcFrame~new("a block", me, k~defCls); fr~ret = n~a; fr~block = .true; fr~calledAt = from
  frames~append(fr)
  s = fr~open; self~holdIn(s, b); s~names = k~cells~copy
  s = fr~open
  i = 0
  do p over n~b
    i = i + 1
    x = .OcCell~new(p[1], p[2]); x~owned = arc & self~objectType(p[1])
    s~add(x); self~store(x, args[i])
  end
  if more then self~restOf(fr, s, args, i)
  how = self~exec(n~c)
  v = .OcV~new("void", .nil); if how == "R" then v = fr~value
  self~closeTo(fr, 0); level = began
  frames~delete(frames~items); depth = depth - 1; line = from
  if arc & v~v~isA(.OcObject) then if v~v~rc >= 0 & \v~v~dying then temps~append(v~v)
  return v

/* ---- a µMI gives an activity one stack of 512 KiB, enough for some 45 calls,
   and has three activities more. When a stack is nearly full the call goes on
   in another activity, and this one waits for it: nothing runs side by side.
   Every method is unguarded for this. level counts the methods of Rexx that
   are open on this stack, as near as it matters. ---- */
::attribute levelLimit unguarded
::method roomElsewhere private unguarded
  expose others
  return others < 3
::method onward2 private unguarded
  expose others level callDeep
  use strict arg name, args
  was = level; deep = callDeep; others = others + 1; level = 0; callDeep = 4
  m = .Message~new(self, "TRAPPED", "I", name, args); m~start; x = m~result
  others = others - 1; level = was; callDeep = deep
  if x~items = 1 then return x[1]
  raise syntax (x[2]) array(x[3], x[4])                /* what went wrong there goes wrong here */
/* a thread that waits is a coroutine (OcCrew.cls): this is what it has for itself */
::method ownState unguarded
  expose frames depth temps pools level callDeep line uncatchable leap idle entering thrown
  use strict arg new = .nil
  old = .array~of(frames, depth, temps, pools, level, callDeep, line, uncatchable, leap, idle, entering, thrown)
  if new \== .nil then do; frames = new[1]; depth = new[2]; temps = new[3]; pools = new[4]; level = new[5]; callDeep = new[6]; line = new[7]; uncatchable = new[8]; leap = new[9]; idle = new[10]; entering = new[11]; thrown = new[12]; end
  return old
::method freshState unguarded                              /* a thread begins where it was begun, with nothing to give back */
  expose frames depth pools line
  p = .array~new; if pools~items > 0 then p~append(pools~lastItem)
  return .array~of(frames~copy, depth, .array~new, p, 0, 4, line, .false, "", .nil, .false, .nil)
::method oneMore unguarded                                 /* another activity, if there may be one: a µMI has three beside the first and falls over at the fourth */
  expose others levelLimit
  use strict arg n
  if n > 0 then if (levelLimit > 0 & others >= 3) | others >= 500 then return .false; others = others + n; return .true
/* where something failed first: a method that raises it again hides that */
::constant relays "ATTEMPT CREWTASK DO_SYNC HANDOVER INLINE LEAPING ONWARD2 RUNTASK STRETCH"
::method remember unguarded
  expose deepFrames
  use strict arg c
  if \c~isA(.directory) then return; f = c~stackFrames; if f~items = 0 then return; if wordpos(f[1]~name, self~relays) = 0 then deepFrames = f
::method deepSeen private unguarded
  expose deepFrames
  use strict arg f
  if f~items = 0 | \var("deepFrames") then return f; if wordpos(f[1]~name, self~relays) > 0 then return deepFrames; return f
::method trapped unguarded
  use strict arg name, args
  signal on syntax name bad
  return .array~of(self~sendWith(name, args))
bad:
  c = condition("O"); a = c~additional; x = ""; y = ""; self~remember(c)
  if a~isA(.array) then do; if a~hasIndex(1) then x = a[1]; if a~hasIndex(2) then y = a[2]; end
  return .array~of(.nil, c~code, x, y)
/* how deep in its statement each call stands: found once for each body */
::method sound private unguarded
  use strict arg n, d
  if n~isA(.array) then do; do x over n; if \x~isA(.string) then self~sound(x, d); end; return; end
  if \n~isA(.OcN) then return
  if n~k == "blk" then return
  if n~k == "msg" | n~k == "call" then n~deep = d + 1
  self~sound(n~a, d + 2); self~sound(n~b, d + 2); self~sound(n~c, d + 2); self~sound(n~d, d + 2)

/* kept while a scope lasts, however it ends */
::method holdIn private unguarded
  use strict arg s, o
  x = .OcCell~new("@", "self"); x~owned = .true; s~order~append(x)
  self~keep(o); x~v = o; x~set = .true

/* scopes ended, the last first, their variables let go in reverse */
::method closeTo private unguarded
  use strict arg fr, n
  do while fr~scopes~items > n
    s = fr~scopes~lastItem
    if s~tidy \== .nil then do; l = s~tidy; s~tidy = .nil; do i = l~items to 1 by -1; self~callFunction(l[i][2], .array~of(.OcV~new("^" || l[i][1]~t, .OcPtr~new(.array~of(l[i][1]), 1)))); end; end
    do i = s~order~items to 1 by -1
      c = s~order[i]
      if c~shared then do; c~holds = c~holds - 1; if c~holds > 0 then iterate; end
      self~letGo(c)
    end
    fr~scopes~delete(fr~scopes~items)
  end

/* ---- messages ---- */
::method fieldsOf unguarded
  expose structs
  use strict arg n
  if \structs~hasIndex(n) then self~refuse("UNKNOWN_TYPE", "the struct" n "is only announced here: what is in it is not known")
  return structs[n]
::method send unguarded
  expose classes parse arc
  use strict arg r, sel, args, from = .nil
  o = r~v
  self~notice("message", sel)
  if o == .nil then do
    if wordpos(sel, "copy mutableCopy retain release autorelease respondsToSelector: isKindOfClass: isMemberOfClass: conformsToProtocol:") = 0 then self~note("NIL_MESSAGE", "[nil" sel || "]: nothing happens, and the answer is 0 or nil")
    ret = self~answers(sel)
    if ret~left(1) == "{" then return .OcV~new(ret, self~newStruct(ret, .true))
    return .OcV~new(ret, self~zeroOf(ret))
  end
  if o~isA(.OcClass) then do
    c = o; if from \== .nil then c = from
    if \o~started then self~begin(o)
    else if o~gate \== .nil then self~throughGate(o)
    d = c
    do while d \== .nil
      if d~cmeth~hasIndex(sel) then return self~sendUser(r, d, d~cmeth[sel], self~arity(d~cmeth[sel], args), sel, "+")
      if d~builtin then if self~native(d~name, sel, .true) then return self~callNative(d~name, sel, r, args, .true)
      if d~up == .nil then leave
      d = d~up
    end
    if d~imeth~hasIndex(sel) then return self~sendUser(r, d, d~imeth[sel], self~arity(d~imeth[sel], args), sel, "-")
    if self~resolvedClass(o, sel) then return self~send(r, sel, args)
    self~notRecognized("+", o, sel)
  end
  if \o~isA(.OcObject) then self~refuse("TYPE", "a message is sent to" self~words(r~t))
  if sel == "release" & o~dead then self~drop(o)
  self~living(o)
  c = o~cls; if from \== .nil then c = from
  do while c \== .nil
    if c~imeth~hasIndex(sel) then do
      if o~watchers \== .nil & from == .nil then if self~watchedSetter(o, sel) \== "" then return self~toldSetter(r, c, c~imeth[sel], self~arity(c~imeth[sel], args), sel)
      m = c~imeth[sel]
      if m~kind == "code" then if m~body \== .nil then if \self~anyDummy then do      /* as sendUser and callMethod, two methods less deep */
        args = self~arity(m, args); if self~callsWatched then do; x = self~watchedUser(c, m, args, sel, "-"); if x \== .nil then return x; end
        return self~enter(m, r, m~cls, args, sel)
      end
      return self~sendUser(r, c, m, self~arity(m, args), sel, "-")
    end
    if c~builtin then if self~native(c~name, sel, .false) then return self~callNative(c~name, sel, r, args, .false)
    c = c~up
  end
  if self~resolved(o~cls, sel) then return self~send(r, sel, args)
  /* the runtime asks once for somebody else to take the message */
  if self~finds(o~cls, "forwardingTargetForSelector:", .false) & sel \== "forwardingTargetForSelector:" then do
    x = self~send(r, "forwardingTargetForSelector:", .array~of(.OcV~new(":", sel)))
    if x~v \== .nil & x~v \== o then return self~send(x, sel, args)
  end
  if sel \== "forwardInvocation:" & sel \== "methodSignatureForSelector:" then do
    x = self~forwarded(r, sel, args); if x \== .nil then return x
  end
  self~notRecognized("-", o, sel)

/* a method of the author's, unless a dummy stands for it */
::method sendUser unguarded
  use strict arg r, c, m, args, sel, sign
  if self~anyDummy then do
    n = sign || "[" || c~name sel || "]"
    if self~hasDummy(n) then return self~playDummy(n, m~ret)
  end
  if self~callsWatched then do; x = self~watchedUser(c, m, args, sel, sign); if x \== .nil then return x; end
  return self~callMethod(r, c, m, args, sel)

::method watchedUser private unguarded
  use strict arg c, m, args, sel, sign
  w = ""; if sel~right(6) == "error:" & self~objectType(m~ret) then w = "nil"; if sel~right(6) == "error:" & m~ret == "bool" then w = "NO"
  return self~watched(sign || "[" || c~name sel || "]", m~ret, args, w)

/* calls through a pointer */
::method callFn unguarded
  use strict arg f, args
  if \f~isA(.OcFn) then self~refuse("BAD_POINTER", "a function is called through a pointer that was never the address of one")
  select case f~kind
    when "FUNCTION" then return self~callFunction(f~def, args)
    when "LIBRARY" then do; a = .array~new; do x over args; a~append(.OcN~new("ready", self~underLine, x)); end; return self~callC(f~def, a); end
    when "SEND" then do
      if args~items < 2 then self~refuse("ARGUMENTS", "objc_msgSend needs an object and a selector")
      return self~send(.OcV~new("@", args[1]~v), args[2]~v, args~section(3))
    end
    when "SENDSUPER" then do                              /* the class in the struct is where the search begins */
      if args~items < 2 then self~refuse("ARGUMENTS", "objc_msgSendSuper needs a struct objc_super and a selector")
      s = self~pointed(args[1])~v; if \s~isA(.OcStruct) then self~refuse("TYPE", "objc_msgSendSuper needs a struct objc_super"); r = self~load(s~cells["receiver"]); c = self~load(s~cells["super_class"])~v
      if \c~isA(.OcClass) then self~refuse("NULL_POINTER", "objc_msgSendSuper with a super_class that is Nil"); if r~v~isA(.OcClass) then r = .OcV~new("#", r~v); return self~send(r, args[2]~v, args~section(3), c)
    end
    when "BLOCK" then do
      a = args~section(1, 1); a~appendAll(args~section(3))
      return self~callBlock(f~def, a)
    end
    otherwise do
      if args~items < 2 then self~refuse("ARGUMENTS", "an IMP is called with the object and the selector first")
      return self~callMethod(.OcV~new("@", args[1]~v), f~cls, f~def, self~arity(f~def, args~section(3)), args[2]~v)
    end
  end

::method arity private unguarded
  use strict arg m, args
  if m~kind == "native" | m~kind == "imp" then return args
  if m~more & args~items > m~params~items then return args
  if m~params~items \= args~items then self~refuse("ARGUMENTS", m~name "is given" args~items "argument(s)")
  return args

::method notRecognized unguarded
  expose classes
  use strict arg sign, o, sel
  self~maybe(o, sel)
  if sign == "+" then n = o~name
  else n = self~shownName(o)
  near = ""
  do s over self~selectors(o)
    if s == sel then iterate
    if s~caselessEquals(sel) | s~changeStr(":", "")~caselessEquals(sel~changeStr(":", "")) then near = s
  end
  what = sign || "[" || n sel || "]: unrecognized selector sent to" self~word(sign == "+")
  if near \== "" then self~note("NEAR_SELECTOR", n "has no" sel || ", but it has" near)
  self~throwNew("NSInvalidArgumentException", what)

/* is it known that nobody answers this? Selectors of Foundation that are not
   here are refused, never blamed on the program */
::method maybe private unguarded
  expose classes
  use strict arg o, sel
  c = o; if o~isA(.OcObject) then c = o~cls
  if wordpos(sel, self~elsewhere) > 0 then self~refuse("NOT_HERE", sel "is part of Foundation and not of this interpreter")
  if \c~builtin then return
  if wordpos(c~name, "NSObject NSString NSMutableString NSArray NSMutableArray NSDictionary NSMutableDictionary NSSet NSMutableSet NSNumber NSNull NSError NSException") = 0 | self~absent(c, sel) then self~refuse("NOT_HERE", self~shownName(o) "has no" sel "in this interpreter; the real one may")
  do d over classes~allItems
    do s over d~imeth~allIndexes; if s~caselessEquals(sel) then return; end
    do s over d~cmeth~allIndexes; if s~caselessEquals(sel) then return; end
    if d~builtin then do ofClass over .array~of(.true, .false)
      do s over self~nativeList(d~name, ofClass); if s~caselessEquals(sel) then return; end
    end
  end
  self~refuse("NOT_HERE", self~shownName(o) "has no" sel "in this interpreter; the real one may")

::method keyMaybe private unguarded             /* the classes known best: a key they do not know here is taken for one nobody knows, and that is said */
  use strict arg o, k
  if wordpos(k, self~elsewhere) > 0 | wordpos(o~cls~name, "NSString NSMutableString NSNumber NSNull NSArray NSMutableArray NSDate NSException NSError") = 0 | self~absent(o~cls, k) then do; self~maybe(o, k); return; end
  self~note("UNKNOWN_KEY", self~article(self~shownName(o)) "is asked for the key" k || ", which this interpreter does not know: taken for a key that does not exist")
::method absent private unguarded               /* real, not here, and known of another class here */
  use strict arg c, sel
  do while c \== .nil; if wordpos(c~name || "/" || sel, self~missing) > 0 then return .true; c = c~up; end
  return .false
::constant missing "NSString/initWithContentsOfFile: NSArray/initWithContentsOfFile: NSArray/writeToFile:atomically: NSDictionary/initWithContentsOfFile: NSDictionary/writeToFile:atomically: NSSet/enumerateObjectsWithOptions:usingBlock: NSSet/makeObjectsPerformSelector:withObject: NSMutableSet/filterUsingPredicate:"
::constant elsewhere "zone className automaticallyNotifiesObserversForKey: keyPathsForValuesAffectingValueForKey: mutableSetValueForKeyPath: mutableArrayValueForKeyPath: mutableOrderedSetValueForKey: resolveClassMethod: observationInfo setObservationInfo: setKeys:triggerChangeNotificationsForDependentKey: version setVersion: classForCoder classForKeyedArchiver awakeAfterUsingCoder: replacementObjectForCoder: accessInstanceVariablesDirectly performSelector:onThread:withObject:waitUntilDone: performSelector:withObject:afterDelay:inModes: performSelectorOnMainThread:withObject:waitUntilDone:modes: takeValue:forKey: valuesForKeys: setNilValueForKey:"

::method word private unguarded
  use strict arg ofClass
  if ofClass then return "class"
  return "instance"

/* +initialize runs once, before the first message, the superclass's first */
::method begin private unguarded
  use strict arg c
  c~started = .true
  if c~up \== .nil then if \c~up~started then self~begin(c~up)
  d = c                                                  /* it is inherited like any other: a subclass without one runs its parent's again */
  do while d \== .nil
    if d~cmeth~hasIndex("initialize") then do; c~gate = .array~of(self~taskNow, .nil); self~callMethod(.OcV~new("#", c), d, d~cmeth["initialize"], .array~new); c~gate = .array~of(.nil, self~seenSoFar); return; end
    d = d~up
  end

/* what type a message answers, asked only when nobody is there to answer */
::method answers private unguarded
  expose classes
  use strict arg sel
  do c over classes~allItems
    if c~imeth~hasIndex(sel) then return c~imeth[sel]~ret
  end
  return self~nativeAnswer(sel)

::method zeroOf unguarded
  use strict arg t
  if self~number(t) then return 0
  return .nil

::method throwNew unguarded
  use strict arg name, reason
  self~coding = .false
  self~throw(self~newException(name, reason))

::method throw unguarded
  expose thrown line
  use strict arg o
  thrown = .array~of(o, line)
  if o~isA(.OcObject) then self~keep(o)
  raise syntax 98.900 array("OCTHROW")

/* ---- statements ---- */
/* "" went on to the end; B break, C continue, R return */
::method exec unguarded
  expose steps stepLimit line temps frames arc level entering jumps
  use strict arg n
  k = n~k
  if k == "block" then do
    if jumps then return self~jumpingBlock(n)
    fr = frames~lastItem; mark = fr~scopes~items; fr~open
    i = 1; count = n~a~items; level = level + 1; if entering then do; i = self~labelIn(n, fr~target); self~skipOver(n, 1, i); if n~a[i]~k == "label" | n~a[i]~k == "case" | n~a[i]~k == "default" then entering = .false; end
    do while i <= count
      how = self~exec(n~a[i]); i = i + 1
      if how == "" then iterate
      if how == "G" then do; j = self~labelIn(n, fr~target); if j > 0 then do; self~skipOver(n, i, j); how = ""; i = j; entering = wordpos(n~a[j]~k, "label case default") = 0; iterate; end; end
      leave
    end
    if n~a~items = 0 then how = ""; level = level - 1
    self~closeTo(fr, mark)
    return how
  end
  if k == "leap" then return self~leaping(n~a)
  steps = steps + 1
  if steps > stepLimit then self~refuse("STEP_LIMIT", "more than" stepLimit "statements: a loop that does not end?")
  line = n~line; mark = temps~items
  self~before(k)
  level = level + 2
  how = self~sendWith(n~do, .array~of(n))
  level = level - 2
  if temps~items > mark then self~settle(mark)
  return how

/* before a statement: the debugger, the faults and the hook */
::method before private unguarded
  expose recorder stopAt throwAt steps asked keepTrace trace traceLimit line events hook keepJournal
  use strict arg k
  if asked~items > 0 then do c over asked; if c[1] = steps then self~changeNow(c); end
  if keepJournal then self~journalled
  if keepTrace then if trace~items < traceLimit then trace~append(.array~of(steps, line, self~state, events~items))
  if self~writer \== .nil then if recorder~full then raise syntax 98.900 array("OCSTOP")
  if steps = stopAt then raise syntax 98.900 array("OCSTOP")
  if steps = throwAt then do; throwAt = 0; self~throwNew("InjectedFault", "put in at step" steps); end
  if hook \== .nil then self~notice("statement", k)
/* a variable changed by hand */
::method change unguarded
  expose asked
  use strict arg step, function, variable, text
  asked~append(.array~of(step, function, variable, text))
::method changeNow private unguarded
  expose frames
  use strict arg c
  cell = .nil; seen = .false
  do i = frames~items to 1 by -1
    f = frames[i]; if f~name \== c[2] | f~scopes~items = 0 then iterate
    seen = .true
    do j = f~scopes~items to 1 by -1
      if f~scopes[j]~names~hasIndex(c[3]) then do; cell = f~scopes[j]~names[c[3]]; leave; end
    end
    if cell == .nil & f~me \== .nil then if f~me~v~isA(.OcObject) then if f~me~v~ivars~hasIndex(c[3]) then cell = f~me~v~ivars[c[3]]
    leave
  end
  if \seen then self~refuse("CHANGE_NOT_LIVE", "a change by hand before step" c[1] || ":" c[2] "is not running then")
  if cell == .nil then self~refuse("CHANGE_NOT_LIVE", "a change by hand before step" c[1] || ":" c[2] "has no variable" c[3] "then")
  v = self~handValue(c, cell~t, c[4]~strip)
  self~outside(.true); self~quiet(.true); self~store(cell, v); self~quiet(.false); self~outside(.false)
::method outside private unguarded
  expose fromOutside
  use strict arg fromOutside
::method handValue private unguarded
  use strict arg c, t, x
  bad = "a change by hand before step" c[1] || ":" x "does not fit" c[3] || ", which is" self~words(t)
  select
    when self~whole(t) then do
      if t == "bool" then do; p = wordpos(x, "NO YES 0 1 false true"); if p = 0 then self~refuse("CHANGE_DOES_NOT_FIT", bad); return .OcV~new(t, p // 2 = 0); end
      if \x~datatype("W") then self~refuse("CHANGE_DOES_NOT_FIT", bad)
      r = .OcInt~range(t); if x < r[1] | x > r[2] then self~refuse("CHANGE_DOES_NOT_FIT", bad)
      return .OcV~new(t, x + 0)
    end
    when t == "double" | t == "float" then do
      if \x~datatype("N") then self~refuse("CHANGE_DOES_NOT_FIT", bad)
      bits = 53; if t == "float" then bits = 24
      return .OcV~new(t, .OcFloat~round(x, bits))
    end
    when x == "nil" | x == "NULL" then do
      if "@?#:^!"~pos(t~left(1)) = 0 & t \== "cstr" then self~refuse("CHANGE_DOES_NOT_FIT", bad)
      return .OcV~new(t, .nil)
    end
    when (t == "@" | t == "@NSString") & x~startsWith('@"') & x~endsWith('"') & x~length > 2 then do
      o = self~newString(x~substr(3, x~length - 3)); self~forGood(o); return .OcV~new(t, o)
    end
    when t == "cstr" & x~startsWith('"') & x~endsWith('"') & x~length > 1 then return .OcV~new(t, x~substr(2, x~length - 2))
    otherwise self~refuse("CHANGE_DOES_NOT_FIT", bad)
  end

::method notice unguarded
  expose hook line
  use strict arg kind, what
  if hook == .nil then return
  if hook~before(kind, line, what) == .false then self~refuse("STOPPED", "the hook said no before a" kind || ":" what)

/* the statement is done: what it made and nobody kept goes */
::method settle unguarded
  expose temps
  use strict arg mark
  do while temps~items > mark
    o = temps[mark + 1]; temps~delete(mark + 1)
    self~drop(o)
  end

::method labelIn private unguarded              /* where goto goes, if it is in this block: the label, or the statement it is in */
  use strict arg n, name
  do i = 1 to n~a~items; if self~isLabel(n~a[i], name) then return i; end
  do i = 1 to n~a~items; if self~leadsTo(n~a[i], name) then return i; end
  return 0
::method skipOver private unguarded                        /* variables a goto jumps past are there, without a value */
  use strict arg n, from, last
  do k = from to last - 1
    x = n~a[k]; if x~k == "leap" then x = x~a; if x~k \== "decl" then iterate
    l = .array~new
    do d over x~a
      if d[4]~hasIndex("static") | d[4]~hasIndex("extern") then do; l~append(d); iterate; end
      t = d[2]; if t~left(3) == "[*]" & d[3] \== .nil then t = "[" || self~countOf(t~substr(4), d[3]) || "]" || t~substr(4); if t == "auto" then iterate
      l~append(.array~of(d[1], t, .nil, d[4]))
    end
    if l~items > 0 then self~declare(.OcN~new("decl", x~line, l), .nil)
  end
::method isLabel private unguarded
  use strict arg n, name
  if n~k == "label" then return n~a == name
  if n~k == "case" | n~k == "default" then return n~c == name
  return .false
::method leadsTo private unguarded                         /* is the label inside this statement? */
  use strict arg n, name
  if \n~isA(.OcN) then return .false
  if self~isLabel(n, name) then return .true
  select case n~k
    when "block" then do x over n~a; if self~leadsTo(x, name) then return .true; end
    when "if" then return self~leadsTo(n~b, name) | self~leadsTo(n~c, name)
    when "while", "do", "sync" then return self~leadsTo(n~b, name)
    when "for" then return self~leadsTo(n~d[2], name)
    when "switch" then do; if name~pos("#") > 0 then return .false; do x over n~b; if self~leadsTo(x, name) then return .true; end; end
    when "pool", "leap" then return self~leadsTo(n~a, name)
    otherwise nop
  end
  return .false
::method do_label unguarded
  return ""
::method do_case unguarded
  return ""
::method do_default unguarded
  return ""
::method do_goto unguarded
  expose frames
  use strict arg n
  if n~a == "" then do                                      /* goto *p */
    v = self~eval(n~b)~v; if v == .nil then self~refuse("NULL_POINTER", "goto * with NULL"); if \v~isA(.OcFn) then self~refuse("TYPE", "goto * needs the address of a label"); if v~kind \== "LABEL" then self~refuse("TYPE", "goto * needs the address of a label")
    frames~lastItem~target = v~def; return "G"
  end
  frames~lastItem~target = n~a; return "G"
::method ev_labelof unguarded
  use strict arg n
  return .OcV~new("^void", .OcFn~new("LABEL", n~a))
/* a typedef whose array has a size that is worked out here, once */
::method do_fix unguarded
  expose frames
  use strict arg n
  do t over n~a; p = t~pos("[?"); do while p > 0; parse value t~substr(p + 1) with k "]"; c = .OcCell~new("long", k); c~v = self~dimension(k); c~set = .true; frames~lastItem~scopes~lastItem~names[k] = c; p = t~pos("[?", p + 1); end; end
  return ""
::method dimension private unguarded
  expose structs
  use strict arg k
  c = self~find(k); if c \== .nil then return c~v
  v = self~eval(structs[k]); if \self~whole(v~t) then self~refuse("TYPE", "an array has a whole number of elements")
  if v~v < 1 then self~refuse("UB_ARRAY_SIZE", "an array of" v~v "elements")
  return v~v
/* return, break, continue or goto out of ({ .. }): the rest of the statement is not carried out */
::method leaping private unguarded
  expose leap level frames depth
  use strict arg n
  lv = level; fr = frames~lastItem; mark = fr~scopes~items; deep = frames~items; d = depth
  signal on syntax name out
  return self~exec(n)
out:
  if \self~leapt then do; self~remember(condition("O")); raise propagate; end
  h = leap; leap = ""; level = lv; self~closeTo(fr, mark); return h
::method leapt private unguarded
  expose leap
  if \var("leap") then leap = ""; return leap \== ""
/* a program with setjmp: a block that can begin again at one of its statements */
::method jumpingBlock private unguarded
  expose frames level depth entering temps pools
  use strict arg n
  fr = frames~lastItem; mark = fr~scopes~items; fr~open; mine = .object~new; lv = level; deep = frames~items; d = depth; t = temps~items; pl = pools~items; i = 1
  if entering then do; i = self~labelIn(n, fr~target); self~skipOver(n, 1, i); if wordpos(n~a[i]~k, "label case default") > 0 then entering = .false; end
  do forever
    how = self~stretch(n, i, fr, mine); if how \== .nil then leave
    i = self~landing[2]; pl = self~landing[3]; self~landing = .nil; level = lv; self~unwind(deep, fr, mark + 1, d, t, pl)
  end
  self~closeTo(fr, mark); level = lv
  return how
::method stretch private unguarded
  expose entering pools
  use strict arg n, i, fr, mine
  signal on syntax name jumped
  do while i <= n~a~items
    was = fr~spot; fr~spot = .array~of(mine, i, pools~items); how = self~exec(n~a[i]); fr~spot = was; i = i + 1
    if how == "" then iterate
    if how == "G" then do; j = self~labelIn(n, fr~target); if j > 0 then do; self~skipOver(n, i, j); i = j; entering = wordpos(n~a[j]~k, "label case default") = 0; iterate; end; end
    return how
  end
  return ""
jumped:
  if self~landing \== .nil then if self~landing[1] == mine then return .nil
  do; self~remember(condition("O")); raise propagate; end
::method running unguarded
  expose frames
  use strict arg f
  do x over frames; if x == f then return .true; end; return .false
::method do_empty unguarded
  return ""
::method do_expr unguarded
  expose idle
  use strict arg n
  idle = n~a; if idle~k == "cast" then if idle~a == "void" then idle = idle~b
  v = self~sendWith(n~a~ev, .array~of(n~a)); idle = .nil
  return ""
::method do_decl unguarded
  expose frames
  use strict arg n
  self~declare(n, .nil)
  return ""

::method declare private unguarded
  expose promises frames arc statics temps line
  use strict arg n, into
  if into == .nil then scope = frames~lastItem~scopes~lastItem
  mark = temps~items; line = n~line
  do d over n~a
    name = d[1]; t = d[2]; init = d[3]; attrs = d[4]
    if attrs~hasIndex("static") & into == .nil then do
      if statics~hasIndex(d) then do; scope~names[name] = statics[d]; iterate; end
    end
    if attrs~hasIndex("extern") & into == .nil & init == .nil then do      /* inside a function: the one of the file */
      c = self~fileWide(name); if c == .nil then self~refuse("UNDEFINED", name "is said to be extern, and no file here defines it"); scope~names[name] = c; iterate
    end
    if t~pos("[?") > 0 then t = self~settledType(t)
    if t~left(3) == "[*]" & \(init == .nil & into \== .nil) then do
      if init == .nil then self~refuse("PARSE", "the array" name "has no size")
      t = "[" || self~countOf(t~substr(4), init) || "]" || t~substr(4)
    end
    if into \== .nil & init == .nil then if into~hasIndex(name) | attrs~hasIndex("extern") then do; if attrs~hasIndex("extern") then promises[name] = line; iterate; end      /* said again, or said to be elsewhere */
    given = .nil; if t~pos("typeof#") > 0 then t = self~settledType(t, .true)
    if t == "auto" then do
      if init == .nil then self~refuse("PARSE", name "takes its type from what it is given first, and is given nothing")
      given = self~sendWith(init~ev, .array~of(init)); t = given~t
    end
    if name~pos("@") > 1 then c = .OcCell~new(t, name~left(name~pos("@") - 1)); else c = .OcCell~new(t, name)
    object = self~objectType(t)
    c~weak = attrs~hasIndex("__weak") & object
    c~owned = arc & object & \c~weak & \attrs~hasIndex("__unsafe_unretained")
    c~unsafe = attrs~hasIndex("__unsafe_unretained"); c~shared = attrs~hasIndex("__block") | attrs~hasIndex("static")
    c~const = attrs~hasIndex("const") & t \== "cstr" & t~left(1) \== "^" & \object
    if t~left(1) == "{" then do
      many = 0; if init \== .nil then if init~k == "ilist" then if self~endsOpen(t) then do; l = self~fieldsOf(t~substr(2, t~length - 2)); if init~a~items = l~items then do; x = init~a~lastItem; if x~k == "at" then x = x~b; many = self~countOf(l~lastItem[1]~substr(4), x); end; end
      self~seat(c, self~newStruct(t, .false, many))
    end
    if t~left(1) == "[" then self~seat(c, self~newArray(t, name))
    do w over attrs; if w~left(9) == "(cleanup " & into == .nil then do; if scope~tidy == .nil then scope~tidy = .array~new; scope~tidy~append(.array~of(c, self~functionNamed(w~substr(10)~strip))); end; end
    if attrs~hasIndex("static") | into \== .nil | (arc & object) then self~zero(c)
    if into \== .nil then into[name] = c
    else do
      if attrs~hasIndex("static") then do; statics[d] = c; scope~names[name] = c; end
      else do
        if scope~names~hasIndex(name) then do                 /* a goto went back over it: it begins again */
          old = scope~names[name]; if scope~order~hasItem(old) then do; scope~order~removeItem(old); self~letGo(old); end
        end
        scope~add(c)
      end
    end
    if given \== .nil then self~store(c, given)
    else if init \== .nil then self~initial(c, init)
    if attrs~hasIndex("__autoreleasing") then if c~owned & c~v~isA(.OcObject) then do; self~keep(c~v); self~untilPool(c~v); end
  end
  if into \== .nil then self~settle(mark)

::method functionNamed private unguarded
  expose functions
  use strict arg w
  if \functions~hasIndex(w) then self~refuse("UNDECLARED", "the function" w "is not declared here"); return functions[w]
::method fileWide private unguarded
  expose globals
  use strict arg w
  return globals[w]
/* how many elements { } gives an array without a size */
::method countOf private unguarded
  use strict arg of, init
  if init~k == "str" then return init~a~length + 1
  if init~k == "wstr" then return .OcLex~points(init~a, init~line, init~b)~items + 1
  if init~k == "cast" then if init~b~isA(.OcN) then if init~b~k == "ilist" then init = init~b
  if init~k \== "ilist" then self~refuse("TYPE", "an array is filled with { }")
  l = init~a; if l~items = 1 then if (l[1]~k == "str" & of~right(4) == "char") | (l[1]~k == "wstr" & self~whole(of)) then return self~countOf(of, l[1])
  many = 1; if "{["~pos(of~left(1)) > 0 then many = self~scalars(of)
  i = 0; most = 0; left = 0
  do x over l
    if x~k == "at" then do; i = self~eval(x~a[1][2])~v + 1; left = 0; end
    else if left > 0 & x~k \== "ilist" then do; left = left - 1; iterate; end
    else do
      i = i + 1; left = 0
      if many > 1 & x~k \== "ilist" & \(x~k == "str" & of~right(5) == "]char") then if self~typeOf(x) \== of then left = many - 1
    end
    most = max(most, i)
  end
  return max(most, l~items = 0)
::method scalars private unguarded                         /* how many values without braces fill it */
  use strict arg t
  if t~left(1) == "[" then do; parse var t "[" n "]" of; return n * self~scalars(of); end
  if t~left(1) \== "{" then return 1
  s = 0; do f over self~fieldsOf(t~substr(2, t~length - 2)); if f[2] == "" then iterate; s = s + self~scalars(f[1]); if f[3] > 0 then leave; end
  return s
/* typeof(x), where the declaration is met */
::method settledType unguarded
  expose structs
  use strict arg t, first = .false
  do forever
    p = t~pos("[?"); if p > 0 then do; parse value t~substr(p + 1) with k "]"; t = t~left(p) || self~dimension(k) || t~substr(p + 1 + k~length); iterate; end
    p = t~pos("typeof#"); if p = 0 then return t
    q = t~pos("#", p + 7); node = structs[t~substr(p, q - p + 1)]; w = self~typeOf(node)
    if w == "" then do; if first & t~length = q - p + 1 then return "auto"; self~refuse("UNSUPPORTED", "typeof of this expression"); end
    b = t~left(p - 1); if b~right(1) == "^" then do
      if w == "char" then do; w = "cstr"; b = b~left(b~length - 1); end
    end
    t = b || w || t~substr(q + 1)
  end
::method initial private unguarded
  use strict arg c, init
  k = init~k; t = c~t
  if k == "ilist" & t~left(1) == "[" then if init~a~items = 1 then if (init~a[1]~k == "str" & t~right(4) == "char" & t~countStr("[") = 1) | init~a[1]~k == "wstr" then return self~initial(c, init~a[1])
  if (k == "str" & t~left(1) == "[" & t~right(4) == "char") | (k == "wstr" & t~left(1) == "[") then do
    if k == "str" then do; l = .array~new; do i = 1 to init~a~length; l~append(init~a~subchar(i)~c2d); end; end
    else l = .OcLex~points(init~a, init~line, init~b)
    if l~items > c~v~items then self~refuse("OUT_OF_BOUNDS", "a text of" l~items "characters in" c~name || ", which holds" c~v~items)
    do i = 1 to c~v~items; x = 0; if i <= l~items then x = l[i]; self~store(c~v[i], .OcV~new("int", x)); end
    if l~items = c~v~items then self~note("NO_ROOM_FOR_ZERO", c~name "has no room for the zero that ends a C string")
    return ""
  end
  if k \== "ilist" then do
    x = self~sendWith(init~ev, .array~of(init))
    if t~left(1) == "[" then do
      if k == "cast" & x~v~isA(.OcPtr) then if self~elemOf(x~v) == t~substr(t~pos("]") + 1) then do; self~pourAll(x~v~cells, c~v); return ""; end
      self~refuse("TYPE", "an array is filled with { }")
    end
    if c~weak & x~v~isA(.OcObject) then if self~temporary(x~v) then self~note("WEAK_AT_ONCE", c~name "is weak and nobody else keeps the new object: it is gone again at once")
    self~store(c, x); return ""
  end
  if "[{"~pos(t~left(1)) > 0 then do
    self~zero(c); if init~a~items = 0 then return ""
    r = .OcReader~new(init~a); self~fillFrom(c, r, .true, .nil)
    if r~at <= r~list~items then do
      if c~t~left(1) == "[" then self~refuse("PARSE", "more values than" c~name "holds")
      self~refuse("PARSE", "a struct" c~v~name "has no such field")
    end
    return ""
  end
  if init~a~items = 0 then self~zero(c)
  else if init~a~items = 1 then self~initial(c, init~a[1])
  else self~refuse("TYPE", "{ } for" self~words(c~t))
  return ""
/* { } as C reads it: inner braces may be left out, and after .x = or [3] =
   the next value goes to what follows there */
::method fillFrom private unguarded
  use strict arg c, r, braced, way
  s = c~v; plain = c~t~left(1) == "["; if plain then n = s~items; else n = s~order~items
  one = .false; if \plain then one = self~fieldsOf(s~name)[1][3] > 0        /* of a union, the first */
  i = 1
  do while r~at <= r~list~items
    if way == .nil then do
      x = r~list[r~at]; if x~k == "at" then do; if \braced then return; way = x~a; end
    end
    if way \== .nil then do
      w = way[1]; rest = .nil; if way~items > 1 then rest = way~section(2); way = .nil
      if w~isA(.array) then do
        if \plain then self~refuse("PARSE", "[ ] = in a struct"); i = self~eval(w[1])~v + 1; hi = i; if w[1] \== w[2] then hi = self~eval(w[2])~v + 1
        if i < 1 | hi > n then self~refuse("PARSE", "[" || (max(i, hi) - 1) || "] = in" c~name || ", which holds" n)
      end
      else do
        hi = 0; if plain then self~refuse("PARSE", "." || w "= in an array")
        do i = 1 to n while s~order[i] \== w; end
        if i > n then do                                    /* in a struct without a name? */
          do i = 1 to n; if s~order[i]~left(1) == "#" then if s~cells[s~order[i]]~v~cells~hasIndex(w) then do; if rest == .nil then rest = .array~of(w); else rest~insert(w, .nil); leave; end; end
          if i > n then self~refuse("PARSE", "a struct" s~name "has no such field")
        end
      end
      do j = i to max(i, hi)
        if plain then d = s[j]; else d = s~cells[s~order[j]]; from = r~at
        if rest \== .nil then self~fillFrom(d, r, .false, rest)
        else do; r~list = r~list~copy; x = r~list[from]; if x~k == "at" then x = x~b; if hi > i & x~k \== "ilist" & x~k \== "str" & x~k \== "ready" then x = .OcN~new("ready", x~line, self~eval(x)); r~list[from] = x; if hi > i & x~k == "ilist" then self~zero(d); self~one(d, r); end
        if j < hi then r~at = from
      end
      i = max(i, hi) + 1; iterate
    end
    if i > n | (one & i > 1) then return
    if plain then d = s[i]; else d = s~cells[s~order[i]]
    self~one(d, r); i = i + 1
  end
::method one private unguarded
  use strict arg d, r
  x = r~list[r~at]; k = d~t~left(1)
  if x~k \== "ilist" & (k == "[" | k == "{") then do
    whole = (x~k == "str" & k == "[" & d~t~right(4) == "char" & d~t~countStr("[") = 1) | (x~k == "wstr" & k == "[")
    if \whole & k == "{" then do
      if self~typeOf(x) == d~t then whole = .true
      else if wordpos(x~k, "num str ostr chr") = 0 then do; v = self~eval(x); x = .OcN~new("ready", x~line, v); r~list = r~list~copy; r~list[r~at] = x; whole = v~t == d~t; end
    end
    if \whole then do; self~fillFrom(d, r, .false, .nil); return; end
  end
  r~at = r~at + 1; self~initial(d, x)

::method temporary private unguarded
  expose temps
  use strict arg o
  if o~rc \= 1 then return .false
  do t over temps; if t == o then return .true; end
  return .false

::method test private unguarded
  use strict arg x
  if x~k == "asgn" & x~a == "" & x~d \== "meant" then if \self~usualGift(x) then self~note("ASSIGNED_IN_TEST", "= in a condition gives a value; == compares")
  return self~truth(self~sendWith(x~ev, .array~of(x)))

::method usualGift private unguarded                       /* if (self = [super init..]) and while (x = [e nextObject]) are meant so: clang says nothing of them either */
  use strict arg x
  w = x~c; if w == .nil then return .false; if w~k \== "msg" then return .false; if w~b == "nextObject" then return .true
  return x~b~k == "id" & x~b~a == "self" & w~b~left(4) == "init"
::method do_if unguarded
  expose entering frames
  use strict arg n
  if entering then do; if self~leadsTo(n~b, frames~lastItem~target) then return self~into(n~b); return self~into(n~c); end
  if self~testing(n~a) then return self~exec(n~b)
  if n~c \== "" then return self~exec(n~c)
  return ""

/* a statement a goto leads into */
::method into private unguarded
  expose entering frames
  use strict arg n
  if self~isLabel(n, frames~lastItem~target) then do; entering = .false; return ""; end
  return self~exec(n)
/* a condition's own temporaries go before its branch runs */
::method testing private unguarded
  expose temps
  use strict arg x
  mark = temps~items
  r = self~test(x)
  self~settle(mark)
  return r

::method do_while unguarded
  expose entering
  use strict arg n
  if entering then do; how = self~into(n~b); if how == "B" then return ""; if (how == "R" | how == "G") then return how; end
  do while self~testing(n~a)
    self~tick(n)
    how = self~exec(n~b)
    if how == "B" then return ""
    if (how == "R" | how == "G") then return how
  end
  return ""

::method tick private unguarded
  expose steps stepLimit line
  use strict arg n
  steps = steps + 1; line = n~line; self~before("round")
  if steps > stepLimit then self~refuse("STEP_LIMIT", "more than" stepLimit "statements: a loop that does not end?")

::method do_do unguarded
  expose entering
  use strict arg n
  do until \self~testing(n~a)
    self~tick(n)
    if entering then how = self~into(n~b); else how = self~exec(n~b)
    if how == "B" then return ""
    if (how == "R" | how == "G") then return how
  end
  return ""

::method do_for unguarded
  expose frames temps entering
  use strict arg n
  fr = frames~lastItem; mark = fr~scopes~items; fr~open; inside = entering
  if inside then do; if n~a \== "" then if n~a~k == "decl" then self~refuse("UNSUPPORTED", "goto into a for loop, past the declaration of its variable"); end
  else if n~a \== "" then self~exec(n~a)
  r = ""
  do forever
    if inside then inside = .false
    else if n~b \== "" then if \self~testing(n~b) then leave
    self~tick(n)
    if entering then how = self~into(n~d[2]); else how = self~exec(n~d[2])
    if how == "B" then leave
    if (how == "R" | how == "G") then do; r = how; leave; end
    if n~d[1] \== "" then do; t = temps~items; self~sendWith(n~d[1]~ev, .array~of(n~d[1])); self~settle(t); end
  end
  self~closeTo(fr, mark)
  return r

::method do_forin unguarded
  expose frames temps arc
  use strict arg n
  coll = self~sendWith(n~b~ev, .array~of(n~b)); o = coll~v
  if o == .nil then do; self~note("NIL_MESSAGE", "a loop over nil runs no times"); if \n~a~isA(.array) then self~put(self~place(n~a), .OcV~new("@", .nil)); return ""; end
  self~living(o)
  h = .nil; before = o~mut
  if \o~cls~builtin then if \(self~kindOf(o, "NSArray") | self~kindOf(o, "NSSet") | self~kindOf(o, "NSDictionary")) then if self~finds(o~cls, "countByEnumeratingWithState:objects:count:", .false) | self~kindOf(o, "NSEnumerator") then h = self~helpings(o)
  if h \== .nil then items = self~helping(h); else do; items = self~walk(o); if items~items > 1 & n~d \== "sums" then if self~kindOf(o, "NSSet") then self~unordered(o, "an NSSet"); else if self~kindOf(o, "NSDictionary") then self~unordered(o, "an NSDictionary"); end
  fr = frames~lastItem; outer = fr~scopes~items; self~holdIn(fr~open, o); mark = fr~scopes~items; r = ""
  do until items == .nil | how == "B" | r \== ""            /* a class of the author's gives them a few at a time */
  how = ""; if items == .nil then leave
  do x over items
    if h \== .nil then if self~mutations(h) \= h["mark"] then before = -1
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || self~shownName(o) || "> was mutated while being enumerated.")
    self~tick(n)
    if n~a~isA(.array) then do
      s = fr~open; c = .OcCell~new(n~a[2], n~a[1]); s~add(c)
      c~owned = .false                                   /* borrowed from the collection */
      c~v = x; c~set = .true
      if h \== .nil then do; self~keep(x); c~owned = .true; end      /* made for the loop, perhaps: nobody else may keep it */
    end
    else self~put(self~place(n~a), .OcV~new("@", x))
    how = self~exec(n~c)
    self~closeTo(fr, mark)
    if how == "B" then leave
    if (how == "R" | how == "G") then do; r = how; leave; end
  end
  if h == .nil then leave
  if how \== "B" & r == "" then items = self~helping(h)
  end
  if r == "" & o~mut \= before & how \== "B" then self~throwNew("NSGenericException", "*** Collection <" || self~shownName(o) || "> was mutated while being enumerated.")
  if \n~a~isA(.array) & r == "" & how \== "B" then self~put(self~place(n~a), .OcV~new("@", .nil))      /* it went through to the end: nil, as clang does it */
  self~closeTo(fr, outer)
  return r

::method do_switch unguarded
  expose frames entering
  use strict arg n
  if entering then return self~throughSwitch(n, frames~lastItem~target)
  v = self~sendWith(n~a~ev, .array~of(n~a))
  if \self~whole(v~t) then self~refuse("TYPE", "switch needs a whole number, not" self~words(v~t))
  at = 0; other = 0; i = 0
  l = n~b; if n~c \== "" then l = n~c
  do x over l
    i = i + 1
    if x~k == "default" then other = i
    if x~k == "case" & at = 0 then do
      w = self~sendWith(x~a~ev, .array~of(x~a))~v
      if x~b == "" then do; if w = v~v then at = i; end
      else do; u = self~sendWith(x~b~ev, .array~of(x~b))~v; if v~v >= w & v~v <= u then at = i; end
    end
  end
  if at = 0 then at = other
  if at = 0 then return ""
  if n~c \== "" then do; frames~lastItem~target = l[at]~c; return self~throughSwitch(n, l[at]~c); end
  fr = frames~lastItem; mark = fr~scopes~items; fr~open; r = ""
  do i = at to n~b~items
    x = n~b[i]
    if x~k == "case" | x~k == "default" then iterate
    how = self~exec(x)
    if how == "" then iterate
    if how \== "B" then r = how
    leave
  end
  self~closeTo(fr, mark)
  return r

/* a switch whose body is entered at a label, wherever it stands in there */
::method throughSwitch private unguarded
  expose entering
  use strict arg n, name
  entering = .true; how = self~exec(.OcN~new("block", n~line, n~b)); if how == "B" then return ""
  return how
::method do_break unguarded
  return "B"
::method do_continue unguarded
  return "C"

::method do_return unguarded
  expose frames arc
  use strict arg n
  fr = frames~lastItem
  v = .OcV~new("void", .nil)
  if n~a \== "" then do
    v = self~sendWith(n~a~ev, .array~of(n~a))
    if fr~ret == "" then fr~ret = v~t                    /* a block says its type by what it returns */
    if fr~ret == "void" then do
      if v~t \== "void" then self~refuse("TYPE", "a value is returned from" fr~name || ", which returns nothing")
    end
    else do
      c = self~convert(v, fr~ret)
      if c~isA(.OcStruct) then c = self~copyStruct(c)
      v = .OcV~new(fr~ret, c)
      if c~isA(.OcPtr) then if c~cells~isA(.array) then if c~at >= 1 & c~at <= c~cells~items then if self~local(fr, c~cells) then self~note("RETURNS_LOCAL", "a pointer to a variable of" fr~name "is returned, and the variable goes with it")
    end
    if arc then self~keep(v~v)
  end
  else if fr~ret \== "void" & fr~ret \== "" & fr~name \== "main" then self~refuse("NO_RETURN", fr~name "owes" self~words(fr~ret))
  fr~value = v
  return "R"

::method local private unguarded
  use strict arg fr, cells
  do s over fr~scopes; do c over s~order; if c~v == cells then return .true; if cells~items = 1 then if cells[1] == c then return .true; end; end
  return .false

::method do_pool unguarded
  expose pools temps arc
  use strict arg n
  p = .array~new; pools~append(p)
  how = self~exec(n~a)
  self~drain(p)
  return how

::method poolsOver unguarded                               /* how many there are; or all but so many are emptied */
  expose pools
  use strict arg n = (-1)
  if n >= 0 then do while pools~items > n; self~drain(pools~lastItem); end; return pools~items
::method framesOver unguarded                              /* a thread is left in the middle: only the blocks that ran let go of themselves */
  expose frames
  use strict arg n = (-1)
  if n >= 0 then do i = frames~items to n + 1 by -1; fr = frames[i]; frames~delete(i); if fr~block == .true then do s over fr~scopes; do c over s~order; if c~name == "self" & c~owned & c~set then if c~v~isA(.OcObject) then do; x = c~v; c~v = .nil; self~drop(x); end; end; end; end; return frames~items
::method drain unguarded
  expose pools
  use strict arg p
  do while pools~items > 0
    q = pools~lastItem; pools~delete(pools~items)
    do i = q~items to 1 by -1; if q[i]~data~isA(.OcBlock) then self~poolLets(q[i], q, i); self~drop(q[i]); end        /* the last in, the first out */
    if q == p then leave
  end

::method heldBriefly2 private unguarded                     /* one count, given to the pool */
  expose pools
  use strict arg o
  if pools~items > 0 then pools~lastItem~append(o)
::method do_sync unguarded
  expose arc
  use strict arg n
  o = self~sendWith(n~a~ev, .array~of(n~a))
  if o~v == .nil then self~note("NIL_LOCK", "@synchronized(nil) locks nothing")
  lock = self~lockOf(o~v); if arc then self~keep(o~v); self~lock(lock, .true)      /* ARC keeps the object until the end of the block */
  signal on syntax name thrownOut
  how = self~exec(n~b)
  signal off syntax; self~unlock(lock); if arc then self~drop(o~v)
  return how
thrownOut:
  signal off syntax
  self~unlock(lock); if arc then if o~v~isA(.OcObject) then self~heldBriefly2(o~v)
  do; self~remember(condition("O")); raise propagate; end

::method do_throw unguarded
  expose frames temps arc pools
  use strict arg n
  if n~a \== "" then do
    t = temps~items; o = self~sendWith(n~a~ev, .array~of(n~a))
    if o~v \== .nil & \o~v~isA(.OcObject) then self~refuse("TYPE", "@throw needs an object")
    self~lasting(o~v)                                      /* ARC gives it to the pool, and lets go of what the expression made on the way */
    if arc & pools~items > 0 then self~settle(t)
    self~throw(o~v)
  end
  do i = frames~items to 1 by -1
    if frames[i]~caught \== .nil then self~throw(frames[i]~caught)
  end
  self~refuse("RETHROW", "@throw alone stands only inside @catch")

/* runs a block; "X" when something was thrown out of it */
::method attempt private unguarded
  expose thrown leap
  use strict arg b
  signal on syntax name thrownOut
  return self~exec(b)
thrownOut:
  if thrown == .nil then if self~leapt then do; h = leap; leap = ""; return h; end
  if thrown == .nil then do; self~remember(condition("O")); raise propagate; end
  return "X"

/* a message, and what was thrown out of it: value and exception, one of them .nil */
::method trySend unguarded
  expose frames thrown depth temps pools level
  use strict arg r, sel, args
  lv = level; deep = frames~items; d = depth; t = temps~items; pl = pools~items; mark = 0; fr = .nil; if deep > 0 then do; fr = frames~lastItem; mark = fr~scopes~items; end
  signal on syntax name thrownOut
  return .array~of(self~send(r, sel, args), .nil)
thrownOut:
  if thrown == .nil then do; self~remember(condition("O")); raise propagate; end
  e = thrown[1]; thrown = .nil; level = lv; self~unwind(deep, fr, mark, d, t, pl, e); return .array~of(.nil, e)
::method do_try unguarded
  expose frames thrown depth temps pools line uncatchable level arc passed
  use strict arg n; lv = level
  fr = frames~lastItem; mark = fr~scopes~items; deep = frames~items; d = depth; t = temps~items; pl = pools~items
  how = self~attempt(n~a)
  pending = .nil
  if how == "X" & uncatchable then raise syntax 98.900 array("OCTHROW")
  if how == "X" then do
    pending = thrown; thrown = .nil; level = lv
    self~unwind(deep, fr, mark, d, t, pl, pending[1])
    do c over n~b
      if \self~catches(c[1], pending[1]) then iterate
      e = pending[1]; pending = .nil
      s = fr~open
      if c[2] \== "" then do; x = .OcCell~new(c[1], c[2]); x~v = e; x~set = .true; s~add(x); end
      old = fr~caught; fr~caught = e
      how = self~attempt(c[3])
      fr~caught = old
      if e~isA(.OcObject) then if e~rc > 0 then do           /* thrown, kept, and now done with */
        if how == "X" & arc & c[2] \== "" then passed[e] = 1    /* but for the variable of a @catch that is left by a throw */
        else self~drop(e)
      end
      if how == "X" then do; pending = thrown; thrown = .nil; self~unwind(deep, fr, mark, d, t, pl, pending[1]); end
      else self~closeTo(fr, mark)
      leave
    end
  end
  if n~c \== "" then do
    h = self~exec(n~c)
    if h \== "" then return h
  end
  if pending \== .nil then do
    thrown = pending; raise syntax 98.900 array("OCTHROW")
  end
  return how

::method unwind private unguarded
  expose frames depth temps pools arc passed
  use strict arg deep, fr, mark, d, t, pl, what = .nil
  if arc then do                                         /* ARC does not clean up behind a throw */
    do i = deep to frames~items
      low = 1; if i = deep then low = mark + 1
      f = frames[i]
      do j = low to f~scopes~items
        do c over f~scopes[j]~order
          if c~owned & c~v~isA(.OcObject) & c~name \== "self" then do; passed[c~v] = 1; c~v = .nil; end
        end
      end
    end
  end
  do while frames~items > deep
    self~closeTo(frames~lastItem, 0); frames~delete(frames~items)
  end
  if fr \== .nil then self~closeTo(fr, mark); depth = d
  if arc then do i = temps~items to t + 1 by -1            /* nor what the broken statement held for a moment */
    o = temps[i]; if o~cls~builtin | o~dead then iterate
    if what == o then iterate
    passed[o] = 1; temps~delete(i)
  end
  self~settle(t)
  /* a pool that a throw goes out of is not emptied: the one round it is, later */
  do while pools~items > pl
    q = pools~lastItem; pools~delete(pools~items)
    if pools~items > 0 then do o over q; if o~data~isA(.OcBlock) then if o~data~home == q then o~data~home = pools~lastItem; end
    if pools~items > 0 then pools~lastItem~appendAll(q); else do o over q; passed[o] = 1; end
  end

::method catches private unguarded
  use strict arg t, o
  if t == "..." | t == "@" then return .true
  if o == .nil then return .false
  c = self~classNamed(t~substr(2))
  if c == .nil then self~refuse("UNKNOWN_TYPE", "@catch names" t~substr(2) || ", which is not known here")
  return o~cls~under(c)

/* ---- expressions ---- */
/* what an expression gives. Inside this class the same is written out, for a
   method less on the stack at each step of a recursion */
::method eval unguarded
  use strict arg n
  return self~sendWith(n~ev, .array~of(n))

::method ev_num unguarded
  use strict arg n
  if n~d \== "" then return n~d                         /* worked out once */
  v = n~b; if n~a == "double" then v = .OcFloat~round(v); if n~a == "float" then v = .OcFloat~round(v, 24)
  n~d = .OcV~new(n~a, v); return n~d
::method ev_str unguarded
  use strict arg n
  return .OcV~new("cstr", n~a)
::attribute apartTexts unguarded                              /* for recordings from before v0.28, where each literal was an object of its own */
::method ev_ostr unguarded                                 /* the same text is the same object, in the whole program, as compiler and linker see to it */
  expose sameText apartTexts
  use strict arg n
  if n~b == "" then do
    if var("apartTexts") then if apartTexts == .true then do; o = self~newString(n~a); self~forGood(o); n~b = o; return .OcV~new("@NSString", o); end
    if \var("sameText") then sameText = .stringTable~new; k = n~a~string
    if sameText~hasIndex(k) then n~b = sameText[k]; else do; o = self~newString(n~a); self~forGood(o); n~b = o; sameText[k] = o; end
  end
  return .OcV~new("@NSString", n~b)
::method ev_sel unguarded
  use strict arg n
  return .OcV~new(":", n~a)
::method ev_encode unguarded
  use strict arg n
  if n~a~pos("#") > 0 | n~a~pos("?") > 0 then n = .OcN~new("encode", n~line, self~settledType(n~a), n~b)
  if n~b \== "" & n~b \== .nil then return .OcV~new("cstr", self~encodedAs(n~b)); return .OcV~new("cstr", self~encoded(n~a))
::method ev_proto unguarded
  use strict arg n
  return .OcV~new("P", n~a)
::method ev_comma unguarded
  use strict arg n
  self~sendWith(n~a~ev, .array~of(n~a))
  return self~sendWith(n~b~ev, .array~of(n~b))

/* a literal: never counted, never freed */
::method forGood unguarded
  expose live
  use strict arg o
  o~rc = -1; live~remove(o); self~markTouched(o)
  if self~keepJournal then if o~cls~name == "NSAutoreleasePool" then self~flows(o)
  self~event("FOREVER", self~called(o))

::method ev_ready unguarded                      /* worked out already */
  use strict arg n
  return n~a
::method ev_vaarg unguarded
  use strict arg n
  p = self~place(n~a); v = self~got(p)
  if v~t \== "^va" then self~refuse("TYPE", "va_arg wants a va_list and is given" self~words(v~t))
  if v~v == .nil then self~refuse("VA_LIST", "va_arg without va_start before it, or after va_end")
  l = v~v~cells; at = v~v~at; c = l[at]
  if at = l~items then self~refuse("VA_LIST", "va_arg asks for argument" at "after the named ones, and only" at - 1 "were given: is the nil at the end missing, or the count wrong?")
  self~put(p, .OcV~new("^va", .OcPtr~new(l, at + 1)))
  x = self~load(c); t = self~settledType(n~b); f = x~t
  if wordpos(t, "bool char uchar short ushort float") > 0 then self~refuse("VA_LIST", "va_arg with the type" self~words(t) || ": through ... it arrives as" word("int double", 1 + (t == "float")))
  ok = t == f
  if self~number(t) & self~number(f) then if self~whole(t) & self~whole(f) then do
    ok = .true; if self~evSize(t) \= self~evSize(f) then self~note("VA_WIDTH", "va_arg takes" self~words(t) "and the argument is" self~words(f) || ": the missing bytes are whatever was there")
  end
  if \self~number(t) then ok = \self~number(f) & self~objectType(t) = self~objectType(f) | \self~number(f) & x~v == .nil
  if \ok then self~refuse("VA_LIST", "va_arg takes" self~words(t) "and the argument is" self~words(f) || ": what it gets is garbage")
  return .OcV~new(t, self~convert(x, t))
::method ev_id unguarded
  expose classes enums functions
  use strict arg n
  c = self~find(n~a)
  if c \== .nil then return self~load(c)
  return self~constantNamed(n)

::method constantNamed private unguarded
  expose enumKinds classes enums functions line text promises
  use strict arg n
  w = n~a; if w~pos("@") > 1 then if \functions~hasIndex(w) then w = w~left(w~pos("@") - 1)
  if enums~hasIndex(w) then do; if enums[w]~isA(.OcN) then enums[w] = self~eval(enums[w])~v; if enumKinds~hasIndex(w) then do; k = enumKinds[w]; if enums[w]~datatype("W") then return .OcV~new(k, self~wrap(enums[w], k)); return .OcV~new(k, enums[w]); end; if enums[w] > 2147483647 | enums[w] < -2147483648 then return .OcV~new("long", enums[w]); return .OcV~new(self~enumType(w), enums[w]); end
  if classes~hasIndex(w) then return .OcV~new("#", classes[w])
  select case w
    when "nil", "Nil", "NULL" then return .OcV~new("@", .nil)
    when "_cmd" then do; f = self~frame; return .OcV~new(":", f~sel); end
    when "NSNotFound", "NSIntegerMax", "LONG_MAX" then return .OcV~new("long", 9223372036854775807)
    when "NSIntegerMin", "LONG_MIN" then return .OcV~new("long", -9223372036854775808)
    when "NSUIntegerMax" then return .OcV~new("ulong", 18446744073709551615)
    when "INT_MAX" then return .OcV~new("int", 2147483647)
    when "INT_MIN" then return .OcV~new("int", -2147483648)
    when "M_PI" then return .OcV~new("double", .OcFloat~round(3.141592653589793238462643))
    when "NSLocalizedDescriptionKey", "NSInvalidArgumentException", "NSRangeException", "NSGenericException", "NSInternalInconsistencyException" then do
      if w == "NSLocalizedDescriptionKey" then w = "NSLocalizedDescription"
      o = self~newString(w)
      self~forGood(o); return .OcV~new("@NSString", o)
    end
    when "__func__", "__FUNCTION__", "__PRETTY_FUNCTION__" then do
      f = self~frame; w = f~name
      if f~me \== .nil & f~sel \== "" & \f~block then do; k = "-"; if f~me~v~isA(.OcClass) then k = "+"; w = k || "[" || f~cls~name f~sel || "]"; end
      else if n~a~left(5) == "__PRE" & \f~block then if functions~hasIndex(w) then if functions[w]~shown \== "" then w = functions[w]~shown
      return .OcV~new("cstr", w)
    end
    when "__LINE__" then return .OcV~new("int", .OcProject~place(text, n~line)[2])
    when "__FILE__", "__FILE_NAME__" then do; f = .OcProject~place(text, line)[1]; if f == "" then f = "main.m"; return self~eval(.OcN~new("str", line, f)); end
    otherwise nop
  end
  if self~whole(w) then self~refuse("UNDECLARED", w "is no value")
  if functions~hasIndex(w) then return .OcV~new("!" || functions[w]~ret, .OcFn~new("FUNCTION", functions[w]))
  x = self~moreConstant(w); if x \== .nil then return x
  k = wordpos(w, "INFINITY NAN HUGE_VAL HUGE_VALF"); if k > 0 then return .OcV~new(word("float float double float", k), word("INF NAN INF INF", k))
  if self~cFunction(w) then return .OcV~new("!", .OcFn~new("LIBRARY", w))
  if promises~hasIndex(w) then self~refuse("UNDEFINED", w "is said to be extern on line" promises[w] || ", and no file here defines it")
  self~refuse("UNDECLARED", w "is not declared here")

::method enumType private unguarded
  use strict arg w
  if wordpos(w, "YES NO true false") > 0 then return "bool"
  return "int"

::method frame unguarded
  expose frames
  return frames~lastItem

/* a variable: the scopes, then self's ivars, then the file's own */
::method find private unguarded
  expose frames globals
  use strict arg w
  full = w; if w~pos("@") > 0 then w = w~left(w~pos("@") - 1)     /* name@2: static in the second file */
  if frames~items > 0 then do
    fr = frames~lastItem
    do i = fr~scopes~items to 1 by -1
      if fr~scopes[i]~names~hasIndex(w) then return fr~scopes[i]~names[w]
    end
    if fr~me \== .nil then if fr~me~v~isA(.OcObject) then do
      o = fr~me~v
      if o~ivars~hasIndex(w) then do; self~living(o); return o~ivars[w]; end
    end
  end
  return globals[full]

/* ---- places on the left of = ---- */
/* an OcCell, or an array: object, how (property or key), its name or key */
::method place private unguarded
  use strict arg n
  select case n~k
    when "id" then do
      c = self~find(n~a)
      if c == .nil then do; self~constantNamed(n); self~refuse("TYPE", n~a "cannot be assigned to"); end
      return c
    end
    when "deref" then return self~pointed(self~sendWith(n~a~ev, .array~of(n~a)))
    when "cast" then if n~b~isA(.OcN) then if n~b~k == "ilist" then return self~literal(n)
    when "index" then do
      b = self~sendWith(n~a~ev, .array~of(n~a)); i = self~sendWith(n~b~ev, .array~of(n~b))
      if self~objectType(b~t) then return .array~of(b, "key", i)
      if self~number(b~t) then return self~pointed(self~shift(i, b))
      return self~pointed(self~shift(b, i))
    end
    when "arrow" then do
      b = self~sendWith(n~a~ev, .array~of(n~a))
      if b~v == .nil then self~refuse("NULL_POINTER", "->" || n~b "through nil: a message to nil is harmless, this is a crash")
      if b~v~isA(.OcObject) then do
        self~living(b~v)
        if \b~v~ivars~hasIndex(n~b) then self~refuse("UNDECLARED", self~article(b~v~cls~name) "has no ivar" n~b)
        return b~v~ivars[n~b]
      end
      c = self~pointed(b)
      if \c~v~isA(.OcStruct) then self~refuse("TYPE", "-> needs a pointer to a struct")
      return self~member(c~v, n~b)
    end
    when "dot" then do
      if n~a~k == "super" then return .array~of("super", "property", n~b)
      if n~a~k \== "super" then do
        b = .nil
        if wordpos(n~a~k, "id index deref dot arrow cast") > 0 then do
          if n~a~k == "cast" then do; if n~a~b~k \== "ilist" then b = self~sendWith(n~a~ev, .array~of(n~a)); else do; c = self~literal(n~a); if c~v~isA(.OcStruct) then return self~member(c~v, n~b); b = self~load(c); end; end
          else if n~a~k == "id" then do; c = self~find(n~a~a); if c \== .nil then if c~v~isA(.OcStruct) then return self~member(c~v, n~b); end
          else do
            c = self~place(n~a)
            if c~isA(.OcCell) then do; if c~v~isA(.OcStruct) then return self~member(c~v, n~b); b = self~load(c); end
            else do
              b = self~got(c)
              if b~v~isA(.OcStruct) then self~refuse("STRUCT_COPY", "a field of the struct that a property answers is set: that is a copy, and C does not allow it")
            end
          end
        end
        if b == .nil then b = self~sendWith(n~a~ev, .array~of(n~a))
      end
      return .array~of(b, "property", n~b)
    end
    otherwise nop
  end
  self~refuse("TYPE", "this cannot be assigned to")
/* (struct P){1, 2} and (int[]){1, 2}: a variable without a name */
::method literal private unguarded
  use strict arg n
  t = n~a; if t~pos("#") > 0 | t~pos("?") > 0 then t = self~settledType(t)
  if t~left(3) == "[*]" then t = "[" || self~countOf(t~substr(4), n~b) || "]" || t~substr(4)
  c = .OcCell~new(t, "a literal")
  if t~left(1) == "[" then self~seat(c, self~newArray(t, "a literal")); if t~left(1) == "{" then self~seat(c, self~newStruct(t))
  self~initial(c, n~b); return c

::method member private unguarded
  use strict arg s, f
  if \s~cells~hasIndex(f) then self~refuse("UNDECLARED", "a struct" s~name "has no field" f)
  return s~cells[f]

::method pointed private unguarded
  use strict arg p
  v = p~v
  if v == .nil then self~refuse("NULL_POINTER", "a NULL pointer is followed")
  if v~isA(.OcWild) then self~refuse("BAD_POINTER", "the address" self~hex(v~address) "is followed, and nothing is there")
  if v~isA(.OcObject) then self~refuse("UNSUPPORTED", "* on an object")
  if p~t == "cstr" & v~isA(.string) then v = self~asPointer(v)
  if p~t == "^void" then self~refuse("TYPE", "a void * is followed")
  if v == 0 & p~t == "int" then self~refuse("NULL_POINTER", "a NULL pointer is followed"); if \v~isA(.OcPtr) then self~refuse("TYPE", "* needs a pointer, not" self~words(p~t))
  if v~at < 1 | v~at > v~cells~items then do
    why = "element" (v~at - 1) "of" v~cells~items || ": outside the array"
    if v~isA(.OcRaw) then self~refuse("TYPE", "a pointer without a type is followed")
    v = self~across(v, 0, why); if v~at > v~cells~items then self~refuse("OUT_OF_BOUNDS", why)
  end
  return v~cells[v~at]

::method shift private unguarded
  use strict arg b, i
  if \self~whole(i~t) then self~refuse("TYPE", "a subscript must be a whole number")
  if b~v == .nil then self~refuse("NULL_POINTER", "a NULL pointer is used")
  if b~t == "cstr" & b~v~isA(.string) then b = .OcV~new("cstr", self~asPointer(b~v))
  if \b~v~isA(.OcPtr) then self~refuse("TYPE", "[ ] or arithmetic on" self~words(b~t))
  if b~v~isA(.OcRaw) | b~v~isA(.OcWild) | b~t == "^void" then do                    /* clang and gcc count bytes there */
    if b~v~isA(.OcWild) then do; w = 1; if b~t \== "^void" & b~t \== "cstr" then w = self~evSize(b~t~substr(2)); return .OcV~new(b~t, self~pointerAt(b~v~address + i~v * w, b~t)); end
    if b~t == "^void" then return .OcV~new("^void", self~shift(.OcV~new("cstr", self~retype(b~v, "char")), i)~v)
  end
  at = b~v~at + i~v
  if at < 1 | at > b~v~cells~items + 1 then self~outOf(b~v, at)
  return .OcV~new(b~t, .OcPtr~new(b~v~cells, at))

::method outOf private unguarded                           /* a pointer that leaves its array is made; following it is another matter */
  use strict arg v, at
  if at < 1 then room = 1 - self~before2(v~cells); else room = 0
  if at < 1 & at < room then nop
  else if at < 1 then return
  if at > v~cells~items + 1 then if (at - v~at + 1) * self~evSize(self~elemOf(v)) <= self~room(v) then return
  self~note("POINTER_OUTSIDE", "a pointer to element" (at - 1) "of" v~cells~items "is made: C allows one past the end and no further, and none before the beginning, though it works until it is followed")
::method before2 private unguarded                         /* elements before this row in the rows around it */
  use strict arg l
  n = 0; if \l~isA(.OcRun) then return 0; w = self~evSize(l~of); if w = 0 then return 0
  do forever; o = l~owner; if \o~isA(.OcCell) then leave; x = o~within; if \x~isA(.OcRun) then leave; n = n + (o~nth - 1) * self~evSize(x~of); l = x; end
  return n % w
::method got private unguarded
  use strict arg p
  if p~isA(.OcCell) then return self~load(p)
  if p[1]~isA(.string) then return self~eval(.OcN~new("msg", self~underLine, .OcN~new("super", 0), self~getterOf(self~frame~me~v, p[3]), .array~new))
  if p[2] == "key" then do
    if self~whole(p[3]~t) then return self~send(p[1], "objectAtIndexedSubscript:", .array~of(p[3]))
    return self~send(p[1], "objectForKeyedSubscript:", .array~of(p[3]))
  end
  return self~send(p[1], self~getterOf(p[1]~v, p[3]), .array~new)

::method getterOf private unguarded
  use strict arg o, name
  c = .nil
  if o~isA(.OcObject) then c = o~cls
  do while c \== .nil
    if c~props~hasIndex(name) then return c~props[name]["getter"]
    c = c~up
  end
  if o == .nil | o~isA(.OcObject) then return self~askedAs(name, o)
  return name
/* properties of Foundation whose getter is called is.. */
::constant isNames "undoing redoing undoRegistrationEnabled cancellable pausable paused indeterminate adaptive executing finished cancelled concurrent asynchronous ready suspended valid lenient leapMonth atEnd fileURL daylightSavingTime validDate absolutePath mainThread"
::method askedAs private unguarded
  use strict arg name, o = .nil
  if wordpos(name, self~isNames) = 0 then return name
  if o \== .nil then if self~finds2(o~cls, name) then return name
  return "is" || name~left(1)~upper || name~substr(2)

::method put private unguarded
  use strict arg p, x
  if p~isA(.OcCell) then do
    if p~const then self~refuse("CONST", p~name "is const")
    if p~holds = -1 then self~refuse("CAPTURED", p~name "is a block's own copy and cannot be assigned: __block would share it")
    self~store(p, x); return
  end
  if p[2] == "key" then do
    if self~whole(p[3]~t) then self~send(p[1], "setObject:atIndexedSubscript:", .array~of(x, p[3]))
    else self~send(p[1], "setObject:forKeyedSubscript:", .array~of(x, p[3]))
    return
  end
  s = "set" || p[3]~left(1)~upper || p[3]~substr(2) || ":"
  if p[1]~isA(.string) then do
    o = self~frame~me~v; c = .nil; if o~isA(.OcObject) then c = o~cls
    do while c \== .nil; if c~props~hasIndex(p[3]) then do; s = c~props[p[3]]["setter"]; leave; end; c = c~up; end
    self~eval(.OcN~new("msg", self~underLine, .OcN~new("super", 0), s, .array~of(.OcN~new("ready", self~underLine, x)))); return
  end
  o = p[1]~v; if o~isA(.OcObject) then do
    c = o~cls
    do while c \== .nil
      if c~props~hasIndex(p[3]) then do
        if c~props[p[3]]["readonly"] then if \self~finds(o~cls, s, .false) then self~refuse("READONLY", "the property" p[3] "is readonly")
        s = c~props[p[3]]["setter"]; leave
      end
      c = c~up
    end
  end
  self~send(p[1], s, .array~of(x))

::method ev_deref unguarded
  use strict arg n
  p = self~sendWith(n~a~ev, .array~of(n~a))
  if p~t == "cstr" then return .OcV~new("char", self~charAt(p, 0))
  if p~v~isA(.OcFn) then return p
  return self~load(self~pointed(p))
::method ev_index unguarded
  use strict arg n
  b = self~sendWith(n~a~ev, .array~of(n~a))
  if b~t == "cstr" then return .OcV~new("char", self~charAt(b, self~sendWith(n~b~ev, .array~of(n~b))~v))
  i = self~sendWith(n~b~ev, .array~of(n~b))
  if self~number(b~t) then do; if i~t == "cstr" then return .OcV~new("char", self~charAt(i, b~v)); return self~load(self~pointed(self~shift(i, b))); end      /* 2[a] */
  if self~objectType(b~t) then return self~got(.array~of(b, "key", i))
  return self~load(self~pointed(self~shift(b, i)))
::method charAt private unguarded
  use strict arg s, i
  if s~v == .nil then self~refuse("NULL_POINTER", "a NULL string is read")
  if s~v~isA(.OcPtr) then do; c = self~load(self~pointed(self~shift(s, .OcV~new("long", i)))); return c~v; end
  if i < 0 | i > s~v~length then self~refuse("OUT_OF_BOUNDS", "character" i "of a string of" s~v~length)
  if i = s~v~length then return 0
  return self~wrap(s~v~subchar(i + 1)~c2d, "char")
::method ev_arrow unguarded
  use strict arg n
  return self~load(self~place(n))
::method ev_dot unguarded
  use strict arg n
  if n~a~k == "super" then return self~got(.array~of("super", "property", n~b))
  b = self~sendWith(n~a~ev, .array~of(n~a))
  if b~v~isA(.OcStruct) then return self~load(self~member(b~v, n~b))
  if \self~objectType(b~t) & b~t \== "#" then self~refuse("TYPE", "." || n~b "on" self~words(b~t))
  if n~d == "sorted" then do; self~sorting(.true); v = self~got(.array~of(b, "property", n~b)); self~sorting(.false); return v; end
  return self~got(.array~of(b, "property", n~b))
/* &((struct s *)0)->field : offsetof before there was one */
::method nilPlace private unguarded
  use strict arg n
  select case n~k
    when "arrow" then do
      b = n~a; if b~k \== "cast" then return .nil; if b~b~k == "num" then do; if b~b~b \= 0 then return .nil; end; else if b~b~k \== "id" then return .nil; else if b~b~a \== "NULL" then return .nil
      t = self~settledType(b~a); if t~left(2) \== "^{" then return .nil; f = self~fieldPlace(t~substr(3, t~length - 3), n~b); if f == .nil then return .nil
      return .array~of(f[1], f[2] % 8)
    end
    when "dot" then do; x = self~nilPlace(n~a); if x == .nil then return .nil; t = x[1]; if t~left(1) \== "{" then return .nil; f = self~fieldPlace(t~substr(2, t~length - 2), n~b); if f == .nil then return .nil; return .array~of(f[1], x[2] + f[2] % 8); end
    when "index" then do; x = self~nilPlace(n~a); if x == .nil then return .nil; t = x[1]; if t~left(1) \== "[" then return .nil; t = t~substr(t~pos("]") + 1); return .array~of(t, x[2] + self~eval(n~b)~v * self~evSize(t)); end
    otherwise return .nil
  end
::method ev_addr unguarded
  expose functions
  use strict arg n
  if wordpos(n~a~k, "arrow dot index") > 0 then do; x = self~nilPlace(n~a); if x \== .nil then do; if x[2] = 0 then return .OcV~new("^" || x[1], .nil); return .OcV~new("^" || x[1], .OcWild~new(x[2])); end; end
  if n~a~k == "id" then if functions~hasIndex(n~a~a) | self~cFunction(n~a~a) then if self~find(n~a~a) == .nil then return self~sendWith(n~a~ev, .array~of(n~a))
  if n~a~k == "deref" then do; v = self~sendWith(n~a~a~ev, .array~of(n~a~a)); if v~v \== .nil & (v~t~left(1) == "^" | v~t == "cstr") & v~t \== "^void" then return v; end
  if n~a~k == "index" then do
    b = self~sendWith(n~a~a~ev, .array~of(n~a~a))
    if b~t == "cstr" & b~v~isA(.string) then b = .OcV~new("cstr", self~asPointer(b~v))
    if b~v~isA(.OcPtr) then return self~shift(b, self~sendWith(n~a~b~ev, .array~of(n~a~b)))
  end
  p = self~place(n~a)
  if \p~isA(.OcCell) then self~refuse("TYPE", "& of a property or a subscript: it has no address")
  if p~bits > 0 then self~refuse("TYPE", "& of" p~name || ", a bit field: it has no address")
  if p~isA(.OcView) then return .OcV~new("^" || p~t, self~retype(.OcPtr~new(.OcViewRun~make(self, p~root, p~at, "char", self~evSize(p~t), p~name), 1), p~t))
  return .OcV~new("^" || p~t, .OcPtr~new(.array~of(p), 1))

::method ev_asgn unguarded
  use strict arg n
  if n~a == "" then do
    x = self~sendWith(n~c~ev, .array~of(n~c)); p = self~place(n~b)
    if p~isA(.OcCell) then do
      self~selfAssign(n, p)
      if p~weak & x~v~isA(.OcObject) then if self~temporary(x~v) then self~note("WEAK_AT_ONCE", p~name "is weak and nobody else keeps the new object: it is gone again at once")
      self~put(p, x); return self~load(p)
    end
    self~put(p, x)
    return x
  end
  k = n~b~k; right = .nil
  if wordpos(n~c~k, "num id") = 0 then if k == "id" | k == "deref" | k == "arrow" then right = self~sendWith(n~c~ev, .array~of(n~c))      /* as clang does it: the right side first, but not for a property */
  else if k \== "cast" then do; w = self~typeOf(n~b~a); if \self~objectType(w) & w \== "#" & w \== "" then right = self~sendWith(n~c~ev, .array~of(n~c)); end
  p = self~place(n~b)
  old = self~got(p)
  self~together(p)
  if right == .nil then right = self~sendWith(n~c~ev, .array~of(n~c))
  x = self~arith(n~a, old, right)
  self~put(p, x)
  if p~isA(.OcCell) then return self~load(p)
  return x

::method selfAssign private unguarded
  use strict arg n, p
  if n~b~k == "id" & n~c~k == "id" then if n~b~a == n~c~a then do
    what = "it changes nothing"; f = self~frame
    if f~me \== .nil then if f~me~v~isA(.OcObject) then if f~me~v~ivars~hasIndex(n~b~a) then what = "it hides the ivar of the same name, which is probably meant"
    self~note("SELF_ASSIGNMENT", n~b~a "is assigned to itself:" what)
  end

::method ev_pre unguarded
  use strict arg n
  p = self~place(n~b)
  x = self~arith(n~a~left(1), self~got(p), .OcV~new("int", 1))
  self~put(p, x)
  return self~got(p)
::method ev_post unguarded
  use strict arg n
  p = self~place(n~b); old = self~got(p); self~together(p)
  self~put(p, self~arith(n~a~left(1), old, .OcV~new("int", 1)))
  return old

::method ev_cond unguarded
  use strict arg n
  if self~test(n~a) then x = self~sendWith(n~b~ev, .array~of(n~b))
  else x = self~sendWith(n~c~ev, .array~of(n~c))
  if \self~number(x~t) then return x
  /* the answer has the type both arms share, whichever is taken */
  a = self~typeOf(n~b); b = self~typeOf(n~c)
  if \self~number(a) | \self~number(b) then return x
  t = self~common(a, b)
  return .OcV~new(t, self~convert(x, t))

/* the type an expression will have, without carrying it out; "" not known */
::method typeOf private unguarded
  expose functions enums
  use strict arg n
  select case n~k
    when "num" then return n~a
    when "id" then do
      c = self~find(n~a); if c == .nil then c = self~find("=" || n~a); if c \== .nil then return c~t
      if enums~hasIndex(n~a) then return self~constantNamed(n)~t
      if functions~hasIndex(n~a) then return "~" || functions[n~a]~ret
      if self~cFunction(n~a) then return "~"
      return self~constantNamed(n)~t
    end
    when "cast" then do; t = n~a; if t~pos("typeof#") > 0 | t~pos("[?") > 0 then t = self~settledType(t); if t~left(3) == "[*]" then t = "[" || self~countOf(t~substr(4), n~b) || "]" || t~substr(4); return t; end
    when "addr" then do; t = self~typeOf(n~a); if t == "" then return ""; if t~left(1) == "~" then return "!" || t~substr(2); if t == "char" then return "cstr"; return "^" || t; end
    when "alignof", "offset" then return "ulong"
    when "wstr" then return "[" || .OcLex~points(n~a, n~line, n~b)~items + 1 || "]" || n~b
    when "generic" then return self~typeOf(self~chosen(n))
    when "labelof" then return "^void"
    when "sel" then return ":"
    when "oarr" then return "@NSArray"
    when "odict" then return "@NSDictionary"
    when "blk" then return "?" || n~a
    when "sizeof" then return "ulong"
    when "ready" then return n~a~t
    when "str" then return "cstr"
    when "ostr" then return "@NSString"
    when "box" then return "@NSNumber"
    when "within" then do; l = n~a~a; if l~items = 0 then return "void"; if l~lastItem~k == "expr" then return self~typeOf(l~lastItem~a); return ""; end
    when "vaarg" then return n~b
    when "logic" then return "int"
    when "asgn", "pre", "post" then return self~typeOf(n~b)
    when "comma" then return self~typeOf(n~b)
    when "un" then do; if n~a == "!" then return "int"; return self~promote(self~typeOf(n~b)); end
    when "cond" then do
      a = self~typeOf(n~b); b = self~typeOf(n~c)
      if self~number(a) & self~number(b) then return self~common(a, b)
      a = self~decayed(a); b = self~decayed(b); if self~number(a) | (a == "@" & self~nilNode(n~b)) then return b
      return a
    end
    when "bin" then do
      if wordpos(n~a, "< > <= >= == !=") > 0 then return "int"
      a = self~typeOf(n~b); b = self~typeOf(n~c)
      if n~a == "<<" | n~a == ">>" then return self~promote(a)
      if self~number(a) & self~number(b) then return self~common(a, b)
      a = self~decayed(a); b = self~decayed(b)
      if self~number(b) then return a; if self~number(a) then return b; if a == "" | b == "" then return ""
      return "long"
    end
    when "index", "deref" then do
      a = self~typeOf(n~a)
      if a == "cstr" then return "char"
      if a~left(1) == "^" then return a~substr(2)
      if a~left(1) == "[" then return a~substr(a~pos("]") + 1)
      return ""
    end
    when "call" then do
      if n~a~k == "id" then do
        if functions~hasIndex(n~a~a) then return functions[n~a~a]~ret
        k = wordpos(n~a~a, "strlen sizeof strcmp abs sqrt pow fabs floor ceil fabsf sqrtf malloc calloc realloc strcpy strcat strchr strstr memcpy atoi labs rand putchar puts printf sin cos exp log NSMakeRange NSStringFromClass NSStringFromSelector"); if k > 0 & self~find(n~a~a) == .nil then return word("ulong ulong int int double double double double double float float ^void ^void ^void cstr cstr cstr cstr ^void int long int int int int double double double double {NSRange} @NSString @NSString", k)
      end
      a = self~typeOf(n~a); if "!?~"~pos(a~left(1)) > 0 & a~length > 1 then return a~substr(2); return ""
    end
    when "msg" then return self~answers(n~b)
    when "dot", "arrow" then do
      a = self~typeOf(n~a); if n~k == "arrow" then do; a = self~decayed(a); a = a~substr(2); end
      if a~left(1) == "{" then do; f = self~fieldPlace(a~substr(2, a~length - 2), n~b); if f == .nil then return ""; if f[3] > 0 & f[3] < 32 then return "int"; return f[1]; end
      if n~k == "dot" then do; t = self~answers(n~b); if t == "" | t == "@" then if self~isNames~wordpos(n~b) > 0 then return self~answers(self~askedAs(n~b)); return t; end
      return ""
    end
    otherwise return ""
  end
::method decayed private unguarded
  use strict arg t
  if t~left(1) == "[" then do; t = t~substr(t~pos("]") + 1); if t == "char" then return "cstr"; return "^" || t; end
  if t~left(1) == "~" then return "!" || t~substr(2)
  if t == "^char" then return "cstr"
  return t
::method nilNode private unguarded
  use strict arg n
  if n~k \== "id" then return .false; return wordpos(n~a, "nil Nil NULL") > 0
/* _Generic: the arm for the type of the first */
::method chosen private unguarded
  use strict arg n
  t = self~decayed(self~typeOf(n~a)); if t == "" then t = self~decayed(self~eval(n~a)~t)
  if n~c == .true then do x over n~b; if x[1] == "const" t then return x[2]; end
  do x over n~b; w = x[1]; if w == "" then iterate; if w~left(6) == "const " then do; if t \== "cstr" | (n~a~k == "id" & \n~c) then iterate; w = "cstr"; end; if w~pos("typeof#") > 0 then w = self~settledType(w); if self~decayed(w) == t then return x[2]; end
  do x over n~b; if x[1] == "" then return x[2]; end
  self~refuse("TYPE", "_Generic has no arm for" self~words(t))
::method ev_generic unguarded
  use strict arg n
  return self~eval(self~chosen(n))
::method ev_sametype unguarded
  use strict arg n
  a = self~settledType(n~a); b = self~settledType(n~b)
  if a~left(1) == "[" & b~left(1) == "[" then if a~left(3) == "[*]" | b~left(3) == "[*]" then do; a = a~substr(a~pos("]")); b = b~substr(b~pos("]")); end
  return .OcV~new("int", a == b)
::method ev_alignof unguarded
  use strict arg n
  t = n~a; if \t~isA(.string) then t = self~typeOf(t); if t == "" then self~refuse("UNSUPPORTED", "_Alignof of this expression"); return .OcV~new("ulong", self~alignOf(self~settledType(t)))
::method ev_wstr unguarded
  use strict arg n
  if n~d == "" then do
    l = .OcLex~points(n~a, n~line, n~b); l~append(0); a = .OcRun~make(n~b)
    do i = 1 to l~items; c = .OcCell~new(n~b, "a wide text"); c~within = a; c~nth = i; c~v = l[i]; c~set = .true; c~const = .true; a~append(c); end
    n~d = .OcV~new("^" || n~b, .OcPtr~new(a, 1))
  end
  return n~d
::method ev_elvis unguarded
  use strict arg n
  a = self~sendWith(n~a~ev, .array~of(n~a))
  if self~truth(a) then return a
  return self~sendWith(n~b~ev, .array~of(n~b))
::method ev_logic unguarded
  use strict arg n
  a = self~truth(self~sendWith(n~b~ev, .array~of(n~b)))
  if n~a == "&&" then do
    if \a then return .OcV~new("int", 0)
  end
  else if a then return .OcV~new("int", 1)
  return .OcV~new("int", self~truth(self~sendWith(n~c~ev, .array~of(n~c))))
::method ev_un unguarded
  use strict arg n
  x = self~sendWith(n~b~ev, .array~of(n~b))
  if n~a == "!" then return .OcV~new("int", \self~truth(x))
  if \self~number(x~t) then self~refuse("TYPE", n~a "on" self~words(x~t))
  t = self~promote(x~t)
  select case n~a
    when "+" then return .OcV~new(t, x~v)
    when "-" then do; if \self~whole(t) then return .OcV~new(t, self~negative(x~v)); return self~arith("-", .OcV~new(t, 0), .OcV~new(t, x~v)); end
    otherwise do
      if \self~whole(t) then self~refuse("TYPE", "~ on a double")
      return .OcV~new(t, self~wrap(-x~v - 1, t))
    end
  end

::method promote unguarded
  use strict arg t
  if wordpos(t, "bool char uchar short ushort") > 0 then return "int"
  return t

::method common unguarded
  use strict arg a, b
  if a == b then if wordpos(a, "int double long ulong") > 0 then return a
  a = self~promote(a); b = self~promote(b)
  do t over .array~of("double", "float", "uint128", "int128", "ulong", "long", "uint"); if a == t | b == t then return t; end
  return "int"

::method ev_bin unguarded
  use strict arg n
  a = self~sendWith(n~b~ev, .array~of(n~b)); b = self~sendWith(n~c~ev, .array~of(n~c))
  if a~t == "int" then if b~t == "int" then return self~arith(n~a, a, b)
  if self~whole(a~t) & self~whole(b~t) then if wordpos(n~a, "< > <= >= - ==") > 0 then self~signs(n~a, a, b)
  if n~d == "setter" then do; self~sorting(.true); r = self~arith(n~a, a, b); self~sorting(.false); return r; end
  return self~arith(n~a, a, b)

/* -1 < [a count] : the -1 becomes a huge unsigned number */
::method signs private unguarded
  use strict arg op, a, b
  t = self~common(a~t, b~t)
  if t~left(1) \== "u" then return
  if op == "-" then do
    if a~v < b~v & a~v >= 0 then self~note("UNSIGNED_WRAP", a~v "-" b~v "in unsigned numbers is not" (a~v - b~v) || ": it is a huge number")
    return
  end
  if (a~v < 0 | b~v < 0) & op \== "==" then self~note("SIGN_MIXED", "a negative number is compared with an unsigned one, and becomes a huge number first")

::method arith unguarded
  use strict arg op, a, b
  if a~t == "int" then if b~t == "int" then do             /* most sums of all */
    x = a~v; y = b~v; v = .nil
    select case op
      when "+" then v = x + y
      when "-" then v = x - y
      when "*" then v = x * y
      when "<" then return .OcV~new("int", x < y)
      when ">" then return .OcV~new("int", x > y)
      when "==" then return .OcV~new("int", x = y)
      when "<=" then return .OcV~new("int", x <= y)
      when ">=" then return .OcV~new("int", x >= y)
      when "!=" then return .OcV~new("int", x \= y)
      when "%" then if y > 0 then return .OcV~new("int", x // y)
      when "/" then if y > 0 then return .OcV~new("int", x % y)
      otherwise nop
    end
    if v \== .nil then if v <= 2147483647 then if v >= -2147483648 then return .OcV~new("int", v)
  end
  if \self~number(a~t) | \self~number(b~t) then return self~pointers(op, a, b)
  if op == "<<" | op == ">>" then do
    if \self~whole(a~t) | \self~whole(b~t) then self~refuse("TYPE", op "on a double")
    t = self~promote(a~t); bits = self~evSize(t) * 8
    if b~v < 0 | b~v >= bits then self~refuse("UB_SHIFT", "a shift by" b~v "in a number of" bits "bits")
    if op == "<<" then do
      v = a~v * 2 ** b~v; r = .OcInt~range(t)
      if t~left(1) \== "u" then do                         /* every compiler shifts the bits, though C does not promise it */
        if a~v < 0 then self~note("SHIFT_NEGATIVE", "a negative number is shifted left: C does not define it, compilers shift its bits")
        else if v > r[2] then self~note("SHIFT_OVERFLOW", a~v "<<" b~v "does not fit" self~words(t) || ": C does not define it, compilers drop the bits; 1u << n is the safe way")
      end
      return .OcV~new(t, self~wrap(v, t))
    end
    q = 2 ** b~v; v = a~v % q
    if a~v < 0 & v * q \= a~v then v = v - 1
    return .OcV~new(t, v)
  end
  t = self~common(a~t, b~t)
  x = self~convert(a, t); y = self~convert(b, t)
  if wordpos(op, "== != < > <= >=") > 0 then do
    if t == "double" | t == "float" then if wordpos(x, "INF -INF NAN") > 0 | wordpos(y, "INF -INF NAN") > 0 then return .OcV~new("int", self~oddCompare(op, x, y))
    numeric digits 1100
    select case op
      when "==" then r = x = y
      when "!=" then r = x \= y
      when "<" then r = x < y
      when ">" then r = x > y
      when "<=" then r = x <= y
      otherwise r = x >= y
    end
    return .OcV~new("int", r)
  end
  if t == "double" | t == "float" then do
    if wordpos(op, "+ - * /") > 0 then if x = 0 | y = 0 | wordpos(x, "INF -INF NAN") > 0 | wordpos(y, "INF -INF NAN") > 0 then do
      v = self~oddSum(op, x, y); if v \== "" then return .OcV~new(t, v)
    end
    numeric digits 840
    select case op
      when "+" then v = x + y
      when "-" then v = x - y
      when "*" then v = x * y
      when "/" then do
        numeric digits 60; v = x / y                         /* a quotient of two doubles is never nearly halfway */
        if abs(v) < 1E-280 then do; numeric digits 840; v = x / y; end
        numeric digits 840
      end
      otherwise self~refuse("TYPE", op "on a double")
    end
    bits = 53; if t == "float" then bits = 24
    return .OcV~new(t, .OcFloat~round(v, bits))
  end
  if t~right(3) == "128" then numeric digits 90
  select case op
    when "+" then v = x + y
    when "-" then v = x - y
    when "*" then v = x * y
    when "/", "%" then do
      if y = 0 then self~refuse("UB_DIVISION", "a division by 0")
      if op == "/" then v = x % y
      else do; v = x // y; if x % y > .OcInt~range(t)[2] then self~refuse("UB_OVERFLOW", x "%" y "does not fit" self~words(t)); end
    end
    otherwise do
      n = self~evSize(t) * 8
      p = 2 ** n; if x < 0 then x = x + p; if y < 0 then y = y + p
      l = n / 4
      x = x~d2x(l)~x2c; y = y~d2x(l)~x2c
      select case op
        when "&" then v = x~bitAnd(y)
        when "|" then v = x~bitOr(y)
        otherwise v = x~bitXor(y)
      end
      return .OcV~new(t, self~wrap(v~c2x~x2d, t))
    end
  end
  r = .OcInt~range(t)
  if v < r[1] | v > r[2] then do
    if t~left(1) \== "u" then self~refuse("UB_OVERFLOW", x op y "does not fit" self~words(t))
    v = self~wrap(v, t)
  end
  return .OcV~new(t, v)

::method pointers private unguarded
  use strict arg op, a, b
  if wordpos(op, "== !=") > 0 then do
    if a~t == "cstr" & a~v~isA(.string) & b~v~isA(.OcPtr) then a = .OcV~new("cstr", self~asPointer(a~v))      /* a literal and a place in it */
    if b~t == "cstr" & b~v~isA(.string) & a~v~isA(.OcPtr) then b = .OcV~new("cstr", self~asPointer(b~v))
    if a~v~isA(.OcPtr) & b~v~isA(.OcPtr) then r = self~samePlace(a~v, b~v)
    else if a~v~isA(.OcFn) & b~v~isA(.OcFn) then r = a~v~def == b~v~def & a~v~kind == b~v~kind
    else if a~v == .nil | b~v == .nil then r = self~nothing(a) & self~nothing(b)
    else if (self~number(a~t) & a~v~isA(.string) & b~v \== .nil & self~nothing(a)) | (self~number(b~t) & self~nothing(b)) then r = .false      /* nothing has the address 0 */
    else do
      r = a~v == b~v
      if self~builtText(a~v) & self~builtText(b~v) then do; if \self~anyOrder then self~note("STRING_IDENTITY", op "on two strings asks if they are one object, not the same text: isEqualToString: compares the text"); end
      else if self~boxed(a~v) & self~boxed(b~v) then do; if \self~anyOrder then self~note("NUMBER_IDENTITY", op "on two NSNumbers asks if they are one object, not the same number"); end
      else if self~number(a~t) \== self~number(b~t) then self~refuse("TYPE", self~words(a~t) "is compared with" self~words(b~t))
    end
    if op == "!=" then r = \r
    return .OcV~new("int", r)
  end
  if a~t == "cstr" & a~v~isA(.string) then a = .OcV~new("cstr", self~asPointer(a~v))
  if b~t == "cstr" & b~v~isA(.string) then b = .OcV~new("cstr", self~asPointer(b~v))
  if op == "+" & self~number(a~t) & (b~v~isA(.OcPtr) | b~v~isA(.OcFn)) then do; x = a; a = b; b = x; end
  if a~v~isA(.OcFn) & a~t == "^void" & (op == "+" | op == "-") then do                      /* addresses of labels */
    if self~number(b~t) then do; k = b~v; if op == "-" then k = -k; return .OcV~new("^void", self~pointerAt(self~addressOf(a~v) + k, "^void")); end
    if b~v~isA(.OcFn) & op == "-" then return .OcV~new("long", self~addressOf(a~v) - self~addressOf(b~v))
  end
  if a~v~isA(.OcPtr) & self~whole(b~t) then do
    if op == "+" then return self~shift(a, b)
    if op == "-" then return self~shift(a, .OcV~new("long", -b~v))
  end
  if a~v~isA(.OcPtr) & b~v~isA(.OcPtr) then do
    if op == "-" then do
      if a~v~cells \== b~v~cells then do
        x = self~rootOf(a~v); y = self~rootOf(b~v); if x[1] \== y[1] then self~refuse("UB_POINTERS", "two pointers into different arrays are subtracted")
        if a~v~cells~items = 1 & b~v~cells~items = 1 & \a~v~cells~isA(.OcRun) then self~note("UNRELATED_POINTERS", "pointers to two variables that are not in one array are subtracted: C does not say what that gives")
        w = max(1, self~evSize(self~elemOf(a~v))); if a~t == "^void" then w = 1; return .OcV~new("long", (x[2] - y[2]) % w)
      end
      return .OcV~new("long", a~v~at - b~v~at)
    end
    if wordpos(op, "< > <= >=") > 0 & a~v~cells \== b~v~cells then do
      if self~rootOf(a~v)[1] \== self~rootOf(b~v)[1] then self~note("UNRELATED_POINTERS", op "on pointers to two different variables: C does not say which comes first")
      return self~arith(op, .OcV~new("long", self~addressOf(a~v)), .OcV~new("long", self~addressOf(b~v)))
    end
    if wordpos(op, "< > <= >=") > 0 & a~v~cells == b~v~cells then return self~arith(op, .OcV~new("long", a~v~at), .OcV~new("long", b~v~at))
  end
  if self~boxed(a~v) | self~boxed(b~v) then self~refuse("TYPE", op "on an NSNumber: it is an object, and its number is asked for with intValue or doubleValue")
  if a~v == .nil & self~number(b~t) then return self~arith(op, .OcV~new("long", 0), b)
  if b~v == .nil & self~number(a~t) then return self~arith(op, a, .OcV~new("long", 0))
  self~refuse("TYPE", op "on" self~words(a~t) "and" self~words(b~t))

::method samePlace private unguarded
  use strict arg a, b
  if a == b then return .true
  if a~cells == b~cells & \a~isA(.OcWild) then return a~at = b~at
  if a~isA(.OcWild) | b~isA(.OcWild) then return self~addressOf(a) = self~addressOf(b)
  x = self~rootOf(a); y = self~rootOf(b); return x[1] == y[1] & x[2] = y[2]
::method nothing private unguarded
  use strict arg x
  if x~v == .nil then return .true
  if self~number(x~t) then return x~v = 0
  return .false

::method ev_within unguarded
  expose frames leap entering
  use strict arg n
  l = n~a~a; fr = frames~lastItem; mark = fr~scopes~items; fr~open; v = .OcV~new("void", .nil)
  do i = 1 to l~items
    if i = l~items & l[i]~k == "expr" then do; v = self~eval(l[i]~a); leave; end
    how = self~exec(l[i]); if how == "" then iterate
    if how == "G" then do; j = self~labelIn(n~a, fr~target); if j > 0 then do; if \self~isLabel(l[j], fr~target) then entering = .true; i = j - entering; iterate; end; end
    self~closeTo(fr, mark); leap = how; raise syntax 98.900 array("OCLEAP")
  end
  held = v~v~isA(.OcObject); if held then self~keep(v~v)
  if v~v~isA(.OcStruct) then v = .OcV~new(v~t, self~copyStruct(v~v))
  self~closeTo(fr, mark); if held then self~later(v~v)
  return v
::method ev_cast unguarded
  use strict arg n
  t = n~a
  if n~b~k == "ilist" then do
    c = self~literal(n); if c~t~left(1) == "[" then return .OcV~new("^" || c~t~substr(c~t~pos("]") + 1), .OcPtr~new(c~v, 1)); return .OcV~new(c~t, c~v)
  end
  if t~pos("#") > 0 | t~pos("?") > 0 then if t~pos("typeof#") > 0 | t~pos("[?") > 0 then t = self~settledType(t)
  x = self~sendWith(n~b~ev, .array~of(n~b)); f = x~t
  if t == "void" then return .OcV~new("void", .nil)
  if x~v \== .nil & t \== "bool" then do
    if self~number(t) then do
      if \self~number(f) then return self~asNumber(x, t)
    end
    else if self~number(f) & x~v \= 0 & (t~left(1) == "^" | t == "cstr") then return .OcV~new(t, self~pointerAt(self~convert(x, "ulong"), t))
  end
  if t == "^void" & f == "cstr" then if x~v~isA(.string) then return .OcV~new(t, self~asPointer(x~v))      /* a literal has bytes, whatever it is cast to */
  return .OcV~new(t, self~convert(x, t))
/* the address of something, cast to a whole number */
::method asNumber private unguarded
  use strict arg x, t
  v = x~v
  if v~isA(.OcObject) then if self~boxed(v) | self~builtText(v) | self~evSize(t) < 8 then self~refuse("TYPE", self~article(self~shownName(v)) "is cast to" self~words(t) || ": that is its address, not its value")
  if self~evSize(t) < 8 | \self~whole(t) then self~refuse("TYPE", self~words(x~t) "is cast to" self~words(t) || ", which is too small for an address")
  if v~isA(.string) & x~t == "cstr" then v = self~asPointer(v)
  if v~isA(.OcObject) then self~note("ADDRESS", "an address as a number: it is made up here, and differs from run to run elsewhere")
  return .OcV~new(t, self~wrap(self~addressOf(v), t))

::method ev_sizeof unguarded
  use strict arg n
  t = n~a; if t~isA(.string) then t = self~settledType(t)
  if \t~isA(.string) then do
    if t~k == "id" then do; c = self~find(t~a); if c == .nil then c = self~find("=" || t~a); if c \== .nil then t = c~t; end
    else if t~k == "wstr" then return .OcV~new("ulong", self~size(self~typeOf(t)))
    else if t~k == "str" then return .OcV~new("ulong", t~a~length + 1)
    if \t~isA(.string) then do; w = self~typeOf(t); if w \== "" then t = w; else t = self~sendWith(t~ev, .array~of(t))~t; end       /* C does not carry it out */
  end
  return .OcV~new("ulong", self~size(t))
::method evSize unguarded
  use strict arg t
  return self~size(t)
::method size private unguarded
  expose parse
  use strict arg t
  if t~left(1) == "{" then self~fieldsOf(t~substr(2, t~length - 2))      /* is it known? */
  if t~pos("#") > 0 | t~pos("?") > 0 then if t~pos("typeof#") > 0 | t~pos("[?") > 0 then t = self~settledType(t)
  return parse~layout~size(t)
::method alignOf unguarded
  expose parse
  use strict arg t
  if t~left(1) == "{" then self~fieldsOf(t~substr(2, t~length - 2))
  return parse~layout~align(t)

::method ev_box unguarded
  use strict arg n
  x = self~sendWith(n~a~ev, .array~of(n~a))
  if x~t == "cstr" then do
    if x~v == .nil then self~throwNew("NSInvalidArgumentException", "*** @( ) on a NULL C string")
    return .OcV~new("@NSString", self~fresh(self~newString(self~cText(x~v))))
  end
  if x~t == "^char" then return .OcV~new("@NSString", self~fresh(self~newString(self~txt(x))))      /* an array of characters */
  if x~t~left(1) == "{" then do                            /* the structs that Apple's headers call boxable */
    k = wordpos(x~t, "{NSRange} {CGPoint} {CGSize} {CGRect}"); if k > 0 then return self~send(.OcV~new("#", self~classNamed("NSValue")), word("valueWithRange: valueWithPoint: valueWithSize: valueWithRect:", k), .array~of(x))
  end
  if \self~number(x~t) then self~refuse("TYPE", "@(..) on" self~words(x~t))
  return .OcV~new("@NSNumber", self~newNumber(x))

::method ev_oarr unguarded
  use strict arg n
  a = .array~new
  do e over n~a
    x = self~convert(self~sendWith(e~ev, .array~of(e)), "@")
    if x == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSPlaceholderArray initWithObjects:count:]: attempt to insert nil object from objects[" || a~items || "]")
    a~append(x)
  end
  return .OcV~new("@NSArray", self~fresh(self~newArrayObject(a, "NSArray")))

::method ev_odict unguarded
  use strict arg n
  t = .OcTable~new(self)
  o = self~create("NSDictionary"); o~data = t
  do e over n~a
    k = self~convert(self~sendWith(e[1]~ev, .array~of(e[1])), "@"); x = self~convert(self~sendWith(e[2]~ev, .array~of(e[2])), "@")
    if x == .nil | k == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSPlaceholderDictionary initWithObjects:forKeys:count:]: attempt to insert nil object from objects[" || t~keys~items || "]")
    if t~at(k) = 0 then self~tablePut(o, k, x)
  end
  return .OcV~new("@NSDictionary", self~fresh(o))

::method ev_msg unguarded
  expose parse arc line callDeep
  use strict arg n
  line = n~line
  if arc then if wordpos(n~b, "retain release autorelease retainCount") > 0 then self~refuse("ARC_FORBIDS", n~b "cannot be sent under ARC")
  if n~a~k == "super" then do
    f = self~frame
    if f~cls == .nil then self~refuse("TYPE", "super outside a method")
    if arc & n~b == "dealloc" then self~refuse("ARC_FORBIDS", "[super dealloc] cannot be sent under ARC")
    args = self~values(n~c)
    c = self~find("self")
    callDeep = n~deep; return self~send(self~load(c), n~b, args, f~cls~up)
  end
  r = self~sendWith(n~a~ev, .array~of(n~a)); line = n~line
  if \self~objectType(r~t) & r~t \== "#" then self~refuse("TYPE", "[" || self~words(r~t) n~b || "]: only objects take messages")
  args = self~values(n~c); line = n~line
  if arc & n~b == "dealloc" then self~refuse("ARC_FORBIDS", "dealloc cannot be sent under ARC")
  if arc then if parse~inner \== "" then if wordpos(n~b, parse~inner) > 0 then self~lasting(r~v)
  callDeep = n~deep
  if n~d == "sorted" then do; self~sorting(.true); v = self~send(r, n~b, args); self~sorting(.false); end; else v = self~send(r, n~b, args)
  line = n~line
  return v

::method values private unguarded
  use strict arg list
  a = .array~new
  do x over list; a~append(self~sendWith(x~ev, .array~of(x))); end
  return a

::method ev_call unguarded
  expose functions line callDeep idle
  use strict arg n
  line = n~line; mine = idle == n; idle = .nil
  if n~a~k == "id" then do
    w = n~a~a
    c = self~find(w)
    if c == .nil then do
      if functions~hasIndex(w) then do; a = self~values(n~b); callDeep = n~deep; f = functions[w]; if mine then idle = 1
        if \self~anyDummy then if \self~callsWatched then if a~items = f~params~items then return self~enter(f, .nil, .nil, a)
        return self~callFunction(f, a); end
      if self~hasDummy(w) then do; a = self~values(n~b); return self~playDummy(w, ""); end
      if self~cFunction(w) then do; if n~d == "sorted" then do; self~sorting(.true); a = self~callC(w, n~b); self~sorting(.false); return a; end; return self~callC(w, n~b); end
      self~refuse("UNDECLARED", "the function" w "is not declared here")
    end
  end
  b = self~sendWith(n~a~ev, .array~of(n~a))
  args = self~values(n~b); line = n~line
  if b~t~left(1) == "!" | b~v~isA(.OcFn) then do
    if b~v == .nil then self~refuse("NULL_CALL", "a function is called through a pointer that is nil")
    v = self~callFn(b~v, args); ret = b~t~substr(2)
    if ret == "" | ret == "void" | v~t == "void" then return v
    return .OcV~new(ret, self~convert(v, ret))
  end
  if b~v \== .nil then if \b~v~isA(.OcObject) then self~refuse("TYPE", self~words(b~t) "is called")
  v = self~callBlock(b~v, args)
  return v

/* a block takes copies of what it uses, shares __block variables, and keeps
   self when an ivar is used */
::method ev_blk unguarded
  expose arc pools
  use strict arg n
  f = self~frame
  k = .OcBlock~new(n, f~cls)
  k~cells = .directory~new
  o = self~create(self~classNamed("NSObject")); o~cls = self~blockClass; o~data = k
  me = .false
  do w over n~d
    c = .nil
    if w~left(1) == "=" then do                        /* only its type is wanted */
      y = self~find(w~substr(2)); if y == .nil then y = self~find(w); if y \== .nil then do; x = .OcCell~new(y~t, w); x~holds = -1; k~cells[w] = x; end; iterate
    end
    do i = f~scopes~items to 1 by -1
      if f~scopes[i]~names~hasIndex(w) then do; c = f~scopes[i]~names[w]; leave; end
    end
    if c == .nil then do
      if f~me \== .nil then if f~me~v~isA(.OcObject) then if f~me~v~ivars~hasIndex(w) then me = .true
      iterate
    end
    self~capture(k, w, c)
  end
  if me & \k~cells~hasIndex("self") then self~capture(k, "self", self~find("self"))
  self~fresh(o); if k~stack \== "" then if pools~items > 0 then k~home = pools~lastItem
  /* clang keeps what the literal took until the braces round it close */
  if self~keepJournal then do c over k~cells~allItems; if c~shared then self~flows(o); end
  if arc & k~cells~items > 0 then do; x = .OcCell~new("?", ""); x~owned = .true; f~scopes~lastItem~order~append(x); self~store(x, .OcV~new("?", o)); end
  return .OcV~new("?" || n~a, o)

::method capture private unguarded
  expose arc
  use strict arg k, w, c
  if c~shared then do; c~holds = c~holds + 1; k~cells[w] = c; return; end
  if c~t~left(1) == "[" then self~refuse("CAPTURED", "a block cannot take the C array" w)
  x = .OcCell~new(c~t, c~name); x~weak = c~weak; x~holds = -1
  x~unsafe = c~unsafe; x~owned = self~objectType(c~t) & \c~weak & \(arc & c~unsafe)
  if \arc & x~owned then do; x~owned = .false; k~wants~append(x); k~stack = "literal"; end
  if c~set then self~store(x, .OcV~new(c~t, c~v))
  k~cells[w] = x
/* without ARC a block keeps what it took only once it is copied, and lets go when the last copy goes */
::method risen private unguarded
  use strict arg o
  o~data~stack = "copied"; do x over o~data~wants; x~owned = .true; if x~v~isA(.OcObject) then self~keep(x~v); end
::method fallen private unguarded
  use strict arg o
  o~data~stack = "literal"; do x over o~data~wants; x~owned = .false; if x~v~isA(.OcObject) then self~drop(x~v); end
::method poolLets private unguarded                 /* the literal itself goes with its pool; the copies stay */
  use strict arg o, q, i
  b = o~data; if b~stack == "copied" & b~home == q then if q~index(o) = i then b~stack = ""

/* ---- what is left when the program has ended ---- */
::method leftBehind private unguarded
  expose live globals statics arc notes passed classes bare
  rest = .array~new; marked = .identityTable~new; bare = \arc      /* without ARC no ivar says whether it keeps: what is still in one can be reached */
  do c over globals~allItems; self~mark(c~v, marked); end
  do c over statics~allItems; self~mark(c~v, marked); end
  do o over self~roots; self~mark(o, marked); end
  do c over classes~allItems; if c~tied \== .nil then do x over c~tied~allItems; if x[2] & x[1]~isA(.OcObject) then self~mark(x[1], marked); end; end
  bare = .false
  do o over live~allIndexes
    if o~rc < 0 | marked~hasIndex(o) then iterate
    if wordpos(o~cls~name, "NSArray NSDictionary") > 0 then do; if self~walk(o)~items = 0 then iterate; end      /* the empty ones are one object, and stay */
    rest~append(o)
  end
  if rest~items = 0 then return
  told = .identityTable~new
  do o over rest~sortWith(.OcById~new)
    if told~hasIndex(o) then iterate
    path = self~cycle(o)
    if path \== .nil then do
      w = ""
      do step over path; told[step[1]] = 1; w = w || self~shownName(step[1]) "(line" step[1]~line || ") -" || step[2] || "-> "; end
      self~note("RETAIN_CYCLE", "these keep each other and are never freed:" w || self~shownName(path[1][1]), path[1][1]~line)
      do step over path; self~mark(step[1], told); end
    end
  end
  last = .array~new                                          /* those a throw left first: they may keep others */
  do o over rest~sortWith(.OcById~new)
    if passed~hasIndex(o) then last~append(o)
  end
  do o over rest~sortWith(.OcById~new)
    if \passed~hasIndex(o) then last~append(o)
  end
  do o over last
    if told~hasIndex(o) then iterate
    self~mark(o, told)
    if passed~hasIndex(o) & \arc then self~note("LEFT_BY_THROW", self~article(self~shownName(o)) "made here is never freed: a throw or longjmp went out of its pool, and no other pool was there", o~line)
    else if passed~hasIndex(o) then self~note("LEFT_BY_THROW", self~article(self~shownName(o)) "made here is never freed: an exception went past the variable that kept it, and ARC does not clean up behind an exception", o~line)
    else self~note("LEAK", self~article(self~shownName(o)) "made here is never freed (retain count" o~rc || ")" || self~howKept(o), o~line)
  end

/* where a leaked object was kept and let go: only when the author counts */
::method howKept private unguarded
  expose arc
  use strict arg o
  if arc | o~counts == .nil then return ""
  k = ""; l = ""
  do e over o~counts; if e[3] == "kept" then k = k e[2]; else l = l e[2]; end
  r = ""
  if k \== "" then r = "; kept on line(s)" || k~changeStr(" ", ", ")~substr(2)
  if l \== "" then r = r"; let go on line(s)" || l~changeStr(" ", ", ")~substr(2)
  return r
::method objects unguarded                     /* everything alive, for the debugger */
  expose live
  if \var("live") then return .array~new
  return live~allIndexes~sortWith(.OcById~new)

::method mark private unguarded
  use strict arg o, seen
  if \o~isA(.OcObject) then return
  if seen~hasIndex(o) then return
  seen[o] = 1
  do e over self~edges(o); self~mark(e[1], seen); end

/* what an object keeps: arrays of object, by what name */
::method edges private unguarded
  expose bare
  use strict arg o
  if \var("bare") then bare = .false
  r = .array~new
  c = o~cls
  do while c \== .nil
    do v over c~ivars
      x = o~ivars[v[1]]
      if x \== .nil then if x~owned | bare then if x~v~isA(.OcObject) then r~append(.array~of(x~v, v[1]))
    end
    c = c~up
  end
  if o~tied \== .nil then do x over o~tied~allItems; if x[2] & x[1]~isA(.OcObject) then r~append(.array~of(x[1], "associated")); end
  d = o~data
  select
    when d~isA(.OcBlock) then do w over d~cells~allIndexes
      x = d~cells[w]
      if x~owned & x~v~isA(.OcObject) then r~append(.array~of(x~v, "captured" w))
    end
    when d~isA(.array) then do x over d; if x~isA(.OcObject) then r~append(.array~of(x, "item")); end
    when d~isA(.OcTable) then do
      set = self~kindOf(o, "NSSet")                        /* there key and value are the same */
      do i = 1 to d~keys~items
        x = d~keys[i]; if x~isA(.OcObject) & \set then r~append(.array~of(x, "key"))
        x = d~values[i]; if x~isA(.OcObject) then r~append(.array~of(x, "value"))
      end
    end
    when d~isA(.directory) then do w over d~allIndexes~sort; if d[w]~isA(.OcObject) then r~append(.array~of(d[w], "inside" w)); end
    otherwise nop
  end
  if o~cls~builtin then self~moreEdges(o, r)
  return r

::method cycle private unguarded
  use strict arg start
  seen = .identityTable~new
  return self~search(start, start, seen, .array~new)

::method search private unguarded
  use strict arg o, goal, seen, path
  seen[o] = 1
  do e over self~edges(o)
    p = path~copy; p~append(.array~of(o, e[2]))
    if e[1] == goal then return p
    if seen~hasIndex(e[1]) then iterate
    r = self~search(e[1], goal, seen, p)
    if r \== .nil then return r
  end
  return .nil

/* ---- small services for Foundation ---- */
::method tempMark unguarded
  expose temps
  return temps~items
::method fatal unguarded                       /* thrown in a task: no @catch of somebody else's */
  expose uncatchable
  uncatchable = .true
::method classKnown unguarded
  expose classes
  use strict arg n
  if classes~hasIndex(n) then return classes[n]
  return .nil
::method numberOf unguarded
  use strict arg t, v
  return .OcV~new("@NSNumber", self~newNumber(.OcV~new(t, v)))
::method write unguarded
  expose out
  use strict arg s
  out~append(s)
::method logLine unguarded
  expose log
  use strict arg s
  log~append(s)
::attribute lastWord unguarded
::method cellLimit unguarded                /* elements of one array, and of all that malloc gave: some 600 bytes each */
  expose cellLimit
  if \var("cellLimit") then cellLimit = 1000000; return cellLimit
::method "cellLimit=" unguarded
  expose cellLimit
  use strict arg cellLimit
::method classesNow unguarded
  expose classes
  l = .array~new; do n over classes~allIndexes~sort; l~append(classes[n]); end; return l
::method isLaidOut unguarded
  expose parse
  use strict arg n
  return parse~structs~hasIndex(n)
::method protocolNamed unguarded
  expose parse
  use strict arg n
  return parse~protocols[n]
::method protocolNames unguarded
  expose parse
  l = .array~new; do n over parse~protocols~allIndexes~sort; l~append(n); end; return l
::method underLine unguarded
  expose line
  return line
::method poolOpen unguarded
  expose pools
  p = .array~new; pools~append(p)
  return p
::method selectors private unguarded
  use strict arg o
  r = .array~new
  if o~isA(.OcClass) then do
    c = o
    do while c \== .nil; r~appendAll(c~cmeth~allIndexes); r~appendAll(self~nativeList(c~name, .true)); c = c~up; end
    return r
  end
  c = o~cls
  do while c \== .nil; r~appendAll(c~imeth~allIndexes); r~appendAll(self~nativeList(c~name, .false)); c = c~up; end
  return r
::method responds unguarded
  use strict arg o, sel
  if o~isA(.OcClass) then yes = self~finds(o, sel, .true)
  else yes = self~finds(o~cls, sel, .false)
  if \yes & \o~isA(.OcClass) then yes = self~resolved(o~cls, sel)
  if \yes then self~maybe(o, sel)
  if o~isA(.OcClass) then return self~finds(o, sel, .true)
  return self~finds(o~cls, sel, .false)

/* ---- a state somebody can read ---- */
::method state unguarded
  expose frames line
  r = .array~new
  if \var("frames") then return r
  at = line
  do i = frames~items to 1 by -1
    f = frames[i]; if f~scopes~items = 0 then iterate
    vars = .array~new
    do s over f~scopes
      do c over s~order
        if c~name == "" | (c~name == "self" & c~t \== "@") then iterate
        vars~append(self~shownCell(c~name, c))
      end
    end
    if f~block then do                                  /* what the block took with it */
      took = f~scopes[1]~names
      do n over took~allIndexes~sort; vars~append(self~shownCell(n, took[n])); end
    end
    r~append(.array~of(f~name, vars, at)); at = f~calledAt
  end
  return r

::method shownCell private unguarded
  expose wordsOf
  use strict arg n, c
  quick = self~byId; v = c~v                           /* for the journal: what has not changed is the same array */
  if quick then do
    old = c~shown; if old \== .nil then if v == c~shownV then if old[1] == n then if old[3] = c~set then return old
    if v~isA(.string) then nop; else if v \== .nil then if \v~isA(.OcObject) then quick = .false
  end
  if \wordsOf~hasIndex(c~t) then wordsOf[c~t] = self~words(c~t)
  x = .array~of(n, self~say(c), c~set, wordsOf[c~t]); if quick then do; c~shown = x; c~shownV = v; end
  return x
/* everything alive: id, class, line made, count, ivars, what it holds */
::method objectState private unguarded
  expose live
  r = .array~new
  do o over self~objects
    if o~cls~name == "NSAutoreleasePool" then iterate
    iv = self~ivarsShown(o); h = .array~new
    do e over self~edges(o); h~append(.array~of(e[1]~id, e[2])); end
    r~append(.array~of(o~id, o~cls~name, o~line, o~rc, iv, h, self~sayValue("@", o)))
  end
  return r

::method say unguarded
  use strict arg c
  if c~isA(.OcView) then return self~viewShown(c)
  if \c~set then return "never given a value"
  return self~sayValue(c~t, c~v)
::method sayValue unguarded
  expose hops
  use strict arg t, v
  if v~isA(.string) then if wordpos(t, "double float cstr") = 0 then return v
  select
    when v == .nil then return "nil"
    when v~isA(.OcObject) then do
      if self~byId then return "01"x || v~id || "02"x
      if v~dead then return self~article(v~cls~name) "that is gone"
      if (self~builtText(v) | self~boxed(v)) & v~data == .nil then return v~cls~name "(line" v~line || ") before its init"
      if self~builtText(v) then return '@"' || v~data~string~left(min(60, v~data~length)) || '"'
      if self~boxed(v) then return "@" || self~sayValue(v~data~t, v~data~v)
      w = v~cls~name "(line" v~line || ")"
      if v~rc > 0 then w = w "count" v~rc
      if v~data~isA(.array) then w = w || "," v~data~items "item(s)"
      if v~data~isA(.OcTable) then w = w || "," v~data~keys~items "item(s)"
      return w
    end
    when v~isA(.OcClass) then return "class" v~name
    when v~isA(.OcPtr) then do
      if v~at < 1 | v~at > v~cells~items then return "a pointer past the end"
      c = v~cells[v~at]
      if \var("hops") then hops = 0; if hops = 4 then return "->" c~name          /* structs may point in a ring */
      hops = hops + 1; w = "->" c~name "=" self~say(c); hops = hops - 1; return w
    end
    when v~isA(.OcStruct) then do
      w = "{"; do f over v~order; w = w || f"=" || self~say(v~cells[f]) || " "; end
      return w~strip || "}"
    end
    when v~isA(.array) then return v~items "elements"
    when v~isA(.OcFn) then return "a function"
    when t == "double" | t == "float" then return .OcFloat~shortest(v)
    when t == "cstr" then do; if self~byId then v = v~changeStr("01"x, "01"x || "=" || "02"x); return '"' || v || '"'; end
    otherwise return v
  end

::method wrote private unguarded
  expose keepLedger ledger steps line hook fromOutside
  use strict arg c, v
  if \keepLedger & hook == .nil then return
  w = c~name
  if c~home \== .nil then w = c~home~cls~name || "(line" c~home~line || ")." || c~name
  self~notice("write", w)
  if \keepLedger then return
  old = "nothing"; if c~set then old = self~say(c)
  by = "PROGRAM"; if var("fromOutside") then if fromOutside then by = "OUTSIDE"
  new = self~sayValue(c~t, v)
  if self~writer == .nil then ledger~append(.array~of(ledger~items + 1, steps, line, w, old, new, by))
  self~event("WRITE", w, old, new, by)
::method event unguarded
  expose keepTrace keepJournal recorder writes events steps line
  use strict arg kind, where, old = "", new = "", by = "PROGRAM"
  if \(keepTrace | keepJournal) then return
  if \keepTrace then do
    if kind == "WRITE" then writes = writes + 1
    x = where || old || new
    if x~verify("\" || "000a0d"x, "M") > 0 then do; where = .OcRecording~coded(where); old = .OcRecording~coded(old); new = .OcRecording~coded(new); end
    recorder~event(steps, line, kind, where, old, new, by)
  end
  else events~append(.array~of(events~items + 1, steps, line, kind, where, old, new, by))
::method called private unguarded
  use strict arg o
  return o~cls~name "#" || o~id "(line" o~line || ")"

/* a C string as Rexx text, and text as memory that may not be written */
::method cText unguarded
  use strict arg v, most = (-1)
  if v == .nil then return .nil
  if \v~isA(.OcPtr) then do; if v~isA(.string) then if v~pos("00"x) > 0 then return v~left(v~pos("00"x) - 1); return v; end
  r = .mutableBuffer~new; i = v~at; if i < 1 then self~refuse("OUT_OF_BOUNDS", "a text that begins" 1 - i "before its array")
  do forever
    if most >= 0 then if r~length >= most then leave
    if i > v~cells~items then self~refuse("OUT_OF_BOUNDS", "the text in" v~cells[1]~name "has no zero at its end")
    c = self~load(v~cells[i]); if c~v = 0 then leave
    r~append(self~wrap(c~v, "uchar")~d2c); i = i + 1
  end
  return r~string
::method asPointer unguarded
  expose literals
  use strict arg s
  if \var("literals") then literals = .directory~new
  if \literals~hasIndex(s) then do
    a = .array~new
    do i = 1 to s~length + 1
      c = .OcCell~new("char", "a string literal"); c~set = .true; c~v = 0
      if i <= s~length then c~v = self~wrap(s~subchar(i)~c2d, "char")
      c~const = .true; a~append(c)
    end
    literals[s] = self~asRun("char", a)
  end
  return .OcPtr~new(literals[s], 1)

::class OcById
::constant module_version "0.38"
::constant module_lastChanged "2026-12-29"
::method compare unguarded
  use strict arg a, b
  return a~id - b~id

/* the values between braces, and how far they are read */
::class OcReader
::constant module_version "0.38"
::constant module_lastChanged "2026-12-29"
::attribute list unguarded
::attribute at unguarded
::method init unguarded
  expose list at
  use strict arg list
  at = 1
::class OcScope public
::constant module_version "0.38"
::constant module_lastChanged "2026-12-29"
::attribute names unguarded
::attribute order unguarded
::attribute tidy unguarded            /* __attribute__((cleanup(f))): cells, functions */
::method init unguarded
  expose names order tidy
  tidy = .nil; names = .directory~new; order = .array~new
::method add unguarded
  expose names order
  use strict arg c
  names[c~name] = c; order~append(c)

::class OcFrame public
::constant module_version "0.38"
::constant module_lastChanged "2026-12-29"
::attribute more get unguarded
::attribute more set unguarded
::attribute target unguarded            /* the label a goto is on its way to */
::attribute name unguarded
::attribute me unguarded
::attribute cls unguarded
::attribute scopes unguarded
::attribute ret unguarded
::attribute value unguarded
::attribute missing unguarded
::attribute sel unguarded
::attribute calledAt unguarded     /* the line it was called from */
::attribute caught unguarded
::attribute block unguarded
::attribute spot unguarded           /* the block and the statement in it, for setjmp */
::method init unguarded
  expose borrowed spot name me cls scopes ret value missing caught block sel calledAt
  use strict arg name, me, cls
  scopes = .array~new; ret = "void"; value = .nil; missing = .false; caught = .nil; block = .false; sel = ""; calledAt = 0; spot = .nil; borrowed = .nil
::attribute borrowed unguarded       /* what alloca gave: gone when the function returns */
::method borrow unguarded
  expose borrowed
  use strict arg r
  if borrowed == .nil then borrowed = .array~new; borrowed~append(r)
::method open unguarded
  expose scopes
  s = .OcScope~new; scopes~append(s)
  return s
