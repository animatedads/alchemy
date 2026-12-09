/* GridEmulator.cls -- rexxos_grid_emulator v0.1-dev2: a grid of MU emulators, each with MI emulators, in one
   ooRexx process.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.

   Everything is addressed by service (J1.P1.LIVE, J1.P1.SPARE, JOB.J1).  An MI is told its name, MU, incarnation,
   location and zone; never an address.  The Grid stands for XTP: it resolves services, carries frames between MUs
   over upstream links (store-and-forward: a cut link holds frames until it heals), and enforces residency.

   Classes:  Grid (upstream network, service table, heartbeat tables, control commands, control sockets)
             MiEmulator (one MI: hosts RTO2 replicas of job parts; places submitted jobs; promotes and re-spares)
             GridLog (logging through oorexx_logging v0.7: one event per line, time, unit, zone, text)
   Job parts are RTO2 replicas (ClusterPart on alchemy_rto_core dev6): the live mirrors every step to its backup
   as a sealed, epoch-fenced envelope; the backup holds state and runs nothing. */

::requires "ClusterPart.cls"
::requires "AlchemyRTO.cls"
::requires "crypto.cls"
::requires "CryptoForeignRuntimeProvider.cls"
::requires "RuntimeImplementationReference.cls"
::requires "LoggingCore.cls"
::requires "socket.cls"

/* Foreign Runtime crypto for the process (standing rule 2); the provider that answered a probe digest */
::routine gridInstallCrypto public
  broker=.RuntimeImplementationBroker~new
  signal on syntax name noProvider
  ignore=.CryptoForeignRuntimeInstaller~install(, broker)
  ignore=.CryptoHash~hashString("grid-emulator provider probe", "SHA512")
  e=broker~lastEvidence
  if e==.nil then return "ooRexx (pure)"
  return e~providerId
noProvider:
  return "ooRexx (pure: Foreign Runtime not installed)"

::class GridEvent public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-09"
::attribute line get
::method init
  expose line
  use strict arg line
::method string
  expose line
  return line
::method makeString
  expose line
  return line

::class GridLineTarget public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-09"
::attribute name get
::method init
  expose name sink
  use strict arg name, sink
::method scope
  return "INTERNAL"
::method accept
  expose sink
  use strict arg event
  sink~write(event~payload~string)
  return .true

/* the grid's log: oorexx_logging v0.7 (LogService, LogRule, a line target) to the console, a file and a ring */
::class GridLog public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-09"
::method init
  expose log ring file quiet
  use strict arg file, quiet=0
  ring=.array~new
  service=.LogService~new("grid")
  service~addTarget(.GridLineTarget~new("lines", self))
  rule=.LogRule~new("grid-run", "grid", "GridLog", "RUN", .Log~INTERNAL, .Log~INTERNAL, .Log~DEBUG, .nil, .array~of("lines"), .array~new)
  service~addRule(rule)
  log=service~loggerFor(self, "RUN", .array~new, "INTERNAL")
::method event
  expose log
  use strict arg who, zone, text
  line=time("L")~left(12) (who"        ")~left(9) (zone"  ")~left(3) text
  log~log(log~send("INFO"), .GridEvent~new(line))
::method write
  expose ring file quiet
  use strict arg line
  ring~append(line)
  if \quiet then say line
  if file\=="" then do; call lineout file, date("S") line; call lineout file; end
::method lines
  expose ring
  return ring~copy

::class Grid public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-09"
::attribute log get
::attribute provider get
::attribute running get
::attribute refused get
::attribute sealKey get
::method init
  expose log mus mis muOf sites svc links boxes seen remote frozen alive running refused provider held incarn sealKey
  use strict arg logFile, provider, quiet=0
  sealKey=.CryptoHash~hashString("alchemy.rto2.seal/1:grid-emulator:"random()date("S")time("L"), "SHA512")~lower
  log=.GridLog~new(logFile, quiet)
  mus=.directory~new; mis=.directory~new; muOf=.directory~new; sites=.directory~new; svc=.directory~new
  links=.directory~new; boxes=.directory~new; seen=.directory~new; remote=.directory~new; frozen=.directory~new
  alive=.directory~new; held=.directory~new; incarn=.directory~new; running=1; refused=0
::method say unguarded
  expose log
  use arg who, zone, text
  log~event(who, zone, text)
