/* BenchSession.cls - one program, one engine, and its timelines.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 *
 * Nothing is overwritten.  A fault or a rollback makes a new timeline: a parent, a step, and at most one
 * fault more.  The new timeline is run from the start, compared with its parent up to the fork, and
 * only then given to the caller.  So a session is also a recipe: it can be made again from its text.
 * dev2: runs go through a carrier to a place outside this MI.  A session that comes back from its recipe
 * runs nothing until a timeline is asked for.                                                        */
::requires "BenchCore.cls"
::requires "BenchQueue.cls"
::options digits 45

::class BenchTimeline public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-30"
::attribute id get
::attribute parent get                     /* "" for main */
::attribute forkStep get
::attribute fault get                      /* its own fault, .nil for main and for a rollback */
::attribute faults get                     /* all that rule it, oldest first */
::attribute title get
::attribute run
::attribute goal                           /* steps to record before the first use, -1 when that is done */
::attribute brief                          /* steps outcome ended, as they were in the recipe */
::method init
  expose id parent forkStep fault faults title
  use strict arg id,parent,forkStep,fault,faults,title
  self~goal=-1; self~brief=.nil

::class BenchSession public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-30"
::attribute id get
::attribute engine get
::attribute source get
::attribute input get
::attribute files get
::attribute platform get
::attribute libraries get
::method makeRun private
  expose engine source input mostSteps files platform libraries
  use strict arg faults
  r=engine~newRun(source,input,faults,mostSteps); r~files=files; r~platform=platform; r~libraries=libraries
  return r
::attribute title get
::attribute breakLines get
::attribute openedBy                       /* the request that opened it */
::method zone
  expose carrier
  return carrier~zone
::method newCall unguarded                 /* its time begins */
  expose carrier
  carrier~newCall
::method init
  expose id engine source input title mostSteps carrier timelines order breakLines requests files platform libraries
  use strict arg id,engine,source,input,title,mostSteps,carrier,startNow=.true,files="",platform="",libraries=""
  timelines=.directory~new; order=.array~new; breakLines=.array~new; requests=.array~new; self~openedBy=""
  t=self~addTimeline("main","",0,.nil,"as written")
  if startNow then self~begin(t)
/* the requests that made something, so that one that comes twice is known also after a restart */
::method noteRequest guarded
  expose requests
  use strict arg rid,print,tid
  requests~append(.array~of(rid,print,tid))
  if requests~items>40 then requests~delete(1)
::method requestLine guarded               /* .nil or array id print timeline */
  expose requests
  use strict arg rid
  do r over requests; if r[1]==rid then return r; end
  return .nil
::method addTimeline private
  expose engine source input mostSteps carrier timelines order
  use strict arg tid,parentId,step,fault,tltitle
  faults=.array~new
  if parentId\=="" then do f over timelines[parentId]~faults
    if f~appliesAt(step) then faults~append(f)
  end
  if fault\==.nil then faults~append(fault)
  t=.BenchTimeline~new(tid,parentId,step,fault,faults,tltitle)
  t~run=self~makeRun(faults)
  t~run~carrier=carrier
  timelines[tid]=t; order~append(tid)
  return t
/* The first recording of a timeline, compared with its parent up to the fork. */
::method begin private
  expose timelines
  use strict arg t
  t~run~extend(t~forkStep)
  if t~run~reached<t~forkStep then call benchRefuse "CONFLICT","the program does not reach step" t~forkStep "with this fault; it ends at step" t~run~reached
  if t~parent=="" then return
  upTo=t~forkStep
  if t~fault\==.nil then if wordpos(t~fault~kind,"set signal")>0 then upTo=upTo-1       /* it stands in the state of that step */
  d=t~run~firstDifference(self~timeline(t~parent)~run,upTo)
  if d=0 then return
  if t~fault\==.nil then if t~fault~isSchedule then call benchRefuse "CONFLICT",t~fault~kind t~fault~name t~fault~value "already acts in step" d||". Choose a step before that."
  call benchRefuse "INTERNAL","the engine did not repeat the run: step" d "differs from the parent"
