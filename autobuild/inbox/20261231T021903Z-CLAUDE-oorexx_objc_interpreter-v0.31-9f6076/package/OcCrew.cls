/* OcCrew.cls -- threads that wait for one another. Work of a queue or a thread runs in an activity of
 *  Rexx of its own, and only one of all is ever awake: whoever waits hands over to another by rules
 *  that depend on nothing but the program, so a run is the same every time and can be recorded.
 *  First comes work not yet begun, then those that wait, the longest first, if anything has happened
 *  since they last looked; then whoever's time is up first. If nobody is left, it is a deadlock.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-28. */
::requires "OcClib.cls"

::class OcMate public                                      /* a thread, as far as the crew knows it */
::constant module_version "0.31"
::constant module_lastChanged "2026-12-28"
::attribute sem unguarded
::attribute state unguarded
::attribute cur unguarded
::attribute calm unguarded
::attribute coding unguarded
::attribute until unguarded
::attribute idly unguarded
::attribute seen unguarded
::attribute answer unguarded
::attribute boss unguarded
::attribute task unguarded
::attribute job unguarded
::attribute ended unguarded
::method init unguarded
  expose idly sem until seen answer boss ended task job
  sem = .EventSemaphore~new; idly = .false; until = 10 ** 30; seen = ""; answer = ""; boss = .nil; ended = .nil; task = .nil; job = .nil

::class OcCrew public subclass OcClib
::constant module_version "0.31"
::constant module_lastChanged "2026-12-28"
::method openMore unguarded
  expose here waiting turns calls bad full
  here = .OcMate~new; waiting = .array~new; turns = 0; calls = 0; bad = .nil; full = .false; self~openMore:super
::method callC unguarded
  expose calls
  use strict arg w, nodes
  calls = calls + 1; if w == "dispatch_once" | w == "dispatch_once_f" then return self~once(w, nodes); return self~callC:super(w, nodes)
/* dispatch_once and +initialize: who comes while another is inside waits until he is out */
::method once private unguarded
  expose onces
  use strict arg w, nodes
  if \var("onces") then onces = .identityTable~new; a = .array~new; do x over nodes; a~append(self~eval(x)); end; if a~items \= 2 + (w == "dispatch_once_f") then self~refuse("ARGUMENTS", w "is given" a~items "argument(s)")
  c = self~pointed(a[1]); if \c~set then self~load(c); if onces~hasIndex(c) then do; self~onceOver(onces[c], w "is called again from inside its own block: it waits for itself, and a Mac stops the program"); return self~void; end; if c~v \= 0 then return self~void
  g = .array~of(self~taskNow, .nil); onces[c] = g; self~store(c, .OcV~new("long", -1))
  if a~items = 2 then do; if self~isNull(a[2]) then self~refuse("NIL_BLOCK", "dispatch_once is given a block that is nil"); self~callBlock(a[2]~v, .array~new); end; else self~callFn(self~convert(a[3], "!void"), .array~of(.OcV~new("^void", self~convert(a[2], "^void"))))
  g[1] = .nil; g[2] = self~seenSoFar; return self~void
::method onceOver private unguarded
  use strict arg g, again
  if g[1] == self~taskNow then do; if again == "" then return; self~refuse("DEADLOCK", again); end
  do while g[1] \== .nil; if \self~runOne then self~stuck("what another thread does once is waited for"); end; self~join(self~taskNow~clock, g[2])
::method throughGate unguarded
  use strict arg c
  do while c~gate[1] \== .nil; if c~gate[1] == self~taskNow then return; if \self~runOne then self~stuck("+initialize of" c~name || ", which another thread carries out, is waited for"); end; if self~taskNow~id > 1 then self~join(self~taskNow~clock, c~gate[2])
/* ---- the end of a thread ---- */
::method threadHere private unguarded                      /* the NSThread that was started for this task, or .nil */
  if \self~threadKnown(self~taskNow~id) then return .nil; o = self~xc_nsthread_currentThread(.nil, .array~new)~v; if o~data~hasIndex("task") then return o; return .nil
::method carryWork unguarded
  use strict arg o
  v = self~carryWork:super(o); if self~anybodyListens then self~farewell; return v