::method addMu
  expose mus sites remote
  use strict arg name, site
  mus[name]=site; remote[name]=.directory~new
  self~say(name, self~zoneOfSite(site), "MU up at" site)
::method zoneOfSite
  use strict arg site
  return site~upper~left(2)
::method addMi          /* create (or re-create, for REVIVE) an MI in an MU; it takes the MU's location */
  expose mus mis muOf sites boxes alive frozen incarn provider
  use strict arg name, mu
  if \mus~hasIndex(mu) then raise syntax 93.900 array("no MU" mu)
  if incarn~hasIndex(name) then incarn[name]+=1; else incarn[name]=1
  muOf[name]=mu; sites[name]=mus[mu]; boxes[name]=.queue~new; alive[name]=1; frozen~remove(name)
  mi=.MiEmulator~new(name, mu, mus[mu], incarn[name], self)
  mis[name]=mi
  return mi
::method addClient     /* a submitter: a mailbox at an MU */
  expose muOf sites boxes alive mus
  use strict arg name, mu
  muOf[name]=mu; sites[name]=mus[mu]; boxes[name]=.queue~new; alive[name]=1
::method muAt          /* the MU at a location, else one in the same zone, else any */
  expose mus
  use strict arg loc
  do m over mus~allIndexes~sort; if mus[m]==loc then return m; end
  do m over mus~allIndexes~sort; if self~zoneOfSite(mus[m])==self~zoneOfSite(loc) then return m; end
  return mus~allIndexes~sort[1]
::method link
  expose links
  use strict arg a, z
  do k over .array~of(a"|"z, z"|"a)
    l=.directory~new; l["cut"]=0; l["delay"]=0; l["drop"]=0; l["q"]=.array~new; links[k]=l
  end
::method zone
  expose sites
  use strict arg name
  if \sites~hasIndex(name) then return "??"
  return self~zoneOfSite(sites[name])
::method site
  expose sites
  use strict arg name
  return sites[name]
::method muOf
  expose muOf
  use strict arg name
  return muOf[name]
::method incarnation
  expose incarn
  use strict arg name
  return incarn[name]
::method lawful
  use strict arg label, name
  if label=="ANY" then return .true
  if label=="UK-RESIDENT" then return self~zone(name)=="UK"
  return .false
::method publish
  expose svc
  use strict arg service, name
  svc[service~upper]=name
::method resolve
  expose svc
  use strict arg service
  n=svc[service~upper]; if n==.nil then return service~upper
  return n
::method mis
  expose mis
  return mis~allIndexes~sort
::method isUp
  expose alive frozen running
  use strict arg name
  return running & alive[name]==1 & \frozen~hasIndex(name)
::method isFrozen
  expose frozen
  use strict arg name
  return frozen~hasIndex(name)
::method isAlive
  expose alive running
  use strict arg name
  return running & alive[name]==1
/* send: residency first, then the same MU's queue or the upstream link between the two MUs */
::method send
  expose svc alive muOf links refused
  use strict arg from, to, m
  dest=self~resolve(to)
  if alive[dest]\==1 then return 0
  if m~hasIndex("label") then if \self~lawful(m["label"], dest) then do
    refused+=1
    self~say(self~muOf(from), self~zone(from), "REFUSED" m["type"] m["part"] m["label"] "from" from "to" dest "("self~site(dest)", zone" self~zone(dest)"): residency")
    return 0
  end
  m["from"]=from; m["to"]=dest
  a=muOf[from]; z=muOf[dest]
  if a==z then return self~deliver(dest, m)
  l=links[a"|"z]
  if l==.nil then do; self~say(a, "", "NO LINK" a "->" z "for" m["type"] m["part"]); return 0; end
  numeric digits 24
  m["due"]=time("F")+l["delay"]*1000
  l["q"]~append(m)
  return 1
::method deliver private
  expose boxes held
  use strict arg dest, m
  if m~hasIndex("label") then do
    what=m["part"]; if what==.nil | what=="" then what=m["job"]
    if what==.nil then what=m["type"]
    if \held~hasIndex(dest) then held[dest]=.directory~new
    held[dest][what]=m["label"]
  end
  boxes[dest]~queue(m)
  return 1
