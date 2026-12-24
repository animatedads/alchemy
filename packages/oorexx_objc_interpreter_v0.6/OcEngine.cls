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
::requires "OcEveryNS.cls"
::requires "OcRecord.cls"
::options digits 60

::class OcEngine public subclass OcEveryNS
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute stepLimit
::attribute depthLimit
::attribute arc get
::attribute failAlloc
::attribute throwAt
::attribute stopAt
::attribute keepLedger
::attribute ledger get
::attribute hook
::attribute keepTrace
::attribute traceLimit
::attribute keepJournal
::attribute writer          /* an .OcWriter: the journal goes there as text */
::attribute keepCalls       /* events of kind CALL: what may answer nil or throw */
::attribute byId            /* objects in texts as ids, for the journal */
::attribute steps get
::attribute line get

::method init
  expose stepLimit depthLimit failAlloc throwAt stopAt keepLedger hook keepTrace traceLimit asked keepJournal byId touched fluid wordsOf
  self~writer = .nil; self~keepCalls = .false; self~input = ""
  keepJournal = .false; byId = .false; touched = .identityTable~new; fluid = .identityTable~new; wordsOf = .directory~new
  keepTrace = .false; traceLimit = 20000; asked = .array~new
  stepLimit = 1000000; depthLimit = 2000
  failAlloc = 0; throwAt = 0; stopAt = 0; keepLedger = .false; hook = .nil

::method run
  expose hook writes asThrow keepJournal recorder touched fluid uncatchable ledger trace events keepLedger keepTrace passed out log notes noted steps depth line thrown parse classes functions enums structs globals frames temps pools arc live nextId statics numbers
  use strict arg source, mode = ""
  out = .mutableBuffer~new; log = .array~new; notes = .array~new; noted = .set~new
  if keepJournal | self~writer \== .nil then do; keepJournal = .true; keepTrace = .false; end; asThrow = self~throwAt; steps = 0; depth = 0; line = 0; thrown = .nil; nextId = 0; uncatchable = .false; writes = 0; ledger = .array~new; trace = .array~new; events = .array~new; if keepTrace | keepJournal then keepLedger = .true; self~openFaults; recorder = .OcRecorder~new; if self~writer \== .nil then do; keepJournal = .true; recorder = self~writer; end; touched~empty; fluid~empty; numbers = .directory~new
  classes = .directory~new; globals = .directory~new; frames = .array~new; temps = .array~new; pools = .array~new
  live = .identityTable~new; passed = .identityTable~new; statics = .identityTable~new
  r = .directory~new
  r["outcome"] = "RETURN"; r["value"] = 0
  about = .directory~new; about["source"] = source; about["mode"] = mode; about["until"] = self~stopAt; about["changes"] = self~changes; about["calls"] = self~keepCalls + 0; about["input"] = self~input
  if mode == "" then about["mode"] = "auto"
  about["faults"] = self~faultsAsked; about["setUp"] = "plain"; if about["faults"]~items > 0 then about["setUp"] = "faults"
  if hook \== .nil | self~unwritable then about["setUp"] = "hook"
  if self~writer \== .nil then recorder~begin(.OcRecording~beginning(about))
  signal on syntax name stopped
  parse = .OcParse~new(.OcLex~scan(source))
  functions = parse~functions; enums = parse~enums; structs = parse~structs
  arc = parse~arc
  if mode == "arc" then arc = .true
  if mode == "mrc" then arc = .false
  self~openMore
  self~build
  if \functions~hasIndex("main") then .OcRefusal~at("NO_MAIN", 1, "there is no main")
  f = .OcFrame~new("main", .nil, .nil); frames~append(f)
  do g over parse~globals; self~declare(g, globals); end
  do c over classes~allItems; if c~cmeth~hasIndex("load") then self~callMethod(.OcV~new("#", c), c, c~cmeth["load"], .array~new); end
  args = .array~new
  if functions["main"]~params~items > 0 then do; a0 = .OcCell~new("cstr", "argv[0]"); a0~v = "program"; a0~set = .true; a1 = .OcCell~new("cstr", "argv[1]"); a1~set = .true; args = .array~of(.OcV~new("int", 1), .OcV~new("^cstr", .OcPtr~new(.array~of(a0, a1), 1))); end
  v = self~callFunction(functions["main"], args)
  r["value"] = v~v
  self~closeMore
  self~leftBehind
finish:
  r["ledger"] = ledger; r["trace"] = trace; r["events"] = events; r["output"] = out~string; r["log"] = log; r["notes"] = notes; r["steps"] = steps
  r["mode"] = "mrc"; if arc == .true then r["mode"] = "arc"
  if self~writer \== .nil then do; b = .array~new; .OcRecording~ending(b, r); recorder~begin(b); end
  else if keepJournal then do; r["events"] = recorder~events; r["recording"] = .OcRecording~new(recorder, r, about); end
  return r
stopped:
  c = condition("O"); m = ""
  if c~additional~isA(.array) then if c~additional~items > 0 then if c~additional[1]~isA(.string) then m = c~additional[1]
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
  else if m == "OCEXIT" then do; r["value"] = self~exitValue; signal finish; end
  else if m~left(8) == "OCREFUSE" then do
    parse var m . "1f"x code "1f"x l "1f"x w
    r["outcome"] = "REFUSE"; r["code"] = code; r["line"] = l; r["what"] = w
  end
  else do
    r["outcome"] = "REFUSE"; r["line"] = line
    r["code"] = "INTERNAL"; r["what"] = c~message "(line" c~position "of" c~program~changeStr("\", "/")~makeArray("/")~lastItem || ")"
    if m == "OCRANGE" then do; r["code"] = "FLOAT_RANGE"; r["what"] = "a double too large or too small for this interpreter"; end
    if c~code~string~left(1) == "5" then do; r["code"] = "MEMORY"; r["what"] = "no memory is left for this interpreter"; end
    if c~code~left(2) == "11" | c~code = 5.1 then do; r["code"] = "STACK_DEPTH"; r["what"] = "calls too deep for this interpreter"; end
  end
  r["value"] = ""; r["state"] = self~state; r["objects"] = self~objectState
  signal finish

::method asThrow private
  expose asThrow
  return asThrow
::method changes private
  expose asked
  return asked
/* an object that may look different from here on */
::method markTouched private
  expose keepJournal touched
  use strict arg o
  if keepJournal then if o~isA(.OcObject) then touched[o] = 1
/* what the journal is told before a step */
::method journalled private
  expose recorder steps line touched fluid writes out log notes
  self~byId = .true
  shown = self~state; seen = .array~new
  do o over fluid~allIndexes; touched[o] = 1; end
  do o over touched~allIndexes~sortWith(.OcById~new); seen~append(self~forJournal(o)); end
  self~byId = .false; touched~empty
  recorder~step(steps, line, shown, seen, .array~of(writes, recorder~count, out~length, log~items, notes~items))
::method forJournal private
  expose live
  use strict arg o
  self~byId = .false; t = self~sayValue("@", o); self~byId = .true
  if \live~hasIndex(o) | o~cls~name == "NSAutoreleasePool" then return .array~of(o~id, t, "")
  h = .array~new; do e over self~edges(o); h~append(.array~of(e[1]~id, e[2])); end
  return .array~of(o~id, t, o~cls~name || "00"x || o~line || "00"x || o~rc, self~ivarsShown(o), h)
::method ivarsShown private
  use strict arg o
  iv = .array~new; c = o~cls
  do while c \== .nil
    do v over c~ivars; iv~append(self~shownCell(v[1], o~ivars[v[1]])); end
    c = c~up
  end
  return iv

::method refuse
  expose line
  use strict arg code, what, at = (line)
  .OcRefusal~at(code, at, what)

/* legal, silent, and seldom meant: told once for each place */
::method note
  expose notes noted line
  use strict arg code, what, at = (line)
  if noted~hasIndex(code at) then return
  noted~put(code at)
  notes~append(.array~of(code, at, what))

/* ---- classes ---- */
::method build private
  expose parse classes arc
  do n over .OcParse~foundation~makeArray(" "); self~builtin(n); end
  todo = parse~classes~allIndexes
  do n over todo; self~make(n); end

::method builtin private
  expose classes
  use strict arg n
  if classes~hasIndex(n) then return classes[n]
  top = .nil
  if n \== "NSObject" & n \== "NSProxy" then do
    up = "NSObject"
    if n~left(9) == "NSMutable" then up = "NS" || n~substr(10)
    top = self~builtin(up)
  end
  up = ""; if n == "NSCountedSet" then up = "NSMutableSet"; if n == "NSDecimalNumber" then up = "NSNumber"; if n == "NSBlockOperation" then up = "NSOperation"
  if up \== "" then top = self~builtin(up)
  c = .OcClass~new(n, top, .true); classes[n] = c
  if n \== "NSObject" & wordpos(n, "NSString NSMutableString NSNumber NSArray NSMutableArray NSDictionary NSMutableDictionary NSSet NSMutableSet NSNull NSException NSError") > 0 then c~protocols~put("NSCopying")
  if n == "NSObject" then c~protocols~put("NSObject")
  return c

::method make private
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
    top = self~make2(d~superName)
    if top~builtin then if wordpos(top~name, "NSObject NSException NSError") = 0 then self~refuse("UNSUPPORTED", "a class of one's own under" top~name, d~line)
    c = .OcClass~new(n, top, .false); classes[n] = c
  end
  do p over d~protocols; c~protocols~put(p); end
  do v over d~ivars
    c~ivars~append(.array~of(v[1], v[2], v[3], self~objectType(v[2]) & arc & \v[3]~hasIndex("__weak") & \v[3]~hasIndex("__unsafe_unretained"), v[3]~hasIndex("__weak")))
  end
  do s over d~imeth~allIndexes; c~imeth[s] = d~imeth[s]; d~imeth[s]~cls = c; end
  do s over d~cmeth~allIndexes; c~cmeth[s] = d~cmeth[s]; d~cmeth[s]~cls = c; end
  do q over d~props; self~property(c, d, q); end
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

::method make2 private
  expose classes
  use strict arg n
  if classes~hasIndex(n) then return classes[n]
  c = self~make(n)
  if c == .nil then self~refuse("UNKNOWN_TYPE", "the class" n "is not known here")
  return c

::method finds private
  use strict arg c, sel, ofClass
  do while c \== .nil
    if ofClass then do; if c~cmeth~hasIndex(sel) then return .true; end
    else if c~imeth~hasIndex(sel) then return .true
    if c~builtin then if self~native(c~name, sel, ofClass) then return .true
    c = c~up
  end
  return .false

