/* GridClock.cls -- the emulator's clock as a declared clock source (rexxos_grid_emulator v0.1-dev13).
   Architecture: Tom Dyer (11 Dec 2026: virtual time, considered as part of the Time service).  Coding: Claude
   (Opus 5.5), grid chat.

   The Single Time Service (single_time_service v0.10, ChatGPT) holds that "now" requires a declared clock source and
   must not be inferred from the transport; it owns no clock itself.  Every reading of time in the emulator now comes
   from one GridClock, which declares itself through the Time service's own type: now returns a TimeClockInterval
   (lower and upper POSIX seconds, a source id, authority state UNVERIFIED: the security owner decides).

   REAL      the host clock.  sourceId HOST:<grid>.  Everything as before dev13.
   VIRTUAL   advanced only by the scheduler, a fixed step a tick, from a fixed origin.  sourceId VIRTUAL:<grid>.  It
             does not move while the host is stalled, suspended or failing over: a run that stops for ten seconds of
             wall time and carries on sees no gap.  This is the property the emulator needs to run as a replicated
             service itself (the outer backup resumes the inner grid where the journal left it, and no inner MI has
             aged in between).

   Units: nowF is microseconds on the scale of time("F"), nowT whole POSIX seconds as time("T"), so every interval
   the emulator computed with time() computes the same with the clock. */
::class GridClock public
::method module_version class
  return "0.1-dev13"
::method module_lastChanged class
  return "2026-12-11"
::attribute kind get unguarded
::attribute sourceId get unguarded
::method init
  expose kind sourceId vf vt step ticks
  use strict arg kind="REAL", gridId="grid", originPosix=1765411200, stepMicro=10000
  numeric digits 24
  kind=kind~upper
  if kind\=="REAL" & kind\=="VIRTUAL" then raise syntax 93.900 array("GridClock kind is REAL or VIRTUAL, not" kind)
  if \datatype(originPosix, "W") | \datatype(stepMicro, "W") | stepMicro<1 then raise syntax 93.900 array("GridClock origin and step are whole numbers")
  if kind=="REAL" then sourceId="HOST:"gridId; else sourceId="VIRTUAL:"gridId
  /* time("F") counts microseconds from 0001-01-01; POSIX 0 is 62135596800 seconds after that */
  vt=originPosix; vf=(originPosix+62135596800)*1000000; step=stepMicro; ticks=0
::method nowF unguarded             /* microseconds, the scale of time("F") */
  expose kind vf
  numeric digits 24
  if kind=="REAL" then return time("F")
  return vf
::method nowT unguarded             /* whole POSIX seconds, as time("T") */
  expose kind vf
  numeric digits 24
  if kind=="REAL" then return time("T")
  return vf%1000000-62135596800
::method advance                    /* the scheduler's tick: VIRTUAL only */
  expose kind vf step ticks
  use strict arg micro=.nil
  numeric digits 24
  if kind=="REAL" then return
  if micro==.nil then micro=step
  vf+=micro; ticks+=1
::method advanceTo                  /* the scheduler: the next participant's wake time (VIRTUAL only; never backwards) */
  expose kind vf ticks
  use strict arg f
  numeric digits 24
  if kind=="REAL" then return
  if f>vf then do; vf=f; ticks+=1; end
::method ticks unguarded
  expose ticks
  return ticks
::method label unguarded            /* a log timestamp: wall time for REAL; for VIRTUAL, virtual seconds since origin */
  expose kind vt
  numeric digits 24
  if kind=="REAL" then return date("S") time("L")
  s=self~nowF/1000000-62135596800-vt
  return "v+"format(s, 5, 3)
/* now, as the Time service declares a clock: a TimeClockInterval.  A host clock read has a second of uncertainty
   (time("T") truncates); the virtual clock is exact by construction. */
::method now unguarded
  expose kind sourceId
  numeric digits 24
  t=self~nowT
  if kind=="REAL" then return .GridClockInterval~new(t, t+1, sourceId, "UNVERIFIED")
  return .GridClockInterval~new(t, t, sourceId, "UNVERIFIED")

/* single_time_service v0.10 defect (reported to its owner, 11 Dec 2026): TimeClockInterval's init assigns
   self~lower= (and upper, sourceId, authorityState) but declares those attributes get-only, so no instance can be
   made.  This subclass declares them get+set in its own scope and runs the Time service's own init (its checks
   unchanged); it is still a TimeClockInterval, so TimeValidityWindow~assess accepts it.  Remove when fixed. */
::class GridClockInterval public subclass TimeClockInterval
::method module_version class
  return "0.1-dev13"
