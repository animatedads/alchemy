/* OcGcd.cls -- the rest of Grand Central Dispatch: sources, queues that go through others, blocks that
 *  can be cancelled, marks on queues, and the functions that take a C function in place of a block.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-27.
 *
 *  A source is an object with a directory: kind, stopped (0 once it runs), queue, the blocks event,
 *  cancel and reg, sum and now (its data), and for a timer at and every. What waits in the event loop
 *  for a source does not keep it: one that is let go falls silent, as on a Mac.
 *  Judge: libdispatch, built from source. */
::requires "OcKeep.cls"
::options digits 60

::class OcGcd public subclass OcKeep
::constant module_version "0.34"
::constant module_lastChanged "2026-12-29"
::constant I_OS_dispatch_source ""
::constant C_OS_dispatch_source ""
::constant gcdNames "CFRunLoopRun CFRunLoopStop CFRunLoopGetCurrent CFRunLoopGetMain CFRunLoopRunInMode CFRunLoopWakeUp CFRunLoopPerformBlock CFRunLoopAddTimer CFRunLoopIsWaiting CFRunLoopCopyCurrentMode dispatch_source_create dispatch_source_set_timer dispatch_source_set_event_handler dispatch_source_set_event_handler_f dispatch_source_set_cancel_handler dispatch_source_set_cancel_handler_f dispatch_source_set_registration_handler dispatch_source_set_registration_handler_f dispatch_source_cancel dispatch_source_testcancel dispatch_source_get_data dispatch_source_get_mask dispatch_source_get_handle dispatch_source_merge_data dispatch_activate dispatch_suspend dispatch_resume dispatch_walltime dispatch_set_target_queue dispatch_queue_create_with_target dispatch_queue_attr_make_with_qos_class dispatch_queue_attr_make_with_autorelease_frequency dispatch_queue_attr_make_initially_inactive dispatch_queue_set_specific dispatch_queue_get_specific dispatch_get_specific dispatch_assert_queue dispatch_assert_queue_not dispatch_assert_queue_barrier dispatch_get_current_queue dispatch_queue_get_qos_class qos_class_self qos_class_main dispatch_set_context dispatch_get_context dispatch_set_finalizer_f dispatch_async_f dispatch_sync_f dispatch_after_f dispatch_apply_f dispatch_once_f dispatch_barrier_async_f dispatch_barrier_sync_f dispatch_group_async_f dispatch_group_notify_f dispatch_async_and_wait dispatch_async_and_wait_f dispatch_barrier_async_and_wait dispatch_barrier_async_and_wait_f dispatch_block_create dispatch_block_create_with_qos_class dispatch_block_perform dispatch_block_cancel dispatch_block_testcancel dispatch_block_wait dispatch_block_notify dispatch_workloop_create dispatch_data_create dispatch_data_get_size dispatch_data_create_map dispatch_data_create_concat dispatch_data_create_subrange dispatch_data_apply dispatch_debug"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); if \ofClass then if self~hasMethod("TI_" || cls) then l~appendAll(self~sendWith("TI_" || cls, .array~new)~makeArray(" "))
  return l
::method cFunction unguarded
  use strict arg w
  if wordpos(w, self~gcdNames) > 0 then return .true; return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  if wordpos(w, self~gcdNames) = 0 then return self~callC:super(w, nodes)
  if self~callsWatched then do; x = self~watched(w, "", .array~new, ""); if x \== .nil then do; do y over nodes; self~eval(y); end; return x; end; end
  a = .array~new; do x over nodes; a~append(self~eval(x)); end; n = word(self~gcdCounts, wordpos(w, self~gcdNames)); if n \== "*" & a~items \= n then self~refuse("ARGUMENTS", w "takes" n "argument(s) and is given" a~items)
  if self~keepJournal then do x over a; self~markTouched(x~v); end
  v = self~sendWith("f_" || w, .array~of(a)); if self~keepJournal then do x over a; self~markTouched(x~v); end; return v
::constant gcdCounts "0 1 0 0 3 1 3 3 1 1 4 4 2 2 2 2 2 2 1 1 1 1 1 2 1 1 1 2 2 3 3 2 1 4 2 1 1 1 1 0 2 0 0 2 1 2 3 3 4 4 3 3 3 4 4 2 3 2 3 2 4 2 1 1 2 3 1 4 1 3 2 3 2 *"

/* ---- the run loop, as Core Foundation names it ---- */
::method loopArg unguarded
  use strict arg x
  if self~isNull(x) then self~refuse("NULL_POINTER", "a function of CFRunLoop is given NULL for the loop: the program would crash here")
  if x~v~isA(.OcObject) then if x~v~cls~name == "NSRunLoop" then return x~v; self~refuse("TYPE", "a function of CFRunLoop is given" self~words(x~t) "for the loop")