/* the accessors a property asks for, where the author wrote none */
::method property private
  expose arc
  use strict arg c, d, q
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
  p["name"] = n; p["type"] = q["type"]; p["getter"] = g; p["setter"] = s; p["rule"] = rule; p["readonly"] = a~hasIndex("readonly"); p["atomic"] = \a~hasIndex("nonatomic")
  c~props[n] = p
  if d~dynamic~hasIndex(n) | \d~implemented then return
  hasG = c~imeth~hasIndex(g); hasS = c~imeth~hasIndex(s)
  iv = "_" || n; if d~synth~hasIndex(n) then iv = d~synth[n]
  p["ivar"] = iv
  if hasG & (hasS | p["readonly"]) & \d~synth~hasIndex(n) then return
  there = .false
  do v over c~ivars; if v[1] == iv then there = .true; end
  if \there then c~ivars~append(.array~of(iv, q["type"], .set~new, object & (rule == "strong" | rule == "copy") & arc, rule == "weak"))
  if \hasG then do; m = .OcDef~new(g, "getter", q["type"], .array~new, .nil, q["line"]); m~cls = c; m~prop = p; c~imeth[g] = m; end
  if \hasS & \p["readonly"] then do; m = .OcDef~new(s, "setter", "void", .array~of(.array~of(q["type"], n, .set~new)), .nil, q["line"]); m~cls = c; m~prop = p; c~imeth[s] = m; end

::method classNamed
  expose classes
  use strict arg n
  return classes[n]

::method objectType
  use strict arg t
  return "@?"~pos(t~left(1)) > 0

/* ---- objects and who keeps them ---- */
::method create
  expose live nextId line
  use strict arg cls
  if cls~isA(.string) then cls = self~classNamed(cls)
  nextId = nextId + 1
  o = .OcObject~new(cls, line, nextId)
  live[o] = 1; self~markTouched(o); self~event("ALLOC", self~called(o), "", 1)
  c = cls
  do while c \== .nil
    do v over c~ivars
      x = .OcCell~new(v[2], v[1]); x~owned = v[4]; x~weak = v[5]; self~zero(x); x~home = o; if self~keepJournal then if "{^"~pos(v[2]~left(1)) > 0 then self~flows(o)
      o~ivars[v[1]] = x
    end
    c = c~up
  end
  return o

/* its text hangs on places that others write */
::method flows private
  expose fluid
  use strict arg o
  fluid[o] = 1

/* created here for someone else: gone with the statement or the pool,
   unless kept */
::method fresh
  use strict arg o
  self~later(o)
  return o

::method later
  expose arc temps pools
  use strict arg o
  if \o~isA(.OcObject) then return
  if o~rc < 0 then return
  if arc then temps~append(o)
  else do
    if pools~items = 0 then do; self~note("NO_POOL", "autoreleased with no @autoreleasepool round it: it is never freed"); return; end
    pools~lastItem~append(o)
  end

::method keep
  use strict arg o
  if \o~isA(.OcObject) then return
  if o~rc < 0 then return
  if o~dying & \o~dead then return
  if o~dead then self~refuse("USE_AFTER_FREE", "retain sent to" self~article(o~cls~name) "that is already gone")
  o~rc = o~rc + 1
  self~counted(o, "kept")

::method drop
  use strict arg o
  if \o~isA(.OcObject) then return
  if o~rc < 0 then return
  if o~dying & \o~dead then return
  if o~dead then self~refuse("OVER_RELEASE", "release sent to" self~article(o~cls~name) "made on line" o~line "that is already gone: one release too many")
  o~rc = o~rc - 1
  self~counted(o, "let go")
  if o~rc = 0 then self~destroy(o)

::method counted private
  expose keepLedger steps line
  use strict arg o, what
  self~markTouched(o)
  if self~keepTrace | self~keepJournal then do; k = "RETAIN"; was = o~rc - 1; if what == "let go" then do; k = "RELEASE"; was = o~rc + 1; end; self~event(k, self~called(o), was, o~rc); end
  if o~counts == .nil then o~counts = .array~new
  if keepLedger | o~counts~items < 40 then o~counts~append(.array~of(steps, line, what, o~rc))

::method destroy private
  expose live arc
  use strict arg o
  if arc then self~clearWeak(o)
  o~dying = .true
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

::method clearWeak private
  use strict arg o
  do c over o~weakCells; if c~v == o then do; c~v = .nil; self~markTouched(c~home); end; end
  o~weakCells = .array~new

/* the object's own holdings let go */
::method finish
  expose live arc fluid
  use strict arg o
  if o~dead then return
  fluid~remove(o); self~markTouched(o)
  o~dead = .true; live~remove(o); self~event("FREE", self~called(o))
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
::method parts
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
    when d~isA(.directory) then do x over d~allItems; if x~isA(.OcObject) then r~append(x); end
    otherwise nop
  end
  return r

::method letGo private
  use strict arg c
  if \c~alive then return
  c~alive = .false
  if c~v~isA(.OcStruct) then do x over c~v~cells~allItems; self~letGo(x); end
  if c~owned & c~v~isA(.OcObject) then do; o = c~v; self~drop(o); end

/* ---- places ---- */
::method zero
  use strict arg c
  c~set = .true; k = c~t~left(1)
  select
    when k == "{" then c~v = self~newStruct(c~t, .true)
    when k == "[" then c~v = self~newArray(c~t, c~name, .true)
    when "@?#:^!MP"~pos(k) > 0 | c~t == "cstr" then c~v = .nil
    otherwise c~v = 0
  end

::method newStruct
  expose structs arc
  use strict arg t, zeroed = .false
  n = t~substr(2, t~length - 2); s = .OcStruct~new(n); groups = .directory~new
  do f over structs[n]
    c = .OcCell~new(f[1], f[2]); c~owned = arc & self~objectType(f[1])
    if zeroed | c~owned then self~zero(c)
    else if "{["~pos(f[1]~left(1)) > 0 then do; c~v = self~blank(f[1], f[2]); c~set = .true; end
    s~add(c)
    if f~items > 2 then if f[3] > 0 then do
      if "@?"~pos(f[1]~left(1)) > 0 then self~refuse("UNSUPPORTED", "a union with" self~words(f[1]) "in it")
      if \groups~hasIndex(f[3]) then groups[f[3]] = .array~new; groups[f[3]]~append(c)
    end
  end
  do g over groups~allItems; do c over g
    o = .array~new; do x over g; if x \== c then o~appendAll(self~leaves(x)); end
    do x over self~leaves(c); if x~siblings == .nil then x~siblings = o; else x~siblings = x~siblings~union(o); end
  end; end
  return s

::method leaves private
  use strict arg c
  if "{["~pos(c~t~left(1)) = 0 then return .array~of(c)
  r = .array~new; l = c~v; if l~isA(.OcStruct) then do; l = .array~new; do n over c~v~order; l~append(c~v~cells[n]); end; end
  do x over l; r~appendAll(self~leaves(x)); end
  return r
::method newArray private
  expose arc
  use strict arg t, name, zeroed = .false
  parse var t "[" n "]" of
  a = .array~new
  do i = 1 to n
    c = .OcCell~new(of, name || "[" || (i - 1) || "]"); c~owned = arc & self~objectType(of)
    if zeroed | c~owned then self~zero(c)
    else if "{["~pos(of~left(1)) > 0 then do; c~v = self~blank(of, name); c~set = .true; end
    a~append(c)
  end
  return a

::method blank private
  use strict arg t, name
  if t~left(1) == "{" then return self~newStruct(t)
  return self~newArray(t, name)

::method load
  use strict arg c
  if \c~alive then self~gone(c)
  if \c~set then if c~siblings \== .nil then do x over c~siblings; if x~set then self~refuse("UNSUPPORTED", c~name "of a union is read, and" x~name "was written last: the bytes of a variable are not modelled"); end
  if \c~set then self~refuse("UNINITIALIZED", c~name "is read before it is given a value")
  self~touch(c, .false)
  if self~keepTrace | self~keepJournal then do
    w = c~name; if c~home \== .nil then w = c~home~cls~name || "(line" c~home~line || ")." || c~name
    x = self~say(c); self~event("READ", w, x, x)
  end
  if c~t~left(1) == "[" then return .OcV~new("^" || c~t~substr(c~t~pos("]") + 1), .OcPtr~new(c~v, 1))
  return .OcV~new(c~t, c~v)

::method store
  expose arc
  use strict arg c, x
  if \c~alive then self~gone(c)
  v = self~convert(x, c~t)
  if c~siblings \== .nil then do u over c~siblings; u~set = .false; u~v = .nil; end
  self~touch(c, .true); self~wrote(c, v); self~markTouched(c~home)
  if c~t~left(1) == "{" then do
    v = self~copyStruct(v); old = c~v; c~v = v; c~set = .true
    if old~isA(.OcStruct) then do e over old~cells~allItems; self~letGo(e); end
    return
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
  if c~owned & old~isA(.OcObject) then self~drop(old)

::method copyStruct private
  use strict arg s
  n = self~newStruct("{" || s~name || "}")
  do f over s~order
    c = s~cells[f]
    if c~set then self~store(n~cells[f], .OcV~new(c~t, c~v))
  end
  return n

::method living
  use strict arg o
  if o~isA(.OcObject) then if o~dead then self~refuse("USE_AFTER_FREE", self~article(o~cls~name) "made on line" o~line "is used after it was freed")

/* ---- types ---- */
::method whole
  use strict arg t
  return .OcInt~range(t) \== .nil

::method number
  use strict arg t
  return self~whole(t) | t == "double" | t == "float"

/* a whole number brought into a type: C keeps the low bits */
::method wrap
  use strict arg v, t
  r = .OcInt~range(t)
  if v >= r[1] & v <= r[2] then return v
  size = r[2] - r[1] + 1
  v = (v - r[1]) // size
  if v < 0 then v = v + size
  return v + r[1]