::method module_lastChanged class
  return "2026-12-11"
::attribute lower
::attribute upper
::attribute sourceId
::attribute authorityState
::method init
  forward class (super)

/* GridScheduler: VIRTUAL mode only.  Every thread of the threads-mode grid that loops (each MI, its heartbeat, each
   Storage Fabric node, the repairer, the upstream ticker, the scenario runner) is a participant.  One participant
   holds the token at a time; a participant gives it back when it pauses, naming how long (the SysSleep it replaces).
   The scheduler then hands the token to the participant due soonest (ties: the order they enrolled in) and moves the
   virtual clock to that time.  So the grid's whole history is a function of the scenario, the seed and the inputs:
   two runs are the same run.

   A participant is enrolled by the thread that creates it, before that thread replies (so the enrolment order is
   itself deterministic), enters when its own thread starts, and leaves when its loop ends (or its thread dies).

   Inputs from outside (an MU's control socket, later an external NewShell) are not participants: they are queued,
   and the scheduler applies each one between two dispatches, with no token held.  Each is journalled with the
   dispatch number it was applied before (GRID_INPUTS); a replay (GRID_REPLAY) applies the same inputs before the
   same dispatches.  The dispatch number, not the virtual time, places an input exactly. */
::class GridScheduler public
::method module_version class
  return "0.1-dev13"
::method module_lastChanged class
  return "2026-12-11"
::attribute dispatches get unguarded
/* Turn-taking is by event semaphore, one per participant, and one for the scheduler: a handoff wakes exactly one
   thread (a GUARD ON WHEN shared by every participant woke them all at each turn: 18 ms a turn, measured). */
::method init
  expose holder parts seqs sems order clock dispatches inbox replay rp journal executor rstate ssem checks matched diverged
  use strict arg clock, seed, journal="", replayFile=""
  holder=""; parts=.directory~new; seqs=.directory~new; sems=.directory~new; order=0; dispatches=0
  checks=.table~new; matched=0; diverged=""
  inbox=.array~new; replay=.array~new; rp=1; executor=.nil; ssem=SysCreateEventSem()
  rstate=seed//2147483647; if rstate<=0 then rstate=1
  if replayFile\=="" then do
    s=.stream~new(replayFile); if s~open("read")\=="READY:" then raise syntax 93.900 array("GRID_REPLAY cannot read" replayFile)
    do while s~lines>0
      l=s~linein; if wordpos(l~word(1), "INPUT CHECK")=0 then iterate
      parse var l kind k from line
      if kind=="CHECK" then do; checks[k+0]=from; iterate; end
      replay~append(.array~of(k+0, from, line))
    end
    s~close
  end
  if journal\=="" then do; call lineout journal, "# grid inputs, dispatch-numbered (rexxos_grid_emulator dev13)"; call lineout journal; end
::method setExecutor              /* who applies an input: the Grid (its command method) */
  expose executor
  use strict arg executor
::method rand                     /* deterministic PRNG for the grid (Park-Miller); a thread's own random() is not */
  expose rstate
  use strict arg lo, hi
  numeric digits 24
  rstate=(rstate*16807)//2147483647
  return lo+rstate//(hi-lo+1)
::method enrol
  expose parts seqs sems order clock
  use strict arg who
  numeric digits 24
  if parts~hasIndex(who) then raise syntax 93.900 array("participant" who "enrolled twice")
  order+=1; seqs[who]=order; parts[who]=clock~nowF; sems[who]=SysCreateEventSem()
::method semOf private
  expose sems
  use strict arg who
  return sems[who]
::method enter unguarded
  use strict arg who
  sem=self~semOf(who)
  call SysWaitEventSem sem; call SysResetEventSem sem
::method park private              /* the holder gives the token back */
  expose holder parts clock
  use strict arg who, sec
  numeric digits 24
  if holder\==who then raise syntax 93.900 array("participant" who "paused without the token (holder" holder")")
  parts[who]=clock~nowF+max(1, trunc(sec*1000000))
  holder=""
::method pause unguarded
  expose ssem
  use strict arg who, sec
  self~park(who, sec)
  sem=self~semOf(who)
  call SysPostEventSem ssem
  call SysWaitEventSem sem; call SysResetEventSem sem
::method drop private
  expose holder parts seqs sems
  use strict arg who
  was=(holder==who)
  parts~remove(who); seqs~remove(who)
  if sems~hasIndex(who) then do; call SysCloseEventSem sems[who]; sems~remove(who); end
  if was then holder=""
  return was