::method recv
  expose boxes
  use strict arg name
  q=boxes[name]; if q==.nil then return .nil
  return q~pull
/* the upstream: deliver due frames on links that are up; carry heartbeat tables across them */
::method tick
  expose links remote seen muOf running boxes
  numeric digits 24
  now=time("F")
  do k over links~allIndexes
    l=links[k]
    if l["cut"] then iterate
    keep=.array~new; held=0           /* frames stay in order, as on a Queue Fabric channel */
    do m over l["q"]
      if held | m["due"]>now then do; keep~append(m); held=1; iterate; end
      if l["drop"]>0 & random(1, 100)<=l["drop"] then do
        m["due"]=now+1000000; keep~append(m); held=1
        parse var k a "|" z
        self~say(a, "", "DROP" m["type"] m["part"] "on" a"->"z "(lost, resent in 1s)")
        iterate
      end
      ignore=self~deliver(m["to"], m)
    end
    l["q"]=keep
    parse var k a "|" z
    do mi over seen~allIndexes
      if muOf[mi]==a then remote[z][mi]=seen[mi]
    end
  end
::method beat
  expose seen
  use strict arg name
  numeric digits 24
  seen[name]=time("F")
/* seconds since `name` was last seen by the observer's MU (its own MIs directly, others through the upstream) */
::method age
  expose seen remote muOf
  use strict arg observer, name
  numeric digits 24
  mu=muOf[observer]
  if muOf[name]==mu then t=seen[name]; else t=remote[mu][name]
  if t==.nil then return 0
  return (time("F")-t)/1000000
/* everything an MI was ever given that carried a residency label: part -> label */
::method held
  expose held
  use strict arg name
  if \held~hasIndex(name) then return .directory~new
  return held[name]~copy
::method stop
  expose running
  running=0
/* control commands: the scenario and the MU control sockets use the same ones */
::method command
  expose alive frozen links mis muOf
  use strict arg who, line
  parse upper var line verb a z n .
  select
    when verb=="STATUS" then return self~status
    when verb=="LOG" then do
      all=self~log~lines; if \datatype(a, "W") then a=20
      out=""; do i=max(1, all~items-a+1) to all~items; out=out||all[i]"0a"x; end
      return out
    end
    when verb=="KILL" then do
      if alive[a]\==1 then return "ERR" a "is not up"
      alive[a]=0; self~say(muOf[a], self~zone(a), "KILL" a "(by" who"): process gone, no warning")
      return "OK KILL" a
    end
    when verb=="PROBE" then do     /* try to put a labelled item on an MI: the hub must refuse it if unlawful */
      m=.directory~new; m["type"]="STORE-PROBE"; m["part"]="PROBE"; m["label"]=a
      self~addClient("PROBE", muOf[z])
      if self~send("PROBE", z, m) then do; self~say(muOf[z], self~zone(z), "PROBE" a "on" z "delivered"); return "OK PROBE delivered"; end
      return "OK PROBE refused"
    end
    when verb=="FREEZE" then do; frozen[a]=1; self~say(muOf[a], self~zone(a), "FREEZE" a "(by" who"): stopped, holding its state"); return "OK FREEZE" a; end
    when verb=="THAW" then do; frozen~remove(a); self~say(muOf[a], self~zone(a), "THAW" a "(by" who"): running again with the state it had"); return "OK THAW" a; end
    when verb=="REVIVE" then do
      if alive[a]==1 then return "ERR" a "is up"
      mi=self~addMi(a, muOf[a]); mi~start
      self~say(muOf[a], self~zone(a), "REVIVE" a "(by" who"): a new incarnation" self~incarnation(a)", empty")
      return "OK REVIVE" a "incarnation" self~incarnation(a)
    end
    when wordpos(verb, "CUT HEAL DELAY DROP")>0 then do
      if \links~hasIndex(a"|"z) then return "ERR no link" a z
      do k over .array~of(a"|"z, z"|"a)
        l=links[k]
        select
          when verb=="CUT" then l["cut"]=1
          when verb=="HEAL" then do; l["cut"]=0; l["delay"]=0; l["drop"]=0; end
          when verb=="DELAY" then l["delay"]=n+0
          when verb=="DROP" then l["drop"]=n+0
        end
      end
      self~say(a, "", verb a "<->" z n "(by" who")")
      return "OK" verb a z n
    end
    otherwise return "ERR commands: STATUS LOG [n] KILL FREEZE THAW REVIVE mi | PROBE label mi | CUT HEAL a b | DELAY a b ms | DROP a b pct"
  end