::method convert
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
    if t == "double" then do; if self~whole(f) & abs(v) > 9007199254740992 then return .OcFloat~round(v); return v; end
    if t == "float" then return .OcFloat~round(v, 24)
    if self~whole(f) then return self~wrap(v, t)
    v = v % 1; r = .OcInt~range(t)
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
  if k == "!" then do
    if v == .nil then return .nil
    if v~isA(.OcFn) then return v
    if self~number(f) then if v = 0 then return .nil
    self~refuse("TYPE", self~words(f) "is used as a pointer to a function")
  end
  if t == ":" then do; if v == .nil | f == ":" then return v; self~refuse("TYPE", self~words(f) "is used as a selector"); end
  if t == "cstr" | k == "^" then do
    if v == .nil then return .nil
    if self~number(f) then if v = 0 then return .nil
    if t == "cstr" then if f == "^char" | f == "^uchar" | f == "^void" then return v
    if v~isA(.OcFn) then self~refuse("TYPE", "a pointer to a function is used as" self~words(t))
    if t == "^void" | f == "^void" then return v
    if f == "cstr" & t == "^char" then do; if v~isA(.string) then return self~asPointer(v); return v; end
    if f~left(1) == "^" then self~refuse("UNSUPPORTED", "memory of" self~words(f~substr(2)) "looked at as" self~words(t~substr(2)) || ": the bytes of a variable are not modelled")
    self~refuse("TYPE", self~words(f) "is used as" self~words(t))
  end
  if t == "void" then return .nil
  self~refuse("TYPE", self~words(f) "is used as" self~words(t))

::method words
  use strict arg t
  k = t~left(1)
  select
    when t == "@" then return "an object"
    when k == "@" then return self~article(t~substr(2))
    when k == "?" then return "a block"
    when k == "#" then return "a class"
    when t == ":" then return "a selector"
    when k == "!" then return "a pointer to a function"
    when t == "M" then return "a Method"
    when t == "cstr" then return "a C string"
    when k == "^" then return "a pointer"
    when k == "{" then return "a struct" t~substr(2, t~length - 2)
    when k == "[" then return "a C array"
    when t == "void" then return "nothing (void)"
    when t == "bool" then return "a BOOL"
    when k == "u" then return "an unsigned" t~substr(2)
    otherwise return self~article(t)
  end

::method article
  use strict arg w
  if "aeioAEIO"~pos(w~left(1)) > 0 | w~left(2) == "NS" then return "an" w
  return "a" w

::method truth
  use strict arg x
  if x~v == .nil then return .false
  if self~number(x~t) then return x~v \= 0
  if x~t == "void" then self~refuse("TYPE", "a condition with no value")
  return .true

/* ---- calls ---- */
::method callFunction
  expose frames depth depthLimit
  use strict arg f, args
  if self~hasDummy(f~name) then return self~playDummy(f~name, f~ret)
  if self~callsWatched then do; x = self~watched(f~name, f~ret, args, ""); if x \== .nil then return x; end
  if f~more & args~items > f~params~items then nop
  else if args~items \= f~params~items then self~refuse("ARGUMENTS", f~name "takes" f~params~items "argument(s) and is given" args~items)
  return self~enter(f, .nil, .nil, args)

::method callMethod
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
    if v~v~isA(.OcObject) then self~heldBriefly(v~v)
    return v
  end
  if m~kind == "setter" then do; self~quiet(m~prop["atomic"]); self~setProperty(r~v, m~prop, args[1]); self~quiet(.false); return .OcV~new("void", .nil); end
  if m~body == .nil then self~refuse("NOT_IMPLEMENTED", m~name "has no body")
  if m~cls~isA(.OcClass) then c = m~cls
  return self~enter(m, r, c, args, sel)

/* ARC keeps what a strong property answers until the statement is done */
::method heldBriefly private
  expose arc temps
  use strict arg o
  if \arc then return
  if o~rc < 0 | o~dying | o~dead then return
  o~rc = o~rc + 1; temps~append(o); self~markTouched(o)

::method setProperty private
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
::method copyOf
  use strict arg o
  r = self~send(.OcV~new("@", o), "copy", .array~new)
  return r~v

::method enter private
  expose frames depth depthLimit arc line temps
  use strict arg f, r, c, args, sel = (f~name)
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
    i = i + 1
    x = .OcCell~new(p[1], p[2]); x~owned = arc & self~objectType(p[1])
    s~add(x); self~store(x, args[i])
  end
  if f~more then do                               /* what ... stands for, as C hands it over */
    fr~more = .array~new
    do i = i + 1 to args~items
      a = args[i]; t = a~t; if t == "float" then t = "double"; if wordpos(t, "bool char uchar short ushort") > 0 then t = "int"
      x = .OcCell~new(t, "..." || i); x~owned = arc & self~objectType(t); s~add(x); self~store(x, a); fr~more~append(x)
    end
    fr~more~append(.OcCell~new("int", "...end"))
  end
  how = self~exec(f~body)
  if how == "G" then self~refuse("UNSUPPORTED", "goto" fr~target || ": there is no such label around it")
  v = .OcV~new("void", .nil)
  if how == "R" then v = fr~value
  else if f~ret \== "void" & f~name \== "main" then do; fr~missing = .true; end
  if f~name == "main" & how \== "R" then v = .OcV~new("int", 0)
  self~closeTo(fr, 0)
  frames~delete(frames~items); depth = depth - 1; line = from
  if fr~missing then self~refuse("NO_RETURN", "the end of" f~name "is reached without a return, and it owes" self~words(f~ret))
  if arc & v~v~isA(.OcObject) then if v~v~rc >= 0 & \v~v~dying then temps~append(v~v)
  return v

::method callBlock
  expose frames depth depthLimit arc line temps
  use strict arg b, args
  if b == .nil then self~refuse("NIL_BLOCK", "a block that is nil is called: the program would crash here. Sending a message to nil is harmless, calling a nil block is not")
  self~living(b)
  if \b~data~isA(.OcBlock) then self~refuse("TYPE", self~article(b~cls~name) "is called as a block")
  k = b~data; n = k~node
  if args~items \= n~b~items then self~refuse("ARGUMENTS", "a block that takes" n~b~items "argument(s) is given" args~items)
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
  how = self~exec(n~c)
  v = .OcV~new("void", .nil); if how == "R" then v = fr~value
  self~closeTo(fr, 0)
  frames~delete(frames~items); depth = depth - 1; line = from
  if arc & v~v~isA(.OcObject) then if v~v~rc >= 0 & \v~v~dying then temps~append(v~v)
  return v

/* kept while a scope lasts, however it ends */
::method holdIn private
  use strict arg s, o
  x = .OcCell~new("@", "self"); x~owned = .true; s~order~append(x)
  self~keep(o); x~v = o; x~set = .true

/* scopes ended, the last first, their variables let go in reverse */
::method closeTo private
  use strict arg fr, n
  do while fr~scopes~items > n
    s = fr~scopes~lastItem
    do i = s~order~items to 1 by -1
      c = s~order[i]
      if c~shared then do; c~holds = c~holds - 1; if c~holds > 0 then iterate; end
      if c~v~isA(.array) then do x over c~v; self~letGo(x); end
      self~letGo(c)
    end
    fr~scopes~delete(fr~scopes~items)
  end

/* ---- messages ---- */
::method send
  expose classes parse arc
  use strict arg r, sel, args, from = .nil
  o = r~v
  self~notice("message", sel)
  if o == .nil then do
    self~note("NIL_MESSAGE", "[nil" sel || "]: nothing happens, and the answer is 0 or nil")
    ret = self~answers(sel)
    if ret~left(1) == "{" then return .OcV~new(ret, self~newStruct(ret, .true))
    return .OcV~new(ret, self~zeroOf(ret))
  end
  if o~isA(.OcClass) then do
    c = o; if from \== .nil then c = from
    if \o~started then self~begin(o)
    d = c
    do while d \== .nil
      if d~cmeth~hasIndex(sel) then return self~sendUser(r, d, d~cmeth[sel], self~arity(d~cmeth[sel], args), sel, "+")
      if d~builtin then if self~native(d~name, sel, .true) then return self~callNative(d~name, sel, r, args, .true)
      d = d~up
    end
    self~notRecognized("+", o, sel)
  end
  if \o~isA(.OcObject) then self~refuse("TYPE", "a message is sent to" self~words(r~t))
  if sel == "release" & o~dead then self~drop(o)
  self~living(o)
  c = o~cls; if from \== .nil then c = from
  do while c \== .nil
    if c~imeth~hasIndex(sel) then do
      if o~watchers \== .nil & from == .nil then if self~watchedSetter(o, sel) \== "" then return self~toldSetter(r, c, c~imeth[sel], self~arity(c~imeth[sel], args), sel)
      return self~sendUser(r, c, c~imeth[sel], self~arity(c~imeth[sel], args), sel, "-")
    end
    if c~builtin then if self~native(c~name, sel, .false) then return self~callNative(c~name, sel, r, args, .false)
    c = c~up
  end
  /* the runtime asks once for somebody else to take the message */
  if self~finds(o~cls, "forwardingTargetForSelector:", .false) & sel \== "forwardingTargetForSelector:" then do
    x = self~send(r, "forwardingTargetForSelector:", .array~of(.OcV~new(":", sel)))
    if x~v \== .nil & x~v \== o then return self~send(x, sel, args)
  end
  self~notRecognized("-", o, sel)

/* a method of the author's, unless a dummy stands for it */
::method sendUser
  use strict arg r, c, m, args, sel, sign
  if self~anyDummy then do
    n = sign || "[" || c~name sel || "]"
    if self~hasDummy(n) then return self~playDummy(n, m~ret)
  end
  if self~callsWatched then do
    w = ""; if sel~right(6) == "error:" & self~objectType(m~ret) then w = "nil"; if sel~right(6) == "error:" & m~ret == "bool" then w = "NO"
    x = self~watched(sign || "[" || c~name sel || "]", m~ret, args, w)
    if x \== .nil then return x
  end
  return self~callMethod(r, c, m, args, sel)

/* calls through a pointer */
::method callFn
  use strict arg f, args
  select case f~kind
    when "FUNCTION" then return self~callFunction(f~def, args)
    when "LIBRARY" then do; a = .array~new; do x over args; a~append(.OcN~new("ready", self~underLine, x)); end; return self~callC(f~def, a); end
    when "SEND" then do
      if args~items < 2 then self~refuse("ARGUMENTS", "objc_msgSend needs an object and a selector")
      return self~send(.OcV~new("@", args[1]~v), args[2]~v, args~section(3))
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

::method arity private
  use strict arg m, args
  if m~kind == "native" | m~kind == "imp" then return args
  if m~more & args~items > m~params~items then return args
  if m~params~items \= args~items then self~refuse("ARGUMENTS", m~name "is given" args~items "argument(s)")
  return args