::method f_CFRunLoopGetMain unguarded
  use strict arg a
  return self~xc_nsrunloop_mainRunLoop(.nil, .array~new)
::method f_CFRunLoopGetCurrent unguarded
  use strict arg a
  return self~xc_nsrunloop_currentRunLoop(.nil, .array~new)
::method f_CFRunLoopRun unguarded
  use strict arg a
  self~heedStop; self~runLoop; if self~wasHalted then return self~void
  if self~truth(self~xc_nsthread_isMainThread(.nil, .array~new)) then self~refuse("NOTHING_LEFT", "CFRunLoopRun goes on until CFRunLoopStop is called, and there is nothing left to run that could call it: the program would wait for ever here")
  return self~void
::method f_CFRunLoopRunInMode unguarded                    /* 1 finished, 2 stopped, 3 the time is up, 4 something was done */
  use strict arg a
  if a[1]~v == .nil then self~refuse("NULL_POINTER", "CFRunLoopRunInMode is given NULL for the mode"); s = self~convert(a[2], "double"); one = self~truth(a[3]); was = self~modeNow; self~inMode(self~text(a[1]~v))
  self~heedStop; ran = self~runLoop(self~clockRead + (max(0, s) * 1000000000)~round, one); self~inMode(was); if self~wasHalted then return .OcV~new("int", 2)
  if one & ran then return .OcV~new("int", 4); if ran | self~truth(self~xc_nsthread_isMainThread(.nil, .array~new)) then return .OcV~new("int", 3); return .OcV~new("int", 1)
::method f_CFRunLoopStop unguarded
  use strict arg a
  self~loopArg(a[1]); self~haltLoop; return self~void
::method f_CFRunLoopWakeUp unguarded
  use strict arg a
  self~loopArg(a[1]); return self~void
::method f_CFRunLoopIsWaiting unguarded
  use strict arg a
  self~loopArg(a[1]); return .OcV~new("bool", 0)
::method f_CFRunLoopCopyCurrentMode unguarded
  use strict arg a
  o = self~loopArg(a[1]); return self~send(self~send(.OcV~new("@", o), "currentMode", .array~new), "copy", .array~new)
::method f_CFRunLoopPerformBlock unguarded
  use strict arg a
  o = self~loopArg(a[1]); if a[3]~v == .nil then self~refuse("NULL_CALL", "CFRunLoopPerformBlock is given NULL for the block"); m = a[2]
  if m~v~isA(.OcObject) then if self~kindOf(m~v, "NSString") then m = self~arr(.array~of(m~v)); return self~xi_nsrunloop_performInModes_block_(o, .array~of(m, a[3]))
::method f_CFRunLoopAddTimer unguarded
  use strict arg a
  return self~xi_nsrunloop_addTimer_forMode_(self~loopArg(a[1]), .array~of(a[2], a[3]))
::constant TI_NSRunLoop "performBlock: performInModes:block: getCFRunLoop"
::method xi_nsrunloop_getCFRunLoop unguarded
  use strict arg o, args
  return .OcV~new("@NSRunLoop", o)
::method xi_nsrunloop_performBlock_ unguarded
  use strict arg o, args
  self~submit(self~f_dispatch_get_main_queue(.array~new)~v~data, args[1]~v); return self~void
::method xi_nsrunloop_performInModes_block_ unguarded
  use strict arg o, args
  do x over self~modesOf(args[1]); if x == self~usualMode | x == "kCFRunLoopCommonModes" then return self~xi_nsrunloop_performBlock_(o, .array~of(args[2])); end
  self~refuse("NOT_HERE", "a block that waits for a run loop in another mode than the default one")

/* ---- small things ---- */
::method isNull unguarded
  use strict arg x
  if x~v == .nil then return .true; return x~v == 0 & x~t \== "cstr"
::method onFunction unguarded                              /* f(context), as a block */
  use strict arg f, ctx, kind = "function"
  f = self~convert(f, "!void"); if f~isA(.OcV) then f = f~v; if f == .nil then self~refuse("NULL_CALL", "GCD is given a function that is NULL")
  w = self~work(kind); w~data["f"] = f; w~data["ctx"] = .OcV~new("^void", self~convert(ctx, "^void")); w~data["i"] = 0; return .OcV~new("?void", w)
