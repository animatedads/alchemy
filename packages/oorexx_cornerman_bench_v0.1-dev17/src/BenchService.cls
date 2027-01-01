/* BenchService.cls - the sixteen tools of Cornerman Bench, for one MI.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 *
 * call(request) -> reply, both directories.  The carrier (Queue Fabric) is not here.
 * request: tenant, requestId, tool, arguments, limits (optional).  The Cornerman core names the
 * tenant and its zone; a caller never does.  A write that arrives twice under one requestId runs once,
 * also when the MI was restarted in between.                                                        */
::requires "BenchSession.cls"
::requires "BenchStore.cls"
::requires "BenchQueue.cls"
::requires "BenchLibraries.cls"
::options digits 45

::class BenchTools public                  /* the catalogue: data, not code */
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-24"
/* tool effect ; argument type(text int) least most default(* = must be given) ; ... */
::method lines class
  return .array~of( -
    "engines READ", -
    "sessions READ", -
    "source READ ; session text 1 32 * ; first int 1 1000000 1 ; count int 1 2000 400", -
    "open WRITE ; engine text 1 32 * ; source text 1 262144 * ; input text 0 65536 ; title text 0 120 ; files text 0 262144 ; platform text 0 16 ; libraries text 0 64", -
    "run WRITE ; session text 1 32 * ; timeline text 1 32 main ; from int 0 1000000000 0 ; count int 1 1000000 1000", -
    "step WRITE ; session text 1 32 * ; timeline text 1 32 main ; from int 0 1000000000 * ; count int -100000 100000 1 ; unit text 4 4 step", -
    "breakpoint WRITE ; session text 1 32 * ; line int 1 1000000 * ; action text 3 5 set", -
    "fault WRITE ; session text 1 32 * ; timeline text 1 32 main ; step int 0 1000000000 * ; kind text 1 16 * ; name text 0 64 ; value int 0 340282366920938463463374607431768211455 0 ; title text 0 120", -
    "rollback WRITE ; session text 1 32 * ; timeline text 1 32 main ; step int 0 1000000000 * ; title text 0 120", -
    "explore WRITE ; session text 1 32 * ; timeline text 1 32 main ; name text 0 64 ; first int 1 1000000 1 ; count int 1 50 20", -
    "state READ ; session text 1 32 * ; timeline text 1 32 main ; step int 0 1000000000 *", -
    "memory READ ; session text 1 32 * ; timeline text 1 32 main ; step int 0 1000000000 * ; address text 1 64 * ; count int 1 4096 64", -
    "changes READ ; session text 1 32 * ; timeline text 1 32 main ; first int 0 1000000000 * ; last int 0 1000000000 *", -
    "why READ ; session text 1 32 * ; timeline text 1 32 main ; step int 0 1000000000 * ; target text 1 64 *", -
    "compare READ ; session text 1 32 * ; one text 1 32 main ; two text 1 32 *", -
    "close DESTRUCTIVE ; session text 1 32 *")
/* the fields that a door may give as a number or as yes and no; every other one is text */
::constant YESNO "ended live known found same more outputKnown ok closed repeated takesFiles unnoticed acted"
::constant NUMBERS "step steps line lines first last next number depth leaks parentLeaks calls callStep forkStep firstDifference lineBefore compared event total size bytesIn bytesOut"
::method names class
  list=.array~new
  do l over self~lines; list~append(l~word(1)); end
  return list
::method lineOf class
  use strict arg tool
  do l over self~lines
    if l~word(1)==tool then return l
  end
  return ""
/* arguments as they came -> arguments complete and checked */
::method check class
  use strict arg tool,given
  l=self~lineOf(tool)
  if l=="" then call benchRefuse "NOT_FOUND","no tool" tool
  parse var l head ";" rest
  known=.directory~new; good=.directory~new
  do while rest\==""
    parse var rest spec ";" rest
    parse var spec name type least most default .
    known[name]=.true
    val=given[name]
    if val==.nil then do
      if default=="*" then call benchRefuse "INVALID_ARGUMENT",tool "needs" name
      good[name]=default
      iterate
    end
    if \val~isA(.String) then call benchRefuse "INVALID_ARGUMENT",name "must be" type
    if type=="int" then do
      if \val~datatype("W") | val~length>45 then call benchRefuse "INVALID_ARGUMENT",name "must be a whole number"
      if val<least | val>most then call benchRefuse "INVALID_ARGUMENT",name "must be from" least "to" most
      good[name]=format(val,,0)~strip
    end
    else do
      if val~length<least | val~length>most then call benchRefuse "INVALID_ARGUMENT",name "must have" least "to" most "characters"
      good[name]=val
    end
  end
  do name over given~allIndexes~sort
    if known[name]==.nil then call benchRefuse "INVALID_ARGUMENT",tool "has no argument" name
  end
  return good