::method notRecognized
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
::method maybe private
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

::method absent private               /* real, not here, and known of another class here */
  use strict arg c, sel
  do while c \== .nil; if wordpos(c~name || "/" || sel, self~missing) > 0 then return .true; c = c~up; end
  return .false
::constant missing "NSString/initWithContentsOfFile: NSArray/initWithContentsOfFile: NSArray/writeToFile:atomically: NSDictionary/initWithContentsOfFile: NSDictionary/writeToFile:atomically: NSSet/enumerateObjectsWithOptions:usingBlock: NSSet/makeObjectsPerformSelector:withObject: NSMutableSet/filterUsingPredicate:"
::constant elsewhere "methodForSelector: methodSignatureForSelector: instanceMethodForSelector: isProxy zone setValuesForKeysWithDictionary: performSelector:withObject:afterDelay: performSelectorOnMainThread:withObject:waitUntilDone: performSelectorInBackground:withObject: className mutableArrayValueForKey: cancelPreviousPerformRequestsWithTarget: cancelPreviousPerformRequestsWithTarget:selector:object: instanceMethodSignatureForSelector: automaticallyNotifiesObserversForKey: keyPathsForValuesAffectingValueForKey: mutableSetValueForKey: mutableSetValueForKeyPath: mutableArrayValueForKeyPath: mutableOrderedSetValueForKey: resolveInstanceMethod: resolveClassMethod: observationInfo setObservationInfo: setKeys:triggerChangeNotificationsForDependentKey: validateValue:forKey:error: version setVersion: classForCoder classForKeyedArchiver awakeAfterUsingCoder: replacementObjectForCoder: accessInstanceVariablesDirectly performSelector:onThread:withObject:waitUntilDone: performSelector:withObject:afterDelay:inModes: performSelectorOnMainThread:withObject:waitUntilDone:modes: takeValue:forKey: valuesForKeys: valueForUndefinedKey: setValue:forUndefinedKey: setNilValueForKey: forwardInvocation:"

::method word private
  use strict arg ofClass
  if ofClass then return "class"
  return "instance"

/* +initialize runs once, before the first message, the superclass's first */
::method begin private
  use strict arg c
  c~started = .true
  if c~up \== .nil then if \c~up~started then self~begin(c~up)
  if c~cmeth~hasIndex("initialize") then self~callMethod(.OcV~new("#", c), c, c~cmeth["initialize"], .array~new)

/* what type a message answers, asked only when nobody is there to answer */
::method answers private
  expose classes
  use strict arg sel
  do c over classes~allItems
    if c~imeth~hasIndex(sel) then return c~imeth[sel]~ret
  end
  return self~nativeAnswer(sel)

::method zeroOf
  use strict arg t
  if self~number(t) then return 0
  return .nil

::method throwNew
  use strict arg name, reason
  self~throw(self~newException(name, reason))

::method throw
  expose thrown line
  use strict arg o
  thrown = .array~of(o, line)
  if o~isA(.OcObject) then self~keep(o)
  raise syntax 98.900 array("OCTHROW")

/* ---- statements ---- */
/* "" went on to the end; B break, C continue, R return */
::method exec
  expose steps stepLimit line temps frames arc
  use strict arg n
  k = n~k
  if k == "block" then do
    fr = frames~lastItem; mark = fr~scopes~items; fr~open
    i = 1; count = n~a~items
    do while i <= count
      how = self~exec(n~a[i]); i = i + 1
      if how == "" then iterate
      if how == "G" then do; j = self~labelIn(n, fr~target); if j > 0 then do; how = ""; i = j; iterate; end; end
      leave
    end
    if n~a~items = 0 then how = ""
    self~closeTo(fr, mark)
    return how
  end
  steps = steps + 1
  if steps > stepLimit then self~refuse("STEP_LIMIT", "more than" stepLimit "statements: a loop that does not end?")
  line = n~line; mark = temps~items
  self~before(k)
  how = self~sendWith("do_" || k, .array~of(n))
  if temps~items > mark then self~settle(mark)
  return how

/* before a statement: the debugger, the faults and the hook */
::method before private
  expose recorder stopAt throwAt steps asked keepTrace trace traceLimit line events
  use strict arg k
  if asked~items > 0 then do c over asked; if c[1] = steps then self~changeNow(c); end
  if self~keepJournal then self~journalled
  if keepTrace then if trace~items < traceLimit then trace~append(.array~of(steps, line, self~state, events~items))
  if self~writer \== .nil then if recorder~full then raise syntax 98.900 array("OCSTOP")
  if steps = stopAt then raise syntax 98.900 array("OCSTOP")
  if steps = throwAt then do; throwAt = 0; self~throwNew("InjectedFault", "put in at step" steps); end
  self~notice("statement", k)
/* a variable changed by hand */
::method change
  expose asked
  use strict arg step, function, variable, text
  asked~append(.array~of(step, function, variable, text))
::method changeNow private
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
::method outside private
  expose fromOutside
  use strict arg fromOutside
::method handValue private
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

::method notice
  expose hook line
  use strict arg kind, what
  if hook == .nil then return
  if hook~before(kind, line, what) == .false then self~refuse("STOPPED", "the hook said no before a" kind || ":" what)

/* the statement is done: what it made and nobody kept goes */
::method settle
  expose temps
  use strict arg mark
  do while temps~items > mark
    o = temps[mark + 1]; temps~delete(mark + 1)
    self~drop(o)
  end

::method labelIn private              /* where goto goes, if it is in this block */
  use strict arg n, name
  do i = 1 to n~a~items; if n~a[i]~k == "label" then if n~a[i]~a == name then return i; end
  return 0
::method do_label
  return ""
::method do_goto
  expose frames
  use strict arg n
  frames~lastItem~target = n~a; return "G"
::method do_empty
  return ""
::method do_expr
  use strict arg n
  v = self~eval(n~a)
  return ""
::method do_decl
  expose frames
  use strict arg n
  self~declare(n, .nil)
  return ""

::method declare private
  expose frames arc statics temps line
  use strict arg n, into
  if into == .nil then scope = frames~lastItem~scopes~lastItem
  mark = temps~items; line = n~line
  do d over n~a
    name = d[1]; t = d[2]; init = d[3]; attrs = d[4]
    if attrs~hasIndex("static") & into == .nil then do
      if statics~hasIndex(d) then do; scope~names[name] = statics[d]; iterate; end
    end
    if t~left(3) == "[*]" then do
      if init == .nil then self~refuse("PARSE", "the array" name "has no size")
      if init~k == "str" then t = "[" || init~a~length + 1 || "]" || t~substr(4)
      else t = "[" || init~a~items || "]" || t~substr(4)
    end
    given = .nil
    if t == "auto" then do
      if init == .nil then self~refuse("PARSE", name "takes its type from what it is given first, and is given nothing")
      given = self~eval(init); t = given~t
    end
    c = .OcCell~new(t, name)
    object = self~objectType(t)
    c~weak = attrs~hasIndex("__weak") & object
    c~owned = arc & object & \c~weak & \attrs~hasIndex("__unsafe_unretained")
    c~shared = attrs~hasIndex("__block") | attrs~hasIndex("static")
    c~const = attrs~hasIndex("const") & t \== "cstr" & t~left(1) \== "^" & \object
    if t~left(1) == "{" then do; c~v = self~newStruct(t); c~set = .true; end
    if t~left(1) == "[" then do; c~v = self~newArray(t, name); c~set = .true; end
    if attrs~hasIndex("static") | into \== .nil | (arc & object) then self~zero(c)
    if into \== .nil then into[name] = c
    else do
      if attrs~hasIndex("static") then do; statics[d] = c; scope~names[name] = c; end
      else scope~add(c)
    end
    if given \== .nil then self~store(c, given)
    else if init \== .nil then self~initial(c, init)
  end
  if into \== .nil then self~settle(mark)

::method initial private
  use strict arg c, init
  if init~k == "str" & c~t~left(1) == "[" & c~t~right(4) == "char" then do
    if init~a~length > c~v~items then self~refuse("OUT_OF_BOUNDS", "a text of" init~a~length "characters in" c~name || ", which holds" c~v~items)
    s = init~a~left(c~v~items, "00"x)
    do i = 1 to c~v~items; self~store(c~v[i], .OcV~new("int", s~subchar(i)~c2d)); end
    if init~a~length = c~v~items then self~note("NO_ROOM_FOR_ZERO", c~name "has no room for the zero that ends a C string")
    return
  end
  if init~k \== "ilist" then do
    x = self~eval(init)
    if c~t~left(1) == "[" then self~refuse("TYPE", "an array is filled with { }")
    if c~weak & x~v~isA(.OcObject) then if self~temporary(x~v) then self~note("WEAK_AT_ONCE", c~name "is weak and nobody else keeps the new object: it is gone again at once")
    self~store(c, x); return
  end
  select case c~t~left(1)
    when "[" then do
      if init~a~items > c~v~items then self~refuse("PARSE", "more values than" c~name "holds")
      do i = 1 to c~v~items
        if i <= init~a~items then self~initial(c~v[i], init~a[i])
        else self~zero(c~v[i])
      end
    end
    when "{" then do
      do f over c~v~order; self~zero(c~v~cells[f]); end
      i = 0
      do x over init~a
        i = i + 1; f = .nil
        if x~k == "field" then do; f = c~v~cells[x~a]; x = x~b; end
        else if i <= c~v~order~items then f = c~v~cells[c~v~order[i]]
        if f == .nil then self~refuse("PARSE", "a struct" c~v~name "has no such field")
        self~initial(f, x)
      end
    end
    otherwise do
      if init~a~items = 1 then self~initial(c, init~a[1])
      else self~refuse("TYPE", "{ } for" self~words(c~t))
    end
  end

::method temporary private
  expose temps
  use strict arg o
  if o~rc \= 1 then return .false
  do t over temps; if t == o then return .true; end
  return .false

::method test private
  use strict arg x
  if x~k == "asgn" & x~a == "" & x~d \== "meant" then self~note("ASSIGNED_IN_TEST", "= in a condition gives a value; == compares")
  return self~truth(self~eval(x))

::method do_if
  use strict arg n
  if self~testing(n~a) then return self~exec(n~b)
  if n~c \== "" then return self~exec(n~c)
  return ""

/* a condition's own temporaries go before its branch runs */
::method testing private
  expose temps
  use strict arg x
  mark = temps~items
  r = self~test(x)
  self~settle(mark)
  return r

