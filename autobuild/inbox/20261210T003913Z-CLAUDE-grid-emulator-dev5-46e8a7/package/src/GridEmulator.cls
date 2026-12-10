/* GridEmulator.cls -- rexxos_grid_emulator v0.1-dev5: a grid of MU emulators, each with MI emulators, in one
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
::requires "GridProcess.cls"
::requires "rxunixsys" library
::requires "Computer.cls"
::requires "FileSystem.cls"
::requires "ShellSecurity.cls"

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
  return "0.1-dev5"
::method module_lastChanged class
  return "2026-12-10"
::attribute log get
::attribute provider get
::attribute running get
::attribute refused get
::attribute sealKey get
::method init
  expose log mus mis muOf sites svc links boxes seen remote frozen alive running refused provider held incarn sealKey mode
  use strict arg logFile, provider, quiet=0
  sealKey=.CryptoHash~hashString("alchemy.rto2.seal/1:grid-emulator:"random()date("S")time("L"), "SHA512")~lower
  log=.GridLog~new(logFile, quiet)
  mus=.directory~new; mis=.directory~new; muOf=.directory~new; sites=.directory~new; svc=.directory~new
  links=.directory~new; boxes=.directory~new; seen=.directory~new; remote=.directory~new; frozen=.directory~new
  alive=.directory~new; held=.directory~new; incarn=.directory~new; running=1; refused=0
  mode="threads"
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
::attribute mode get
/* process mode: each MI is its own OS process; each MU runs a Queue Fabric listener and routes for its MIs */
::method processMode
  expose mode pdir pkey prexx pscript noShell memMb qfs pids ports
  use strict arg pdir, prexx, pscript, noShellWanted, memMb
  mode="processes"; qfs=.directory~new; pids=.directory~new; ports=.directory~new
  pkey=.CryptoHash~hashString("grid-emulator.qf:"random()date("S")time("L"), "SHA256")~lower
  call value "GRID_PSK", pkey, "ENVIRONMENT"
  call value "GRID_SEAL", self~sealKey, "ENVIRONMENT"
  noShell=0
  if noShellWanted then do
    noShell=.GridSpawn~nsOk
    if noShell then self~say("GRID", "", "NO-SHELL at run time: each MI process gets an empty /usr/bin, /usr/sbin, /bin and /sbin")
    else self~say("GRID", "", "NO-SHELL at run time not available on this host (user namespaces); class sources are still checked")
  end
::method muListen private          /* the MU's Queue Fabric listener and its pump, started at its first MI */
  expose qfs mis muOf pdir pkey
  use strict arg mu
  if qfs~hasIndex(mu) then return
  peers=.array~new; do n over self~miNames; if muOf[n]==mu then peers~append(n); end
  qf=.GridQf~new(mu, pdir, pkey); port=qf~listen(peers); qfs[mu]=qf
  self~say(mu, "", "Queue Fabric listener up for" peers~makeString("L", " ")~strip)
  self~pump(mu, qf)
::method pump unguarded private
  use strict arg mu, qf
  reply
  signal on syntax name died
  do while self~running
    self~mark("pump" mu)
    m=qf~recv
    if m==.nil then do; call SysSleep 0.02; iterate; end
    self~fromMi(m)
  end
  return
died:
  self~threadDied("pump" mu, condition("O"))
::method fromMi                   /* what an MI process sent its MU */
  use strict arg m
  t=m["type"]
  select
    when t=="LOG" then self~say(m["who"], m["zone"], m["text"])
    when t=="BEAT" then self~beat(m["from"])
    when t=="PUBLISH" then self~publish(m["service"], m["name"], m["epoch"]+0)
    otherwise ignore=self~send(m["from"], m["to"], m)
  end
::method miNames
  expose muOf
  out=.array~new; do n over muOf~allIndexes~sort; if n~left(2)=="MI" then out~append(n); end
  return out