::method timeline guarded
  expose timelines
  use strict arg tid
  t=timelines[tid]
  if t==.nil then call benchRefuse "NOT_FOUND","no timeline" tid "in this session"
  if t~goal>=0 then do                       /* from a recipe: this is its first use */
    goal=t~goal; t~goal=-1
    signal on syntax name again
    self~begin(t); t~run~extend(goal)
    signal off syntax
    t~brief=.nil
  end
  return t
  again:                                     /* not this time; the next call tries it again */
  t~goal=goal
  x=benchRefusalFrom(condition("O"))
  call benchRefuse x~code,x~detail,x~line
::method timelineList guarded
  expose timelines order
  list=.array~new
  do tid over order; list~append(timelines[tid]); end
  return list
::method checkStep private                 /* a step that can be read, recorded if it was not */
  expose mostSteps
  use strict arg t,n
  if n<0 then call benchRefuse "INVALID_ARGUMENT","a step is 0 or more"
  if n>mostSteps then do                     /* a program that has ended is not a limit of the account */
    if t~run~ended then call benchRefuse "NOT_FOUND","timeline" t~id "ends at step" t~run~reached
    call benchRefuse "RATE_LIMITED","this account runs at most" mostSteps "steps in one timeline"
  end
  t~run~extend(n)
  if n>t~run~reached then call benchRefuse "NOT_FOUND","timeline" t~id "ends at step" t~run~reached
/* Run on from a step to the end, a break line or a number of steps. */
::method runOn guarded
  expose mostSteps breakLines
  use strict arg tid,from,count
  t=self~timeline(tid)
  self~checkStep(t,from)
  r=t~run; last=min(from+count,mostSteps)
  a=.directory~new
  a["timeline"]=tid
  if breakLines~items=0 then do
    r~extend(last); n=min(last,r~reached); why="STEP_LIMIT"
  end
  else do
    n=from; why=""; was=r~lineAt(from); piece=200
    do while why=="" & n<last
      if n=r~reached then do
        r~extend(min(last,n+piece)); piece=min(piece*4,20000)
        if n=r~reached then leave
      end
      n=n+1; line=r~lineAt(n)
      if line\=was & breakLines~hasItem(line) then if \(r~ended & n=r~reached & r~outcome\=="REFUSED") then why="BREAKPOINT"
      if line>0 then was=line
    end
    if why=="" then why="STEP_LIMIT"
  end
  if r~ended & n=r~reached then why=r~outcome
  else if why=="STEP_LIMIT" & n=mostSteps then why="LIMIT"
  a["step"]=n; a["stopped"]=why; a["line"]=r~lineAt(n); a["ended"]=(r~ended & n=r~reached)
  self~addEnd(a,r)
  return a
::method addEnd private                    /* how it ended, if the end is known and this is it */
  use strict arg a,r
  if \a["ended"] then return
  a["outcome"]=r~outcome
  if r~value\==.nil then a["value"]=r~value~string
  if r~refusal\==.nil then a["refusal"]=r~refusal
  if r~notes~items>0 then a["notes"]=self~noteList(r)
::method noteList private
  use strict arg r
  list=.array~new
  do n over r~notes
    d=.directory~new; d["code"]=n[1]; d["line"]=n[2]; d["message"]=n[3]
    list~append(d)
  end
  return list
/* Move by steps or by source lines, forward or back, and read the state there. */
::method move guarded
  expose mostSteps
  use strict arg tid,from,count,unit
  t=self~timeline(tid)
  self~checkStep(t,from)
  r=t~run; n=from
  if unit=="step" then n=max(0,from+count)
  else do
    way=sign(count)
    do abs(count)
      was=r~lineAt(n)
      do label seek forever
        if way<0 & n=0 then leave seek
        if way>0 then do
          if n>=mostSteps then leave seek
          if n=r~reached then r~extend(min(mostSteps,n+200))
          if n=r~reached then leave seek
        end
        n=n+way; line=r~lineAt(n)
        if line>0 & line\=was then leave seek
      end
    end
  end
  if n>from then do
    if n>mostSteps then call benchRefuse "RATE_LIMITED","this account runs at most" mostSteps "steps in one timeline"
    r~extend(n); n=min(n,r~reached)
  end
  return self~stateAt(tid,n)
::method stateAt guarded
  use strict arg tid,n
  t=self~timeline(tid)
  self~checkStep(t,n)
  a=t~run~state(n)
  a["timeline"]=tid; a["ended"]=(t~run~ended & n=t~run~reached)
  self~addEnd(a,t~run)
  return a
