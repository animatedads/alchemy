/* BenchQueue.cls - sends runs to places and brings back recordings.
 * Architecture: Tom Dyer (a run is a message; a µMI is started outside the MI that controls the run).
 * Code: Claude (Opus 5.6), 24 December 2026.
 *
 * A place carries out one run at a time.  Each place has a zone, and a run names the zone it must stay in: a place
 * of another zone is never used, not even when no other is left.  A place that gives no answer is left out for a
 * while and the run goes to another one.  That is safe, because a run changes nothing and always records the same. */
::requires "BenchCore.cls"
::options digits 45

::class BenchPlace public                  /* what a place must do */
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::attribute name get
::attribute zone get
::attribute isolated get                   /* .false: only for tests, in the bench's own process */
::attribute restUntil                      /* seconds of the bench's clock before which it is not asked */
::method init
  expose name zone isolated
  use strict arg name,zone,isolated
  self~restUntil=0
/* engine, request, seconds -> array: OK recording | DEADLINE text | FAILED text | LOST text */
::method carry abstract
::method heap; return 0                     /* MiB that a run has there, 0 if that is not known */
::method mostText; return 0                 /* bytes of an engine's text that it can take, 0 if there is no limit */
::method close

/* A µMI behind a host object of the grid emulator (UmiHost or UmiNativeHost): load(text), run(...), gen, stop.
   The bench does not start or choose the host; whoever builds the queue hands it over. */
::class BenchUmiPlace public subclass BenchPlace
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::method mostText; return 12582912          /* program and request share 14 MiB, grid emulator dev70 and starter dev7 */
::attribute heap get                       /* the most that one run may have */
::attribute given get                      /* MiB that the last run was given, 0 if the place was not told how */
/* maker: the class UmiProvision, from whoever builds the place. With it each run is given what its engine needs and no more;
   without it every run has what the host was started with. */
::method init
  expose host sums number heap maker given
  use strict arg name,zone,host,heap=0,maker=.nil
  self~init:super(name,zone,.true)
  sums=.directory~new; number=0; given=0
::method carry
  expose heap maker given
  use strict arg engine,request,seconds
  if maker==.nil | heap=0 then return self~once(engine,request,seconds)
  ends=benchSeconds()+seconds
  r=self~once(engine,request,seconds,min(heap,engine~room))
  if given>=heap | \self~wantsMore(r) then return r
  left=ends-benchSeconds()
  if left<1 then return r
  return self~once(engine,request,left,heap)
::method wantsMore private                  /* the program itself needs more than programs of its language do */
  use strict arg r
  if r[1]=="FAILED" then return .true        /* Rexx error 5, or another: at 64 MiB a C run failed in SUBSTR and was right at 128 */
  if r[1]\=="OK" then return .false
  last=r[2]~substr(r[2]~lastPos("0a"x||"END ")+1)                         /* an engine that could still say so itself */
  return last~word(1)=="END" & last~word(5)=="NO_MEMORY"
::method once private
  expose host sums number maker given
  use strict arg engine,request,seconds,size=0
  number=number+1
  signal on syntax name lost
  if size>0 then if size\=given then do; host~provide(maker~new~heap(size)); given=size; end
  key=host~gen"."engine~id
  if sums[key]==.nil then do                 /* a new generation has nothing loaded */
    sums=.directory~new
    sum=host~load(engine~guestText)
    key=host~gen"."engine~id; sums[key]=sum
  end
  r=host~run(sums[key],engine~entry,"r"number,1,1,request,trunc(seconds*1000))
  select case r~status
    when "OK" then return .array~of("OK",r~output)
    when "DEADLINE" then return .array~of("DEADLINE",r~msg)
    when "REXX_ERROR" then return .array~of("FAILED",r~code r~msg)
    otherwise return .array~of("LOST",r~status r~msg,r~status)
  end
  lost:
  return .array~of("LOST",condition("O")~message,"error" condition("O")~code)
::method close
  expose host
  host~stop

::class BenchQueue public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::constant MOST_TRIES 3
::constant REST 30                         /* seconds a place is left alone after it gave no answer */
::method init
  expose places free log changed
  use strict arg placeList,log=.nil
  places=.array~new; free=.array~new; changed=0
  do p over placeList; places~append(p); free~append(p); end