::method effectOf class
  use strict arg tool
  return self~lineOf(tool)~word(2)

::class BenchLimits public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-24"
::method defaults class
  d=.directory~new
  d["steps"]=20000                          /* in one timeline */
  d["sessions"]=10                          /* open at one time */
  d["timelines"]=20                         /* in one session */
  d["bytes"]=262144                         /* of one program with its input */
  d["seconds"]=50                           /* for one run at a place; the core waits 60 */
  return d

::class BenchService public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-24"
::method init
  expose engines engineOrder store queue homeZone open answered log
  use strict arg engineList,store,queue,homeZone,log=.nil
  engines=.directory~new; engineOrder=.array~new
  do e over engineList; engines[e~id]=e; engineOrder~append(e); end
  open=.directory~new; answered=.directory~new
::attribute homeZone get                   /* used when a call names no zone */
::attribute store get
/* Not guarded: a long run of one session does not hold up another. */
::method call unguarded
  use strict arg request
  started=.DateTime~new
  reply=.directory~new
  id=self~word(request,"requestId"); tenant=self~word(request,"tenant"); tool=self~word(request,"tool")
  reply["requestId"]=id; reply["steps"]=0; repeat=.false
  mine=.false
  signal on syntax name refused
  if tenant=="" then call benchRefuse "INTERNAL","the call names no tenant"
  if id=="" then call benchRefuse "INVALID_ARGUMENT","the call has no requestId"
  given=request["arguments"]
  if given==.nil then given=.directory~new
  arguments=.BenchTools~check(tool,given)
  writes=(.BenchTools~effectOf(tool)\=="READ")
  if writes then do
    print=tool
    do name over arguments~allIndexes~sort; print=print||"0a"x||name"="c2x(arguments[name]); end
    earlier=self~claim(tenant,id,print)      /* .nil: ours to do.  Otherwise the answer given before */
    if earlier\==.nil then return earlier
    mine=.true
  end
  limits=.BenchLimits~defaults
  if request["limits"]\==.nil then do name over request["limits"]~allIndexes
    limits[name]=request["limits"][name]
  end
  zone=self~word(request,"zone")
  if zone=="" then zone=self~homeZone
  if writes then again=.array~of(id,print)
  else again=.nil
  answer=self~do(tenant,tool,arguments,limits,reply,zone,again)
  signal off syntax
  reply["ok"]=.true; reply["result"]=answer
  if mine then self~settle(tenant,id,reply)
  self~say(tenant,id,tool,"OK",reply["steps"],started)
  return reply
  refused:
  x=benchRefusalFrom(condition("O"))
  reply["ok"]=.false
  e=.directory~new
  e["code"]=x~code; e["plugin"]="bench"; e["detail"]=x~detail; e["requestId"]=id
  e["retryable"]=(wordpos(x~code,"RATE_LIMITED PLUGIN_UNAVAILABLE")>0)
  if x~line>0 then e["line"]=x~line
  if x~code=="INTERNAL" then do               /* the reason goes to the log; the caller gets the request to quote */
    self~say(tenant,id,tool,("INTERNAL" x~where)~strip,reply["steps"],started)
    e["detail"]="the bench failed. Quote request" id||"."
  end
  else self~say(tenant,id,tool,x~code,reply["steps"],started)
  reply["error"]=e
  if mine then self~settle(tenant,id,reply)
  return reply
::method word private unguarded
  use strict arg request,name
  if request[name]==.nil then return ""
  return request[name]~string
