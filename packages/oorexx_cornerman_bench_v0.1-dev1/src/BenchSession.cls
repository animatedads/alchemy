/* BenchSession.cls - one program, one engine, and its timelines.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 *
 * Nothing is overwritten.  A fault or a rollback makes a new timeline: a parent, a step, and at most one
 * fault more.  The new timeline is run from the start, compared with its parent up to the fork, and
 * only then given to the caller.  So a session is also a recipe: it can be made again from its text. */
::requires "BenchCore.cls"
::options digits 45

::class BenchTimeline public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::attribute id get
::attribute parent get                     /* "" for main */
::attribute forkStep get
::attribute fault get                      /* its own fault, .nil for main and for a rollback */
::attribute faults get                     /* all that rule it, oldest first */
::attribute title get
::attribute run
::method init
  expose id parent forkStep fault faults title
  use strict arg id,parent,forkStep,fault,faults,title

::class BenchSession public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::attribute id get
::attribute engine get
::attribute source get
::attribute input get
::attribute title get
::attribute breakLines get
::method init
  expose id engine source input title mostSteps timelines order breakLines
  use strict arg id,engine,source,input,title,mostSteps
  timelines=.directory~new; order=.array~new; breakLines=.array~new
  self~addTimeline("main","",0,.nil,"as written")
::method addTimeline private
  expose engine source input mostSteps timelines order
  use strict arg tid,parentId,step,fault,tltitle
  faults=.array~new
  if parentId\=="" then do f over timelines[parentId]~faults
    if f~appliesAt(step) then faults~append(f)
  end
  if fault\==.nil then faults~append(fault)
  t=.BenchTimeline~new(tid,parentId,step,fault,faults,tltitle)
  t~run=engine~newRun(source,input,faults,mostSteps)
  t~run~extend(step)
  if t~run~reached<step then call benchRefuse "INTERNAL","the fork at step" step "was not reached again; it stopped at" t~run~reached
  if parentId\=="" then do
    d=t~run~firstDifference(timelines[parentId]~run,step)
    if d>0 then call benchRefuse "INTERNAL","the engine did not repeat the run: step" d "differs from the parent"
  end
  timelines[tid]=t; order~append(tid)
  return t
::method timeline guarded
  expose timelines
  use strict arg tid
  t=timelines[tid]
  if t==.nil then call benchRefuse "NOT_FOUND","no timeline" tid "in this session"
  return t
::method timelineList guarded
  expose timelines order
  list=.array~new
  do tid over order; list~append(timelines[tid]); end
  return list
::method checkStep private                 /* a step that can be read, recorded if it was not */
  expose mostSteps
  use strict arg t,n
  if n<0 then call benchRefuse "INVALID_ARGUMENT","a step is 0 or more"
  if n>mostSteps then call benchRefuse "RATE_LIMITED","this account runs at most" mostSteps "steps in one timeline"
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
  return self~addTimeline("t"||order~items,tid,step,fault,tltitle)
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
::method summary guarded
  use strict arg t
  s=.directory~new
  s["timeline"]=t~id; s["parent"]=t~parent; s["forkStep"]=t~forkStep; s["title"]=t~title
  s["steps"]=t~run~reached; s["outcome"]=t~run~outcome; s["ended"]=t~run~ended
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
  expose id engine source input title timelines order breakLines
  l=.array~new
  l~append("CORNERMAN-BENCH-RECIPE 1")
  l~append("session" id)
  l~append("engine" engine~id)
  l~append("version" engine~version)
  l~append("title" c2x(title))
  l~append("input" c2x(input))
  l~append("source" c2x(source))
  do b over breakLines; l~append("break" b); end
  do tid over order
    t=timelines[tid]
    kind="-"; name="-"; value="-"
    if t~fault\==.nil then do; kind=t~fault~kind; name=c2x(t~fault~name); value=t~fault~value; end
    if tid=="main" then l~append("reached main" self~goal(t~run))
    else l~append("timeline" tid t~parent t~forkStep kind name value self~goal(t~run) "x"||c2x(t~title))
  end
  l~append("end")
  return l
/* The step to ask for so that the run stands where it stood.  A refused instruction does not count as a
   step, so a run that has ended is asked for one more: only then does it end again.                    */
::method goal private
  use strict arg run
  if run~ended then return run~reached+1
  return run~reached
::method fromRecipe class
  use strict arg lines,engines,mostSteps
  if lines~items=0 then call benchRefuse "INTERNAL","an empty recipe"
  if lines[1]\=="CORNERMAN-BENCH-RECIPE 1" | lines[lines~items]\=="end" then call benchRefuse "INTERNAL","a damaged recipe"
  v=.directory~new; v["title"]=""; v["input"]=""; v["source"]=""; session=.nil
  do l over lines
    parse var l key rest
    select case key
      when "session","engine","version" then v[key]=rest
      when "title","input","source" then v[key]=x2c(rest)
      when "reached","break","timeline" then do
        if session==.nil then do
          engine=engines[v["engine"]]
          if engine==.nil then call benchRefuse "CONFLICT","this session was made with engine" v["engine"]||", which is not here"
          if engine~version\==v["version"] then call benchRefuse "CONFLICT","this session was made with" v["version"]||"; the bench has" engine~version||". Steps may be numbered differently, so it is not opened. Open the program again."
          session=self~new(v["session"],engine,v["source"],v["input"],v["title"],mostSteps)
        end
        session~again(key,rest)
      end
      otherwise nop
    end
  end
  return session
::method again                             /* one line of a recipe */
  use strict arg key,rest
  select case key
    when "break" then self~setBreak(rest,.true)
    when "reached" then self~timeline("main")~run~extend(rest~word(2))
    otherwise do
      parse var rest tid parentId step kind name value reached "x" hexTitle
      fault=.nil
      if kind\=="-" then fault=.BenchFault~new(step,kind,x2c(name),value)
      t=self~addTimeline(tid,parentId,step,fault,x2c(hexTitle))
      t~run~extend(reached~strip)
    end
  end