::method leave unguarded
  expose ssem
  use strict arg who
  if self~drop(who) then call SysPostEventSem ssem
::method holder unguarded
  expose holder
  return holder
::method submit                   /* an input from outside: applied before the next dispatch; the answer comes back */
  expose inbox
  use strict arg from, line
  x=.array~of(SysCreateEventSem(), from, line, .nil)
  inbox~append(x)
  return x
::method ask unguarded            /* the control socket's thread: queue it, wait for the scheduler to apply it */
  use strict arg from, line
  x=self~submit(from, line)
  call SysWaitEventSem x[1]; call SysCloseEventSem x[1]
  return x[4]
::method run unguarded            /* the scheduler's own thread */
  expose ssem
  reply
  signal on syntax name died
  do forever
    sem=self~dispatch
    if sem=="" then leave
    call SysPostEventSem sem
    call SysWaitEventSem ssem; call SysResetEventSem ssem
  end
  return
died:
  c=condition("O"); say "GRID SCHEDULER ERROR" c["CODE"] c["MESSAGE"] "line" c["POSITION"]
/* every 1000 dispatches: the digest of the log so far.  Journalled (CHECK k digest) beside the inputs; a replay
   compares its own at the same dispatch, so a resumed run proves it is on the original's track, not just similar. */
::method checkpoint private
  expose dispatches journal executor checks matched diverged
  c=executor~log~chain
  if journal\=="" then do; call lineout journal, "CHECK" dispatches c; call lineout journal; end
  if \checks~hasIndex(dispatches) then return
  if checks[dispatches]==c then matched+=1
  else if diverged=="" then diverged=dispatches
::method replayReport unguarded   /* for the runner: checkpoints matched, and the first that did not ("" if none) */
  expose matched diverged checks
  return matched checks~items diverged
::method dispatch                 /* between two turns: apply inputs, choose the next holder, move the clock */
  expose holder parts seqs sems clock dispatches inbox replay rp executor
  numeric digits 24
  dispatches+=1
  if dispatches//1000==0 & executor\==.nil then self~checkpoint
  do while rp<=replay~items                       /* a replayed input goes before the dispatch it went before */
    if replay[rp][1]>dispatches then leave
    if replay[rp][1]==dispatches then ignore=self~apply(replay[rp][2], replay[rp][3])
    rp+=1
  end
  do while inbox~items>0
    x=inbox[1]; inbox~delete(1)
    x[4]=self~apply(x[2], x[3]); call SysPostEventSem x[1]
  end
  if parts~items==0 then return ""
  next=""; best=0; bs=0
  do w over parts~allIndexes
    if next=="" | parts[w]<best | (parts[w]=best & seqs[w]<bs) then do; next=w; best=parts[w]; bs=seqs[w]; end
  end
  clock~advanceTo(best)
  holder=next
  return sems[next]
::method apply private
  expose dispatches journal executor
  use strict arg from, line
  if journal\=="" then do; call lineout journal, "INPUT" dispatches from line; call lineout journal; end
  if executor==.nil then return "NO EXECUTOR"
  return executor~command(from, line)

/* the grid's time and turn-taking, for code that has no handle on the Grid: one clock, one scheduler per process */
::routine gridNowF public
  c=.local["GRID.CLOCK"]; if c==.nil then return time("F")
  return c~nowF
::routine gridNowT public
  c=.local["GRID.CLOCK"]; if c==.nil then return time("T")
  return c~nowT
::routine gridLabel public
  c=.local["GRID.CLOCK"]; if c==.nil then return time("L")
  if c~kind=="REAL" then return time("L")
  return c~label
::routine gridVirtual public
  return .local["GRID.SCHED"]\==.nil
::routine gridEnrol public
  use strict arg who
  s=.local["GRID.SCHED"]; if s\==.nil then s~enrol(who)
::routine gridEnter public
  use strict arg who
  s=.local["GRID.SCHED"]; if s\==.nil then s~enter(who)
::routine gridLeave public
  use strict arg who
  s=.local["GRID.SCHED"]; if s\==.nil then s~leave(who)
::routine gridPause public       /* SysSleep for a participant: in VIRTUAL mode, give the token back for sec seconds */
  use strict arg who, sec
  s=.local["GRID.SCHED"]; if s==.nil then do; call SysSleep sec; return; end
  s~pause(who, sec)
::routine gridRand public
  use strict arg lo, hi
  s=.local["GRID.SCHED"]; if s==.nil then return random(lo, hi)
  return s~rand(lo, hi)

::requires "TimeValidityWindow.cls"