::method status
  expose mis muOf links alive frozen
  out=""
  do n over mis~allIndexes~sort
    state="up"; if alive[n]\==1 then state="down"; else if frozen~hasIndex(n) then state="frozen"
    out=out||n "mu="muOf[n] "site="self~site(n) "zone="self~zone(n) "incarnation="self~incarnation(n) "state="state mis[n]~summary"0a"x
  end
  do k over links~allIndexes~sort
    parse var k a "|" z; if a>z then iterate
    l=links[k]; out=out||"LINK" a z "cut="l["cut"] "delay_ms="l["delay"] "drop_pct="l["drop"] "queued="l["q"]~items"0a"x
  end
  return out
/* an MU's control socket, readable from outside: one command per line, a text answer, then the connection closes */
::method serve unguarded
  use strict arg mu, port
  reply
  s=.Socket~new("AF_INET", "SOCK_STREAM", 0)
  ignore=s~setOption("SO_REUSEADDR", 1)
  if s~bind(.InetAddress~new("127.0.0.1", port))<0 then do; self~say(mu, "", "CONTROL could not bind port" port); return; end
  ignore=s~listen(8)
  self~say(mu, "", "CONTROL socket listening (try: rexx gridctl.rex" port "STATUS)")
  do while self~running
    r=.array~of(s); w=.array~new; e=.array~new
    if s~select(r, w, e, 0.5)<1 then iterate
    c=s~accept; if c==.nil then iterate
    buf=""
    do 50
      d=c~recv(4096); if d==.nil | d=="" then leave
      buf=buf||d; if pos("0a"x, buf)>0 then leave
    end
    do line over buf~makeArray("0a"x)
      line=line~strip("B", "0d"x" "); if line=="" then iterate
      ans=self~command(mu":control", line)
      ignore=c~send(ans"0a"x)
    end
    ignore=c~close
  end
  ignore=s~close
::method ticker unguarded
  reply
  do while self~running
    self~tick
    call SysSleep 0.1
  end

::class MiEmulator public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-09"
::attribute name get
::method init
  expose name mu loc incarnation grid parts dead failedEarly
  use strict arg name, mu, loc, incarnation, grid
  parts=.directory~new; dead=.directory~new; failedEarly=.directory~new
::method summary unguarded
  expose parts
  out=""
  do p over parts~allIndexes~sort
    r=parts[p]; role="backup"; if r["live"] then role="RUNNING"
    if r["down"]==1 then role="stood-down"
    if r["failed"]==1 then role="failed"
    out=out p"="role"@"r["app"]~cIdx"/e"r["app"]~activationEpoch
  end
  return out~strip
::method log
  expose name grid
  use arg text
  grid~say(name, grid~zone(name), text)
::method start        /* reply: the caller carries on; this MI runs on its own thread */
  expose name mu loc incarnation grid parts sealer
  reply
  signal on syntax name miError          /* dev2: a thread never dies silently */
  numeric digits 18   /* dev2: time("T") has 10 digits; at the default 9 a second's tick compared equal, so beat ran about every 10 s */
  sealer=.AlchemyRTOHmacSealer~new("grid-emulator", grid~sealKey)
  self~log("ALIVE at" loc "in" mu", incarnation" incarnation", service address MI."name", crypto" grid~provider)
  last=0
  do while grid~isAlive(name)
    if grid~isFrozen(name) then do; call SysSleep 0.1; iterate; end
    grid~beat(name)
    do forever; m=grid~recv(name); if m==.nil then leave; self~handle(m); end
    do p over parts~allIndexes
      r=parts[p]; if r["live"] & r["down"]\==1 & r["wait"]=="" & \r["app"]~finished then self~step(p, r)
    end
    if time("T")>last then do; last=time("T"); self~beat; end
    call SysSleep 0.1
  end
  return
miError:
  self~log("MI ERROR" self~conditionText(condition("O"))", this MI's thread has stopped")
  return