::method do_while
  use strict arg n
  do while self~testing(n~a)
    self~tick(n)
    how = self~exec(n~b)
    if how == "B" then return ""
    if (how == "R" | how == "G") then return how
  end
  return ""

::method tick private
  expose steps stepLimit line
  use strict arg n
  steps = steps + 1; line = n~line; self~before("round")
  if steps > stepLimit then self~refuse("STEP_LIMIT", "more than" stepLimit "statements: a loop that does not end?")

::method do_do
  use strict arg n
  do until \self~testing(n~a)
    self~tick(n)
    how = self~exec(n~b)
    if how == "B" then return ""
    if (how == "R" | how == "G") then return how
  end
  return ""

::method do_for
  expose frames temps
  use strict arg n
  fr = frames~lastItem; mark = fr~scopes~items; fr~open
  if n~a \== "" then self~exec(n~a)
  r = ""
  do forever
    if n~b \== "" then if \self~testing(n~b) then leave
    self~tick(n)
    how = self~exec(n~d[2])
    if how == "B" then leave
    if (how == "R" | how == "G") then do; r = how; leave; end
    if n~d[1] \== "" then do; t = temps~items; self~eval(n~d[1]); self~settle(t); end
  end
  self~closeTo(fr, mark)
  return r

::method do_forin
  expose frames temps arc
  use strict arg n
  coll = self~eval(n~b); o = coll~v
  if o == .nil then do; self~note("NIL_MESSAGE", "a loop over nil runs no times"); return ""; end
  self~living(o)
  items = self~walk(o); before = o~mut
  fr = frames~lastItem; outer = fr~scopes~items; self~holdIn(fr~open, o); mark = fr~scopes~items; r = ""
  do x over items
    if o~mut \= before then self~throwNew("NSGenericException", "*** Collection <" || self~shownName(o) || "> was mutated while being enumerated.")
    self~tick(n)
    if n~a~isA(.array) then do
      s = fr~open; c = .OcCell~new(n~a[2], n~a[1]); s~add(c)
      c~owned = .false                                   /* borrowed from the collection */
      c~v = x; c~set = .true
    end
    else self~put(self~place(n~a), .OcV~new("@", x))
    how = self~exec(n~c)
    self~closeTo(fr, mark)
    if how == "B" then leave
    if (how == "R" | how == "G") then do; r = how; leave; end
  end
  if r == "" & o~mut \= before & how \== "B" then self~throwNew("NSGenericException", "*** Collection <" || self~shownName(o) || "> was mutated while being enumerated.")
  self~closeTo(fr, outer)
  return r

::method do_switch
  expose frames
  use strict arg n
  v = self~eval(n~a)
  if \self~whole(v~t) then self~refuse("TYPE", "switch needs a whole number, not" self~words(v~t))
  at = 0; other = 0; i = 0
  do x over n~b
    i = i + 1
    if x~k == "default" then other = i
    if x~k == "case" & at = 0 then if self~eval(x~a)~v = v~v then at = i
  end
  if at = 0 then at = other
  if at = 0 then return ""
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

::method do_break
  return "B"
::method do_continue
  return "C"

::method do_return
  expose frames arc
  use strict arg n
  fr = frames~lastItem
  v = .OcV~new("void", .nil)
  if n~a \== "" then do
    v = self~eval(n~a)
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

::method local private
  use strict arg fr, cells
  do s over fr~scopes; do c over s~order; if c~v == cells then return .true; if cells~items = 1 then if cells[1] == c then return .true; end; end
  return .false

::method do_pool
  expose pools temps arc
  use strict arg n
  p = .array~new; pools~append(p)
  how = self~exec(n~a)
  self~drain(p)
  return how

::method drain
  expose pools
  use strict arg p
  do while pools~items > 0
    q = pools~lastItem; pools~delete(pools~items)
    do i = q~items to 1 by -1; self~drop(q[i]); end        /* the last in, the first out */
    if q == p then leave
  end

::method do_sync
  use strict arg n
  o = self~eval(n~a)
  if o~v == .nil then self~note("NIL_LOCK", "@synchronized(nil) locks nothing")
  lock = self~lockOf(o~v); self~lock(lock, .true)
  signal on syntax name thrownOut
  how = self~exec(n~b)
  self~unlock(lock)
  return how
thrownOut:
  signal off syntax
  self~unlock(lock)
  raise propagate

::method do_throw
  expose frames
  use strict arg n
  if n~a \== "" then do
    o = self~eval(n~a)
    if \o~v~isA(.OcObject) then self~refuse("TYPE", "@throw needs an object")
    self~throw(o~v)
  end
  do i = frames~items to 1 by -1
    if frames[i]~caught \== .nil then self~throw(frames[i]~caught)
  end
  self~refuse("RETHROW", "@throw alone stands only inside @catch")

/* runs a block; "X" when something was thrown out of it */
::method attempt private
  expose thrown
  use strict arg b
  signal on syntax name thrownOut
  return self~exec(b)
thrownOut:
  if thrown == .nil then raise propagate
  return "X"

::method do_try
  expose frames thrown depth temps pools line uncatchable
  use strict arg n
  fr = frames~lastItem; mark = fr~scopes~items; deep = frames~items; d = depth; t = temps~items; pl = pools~items
  how = self~attempt(n~a)
  pending = .nil
  if how == "X" & uncatchable then raise syntax 98.900 array("OCTHROW")
  if how == "X" then do
    pending = thrown; thrown = .nil
    self~unwind(deep, fr, mark, d, t, pl)
    do c over n~b
      if \self~catches(c[1], pending[1]) then iterate
      e = pending[1]; pending = .nil
      s = fr~open
      if c[2] \== "" then do; x = .OcCell~new(c[1], c[2]); x~v = e; x~set = .true; s~add(x); end
      old = fr~caught; fr~caught = e
      how = self~attempt(c[3])
      fr~caught = old; self~drop(e)                      /* thrown, kept, and now done with */
      if how == "X" then do; pending = thrown; thrown = .nil; self~unwind(deep, fr, mark, d, t, pl); end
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

::method unwind private
  expose frames depth temps pools arc passed
  use strict arg deep, fr, mark, d, t, pl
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
  self~closeTo(fr, mark); depth = d
  self~settle(t)
  do while pools~items > pl; self~drain(pools~lastItem); end

::method catches private
  use strict arg t, o
  if t == "..." | t == "@" then return .true
  c = self~classNamed(t~substr(2))
  if c == .nil then self~refuse("UNKNOWN_TYPE", "@catch names" t~substr(2) || ", which is not known here")
  return o~cls~under(c)

/* ---- expressions ---- */
::method eval
  use strict arg n
  return self~sendWith("ev_" || n~k, .array~of(n))

::method ev_num
  use strict arg n
  if n~a == "double" then return .OcV~new("double", .OcFloat~round(n~b))
  if n~a == "float" then return .OcV~new("float", .OcFloat~round(n~b, 24))
  return .OcV~new(n~a, n~b)
::method ev_str
  use strict arg n
  return .OcV~new("cstr", n~a)
::method ev_ostr
  use strict arg n
  if n~b == "" then do; o = self~newString(n~a); self~forGood(o); n~b = o; end
  return .OcV~new("@NSString", n~b)
::method ev_sel
  use strict arg n
  return .OcV~new(":", n~a)
::method ev_proto
  use strict arg n
  return .OcV~new("P", n~a)
::method ev_comma
  use strict arg n
  self~eval(n~a)
  return self~eval(n~b)

/* a literal: never counted, never freed */
::method forGood
  expose live
  use strict arg o
  o~rc = -1; live~remove(o); self~markTouched(o)
  if self~keepJournal then if o~cls~name == "NSAutoreleasePool" then self~flows(o)
  self~event("FOREVER", self~called(o))

::method ev_ready                      /* worked out already */
  use strict arg n
  return n~a
::method ev_vaarg
  use strict arg n
  p = self~place(n~a); v = self~got(p)
  if v~t \== "^va" then self~refuse("TYPE", "va_arg wants a va_list and is given" self~words(v~t))
  if v~v == .nil then self~refuse("VA_LIST", "va_arg without va_start before it, or after va_end")
  l = v~v~cells; at = v~v~at; c = l[at]
  if at = l~items then self~refuse("VA_LIST", "va_arg asks for argument" at "after the named ones, and only" at - 1 "were given: is the nil at the end missing, or the count wrong?")
  self~put(p, .OcV~new("^va", .OcPtr~new(l, at + 1)))
  x = self~load(c); t = n~b; f = x~t
  if wordpos(t, "bool char uchar short ushort float") > 0 then self~refuse("VA_LIST", "va_arg with the type" self~words(t) || ": through ... it arrives as" word("int double", 1 + (t == "float")))
  ok = t == f
  if self~number(t) & self~number(f) then if self~whole(t) & self~whole(f) then do
    ok = .true; if self~evSize(t) \= self~evSize(f) then self~note("VA_WIDTH", "va_arg takes" self~words(t) "and the argument is" self~words(f) || ": the missing bytes are whatever was there")
  end
  if \self~number(t) then ok = \self~number(f) & self~objectType(t) = self~objectType(f) | \self~number(f) & x~v == .nil
  if \ok then self~refuse("VA_LIST", "va_arg takes" self~words(t) "and the argument is" self~words(f) || ": what it gets is garbage")
  return .OcV~new(t, self~convert(x, t))
::method ev_id
  expose classes enums functions
  use strict arg n
  c = self~find(n~a)
  if c \== .nil then return self~load(c)
  return self~constantNamed(n)

::method constantNamed private
  expose classes enums functions line
  use strict arg n
  w = n~a
  if enums~hasIndex(w) then return .OcV~new(self~enumType(w), enums[w])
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
    when "__func__", "__FUNCTION__", "__PRETTY_FUNCTION__" then do; f = self~frame; return .OcV~new("cstr", f~name); end
    when "__LINE__" then return .OcV~new("int", line)
    otherwise nop
  end
  if functions~hasIndex(w) then return .OcV~new("!" || functions[w]~ret, .OcFn~new("FUNCTION", functions[w]))
  x = self~moreConstant(w); if x \== .nil then return x
  if wordpos(w, "INFINITY NAN HUGE_VAL HUGE_VALF") > 0 then self~refuse("UNSUPPORTED", w || ": there is no infinity and no NaN here")
  if self~cFunction(w) then return .OcV~new("!", .OcFn~new("LIBRARY", w))
  self~refuse("UNDECLARED", w "is not declared here")