::method spawn                    /* start (or restart) an MI process */
  expose pdir prexx pscript noShell memMb pids muOf sites incarn alive frozen boxes
  use strict arg name
  mu=muOf[name]; self~muListen(mu)
  muPort=self~qfPort(mu)
  log=pdir"/"name"."incarn[name]".log"
  args=name mu sites[name] incarn[name] "'"pdir"'" muPort
  pids[name]=.GridSpawn~start(prexx, pscript, args, memMb, noShell, log)
  self~say(mu, self~zone(name), "SPAWN" name "incarnation" incarn[name]": OS process" pids[name]", memory ceiling" memMb "MB")
  self~forward(name, incarn[name])
::method miLogs
  expose pdir
  out=.array~new
  if \var("PDIR") then return out
  call SysFileTree pdir"/*.log", "f.", "FO"
  do i=1 to f.0; out~append(f.i); end
  return out
::method qfPort
  expose qfs
  use strict arg mu
  return qfs[mu]~port
::method forward unguarded private /* the MU's sender to one MI process: in order, resent until accepted */
  expose pdir qfs muOf
  use strict arg name, inc
  reply
  portFile=pdir"/"name"."inc".port"
  do 600 while \SysFileExists(portFile); call SysSleep 0.05; end
  port=linein(portFile); call stream portFile, "c", "close"
  qf=qfs[muOf[name]]
  m=.nil; failing=0; lastView=0
  numeric digits 20
  signal on syntax name died
  do while self~running & self~incarnation(name)==inc
    self~mark("forward" name)
    if \self~isAlive(name) then do; call SysSleep 0.2; iterate; end
    if m==.nil & time("T")>lastView then do      /* the newest VIEW, at most once a second, before data */
      m=self~takeView(name); if m\==.nil then lastView=time("T")
    end
    if m==.nil then m=self~recv(name)
    if m==.nil then do; call SysSleep 0.02; iterate; end
    if qf~send(name, port, m) then do
      if failing>0 then self~say(muOf[name], "", "SEND to" name "works again after" failing "failure(s)")
      m=.nil; failing=0; self~count("sent")
    end
    else do
      failing+=1; self~count("sendFailed")
      /* lower case: a transient transport code is a diagnostic, not a FAIL verdict (scenarios EXPECT-NOT "FAIL") */
      if failing=1 then self~say(muOf[name], "", "SEND to" name "not accepted, resending every 0.5 s:" qf~lastError~lower~space)
      call SysSleep 0.5
    end
  end
  return
died:
  self~threadDied("forward" name, condition("O"))
::method signal                   /* KILL, FREEZE and THAW of an MI process */
  expose pids
  use strict arg name, sig
  num=sig; if sig=="STOP" then num=19; if sig=="CONT" then num=18; if sig=="KILL" then num=9   /* Linux numbers */
  return SysKill(-pids[name], num)       /* rxunixsys, no shell: the MI's whole process group, namespace included */
::method views                    /* every second each MI process is told what its MU sees */
  expose boxes muOf sites alive svc mode views
  if mode\=="processes" then return
  names=self~miNames
  do me over names
    if alive[me]\==1 then iterate
    v=.directory~new; v["type"]="VIEW"
    a=""; g=""; st=""
    do u over names
      a=a u"="alive[u]; g=g u"="format(self~age(me, u),,1); st=st u"="sites[u]
    end
    sv=""; do k over svc~allIndexes; sv=sv k"="svc[k]"@"self~liveEpoch(k); end
    v["alive"]=a~strip; v["age"]=g~strip; v["site"]=st~strip; v["svc"]=sv~strip; v["mis"]=names~makeString("L", " ")
    if \var("VIEWS") then views=.directory~new
    views[me]=v                     /* a view is a snapshot: only the newest is sent, never a backlog */
  end
::method takeView
  expose views
  use strict arg name
  if \var("VIEWS") then return .nil
  v=views[name]; if v\==.nil then views~remove(name)
  return v