/* One requestId, one run.  Guarded: two copies that arrive together are told apart here. */
::method claim private guarded
  expose answered
  use strict arg tenant,id,print
  key=c2x(tenant); now=benchSeconds()
  do k over answered~allIndexes              /* an answer is kept for 15 minutes; "repeated" covers what is older */
    do i=answered[k]~items to 1 by -1
      if answered[k][i][3]\==.nil then if now-answered[k][i][4]>900 then answered[k]~delete(i)
    end
    if answered[k]~items=0 then answered~remove(k)
  end
  if answered[key]==.nil then answered[key]=.array~new
  do a over answered[key]
    if a[1]\==id then iterate
    if a[2]\==print then call benchRefuse "CONFLICT","request" id "was used before for something else"
    if a[3]==.nil then call benchRefuse "CONFLICT","request" id "is still running"
    return a[3]
  end
  answered[key]~append(.array~of(id,print,.nil,now))
  if answered[key]~items>50 then do
    do i=1 to answered[key]~items             /* the oldest that is done goes */
      if answered[key][i][3]\==.nil then do
        answered[key]~delete(i)
        leave
      end
    end
  end
  return .nil
::method settle private guarded
  expose answered
  use strict arg tenant,id,reply
  do a over answered[c2x(tenant)]
    if a[1]==id then do; a[3]=reply; a[4]=benchSeconds(); end
  end
::method say private unguarded             /* never a word of the user's program */
  expose log
  use strict arg tenant,id,tool,how,steps,started
  if log==.nil then return
  log~note("request" id "tenant" tenant "tool" tool how "steps" steps "ms" (.DateTime~new-started)~totalMicroseconds%1000)

::method do private unguarded
  expose engineOrder store queue
  use strict arg tenant,tool,a,limits,reply,zone,again
  select case tool
    when "engines" then return self~engineTable
    when "sessions" then return self~sessionTable(tenant,limits)
    when "open" then return self~openSession(tenant,a,limits,reply,zone,again)
    when "close" then do
      self~sessionOf(tenant,a["session"],limits)
      self~forget(tenant,a["session"])
      store~erase(tenant,a["session"])
      r=.directory~new; r["session"]=a["session"]; r["closed"]=.true
      return r
    end
    otherwise nop
  end
  s=self~sessionOf(tenant,a["session"],limits)
  s~newCall
  if again\==.nil then do                     /* done already, and the MI has forgotten the answer */
    known=s~requestLine(again[1])
    if known\==.nil then do
      if known[2]\==again[2] then call benchRefuse "CONFLICT","request" again[1] "was used before for something else"
      r=s~summary(s~timeline(known[3])); r["session"]=a["session"]; r["repeated"]=.true
      return r
    end
  end
  before=s~work; extra=0
  signal on syntax name counted                /* steps are counted also when the call is refused */
  select case tool
    when "run" then r=s~runOn(a["timeline"],a["from"],a["count"])
    when "step" then do
      if wordpos(a["unit"],"step line")=0 then call benchRefuse "INVALID_ARGUMENT","unit is step or line"
      r=s~move(a["timeline"],a["from"],a["count"],a["unit"])
    end
    when "breakpoint" then do
      if wordpos(a["action"],"set clear")=0 then call benchRefuse "INVALID_ARGUMENT","action is set or clear"
      lines=s~source~makearray("0a"x)~items
      if a["action"]=="set" & a["line"]>lines then call benchRefuse "INVALID_ARGUMENT","line" a["line"] "is past the end; the program has" lines "lines"
      r=.directory~new
      r["lines"]=s~setBreak(a["line"],a["action"]=="set")
    end
    when "fault","rollback" then do
      if s~timelineList~items>=limits["timelines"] then call benchRefuse "RATE_LIMITED","a session has at most" limits["timelines"] "timelines"
      f=.nil; name=a["title"]
      if tool=="fault" then do
        f=.BenchFault~new(a["step"],a["kind"],a["name"],a["value"])
        if name=="" then name=f~string
      end
      else if name=="" then name="rolled back to step" a["step"]
      t=s~fork(a["timeline"],a["step"],f,name)
      s~noteRequest(again[1],again[2],t~id)
      r=s~summary(t)
      if tool=="fault" then if s~neverCalled(t) then do
        r["acted"]=.false
        r["note"]="the program never made" f~name "call number" f~value||": this timeline runs as its parent did. explore lists the calls that are made"
      end
    end
    when "explore" then do
      r=s~explore(a["timeline"],a["name"],a["first"],a["count"],max(1,queue~width(s~zone)))
      extra=r["steps"]
    end
    when "source" then do
      all=s~source~makearray("0a"x); r=.directory~new; code=.array~new; first=a["first"]
      do i=first to min(first+a["count"]-1,all~items); code~append(all[i]~strip("T","0d"x)); end
      r["engine"]=s~engine~id; r["title"]=s~title; r["input"]=s~input; r["files"]=s~files; r["platform"]=s~platform; r["libraries"]=s~libraries; r["first"]=first; r["total"]=all~items
      r["more"]=(first+a["count"]-1<all~items); r["code"]=code; r["lines"]=s~breakLines~allItems~sortWith(.NumericComparator~new)
    end
    when "state" then r=s~stateAt(a["timeline"],a["step"])
    when "memory" then r=s~memoryAt(a["timeline"],a["step"],a["address"],a["count"])
    when "changes" then r=s~changesIn(a["timeline"],a["first"],a["last"])
    when "why" then r=s~whyIs(a["timeline"],a["step"],a["target"])
    when "compare" then r=s~compare(a["one"],a["two"])
  end
  signal off syntax
  reply["steps"]=s~work-before+extra
  if wordpos(tool,"breakpoint fault rollback")>0 | reply["steps"]>0 then store~save(tenant,a["session"],s~recipe)
  r["session"]=a["session"]
  return r
  counted:
  x=benchRefusalFrom(condition("O"))
  reply["steps"]=s~work-before
  raise syntax 98.900 array(x)