::method carryWork unguarded
  use strict arg o
  d = o~data
  select case d["work"]
    when "function" then do; c = d["ctx"]~v; if d~hasIndex("of") then c = self~contextOf(d["of"]~v); self~callFn(d["f"], .array~of(.OcV~new("^void", c))); end
    when "counted" then do; i = d["i"]; d["i"] = i + 1; self~callFn(d["f"], .array~of(d["ctx"], .OcV~new("ulong", i))); end
    when "source" then self~sourceFires(d["s"]~v, d["turn"])
    when "sourceEnds" then self~sourceEnds(d["a"])
    when "sourceBegins" then do; s = d["a"]; if s~data~hasIndex("reg") then self~callBlock(s~data["reg"], .array~new); end
    when "made" then self~madeRuns(o)
    otherwise return self~carryWork:super(o)
  end
  return self~void
::method later4 unguarded                                  /* work that keeps the source: its first and its last word */
  use strict arg s, kind
  self~submit(s~data["queue"]~data, self~work(kind, s), .nil)

/* ---- sources ---- */
::method sourceArg unguarded
  use strict arg x
  if self~isNull(x) then self~refuse("NULL_POINTER", "GCD is given NULL for a source: the program would crash here")
  if \x~v~isA(.OcObject) then self~refuse("TYPE", "GCD is given" self~words(x~t) "for a source"); self~living(x~v)
  if x~v~cls~name \== "OS_dispatch_source" then self~refuse("TYPE", "GCD is given" self~article(x~v~cls~name) "for a source"); return x~v
::method f_dispatch_source_create unguarded
  use strict arg a
  k = self~convert(a[1], "ulong"); if k < 1 | k > 10 then self~refuse("NOT_HERE", "this kind of dispatch source")
  if k > 4 then self~refuse("NOT_HERE", "a dispatch source for" word("signals reading writing processes files memory", k - 4) || ": there is no system here that sends such events")
  q = a[4]; if self~isNull(q) then q = self~f_dispatch_get_global_queue(.array~of(.OcV~new("long", 0), .OcV~new("ulong", 0))); self~queueArg(q)
  s = self~create("OS_dispatch_source"); d = .directory~new; s~data = d; d["kind"] = k; d["stopped"] = 1; d["fresh"] = .true; d["sum"] = 0; d["now"] = 0; d["turn"] = 0; d["mask"] = self~convert(a[3], "ulong"); d["handle"] = self~convert(a[2], "ulong"); self~put2(s, "queue", q~v)
  if self~arc then self~later(s); return .OcV~new("@", s)
::method setBlockOf unguarded
  use strict arg s, k, b
  if self~isNull(b) then self~put2(s, k, .nil); else self~putCopy(s, k, b~v); return self~void
::method f_dispatch_source_set_event_handler unguarded
  use strict arg a
  return self~setBlockOf(self~sourceArg(a[1]), "event", a[2])
::method f_dispatch_source_set_cancel_handler unguarded
  use strict arg a
  return self~setBlockOf(self~sourceArg(a[1]), "cancel", a[2])
::method f_dispatch_source_set_registration_handler unguarded
  use strict arg a
  return self~setBlockOf(self~sourceArg(a[1]), "reg", a[2])
::method sourceFunction unguarded                          /* it is given the context of the source, as it is then */
  use strict arg a, k
  s = self~sourceArg(a[1]); if self~isNull(a[2]) then return self~setBlockOf(s, k, a[2]); w = self~onFunction(a[2], .OcV~new("^void", .nil)); w~v~data["of"] = .OcV~new("@", s); self~put2(s, k, w~v); self~takenOver(w~v); return self~void
::method f_dispatch_source_set_event_handler_f unguarded
  use strict arg a
  return self~sourceFunction(a, "event")
::method f_dispatch_source_set_cancel_handler_f unguarded
  use strict arg a
  return self~sourceFunction(a, "cancel")
::method f_dispatch_source_set_registration_handler_f unguarded
  use strict arg a
  return self~sourceFunction(a, "reg")
::method f_dispatch_source_get_mask unguarded
  use strict arg a
  return .OcV~new("ulong", self~sourceArg(a[1])~data["mask"])
::method f_dispatch_source_get_handle unguarded
  use strict arg a
  return .OcV~new("ulong", self~sourceArg(a[1])~data["handle"])
::method f_dispatch_source_get_data unguarded
  use strict arg a
  return .OcV~new("ulong", self~sourceArg(a[1])~data["now"])
::method f_dispatch_source_testcancel unguarded
  use strict arg a
  return .OcV~new("long", self~sourceArg(a[1])~data~hasIndex("cancelled") + 0)