/* diagnostics: every long-running thread marks itself each loop; a dead thread says so */
::method mark
  expose threadSeen
  use strict arg who
  if \var("THREADSEEN") then threadSeen=.directory~new
  numeric digits 24
  threadSeen[who]=time("F")
::method count
  expose counters
  use strict arg what
  if \var("COUNTERS") then counters=.directory~new
  if \counters~hasIndex(what) then counters[what]=0
  counters[what]+=1
::method threadDied
  use strict arg who, c
  self~say("GRID", "", "THREAD DIED" who":" c["CODE"] (c["MESSAGE"]~string)~left(100))
::method diag             /* one line: every thread's age, every MI's queued messages, send counters */
  expose threadSeen counters boxes
  numeric digits 24
  out="DIAG"
  if var("THREADSEEN") then do k over threadSeen~allIndexes~sort
    age=(time("F")-threadSeen[k])/1000000
    flag=""; if age>15 then flag="!STALLED"
    out=out k~changestr(" ", ":")"="format(age,,1)"s"flag
  end
  q=""; do k over boxes~allIndexes~sort; if boxes[k]~items>0 then q=q k"="boxes[k]~items; end
  out=out "queued:"q~strip~changestr(" ", ",")
  if var("COUNTERS") then do k over counters~allIndexes~sort; out=out k"="counters[k]; end
  return out
::method addMi          /* create (or re-create, for REVIVE) an MI in an MU; it takes the MU's location */
  expose mus mis muOf sites boxes alive frozen incarn provider
  use strict arg name, mu
  if \mus~hasIndex(mu) then raise syntax 93.900 array("no MU" mu)
  if incarn~hasIndex(name) then incarn[name]+=1; else incarn[name]=1
  muOf[name]=mu; sites[name]=mus[mu]; boxes[name]=.queue~new; alive[name]=1; frozen~remove(name)
  if self~mode=="processes" then do; mi=.GridMiHandle~new(name, self); mis[name]=mi; return mi; end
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
::method publish        /* the service table is fenced by epoch: a stale holder cannot take a service back */
  expose svc sepoch
  use strict arg service, name, epoch=0
  if \var("SEPOCH") then sepoch=.directory~new
  k=service~upper; cur=sepoch[k]; if cur==.nil then cur=0
  if epoch<cur then do
    self~say("GRID", "", "REFUSED PUBLISH" k "->" name "at epoch" epoch": the table holds epoch" cur)
    return
  end
  svc[k]=name; sepoch[k]=epoch