::method memoryAt guarded
  use strict arg tid,n,address,count
  t=self~timeline(tid)
  self~checkStep(t,n)
  a=t~run~memory(n,address,count)
  a["timeline"]=tid; a["step"]=n
  return a
::method changesIn guarded
  use strict arg tid,first,last
  t=self~timeline(tid)
  self~checkStep(t,first)
  if last<first then call benchRefuse "INVALID_ARGUMENT","last is before first"
  shown=min(last,first+199)                 /* a page is 200 steps at most */
  t~run~extend(shown); shown=min(shown,t~run~reached)
  list=.array~new
  do n=first to shown
    d=.directory~new
    d["step"]=n; d["changes"]=t~run~changes(n)
    list~append(d)
  end
  a=.directory~new
  a["timeline"]=tid; a["first"]=first; a["last"]=shown; a["steps"]=list
  a["more"]=(shown<last & shown<t~run~reached)
  return a
::method whyIs guarded
  expose engine
  use strict arg tid,n,target
  t=self~timeline(tid)
  self~checkStep(t,n)
  signal on syntax name unclear
  w=t~run~lastWrite(n,target)
  signal off syntax
  a=.directory~new
  a["timeline"]=tid; a["step"]=n; a["target"]=target; a["found"]=(w\==.nil)
  if w\==.nil then a["write"]=w
  return a
  unclear:
  x=benchRefusalFrom(condition("O"))
  if x~code=="INVALID_ARGUMENT" then call benchRefuse "INVALID_ARGUMENT",x~detail||". In" engine~title "target is" engine~targets||"."
  call benchRefuse x~code,x~detail,x~line
::method fork guarded
  expose engine order
  use strict arg tid,step,fault,tltitle
  t=self~timeline(tid)
  self~checkStep(t,step)
  if fault\==.nil then engine~checkFault(t~run,fault)
  new=self~addTimeline("t"||order~items,tid,step,fault,tltitle)
  signal on syntax name undo                 /* a timeline that could not be made leaves nothing behind */
  self~begin(new)
  return new
  undo:
  x=benchRefusalFrom(condition("O"))
  self~dropLast
  call benchRefuse x~code,x~detail,x~line
::method dropLast private
  expose timelines order
  timelines~remove(order~lastItem); order~delete(order~items)
/* Fail each call that this timeline makes, one at a time, each in a run of its own.  No timeline is made. */
::method explore guarded
  expose engine source input mostSteps carrier
  use strict arg tid,name,first,count,wide
  t=self~timeline(tid)
  if wordpos("api_fail",engine~faultKinds)=0 then call benchRefuse "INVALID_ARGUMENT",engine~title "makes no calls that can be failed"
  t~run~extend(mostSteps)
  all=.array~new
  do c over engine~calls(t~run)
    if name=="" | c[1]==name then all~append(c)
  end
  jobs=.array~new
  do i=first to min(all~items,first+count-1)
    faults=t~faults~copy; faults~append(.BenchFault~new(0,engine~explorable(all[i][1]),all[i][1],all[i][2]))
    r=self~makeRun(faults); r~carrier=carrier
    jobs~append(.BenchTrial~new(all[i],r))
  end
  next=1; going=.array~new; steps=0
  do while next<=jobs~items | going~items>0
    do while next<=jobs~items & going~items<wide
      going~append(.array~of(jobs[next],jobs[next]~start("go",mostSteps))); next=next+1
    end
    done=going[1][2]~result; going~delete(1)      /* waits for it */
  end
  list=.array~new; cut=.false
  do j over jobs
    if j~outOfTime then do                   /* the time was used up here: the caller goes on from this one */
      if list~items=0 then call benchRefuse "RATE_LIMITED",.BenchCarrier~USED_UP
      cut=.true
      leave
    end
    d=.directory~new
    d["name"]=j~call[1]; d["number"]=j~call[2]
    if j~problem\==.nil then d["problem"]=j~problem
    else do
      r=j~run; steps=steps+r~work
      differs=t~run~firstDifference(r,min(t~run~reached,r~reached))
      if differs=0 & t~run~reached\=r~reached then differs=min(t~run~reached,r~reached)+1
      d["outcome"]=r~outcome; d["steps"]=r~reached; d["same"]=(differs=0); d["leaks"]=r~leaks
      if differs>0 then do; d["callStep"]=differs; d["forkStep"]=differs-1; d["line"]=t~run~lineAt(differs-1); end
      if r~value\==.nil then d["value"]=r~value~string
      if r~outcome=="RETURNED" & t~run~outcome=="RETURNED" & r~value==t~run~value then d["unnoticed"]=(self~leftBehind(r)\==self~leftBehind(t~run))
      if r~refusal\==.nil then d["refusal"]=r~refusal
      if r~notes~items>0 then d["notes"]=self~noteList(r)
    end
    list~append(d)
  end
  a=.directory~new
  a["timeline"]=tid; a["calls"]=all~items; a["first"]=first; a["trials"]=list; a["steps"]=steps
  if name\=="" & all~items=0 then do          /* a misspelt name must not look like a program with nothing to try */
    made=.array~new; seen=.directory~new
    do c over engine~calls(t~run)
      if seen[c[1]]==.nil then do; seen[c[1]]=.true; made~append(c[1]); end
    end
    if made~items=0 then a["note"]="this timeline makes no call that can be failed"
    else a["note"]="no call named" name "here; this timeline makes:" made~makeString("Line",", ")
  end
  a["more"]=(cut | first+count-1<all~items); a["next"]=first+list~items; a["parentOutcome"]=t~run~outcome; a["parentLeaks"]=t~run~leaks
  if t~run~value\==.nil then a["parentValue"]=t~run~value~string
  return a