/* "code: message" from a syntax condition object, at most 100 characters, one line */
::method conditionText
  use strict arg c
  msg=c["MESSAGE"]; if msg==.nil then msg=c["ERRORTEXT"]; if msg==.nil then msg=""
  msg=msg~strip~strip("T", ".")
  return (c["CODE"]":" msg~changestr("0a"x, " ")~changestr("0d"x, " "))~left(100)~strip("T")
/* dev2: a job raised in this MI.  The part stops here, the MI carries on beating, so nothing is promoted;
   the backup is told to stand down, and the client is told when this MI held the live role. */
::method jobFailed
  expose parts
  use strict arg p, where, c, job, label, live
  self~log("JOB ERROR" p where self~conditionText(c))
  if parts~hasIndex(p) then do; r=parts[p]; r["failed"]=1; r["down"]=1; end
  if \live then return
  x=.directory~new; x["label"]=label
  ignore=self~tell(p".SPARE", "FAILED", p, x)
  x["error"]=p where self~conditionText(c); x["seq"]=0; x["done"]=0; x["acc"]=""
  if parts~hasIndex(p) then do; x["seq"]=parts[p]["app"]~cIdx; x["epoch"]=parts[p]["app"]~activationEpoch; end
  ignore=self~tell("JOB."job, "OUT", p, x)
::method tell        /* every message about a part carries the part's residency label */
  expose name grid parts
  use strict arg to, type, p, extra=.nil
  m=.directory~new; m["type"]=type; m["part"]=p; if parts~hasIndex(p) then m["label"]=parts[p]["label"]
  if extra~isA(.directory) then do k over extra~allIndexes; m[k]=extra[k]; end
  return grid~send(name, to, m)
/* no shell in an MI: a job class with an ADDRESS instruction or a bare command clause is refused, by line */
::method shellClause
  use strict arg src
  n=0
  do l over src~makeArray("0a"x)
    n+=1; t=l~strip~translate
    if t~left(8)=="ADDRESS " | t=="ADDRESS" | t~left(1)=="'" | t~left(1)=='"' then return n":" l~strip~left(60)
  end
  return ""
::method handle
  expose name mu loc incarnation grid parts sealer failedEarly
  use arg m
  t=m["type"]; p=m["part"]; if p==.nil then p=""; r=parts[p]
  if m~hasIndex("label") then if \grid~lawful(m["label"], name) then do; self~log("REFUSED" t p m["label"]": not lawful in zone" grid~zone(name)); return; end
  select
    when t=="SUBMIT" then self~place(m)
    when t=="HOST" then do
      bad=self~shellClause(m["src"])
      if bad\=="" then do; self~log("NO-SHELL refused" m["className"] "for" p "line" bad); return; end
      signal on syntax name hostError
      cls=.Package~new(m["className"], m["src"]~makeArray("0a"x))~findClass(m["className"])
      if cls==.nil then raise syntax 93.900 array("class" m["className"] "is not in the job's source")
      job=cls~new(m["data"], m["rows"])
      if job~hasMethod("CONTEXT=") then job~context=self~context
      app=.ClusterPart~new(p, name, m["role"], 1, job~steps, job); ignore=app~negotiateRole(m["role"], m["epoch"])
      signal off syntax
      r=m~copy; r["app"]=app; r["live"]=(m["role"]=="ACTIVE"); r["wait"]=""; r["spare"]=r["live"]; r["down"]=0; parts[p]=r
      if r["live"] then self~log("RUNNING" p m["label"] "("job~steps "steps), backup" m["peer"])
      else self~log("BACKUP " p m["label"] "for" m["peer"]" at epoch" m["epoch"]", holding state, running nothing")
      if \r["live"] & failedEarly~hasIndex(p) then do      /* FAILED came first: stand down now */
        r["down"]=1; r["failed"]=1; self~log("FAILED" p "on" failedEarly[p]": backup stands down, nothing to take over")
        failedEarly~remove(p)
      end
    end
    when r==.nil then if t=="FAILED" then failedEarly[p]=m["from"]   /* dev2: held until the part is hosted */
    when t=="DELTA" | t=="BASELINE" then do
      signal on syntax name refused
      env=.AlchemyRTOEnvelope~fromWire(m["env"])
      if r["app"]~applyReplayEnvelope(env, t=="BASELINE", sealer) then do
        ackType="ACK"; if t=="BASELINE" then ackType="BASELINE_ACK"
        ack=.directory~new; ack["seq"]=env~sequence; ignore=self~tell(p".LIVE", ackType, p, ack)
        if t=="BASELINE" then self~log("<- BASELINE" p "from" m["from"]", state at step" r["app"]~cIdx", backup is up")
      end
    end
    when t=="ACK" then if r["live"] & r["down"]\==1 & r["wait"]==m["seq"] then do
      r["wait"]=""
      if \r["app"]~commitMirrored(r["state"], m["seq"]) then do; self~log("COMMIT REFUSED" p "step" m["seq"]); return; end
      c=.directory~new; c["seq"]=m["seq"]; c["epoch"]=r["app"]~activationEpoch; ignore=self~tell(p".SPARE", "COMMIT", p, c)
      self~out(p, r)
      if m["seq"]//25=0 then self~log(p "step" m["seq"] "committed, mirrored to" m["from"])
    end
    when t=="COMMIT" then if \r["app"]~acceptReplayCommitAt(m["seq"], m["epoch"]) then self~log("REFUSED COMMIT" p "step" m["seq"] "epoch" m["epoch"]": FENCED or out of order")
    when t=="BASELINE_ACK" then if r["wait"]=="B" then do; r["wait"]=""; r["spare"]=1; self~log("PAIRED" p "with backup" m["from"]); end
    when t=="FAILED" then if \r["live"] & r["down"]\==1 then do   /* dev2: the live's job raised; never promote it */
      r["down"]=1; r["failed"]=1; self~log("FAILED" p "on" m["from"]": backup stands down, nothing to take over")
    end
    otherwise nop
  end
  return