::method farewell private unguarded                        /* NSThreadWillExitNotification, told by the thread itself */
  t = self~threadHere; if t \== .nil then self~send(self~send(.OcV~new("#", self~classNamed("NSNotificationCenter")), "defaultCenter", .array~new), "postNotificationName:object:", .array~of(.OcV~new("@NSString", self~strObj("NSThreadWillExitNotification")), .OcV~new("@", t)))
::method workKind private unguarded
  d = self~taskNow~block~data; if \d~isA(.directory) then return ""; if d~hasIndex("work") then return d["work"]; return ""
::method leaveThread private unguarded                     /* [NSThread exit], pthread_exit: nothing on the way out is cleaned up */
  use strict arg who
  if self~taskNow~id = 1 then self~refuse("NOT_HERE", who "in the main thread: the other threads would go on without it"); if self~workKind \== "pthread" & self~threadHere == .nil then self~refuse("THREAD_EXIT", who "in work of a queue: the thread is not the program's to end, and a Mac stops here"); if self~anybodyListens then self~farewell
  raise syntax 98.900 array("OCTHREADENDS")
::method cFunction unguarded
  use strict arg w
  if w == "pthread_exit" then return .true; return self~cFunction:super(w)
::method u_pthread_exit unguarded
  use strict arg a
  if self~taskNow~id > 1 then if self~workKind == "pthread" then self~pt["threads"][self~taskNow~block~data["no"]]["value"] = .OcV~new("^void", self~convert(a[1], "^void")); self~leaveThread("pthread_exit")
::method threadOver private unguarded                      /* what runTask does when work has come to its end */
  use strict arg t, base, deep
  q = t~queue; if q~serial then q~busy = .false; self~framesOver(deep); self~settle(0); self~poolsOver(base); self~joinNow(q~clock); o = self~threadHere
  if o \== .nil then do; o~data["done"] = 1; self~put2(o, "target", .nil); self~put2(o, "arg", .nil); self~put2(o, "block", .nil); end
  if t~group \== .nil then do; self~join(t~group~clock, self~seenSoFar); self~leave(t~group); end
  b = t~block; t~block = .nil; self~drop(b)
::method xc_nsthread_exit unguarded
  use strict arg c, args
  self~leaveThread("[NSThread exit]")
::method nowIs private unguarded                           /* the same as long as nothing happens that anybody could wait for */
  expose turns calls
  return self~steps calls turns                            /* not the clock: whoever waits for a time has it in until */
::method wakes private unguarded
  expose waiting
  use strict arg w
  i = waiting~index(w); if i \== .nil then waiting~delete(i)
::method keepOwn private unguarded
  expose here
  here~state = self~ownState; here~cur = self~curNow; here~calm = self~anyOrder; here~coding = self~coding
::method takeOwn private unguarded
  use strict arg m
  self~ownState(m~state); self~curNow(m~cur); self~sorting(m~calm); self~coding = m~coding
::method handOver private unguarded                        /* until somebody hands back */
  expose here waiting bad
  use strict arg to, answer
  me = here; self~keepOwn; me~seen = self~nowIs; waiting~append(me); if to~job == .nil | to~state == .nil then nop
  if waiting~hasItem(to) then do; self~wakes(to); self~takeOwn(to); end
  else do; to~state = self~freshState; to~cur = me~cur; to~calm = .false; to~coding = me~coding; self~takeOwn(to); end
  to~boss = me; to~answer = answer; here = to
  if to~job \== .nil & answer == "begin" then to~job~start; else to~sem~post
  me~sem~wait; me~sem~reset
  if me~ended \== .nil then do; me~ended~job~result; me~ended = .nil; self~oneMore(-1); end
  if me~answer == "die" then raise syntax 98.900 array("OCSTOP")
  if me~answer == "doom" then raise syntax (bad[2]) array(bad[3], bad[4])
::method runTask unguarded
  expose here full
  use strict arg t
  if \self~oneMore(1) then do; full = .true; self~runTask:super(t); return; end
  m = .OcMate~new; m~task = t; m~job = .Message~new(self, "CREWWORK", "I", m); self~handOver(m, "begin")
::method crewTask unguarded
  use strict arg t
  base = self~poolsOver; deep = self~framesOver; signal on syntax name out
  self~runTask:super(t); return .nil