::method enumType private
  use strict arg w
  if wordpos(w, "YES NO true false") > 0 then return "bool"
  return "int"

::method frame
  expose frames
  return frames~lastItem

/* a variable: the scopes, then self's ivars, then the file's own */
::method find private
  expose frames globals
  use strict arg w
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
  return globals[w]

/* ---- places on the left of = ---- */
/* an OcCell, or an array: object, how (property or key), its name or key */
::method place private
  use strict arg n
  select case n~k
    when "id" then do
      c = self~find(n~a)
      if c == .nil then do; self~constantNamed(n); self~refuse("TYPE", n~a "cannot be assigned to"); end
      return c
    end
    when "deref" then return self~pointed(self~eval(n~a))
    when "index" then do
      b = self~eval(n~a); i = self~eval(n~b)
      if self~objectType(b~t) then return .array~of(b, "key", i)
      return self~pointed(self~shift(b, i))
    end
    when "arrow" then do
      b = self~eval(n~a)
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
      if n~a~k \== "super" then do
        b = .nil
        if wordpos(n~a~k, "id index deref dot arrow") > 0 then do
          if n~a~k == "id" then do; c = self~find(n~a~a); if c \== .nil then if c~v~isA(.OcStruct) then return self~member(c~v, n~b); end
          else do
            c = self~place(n~a)
            if c~isA(.OcCell) then do; if c~v~isA(.OcStruct) then return self~member(c~v, n~b); b = self~load(c); end
            else do
              b = self~got(c)
              if b~v~isA(.OcStruct) then self~refuse("STRUCT_COPY", "a field of the struct that a property answers is set: that is a copy, and C does not allow it")
            end
          end
        end
        if b == .nil then b = self~eval(n~a)
      end
      return .array~of(b, "property", n~b)
    end
    otherwise self~refuse("TYPE", "this cannot be assigned to")
  end

::method member private
  use strict arg s, f
  if \s~cells~hasIndex(f) then self~refuse("UNDECLARED", "a struct" s~name "has no field" f)
  return s~cells[f]

::method pointed private
  use strict arg p
  v = p~v
  if v == .nil then self~refuse("NULL_POINTER", "a NULL pointer is followed")
  if v~isA(.OcObject) then self~refuse("UNSUPPORTED", "* on an object")
  if p~t == "cstr" & v~isA(.string) then v = self~asPointer(v)
  if p~t == "^void" then self~refuse("TYPE", "a void * is followed")
  if \v~isA(.OcPtr) then self~refuse("TYPE", "* needs a pointer, not" self~words(p~t))
  if v~at < 1 | v~at > v~cells~items then self~refuse("OUT_OF_BOUNDS", "element" (v~at - 1) "of" v~cells~items || ": outside the array")
  return v~cells[v~at]

::method shift private
  use strict arg b, i
  if \self~whole(i~t) then self~refuse("TYPE", "a subscript must be a whole number")
  if b~v == .nil then self~refuse("NULL_POINTER", "a NULL pointer is used")
  if b~t == "cstr" & b~v~isA(.string) then b = .OcV~new("cstr", self~asPointer(b~v))
  if \b~v~isA(.OcPtr) then self~refuse("TYPE", "[ ] or arithmetic on" self~words(b~t))
  at = b~v~at + i~v
  if at < 1 | at > b~v~cells~items + 1 then self~refuse("OUT_OF_BOUNDS", "element" (at - 1) "of" b~v~cells~items || ": outside the array")
  return .OcV~new(b~t, .OcPtr~new(b~v~cells, at))

::method got private
  use strict arg p
  if p~isA(.OcCell) then return self~load(p)
  if p[2] == "key" then do
    if self~whole(p[3]~t) then return self~send(p[1], "objectAtIndexedSubscript:", .array~of(p[3]))
    return self~send(p[1], "objectForKeyedSubscript:", .array~of(p[3]))
  end
  return self~send(p[1], self~getterOf(p[1]~v, p[3]), .array~new)

::method getterOf private
  use strict arg o, name
  c = .nil
  if o~isA(.OcObject) then c = o~cls
  do while c \== .nil
    if c~props~hasIndex(name) then return c~props[name]["getter"]
    c = c~up
  end
  return name

::method put private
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

::method ev_deref
  use strict arg n
  p = self~eval(n~a)
  if p~t == "cstr" then return .OcV~new("char", self~charAt(p, 0))
  if p~v~isA(.OcFn) then return p
  return self~load(self~pointed(p))
::method ev_index
  use strict arg n
  b = self~eval(n~a)
  if b~t == "cstr" then return .OcV~new("char", self~charAt(b, self~eval(n~b)~v))
  i = self~eval(n~b)
  if self~objectType(b~t) then return self~got(.array~of(b, "key", i))
  return self~load(self~pointed(self~shift(b, i)))
::method charAt private
  use strict arg s, i
  if s~v == .nil then self~refuse("NULL_POINTER", "a NULL string is read")
  if s~v~isA(.OcPtr) then do; c = self~load(self~pointed(self~shift(s, .OcV~new("long", i)))); return c~v; end
  if i < 0 | i > s~v~length then self~refuse("OUT_OF_BOUNDS", "character" i "of a string of" s~v~length)
  if i = s~v~length then return 0
  return self~wrap(s~v~subchar(i + 1)~c2d, "char")
::method ev_arrow
  use strict arg n
  return self~load(self~place(n))
::method ev_dot
  use strict arg n
  if n~a~k == "super" then self~refuse("UNSUPPORTED", "super.name")
  b = self~eval(n~a)
  if b~v~isA(.OcStruct) then return self~load(self~member(b~v, n~b))
  if \self~objectType(b~t) & b~t \== "#" then self~refuse("TYPE", "." || n~b "on" self~words(b~t))
  return self~got(.array~of(b, "property", n~b))
::method ev_addr
  expose functions
  use strict arg n
  if n~a~k == "id" then if functions~hasIndex(n~a~a) then if self~find(n~a~a) == .nil then return self~eval(n~a)
  if n~a~k == "index" then do
    b = self~eval(n~a~a)
    if b~v~isA(.OcPtr) then return self~shift(b, self~eval(n~a~b))
  end
  p = self~place(n~a)
  if \p~isA(.OcCell) then self~refuse("TYPE", "& of a property or a subscript: it has no address")
  if p~t~left(1) == "[" then self~refuse("UNSUPPORTED", "a pointer to an array")
  return .OcV~new("^" || p~t, .OcPtr~new(.array~of(p), 1))

::method ev_asgn
  use strict arg n
  if n~a == "" then do
    x = self~eval(n~c); p = self~place(n~b)
    if p~isA(.OcCell) then do
      self~selfAssign(n, p)
      if p~weak & x~v~isA(.OcObject) then if self~temporary(x~v) then self~note("WEAK_AT_ONCE", p~name "is weak and nobody else keeps the new object: it is gone again at once")
      self~put(p, x); return self~load(p)
    end
    self~put(p, x)
    return x
  end
  p = self~place(n~b)
  old = self~got(p)
  self~together(p)
  x = self~arith(n~a, old, self~eval(n~c))
  self~put(p, x)
  if p~isA(.OcCell) then return self~load(p)
  return x

::method selfAssign private
  use strict arg n, p
  if n~b~k == "id" & n~c~k == "id" then if n~b~a == n~c~a then do
    what = "it changes nothing"; f = self~frame
    if f~me \== .nil then if f~me~v~isA(.OcObject) then if f~me~v~ivars~hasIndex(n~b~a) then what = "it hides the ivar of the same name, which is probably meant"
    self~note("SELF_ASSIGNMENT", n~b~a "is assigned to itself:" what)
  end

::method ev_pre
  use strict arg n
  p = self~place(n~b)
  x = self~arith(n~a~left(1), self~got(p), .OcV~new("int", 1))
  self~put(p, x)
  return self~got(p)
::method ev_post
  use strict arg n
  p = self~place(n~b); old = self~got(p); self~together(p)
  self~put(p, self~arith(n~a~left(1), old, .OcV~new("int", 1)))
  return old

::method ev_cond
  use strict arg n
  if self~test(n~a) then x = self~eval(n~b)
  else x = self~eval(n~c)
  if \self~number(x~t) then return x
  /* the answer has the type both arms share, whichever is taken */
  a = self~typeOf(n~b); b = self~typeOf(n~c)
  if \self~number(a) | \self~number(b) then return x
  t = self~common(a, b)
  return .OcV~new(t, self~convert(x, t))

/* the type an expression will have, without carrying it out; "" not known */
::method typeOf private
  expose functions enums
  use strict arg n
  select case n~k
    when "num" then return n~a
    when "id" then do
      c = self~find(n~a); if c \== .nil then return c~t
      if enums~hasIndex(n~a) then return self~enumType(n~a)
      return ""
    end
    when "cast" then return n~a
    when "sizeof" then return "ulong"
    when "vaarg" then return n~b
    when "logic" then return "int"
    when "asgn", "pre", "post" then return self~typeOf(n~b)
    when "comma" then return self~typeOf(n~b)
    when "un" then do; if n~a == "!" then return "int"; return self~promote(self~typeOf(n~b)); end
    when "cond" then do
      a = self~typeOf(n~b); b = self~typeOf(n~c)
      if self~number(a) & self~number(b) then return self~common(a, b)
      return a
    end
    when "bin" then do
      if wordpos(n~a, "< > <= >= == !=") > 0 then return "int"
      a = self~typeOf(n~b); b = self~typeOf(n~c)
      if n~a == "<<" | n~a == ">>" then return self~promote(a)
      if self~number(a) & self~number(b) then return self~common(a, b)
      return ""
    end
    when "index", "deref" then do
      a = self~typeOf(n~a)
      if a == "cstr" then return "char"
      if a~left(1) == "^" then return a~substr(2)
      if a~left(1) == "[" then return a~substr(a~pos("]") + 1)
      return ""
    end
    when "call" then do; if n~a~k == "id" then if functions~hasIndex(n~a~a) then return functions[n~a~a]~ret; return ""; end
    when "msg" then return self~answers(n~b)
    when "dot" then return self~answers(n~b)
    otherwise return ""
  end
::method ev_elvis
  use strict arg n
  a = self~eval(n~a)
  if self~truth(a) then return a
  return self~eval(n~b)
