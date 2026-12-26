/* UmiRemote.cls -- the MI's side: a µMI that is started somewhere else, used as if it were here.
 * rexxos_umi_starter v0.1-dev1.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 24 Dec 2026.
 *
 *   places=.UmiPlaces~new; places~add("ed209a", "UKEU", carrier)          -- carrier: ask(record, seconds) gives a record or .nil
 *   h=.UmiRemoteHost~new("bench1", places, "UKEU"); h~start
 *   sha=h~load(text); r=h~run(sha, "benchRunC", "r7", 1, 1, request, 60000)
 *
 * UmiRemoteHost has the methods of UmiHost and UmiNativeHost that a job uses: start load run provide collect logs stop gen inv.
 * So a program that had its µMIs beside it needs no change (the Bench's BenchUmiPlace takes it as it is).
 */
::class UmiRemoteHost public
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-25"
::attribute name get
::attribute gen get unguarded
::attribute inv get unguarded
::attribute restarts get unguarded
::attribute zone get
::attribute wait                           /* seconds a run may wait for room at a place */
::method init
  expose name places zone gen inv restarts loaded provision lastOut lastLogs now stopped mark
  use strict arg name, places, zone
  if \umiName(name) | name~length>40 then raise syntax 93.900 array("µMI: the name is not 1 to 40 letters, digits, '.', '_' or '-'")
  gen=0; inv=0; restarts=0; loaded=.directory~new; provision=.nil; lastOut=.directory~new; lastLogs=.directory~new; now=""; stopped=.false; self~wait=60
  .UmiHost~nativeCrypto
  mark=random(0, 999999)~right(6, "0")random(0, 999999)~right(6, "0")        /* two MIs may give the same name and process number */
::method start
  expose gen stopped
  gen+=1; stopped=.false
  return gen
::method alive unguarded
  expose stopped
  return \stopped
::method backend unguarded
  expose places
  return "a µMI started elsewhere:" places~names
::method provide
  expose provision
  use strict arg provision
  return self
::method load
  expose loaded
  use strict arg source
  if source~length=0 then raise syntax 93.900 array("µMI LOAD: a package is never empty")
  sha=umiSha(source); loaded[sha]=source
  return sha
::method run
  expose name places zone gen inv loaded provision lastOut lastLogs now restarts stopped mark
  use strict arg sha, entry, job, step, attempt, args, deadlineMs, keys="", handler=.nil
  lastOut=.directory~new; lastLogs=.directory~new
  if stopped then return .UmiResult~new("STOPPED", "", "the µMI was stopped by its MI", "", gen, inv)
  if \loaded~hasIndex(sha) then return .UmiResult~new("REFUSED", "", "package not loaded in this generation", "", gen, inv)
  inv+=1
  d=.directory~new; d["id"]=name"."mark"."gen"."inv; d["zone"]=zone; d["heap"]=16; d["libraries"]=""; d["slots"]=""
  if provision\==.nil then do
    d["heap"]=max(16, provision~heap); d["slots"]=.UmiWire~packSlots(provision~slotList)
    t=""; do l over provision~libraryList; t=t l["name"] l["sha"]; end; d["libraries"]=t~strip
  end
  d["sha"]=sha; d["source"]=loaded[sha]; d["entry"]=entry; d["job"]=job; d["step"]=step; d["attempt"]=attempt; d["args"]=args; d["deadline"]=deadlineMs; d["wait"]=self~wait; d["ops"]=""
  desk=.nil; if handler\==.nil then do; desk=.UmiMessageDesk~new(d["id"], handler); d["ops"]=handler~umiOps~space; end
  now=d["id"]
  a=places~run(d, zone, self~wait+deadlineMs/1000+90, desk)        /* the place may pass it on; one that dies is known long before */
  now=""
  if stopped then return .UmiResult~new("STOPPED", "", "the µMI was stopped by its MI", "", gen, inv)
  if a~isA(.string) then do; parse var a st why; restarts+=1; gen+=1; return .UmiResult~new(st, "", why, "", gen-1, inv); end
  do s over a["slotlist"]; lastOut[s["name"]]=s["bytes"]; end
  lastLogs["JobOutput"]=a["log"]; lastLogs["JobErrors"]=a["errors"]
  r=.UmiResult~new(a["status"], a["code"], a["msg"], a["output"], gen, inv, a["sha256"], a["ran"]/1000)
  if wordpos(a["status"], "DEADLINE CRASHED STOPPED")>0 then do; restarts+=1; gen+=1; loaded=.directory~new; end    /* as at home: a new generation */
  return r