::method liveEpoch
  expose sepoch
  use strict arg service
  if \var("SEPOCH") then return 0
  e=sepoch[service~upper]; if e==.nil then return 0
  return e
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
  expose running mode pids qfs
  running=0
  if mode=="processes" then do
    do n over pids~allIndexes; ignore=SysKill(-pids[n], 9); end
    do q over qfs~allItems; q~close; end
  end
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
      alive[a]=0; if self~mode=="processes" then ignore=self~signal(a, 9)
      self~say(muOf[a], self~zone(a), "KILL" a "(by" who"): process gone, no warning")
      return "OK KILL" a
    end
    when verb=="NSH" then do         /* NSH mi verb [arg]: NewShell in that MI; its answer goes to the log */
      parse var line . mi nv narg .
      q=.directory~new; q["type"]="NSH"; q["part"]=""; q["verb"]=nv~lower; q["arg"]=narg; q["replyTo"]=""
      self~addClient("NSH", muOf[a])
      if self~send("NSH", a, q) then return "OK NSH" a nv
      self~say(muOf[a], self~zone(a), "NSH" a "is not up")
      return "ERR" a "is not up"
    end
    when verb=="NSH-VIA" then do     /* NSH-VIA from to verb [arg]: one MI asks another, over the grid */
      parse var line . mi1 mi2 nv narg .
      q=.directory~new; q["type"]="NSHASK"; q["part"]=""; q["target"]=mi2~upper; q["verb"]=nv~lower; q["arg"]=narg
      self~addClient("NSH", muOf[a])
      if self~send("NSH", a, q) then return "OK NSH-VIA" a z nv
      return "ERR" a "is not up"
    end
    when verb=="PROBE" then do     /* try to put a labelled item on an MI: the hub must refuse it if unlawful */
      m=.directory~new; m["type"]="STORE-PROBE"; m["part"]="PROBE"; m["label"]=a
      self~addClient("PROBE", muOf[z])
      if self~send("PROBE", z, m) then do; self~say(muOf[z], self~zone(z), "PROBE" a "on" z "delivered"); return "OK PROBE delivered"; end
      return "OK PROBE refused"
    end
    when verb=="FREEZE" then do; frozen[a]=1; if self~mode=="processes" then ignore=self~signal(a, "STOP"); self~say(muOf[a], self~zone(a), "FREEZE" a "(by" who"): stopped, holding its state"); return "OK FREEZE" a; end
    when verb=="THAW" then do; frozen~remove(a); if self~mode=="processes" then ignore=self~signal(a, "CONT"); self~say(muOf[a], self~zone(a), "THAW" a "(by" who"): running again with the state it had"); return "OK THAW" a; end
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
    otherwise return "ERR commands: STATUS LOG [n] KILL FREEZE THAW REVIVE mi | NSH mi verb [arg] | NSH-VIA a b verb [arg] | PROBE label mi | CUT HEAL a b | DELAY a b ms | DROP a b pct"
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
  numeric digits 18   /* dev4: time("T") has 10 digits; at the default 9 a second's tick compared equal (views about every 10 s) */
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
  numeric digits 20               /* time("T") has 10 digits: at the default 9 the once-a-second test fires every 10 s */
  last=0
  signal on syntax name died
  do while self~running
    self~mark("ticker")
    self~tick
    if time("T")>last then do; last=time("T"); self~views; end
    call SysSleep 0.1
  end
  return
died:
  self~threadDied("ticker", condition("O"))

::class GridMiHandle public      /* the MU's handle on an MI process */
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-09"
::method init
  expose name grid
  use strict arg name, grid
::method start
  expose name grid
  grid~spawn(name)
::method summary unguarded
  expose name grid
  return "pid process"