::method ev_logic
  use strict arg n
  a = self~truth(self~eval(n~b))
  if n~a == "&&" then do
    if \a then return .OcV~new("int", 0)
  end
  else if a then return .OcV~new("int", 1)
  return .OcV~new("int", self~truth(self~eval(n~c)))
::method ev_un
  use strict arg n
  x = self~eval(n~b)
  if n~a == "!" then return .OcV~new("int", \self~truth(x))
  if \self~number(x~t) then self~refuse("TYPE", n~a "on" self~words(x~t))
  t = self~promote(x~t)
  select case n~a
    when "+" then return .OcV~new(t, x~v)
    when "-" then do; if x~v = 0 & \self~whole(t) then self~minusZero; return self~arith("-", .OcV~new(t, 0), .OcV~new(t, x~v)); end
    otherwise do
      if \self~whole(t) then self~refuse("TYPE", "~ on a double")
      return .OcV~new(t, self~wrap(-x~v - 1, t))
    end
  end

::method minusZero
  self~note("MINUS_ZERO", "C has a 0.0 below zero, and prints it as -0: here it is 0")

::method promote
  use strict arg t
  if wordpos(t, "bool char uchar short ushort") > 0 then return "int"
  return t

::method common
  use strict arg a, b
  a = self~promote(a); b = self~promote(b)
  do t over .array~of("double", "float", "ulong", "long", "uint"); if a == t | b == t then return t; end
  return "int"

::method ev_bin
  use strict arg n
  a = self~eval(n~b); b = self~eval(n~c)
  if self~whole(a~t) & self~whole(b~t) then if wordpos(n~a, "< > <= >= - ==") > 0 then self~signs(n~a, a, b)
  return self~arith(n~a, a, b)

/* -1 < [a count] : the -1 becomes a huge unsigned number */
::method signs private
  use strict arg op, a, b
  t = self~common(a~t, b~t)
  if t~left(1) \== "u" then return
  if op == "-" then do
    if a~v < b~v & a~v >= 0 then self~note("UNSIGNED_WRAP", a~v "-" b~v "in unsigned numbers is not" (a~v - b~v) || ": it is a huge number")
    return
  end
  if (a~v < 0 | b~v < 0) & op \== "==" then self~note("SIGN_MIXED", "a negative number is compared with an unsigned one, and becomes a huge number first")

::method arith
  use strict arg op, a, b
  if \self~number(a~t) | \self~number(b~t) then return self~pointers(op, a, b)
  if op == "<<" | op == ">>" then do
    if \self~whole(a~t) | \self~whole(b~t) then self~refuse("TYPE", op "on a double")
    t = self~promote(a~t); bits = 32; if t~right(4) == "long" then bits = 64
    if b~v < 0 | b~v >= bits then self~refuse("UB_SHIFT", "a shift by" b~v "in a number of" bits "bits")
    if op == "<<" then do
      if a~v < 0 then self~refuse("UB_SHIFT", "a negative number is shifted left")
      v = a~v * 2 ** b~v; r = .OcInt~range(t)
      if t~left(1) \== "u" & v > r[2] then self~refuse("UB_OVERFLOW", a~v "<<" b~v "does not fit" self~words(t))
      return .OcV~new(t, self~wrap(v, t))
    end
    q = 2 ** b~v; v = a~v % q
    if a~v < 0 & v * q \= a~v then v = v - 1
    return .OcV~new(t, v)
  end
  t = self~common(a~t, b~t)
  x = self~convert(a, t); y = self~convert(b, t)
  if wordpos(op, "== != < > <= >=") > 0 then do
    numeric digits 420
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
    numeric digits 840
    select case op
      when "+" then v = x + y
      when "-" then v = x - y
      when "*" then v = x * y
      when "/" then do
        if y = 0 then self~refuse("UB_DIVISION", "a division by 0.0")
        v = x / y
      end
      otherwise self~refuse("TYPE", op "on a double")
    end
    if v = 0 then if (op == "*" | op == "/") & (x < 0) \= (y < 0) then self~minusZero
    bits = 53; if t == "float" then bits = 24
    return .OcV~new(t, .OcFloat~round(v, bits))
  end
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
      n = 32; if t~right(4) == "long" then n = 64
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

::method pointers private
  use strict arg op, a, b
  if wordpos(op, "== !=") > 0 then do
    if a~v~isA(.OcPtr) & b~v~isA(.OcPtr) then r = self~samePlace(a~v, b~v)
    else if a~v~isA(.OcFn) & b~v~isA(.OcFn) then r = a~v~def == b~v~def & a~v~kind == b~v~kind
    else if a~v == .nil | b~v == .nil then r = self~nothing(a) & self~nothing(b)
    else do
      r = a~v == b~v
      if self~isText(a~v) & self~isText(b~v) then self~note("STRING_IDENTITY", op "on two strings asks if they are one object, not the same text: isEqualToString: compares the text")
      else if self~boxed(a~v) & self~boxed(b~v) then self~note("NUMBER_IDENTITY", op "on two NSNumbers asks if they are one object, not the same number")
      else if self~number(a~t) \== self~number(b~t) then self~refuse("TYPE", self~words(a~t) "is compared with" self~words(b~t))
    end
    if op == "!=" then r = \r
    return .OcV~new("int", r)
  end
  if a~t == "cstr" & a~v~isA(.string) then a = .OcV~new("cstr", self~asPointer(a~v))
  if b~t == "cstr" & b~v~isA(.string) then b = .OcV~new("cstr", self~asPointer(b~v))
  if a~v~isA(.OcPtr) & self~whole(b~t) then do
    if op == "+" then return self~shift(a, b)
    if op == "-" then return self~shift(a, .OcV~new("long", -b~v))
  end
  if a~v~isA(.OcPtr) & b~v~isA(.OcPtr) then do
    if op == "-" then do
      if a~v~cells \== b~v~cells then self~refuse("UB_POINTERS", "two pointers into different arrays are subtracted")
      return .OcV~new("long", a~v~at - b~v~at)
    end
    if wordpos(op, "< > <= >=") > 0 & a~v~cells == b~v~cells then return self~arith(op, .OcV~new("long", a~v~at), .OcV~new("long", b~v~at))
  end
  if self~boxed(a~v) | self~boxed(b~v) then self~refuse("TYPE", op "on an NSNumber: it is an object, and its number is asked for with intValue or doubleValue")
  if a~v == .nil & self~number(b~t) then return self~arith(op, .OcV~new("long", 0), b)
  if b~v == .nil & self~number(a~t) then return self~arith(op, a, .OcV~new("long", 0))
  self~refuse("TYPE", op "on" self~words(a~t) "and" self~words(b~t))

::method samePlace private
  use strict arg a, b
  if a~cells == b~cells then return a~at = b~at
  if a~at > a~cells~items | b~at > b~cells~items then return .false
  return a~cells[a~at] == b~cells[b~at]
::method nothing private
  use strict arg x
  if x~v == .nil then return .true
  if self~number(x~t) then return x~v = 0
  return .false

::method ev_cast
  use strict arg n
  if n~b~k == "ilist" then do
    if n~a~left(3) == "[*]" then n = .OcN~new("cast", n~line, "[" || max(1, n~b~a~items) || "]" || n~a~substr(4), n~b)
    if n~a~left(1) == "[" then do; c = .OcCell~new(n~a, "a literal"); c~v = self~newArray(n~a, "a literal"); self~initial(c, n~b); return .OcV~new("^" || n~a~substr(n~a~pos("]") + 1), .OcPtr~new(c~v, 1)); end
    c = .OcCell~new(n~a, "a literal"); if n~a~left(1) == "{" then c~v = self~newStruct(n~a)
    self~initial(c, n~b); return .OcV~new(n~a, c~v)
  end
  x = self~eval(n~b)
  if n~a == "void" then return .OcV~new("void", .nil)
  if x~t == "cstr" & n~a~left(1) == "^" & n~a \== "^char" & n~a \== "^void" then self~refuse("UNSUPPORTED", "a C string cast to another pointer")
  if x~t~left(1) == "@" & self~number(n~a) & n~a \== "bool" & x~v \== .nil then self~refuse("TYPE", self~article(self~shownName(x~v)) "is cast to" self~words(n~a) || ": that is its address, not its value")
  return .OcV~new(n~a, self~convert(x, n~a))

::method ev_sizeof
  use strict arg n
  t = n~a; if \t~isA(.string) then do
    if t~k == "id" then do; c = self~find(t~a); if c \== .nil then t = c~t; end
    else if t~k == "str" then return .OcV~new("ulong", t~a~length + 1)
    if \t~isA(.string) then t = self~eval(t)~t
  end
  return .OcV~new("ulong", self~size(t))
::method evSize
  use strict arg t
  return self~size(t)
::method size private
  expose structs
  use strict arg t
  select
    when wordpos(t, "bool char uchar") > 0 then return 1
    when wordpos(t, "short ushort") > 0 then return 2
    when wordpos(t, "int uint float") > 0 then return 4
    when t~left(1) == "[" then do; parse var t "[" n "]" of; return n * self~size(of); end
    when t~left(1) == "{" then do
      s = 0; big = 1
      g = 0; from = 0                                    /* members of a union begin at one place */
      do f over structs[t~substr(2, t~length - 2)]
        z = self~size(f[1]); a = self~align(f[1]); if a = 0 then a = 1; big = max(big, a); h = 0; if f~items > 2 then h = f[3]
        if h = 0 | h \= g then from = (s + a - 1) % a * a
        s = max(s, from + z); g = h
      end
      return (s + big - 1) % big * big
    end
    otherwise return 8
  end

::method align private
  expose structs
  use strict arg t
  if t~left(1) == "[" then return self~align(t~substr(t~pos("]") + 1))
  if t~left(1) == "{" then do
    a = 1; do f over structs[t~substr(2, t~length - 2)]; a = max(a, self~align(f[1])); end
    return a
  end
  return min(self~size(t), 8)

::method ev_box
  use strict arg n
  x = self~eval(n~a)
  if x~t == "cstr" then do
    if x~v == .nil then self~throwNew("NSInvalidArgumentException", "*** @( ) on a NULL C string")
    return .OcV~new("@NSString", self~fresh(self~newString(self~cText(x~v))))
  end
  if \self~number(x~t) then self~refuse("TYPE", "@(..) on" self~words(x~t))
  return .OcV~new("@NSNumber", self~newNumber(x))