::method collect
  expose lastOut provision
  use strict arg n
  if provision==.nil then raise syntax 93.900 array("µMI collect: no provision")
  if provision~kindOf(n)\=="OUTPUT" then raise syntax 93.900 array("µMI collect:" umiShort(n, 64) "is not an output slot of the provision")
  if lastOut~hasIndex(n) then return lastOut[n]
  return ""
::method logs unguarded
  expose lastLogs
  d=.directory~new
  do n over .UmiLogRing~names
    r=.directory~new; t=lastLogs[n]; if t==.nil then t=""
    r["text"]=t; r["total"]=t~length; r["lost"]=0; r["torn"]=""; d[n]=r
  end
  return d
::method stop unguarded                   /* also while a run is out: the place is told, and its answer is STOPPED */
  expose stopped now places
  stopped=.true
  if now\=="" then places~stopRun(now)

/* the places a run may go to, each with the zones it serves and the carrier that reaches it, in the order of preference */
::class UmiPlaces public
::constant REST 30                         /* seconds a place is left alone after it gave no answer */
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-25"
::method init
  expose list
  list=.array~new
::method add
  expose list
  use strict arg name, zones, carrier
  p=.directory~new; p["name"]=name; p["zones"]=zones; p["carrier"]=carrier; p["rest"]=.nil; p["has"]=.directory~new; list~append(p)
  return self
::method names unguarded
  expose list
  t=""; do p over list; t=t p["name"]; end
  return t~strip
::method lawful private                   /* the places of a zone; those at rest last, so that a run is never lost to a rest alone */
  expose list
  use strict arg zone
  a=.array~new; late=.array~new
  do p over list
    if wordpos(zone, p["zones"])=0 then iterate
    if p["rest"]\==.nil then if p["rest"]>.DateTime~new then do; late~append(p); iterate; end
    a~append(p)
  end
  do p over late; a~append(p); end
  return a
::method rested private
  use strict arg p, seconds
  if seconds=0 then p["rest"]=.nil; else p["rest"]=.DateTime~new~addSeconds(seconds)
::method hasProgram private
  use strict arg p, sha
  return p["has"]~hasIndex(sha)
::method programAt private
  use strict arg p, sha, there
  if p["has"]~items>200 then p["has"]=.directory~new        /* only a guess of what it has: SEND_PROGRAM puts it right */
  if there then p["has"][sha]=1; else p["has"]~remove(sha)