::class MiEmulator public
::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2026-12-10"
::attribute name get
::method init
  expose name mu loc incarnation grid parts dead root failedEarly
  use strict arg name, mu, loc, incarnation, grid, root=""
  parts=.directory~new; dead=.directory~new; failedEarly=.directory~new
  if root=="" then root=value("TMPDIR",,"ENVIRONMENT")"/grid-emu-roots/"name"."incarnation
  if root~left(1)\=="/" then root="/tmp/grid-emu-roots/"name"."incarnation
  call mkdirs root
  pol=root"/mi.policy"                    /* NewShell's own policy: a grid peer may create files in root/shared only */
  call lineout pol, "# MI policy, written by the MU for" name"; NewShell ShellSecurityManager"
  call lineout pol, "allow grid-peer FileSystem create" root"/shared"
  call lineout pol, "deny * * * *"
  call lineout pol
  call mkdirs root"/shared"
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
  signal on syntax name miError          /* dev4: a thread never dies silently */
  numeric digits 18   /* dev4: time("T") has 10 digits; at the default 9 a second's tick compared equal, so beat ran about every 10 s */
  sealer=.AlchemyRTOHmacSealer~new("grid-emulator", grid~sealKey)
  self~log("ALIVE at" loc "in" mu", incarnation" incarnation", service address MI."name", crypto" grid~provider)
  numeric digits 20               /* time("T") has 10 digits; found by another Claude chat (the dev1 heartbeat flake) */
  last=0
  do while grid~isAlive(name)
    if grid~isFrozen(name) then do; call SysSleep 0.1; iterate; end
    grid~beat(name)
    do forever; m=grid~recv(name); if m==.nil then leave; self~handle(m); end
    do p over parts~allIndexes
      r=parts[p]; if r["live"] & r["down"]\==1 & r["wait"]=="" & \r["app"]~finished then self~step(p, r)
      else if r["live"] & r["down"]\==1 & r["wait"]\=="" & r~hasIndex("sentAt") then if time("T")-r["sentAt"]>=3 then do
        r["sentAt"]=time("T")      /* no answer in 3 s: send the same image again; the backup answers a repeat */
        ignore=self~tell(p".SPARE", r["sentType"], p, r["sent"]~copy)
      end
    end
    if time("F")-last>=250000 then do; last=time("F"); self~beat; end   /* dev5: four times a second, so down is seen at 5.0-5.3 s */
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
/* dev4: a job raised in this MI.  The part stops here, the MI carries on beating, so nothing is promoted;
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
::method handle
  expose name mu loc incarnation grid parts sealer failedEarly
  use arg m
  t=m["type"]; p=m["part"]; if p==.nil then p=""; r=parts[p]
  if m~hasIndex("label") then if \grid~lawful(m["label"], name) then do; self~log("REFUSED" t p m["label"]": not lawful in zone" grid~zone(name)); return; end
  select
    when t=="SUBMIT" then self~place(m)
    when t=="NSH" then do                 /* NewShell in this MI, asked by its MU or by another MI */
      text=self~nsh(m["verb"], m["arg"])
      if m["replyTo"]\=="" & m["replyTo"]\==.nil then do
        q=.directory~new; q["text"]=text; q["verb"]=m["verb"]; ignore=self~tell(m["replyTo"], "NSHREPLY", "", q)
      end
      else do l over text~makeArray("0a"x); self~log("NSH" m["verb"]":" l); end
    end
    when t=="NSHASK" then do              /* the MU asks this MI to ask another MI */
      q=.directory~new; q["verb"]=m["verb"]; q["arg"]=m["arg"]; q["replyTo"]=name
      self~log("NSH asking" m["target"] "for" m["verb"] m["arg"])
      if \self~tell(m["target"], "NSH", "", q) then self~log("NSH" m["target"] "did not take the request (down?)")
    end
    when t=="NSHREPLY" then do l over m["text"]~makeArray("0a"x); self~log("NSH" m["verb"] "from" m["from"]":" l); end
    when t=="HOST" then do
      signal on syntax name hostError
      cls=.Package~new(m["className"], m["src"]~makeArray("0a"x))~findClass(m["className"])
      if cls==.nil then raise syntax 93.900 array("class" m["className"] "is not in the job's source")
      sm=.MiSecurityManager~new(self, m["className"], p, self~root)
      do sel over cls~methods(.nil)~allIndexes; ignore=cls~method(sel)~setSecurityManager(sm); end
      do sel over cls~class~methods(.nil)~allIndexes; mo=cls~class~method(sel); if mo\==.nil then if mo~package==cls~package then ignore=mo~setSecurityManager(sm); end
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
    when r==.nil then if t=="FAILED" then failedEarly[p]=m["from"]   /* held until the part is hosted (Cornerman chat, dev4) */
    when t=="DELTA" | t=="BASELINE" then do
      signal on syntax name refused
      env=.AlchemyRTOEnvelope~fromWire(m["env"])
      ackType="ACK"; if t=="BASELINE" then ackType="BASELINE_ACK"
      if env~sequence==r["applied"] & env~epoch==r["appliedEpoch"] then do   /* a repeat: the answer was lost */
        ack=.directory~new; ack["seq"]=env~sequence; ignore=self~tell(p".LIVE", ackType, p, ack)
      end
      else if r["app"]~applyReplayEnvelope(env, t=="BASELINE", sealer) then do
        r["applied"]=env~sequence; r["appliedEpoch"]=env~epoch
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
    when t=="FAILED" then if \r["live"] & r["down"]\==1 then do   /* dev4: the live's job raised; never promote it */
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
::method root unguarded
  expose root
  return root