/* what is left of a program: its output and its files */
::method leftBehind private
  use strict arg run
  s=run~state(run~reached); t=s["output"]
  if s["files"]\==.nil then do f over s["files"]; t=t||"0a"x||f["name"] f["size"] f["text"]; end
  return t
::method compare guarded
  use strict arg one,two
  a=self~timeline(one)~run; b=self~timeline(two)~run
  most=min(a~reached,b~reached)
  d=a~firstDifference(b,most)
  r=.directory~new
  r["one"]=self~summary(self~timeline(one)); r["two"]=self~summary(self~timeline(two))
  if d=0 & a~reached\=b~reached then d=most+1
  r["same"]=(d=0); r["compared"]=most
  if d>0 then do
    r["firstDifference"]=d; r["lineBefore"]=a~lineAt(d-1)
  end
  return r
/* False only when it is certain: the run has ended and the call that was to fail was never made. */
::method neverCalled guarded
  expose engine
  use strict arg t
  f=t~fault
  if f==.nil then return .false
  if wordpos(f~kind,"api_fail short_io")=0 then return .false
  if \t~run~ended then return .false
  do c over engine~calls(t~run)
    if c[1]==f~name & c[2]=f~value then return .false
  end
  return .true
::method summary guarded
  use strict arg t
  s=.directory~new
  s["timeline"]=t~id; s["parent"]=t~parent; s["forkStep"]=t~forkStep; s["title"]=t~title
  s["steps"]=t~run~reached; s["outcome"]=t~run~outcome; s["ended"]=t~run~ended
  if t~goal>=0 & t~brief\==.nil then do; s["steps"]=t~brief[1]; s["outcome"]=t~brief[2]; s["ended"]=t~brief[3]; end
  if t~fault\==.nil then do
    f=.directory~new
    f["kind"]=t~fault~kind; f["name"]=t~fault~name; f["value"]=t~fault~value; f["step"]=t~fault~step
    s["fault"]=f
  end
  if t~run~value\==.nil then s["value"]=t~run~value~string
  if t~run~refusal\==.nil then s["refusal"]=t~run~refusal
  return s
::method setBreak guarded
  expose breakLines
  use strict arg line,on
  at=breakLines~index(line)
  if on then if at==.nil then breakLines~append(line)
  if \on then do
    if at==.nil then call benchRefuse "NOT_FOUND","no breakpoint on line" line
    breakLines~delete(at)
  end
  return breakLines~copy
::method work guarded                      /* steps carried out for this session so far */
  expose timelines order
  n=0
  do tid over order; n=n+timelines[tid]~run~work; end
  return n

/* ---------- the recipe ----------
 * Lines of words; free text in hexadecimal.  Everything needed to make the session again.           */