/* a run at the first place that takes it: a directory (the answer), or "STATUS why".  Unguarded: many runs at a time. */
::method run unguarded
  use strict arg d, zone, seconds, desk=.nil
  places=self~lawful(zone)
  if places~items=0 then return "BUSY no place serves zone" zone
  why=""; lost=0
  do p over places
    /* a run that has already had an answer to a message may have changed something: it is not begun again elsewhere */
    if desk\==.nil then if desk~served>0 then leave
    /* the program goes once to a place that keeps it */
    a=.nil; again=.false
    if self~hasProgram(p, d["sha"]) then do
      short=d~copy; short["source"]=""; a=p["carrier"]~ask(.UmiWire~pack("UMIRUN01", short), seconds, desk)
      if a\==.nil then do; r=.UmiWire~unpack(a); if r~isA(.directory) then again=(r["kind"]=="UMIANS01" & r["status"]=="SEND_PROGRAM"); end
    end
    else again=.true
    if again then do; a=p["carrier"]~ask(.UmiWire~pack("UMIRUN01", d), seconds, desk); self~programAt(p, d["sha"], a\==.nil); end
    if a==.nil then do; self~rested(p, self~REST); lost+=1; t=""; if p["carrier"]~hasMethod("why") then t=p["carrier"]~why; if t\=="" then t=" ("t")"; why=why p["name"]": no answer"t";"; iterate; end
    r=.UmiWire~unpack(a)
    if r~isA(.string) then do; self~rested(p, self~REST); lost+=1; why=why p["name"]": an answer that is none ("r");"; iterate; end
    odd=""
    if r["kind"]\=="UMIANS01" then odd="not an answer"
    else if r["id"]\==d["id"] then odd="the answer of another run"
    else if r["status"]=="OK" & umiSha(r["output"])\==r["sha256"] then odd="the answer is not its SHA-256"
    else if \umiWhole(r["ran"], 0, 999999999) then odd="its time is no number"
    else do; s=.UmiWire~unpackSlots(r["slots"]); if s~isA(.string) then odd=s; else r["slotlist"]=s; end
    if odd\=="" then do; self~rested(p, self~REST); lost+=1; why=why p["name"]":" odd";"; iterate; end
    self~rested(p, 0)
    if wordpos(r["status"], "BUSY NOT_HERE SEND_PROGRAM")>0 then do; why=why p["name"]":" r["status"] r["msg"]";"; iterate; end
    return r
  end
  if lost>0 then return "LOST" why~strip
  return "BUSY" why~strip
::method stopRun unguarded
  expose list
  use strict arg id
  d=.directory~new; d["id"]=id; b=.UmiWire~pack("UMISTO01", d)
  do p over list; ignore=p["carrier"]~ask(b, 10); end
::method can unguarded                    /* what each place says of itself: an array of directories, with "name" */
  expose list
  a=.array~new
  do p over list
    d=.directory~new; d["id"]="can"; b=p["carrier"]~ask(.UmiWire~pack("UMIASK01", d), 10)
    if b==.nil then iterate
    r=.UmiWire~unpack(b); if r~isA(.string) then iterate
    if r["kind"]=="UMICAN01" then do; r["name"]=p["name"]; a~append(r); end
  end
  return a

::method close
  expose list
  do p over list; if p["carrier"]~hasMethod("close") then p["carrier"]~close; end

/* a starter in the same process: for tests, and for an MU whose own program asks */
::class UmiCarrierHere public
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-25"
::method init
  expose starter caller
  use strict arg starter, caller
::method ask unguarded
  expose starter caller
  use strict arg record, seconds, desk=.nil
  return starter~ask(record, caller, desk)

/* the MI's end of the messages of one run: a record in, a record out; the operation must be one that was offered */
::class UmiMessageDesk public
::attribute served get unguarded
::method init
  expose id handler served
  use strict arg id, handler
  served=0
::method call
  expose id handler served
  use strict arg record
  d=.directory~new; d["id"]=id; d["status"]="ERROR"; d["data"]="the message is none"
  r=.UmiWire~unpack(record)
  if r~isA(.directory) then if r["kind"]=="UMIMSG01" & r["id"]==id then do
    if wordpos(r["op"], handler~umiOps)=0 | r["op"]~words\=1 then d["data"]="service operation" umiShort(r["op"], 64) "is not offered"
    else do
      served+=1; signal on syntax
      d["data"]=handler~umiService(r["op"], r["data"])~string; d["status"]="OK"
      signal off syntax
    end
  end
  return .UmiWire~pack("UMIREP01", d)
syntax:
  co=condition("O"); d["data"]=umiShort(co["CODE"] co["MESSAGE"]~string, 200)
  return .UmiWire~pack("UMIREP01", d)

::requires "UmiWire.cls"
::requires "UmiHost.cls"
::requires "UmiProvision.cls"