::method engineTable private unguarded
  expose engineOrder
  list=.array~new
  do e over engineOrder
    d=.directory~new
    d["engine"]=e~id; d["title"]=e~title; d["version"]=e~version; d["level"]=e~level
    d["faults"]=e~faultKinds~makearray(" "); d["targets"]=e~targets; d["credit"]=e~credit
    d["takesFiles"]=e~takesFiles; d["platforms"]=.array~new; d["libraries"]=.array~new
    do p over e~platforms~makearray(" ")
      x=.directory~new; x["platform"]=p; x["note"]=e~platformNote(p); d["platforms"]~append(x)
    end
    do l over e~offers~space~makearray(" "); d["libraries"]~append(.BenchLibraries~about(l)); end
    if e~caution\=="" then d["caution"]=e~caution
    list~append(d)
  end
  r=.directory~new; r["engines"]=list
  return r
::method sessionTable private unguarded
  expose store
  use strict arg tenant,limits
  list=.array~new
  do sid over store~list(tenant)
    list~append(self~sessionLine(tenant,sid,limits))
  end
  r=.directory~new; r["sessions"]=list
  return r
::method sessionLine private unguarded     /* a session that cannot be opened is listed with the reason */
  use strict arg tenant,sid,limits
  d=.directory~new; d["session"]=sid
  signal on syntax name shut
  s=self~sessionOf(tenant,sid,limits)
  d["engine"]=s~engine~id; d["title"]=s~title; d["timelines"]=.array~new
  do t over s~timelineList; d["timelines"]~append(s~summary(t)); end
  return d
  shut:
  d["problem"]=benchRefusalFrom(condition("O"))~detail
  return d