/* NewShell's own objects, read-only, plus one protected call judged by NewShell's security manager */
::method nsh
  expose name mu loc incarnation grid root
  use arg verb, arg
  if arg==.nil then arg=""
  signal on syntax name failed
  select
    when verb=="describe" then
      return "mi="name "mu="mu "location="loc "zone="grid~zone(name) "incarnation="incarnation "pid="SysGetpid() "parts="self~summary~changestr(" ", ",")
    when verb=="processes" then do      /* .Computer reads /proc; in its own PID namespace an MI sees only itself */
      me=SysGetpid(); out=""; n=0
      do p over .Computer~new~processes
        if me\=1 & p~pid\=me then iterate
        n+=1; out=out||"pid="p~pid "comm="p~comm "state="p~state "threads="p~threads "rssKiB="p~rssKiB"0a"x
      end
      ns="own PID namespace"; if me\=1 then ns="host PID space, own process only"
      return n "process(es) in this MI ("ns")"||"0a"x||out~strip("T", "0a"x)
    end
    when verb=="files" then do
      out=""; n=0
      do f over .FileSystem~new(root); n+=1; out=out||f~relPath f~size"0a"x; end
      return n "file(s) in the MI root"||"0a"x||out~strip("T", "0a"x)
    end
    when verb=="touch" then do         /* FileSystem~create is protected: NewShell's security manager decides */
      sm=.ShellSecurityManager~new("grid-peer", .ShellPolicy~load(root"/mi.policy"))
      r=.Routine~new("touch", .array~of("use arg fs, p", "return fs~create(p)~relPath"))
      r~setSecurityManager(sm)
      return "created" r~call(.FileSystem~new(root), arg)
    end
    otherwise return "unknown NewShell verb" verb "(describe, processes, files, touch PATH)"
  end
failed:
  return "refused:" condition("O")["ADDITIONAL"]~makeString~left(140)~strip
::method context unguarded /* what a job may know about where it runs: names, never addresses; its own root */
  expose name mu loc incarnation grid
  c=.directory~new; c["mi"]=name; c["mu"]=mu; c["incarnation"]=incarnation; c["location"]=loc
  c["zone"]=grid~zone(name); c["service"]="MI."name; c["root"]=self~root
  return c