::method ev_oarr
  use strict arg n
  a = .array~new
  do e over n~a
    x = self~convert(self~eval(e), "@")
    if x == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSPlaceholderArray initWithObjects:count:]: attempt to insert nil object from objects[" || a~items || "]")
    a~append(x)
  end
  return .OcV~new("@NSArray", self~fresh(self~newArrayObject(a, "NSArray")))

::method ev_odict
  use strict arg n
  t = .OcTable~new(self)
  o = self~create("NSDictionary"); o~data = t
  do e over n~a
    k = self~convert(self~eval(e[1]), "@"); x = self~convert(self~eval(e[2]), "@")
    if x == .nil | k == .nil then self~throwNew("NSInvalidArgumentException", "*** -[__NSPlaceholderDictionary initWithObjects:forKeys:count:]: attempt to insert nil object from objects[" || t~keys~items || "]")
    if t~at(k) = 0 then self~tablePut(o, k, x)
  end
  return .OcV~new("@NSDictionary", self~fresh(o))

::method ev_msg
  expose arc line
  use strict arg n
  line = n~line
  if arc then if wordpos(n~b, "retain release autorelease retainCount") > 0 then self~refuse("ARC_FORBIDS", n~b "cannot be sent under ARC")
  if n~a~k == "super" then do
    f = self~frame
    if f~cls == .nil then self~refuse("TYPE", "super outside a method")
    if arc & n~b == "dealloc" then self~refuse("ARC_FORBIDS", "[super dealloc] cannot be sent under ARC")
    args = self~values(n~c)
    c = self~find("self")
    return self~send(self~load(c), n~b, args, f~cls~up)
  end
  r = self~eval(n~a); line = n~line
  if \self~objectType(r~t) & r~t \== "#" then self~refuse("TYPE", "[" || self~words(r~t) n~b || "]: only objects take messages")
  args = self~values(n~c); line = n~line
  if arc & n~b == "dealloc" then self~refuse("ARC_FORBIDS", "dealloc cannot be sent under ARC")
  v = self~send(r, n~b, args)
  line = n~line
  return v

::method values private
  use strict arg list
  a = .array~new
  do x over list; a~append(self~eval(x)); end
  return a

::method ev_call
  expose functions line
  use strict arg n
  line = n~line
  if n~a~k == "id" then do
    w = n~a~a
    c = self~find(w)
    if c == .nil then do
      if functions~hasIndex(w) then return self~callFunction(functions[w], self~values(n~b))
      if self~hasDummy(w) then do; a = self~values(n~b); return self~playDummy(w, ""); end
      if self~cFunction(w) then return self~callC(w, n~b)
      self~refuse("UNDECLARED", "the function" w "is not declared here")
    end
  end
  b = self~eval(n~a)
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
::method ev_blk
  expose arc
  use strict arg n
  f = self~frame
  k = .OcBlock~new(n, f~cls)
  k~cells = .directory~new
  o = self~create(self~classNamed("NSObject")); o~cls = self~blockClass; o~data = k
  me = .false
  do w over n~d
    c = .nil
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
  self~fresh(o)
  /* clang keeps what the literal took until the braces round it close */
  if self~keepJournal then do c over k~cells~allItems; if c~shared then self~flows(o); end
  if arc & k~cells~items > 0 then do; x = .OcCell~new("?", ""); x~owned = .true; f~scopes~lastItem~order~append(x); self~store(x, .OcV~new("?", o)); end
  return .OcV~new("?" || n~a, o)

::method capture private
  expose arc
  use strict arg k, w, c
  if c~shared then do; c~holds = c~holds + 1; k~cells[w] = c; return; end
  if c~t~left(1) == "[" then self~refuse("CAPTURED", "a block cannot take the C array" w)
  x = .OcCell~new(c~t, c~name); x~weak = c~weak; x~holds = -1
  x~owned = self~objectType(c~t) & \c~weak
  if c~set then self~store(x, .OcV~new(c~t, c~v))
  k~cells[w] = x

/* ---- what is left when the program has ended ---- */
::method leftBehind private
  expose live globals statics arc notes passed
  rest = .array~new; marked = .identityTable~new
  do c over globals~allItems; self~mark(c~v, marked); end
  do c over statics~allItems; self~mark(c~v, marked); end
  do o over self~roots; self~mark(o, marked); end
  do o over live~allIndexes
    if o~rc < 0 | marked~hasIndex(o) then iterate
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
    if passed~hasIndex(o) then self~note("LEFT_BY_THROW", self~article(self~shownName(o)) "made here is never freed: an exception went past the variable that kept it, and ARC does not clean up behind an exception", o~line)
    else self~note("LEAK", self~article(self~shownName(o)) "made here is never freed (retain count" o~rc || ")" || self~howKept(o), o~line)
  end

/* where a leaked object was kept and let go: only when the author counts */
::method howKept private
  expose arc
  use strict arg o
  if arc | o~counts == .nil then return ""
  k = ""; l = ""
  do e over o~counts; if e[3] == "kept" then k = k e[2]; else l = l e[2]; end
  r = ""
  if k \== "" then r = "; kept on line(s)" || k~changeStr(" ", ", ")~substr(2)
  if l \== "" then r = r"; let go on line(s)" || l~changeStr(" ", ", ")~substr(2)
  return r
::method objects                     /* everything alive, for the debugger */
  expose live
  if \var("live") then return .array~new
  return live~allIndexes~sortWith(.OcById~new)

::method mark private
  use strict arg o, seen
  if \o~isA(.OcObject) then return
  if seen~hasIndex(o) then return
  seen[o] = 1
  do e over self~edges(o); self~mark(e[1], seen); end

/* what an object keeps: arrays of object, by what name */
::method edges private
  use strict arg o
  r = .array~new
  c = o~cls
  do while c \== .nil
    do v over c~ivars
      x = o~ivars[v[1]]
      if x \== .nil then if x~owned & x~v~isA(.OcObject) then r~append(.array~of(x~v, v[1]))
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
    when d~isA(.OcTable) then do x over d~values; if x~isA(.OcObject) then r~append(.array~of(x, "value")); end
    when d~isA(.directory) then do w over d~allIndexes~sort; if d[w]~isA(.OcObject) then r~append(.array~of(d[w], "inside" w)); end
    otherwise nop
  end
  return r

::method cycle private
  use strict arg start
  seen = .identityTable~new
  return self~search(start, start, seen, .array~new)

::method search private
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
::method tempMark
  expose temps
  return temps~items
::method fatal                       /* thrown in a task: no @catch of somebody else's */
  expose uncatchable
  uncatchable = .true
::method classKnown
  expose classes
  use strict arg n
  if classes~hasIndex(n) then return classes[n]
  return .nil
::method numberOf
  use strict arg t, v
  return .OcV~new("@NSNumber", self~newNumber(.OcV~new(t, v)))
::method write
  expose out
  use strict arg s
  out~append(s)
::method logLine
  expose log
  use strict arg s
  log~append(s)
::method protocolNamed
  expose parse
  use strict arg n
  return parse~protocols[n]
::method underLine
  expose line
  return line
::method poolOpen
  expose pools
  p = .array~new; pools~append(p)
  return p
::method selectors private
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
::method responds
  use strict arg o, sel
  if o~isA(.OcClass) then yes = self~finds(o, sel, .true)
  else yes = self~finds(o~cls, sel, .false)
  if \yes then self~maybe(o, sel)
  if o~isA(.OcClass) then return self~finds(o, sel, .true)
  return self~finds(o~cls, sel, .false)

/* ---- a state somebody can read ---- */
::method state private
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

::method shownCell private
  expose wordsOf
  use strict arg n, c
  if \wordsOf~hasIndex(c~t) then wordsOf[c~t] = self~words(c~t)
  return .array~of(n, self~say(c), c~set, wordsOf[c~t])
/* everything alive: id, class, line made, count, ivars, what it holds */
::method objectState private
  expose live
  r = .array~new
  do o over self~objects
    if o~cls~name == "NSAutoreleasePool" then iterate
    iv = self~ivarsShown(o); h = .array~new
    do e over self~edges(o); h~append(.array~of(e[1]~id, e[2])); end
    r~append(.array~of(o~id, o~cls~name, o~line, o~rc, iv, h, self~sayValue("@", o)))
  end
  return r

::method say
  use strict arg c
  if \c~set then return "never given a value"
  return self~sayValue(c~t, c~v)
::method sayValue
  use strict arg t, v
  select
    when v == .nil then return "nil"
    when v~isA(.OcObject) then do
      if self~byId then return "01"x || v~id || "02"x
      if v~dead then return self~article(v~cls~name) "that is gone"
      if self~isText(v) & v~data == .nil then return v~cls~name "(line" v~line || ") before its init"
      if self~isText(v) then return '@"' || v~data~string~left(min(60, v~data~length)) || '"'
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
      return "->" c~name "=" self~say(c)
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

::method wrote private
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
::method event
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
::method called private
  use strict arg o
  return o~cls~name "#" || o~id "(line" o~line || ")"

/* a C string as Rexx text, and text as memory that may not be written */
::method cText
  use strict arg v, most = (-1)
  if v == .nil then return .nil
  if \v~isA(.OcPtr) then return v
  r = .mutableBuffer~new; i = v~at
  do forever
    if most >= 0 then if r~length >= most then leave
    if i > v~cells~items then self~refuse("OUT_OF_BOUNDS", "the text in" v~cells[1]~name "has no zero at its end")
    c = self~load(v~cells[i]); if c~v = 0 then leave
    r~append(self~wrap(c~v, "uchar")~d2c); i = i + 1
  end
  return r~string
::method asPointer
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
    literals[s] = a
  end
  return .OcPtr~new(literals[s], 1)

::class OcById
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::method compare
  use strict arg a, b
  return a~id - b~id

::class OcScope public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute names
::attribute order
::method init
  expose names order
  names = .directory~new; order = .array~new
::method add
  expose names order
  use strict arg c
  names[c~name] = c; order~append(c)

::class OcFrame public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute more get
::attribute more set
::attribute target            /* the label a goto is on its way to */
::attribute name
::attribute me
::attribute cls
::attribute scopes
::attribute ret
::attribute value
::attribute missing
::attribute sel
::attribute calledAt     /* the line it was called from */
::attribute caught
::attribute block
::method init
  expose name me cls scopes ret value missing caught block sel calledAt
  use strict arg name, me, cls
  scopes = .array~new; ret = "void"; value = .nil; missing = .false; caught = .nil; block = .false; sel = ""; calledAt = 0
::method open
  expose scopes
  s = .OcScope~new; scopes~append(s)
  return s