refused:
  self~log("REFUSED" t p "from" m["from"] "epoch" m["epoch"]":" (condition("O")["ADDITIONAL"]~makeString)~left(100))
  return
hostError:
  self~jobFailed(p, "HOST", condition("O"), m["job"], m["label"], m["role"]=="ACTIVE")
  return
::method context unguarded /* what a job may know about where it runs: names, never addresses or paths */
  expose name mu loc incarnation grid
  c=.directory~new; c["mi"]=name; c["mu"]=mu; c["incarnation"]=incarnation; c["location"]=loc
  c["zone"]=grid~zone(name); c["service"]="MI."name
  return c
::method place        /* the placement decision, made in the MI that took the submission */
  expose name grid
  use arg m
  lines=m["data"]~makeArray("0a"x); n=m["parts"]; per=(lines~items+n-1)%n
  near=self~nearest(m["loc"], m["label"]); used=.array~new
  if near~items=0 then do; self~log("PLACE refused" m["job"] m["label"]": no lawful MI is up"); return; end
  do i=1 to n
    p=m["job"]".P"i; live=near[(i-1)//near~items+1]; used~append(live)
    spare=self~pickSpare(m["label"], live, used); used~append(spare)
    d=.mutablebuffer~new; do k=(i-1)*per+1 to min(i*per, lines~items); d~append(lines[k]"0a"x); end
    grid~publish(p".LIVE", live); grid~publish(p".SPARE", spare)
    h=m~copy; h["data"]=d~string; h["epoch"]=1; h["type"]="HOST"; h["part"]=p
    h["role"]="REPLAY"; h["peer"]=live; if spare\=="" then ignore=grid~send(name, spare, h~copy)
    h["role"]="ACTIVE"; h["peer"]=spare; ignore=grid~send(name, live, h~copy)
    self~log("PLACE" p m["label"] "live" live "("grid~site(live)")" "backup" spare "("grid~site(spare)")")
  end
  ack=.directory~new; ack["type"]="PLACED"; ack["parts"]=n; ignore=grid~send(name, "JOB."m["job"], ack)
::method nearest      /* lawful MIs this MI sees up, nearest the location first: same site, same zone, the rest */
  expose name grid dead
  use arg loc, label
  out=.array~new
  do pass=1 to 3
    do u over grid~mis
      if out~hasItem(u) | dead~hasIndex(u) | \grid~lawful(label, u) | \grid~isAlive(u) then iterate
      if u\==name & grid~age(name, u)>=5 then iterate
      if pass=1 & grid~site(u)\==loc then iterate
      if pass=2 & grid~zone(u)\==grid~zoneOfSite(loc) then iterate
      out~append(u)
    end
  end
  return out
::method pickSpare    /* lawful, seen up, not the live; another site first; one not already used if possible */
  expose grid
  use arg label, live, used
  do pass=1 to 3
    do u over self~nearest(grid~site(live), label)
      if u==live | (pass<3 & used~hasItem(u)) | (pass=1 & grid~site(u)==grid~site(live)) then iterate
      return u
    end
  end
  return ""
::method step
  expose name grid sealer
  use arg p, r
  app=r["app"]
  signal on syntax name stepError        /* dev2: the job's compute runs here */
  state=app~proposeNext
  signal off syntax
  if \r["spare"] then do; ignore=app~commitLocal(state); self~out(p, r); return; end
  seq=app~committedSequence+1; env=.AlchemyRTO~captureReplay(app, state, seq, app~committedSequence, sealer)
  d=.directory~new; d["env"]=env~toWire; d["seq"]=seq; d["epoch"]=app~activationEpoch
  r["state"]=state; r["wait"]=seq
  if \self~tell(p".SPARE", "DELTA", p, d) then r["wait"]=""
  return
stepError:
  self~jobFailed(p, "step" app~cIdx+1, condition("O"), r["job"], r["label"], .true)
  return
::method out
  use arg p, r
  app=r["app"]; d=.directory~new; d["seq"]=app~cIdx; d["acc"]=app~cAcc; d["done"]=app~finished; d["epoch"]=app~activationEpoch
  ignore=self~tell("JOB."r["job"], "OUT", p, d)
  if app~finished then self~log("FINISHED" p "at step" app~cIdx)
::method beat         /* heartbeats as this MI's MU sees them: an MI not seen for 5 seconds is down */
  expose name grid dead parts
  do p over parts~allIndexes       /* a deposed live: the service has moved on, so it stands down */
    r=parts[p]
    if r["live"] & r["down"]\==1 & grid~resolve(p".LIVE")\==name then do
      r["down"]=1; r["live"]=0
      self~log("STALE:" p "is now live on" grid~resolve(p".LIVE")"; this MI stands down at epoch" r["app"]~activationEpoch)
    end
  end
  do u over grid~mis
    if u==name then iterate
    age=grid~age(name, u)
    if age<5 then do; if dead~hasIndex(u) then do; dead~remove(u); self~log("SEES" u "again"); end; iterate; end
    if dead~hasIndex(u) then iterate
    dead[u]=1; self~log("NO HEARTBEAT from" u "for" format(age,,1)"s: down")
    do p over parts~allIndexes
      r=parts[p]; if r["peer"]\==u | r["down"]==1 then iterate
      if \r["live"] then do
        if grid~resolve(p".LIVE")\==u then iterate
        e=r["app"]~activationEpoch+1
        if \r["app"]~promote(e) then iterate
        r["live"]=1; r["wait"]=""; grid~publish(p".LIVE", name)
        self~log("PROMOTED: now RUNNING" p "at epoch" e "from committed step" r["app"]~cIdx)
      end
      else self~log(p "lost its backup" u)
      r["spare"]=0; r["wait"]=""; self~respare(p, r)
    end
  end
::method respare      /* a new backup: placement picks it; the live sends it the data, the class and its state */
  expose name grid sealer
  use arg p, r
  spare=self~pickSpare(r["label"], name, .array~of(name))
  if spare=="" then do; self~log("NO LAWFUL BACKUP for" p r["label"]": running alone until one is up"); return; end
  r["peer"]=spare; grid~publish(p".SPARE", spare); app=r["app"]
  h=r~copy; do k over .array~of("app", "live", "wait", "spare", "state", "down", "due", "to", "from"); h~remove(k); end
  h["type"]="HOST"; h["role"]="REPLAY"; h["peer"]=name; h["epoch"]=app~activationEpoch
  ignore=grid~send(name, spare, h)
  env=.AlchemyRTO~captureReplay(app, app~rtoExportState, app~committedSequence, app~committedSequence, sealer)
  d=.directory~new; d["env"]=env~toWire; d["epoch"]=app~activationEpoch; r["wait"]="B"
  ignore=self~tell(p".SPARE", "BASELINE", p, d)
  self~log("NEW BACKUP for" p "on" spare "("grid~site(spare)"), baseline sent at step" app~cIdx)