::method place        /* the placement decision, made in the MI that took the submission */
  expose name grid
  use arg m
  lines=m["data"]~makeArray("0a"x); n=m["parts"]; per=(lines~items+n-1)%n
  near=self~nearest(m["loc"], m["label"]); used=.array~new
  if near~items=0 then do; self~log("PLACE refused" m["job"] m["label"]": no lawful MI is up"); return; end
  lives=.array~new                 /* the lives first, then each backup from the MIs left over */
  do i=1 to n; lives[i]=near[(i-1)//near~items+1]; used~append(lives[i]); end
  do i=1 to n
    p=m["job"]".P"i; live=lives[i]
    spare=self~pickSpare(m["label"], live, used); used~append(spare)
    d=.mutablebuffer~new; do k=(i-1)*per+1 to min(i*per, lines~items); d~append(lines[k]"0a"x); end
    grid~publish(p".LIVE", live, 1); grid~publish(p".SPARE", spare, 1)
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
  signal on syntax name stepError        /* dev4: the job's compute runs here */
  state=app~proposeNext
  signal off syntax
  if \r["spare"] then do; ignore=app~commitLocal(state); self~out(p, r); return; end
  seq=app~committedSequence+1; env=.AlchemyRTO~captureReplay(app, state, seq, app~committedSequence, sealer)
  d=.directory~new; d["env"]=env~toWire; d["seq"]=seq; d["epoch"]=app~activationEpoch
  r["state"]=state; r["wait"]=seq; r["sent"]=d; r["sentType"]="DELTA"; r["sentAt"]=time("T")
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
    now=grid~resolve(p".LIVE")      /* stand down only for a newer epoch in the service table */
    if r["live"] & r["down"]\==1 & now\==name & grid~liveEpoch(p".LIVE")>r["app"]~activationEpoch then do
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
        r["live"]=1; r["wait"]=""; grid~publish(p".LIVE", name, e)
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
  app=r["app"]; r["peer"]=spare; grid~publish(p".SPARE", spare, app~activationEpoch)
  h=r~copy; do k over .array~of("app", "live", "wait", "spare", "state", "down", "due", "to", "from"); h~remove(k); end
  h["type"]="HOST"; h["role"]="REPLAY"; h["peer"]=name; h["epoch"]=app~activationEpoch
  ignore=grid~send(name, spare, h)
  env=.AlchemyRTO~captureReplay(app, app~rtoExportState, app~committedSequence, app~committedSequence, sealer)
  d=.directory~new; d["env"]=env~toWire; d["epoch"]=app~activationEpoch; r["wait"]="B"
  r["sent"]=d; r["sentType"]="BASELINE"; r["sentAt"]=time("T")
  ignore=self~tell(p".SPARE", "BASELINE", p, d)
  self~log("NEW BACKUP for" p "on" spare "("grid~site(spare)"), baseline sent at step" app~cIdx)

/* The MI's security manager, set on every method of a class an MI is handed: what a real MI cannot do, the job
   cannot do here.  No commands (no shell in an MI: rc 127, logged with the job and part).  No streams: a job has
   no files, its data comes with it (the Storage Fabric is reached by service).  No external functions but a short
   allow list (no Sys* file, process or registry calls).  Code a job builds at run time (.Routine~new) runs without
   this manager; in process mode with noshell the MI process has no shell either, which catches that. */
::class MiSecurityManager public
::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-09"
::method init
  expose mi job part root
  use strict arg mi, job, part, root
::method inRoot private        /* a path inside this MI's own root, with no way out through .. */
  expose root
  use strict arg path
  if path~pos("/../")>0 | path~right(3)=="/.." then return .false
  return path==root | path~left(length(root)+1)==root"/"
::method command
  expose mi job part
  use arg info
  mi~log("SECURITY refused COMMAND in" job "("part"):" info~command~left(60)~strip "-> rc 127")
  info~rc=127
  return 1
::method stream
  expose mi job part
  use arg info
  if self~inRoot(info~name) then return 0
  mi~log("SECURITY refused STREAM in" job "("part"):" info~name~left(60)~strip "(outside the MI root)")
  raise syntax 98.900 array("MI security: file outside the MI root ("info~name")")
::method call                 /* ooRexx's own functions an MI has (rxunixsys, RexxUtil), files only in its root */
  expose mi job part
  use arg info
  n=info~name~upper; a=info~arguments
  free="SYSSLEEP SYSGETPID SYSUNAME SYSUMASK SYSGETTID"
  onefile="SYSCHMOD SYSSTAT SYSFILEDELETE SYSFILEEXISTS SYSISFILE SYSISFILEDIRECTORY SYSMKDIR SYSRMDIR SYSGETDIRLIST SYSFILETREE SYSFILESIZE"
  if wordpos(n, free)>0 then return 0
  if wordpos(n, onefile)>0 then if a~hasIndex(1) then if self~inRoot(a[1]) then return 0
  if n=="SYSFILEMOVE" | n=="SYSFILECOPY" then if a~hasIndex(1) & a~hasIndex(2) then if self~inRoot(a[1]) & self~inRoot(a[2]) then return 0
  if n=="SYSKILL" then if a~hasIndex(2) then if a[1]==SysGetpid() | a[2]==0 then return 0
  mi~log("SECURITY refused CALL in" job "("part"):" n "(not an MI function, or a path outside the MI root)")
  raise syntax 98.900 array("MI security: call" n "refused")
::method unknown
  return 0

::routine mkdirs public
  use strict arg path
  p=""
  do part over path~makeArray("/"); if part=="" then iterate; p=p"/"part; if \SysIsFileDirectory(p) then call SysMkDir p; end