::method f_dispatch_source_merge_data unguarded
  use strict arg a
  s = self~sourceArg(a[1]); d = s~data; v = self~convert(a[2], "ulong"); if d~hasIndex("cancelled") then return self~void
  select case d["kind"]
    when 2 then d["sum"] = self~wrap(d["sum"] + v, "ulong"); when 3 then d["sum"] = self~orBits(d["sum"], v); when 4 then d["sum"] = v
    otherwise self~refuse("TYPE", "dispatch_source_merge_data is for sources of the kind DISPATCH_SOURCE_TYPE_DATA_..; the program would crash here")
  end
  self~touchClock(d); self~sourceReady(s); return self~void
::method orBits unguarded
  use strict arg x, y
  numeric digits 40; return x~d2c(8)~bitOr(y~d2c(8))~c2d
::method touchClock unguarded                              /* who merges comes before the handler */
  use strict arg d
  if \d~hasIndex("clock") then d["clock"] = .directory~new; self~joinNow(d["clock"])
::method f_dispatch_source_set_timer unguarded
  use strict arg a
  s = self~sourceArg(a[1]); d = s~data; if d["kind"] \= 1 then self~refuse("TYPE", "dispatch_source_set_timer for a source that is no timer")
  if d~hasIndex("cancelled") then return self~void
  start = self~convert(a[2], "ulong"); every = self~convert(a[3], "ulong"); if start >= 9000000000000000000 then start = -1; else start = max(start, self~clockHere); if every >= 9000000000000000000 then every = -1; else if every = 0 then every = 1
  d["at"] = start; d["every"] = every; self~touchClock(d); self~sourceStops(s); self~sourceReady(s); return self~void
::method sourceStops unguarded
  use strict arg s
  d = s~data; d["turn"] = d["turn"] + 1; if d~hasIndex("task") then do; t = d["task"]; d~remove("task"); self~withdraw(t); end
/* does it have something to tell? then it waits in the event loop */
::method sourceReady unguarded
  use strict arg s
  d = s~data; if d["stopped"] > 0 | d~hasIndex("task") | d~hasIndex("cancelled") then return
  at = 0; if d["kind"] = 1 then do; if \d~hasIndex("at") then return; if d["at"] < 0 then return; at = max(1, d["at"]); end; else if d["sum"] = 0 then return
  w = self~work("source"); w~data["s"] = .OcV~new("@", s); w~data["turn"] = d["turn"]; t = self~submit(d["queue"]~data, w, .nil, at); if d~hasIndex("clock") then self~join(t~clock, d["clock"]); d["task"] = t
::method sourceFires unguarded
  use strict arg s, turn
  d = s~data; if s~dead | d["turn"] \= turn then return; d~remove("task"); if d["stopped"] > 0 | d~hasIndex("cancelled") then return
  if d["kind"] = 1 then do
    n = 1; if d["every"] < 0 then d["at"] = -1; else do; n = 1 + (self~clockHere - d["at"]) % d["every"]; if n < 1 then n = 1; d["at"] = d["at"] + n * d["every"]; end; d["now"] = n
  end
  else do; d["now"] = d["sum"]; d["sum"] = 0; end
  self~keep(s); if d~hasIndex("event") then do; b = d["event"]; self~keep(b); self~callBlock(b, .array~new); self~drop(b); end
  if s~rc \= 1 then self~sourceReady(s); self~drop(s)                 /* one: nobody else has it any more */
::method f_dispatch_source_cancel unguarded
  use strict arg a
  s = self~sourceArg(a[1]); d = s~data; if d~hasIndex("cancelled") then return self~void
  d["cancelled"] = 1; self~sourceStops(s); if d["stopped"] = 0 then self~later4(s, "sourceEnds"); return self~void
::method sourceEnds unguarded
  use strict arg s
  d = s~data; if d~hasIndex("over") then return; d["over"] = 1; self~keep(s); if d~hasIndex("cancel") then do; b = d["cancel"]; self~keep(b); self~callBlock(b, .array~new); self~drop(b); end
  self~put2(s, "event", .nil); self~put2(s, "cancel", .nil); self~put2(s, "reg", .nil); self~drop(s)
/* suspended, resumed, let go */
::method heldThing unguarded                               /* a source, or a queue */
  use strict arg x
  if x~v~isA(.OcObject) then if x~v~cls~name == "OS_dispatch_source" then return self~sourceArg(x); return self~queueArg(x)
::method f_dispatch_suspend unguarded
  use strict arg a
  x = self~heldThing(a[1]); if x~isA(.OcQueue) then do; x~held = x~held + 1; return self~void; end
  x~data["stopped"] = x~data["stopped"] + 1; return self~void
::method f_dispatch_resume unguarded
  use strict arg a
  return self~letRun(a[1], .false)