out:
  c = condition("O"); m = ""; if c~additional~isA(.array) then if c~additional~items > 0 then m = c~additional[1]; if m \== "OCTHREADENDS" then do; self~remember(c); raise propagate; end
  self~threadOver(t, base, deep); return .nil
::method crewWork unguarded                                /* the whole life of an activity */
  expose here waiting turns bad root
  use strict arg m
  x = self~trapped("CREWTASK", .array~of(m~task)); if m~answer == "die" then return
  turns = turns + 1; to = m~boss
  if x~items > 1 then do                                   /* what ends here ends the program, and main says it */
    bad = x; do w over waiting; if w~job == .nil then to = w; end; to~answer = "doom"; here = to; self~wakes(to)
  end
  else do; self~wakes(to); self~takeOwn(to); to~answer = "go"; here = to; end
  to~ended = m; to~sem~post
::method runOne unguarded
  expose here waiting
  use strict arg until = (10 ** 30)
  me = here; me~until = until; me~answer = ""; me~idly = .false
  first = .nil; do w over waiting; if w~until < 10 ** 27 then if first == .nil then first = w; else if w~until < first~until then first = w; end
  if first \== .nil then if first~until < until then do     /* somebody's time is up before the next work begins */
    at = self~nextAt(until); if at \== .nil then if first~until < at & self~clockAt < at then do; self~handOver(first, "late"); me~idly = .true; return me~answer \== "late"; end
  end
  if self~runOne:super(until) then return me~answer \== "late"
  if waiting~items = 0 then return .false
  now = self~nowIs; do w over waiting; if w~seen \== now then do; self~handOver(w, "go"); me~idly = .true; return me~answer \== "late"; end; end
  if first \== .nil then if first~until < until then do; self~handOver(first, "late"); me~idly = .true; return me~answer \== "late"; end
  return .false
::method wokenIdly unguarded                               /* did this thread only change places with another? */
  expose here
  return here~idly
::method stuck unguarded
  expose waiting full
  use strict arg what
  if full & waiting~items + self~taskNow~id > 1 then self~refuse("THREADS_ROOM", what || ", and more threads wait at once than a µMI has activities for (three beside the first): whether it would come to an end cannot be told here")
  self~refuse("DEADLOCK", what "that nobody left to run can end: the program would stand still for ever")
::method crewLeft unguarded                                /* main has ended, and somebody still waits: what he holds is no leak */
  expose waiting
  if waiting~items = 0 then return .false
  self~note("THREAD_LEFT", "main has returned while" waiting~items "thread(s) still waited for something: the program ends with them"); return .true
::method crewEnd unguarded
  expose waiting
  if \var("waiting") then return; do while waiting~items > 0; w = waiting[1]; waiting~delete(1); if w~job == .nil then iterate; w~answer = "die"; w~sem~post; w~job~result; self~oneMore(-1); end

/* ---- a lock that is waited for until a date ---- */
::method lockBy unguarded
  use strict arg o, sel, args, date
  until = self~dateMoment(date~v)
  do forever
    if self~truth(self~send(.OcV~new("@", o), sel, args)) then return self~bool(.true)
    if \self~runOne(until) then do; if until >= 10 ** 27 then self~stuck("a lock is waited for"); self~clockTo(until); return self~bool(.false); end
  end
::method xi_nsconditionlock_lockWhenCondition_beforeDate_ unguarded
  use strict arg o, args
  return self~lockBy(o, "tryLockWhenCondition:", .array~of(args[1]), args[2])
::method xi_nsconditionlock_lockBeforeDate_ unguarded
  use strict arg o, args
  return self~lockBy(o, "tryLock", .array~new, args[1])

/* ---- dispatch_sync to a queue that another thread keeps busy: it waits its turn ---- */
::method f_dispatch_sync unguarded
  expose waiting
  use strict arg a
  q = self~queueArg(a[1]); t = self~taskNow
  if waiting~items > 0 & q~serial & q~busy & t~queue \== q & \t~inside~hasItem(q) & \(t~id = 1 & q == self~queueHere) then do while q~busy; if \self~runOne then self~stuck("dispatch_sync waits for" q~label); end
  return self~f_dispatch_sync:super(a)