::method width guarded                     /* how many places a zone has */
  expose places
  use strict arg zone
  n=0
  do p over places; if p~zone==zone then n=n+1; end
  return n
/* Not guarded: many runs wait and go at one time. */
::method run unguarded
  expose log
  use strict arg engine,request,zone,seconds
  why=""; ends=benchSeconds()+seconds
  do try=1 to self~MOST_TRIES
    p=self~borrow(zone)                      /* may wait for a free place */
    left=ends-benchSeconds()
    if left<.2 then do
      self~giveBack(p,.false)
      if log\==.nil then log~note("run" engine~id "zone" zone "waited too long, try" try)
      return .array~of("DEADLINE","no time left")
    end
    r=p~carry(engine,request,left)
    self~giveBack(p,r[1]=="LOST")
    if log\==.nil then log~note("run" engine~id "zone" zone "place" p~name r[1] "try" try)
    if r[1]\=="LOST" then return r
    why="lost"; if r~hasIndex(3) then why=r[3]                   /* never the text: it may hold words of the user's program */
  end
  if log\==.nil then log~note("run" engine~id "zone" zone "given up:" why~word(1) why~word(2)~left(12))
  call benchRefuse "PLUGIN_UNAVAILABLE","no place in zone" zone "answered after" self~MOST_TRIES "tries; nothing was lost, ask again"
::method borrow private guarded
  expose places free changed
  use strict arg zone
  do forever
    known=0; best=.nil
    do p over places; if p~zone==zone then known=known+1; end
    if known=0 then call benchRefuse "PLUGIN_UNAVAILABLE","there is no place in zone" zone
    do p over free
      if p~zone\==zone then iterate
      if best==.nil then best=p
      else if p~restUntil<best~restUntil then best=p
    end
    if best\==.nil then do                   /* one that rests is taken only when nothing else is free */
      free~removeItem(best)
      return best
    end
    seen=changed
    guard on when changed\=seen
  end
::method giveBack private guarded
  expose free changed
  use strict arg p,lost
  if lost then p~restUntil=benchSeconds()+self~REST
  else p~restUntil=0
  free~append(p); changed=changed+1
::method close
  expose places
  do p over places; p~close; end

/* What a run of a session uses: its zone, its time, and the engine it belongs to. */
::class BenchCarrier public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::method init
  expose queue engine zone seconds until
  use strict arg queue,engine,zone,seconds
  until=benchSeconds()+seconds
::method newCall                           /* a call has the same time as one run: what it needs first it gets first */
  expose seconds until
  until=benchSeconds()+seconds
::constant USED_UP "the time of this call is used up. What was done is kept; ask again."
::attribute engine get
::attribute zone get
::method noMemory private unguarded         /* Rexx error 5, system resources exhausted, is the size of the program and no fault of the bench */
  use strict arg r
  if r[1]\=="FAILED" then return .false
  parse value r[2]~word(1) with code "."
  return code=="5"
::method fetch unguarded                   /* run, steps to ask, steps needed -> request, recording */
  expose queue engine zone seconds until
  use strict arg run,ask,need
  left=until-benchSeconds(); full=(left>seconds*.9)
  if left<.2 then call benchRefuse "RATE_LIMITED",self~USED_UP
  request=run~request(ask)
  if need<ask then r=queue~run(engine,request,zone,left/2)      /* more than was needed: half the time for that */
  else r=queue~run(engine,request,zone,left)
  if (r[1]=="DEADLINE" | self~noMemory(r)) & need<ask then do     /* less was needed */
    left=until-benchSeconds()
    if left<.2 then call benchRefuse "RATE_LIMITED",self~USED_UP
    request=run~request(need)
    r=queue~run(engine,request,zone,left)
  end
  if r[1]=="DEADLINE" & \full then call benchRefuse "RATE_LIMITED",self~USED_UP
  if self~noMemory(r) then call benchRefuse "RATE_LIMITED","this program needs more memory than a run has here. Make its arrays or its data smaller, or ask for fewer steps"
  select case r[1]
    when "OK" then return .array~of(request,r[2])
    when "DEADLINE" then call benchRefuse "RATE_LIMITED","this run takes more than" seconds "seconds here; ask for fewer steps"
    otherwise call benchRefuse "INTERNAL","the engine" engine~id "failed:" r[2]
  end