::method f_dispatch_activate unguarded
  use strict arg a
  x = self~heldThing(a[1]); if x~isA(.OcQueue) then do; if x~count == "inactive" then return self~letRun(a[1], .true); return self~void; end
  if x~data~hasIndex("fresh") then return self~letRun(a[1], .true); return self~void
::method letRun unguarded
  use strict arg v, start
  x = self~heldThing(v); if x~isA(.OcQueue) then do; if x~held = 0 then self~refuse("OVER_RELEASE", "dispatch_resume of a queue that is not suspended: the program would crash here"); x~held = x~held - 1; self~queueOpens(x); if x~count == "inactive" then x~count = 0; return self~void; end
  d = x~data; if d["stopped"] = 0 then self~refuse("OVER_RELEASE", "dispatch_resume of a source that is not suspended: the program would crash here"); d["stopped"] = d["stopped"] - 1
  self~touchClock(d); if d["stopped"] > 0 then return self~void; if d~hasIndex("fresh") then do; d~remove("fresh"); if d~hasIndex("reg") then self~later4(x, "sourceBegins"); end
  if d~hasIndex("cancelled") then self~later4(x, "sourceEnds"); else self~sourceReady(x); return self~void
::method finishing unguarded                               /* an object of GCD is about to go */
  use strict arg o
  if o~cls~name~left(12) == "OS_dispatch_" & o~data \== .nil then do
    if o~cls~name == "OS_dispatch_source" then do
      d = o~data; if d["stopped"] > 0 then self~refuse("FREED_SUSPENDED", "the dispatch source made on line" o~line "is let go while it is suspended" || self~everStarted(d) || ": the program would crash here")
      if \d~hasIndex("cancelled") then if d["kind"] = 1 & d~hasIndex("event") & d~hasIndex("at") then if d["at"] >= 0 then self~note("SOURCE_GONE", "the timer made on line" o~line "is let go while it runs: its handler is not called any more. Keep the source in a property or an ivar")
      self~sourceStops(o)
    end
    else if o~data~isA(.OcQueue) then if o~data~held > 0 then self~refuse("FREED_SUSPENDED", "the queue" o~data~label "is let go while it is suspended: the program would crash here")
    self~finalized(o)
  end
::method everStarted unguarded
  use strict arg d
  if d~hasIndex("fresh") then return " (it was never resumed: a new source is suspended)"; return ""

::method closeMore unguarded                               /* what a source still had to say when main returned is nothing to tell of */
  self~dropSources; self~closeMore:super

/* ---- queues: the one they go through, their marks, their class ---- */
::method runnable unguarded
  use strict arg t
  if t~queue~count == "taken" then return .false; q = t~queue~target; do while q \== .nil; if q~held > 0 | (q~serial & q~busy) then return .false; q = q~target; end; return self~runnable:super(t)
::method f_dispatch_sync unguarded
  use strict arg a
  q = self~queueArg(a[1]); t = q~target; do while t \== .nil; if t~serial & t~busy then self~refuse("DEADLOCK", "dispatch_sync to" q~label || ", which goes through" t~label || ", from work that" t~label "is carrying out: each waits for the other"); t = t~target; end
  return self~f_dispatch_sync:super(a)