::method recipe guarded
  expose id engine source input title timelines order breakLines requests carrier files platform libraries
  l=.array~new
  l~append("CORNERMAN-BENCH-RECIPE 2")
  l~append("session" id)
  l~append("engine" engine~id)
  l~append("version" engine~version)
  l~append("zone" c2x(carrier~zone))
  l~append("title" c2x(title))
  l~append("opened" c2x(self~openedBy))
  l~append("input" c2x(input))
  if files\=="" then l~append("files" c2x(files))
  if platform\=="" then l~append("platform" platform)
  if libraries\=="" then l~append("libraries" libraries)
  l~append("source" c2x(source))
  do b over breakLines; l~append("break" b); end
  do tid over order
    t=timelines[tid]
    kind="-"; name="-"; value="-"
    if t~fault\==.nil then do; kind=t~fault~kind; name="n"||c2x(t~fault~name); value=t~fault~value; end
    if t~goal>=0 then where=t~goal t~brief[1] t~brief[2] t~brief[3] t~run~metered
    else where=t~run~reached+t~run~ended t~run~reached t~run~outcome t~run~ended t~run~metered
    if tid=="main" then l~append("reached main" where)
    else l~append("timeline" tid t~parent t~forkStep kind name value where "x"||c2x(t~title))
  end
  do r over requests; l~append("request" c2x(r[1]) c2x(r[2]) r[3]); end
  l~append("end")
  return l
::method fromRecipe class
  use strict arg lines,engines,mostSteps,carriers
  if lines~items=0 then call benchRefuse "INTERNAL","an empty recipe"
  if lines[1]\=="CORNERMAN-BENCH-RECIPE 2" | lines[lines~items]\=="end" then call benchRefuse "INTERNAL","a damaged recipe"
  v=.directory~new; v["title"]=""; v["input"]=""; v["files"]=""; v["platform"]=""; v["libraries"]=""; v["source"]=""; session=.nil
  do l over lines
    parse var l key rest
    select case key
      when "session","engine","version","platform","libraries" then v[key]=rest
      when "title","input","files","source","zone","opened" then v[key]=x2c(rest)
      when "reached","break","timeline","request" then do
        if session==.nil then do
          engine=engines[v["engine"]]
          if engine==.nil then call benchRefuse "CONFLICT","this session was made with engine" v["engine"]||", which is not here"
          if engine~version\==v["version"] then call benchRefuse "CONFLICT","this session was made with" v["version"]||"; the bench has" engine~version||". Steps may be numbered differently, so it is not opened. Open the program again."
          session=self~new(v["session"],engine,v["source"],v["input"],v["title"],mostSteps,carriers~carrierFor(engine,v["zone"],v["libraries"]),.false,v["files"],v["platform"],v["libraries"])
          if v["opened"]\==.nil then session~openedBy=v["opened"]
        end
        session~again(key,rest)
      end
      otherwise nop
    end
  end
  return session
::method again                             /* one line of a recipe.  Nothing runs yet */
  use strict arg key,rest
  select case key
    when "break" then self~setBreak(rest,.true)
    when "request" then do; parse var rest a b tid .; self~noteRequest(x2c(a),x2c(b),tid); end
    when "reached" then do
      parse var rest . goal steps outcome ended metered .
      self~asleep(self~sleeping("main"),goal,steps,outcome,ended,metered)
    end
    otherwise do
      parse var rest tid parentId step kind name value goal steps outcome ended metered "x" hexTitle
      fault=.nil
      if kind\=="-" then fault=.BenchFault~new(step,kind,x2c(name~substr(2)),value)
      self~asleep(self~addTimeline(tid,parentId,step,fault,x2c(hexTitle)),goal,steps,outcome,ended,metered~strip)
    end
  end
::method sleeping private
  expose timelines
  use strict arg tid
  return timelines[tid]
::method asleep private
  use strict arg t,goal,steps,outcome,ended,metered
  t~goal=goal; t~brief=.array~of(steps,outcome,ended); t~run~metered=metered

::class BenchTrial public               /* one run of explore; its own message, so that several go at one time */
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-30"
::attribute call get
::attribute run get
::attribute problem get
::method outOfTime
  expose problem
  if problem==.nil then return .false
  return problem==("RATE_LIMITED:" .BenchCarrier~USED_UP)
::method init
  expose call run problem
  use strict arg call,run
  problem=.nil
::method go unguarded
  expose run problem
  use strict arg most
  signal on syntax name failed
  run~extend(most)
  return .true
  failed:
  problem=benchRefusalFrom(condition("O"))~string
  return .false