::method openSession private unguarded
  expose engines store
  use strict arg tenant,a,limits,reply,zone,again
  engine=engines[a["engine"]]
  if engine==.nil then call benchRefuse "INVALID_ARGUMENT","no engine" a["engine"]||"; engines lists them"
  platform=a["platform"]
  if platform=="" then platform=engine~platforms~word(1)
  else if wordpos(platform,engine~platforms)=0 then do
    if engine~platforms=="" then call benchRefuse "INVALID_ARGUMENT",engine~title "has no choice of platform"
    call benchRefuse "INVALID_ARGUMENT",engine~title "runs as one of:" engine~platforms||"; not" platform~word(1)
  end
  libraries=""
  do l over a["libraries"]~translate(" ",",")~space~makearray(" ")~sort
    if wordpos(l,engine~offers)=0 then call benchRefuse "INVALID_ARGUMENT","no library" l "for" engine~title "here; engines lists what there is. A library cannot be brought along"
    if wordpos(l,libraries)=0 then libraries=(libraries l)~strip
  end
  if a["files"]\=="" then do
    if \engine~takesFiles then call benchRefuse "INVALID_ARGUMENT",engine~title "takes no files"
    x=benchFiles(a["files"])                  /* refuses what is not in order */
  end
  if a["source"]~length+a["input"]~length+a["files"]~length>limits["bytes"] then call benchRefuse "RATE_LIMITED","a program with its input and files has at most" limits["bytes"] "bytes for this account"
  do sid over store~list(tenant)              /* opened by this very request, before the MI was restarted? */
    lines=store~load(tenant,sid)
    if lines==.nil then iterate
    if \lines~hasItem("opened" c2x(again[1])) then iterate
    s=self~sessionOf(tenant,sid,limits)
    if s~engine~id\==a["engine"] | s~source\==a["source"] | s~input\==a["input"] | s~title\==a["title"] | s~files\==a["files"] | s~platform\==platform | s~libraries\==libraries then call benchRefuse "CONFLICT","request" again[1] "was used before for something else"
    r=s~stateAt("main",0); r["session"]=sid; r["repeated"]=.true
    return r
  end
  if store~list(tenant)~items>=limits["sessions"] then call benchRefuse "RATE_LIMITED","this account has" limits["sessions"] "sessions open; close one first"
  sid=store~newId(tenant)
  s=.BenchSession~new(sid,engine,a["source"],a["input"],a["title"],limits["steps"],self~carrierWith(engine,zone,limits["seconds"],libraries),.true,a["files"],platform,libraries)
  s~openedBy=again[1]
  r=s~stateAt("main",0)
  self~remember(tenant,sid,s)
  store~save(tenant,sid,s~recipe)
  reply["steps"]=s~work
  r["session"]=sid
  return r
::method carrierWith unguarded
  expose queue
  use strict arg engine,zone,seconds,libraries=""
  return .BenchCarrier~new(queue,engine~kit(libraries),zone,seconds)
::method key private unguarded
  use strict arg tenant,sid
  return c2x(tenant)"."sid
::method remember private guarded
  expose open
  use strict arg tenant,sid,s
  self~keep(tenant,sid,s)
/* Recordings are large, so only the sessions used last stay in memory.  The others come back from their recipe.
   A session that a call works on just now may go too: the call has it, and saves it. */
::constant MOST_OPEN 40
::method keep private
  expose open
  use strict arg tenant,sid,s
  open[self~key(tenant,sid)]=.array~of(s,benchSeconds())
  do while open~items>self~MOST_OPEN
    oldest=""
    do k over open~allIndexes
      if oldest=="" then oldest=k
      else if open[k][2]<open[oldest][2] then oldest=k
    end
    open~remove(oldest)
  end
::method forget guarded                    /* out of memory; the recipe stays */
  expose open
  use strict arg tenant,sid
  open~remove(self~key(tenant,sid))
::method sessionOf private guarded         /* from memory, or made again from its recipe */
  expose open store engines
  use strict arg tenant,sid,limits
  s=open[self~key(tenant,sid)]
  if s\==.nil then do
    open[self~key(tenant,sid)]=.array~of(s[1],benchSeconds())
    return s[1]
  end
  lines=store~load(tenant,sid)
  if lines==.nil then call benchRefuse "NOT_FOUND","no session" sid
  s=.BenchSession~fromRecipe(lines,engines,limits["steps"],.BenchCarriers~new(self,limits["seconds"]))
  self~keep(tenant,sid,s)
  return s
/* ---------- what the core asks of every plugin with a store ---------- */
::method exportTenant unguarded            /* array of (name, text) */
  expose store
  use strict arg tenant
  list=.array~new
  do sid over store~list(tenant)
    list~append(.array~of(sid".recipe",store~load(tenant,sid)~makestring("L","0a"x)||"0a"x))
  end
  return list
::method eraseTenant guarded
  expose open store answered
  use strict arg tenant
  head=c2x(tenant)"."
  do k over open~allIndexes
    if k~left(head~length)==head then open~remove(k)
  end
  answered~remove(c2x(tenant))
  store~eraseTenant(tenant)

::class BenchCarriers public            /* gives a session that comes back its own zone again */
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-24"
::method init
  expose service seconds
  use strict arg service,seconds
::method carrierFor
  expose service seconds
  use strict arg engine,zone,libraries=""
  return service~carrierWith(engine,zone,seconds,libraries)