::method f_dispatch_queue_create unguarded
  use strict arg a
  x = a[2]; k = 0; if x~v \== .nil then k = self~convert(x, "long"); r = self~f_dispatch_queue_create:super(.array~of(a[1], .OcV~new("long", k // 2))); q = r~v~data
  if k % 2 // 2 = 1 then do; q~held = 1; q~count = "inactive"; end; self~markings(q)["qos"] = k % 4 // 64; return r
::method markings unguarded
  expose marks
  use strict arg q
  if \var("marks") then marks = .identityTable~new; if \marks~hasIndex(q) then marks[q] = .directory~new; return marks[q]
::method f_dispatch_queue_attr_make_with_qos_class unguarded
  use strict arg a
  k = 0; if \self~isNull(a[1]) then k = self~convert(a[1], "long"); return .OcV~new("long", k // 4 + 4 * self~convert(a[2], "uint"))
::method f_dispatch_queue_attr_make_with_autorelease_frequency unguarded
  use strict arg a
  k = 0; if \self~isNull(a[1]) then k = self~convert(a[1], "long"); return .OcV~new("long", k)
::method f_dispatch_queue_attr_make_initially_inactive unguarded
  use strict arg a
  k = 0; if \self~isNull(a[1]) then k = self~convert(a[1], "long"); if k % 2 // 2 = 0 then k = k + 2; return .OcV~new("long", k)
::method f_dispatch_queue_create_with_target unguarded
  use strict arg a
  r = self~f_dispatch_queue_create(a~section(1, 2)); if \self~isNull(a[3]) then self~aimed(r~v, a[3]); return r
::method f_dispatch_workloop_create unguarded
  use strict arg a
  return self~f_dispatch_queue_create(.array~of(a[1], .OcV~new("long", 0)))
::method aimed unguarded
  use strict arg o, to
  q = self~queueArg(to); x = q; do while x \== .nil; if x == o~data then self~refuse("DEADLOCK", "a queue that goes through itself"); x = x~target; end
  if q~label == "the global queue" then o~data~target = .nil; else o~data~target = q; self~keep(to~v); self~markings(o~data)["to"] = to~v
::method f_dispatch_set_target_queue unguarded
  use strict arg a
  x = self~heldThing(a[1]); if \x~isA(.OcQueue) then do; to = a[2]; if self~isNull(to) then to = self~f_dispatch_get_global_queue(.array~of(.OcV~new("long", 0), .OcV~new("ulong", 0))); self~queueArg(to); self~put2(x, "queue", to~v); return self~void; end
  if self~isNull(a[2]) then x~target = .nil; else self~aimed(a[1]~v, a[2]); return self~void
::method f_dispatch_queue_get_label unguarded
  use strict arg a
  if self~isNull(a[1]) then q = self~queueHere; else q = self~queueArg(a[1])
  l = q~label; if l == "the global queue" then l = "com.apple.root.default-qos"; if l == "a queue without a name" then l = ""; return .OcV~new("cstr", l)
::method f_dispatch_queue_set_specific unguarded
  use strict arg a
  if self~isNull(a[2]) then return self~void; m = self~markings(self~queueArg(a[1])); k = "k" || self~addressOf(self~convert(a[2], "^void")); if self~isNull(a[3]) then m~remove(k); else m[k] = self~convert(a[3], "^void")
  if \self~isNull(a[4]) then m["d" || k] = self~convert(a[4], "!void"); return self~void
::method f_dispatch_queue_get_specific unguarded
  use strict arg a
  m = self~markings(self~queueArg(a[1])); k = "k" || self~addressOf(self~convert(a[2], "^void")); if m~hasIndex(k) then return .OcV~new("^void", m[k]); return .OcV~new("^void", .nil)
::method f_dispatch_get_specific unguarded
  use strict arg a
  if self~isNull(a[1]) then return .OcV~new("^void", .nil)
  k = "k" || self~addressOf(self~convert(a[1], "^void")); q = self~queueHere; do while q \== .nil; m = self~markings(q); if m~hasIndex(k) then return .OcV~new("^void", m[k]); q = q~target; end; return .OcV~new("^void", .nil)
::method isOn unguarded
  use strict arg q
  x = self~queueHere; do while x \== .nil; if x == q then return .true; x = x~target; end; return .false
::method f_dispatch_assert_queue unguarded
  use strict arg a
  q = self~queueArg(a[1]); if \self~isOn(q) then self~refuse("ASSERT", "dispatch_assert_queue: this is meant to run on the queue" q~label "and runs on" self~queueHere~label || ": the program stops here"); return self~void
::method f_dispatch_assert_queue_barrier unguarded
  use strict arg a
  return self~f_dispatch_assert_queue(a)
::method f_dispatch_assert_queue_not unguarded
  use strict arg a
  q = self~queueArg(a[1]); if self~isOn(q) then self~refuse("ASSERT", "dispatch_assert_queue_not: this is meant to run on any queue but" q~label || ", and runs there: the program stops here"); return self~void
::method f_dispatch_get_current_queue unguarded
  use strict arg a
  self~refuse("NOT_HERE", "dispatch_get_current_queue, which Apple withdrew: dispatch_get_specific, or dispatch_assert_queue, tells what is asked here")
::method f_dispatch_queue_get_qos_class unguarded
  use strict arg a
  if \self~isNull(a[2]) then self~answerAt(a[2], .OcV~new("int", 0)); m = self~markings(self~queueArg(a[1])); k = 0; if m~hasIndex("qos") then k = m["qos"]; return .OcV~new("uint", k)
::method f_qos_class_main unguarded
  use strict arg a
  return .OcV~new("uint", 33)
::method f_qos_class_self unguarded
  use strict arg a
  self~note("QOS", "the class of service is kept here and not followed: everything has the same right to run"); m = self~markings(self~queueHere); if m~hasIndex("qos") then if m["qos"] > 0 then return .OcV~new("uint", m["qos"]); if self~truth(self~xc_nsthread_isMainThread(.nil, .array~new)) then return .OcV~new("uint", 33); return .OcV~new("uint", 21)
::method f_dispatch_set_context unguarded
  use strict arg a
  self~heldThing(a[1]); self~markings(a[1]~v)["ctx"] = self~convert(a[2], "^void"); return self~void
::method f_dispatch_get_context unguarded
  use strict arg a
  self~heldThing(a[1]); return .OcV~new("^void", self~contextOf(a[1]~v))
::method contextOf unguarded
  use strict arg o
  m = self~markings(o); if m~hasIndex("ctx") then return m["ctx"]; return .nil
::method f_dispatch_set_finalizer_f unguarded
  use strict arg a
  self~heldThing(a[1]); if self~isNull(a[2]) then self~markings(a[1]~v)~remove("end"); else self~markings(a[1]~v)["end"] = self~convert(a[2], "!void"); return self~void
::method finalized unguarded
  use strict arg o
  m = self~markings(o); c = self~contextOf(o); if m~hasIndex("end") & c \== .nil then self~callFn(m["end"], .array~of(.OcV~new("^void", c)))
  if o~data~isA(.OcQueue) then do; m = self~markings(o~data); do k over m~allIndexes~sort; if k~left(2) == "dk" then if m~hasIndex(k~substr(2)) then self~callFn(m[k], .array~of(.OcV~new("^void", m[k~substr(2)]))); end; if m~hasIndex("to") then do; t = m["to"]; m~remove("to"); self~drop(t); end; end
::method f_dispatch_walltime unguarded
  use strict arg a
  if \self~isNull(a[1]) then self~refuse("NOT_HERE", "dispatch_walltime for a time of the calendar; with NULL it is now"); return self~f_dispatch_time(.array~of(.OcV~new("ulong", 0), a[2]))
::method f_dispatch_time unguarded
  use strict arg a
  if self~convert(a[1], "ulong") = 18446744073709551614 then return self~f_dispatch_time:super(.array~of(.OcV~new("ulong", 0), a[2])); return self~f_dispatch_time:super(a)
::method f_dispatch_debug unguarded
  use strict arg a
  return self~void

/* ---- the ones that take a C function ---- */
::method f_dispatch_async_f unguarded
  use strict arg a
  return self~f_dispatch_async(.array~of(a[1], self~onFunction(a[3], a[2])))
::method f_dispatch_sync_f unguarded
  use strict arg a
  return self~f_dispatch_sync(.array~of(a[1], self~onFunction(a[3], a[2])))
::method f_dispatch_after_f unguarded
  use strict arg a
  return self~f_dispatch_after(.array~of(a[1], a[2], self~onFunction(a[4], a[3])))
::method f_dispatch_apply_f unguarded
  use strict arg a
  w = self~onFunction(a[4], a[3], "counted"); v = self~f_dispatch_apply(.array~of(a[1], self~orNil(a[2]), w)); self~takenOver(w~v); return v
::method f_dispatch_apply unguarded
  use strict arg a
  return self~f_dispatch_apply:super(.array~of(a[1], self~orNil(a[2]), a[3]))
::method orNil unguarded
  use strict arg x
  if self~isNull(x) then return .OcV~new("@", .nil); return x
::method f_dispatch_once_f unguarded
  use strict arg a
  c = self~pointed(a[1]); if c~v = 0 then do; self~store(c, .OcV~new("long", -1)); self~callFn(self~convert(a[3], "!void"), .array~of(.OcV~new("^void", self~convert(a[2], "^void")))); end; return self~void
::method f_dispatch_barrier_async_f unguarded
  use strict arg a
  return self~f_dispatch_barrier_async(.array~of(a[1], self~onFunction(a[3], a[2])))
::method f_dispatch_barrier_sync_f unguarded
  use strict arg a
  return self~f_dispatch_barrier_sync(.array~of(a[1], self~onFunction(a[3], a[2])))
::method f_dispatch_group_async_f unguarded
  use strict arg a
  return self~f_dispatch_group_async(.array~of(a[1], a[2], self~onFunction(a[4], a[3])))
::method f_dispatch_group_notify_f unguarded
  use strict arg a
  return self~f_dispatch_group_notify(.array~of(a[1], a[2], self~onFunction(a[4], a[3])))
::method f_dispatch_async_and_wait unguarded
  use strict arg a
  return self~f_dispatch_sync(a)
::method f_dispatch_async_and_wait_f unguarded
  use strict arg a
  return self~f_dispatch_sync_f(a)
::method f_dispatch_barrier_async_and_wait unguarded
  use strict arg a
  return self~f_dispatch_barrier_sync(a)
::method f_dispatch_barrier_async_and_wait_f unguarded
  use strict arg a
  return self~f_dispatch_barrier_sync_f(a)

/* ---- blocks that can be cancelled and waited for ---- */
::method f_dispatch_block_create unguarded
  use strict arg a
  if self~isNull(a[2]) then self~refuse("NIL_BLOCK", "dispatch_block_create is given a block that is nil"); c = self~copyOf(a[2]~v); w = self~work("made", c); if \self~arc then self~drop(c); w~data["flags"] = self~convert(a[1], "ulong"); w~data["g"] = .OcQueue~new("a block", .false); w~data["g"]~count = 1
  self~takenOver(w, .false); return .OcV~new("?void", w)
::method f_dispatch_block_create_with_qos_class unguarded
  use strict arg a
  return self~f_dispatch_block_create(.array~of(a[1], a[4]))
::method f_dispatch_block_perform unguarded
  use strict arg a
  self~callBlock(a[2]~v, .array~new); return self~void
::method madeArg unguarded
  use strict arg x, who
  if x~v~isA(.OcObject) then if x~v~data~isA(.directory) then if x~v~data["work"] == "made" then return x~v~data; self~refuse("TYPE", who "is for blocks that dispatch_block_create has made: the program would crash here")
::method madeRuns unguarded
  use strict arg o
  d = o~data; self~keep(o); if \d~hasIndex("cancelled") then self~callBlock(d["a"], .array~new); g = d["g"]; self~joinNow(g~clock); if g~count > 0 then self~leave(g); self~drop(o)
::method f_dispatch_block_cancel unguarded
  use strict arg a
  self~madeArg(a[1], "dispatch_block_cancel")["cancelled"] = 1; return self~void
::method f_dispatch_block_testcancel unguarded
  use strict arg a
  return .OcV~new("long", self~madeArg(a[1], "dispatch_block_testcancel")~hasIndex("cancelled") + 0)
::method f_dispatch_block_wait unguarded
  use strict arg a
  g = self~madeArg(a[1], "dispatch_block_wait")["g"]; o = self~create("OS_dispatch_group"); o~data = g; self~fresh(o); return self~f_dispatch_group_wait(.array~of(.OcV~new("@", o), a[2]))
::method f_dispatch_block_notify unguarded
  use strict arg a
  g = self~madeArg(a[1], "dispatch_block_notify")["g"]; o = self~create("OS_dispatch_group"); o~data = g; self~fresh(o); return self~f_dispatch_group_notify(.array~of(.OcV~new("@", o), a[2], a[3]))
::method xi_nsobject_copy unguarded
  use strict arg o, args
  if o~data~isA(.directory) then if o~data["work"] == "made" then do; self~keep(o); if self~arc then self~later(o); return .OcV~new("@", o); end; return self~xi_nsobject_copy:super(o, args)

/* ---- dispatch_data: an NSData here, as on a Mac ---- */
::method f_dispatch_data_create unguarded
  use strict arg a
  n = self~convert(a[2], "ulong"); r = self~send(.OcV~new("#", self~classNamed("NSData")), "dataWithBytes:length:", .array~of(a[1], .OcV~new("ulong", n)))
  if a[4]~v == 1 then self~callC("free", .array~of(.OcN~new("ready", self~underLine, a[1]))); else if \self~isNull(a[4]) then do; q = a[3]; if self~isNull(q) then q = self~f_dispatch_get_global_queue(.array~of(.OcV~new("long", 0), .OcV~new("ulong", 0))); self~f_dispatch_async(.array~of(q, a[4])); end
  return .OcV~new("@", r~v)
::method f_dispatch_data_get_size unguarded
  use strict arg a
  return self~send(a[1], "length", .array~new)
::method f_dispatch_data_create_concat unguarded
  use strict arg a
  return .OcV~new("@", self~dataOf(a[1]~v~data~string || a[2]~v~data~string)~v)
::method f_dispatch_data_create_subrange unguarded
  use strict arg a
  s = a[1]~v~data~string; i = self~convert(a[2], "ulong"); n = self~convert(a[3], "ulong"); if i >= s~length then return .OcV~new("@", self~dataOf("")~v); return .OcV~new("@", self~dataOf(s~substr(i + 1, min(n, s~length - i)))~v)
::method f_dispatch_data_create_map unguarded
  use strict arg a
  r = self~send(a[1], "copy", .array~new); if \self~isNull(a[2]) then self~answerAt(a[2], self~send(a[1], "bytes", .array~new)); if \self~isNull(a[3]) then self~answerAt(a[3], self~send(a[1], "length", .array~new)); return .OcV~new("@", r~v)
::method f_dispatch_data_apply unguarded
  use strict arg a
  if a[1]~v~data~string == "" then return self~bool(.true); return self~callBlock(a[2]~v, .array~of(a[1], .OcV~new("ulong", 0), self~send(a[1], "bytes", .array~new), self~send(a[1], "length", .array~new)))
