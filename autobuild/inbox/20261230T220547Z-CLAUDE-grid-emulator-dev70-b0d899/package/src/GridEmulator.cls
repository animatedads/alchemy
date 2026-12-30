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
::requires "GridLabels.cls"                 /* dev20: residency labels as zone sets (FVEY, EU-RESIDENT) */
::requires "GridClock.cls"
::requires "rxunixsys" library
::requires "Computer.cls"
::requires "FileSystem.cls"
::requires "ShellSecurity.cls"
::requires "UmiJob.cls"                     /* dev25: step jobs run in the MI's µMI (JOB ... umi) */
::requires "GridMiPlatform.cls"                /* dev21: the slot contract (RexxOSPlatform.cls, grid kit G7.1) */
::requires "ShellMiService.cls"           /* dev18: NewShell as a service in every MI (newshell_llm v0.1-dev13) */
::requires "GridStorage.cls"
::requires "GridService.cls"
::requires "GridResolver.cls"
::requires "StorageFabric.cls"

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
  return "0.1-dev13"
::method module_lastChanged class
  return "2026-12-11"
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
  line=gridLabel()~left(12) (who"        ")~left(9) (zone"  ")~left(3) text
  log~log(log~send("INFO"), .GridEvent~new(line))
::method write
  expose ring file quiet chain
  use strict arg line
  if \var("CHAIN") then chain=""
  chain=.CryptoHash~hashString(chain||line, "SHA256")~lower   /* dev13: the run so far, as one digest */
  ring~append(line)
  if \quiet then say line
  if file\=="" then do; if gridVirtual() then call lineout file, line; else call lineout file, date("S") line; call lineout file; end
::method lines
  expose ring
  return ring~copy
::method linesFrom     /* dev30: the lines from i on, and the next i */
  expose ring
  use strict arg i
  out=.array~new; n=ring~items
  do k=i to n; out~append(ring[k]); end
  return .array~of(out, n+1)
::method chain
  expose chain
  if \var("CHAIN") then return ""
  return chain

::class Grid public
::method module_version class
  return "0.1-dev34"
::method module_lastChanged class
  return "2026-12-14"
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
::method qfNote unguarded            /* dev26: a line from an MU's Queue Fabric end (GridQf) */
  use strict arg text
  self~say("GRID", "", text)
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
/* dev13, virtual time (architecture Tom Dyer, 11 Dec 2026).  The grid's one clock, declared as the Single Time
   Service requires of any "now" (GridClock.cls).  VIRTUAL also starts the scheduler: threads mode becomes
   deterministic (seed, scenario and journalled inputs decide the whole run).  Called once, before any thread. */
::method useClock
  expose sealKey mode clock sched
  use strict arg kind, seed, journal="", replayFile="", gate=0
  if kind~upper=="VIRTUAL" & mode=="processes" then raise syntax 93.900 array("GRID_CLOCK=VIRTUAL is threads mode only: an OS process keeps its own time")
  clock=.GridClock~new(kind, "grid-emulator")
  .local["GRID.CLOCK"]=clock
  if clock~kind=="VIRTUAL" then do
    sched=.GridScheduler~new(clock, seed, journal, replayFile, gate); sched~setExecutor(self)
    .local["GRID.SCHED"]=sched
    sealKey=.CryptoHash~hashString("alchemy.rto2.seal/1:grid-emulator:virtual:"seed, "SHA512")~lower
  end
  now=clock~now
  if clock~kind=="VIRTUAL" then self~say("GRID", "", "CLOCK VIRTUAL source" now~sourceId "("now~authorityState"), origin" now~lower "POSIX, seed" seed"; the scheduler decides every turn")
  else self~say("GRID", "", "CLOCK REAL source" now~sourceId "("now~authorityState"), now" now~lower"-"now~upper "POSIX")
::method clock unguarded
  expose clock
  if \var("CLOCK") then return .nil
  return clock
::method virtual unguarded
  expose sched
  return var("SCHED")
::method schedule                 /* VIRTUAL: start the scheduler's thread */
  expose sched
  if var("SCHED") then sched~run
::method viewAge unguarded       /* dev16: the table in this process is always current (threads mode) */
  return 0
::method dispatches unguarded
  expose sched
  if \var("SCHED") then return 0
  return sched~dispatches
/* dev14: a control directory, for a process that drives this grid from outside without a port (GridLparHost):
   in.<n> holds one command line; the answer is written to out.<n> (renamed into place whole).  ready is written
   when the directory is watched; ended (the scheduler's ENDED line) when the run is over.  Inputs go through the
   scheduler like the control socket's, from "lpar".  If the owner process (GRID_LPAR_OWNER) is gone, or no input has
   come for GRID_LPAR_IDLE seconds (default 300), this grid kills its own process: an orphan does not linger. */
::method controlDir unguarded
  use strict arg dir
  reply
  signal on syntax name died
  owner=value("GRID_LPAR_OWNER",,"ENVIRONMENT"); idle=value("GRID_LPAR_IDLE",,"ENVIRONMENT"); if \datatype(idle, "W") then idle=300
  call lineout dir"/ready", "ready"; call lineout dir"/ready"
  sched=.local["GRID.SCHED"]; n=1; quiet=0
  do forever
    f=dir"/in."n
    if SysFileExists(f) then do
      line=linein(f); call stream f, "c", "close"
      if sched==.nil then ans=self~command("lpar", line); else ans=sched~ask("lpar", line)
      call lineout dir"/out."n".tmp", ans; call lineout dir"/out."n".tmp"
      call SysFileMove dir"/out."n".tmp", dir"/out."n
      n+=1; quiet=0; iterate
    end
    if sched\==.nil then if sched~ended then do
      call lineout dir"/ended.tmp", sched~endedText; call lineout dir"/ended.tmp"; call SysFileMove dir"/ended.tmp", dir"/ended"
      return
    end
    call SysSleep 0.02; quiet+=0.02
    if quiet>=idle | (owner\=="" & \SysIsFileDirectory("/proc/"owner)) then do
      call lineout dir"/ended", "ORPHAN no input for" idle "s or owner" owner "gone: this grid ends"; call lineout dir"/ended"
      ignore=SysKill(SysQueryProcess("PID"), 9)
    end
  end
died:
  c=condition("O"); call lineout dir"/ended", "CONTROL DIR ERROR" c["CODE"] c["MESSAGE"]; call lineout dir"/ended"
/* process mode: each MI is its own OS process; each MU runs a Queue Fabric listener and routes for its MIs */
::method processMode
  expose mode pdir pkey prexx pscript noShell memMb qfs pids ports
  use strict arg pdir, prexx, pscript, noShellWanted, memMb
  if self~virtual then raise syntax 93.900 array("MODE processes with GRID_CLOCK=VIRTUAL: an OS process keeps its own time; virtual time is threads mode only")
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
  /* dev58 (Tom Dyer, 18 Dec 2026: "the MU has to deal with forwarding traffic anyway"): an MI may name its own
     carrier (MI ... carrier=tcp).  The MU listens on the grid's carrier for the MIs that use it, and on each other
     carrier its MIs name, for those MIs; it sends to an MI on that MI's carrier.  Everything else is as before: the
     MU forwards between its MIs and the other MUs whatever carrier each MI speaks. */
  expose qfs mis muOf pdir pkey
  use strict arg mu
  if qfs~hasIndex(mu) then return
  byC=.directory~new
  do n over self~miNames
    if muOf[n]\==mu then iterate
    c=self~miCarrier(n)
    if \byC~hasIndex(c) then byC[c]=.array~new
    byC[c]~append(n)
  end
  if \byC~hasIndex(.GridQf~carrier) then byC[.GridQf~carrier]=.array~new
  do c over byC~allIndexes~sort
    peers=byC[c]
    d=pdir; if c\==.GridQf~carrier then d=pdir"/carrier."c         /* its own inbox and stores */
    qf=.GridQf~new(mu, d, pkey, c); qf~reporter=self; port=qf~listen(peers)
    if c==.GridQf~carrier then qfs[mu]=qf; else qfs[mu"|"c]=qf
    how="TCP"; if c=="xtp-udp" then how="XTP over UDP, route" .QueueXtpListener~routeName("GRID."mu, port)    /* dev22 */
    if .GridQf~wholeOf(c) then how=.GridQf~serviceOf(c) "over XTP"
    self~say(mu, "", "Queue Fabric listener up for" peers~makeString("L", " ")~strip "("how")")
    self~pump(mu, qf)
  end
::method carrierOf                /* dev58: this MI speaks carrier c to its MU (MI ... carrier=c) */
  expose carriers
  use strict arg name, c
  if \var("CARRIERS") then carriers=.directory~new
  carriers[name]=c
::method miCarrier                /* dev58: the carrier an MI speaks to its MU (the grid's unless it names one) */
  expose carriers
  use strict arg name
  if var("CARRIERS") then if carriers~hasIndex(name) then return carriers[name]
  return .GridQf~carrier
::method qfFor private            /* dev58: the MU's Queue Fabric for this MI's carrier */
  expose qfs muOf
  use strict arg name
  c=self~miCarrier(name)
  if c==.GridQf~carrier then return qfs[muOf[name]]
  return qfs[muOf[name]"|"c]
::method pump unguarded private
  use strict arg mu, qf
  reply
  signal on syntax name died
  do while self~running & \self~muDead(mu)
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
    when t=="DECLARE" then self~declare(m["from"], m["incarnation"], m["decl"])     /* dev21 */
    when t=="PLATFORM-FAIL" then self~platformFailed(m["from"], m["incarnation"], m["n"])
    when t=="PUBLISH" then self~publish(m["service"], m["name"], m["epoch"]+0, m["from"])
    when t=="TRIP" then do; x=m["extra"]; if x==.nil then x=""; self~trip(m["part"], m["n"], m["phase"], m["from"], x); end
    when t=="COMMITTED" then self~committed(m["part"], m["from"], m["epoch"]+0, m["seq"])   /* dev15 */
    otherwise ignore=self~send(m["from"], m["to"], m)
  end
::method miNames                 /* dev23: the MIs the scenario made, whatever their names (Full Nelson, REQ-00010955:
                                    MIs called L1, M1, E1 were taken for submitters and quorum saw "0 of 0") */
  expose mis
  return mis~allIndexes~sort
::method runnerOf                 /* dev50: this MI is started by runner NAME (GRID_MI_RUNNER_NAME), not rexx mi-process.rex */
  expose runners
  use strict arg name, runner
  if \var("RUNNERS") then runners=.directory~new
  runners[name]=runner
::method spawn                    /* start (or restart) an MI process */
  expose pdir prexx pscript noShell memMb pids muOf sites incarn alive frozen boxes runners
  use strict arg name
  mu=muOf[name]; self~muListen(mu)
  muPort=self~qfFor(name)~port                                   /* dev58: the MU's listener on this MI's carrier */
  env=""; if self~miCarrier(name)\==.GridQf~carrier then env="GRID_QF_CARRIER="self~miCarrier(name)
  log=pdir"/"name"."incarn[name]".log"
  args=name mu sites[name] incarn[name] "'"pdir"'" muPort
  rn=""; if var("RUNNERS") then if runners~hasIndex(name) then rn=runners[name]
  if rn=="" then pids[name]=.GridSpawn~start(prexx, pscript, args, memMb, noShell, log, env)
  else pids[name]=.GridSpawn~start(value("GRID_MI_RUNNER_"rn~upper,,"ENVIRONMENT"), "", args, memMb, noShell, log, env)    /* dev50 */
  how=""; if rn\=="" then how=" (runner" rn")"
  if env\=="" then how=how" (carrier" self~miCarrier(name)")"
  self~say(mu, self~zone(name), "SPAWN" name "incarnation" incarn[name]how": OS process" pids[name]", memory ceiling" memMb "MB")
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
  qf=self~qfFor(name)                              /* dev58: on this MI's carrier */
  m=.nil; failing=0; lastView=0
  numeric digits 20
  signal on syntax name died
  do while self~running & self~incarnation(name)==inc
    self~mark("forward" name)
    if \self~isAlive(name) then do; call SysSleep 0.2; iterate; end
    if m==.nil & gridNowT()>lastView then do      /* the newest VIEW, at most once a second, before data */
      m=self~takeView(name); if m\==.nil then lastView=gridNowT()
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
  expose boxes muOf sites alive svc mode views snodes incarn
  if mode\=="processes" then return
  names=self~miNames
  sns=self~storageNodes
  do me over names
    if alive[me]\==1 then iterate
    v=.directory~new; v["type"]="VIEW"
    a=""; g=""; st=""
    mbs=self~members; mubeats=.array~new; do m over mbs~makeArray(" "); mubeats~append("MU:"m); end
    v["members"]=mbs                  /* dev16: the quorum's membership and the MU beats, for an MI process */
    ic=""; do u over names; ic=ic u"="incarn[u]; end; v["inc"]=ic~strip
    do u over names~union(sns)~union(mubeats)
      a=a u"="alive[u]; g=g u"="format(self~age(me, u),,1); st=st u"="sites[u]
    end
    v["sns"]=sns~makeString("L", " ")
    sk=""; do sn over sns; sk=sk snodes[sn]~key; end; v["skeys"]=sk~strip
    sv=""; t=self~tableOf(me)          /* dev15: the MI's own MU's table */
    if t\==.nil then do k over t~allIndexes; sv=sv k"="t[k]~word(1)"@"t[k]~word(2); end
    mm=""; do u over names; mm=mm u"="muOf[u]; end; v["mu"]=mm~strip     /* dev15: for the quorum by MU */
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
  threadSeen[who]=gridNowF()
::method count
  expose counters
  use strict arg what
  if \var("COUNTERS") then counters=.directory~new
  if \counters~hasIndex(what) then counters[what]=0
  counters[what]+=1
::method threadDied
  use strict arg who, c
  self~say("GRID", "", "THREAD DIED" who":" c["CODE"] (c["MESSAGE"]~string)~left(100))
  /* dev6: SIGTERM or SIGINT reaches a thread as syntax 4.1; a thread that trapped it must stop the grid, or the
     process outlives its halt (seen: runners and their MI processes left running for 40 minutes) */
  if c["CODE"]~string~left(2)=="4." then do; self~say("GRID", "", "HALTED: stopping the grid"); self~stop; end
::method diag             /* one line: every thread's age, every MI's queued messages, send counters */
  expose threadSeen counters boxes
  numeric digits 24
  out="DIAG"
  if var("THREADSEEN") then do k over threadSeen~allIndexes~sort
    if k~word(1)=="pump" then if self~muDead(k~word(2)) then iterate    /* dev9: a bulldozed MU's pump has ended; that is not a stall */
    age=(gridNowF()-threadSeen[k])/1000000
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
  /* dev23: a name is checked when the MI is first made, so a bad scenario stops at once instead of hanging */
  if \incarn~hasIndex(name) then do
    if \gridUnitName(name) then raise syntax 93.900 array("MI name" name "is not a unit name: a letter, then letters, digits or -, 32 at most")
    if mus~hasIndex(name) then raise syntax 93.900 array("MI name" name "is already an MU")
    if muOf~hasIndex(name) then raise syntax 93.900 array("MI name" name "is already a submitter")
  end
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
::method lawful           /* dev20: the label table (GridLabels): a label names the zones it is lawful in */
  use strict arg label, name
  return .GridLabels~lawful(label, self~zone(name))
/* dev15: the service table is per MU, as the estate's routes are (LDAP, replicated, pluggable; architecture Tom
   Dyer).  A publish lands in the publisher's own MU's table and spreads MU to MU over links that are up (tick, as
   heartbeat tables do); a partition splits the table.  An entry is "holder epoch version"; on a merge the higher
   epoch wins, then the later version.  Each MU's table is fenced by epoch as the one table was: a stale holder
   cannot take a service back, and a .LIVE (or SVC.) at the same epoch cannot change holder in that table.
   svc and sepoch are the newest entry seen anywhere: the audit's view, not any MU's. */
::method publish
  expose svc sepoch tab muOf verN
  use strict arg service, name, epoch=0, by=""
  if \var("SEPOCH") then sepoch=.directory~new
  if \var("TAB") then do; tab=.directory~new; verN=0; end
  k=service~upper
  if by=="" then by=name
  mu=muOf[by]; if mu==.nil then mu="-"
  if \tab~hasIndex(mu) then tab[mu]=.directory~new
  t=tab[mu]
  cur=0; held=""; if t~hasIndex(k) then parse value t[k] with held cur .
  if epoch<cur then do
    self~say("GRID", "", "REFUSED PUBLISH" k "->" name "at epoch" epoch "at" mu": its table holds epoch" cur)
    return 0
  end
  /* dev8 (REQ-00009569): a .LIVE service at the same epoch cannot change holder; taking it needs a higher epoch.
     A .SPARE may: the live chooses its backup at its own epoch. */
  if epoch==cur & (k~right(5)==".LIVE" | k~left(4)=="SVC.") & held\=="" & held\==name then do
    self~say("GRID", "", "REFUSED PUBLISH" k "->" name "at epoch" epoch "at" mu": held by" held "at the same epoch")
    return 0
  end
  verN+=1; t[k]=name epoch verN
  if \var("SVC") then svc=.directory~new
  newest=1; if sepoch~hasIndex(k) then newest=(epoch>=sepoch[k])      /* Rexx | does not short-circuit */
  if newest then do; svc[k]=name; sepoch[k]=epoch; end
  return 1
::method tableMerge private     /* dev15: one link's two MUs exchange their tables (tick) */
  expose tab
  use strict arg a, z
  if \var("TAB") then return
  if \tab~hasIndex(a) then tab[a]=.directory~new
  if \tab~hasIndex(z) then tab[z]=.directory~new
  do pair over .array~of(.array~of(a, z), .array~of(z, a))
    src=tab[pair[1]]; dst=tab[pair[2]]
    do k over src~allIndexes
      parse value src[k] with sn se sv .
      if \dst~hasIndex(k) then do; dst[k]=src[k]; iterate; end
      parse value dst[k] with dn de dv .
      if se>de | (se=de & sv>dv) then do
        if se=de & sn\==dn & (k~right(5)==".LIVE" | k~left(4)=="SVC.") then
          self~say("GRID", "", "TABLE CONFLICT" k "at epoch" se":" dn "at" pair[2] "and" sn "at" pair[1]"; the later publish wins")
        dst[k]=src[k]
      end
    end
  end
::method tableOf private        /* the table an MI, a client or a storage node reads: its own MU's */
  expose tab muOf
  use strict arg by
  if \var("TAB") then return .nil
  mu=muOf[by]; if mu==.nil then return .nil
  return tab[mu]
/* dev15, the split-brain audit.  Every commit an MI makes (its backup has acknowledged the record) is reported here.
   A commit at an epoch older than one already committed for the same part means two lives were committing at
   once: the stale one had a backup on its side and carried on after the new one started.  Counted, logged, and a
   failure in every scenario (AUDIT SPLIT at the end of a run). */
::method committed
  expose commitEpoch splitN
  use strict arg p, mi, epoch, seq
  if \var("COMMITEPOCH") then do; commitEpoch=.directory~new; splitN=0; end
  k=p~upper; e=commitEpoch[k]; if e==.nil then e=0
  if epoch<e then do
    splitN+=1
    if splitN==1 | splitN//50==0 then self~say("GRID", "", "SPLIT BRAIN" p":" mi "committed record" seq "at epoch" epoch "after epoch" e "had committed ("splitN "so far)")
  end
  else commitEpoch[k]=epoch
::method splitCount
  expose splitN
  if \var("SPLITN") then return 0
  return splitN
::method liveEpoch
  expose sepoch
  use strict arg service, by=""
  if by\=="" then do              /* dev15: as the caller's own MU sees it */
    t=self~tableOf(by); if t==.nil then return 0
    v=t[service~upper]; if v==.nil then return 0
    return v~word(2)
  end
  if \var("SEPOCH") then return 0
  e=sepoch[service~upper]; if e==.nil then return 0
  return e
::method resolve
  expose svc
  use strict arg service, by=""
  if by\=="" then do              /* dev15: as the caller's own MU sees it */
    t=self~tableOf(by); if t==.nil then return service~upper
    v=t[service~upper]; if v==.nil then return service~upper
    return v~word(1)
  end
  if \var("SVC") then return service~upper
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
  /* dev9: a request to a service is refused at the hub when its caller is outside the service's zone */
  if m["type"]=="REQ" & m~hasIndex("label") then if \self~lawful(m["label"], from) then do
    refused+=1
    self~say(self~muOf(from), self~zone(from), "REFUSED REQ" m["part"] m["label"] "from" from "("self~site(from)", zone" self~zone(from)"): the caller is outside the zone")
    return 0
  end
  dest=self~resolve(to, from)              /* dev15: by the sender's own MU's table */
  if alive[dest]\==1 then return 0
  if alive[from]==0 then return 0          /* dev6: a dead unit sends nothing (a bulldozed thread may still run) */
  if m~hasIndex("label") then if \self~lawful(m["label"], dest) then do
    refused+=1
    self~say(self~muOf(from), self~zone(from), "REFUSED" m["type"] m["part"] m["label"] "from" from "to" dest "("self~site(dest)", zone" self~zone(dest)"): residency")
    return 0
  end
  m["from"]=from; m["to"]=dest
  a=muOf[from]; z=muOf[dest]
  if a==z then return self~deliver(dest, m)
  /* dev11 (Queue Fabric chat, REQ-00010093): MU to MU by route, not only by direct link.  The shortest path over
     links that are up, through MUs that stand; every MU on the way must be lawful for the frame's label, so a
     UK-RESIDENT frame never transits a US MU.  Each hop is store and forward on that link's queue, in order. */
  path=self~route(a, z, m["label"])
  if path==.nil then do
    self~say(a, "", "NO ROUTE" a "->" z "for" m["type"] m["part"] m["label"]": no path of lawful MUs over links that are up")
    return 0
  end
  m["hops"]=path; m["hop"]=1
  numeric digits 24
  l=links[path[1]"|"path[2]]
  m["due"]=gridNowF()+l["delay"]*1000
  l["q"]~append(m)
  return 1
/* dev11: the shortest path from MU a to MU z (both included) over links not cut and not bulldozed, through MUs
   that stand and are lawful for label; .nil if there is none.  Neighbours in name order, so routes are stable. */
::method route
  expose links mus
  use strict arg a, z, label=.nil
  if a==z then return .array~of(a)
  prev=.directory~new; prev[a]=""; todo=.array~of(a)
  do while todo~items>0
    x=todo[1]; todo~delete(1)
    do y over mus~allIndexes~sort
      if prev~hasIndex(y) then iterate
      l=links[x"|"y]; if l==.nil then iterate
      if l["cut"]==1 | l["dead"]==1 | self~muDead(y) then iterate
      if y\==z & \self~muLawful(label, y) then iterate
      prev[y]=x
      if y==z then do
        path=.array~new; n=z
        do while n\==""; path~insert(n, .nil); n=prev[n]; end
        return path
      end
      todo~append(y)
    end
  end
  return .nil
::method relayed         /* dev11: frames each MU passed on as a relay, by label: mu -> (label -> count) */
  expose relayed
  if \var("RELAYED") then return .directory~new
  return relayed~copy
::method muLawful        /* dev11: may a frame with this label pass through MU mu? */
  expose mus
  use strict arg label, mu
  if label==.nil | label=="" | label=="-" | label=="ANY" then return .true   /* "-": unlabelled, in the relay audit */
  /* dev20 negative control: routing ignores labels; the relay audit (muAudit) must catch the frames that result */
  if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="route-any-label" then return .true
  return .GridLabels~lawful(label, self~zoneOfSite(mus[mu]))                 /* dev20: the label table */
::method declare         /* dev21: an MI's platform, as its MU registers it: slot contract 1 or the MI is refused */
  expose declared alive muOf platRefused
  use strict arg name, inc, decl
  if \var("DECLARED") then declared=.directory~new
  if \var("PLATREFUSED") then platRefused=.directory~new
  line="node="name "platform="decl["platform"] "version="decl["platform_version"] "slots="decl["platform_slots"]
  if decl["platform_slots"]=="" | \.RexxOSPlatform~compatible(decl["platform_slots"]) then do
    platRefused[name]="slots" decl["platform_slots"]
    self~say(muOf[name], self~zone(name), "GRID PLATFORM REFUSED" line "(this MU speaks slot contract" .RexxOSPlatform~SLOTS")")
    if alive[name]==1 then do
      alive[name]=0; if self~mode=="processes" then ignore=self~signal(name, 9)
      self~say(muOf[name], self~zone(name), "KILL" name "(by" muOf[name]"): refused, platform slot contract" decl["platform_slots"])
    end
    return
  end
  declared[name]=decl~copy; declared[name]["incarnation"]=inc
  self~say(muOf[name], self~zone(name), "GRID PLATFORM" line "arch="decl["platform_arch"] "zone="decl["zone"] "site="decl["site"])
::method platformFailed  /* dev21: an MI whose own platform check failed did not start: its MU takes it out */
  expose alive muOf platRefused
  use strict arg name, inc, n
  if \var("PLATREFUSED") then platRefused=.directory~new
  platRefused[name]="check failed"
  self~say(muOf[name], self~zone(name), "GRID MI" name "incarnation" inc "did not start: its platform check failed ("n "slot(s))")
  if alive[name]==1 then do; alive[name]=0; if self~mode=="processes" then ignore=self~signal(name, 9); end
::method platformRefused /* dev21: MI -> the slot contract its MU refused */
  expose platRefused
  if \var("PLATREFUSED") then return .directory~new
  return platRefused~copy
::method everUp          /* dev21: has this MI ever beaten (been up)? */
  expose seen
  use strict arg name
  return seen~hasIndex(name)
::method declared        /* dev21: MI -> its declaration (the last incarnation's) */
  expose declared
  if \var("DECLARED") then return .directory~new
  return declared~copy
::method muAudit         /* dev20: the relay audit's own check, which no negative control turns off */
  expose mus
  use strict arg label, mu
  if label==.nil | label=="" | label=="-" | label=="ANY" then return .true
  return .GridLabels~lawful(label, self~zoneOfSite(mus[mu]))
::method deliver private
  expose boxes held
  use strict arg dest, m
  if m~hasIndex("label") then do
    what=m["part"]; if what==.nil | what=="" then what=m["job"]
    if what==.nil then what=m["type"]
    if \held~hasIndex(dest) then held[dest]=.directory~new
    held[dest][what]=m["label"]
  end
  if self~isDead(dest) then return 0      /* dev6: frames for a unit that has gone are lost with it */
  boxes[dest]~queue(m)
  return 1
::method recv
  expose boxes
  use strict arg name
  q=boxes[name]; if q==.nil then return .nil
  return q~pull
/* the upstream: deliver due frames on links that are up; carry heartbeat tables across them */
::method tick
  expose links remote seen muOf running boxes relayed mus
  if \var("RELAYED") then relayed=.directory~new
  numeric digits 24
  now=gridNowF()
  /* dev16: every standing MU beats too ("MU:<name>"), and its beat travels MU to MU like an MI's.  Quorum counts MU
     beats: a frozen or killed MI on a standing MU does not make its MU look dead; a bulldozed site or the far side of
     a partition does. */
  do m over mus~allIndexes
    if self~muDead(m) then iterate
    seen["MU:"m]=now; muOf["MU:"m]=m
  end
  do k over links~allIndexes
    l=links[k]
    if l["cut"] then iterate
    keep=.array~new; held=0           /* frames stay in order, as on a Queue Fabric channel */
    do m over l["q"]
      if held | m["due"]>now then do; keep~append(m); held=1; iterate; end
      if l["drop"]>0 & gridRand(1, 100)<=l["drop"] then do
        m["due"]=now+1000000; keep~append(m); held=1
        parse var k a "|" z
        self~say(a, "", "DROP" m["type"] m["part"] "on" a"->"z "(lost, resent in 1s)")
        iterate
      end
      parse var k ha "|" hz
      if m~hasIndex("hops") then if m["hops"][m["hops"]~items]\==hz then do
        call forward                      /* dev11: a relay MU: on to the next link */
        iterate
      end
      ignore=self~deliver(m["to"], m)
    end
    l["q"]=keep
    parse var k a "|" z
    if a<z then self~tableMerge(a, z)      /* dev15: so do the service tables (once per link per tick) */
    /* the heartbeat tables travel too: an MU passes on what it has heard from beyond, so an MI is seen across
       relays (dev11).  The newer time wins. */
    do mi over seen~allIndexes
      if muOf[mi]==a then remote[z][mi]=seen[mi]
      else if muOf[mi]\==z then do
        t=remote[a][mi]
        if t\==.nil then do; u=remote[z][mi]; if u==.nil then remote[z][mi]=t; else if t>u then remote[z][mi]=t; end
      end
    end
  end
  return
/* a frame at relay MU hz moves to its next link; if that link is down, it is routed again from here */
forward:
  nx=m["hops"][m["hop"]+2]
  l2=links[hz"|"nx]
  if l2==.nil | l2["cut"]==1 | l2["dead"]==1 | self~muDead(nx) then do
    last=m["hops"][m["hops"]~items]
    p2=self~route(hz, last, m["label"])
    if p2==.nil then do; self~say(hz, "", "NO ROUTE" hz "->" last "for" m["type"] m["part"]": the frame is lost at the relay"); return; end
    m["hops"]=p2; m["hop"]=1; nx=p2[2]; l2=links[hz"|"nx]
  end
  else m["hop"]+=1
  m["due"]=now+l2["delay"]*1000
  l2["q"]~append(m)
  lb=m["label"]; if lb==.nil then lb="-"
  if \relayed~hasIndex(hz) then relayed[hz]=.directory~new
  if relayed[hz]~hasIndex(lb) then relayed[hz][lb]+=1; else relayed[hz][lb]=1
  return


::method beat
  expose seen
  use strict arg name
  numeric digits 24
  seen[name]=gridNowF()
/* seconds since `name` was last seen by the observer's MU (its own MIs directly, others through the upstream) */
::method age
  expose seen remote muOf
  use strict arg observer, name
  numeric digits 24
  mu=muOf[observer]
  if muOf[name]==mu then t=seen[name]; else t=remote[mu][name]
  if t==.nil then return 0
  return (gridNowF()-t)/1000000
/* everything an MI was ever given that carried a residency label: part -> label */
::method held
  expose held
  use strict arg name
  if \held~hasIndex(name) then return .directory~new
  return held[name]~copy
::method stop
  expose running mode pids qfs storageRoot
  running=0
  /* dev15: the run's storage root goes with the run (GRID_KEEP=1 keeps it).  Before, every run left its disks under
     TMPDIR, thousands of files a bulldozer run, never removed: on a build host that ran the suite all day. */
  if var("STORAGEROOT") & value("GRID_KEEP",,"ENVIRONMENT")\=="1" then do
    if pos("/grid-emu-storage.", storageRoot)>0 then do; call SysSleep 0.5; call gridRemoveTree storageRoot; end
  end
  if mode=="processes" then do
    do n over pids~allIndexes; ignore=SysKill(-pids[n], 9); end
    do q over qfs~allItems; q~close; end
  end
/* dev6, the bulldozer test (architecture Tom Dyer, 10 Dec 2026).  A site is a physical failure domain: every MU
   at that location, its MIs, its Storage Fabric node, its queues and its links. */
::method addStorage       /* STORAGE mu: the Storage Fabric node of the MU's site */
  expose mus snodes sinc storageRoot cat
  use strict arg mu
  if \mus~hasIndex(mu) then raise syntax 93.900 array("no MU" mu)
  if \var("SNODES") then do
    snodes=.directory~new; sinc=.directory~new
    storageRoot=value("GRID_WORK",,"ENVIRONMENT"); if storageRoot=="" then storageRoot=value("TMPDIR",,"ENVIRONMENT")
    if storageRoot=="" then storageRoot="/tmp"
    storageRoot=storageRoot"/grid-emu-storage."date("S")time("S")random(1000,9999)
    cat=.GridStorageCatalogue~new(self)
    cat~repairer
  end
  site=mus[mu]; name="SN."site~upper
  if sinc~hasIndex(name) then sinc[name]+=1; else sinc[name]=1
  self~addClient(name, mu)
  node=.GridStorageNode~new(name, site, storageRoot"/"site"."sinc[name], self, sinc[name]); snodes[name]=node
  node~start
  self~say(mu, self~zoneOfSite(site), "STORAGE node" name "up at" site "(incarnation" sinc[name]")")
  return node
::method storageNodes unguarded
  expose snodes
  if \var("SNODES") then return .array~new
  return snodes~allIndexes~sort
::method storageNode unguarded
  expose snodes
  use strict arg name
  if \var("SNODES") then return .nil
  return snodes[name]
::method destroyedAt unguarded   /* dev8: when a storage incarnation (name#n) was destroyed; 0 if it stands */
  expose destroyedAt
  use strict arg key
  if \var("DESTROYEDAT") then return 0
  t=destroyedAt[key]; if t==.nil then return 0
  return t
::method storageLive unguarded   /* a location's provider (name#incarnation) is the node standing now */
  expose snodes
  use strict arg key
  parse var key n "#" i
  if \var("SNODES") then return .false
  node=snodes[n]; if node==.nil then return .false
  return node~inc==i & \node~gone & self~isAlive(n)
::method catalogue unguarded
  expose cat
  if \var("CAT") then return .nil
  return cat
::method isDead
  expose alive
  use strict arg name
  return alive[name]==0
/* dev16: the quorum's membership: every MU that hosts an MI, and every WITNESS MU (one that hosts none and votes) */
::method witness
  expose mus witnesses
  use strict arg mu
  if \mus~hasIndex(mu) then raise syntax 93.900 array("no MU" mu)
  if \var("WITNESSES") then witnesses=.directory~new
  if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="no-witness" then do
    self~say(mu, "", "WITNESS ignored (GRID_NEGATIVE_CONTROL=no-witness)"); return
  end
  witnesses[mu]=1
  self~say(mu, self~zoneOfSite(mus[mu]), "WITNESS: votes in the quorum, hosts no MI")
::method members
  expose muOf witnesses
  d=.directory~new
  do n over self~miNames; d[muOf[n]]=1; end
  if var("WITNESSES") then do w over witnesses~allIndexes; d[w]=1; end
  return d~allIndexes~sort~makeString("L", " ")~strip
::method muDead
  expose deadMu
  use strict arg mu
  if \var("DEADMU") then return .false
  return deadMu~hasIndex(mu)
::method killedAt
  expose killedAt
  if \var("KILLEDAT") then return 0
  return killedAt
/* KILL SITE site [s]: the bulldozer.  Everything at the site goes in one step, under the Grid's lock, so nothing
   there gets a last word: MIs (SIGKILL to their process groups in process mode), the storage node and its disk,
   every unit's queue, and every link to the site's MUs with the frames on them.  With s, the site is rebuilt
   empty s seconds later (REVIVE SITE). */
::method killSite
  expose mus alive muOf links boxes snodes deadMu qfs mode killedAt revivals destroyedAt mis
  use strict arg site, who, sec=""
  hit=.array~new
  do m over mus~allIndexes~sort; if mus[m]==site then hit~append(m); end
  if hit~items=0 then return "ERR no MU at" site
  if \var("DEADMU") then deadMu=.directory~new
  numeric digits 24
  killedAt=gridNowF()
  gone=""
  do n over alive~allIndexes~sort
    if \hit~hasItem(muOf[n]) | alive[n]\==1 then iterate
    alive[n]=0; gone=gone n
    if mode=="processes" & mis~hasIndex(n) then ignore=self~signal(n, 9)      /* dev23: an MI by what it is, not its name */
    if boxes~hasIndex(n) then boxes[n]~empty
  end
  if \var("DESTROYEDAT") then destroyedAt=.directory~new
  if var("SNODES") then do sn over snodes~allIndexes
    if snodes[sn]~site==site then do; destroyedAt[snodes[sn]~key]=killedAt; snodes[sn]~destroy; end
  end
  lost=0
  do k over links~allIndexes
    parse var k a "|" z
    if \hit~hasItem(a) & \hit~hasItem(z) then iterate
    l=links[k]; lost+=l["q"]~items; l["cut"]=1; l["dead"]=1; l["q"]=.array~new
  end
  do m over hit
    deadMu[m]=1
    if mode=="processes" then do k over qfs~allIndexes     /* dev58: its listener on every carrier */
      if k==m | k~left(length(m)+1)==m"|" then do; qfs[k]~close; qfs~remove(k); end
    end
  end
  self~say("GRID", self~zoneOfSite(site), "KILL SITE" site "(by" who"): bulldozer through" hit~makeString("L", " ")~strip": gone at once:"gone";" lost "frame(s) in flight lost; no shutdown, no checkpoint, no flush")
  if datatype(sec, "W") then do
    if \var("REVIVALS") then revivals=.directory~new
    revivals[site]=gridNowT()+sec
  end
  return "OK KILL SITE" site
::method dueRevivals
  expose revivals heals thaws
  numeric digits 20
  self~attachTick                                     /* dev17 */
  if var("THAWS") then do k over thaws~allIndexes      /* dev14: timed FREEZEs */
    if gridNowT()>=thaws[k] then do; thaws~remove(k); if self~isFrozen(k) then ignore=self~command("timer", "THAW" k); end
  end
  if var("HEALS") then do k over heals~allIndexes      /* dev12: timed CUTs */
    if gridNowT()>=heals[k] then do; parse var k a "|" z; heals~remove(k); ignore=self~command("timer", "HEAL" a z); end
  end
  if \var("REVIVALS") then return
  do s over revivals~allIndexes
    if gridNowT()>=revivals[s] then do; revivals~remove(s); ignore=self~reviveSite(s, "rebuild"); end
  end
/* REVIVE SITE site: the site rebuilt, empty: its MUs and links back, a new storage node, new MI incarnations */
::method reviveSite
  expose mus alive muOf links deadMu snodes
  use strict arg site, who
  hit=.array~new
  do m over mus~allIndexes~sort; if mus[m]==site & self~muDead(m) then hit~append(m); end
  if hit~items=0 then return "ERR no bulldozed MU at" site
  do m over hit; deadMu~remove(m); end
  do k over links~allIndexes
    parse var k a "|" z
    if hit~hasItem(a) | hit~hasItem(z) then do; links[k]["dead"]=0; links[k]["cut"]=0; links[k]["delay"]=0; links[k]["drop"]=0; end
  end
  self~say("GRID", self~zoneOfSite(site), "REVIVE SITE" site "(by" who"): rebuilt empty:" hit~makeString("L", " ")~strip)
  if var("SNODES") then do sn over snodes~allIndexes~sort
    if snodes[sn]~site==site then ignore=self~addStorage(muOf[sn])
  end
  do n over self~miNames
    if hit~hasItem(muOf[n]) & alive[n]\==1 then do
      mi=self~addMi(n, muOf[n]); mi~start
      self~say(muOf[n], self~zone(n), "REVIVE" n "(site rebuilt): a new incarnation" self~incarnation(n)", empty")
    end
  end
  return "OK REVIVE SITE" site
/* traps: a command fired from inside an MI at one phase of one call of a durable part, so a fault can land inside
   a commit.  Phases: intent (DELTA about to go), commit (ACK taken, COMMIT not sent), write (one PUT sent, not the
   second), stored (two sites hold it, not yet marked done), done (dev7: returned to the job, before its next call).
   dev30, ONCE calls: tosend (intent committed, effect not sent), sent (effect sent, not yet marked done).
   In process mode the MI processes read GRID_TRAPS. */
::method trap
  expose traps
  use strict arg part, n, phase, cmd
  if \var("TRAPS") then traps=.directory~new
  traps[part~upper":"n":"phase~lower]=cmd
  s=""; do k over traps~allIndexes; s=s k; end
  call value "GRID_TRAPS", s~strip, "ENVIRONMENT"
::method trip
  expose traps
  use strict arg part, n, phase, who, extra=""
  if \var("TRAPS") then return
  k=part~upper":"n":"phase~lower; cmd=traps[k]
  if cmd==.nil then return
  traps~remove(k)
  /* @acksite (dev8): at phase ack1, the site whose copy was just acknowledged */
  cmd=cmd~changestr("@live", who)~changestr("@site", self~site(who))~changestr("@acksite", extra)
  self~say("GRID", "", "TRAP" part "call" n "phase" phase "in" who": firing" cmd)
  ans=self~command("trap", cmd)
  if ans~left(3)=="ERR" then self~say("GRID", "", "trap command" cmd "->" ans)
/* control commands: the scenario and the MU control sockets use the same ones */
::method command
  expose alive frozen links mis muOf heals thaws
  use strict arg who, line
  parse upper var line verb a z n .
  select
    when verb=="STATUS" then return self~status
    when wordpos(verb, "DISCOVER CALL RESULT EVENTS")>0 then return self~attach(who, line)     /* dev17 */
    when verb=="LOG" then do
      all=self~log~lines; if \datatype(a, "W") then a=20
      out=""; do i=max(1, all~items-a+1) to all~items; out=out||all[i]"0a"x; end
      return out
    end
    when verb=="KILL" & a=="SITE" then do; parse var line . . site sec .; return self~killSite(site~lower, who, sec); end
    when verb=="REVIVE" & a=="SITE" then do; parse var line . . site .; return self~reviveSite(site~lower, who); end
    when verb=="KILL" then do
      if alive[a]\==1 then return "ERR" a "is not up"
      alive[a]=0; if self~mode=="processes" then ignore=self~signal(a, 9)
      self~say(muOf[a], self~zone(a), "KILL" a "(by" who"): process gone, no warning")
      return "OK KILL" a
    end
    when verb=="RESOLVE" | verb=="KILLUMI" then do   /* dev30: RESOLVE mi part DONE|NOTDONE; KILLUMI mi */
      parse var line . mi rp ra .
      q=.directory~new; q["type"]=verb; q["part"]=rp; q["answer"]=ra
      if verb=="KILLUMI" then q["part"]=""
      self~addClient("OPERATOR", muOf[a])
      if self~send("OPERATOR", a, q) then return "OK" verb a rp ra
      return "ERR" a "is not up"
    end
    when verb=="NSH" then do         /* NSH mi verb [arg]: NewShell in that MI; its answer goes to the log */
      parse var line . mi nv narg .
      q=.directory~new; q["type"]="NSH"; q["part"]=""; q["verb"]=nv~lower; q["arg"]=narg; q["replyTo"]=""
      self~addClient("NSH", muOf[a])
      if self~send("NSH", a, q) then return "OK NSH" a nv
      self~say(muOf[a], self~zone(a), "NSH" a "is not up")
      return "ERR" a "is not up"
    end
    when verb=="NSHRUN" then do      /* dev18: NSHRUN mi id code: a NewShell proposal, run in that MI by its MiShell */
      parse var line . . id code
      if id=="" | code=="" then return "ERR NSHRUN mi id code"
      if \muOf~hasIndex(a) then return "ERR no MI" a
      principal="sysop"; sender="NSH"                      /* a scenario is the operator */
      q=.directory~new; q["type"]="NSH"; q["part"]=""; q["verb"]="run"; q["arg"]=code; q["id"]=id; q["replyTo"]=""
      k=pos(":control:", who)
      if k>0 then do                                       /* attached: the role is the principal; the answer comes back by id */
        principal=who~substr(k+9)~lower
        parse var who amu ":" .
        sender="ATT."amu; if \self~hasUnit(sender) then self~addClient(sender, amu)
        q["replyBox"]=sender
      end
      else self~addClient("NSH", muOf[a])
      q["principal"]=principal
      if self~send(sender, a, q) then return "SENT" id "to" a "as" principal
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
    when verb=="FREEZE" then do; frozen[a]=1; if self~mode=="processes" then ignore=self~signal(a, "STOP"); self~say(muOf[a], self~zone(a), "FREEZE" a "(by" who"): stopped, holding its state")
      /* dev14: FREEZE mi s thaws itself, from wherever it came (a trap, a control socket, a gated input); only
         the runner's own AT and AFTER lines did before, so a trap's FREEZE MI3 8 never thawed */
      if datatype(z, "W") then do; numeric digits 20; if \var("THAWS") then thaws=.directory~new; thaws[a]=gridNowT()+z; end
      return "OK FREEZE" a; end
    when verb=="THAW" then do; frozen~remove(a); if self~mode=="processes" then ignore=self~signal(a, "CONT"); self~say(muOf[a], self~zone(a), "THAW" a "(by" who"): running again with the state it had"); return "OK THAW" a; end
    when verb=="REVIVE" then do
      if alive[a]==1 then return "ERR" a "is up"
      mi=self~addMi(a, muOf[a]); mi~start
      self~say(muOf[a], self~zone(a), "REVIVE" a "(by" who"): a new incarnation" self~incarnation(a)", empty")
      return "OK REVIVE" a "incarnation" self~incarnation(a)
    end
    when verb=="PARTITION" then do       /* dev15: PARTITION a,b c,d [s]: every link between the two groups is cut */
      g1=a~changestr(",", " "); g2=z~changestr(",", " "); cutN=0
      do k over links~allIndexes~sort
        parse var k x "|" y; if x>y then iterate
        if \((wordpos(x, g1)>0 & wordpos(y, g2)>0) | (wordpos(x, g2)>0 & wordpos(y, g1)>0)) then iterate
        if links[k]["dead"]==1 | links[k]["cut"]==1 then iterate
        ignore=self~command(who, "CUT" x y n); cutN+=1
      end
      how="until healed"; if n\=="" then how="for" n "s"
      self~say("GRID", "", "PARTITION" g1 "|" g2":" cutN "link(s) cut" how "(by" who")")
      return "OK PARTITION" cutN "links"
    end
    when wordpos(verb, "CUT HEAL DELAY DROP")>0 then do
      if \links~hasIndex(a"|"z) then return "ERR no link" a z
      if links[a"|"z]["dead"]==1 then return "ERR the link" a z "went with a bulldozed site"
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
      if verb=="CUT" & datatype(n, "W") then do   /* dev12: CUT a b s heals itself after s seconds */
        numeric digits 20
        if \var("HEALS") then heals=.directory~new
        heals[a"|"z]=gridNowT()+n
      end
      return "OK" verb a z n
    end
    otherwise return "ERR commands: STATUS LOG [n] KILL FREEZE THAW REVIVE mi | KILL SITE site [s] | REVIVE SITE site | NSH mi verb [arg] | NSH-VIA a b verb [arg] | PROBE label mi | CUT a b [s] | PARTITION a,b c,d [s] | HEAL a b | DELAY a b ms | DROP a b pct"
  end
/* dev17: what an attached NewShell asks.  DISCOVER: the services this MU's own table names.  CALL svc id payload: a
   request to SVC.svc from the MU's attach mailbox, with the client's own id (a repeat is answered from the service's
   journal, not run again: a session that drops asks again with the same id).  RESULT id: the reply, or PENDING.
   EVENTS n: the log lines after line n, with the next n.  None of them waits, so they run under virtual time. */
::method attach private
  expose attachRes attachPend held
  use strict arg who, line
  parse var who mu ":" .
  box="ATT."mu
  if \self~hasUnit(box) then self~addClient(box, mu)
  if \var("ATTACHRES") then do; attachRes=.directory~new; attachPend=.directory~new; end
  self~attachDrain(box)
  parse var line verb a b rest
  verb=verb~upper
  select
    when verb=="DISCOVER" then do
      out=""; t=self~tableOf(box)
      if t\==.nil then do k over t~allIndexes~sort
        if k~left(4)\=="SVC." then iterate
        parse value t[k] with holder ep .
        out=out||k "holder="holder "epoch="ep "label="self~serviceLabel(k~substr(5))"0a"x
      end
      if out=="" then return "no services seen at" mu
      return out~strip("T", "0a"x)
    end
    when verb=="CALL" then do
      svc=a~upper; id=b
      if svc=="" | id=="" then return "ERR CALL svc id payload"
      q=.directory~new; q["type"]="REQ"; q["part"]=svc".P1"; q["id"]=id; q["payload"]=rest; q["label"]=self~serviceLabel(svc)
      if attachRes~hasIndex(id) then return "SENT" id "to SVC."svc "(answered already: RESULT" id")"
      /* the MU keeps the call and asks again every 2 s with the same id until a reply comes: the session may drop,
         the live may fall, the service's journal answers a repeat without running it again */
      attachPend[id]=.array~of(box, svc, q, gridNowT())
      if \self~send(box, "SVC."svc, q~copy) then return "QUEUED" id "for SVC."svc": not reachable now; this MU asks again every 2 s"
      return "SENT" id "to SVC."svc
    end
    when verb=="RESULT" then do
      if \attachRes~hasIndex(a) then return "PENDING" a
      m=attachRes[a]; how=""; if m["dup"]==1 then how=" journal"
      return "REPLY" a "from" m["from"] "epoch" m["epoch"]||how":" m["reply"]
    end
    when verb=="EVENTS" then do
      if \datatype(a, "W") then a=0
      all=self~log~lines; out=""; last=min(all~items, a+200)
      do i=a+1 to last; out=out||"EVENT" i all[i]"0a"x; end
      return out"NEXT" last
    end
  end
::method attachDrain private        /* the replies that have come to an attach mailbox, by request id */
  expose attachRes attachPend
  use strict arg box
  do forever
    m=self~recv(box); if m==.nil then leave
    if m["type"]\=="REPLY" then iterate
    attachRes[m["id"]]=m; attachPend~remove(m["id"])
  end
::method attachTick private         /* once a second (dueRevivals): ask again for every attached call not answered */
  expose attachRes attachPend
  if \var("ATTACHPEND") then return
  numeric digits 20
  do id over attachPend~allIndexes
    x=attachPend[id]; self~attachDrain(x[1])
    if \attachPend~hasIndex(id) then iterate
    if gridNowT()-x[4]<2 then iterate
    x[4]=gridNowT(); ignore=self~send(x[1], "SVC."||x[2], x[3]~copy)
  end
::method serviceLabel private      /* a service's residency label, from what its MIs were given */
  expose held
  use strict arg svc
  do u over held~allIndexes; h=held[u]; if h~hasIndex(svc~upper".P1") then return h[svc~upper".P1"]; end
  return "ANY"
::method hasUnit private
  expose boxes
  use strict arg n
  return boxes~hasIndex(n)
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
  s=.Socket~new("AF_INET", "SOCK_STREAM", 0)      /* dev13: bound before reply, so its log line has a fixed place */
  ignore=s~setOption("SO_REUSEADDR", 1)
  if s~bind(.InetAddress~new("127.0.0.1", port))<0 then do; self~say(mu, "", "CONTROL could not bind port" port); return; end
  ignore=s~listen(8)
  keys=self~controlKeys                            /* dev17: role -> key, from GRID_CONTROL_KEYS; never logged */
  if keys~items>0 then self~say(mu, "", "CONTROL socket listening, authenticated (roles" keys~allIndexes~sort~makeString("L", " ")~strip"; try: rexx gridsh.rex" port "KEYFILE ROLE)")
  else self~say(mu, "", "CONTROL socket listening (try: rexx gridctl.rex" port "STATUS)")
  reply
  do while self~running
    r=.array~of(s); w=.array~new; e=.array~new
    if s~select(r, w, e, 0.5)<1 then iterate
    c=s~accept; if c==.nil then iterate
    if keys~items>0 then do; self~session(mu, c, keys); iterate; end
  numeric digits 18   /* dev4: gridNowT() has 10 digits; at the default 9 a second's tick compared equal (views about every 10 s) */
    buf=""
    do 50
      d=c~recv(4096); if d==.nil | d=="" then leave
      buf=buf||d; if pos("0a"x, buf)>0 then leave
    end
    do line over buf~makeArray("0a"x)
      line=line~strip("B", "0d"x" "); if line=="" then iterate
      if self~virtual then ans=.local["GRID.SCHED"]~ask(mu":control", line)   /* dev13: an input, journalled */
      else ans=self~command(mu":control", line)
      ignore=c~send(ans"0a"x)
    end
    ignore=c~close
  end
  ignore=s~close
/* dev17: the control socket a NewShell outside the grid attaches to (architecture Tom Dyer, 11 Dec 2026: an external
   NewShell interacting with the running grid).  GRID_CONTROL_KEYS names a file of "ROLE keyhex" lines (USER, SYSOP).
   A connection gets "CHALLENGE <nonce>" (32 bytes from /dev/urandom); it answers "AUTH <role> <HMAC-SHA-512(key,
   nonce)>" (crypto 0.8.6).  A key never crosses the socket and is never logged.  Then one command a line; each
   answer ends with a line holding only ".".  USER may STATUS, DISCOVER, CALL, RESULT, EVENTS, WHOAMI; SYSOP may do
   everything, faults included.  Every command is logged with its MU and role, not its key. */
::method controlKeys
  expose ckeys
  if var("CKEYS") then return ckeys
  ckeys=.directory~new
  f=value("GRID_CONTROL_KEYS",,"ENVIRONMENT"); if f=="" then return ckeys
  st=.stream~new(f); if st~open("read")\=="READY:" then do; self~say("GRID", "", "CONTROL keys file unreadable; every control socket refuses"); ckeys["-"]="-"; return ckeys; end
  do while st~lines>0
    parse value st~linein with role hex .
    role=role~upper; if wordpos(role, "USER SYSOP")>0 & hex\=="" then ckeys[role]=hex~lower
  end
  st~close
  if ckeys~items==0 then ckeys["-"]="-"          /* a keys file with no usable key: nobody gets in */
  return ckeys
::method session unguarded private    /* unguarded: a session waits on its socket; holding the Grid's lock would stop the grid */
  use strict arg mu, c, keys
  signal on syntax name sessionError
  st=.stream~new("/dev/urandom"); ignore=st~open("read"); nonce=st~charin(, 32)~c2x~lower; st~close   /* a device: no position */
  if nonce~length\==64 then raise syntax 93.900 array("no 32 random bytes from /dev/urandom")
  ignore=c~send("CHALLENGE" nonce"0a"x)
  buf=""; role=""; t0=time("E")
  do forever
    if pos("0a"x, buf)=0 then do
      r=.array~of(c); w=.array~new; e=.array~new
      if c~select(r, w, e, 1)<1 then do; if time("E")-t0>30 then leave; iterate; end
      d=c~recv(4096); if d==.nil | d=="" then leave
      buf=buf||d; t0=time("E"); iterate
    end
    parse var buf line "0a"x buf
    line=line~strip("B", "0d"x" "); if line=="" then iterate
    if role=="" then do
      parse var line w1 rr tag .
      rr=rr~upper
      if w1~upper\=="AUTH" | \keys~hasIndex(rr) | rr=="-" then ok=0
      else ok=.HMACSHA512~verify(keys[rr], nonce, tag)
      if \ok then do
        self~say(mu, "", "CONTROL refused: authentication failed (role" rr~left(8)~strip")")
        ignore=c~send("ERR AUTH"||"0a"x"."||"0a"x); leave
      end
      role=rr; ignore=c~send("OK AUTH" role||"0a"x"."||"0a"x); iterate
    end
    verb=line~word(1)~upper; if verb=="KILL" | verb=="REVIVE" then if line~word(2)~upper=="SITE" then verb=verb "SITE"
    if verb=="WHOAMI" then ans=role "at" mu
    else if role\=="SYSOP" & wordpos(verb, "STATUS DISCOVER CALL RESULT EVENTS NSHRUN")=0 then do
      ans="ERR role" role "may not" verb~word(1)": SYSOP only"
      self~say(mu, "", "CONTROL refused" verb~word(1) "for role" role)
    end
    else do
      self~say(mu, "", "CONTROL" role verb~word(1))
      if self~virtual then ans=.local["GRID.SCHED"]~ask(mu":control:"role, line)
      else ans=self~command(mu":control:"role, line)
    end
    ignore=c~send(ans~string~strip("T", "0a"x)||"0a"x"."||"0a"x)
  end
  ignore=c~close
  return
sessionError:
  cc=condition("O"); self~say(mu, "", "CONTROL session error" cc["CODE"] cc["MESSAGE"]~string~left(80))
  ignore=c~close
::method ticker unguarded
  call gridEnrol "ticker"
  reply
  call gridEnter "ticker"
  numeric digits 20               /* gridNowT() has 10 digits: at the default 9 the once-a-second test fires every 10 s */
  last=0
  signal on syntax name died
  do while self~running
    self~mark("ticker")
    self~tick
    if gridNowT()>last then do; last=gridNowT(); self~views; self~dueRevivals; end
    call gridPause "ticker", 0.01  /* dev6: the upstream is ticked every 10 ms (was 100 ms): a link hop is not a wait */
  end
  call gridLeave "ticker"
  return
died:
  call gridLeave "ticker"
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
  return "0.1-dev34"
::method module_lastChanged class
  return "2026-12-14"
::attribute name get
::method init
  expose name mu loc incarnation grid parts dead root failedEarly
  use strict arg name, mu, loc, incarnation, grid, root=""
  parts=.directory~new; dead=.directory~new; failedEarly=.directory~new
  if root=="" then do      /* dev18: GRID_WORK, then TMPDIR, then /tmp (as the storage roots); an empty TMPDIR gave /grid-emu-roots */
    base=value("GRID_WORK",,"ENVIRONMENT"); if base=="" then base=value("TMPDIR",,"ENVIRONMENT"); if base=="" then base="/tmp"
    root=base"/grid-emu-roots/"name"."incarnation
  end
  if root~left(1)\=="/" then root="/tmp/grid-emu-roots/"name"."incarnation
  call mkdirs root
  pol=root"/mi.policy"                    /* NewShell's own policy: a grid peer may create files in root/shared only */
  call SysFileDelete pol                  /* dev18: lineout appends; a root left by an earlier run kept its old rules first */
  call lineout pol, "# MI policy, written by the MU for" name"; NewShell ShellSecurityManager"
  call lineout pol, "allow grid-peer FileSystem create" root"/shared"
  call lineout pol, "allow sysop FileSystem create" root"/shared"      /* dev18: MiShell principals: sysop may */
  call lineout pol, "allow sysop JobBoard submit *"                    /* write under shared/ and run plans; user reads */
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
::method log unguarded    /* dev27: unguarded: a µMI pool's worker threads log while this MI's thread waits on a wave */
  expose name grid
  use arg text
  grid~say(name, grid~zone(name), text)
::method start        /* reply: the caller carries on; this MI runs on its own thread */
  expose name mu loc incarnation grid parts sealer
  who=name"#"incarnation; call gridEnrol who          /* dev13: a participant in virtual time */
  reply
  call gridEnter who
  signal on syntax name miError          /* dev4: a thread never dies silently */
  numeric digits 18   /* dev4: gridNowT() has 10 digits; at the default 9 a second's tick compared equal, so beat ran about every 10 s */
  sealer=.AlchemyRTOHmacSealer~new("grid-emulator", grid~sealKey)
  /* dev21 (G7.1): the platform check before anything runs, then the declaration to the MU, as on a genuine MI */
  if \self~platformReady then do
    call gridLeave who
    return
  end
  if grid~isA(.Grid) then self~beater   /* dev6 (asked by the Boston Crab chat): a busy job step no longer starves the heartbeat */
  self~log("ALIVE at" loc "in" mu", incarnation" incarnation", service address MI."name", crypto" grid~provider)
  numeric digits 20               /* gridNowT() has 10 digits; found by another Claude chat (the dev1 heartbeat flake) */
  last=0
  do while grid~isAlive(name)
    if grid~isFrozen(name) then do; call gridPause who, 0.1; iterate; end
    grid~beat(name)
    do forever; m=grid~recv(name); if m==.nil then leave; self~handle(m); end
    do p over parts~allIndexes                /* dev16: an ACK held for a fresh view goes on once there is one */
      if parts[p]~hasIndex("heldAck") then if grid~viewAge<=2.5 then do; m=parts[p]["heldAck"]; parts[p]~remove("heldAck"); self~handle(m); end
    end
    busy=0
    do p over parts~allIndexes
      r=parts[p]
      if r["service"]==1 then do; busy=1; self~serviceTick(p, r); iterate; end   /* dev9; a backup is busy too: its ACK is a request's wait */
      if r["durable"]==1 then do; busy=1; self~durableTick(p, r); iterate; end
      if r["live"] & r["down"]\==1 & r["wait"]=="" & \r["app"]~finished & \self~minority then self~step(p, r)
      else if r["live"] & r["down"]\==1 & r["wait"]\=="" & r~hasIndex("sentAt") then if gridNowT()-r["sentAt"]>=3 then do
        r["sentAt"]=gridNowT()      /* no answer in 3 s: send the same image again; the backup answers a repeat */
        ignore=self~tell(p".SPARE", r["sentType"], p, r["sent"]~copy)
      end
    end
    if gridNowF()-last>=250000 then do; last=gridNowF(); self~beat; end   /* dev5: four times a second, so down is seen at 5.0-5.3 s */
    if busy then call gridPause who, 0.005; else call gridPause who, 0.1
  end
  self~stopJobs                     /* dev6: this MI is gone: its job threads stop where they wait */
  call gridLeave who
  return
miError:
  self~log("MI ERROR" self~conditionText(condition("O"))", this MI's thread has stopped")
  call gridLeave who
  self~stopJobs
  if condition("O")["CODE"]~string~left(2)=="4." & grid~isA(.Grid) then grid~threadDied(name, condition("O"))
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
  expose name grid parts incarnation
  use strict arg to, type, p, extra=.nil
  m=.directory~new; m["type"]=type; m["part"]=p; if parts~hasIndex(p) then m["label"]=parts[p]["label"]
  m["inc"]=incarnation                 /* dev16: the sender's incarnation, so a backup knows which incarnation it mirrors */
  if extra~isA(.directory) then do k over extra~allIndexes; m[k]=extra[k]; end
  return grid~send(name, to, m)
::method handle
  expose name mu loc incarnation grid parts sealer failedEarly
  use arg m
  t=m["type"]; p=m["part"]; if p==.nil then p=""; r=parts[p]
  if m~hasIndex("label") then if \grid~lawful(m["label"], name) then do; self~log("REFUSED" t p m["label"]": not lawful in zone" grid~zone(name)); return; end
  select
    when t=="SUBMIT" then self~place(m)
    when t=="NSH", m["verb"]=="run" then self~nshRun(m)   /* dev18: a proposal for this MI's MiShell */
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
    when t=="LEASE?" then do              /* dev31: the live asks this backup for a lease on a ONCE call */
      d=.directory~new; d["n"]=m["n"]; d["epoch"]=m["epoch"]; d["ok"]=0
      if r\==.nil then if \r["live"] & r["down"]\==1 & r["app"]~activationEpoch==m["epoch"] then do
        numeric digits 20
        d["ok"]=1; r["grantN"]=m["n"]; r["grantAt"]=gridNowT()
      end
      ignore=self~tell(m["from"], "LEASE", p, d)
      if d["ok"]==0 then self~log("LEASE REFUSED" p "call" m["n"] "to" m["from"] "at epoch" m["epoch"]": this MI does not hold it as backup at that epoch")
    end
    when t=="LEASE" then if r\==.nil then do      /* dev31: the backup's answer */
      if m["ok"]==1 & r["askN"]==m["n"] & r["live"] then do; r["gotN"]=m["n"]; r["gotEpoch"]=m["epoch"]; end
      else if m["ok"]\==1 & r["refused"]\==1 then do
        r["refused"]=1; self~log("FENCED" p "call" m["n"]": backup" m["from"] "refuses a lease at epoch" m["epoch"]"; the effect is not sent; this MI waits to stand down")
      end
    end
    when t=="RESOLVE" then do             /* dev30: an operator's answer for a HELD ONCE effect */
      a=m["answer"]~upper
      if r==.nil then self~log("RESOLVE" p a": this MI holds no such part")
      else if r["held"]=="" | r["held"]==.nil then self~log("RESOLVE" p a": nothing is held")
      else if wordpos(a, "DONE NOTDONE")=0 then self~log("RESOLVE" p a": the answer is DONE or NOTDONE")
      else do; r["resolution"]=a; self~log("RESOLVE" p "call" r["held"] a "(by" m["from"]")"); end
    end
    when t=="KILLUMI" then self~killUmi(m["from"])     /* dev30: a fault inside this MI's µMI, from outside it */
    when t=="HOST" then do
      signal on syntax name hostError
      service=.false; durable=.false      /* dev30: Rexx's & does not short-circuit; both are read below */
      if m["umi"]==1 then do              /* dev25: the job runs in this MI's µMI; this MI never parses or runs it */
        if m["service"]==1 then raise syntax 93.900 array("µMI: a resident service does not run in a µMI yet")
        service=.false; durable=.false
        pool=self~umiPool
        pt=m["umiProvide"]; if pt\==.nil then if pt\=="" then do   /* dev32: injected libraries and slots */
          pool~provideText(pt)
          self~log("UMI" p": this MI's µMIs are provisioned:" .UmiProvision~fromText(pt)~libraries~makeString("L", " ") "injected")
        end
        job=.UmiJob~new(pool, m["src"], m["className"], m["data"], m["rows"], p, m["umiDeadline"], self)
        if job~kind=="DURABLE" then do   /* dev30: a run(sf) job in the µMI (the µMI says; a backup's HOST carries no flag) */
          durable=.true; app=.DurablePart~new(p, name, m["role"])
          self~log("UMI" p": run(sf) job" m["className"] "runs in this MI's µMI (generation" job~host~gen"); each Storage Fabric call is a request to this MI")
        end
      end
      if m["umi"]==1 & \durable then do
        width=m["umiWidth"]; if \datatype(width, "W") then width=1
        width=max(1, min(width, pool~size))
        app=.ClusterPart~new(p, name, m["role"], 1, job~steps, job, width)
        if width=1 then self~log("UMI" p": job" m["className"] "runs in this MI's µMI (generation" job~host~gen"), never in this MI")
        else self~log("UMI" p": job" m["className"] "runs in waves of" width "steps on this MI's pool of" pool~size "µMIs; each wave is one RTO step")
      end
      if m["umi"]\==1 then do
        jpkg=.Package~new(m["className"], m["src"]~makeArray("0a"x))
        cls=jpkg~findClass(m["className"])
        if cls==.nil then raise syntax 93.900 array("class" m["className"] "is not in the job's source")
        /* dev6 (asked by the Boston Crab chat): the security manager is set on the handed class's methods only; a
           package the job requires runs without it.  That is now explicit: grant=A.cls,B.cls on the JOB line names
           the packages allowed to; with a grant list, any other required package refuses the job.  Without one,
           each required package is logged as running outside the manager (dev7 will refuse). */
        grants=m["grant"]; if grants==.nil then grants=""
        do rp over jpkg~importedPackages
          pn=filespec("N", rp~name)
          if grants=="" then self~log("SECURITY NOTE" m["job"] "("p"): requires" pn"; it runs outside the MI security manager (no grant= on the JOB line)")
          else if wordpos(pn~upper, grants~upper~changestr(",", " "))>0 then self~log("SECURITY GRANT" m["job"] "("p"):" pn "runs outside the MI security manager, granted on the JOB line")
          else raise syntax 98.900 array("MI security: the job requires" pn", which is not granted (grant=" grants")")
        end
        sm=.MiSecurityManager~new(self, m["className"], p, self~root)
        do sel over cls~methods(.nil)~allIndexes; ignore=cls~method(sel)~setSecurityManager(sm); end
        do sel over cls~class~methods(.nil)~allIndexes; mo=cls~class~method(sel); if mo\==.nil then if mo~package==cls~package then ignore=mo~setSecurityManager(sm); end
        job=cls~new(m["data"], m["rows"])
        if job~hasMethod("CONTEXT=") then job~context=self~context
        durable=gridDurableClass(cls)      /* dev6: a plain run(sf) job, journalled and replayed by the platform */
        service=gridServiceClass(cls)      /* dev9: a resident service: handle(request, world), effects, state */
        if m["service"]==1 & \service then raise syntax 93.900 array("class" m["className"] "is not a service: it has no handle method")
        if service & m["service"]\==1 then raise syntax 93.900 array("class" m["className"] "is a service: submit it with SERVICE, not JOB")
        if service then app=.ServicePart~new(p, name, m["role"])
        else if durable then app=.DurablePart~new(p, name, m["role"])
        else app=.ClusterPart~new(p, name, m["role"], 1, job~steps, job)
      end
      ignore=app~negotiateRole(m["role"], m["epoch"])
      signal off syntax
      r=m~copy; r["app"]=app; r["live"]=(m["role"]=="ACTIVE"); r["wait"]=""; r["spare"]=r["live"]; r["down"]=0; parts[p]=r
      if m["peer"]=="" | m["peer"]==.nil then r["spare"]=0
      if service then do
        r["service"]=1; r["durable"]=0; r["svc"]=job; r["queue"]=.array~new; r["susp"]=""; r["lastRespare"]=0
        r["svcState0"]=job~state~string; r["cache"]=.directory~new; r["loading"]=.directory~new
        if r["live"] then self~log("SERVING" p m["label"] "(resident service: a request is journalled to the backup before its reply), backup" m["peer"])
        else self~log("BACKUP " p m["label"] "for" m["peer"]" at epoch" m["epoch"]", holding the service's journal and state, serving nothing")
        return
      end
      if durable then do
        r["durable"]=1; r["jobObj"]=job; r["io"]=""; r["susp"]=""; r["lastRespare"]=0; r["finSent"]=0
        if r["live"] then do
          self~log("RUNNING" p m["label"] "(durable: run(sf), every Storage Fabric call journalled), backup" m["peer"])
          self~startJob(p, r)
          return
        end
      end
      if r["live"] then self~log("RUNNING" p m["label"] "("job~steps "steps), backup" m["peer"])
      else self~log("BACKUP " p m["label"] "for" m["peer"]" at epoch" m["epoch"]", holding state, running nothing")
      if \r["live"] & failedEarly~hasIndex(p) then do      /* FAILED came first: stand down now */
        r["down"]=1; r["failed"]=1; self~log("FAILED" p "on" failedEarly[p]": backup stands down, nothing to take over")
        failedEarly~remove(p)
      end
    end
    when r==.nil then if t=="FAILED" then failedEarly[p]=m["from"]   /* held until the part is hosted (Cornerman chat, dev4) */
    when t=="DELTA" | t=="BASELINE" then do
      if m["inc"]\==.nil then do; r["peerFrom"]=m["from"]; r["peerInc"]=m["inc"]; end   /* dev16 */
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
      /* dev22: a baseline at sequence 0 (the live lost its backup before its first commit) is refused by the replica,
         which already stands at 0 from its HOST: the same state.  It is taken as applied and acknowledged; before,
         the live resent it every 3 s for ever (platform.scn, a backup killed and revived during placement). */
      else if t=="BASELINE" & env~sequence==0 & r["applied"]==.nil then do
        r["applied"]=0; r["appliedEpoch"]=env~epoch
        ack=.directory~new; ack["seq"]=0; ignore=self~tell(p".LIVE", ackType, p, ack)
        self~log("<- BASELINE" p "from" m["from"]", state at step 0 (as hosted), backup is up")
      end
      else if t=="BASELINE" then self~log("NOT APPLIED BASELINE" p "from" m["from"]": sequence" env~sequence "epoch" env~epoch "(holding" r["applied"]"/"r["appliedEpoch"]")")   /* dev22: never silent */
    end
    when t=="REQ" then if r["service"]==1 then self~request(p, r, m)
    when t=="SFACK" & r["service"]==1 then if r["live"] & r["down"]\==1 then self~serviceSfAck(p, r, m)
    when t=="GOT" & r["service"]==1 then self~serviceGot(p, r, m)
    when t=="EFFACK" then do              /* the outside world confirms an effect of the request in hand */
      if r["service"]==1 & r~hasIndex("cur") then if r["cur"]["id"]==m["id"] & r["cur"]["phase"]=="effect-wait" then r["cur"]["acked"]+=1
    end
    when t=="ACK" & r["service"]==1 then if r["live"] & r["down"]\==1 & r["wait"]==m["seq"] then do; if self~stillLive(p, r, m) then self~serviceAck(p, r, m); end
    when t=="ACK" & r["durable"]==1 then if r["live"] & r["down"]\==1 & r["wait"]==m["seq"] then do; if self~stillLive(p, r, m) then self~durableAck(p, r, m); end
    when t=="SFACK" then if r["durable"]==1 & r["live"] & r["down"]\==1 then self~sfAck(p, r, m)
    when t=="ACK" then if r["live"] & r["down"]\==1 & r["wait"]==m["seq"] then do
      if \self~stillLive(p, r, m) then return
      r["wait"]=""
      if \r["app"]~commitMirrored(r["state"], m["seq"]) then do; self~log("COMMIT REFUSED" p "step" m["seq"]); return; end
      c=.directory~new; c["seq"]=m["seq"]; c["epoch"]=r["app"]~activationEpoch; ignore=self~tell(p".SPARE", "COMMIT", p, c)
      grid~committed(p, name, r["app"]~activationEpoch, m["seq"])     /* dev15: the split-brain audit */
      self~out(p, r)
      if m["seq"]//25=0 then self~log(p "step" m["seq"] "committed, mirrored to" m["from"])
    end
    when t=="COMMIT" then if \r["app"]~acceptReplayCommitAt(m["seq"], m["epoch"]) then self~log("REFUSED COMMIT" p "step" m["seq"] "epoch" m["epoch"]": FENCED or out of order")
    when t=="BASELINE_ACK" then if r["wait"]=="B" then do
      r["wait"]=""; r["spare"]=1; self~log("PAIRED" p "with backup" m["from"] "("grid~site(m["from"])")")
      if r["susp"]=="backup" then do; r["susp"]=""; self~log("RESUMED" p": a backup in another site holds the journal again"); end
      if r["lostIntent"]==1 then do       /* dev14: the call in hand had its intent out to the lost backup */
        r["lostIntent"]=0
        fin=0; if r["finSent"]==1 & r["state"]~isA(.directory) then fin=(r["state"]["fin"]==1)
        if fin then do; self~log("RESENT" p "finish intent to the new backup" m["from"]); self~intent(p, r, .nil); end
        else if r["cur"]~isA(.directory) then if r["cur"]["n"]>r["app"]~cN then do
          self~log("RESENT" p "call" r["cur"]["n"] "intent to the new backup" m["from"]": it was out to the lost one, never committed")
          self~intent(p, r, r["cur"])
        end
      end
    end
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
::method killUmi      /* dev30: SIGKILL this MI's first µMI, as a fault in the box would end it */
  expose umi
  use strict arg who
  if \var("UMI") then do; self~log("KILLUMI (by" who"): no µMI is running"); return; end
  if umi==.nil then do; self~log("KILLUMI (by" who"): no µMI is running"); return; end
  h=umi~host(1); pid=h~pid
  if \datatype(pid, "W") | pid<=0 then do; self~log("KILLUMI (by" who"): no µMI process is running now (native guest: a child exists only during an invocation)"); return; end   /* dev34: never kill(0) */
  ignore=SysKill(-pid, 9)
  self~log("KILLUMI (by" who"): µMI generation" h~gen "process group" pid "killed")
::method umiPool      /* dev25: this MI's µMIs; dev27: a pool (GRID_UMI_POOL, 6 by default), each started when first used */
  expose umi name
  if var("UMI") then if umi\==.nil then return umi
  n=value("GRID_UMI_POOL",,"ENVIRONMENT"); if \datatype(n, "W") then n=6
  umi=.UmiPool~new(name, n, self~root"/umi", self)
  return umi
/* the heartbeat on its own thread, as in process mode: a step that takes a second cannot make this MI look dead.
   A frozen MI does not beat (FREEZE stands for a stopped process); a killed MI's beater ends with it. */
::method beater unguarded
  expose name grid incarnation
  who="beat:"name"#"incarnation; call gridEnrol who
  reply
  call gridEnter who
  do while grid~isAlive(name) & grid~incarnation(name)==incarnation
    if \grid~isFrozen(name) then grid~beat(name)
    call gridPause who, 0.5
  end
  call gridLeave who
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
::method services unguarded  /* dev18: the MI runtime's answer to NewShell's mi~services */
  expose parts
  a=.array~new
  do p over parts~allIndexes~sort
    r=parts[p]; d=.directory~new; d["name"]=p
    if r["live"] then do; d["role"]="LIVE"; d["state"]="running"; end
    else do; d["role"]="SPARE"; d["state"]="following"; end
    if r["down"]==1 then d["state"]="stood-down"
    if r["failed"]==1 then d["state"]="failed"
    d["epoch"]=""; if r["app"]\==.nil then d["epoch"]=r["app"]~activationEpoch
    a~append(d)
  end
  return a
::method shell private       /* dev18: one MiShell for this MI incarnation, its policy and job store in the MI's root */
  expose root mishell
  if var("MISHELL") then return mishell
  .ShellPlatform~useProfile("MI")
  mishell=.MiShell~new(self, root"/mi.policy", root"/.newshell")
  return mishell
::method nshRun private
  expose name incarnation
  use arg m
  a=self~shell~answer(m["principal"]~string, m["arg"]~string)
  head=a["state"]; if a["jobs"]~items>0 then head=head "jobs:" a["jobs"]~makeString("L", ",")
  self~log("NSHRUN" m["id"] m["principal"] head)
  if m["replyBox"]\==.nil then do
    d=.directory~new; d["id"]=m["id"]; d["reply"]=head||"0a"x||a["text"]; d["epoch"]="i"incarnation
    ignore=self~tell(m["replyBox"], "REPLY", "", d)
  end
  else do l over a["text"]~makeArray("0a"x); self~log("NSHRUN" m["id"]":" l); end
::method platform unguarded   /* dev21: this MI's RexxOSPlatform (slot contract 1, platform rexxos-mi-emulated) */
  expose platform
  if \var("PLATFORM") then return .nil
  return platform
::method platformReady private /* dev21: write, load and check this MI's platform; declare it to the MU.  .false: do not start */
  expose name mu loc incarnation grid root platform
  platform=.GridMiPlatform~make(root, name, mu, incarnation, loc, grid~zone(name))
  bad=platform~check
  do b over bad; self~log("PLATFORM SLOT MISSING" b); end
  if bad~items>0 then do
    self~log("PLATFORM FAIL" bad~items "slot(s): not starting")
    grid~platformFailed(name, incarnation, bad~items)    /* its MU takes it out: no work is placed on it */
    if grid~isA(.GridProxy) then grid~endAll          /* its own process ends: nothing of it runs */
    return .false
  end
  do n over platform~notes; self~log("PLATFORM NOTE" n); end
  if grid~isA(.GridProxy) then do        /* one MI per process: the .local slots, as on a genuine MI */
    platform~fill
    .local["NEWSHELL.MI.RUNTIME"]=self    /* the emulator's runtime answers context and services itself */
    have=0; do s over .array~of("REXXOS.PLATFORM", "REXXOS.MI", "REXXOS.LABELS", "NEWSHELL.MI.RUNTIME"); if .local[s]\==.nil then have+=1; end
    self~log("PLATFORM LOCAL SLOTS" have"/4 in this MI process; NewShell profile" .ShellPlatform~profile)
  end
  self~log("PLATFORM READY" platform~summary "contract=".RexxOSPlatform~SLOTS)
  d=platform~descriptor
  decl=.directory~new
  decl["platform"]=d["platform"]; decl["platform_version"]=d["platform_version"]; decl["platform_slots"]=.GridMiPlatform~declaredSlots(name, d["slots"])
  decl["platform_arch"]=d["arch"]; decl["zone"]=platform~zone; decl["site"]=platform~identity["site"]
  grid~declare(name, incarnation, decl)
  return .true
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
    spare=self~pickSpare(m["label"], live, used, m["durable"]==1 | m["service"]==1); used~append(spare)
    d=.mutablebuffer~new; do k=(i-1)*per+1 to min(i*per, lines~items); d~append(lines[k]"0a"x); end
    grid~publish(p".LIVE", live, 1, name); grid~publish(p".SPARE", spare, 1, name)
    if m["service"]==1 then grid~publish("SVC."m["job"], live, 1, name)      /* dev9: the stable name its clients call */
    h=m~copy; h["data"]=d~string; h["epoch"]=1; h["type"]="HOST"; h["part"]=p
    h["role"]="REPLAY"; h["peer"]=live; if spare\=="" then ignore=grid~send(name, spare, h~copy)
    h["role"]="ACTIVE"; h["peer"]=spare
    if spare\=="" then h["spareInc"]=grid~incarnation(spare)   /* dev22: the backup's incarnation the HOST went to */
    ignore=grid~send(name, live, h~copy)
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
  use arg label, live, used, otherSiteOnly=.false
  last=3; if otherSiteOnly then last=1      /* dev6: a durable part's backup must be in another failure domain */
  do pass=1 to last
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
  r["state"]=state; r["wait"]=seq; r["sent"]=d; r["sentType"]="DELTA"; r["sentAt"]=gridNowT()
  if \self~tell(p".SPARE", "DELTA", p, d) then r["wait"]=""
  return
stepError:
  self~jobFailed(p, "step" app~cIdx+1, condition("O"), r["job"], r["label"], .true)
  return
/* dev6, the bulldozer test.  A durable part: the job's run(sf) on its own thread; each Storage Fabric call is
   journalled (intent through RTO2 to the backup in another site), then written to two sites, then marked done. */
::method startJob
  expose name
  use strict arg p, r
  app=r["app"]
  pl=.GridPlatform~new(app~cN, app~cDone, app~cChain); r["platform"]=pl; r["io"]=""; r["finSent"]=0
  if app~cN>0 then self~log("REPLAY" p": calls 1-"app~cDone "were done before the fault and return at once;" ,
    "call" app~cN "is" self~redoWord(app) "then the job carries on")
  pl~run(r["jobObj"])
  if gridVirtual() then pl~settle   /* dev13: the job runs until its first call (or its end) before this MI goes on */
::method redoWord
  use strict arg app
  if app~cDone>=app~cN then return "done too;"
  return "redone (its intent was committed; the write is idempotent);"
::method stopJobs
  expose parts umi
  if var("UMI") then if umi\==.nil then do; umi~stop; umi=.nil; end     /* dev25: this MI's µMI ends with it */
  do p over parts~allIndexes
    r=parts[p]; if r["platform"]\==.nil then r["platform"]~stop
  end
::method durableTick
  expose name grid
  use strict arg p, r
  if \r["live"] | r["down"]==1 | r["failed"]==1 then return
  if self~minority then return              /* dev15: in a minority a live holds */
  pl=r["platform"]; app=r["app"]
  numeric digits 20
  if pl~failure\==.nil then do
    c=pl~failure
    if c~isA(.string) then do; d=.directory~new; d["CODE"]="93.900"; d["MESSAGE"]=c; c=d; end
    self~jobFailed(p, "call" pl~calls, c, r["job"], r["label"], .true)
    return
  end
  if r["wait"]\=="" then do               /* an intent or a baseline is out: resend after 3 s, the backup answers a repeat */
    if r~hasIndex("sentAt") then if gridNowT()-r["sentAt"]>=3 then do
      r["sentAt"]=gridNowT(); ignore=self~tell(p".SPARE", r["sentType"], p, r["sent"]~copy)
    end
    return
  end
  if \r["spare"] then do                  /* protected work never runs without a backup in another site */
    if gridNowT()-r["lastRespare"]>=3 then do; r["lastRespare"]=gridNowT(); self~respare(p, r); end
    return
  end
  wait=3; if \grid~isA(.Grid) then wait=10      /* a silent node is tried elsewhere; process mode hops are slower */
  if r["io"]\=="" then do; if gridNowT()-r["ioAt"]>=wait then self~putTo(p, r); return; end
  if r["held"]\=="" & r["held"]\==.nil then do; self~heldTick(p, r); return; end      /* dev30: the HELD rule */
  if r["leaseWait"]\=="" & r["leaseWait"]\==.nil then do; self~leaseTick(p, r); return; end   /* dev31: the lease */
  if r["uncertainWait"]\=="" & r["uncertainWait"]\==.nil then do      /* dev31: waiting out a lease it granted */
    q=r["uncertainWait"]; r["uncertainWait"]=""; self~onceUncertain(p, r, q); return
  end
  q=pl~take
  if q==.nil then do
    if pl~finished & r["finSent"]==0 then self~intent(p, r, .nil)
    return
  end
  r["cur"]=q
  if q["n"]<=app~cN & q["op"]=="ONCE" then do; self~onceUncertain(p, r, q); return; end    /* dev30: never simply redone */
  if q["n"]<=app~cN then do; self~log("REDO" p "call" q["n"] q["name"]": intent committed before the fault, done not known"); self~perform(p, r, q); end
  else self~intent(p, r, q)
::method intent       /* write-ahead: call n's intent goes to the backup before storage is touched */
  expose sealer
  use strict arg p, r, q
  app=r["app"]
  if q==.nil then do; state=app~proposeFinish; r["finSent"]=1; end
  else state=app~proposeIntent(q["n"], q["chain"])
  seq=app~committedSequence+1; env=.AlchemyRTO~captureReplay(app, state, seq, app~committedSequence, sealer)
  d=.directory~new; d["env"]=env~toWire; d["seq"]=seq; d["epoch"]=app~activationEpoch
  r["state"]=state; r["wait"]=seq; r["sent"]=d; r["sentType"]="DELTA"; r["sentAt"]=gridNowT()
  if q\==.nil then self~trip(p, q["n"], "intent")
  ignore=self~tell(p".SPARE", "DELTA", p, d)
::method durableAck
  expose name grid
  use strict arg p, r, m
  app=r["app"]; r["wait"]=""
  if \app~commitMirrored(r["state"], m["seq"]) then do; self~log("COMMIT REFUSED" p "call" r["state"]["n"]); return; end
  if r["state"]["fin"]\==1 then self~trip(p, r["state"]["n"], "commit")
  if \grid~isAlive(name) then return        /* dev30: a killed MI does no more (its thread lived on here, and sent a ONCE) */
  c=.directory~new; c["seq"]=m["seq"]; c["epoch"]=app~activationEpoch; ignore=self~tell(p".SPARE", "COMMIT", p, c)
  grid~committed(p, name, app~activationEpoch, m["seq"])      /* dev15: the split-brain audit */
  if r["state"]["fin"]==1 then do
    d=.directory~new; d["seq"]=app~cN+1; d["acc"]="calls="app~cN; d["done"]=1; d["epoch"]=app~activationEpoch
    ignore=self~tell("JOB."r["job"], "OUT", p, d)
    self~log("FINISHED" p "after" app~cN "Storage Fabric calls, committed and mirrored to" m["from"])
    return
  end
  self~perform(p, r, r["cur"])
::method perform
  use strict arg p, r, q
  numeric digits 20
  if q["op"]=="ONCE" then do; self~performOnce(p, r, q); return; end    /* dev30 */
  r["io"]=q["n"]; r["acks"]=.directory~new; r["sentNodes"]=.directory~new
  if \r~hasIndex("bad") then r["bad"]=.directory~new
  self~putTo(p, r)
/* dev30, the HELD rule (architecture Tom Dyer; the same rule as NewShell's UNCERTAIN steps and migratable_job's
   START_PENDING_PLACEMENT_HELD).  A ONCE effect is done by the MI, never by a µMI, so only an MI that died between a
   ONCE call's committed intent and its done can leave its outcome unknown.  Its backup then does not send it again:
     - if the outside service answers CHECK for the effect's key, the backup asks, and the answer decides
       (RESOLVED ... by CHECK);
     - otherwise the part is HELD: it does nothing more until an operator says DONE (the effect happened: carry on)
       or NOTDONE (it did not: send it now), by RESOLVE mi part DONE|NOTDONE.
   GRID_NEGATIVE_CONTROL=redo-once redoes it as a create is redone; the outside audit must then find it twice. */
::method performOnce
  expose name grid
  use strict arg p, r, q
  key=p"#"q["n"]
  /* dev30: the intent is committed and the effect not yet sent.  dev31: once per call in this MI.  An MI process sleeps
     3 s at a trap point whether or not the MU still holds the trap, so after the lease round trip that sleep ran
     again and outlived every lease it was granted: the promoted live asked for ever (zombie_processes.scn). */
  if r["trippedN"]\==q["n"] then do; r["trippedN"]=q["n"]; self~trip(p, q["n"], "tosend"); end
  do while grid~isAlive(name) & grid~isFrozen(name); call SysSleep 0.1; end   /* dev31: a stopped process stops here */
  if \grid~isAlive(name) then return
  why=self~onceFence(p, r, q)              /* dev31: a lease from the backup, at the last moment */
  if why\=="" then do
    r["leaseWait"]=q
    if why~word(1)\=="asked" then self~log("FENCED" p "call" q["n"] "ONCE to" q["name"]":" why"; the effect is not sent")
    return
  end
  /* dev31: the last instruction before the effect.  A process stopped HERE, after its last check, can still send
     late: nothing inside an MI can prevent that.  Only the service can, by refusing an older epoch for the part
     (OUTSIDE target FENCE).  The trap phase "leased" puts a fault exactly here (zombie_leased.scn). */
  if r["leasedTrip"]\==q["n"] then do; r["leasedTrip"]=q["n"]; self~trip(p, q["n"], "leased"); end
  do while grid~isAlive(name) & grid~isFrozen(name); call SysSleep 0.1; end
  if \grid~isAlive(name) then return
  if \.GridOutside~send(q["name"], key, q["digest"], name, r["app"]~activationEpoch) then do
    self~log("REFUSED BY" q["name"] p "call" q["n"]": epoch" r["app"]~activationEpoch "is older than one it has taken for" p"; the effect did not happen here")
    r["refused"]=1; return
  end
  self~log("ONCE" p "call" q["n"]": the effect was sent to" q["name"] "(key" key")")
  self~trip(p, q["n"], "sent")
  if \grid~isAlive(name) then return
  self~callDone(p, r, q["n"], key)
/* dev31, the lease (architecture Tom Dyer: an MI may do an outside effect only while it knows it is still the live).
   A live that was stopped or cut off and then went on (a zombie) must not send a ONCE effect its backup may already
   have sent.  Storage writes are fenced by epoch at the Storage Fabric; an outside service may fence nothing.
   The live's own sense of time cannot decide it.  Two tries showed why (zombie_processes.scn): its heartbeat age is
   renewed by the first beat after it resumes, and its MU's service table learns of a takeover in the other site
   seconds later.  So the lease is granted by the one MI that could take over, the backup:
     - before each ONCE effect the live asks its backup for a lease on that call (LEASE?, its epoch);
     - the backup grants it only while it holds the replica at that epoch and has not taken over, and remembers the
       grant;
     - the live sends the effect only if the grant came back within LEASE seconds of its asking; else it asks again;
     - a backup that takes over with that call uncertain first waits out any lease it granted for it (LEASE plus a
       margin) before it asks CHECK or holds: an effect the old live sent under the lease has reached the service.
   Durations only, each on one clock; no clock is compared with another.  A zombie asks a backup that has become the
   live, and is refused.  GRID_NEGATIVE_CONTROL=no-lease sends with no lease; zombie.scn must then find the effect
   twice at the outside service. */
::constant LEASE 2
::constant LEASE_MARGIN 1
::method onceFence
  expose name grid
  use strict arg p, r, q
  if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="no-lease" then return ""
  numeric digits 20
  if \r["live"] | r["down"]==1 then return "this MI is no longer the live"
  if r["gotN"]==q["n"] & r["gotEpoch"]==r["app"]~activationEpoch then do
    if gridNowT()-r["askAt"]<self~LEASE then do; r["gotN"]=""; return ""; end      /* granted in time: one use */
  end
  r["gotN"]=""; r["askAt"]=gridNowT(); r["askN"]=q["n"]
  d=.directory~new; d["n"]=q["n"]; d["epoch"]=r["app"]~activationEpoch
  ignore=self~tell(r["peer"], "LEASE?", p, d)
  return "asked backup" r["peer"] "for a lease on it"
::method leaseTick       /* dev31: a ONCE call waiting for its lease: sent when granted in time, asked again when not */
  use strict arg p, r
  numeric digits 20
  q=r["leaseWait"]
  if \r["live"] | r["down"]==1 then do
    self~log("FENCED" p "call" q["n"]": this MI stood down; the call goes with the part to its new live"); r["leaseWait"]=""; return
  end
  if r["gotN"]==q["n"] then do; r["leaseWait"]=""; self~performOnce(p, r, q); return; end
  if r["refused"]==1 then return                         /* refused: it waits to stand down, and asks no more */
  if gridNowT()-r["askAt"]>=self~LEASE*2 then do        /* no grant: ask again (the backup may be slow, or gone) */
    if r["refused"]\==1 then self~log("LEASE" p "call" q["n"]": no grant from" r["peer"] "within" self~LEASE*2 "s; asking again")
    ignore=self~onceFence(p, r, q)
  end
::method callDone
  use strict arg p, r, n, value
  r["app"]~markDone(n); r["io"]=""
  d=.directory~new; d["seq"]=n; d["acc"]=value; d["done"]=0; d["epoch"]=r["app"]~activationEpoch
  ignore=self~tell("JOB."r["job"], "OUT", p, d)
  r["platform"]~complete(n, value)
  if gridVirtual() then r["platform"]~settle
  self~trip(p, n, "done")
::method onceUncertain
  use strict arg p, r, q
  key=p"#"q["n"]; target=q["name"]; r["cur"]=q
  if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="redo-once" then do
    self~log("REDO" p "call" q["n"] "ONCE to" target": NEGATIVE CONTROL, redone as a create would be"); self~performOnce(p, r, q); return
  end
  numeric digits 20                       /* dev31: first wait out any lease this MI granted on this call as backup */
  if r["grantN"]==q["n"] & r["grantAt"]\=="" & r["grantAt"]\==.nil then do
    left=r["grantAt"]+self~LEASE+self~LEASE_MARGIN-gridNowT()
    if left>0 then do
      if r["waitSaid"]\==q["n"] then do; r["waitSaid"]=q["n"]; self~log("WAITING" p "call" q["n"]": this MI granted the old live a lease on it" format(self~LEASE+self~LEASE_MARGIN-left,,1) "s ago; it decides after the lease and its margin run out"); end
      r["uncertainWait"]=q; return
    end
    r["grantAt"]=""
  end
  if .GridOutside~canCheck(target) then do
    if .GridOutside~has(target, key) then do
      self~log("RESOLVED" p "call" q["n"] "by CHECK at" target": key" key "is there, the effect happened; not sent again")
      self~callDone(p, r, q["n"], key)
    end
    else do
      self~log("RESOLVED" p "call" q["n"] "by CHECK at" target": key" key "is not there, the effect did not happen; sent now")
      self~performOnce(p, r, q)
    end
    return
  end
  r["held"]=q["n"]; r["resolution"]=""
  self~log("HELD" p "call" q["n"]": a ONCE effect to" target "(key" key") had its intent committed before the fault and its outcome is unknown; it is not sent again; the part waits for RESOLVE DONE or NOTDONE")
::method heldTick
  use strict arg p, r
  a=r["resolution"]; if a=="" | a==.nil then return
  q=r["cur"]; key=p"#"q["n"]; r["held"]=""; r["resolution"]=""
  if a=="DONE" then do
    self~log("RESOLVED" p "call" q["n"] "by the operator: the effect happened (key" key"); not sent again; the part carries on")
    self~callDone(p, r, q["n"], key)
  end
  else do
    self~log("RESOLVED" p "call" q["n"] "by the operator: the effect did not happen; sent now")
    self~performOnce(p, r, q)
  end
/* two Storage Fabric nodes in two sites, lawful for the label, that this MI sees up; its own site first */
::method putTo
  expose name grid
  use strict arg p, r
  numeric digits 20
  q=r["cur"]; now=gridNowT()
  do n over r["sentNodes"]~allIndexes             /* asked 3 s ago and silent: not counted, try elsewhere */
    if \r["acks"]~hasIndex(grid~site(n)) then r["bad"][n]=now
  end
  r["sentNodes"]=.directory~new; r["ioAt"]=now
  have=.directory~new; do s over r["acks"]~allIndexes; have[s]=1; end
  want=2-have~items; picked=.array~new
  do pass=1 to 2 while picked~items<want
    do sn over grid~storageNodes
      if picked~items>=want then leave
      st=grid~site(sn)
      if pass=1 & st\==grid~site(name) then iterate
      if have~hasIndex(st) | \grid~lawful(r["label"], sn) | \grid~isAlive(sn) | grid~age(name, sn)>=5 then iterate
      if r["bad"]~hasIndex(sn) then if now-r["bad"][sn]<10 then iterate
      skip=0; do x over picked; if grid~site(x)==st then skip=1; end
      if skip then iterate
      picked~append(sn)
    end
  end
  if picked~items<want then do
    if r["susp"]\=="storage" then self~log("SUSPENDED" p r["label"] "at call" q["n"]": no lawful second site for its Storage Fabric write is up; holding, not leaving the zone")
    r["susp"]="storage"
    if picked~items=0 then return
  end
  i=0
  do sn over picked
    i+=1
    m=.directory~new; m["obj"]=q["name"]; m["data"]=q["data"]; m["digest"]=q["digest"]; m["call"]=q["n"]
    m["epoch"]=r["app"]~activationEpoch
    r["sentNodes"][sn]=1
    ignore=self~tell(sn, "PUT", p, m)
    if i=1 & picked~items>1 then self~trip(p, q["n"], "write")
  end
::method sfAck
  expose name grid
  use strict arg p, r, m
  if r["io"]\==m["call"] then return
  st=m["status"]
  if st=="FENCED" then do
    r["down"]=1; r["live"]=0; r["platform"]~stop
    self~log("STALE:" p "write fenced by" m["node"]"; this MI stands down at epoch" r["app"]~activationEpoch)
    return
  end
  if st=="CONFLICT" | st=="CORRUPT" then do
    self~log("FAIL" p "call" m["call"] m["obj"]": storage" st "at" m["node"]); return
  end
  if st\=="STORED" & st\=="PRESENT" then return
  /* dev8 (REQ-00009569): an ACK counts only for exactly this call's object, digest and owner epoch, and only while
     the incarnation that gave it (name#n) still stands: a site destroyed and rebuilt since its ACK holds nothing. */
  q=r["cur"]
  if m["obj"]\==q["name"] | m["digest"]\==q["digest"] | m["epoch"]\=r["app"]~activationEpoch then do
    self~log("IGNORED SFACK for" p "call" m["call"] "from" m["key"]": object, digest or epoch is not this call's"); return
  end
  r["acks"][m["site"]]=m["key"]
  o=.StorageObject~new(.StorageRef~new(q["name"], q["digest"]), q["name"], 0)
  keys=""; lost=0
  do s over r["acks"]~allIndexes
    k=r["acks"][s]; st="AVAILABLE"
    live=grid~storageLive(k)
    /* negative control: with GRID_NEGATIVE_CONTROL=stale-acks the check is skipped and the admission audit must fail */
    if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="stale-acks" then live=.true
    if \live then do; st="OFFLINE"; r["acks"]~remove(s); lost=1; self~log("ACK from" k "no longer counts: that incarnation is gone"); end
    else keys=keys k
    o~addLocation(.StorageLocation~new("storage.fabric.emulator", k":"q["name"], "", st, "", .true, q["digest"], "SAFE", "STABLE", k, "emulator", s, s))
  end
  if r["acks"]~items=1 then self~trip(p, r["io"], "ack1", m["site"])
  if \.StorageReplicaPolicy~new~assess(o, .StorageReplicaRequirement~new(2, 0, 2, 2))~satisfied then do
    if lost then do                           /* a lost copy: ask another site at once */
      r["sentNodes"]=.directory~new; r["ioAt"]=0
    end
    return
  end
  /* the audit checks this against when each incarnation was destroyed */
  numeric digits 24
  self~log("ADMITTED" p "call" r["io"] "at" keys~strip "t="gridNowF())
  numeric digits 9
  n=r["io"]
  self~trip(p, n, "stored")
  if \grid~isAlive(name) then return
  r["app"]~markDone(n); r["io"]=""
  if r["susp"]=="storage" then do; r["susp"]=""; self~log("RESUMED" p "at call" n": two lawful sites hold its writes again"); end
  d=.directory~new; d["seq"]=n; d["acc"]=m["obj"]; d["done"]=0; d["epoch"]=r["app"]~activationEpoch
  ignore=self~tell("JOB."r["job"], "OUT", p, d)
  if n//100=0 then self~log(p "call" n m["obj"] "admitted at" r["acks"]~allItems~sort~makeString("L", " ")~strip)
  r["platform"]~complete(n, m["obj"])
  if gridVirtual() then r["platform"]~settle      /* dev13: lockstep with the job: it posts its next call first */
  self~trip(p, n, "done")       /* dev7 (REQ-00009517): after the ACK to the job, before its next call */
/* dev9, resident services (GridService.cls says what the platform promises).  Trap phases, for AT part id:phase:
   received (taken off the queue), intent (EXTERNAL: intent committed, handle not yet run), executed (handle has
   run and the outside world has confirmed its effects; the result is not yet journalled), ack1 (dev12: the first
   copy of its writes acknowledged, none admitted; @acksite is that copy's site), stored (dev10: its
   writes are at two sites; the result is not yet journalled), committed (the backup holds the result;
   the client is not yet answered), replied. */
::method request
  expose name grid
  use strict arg p, r, m
  if \r["live"] | r["down"]==1 | r["failed"]==1 then return      /* not the live: the client asks again by name */
  id=m["id"]~string; app=r["app"]
  if id=="" | id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.")\=0 then do
    self~log("REFUSED REQ" p "from" m["from"]": a request id is letters, digits, - _ . only"); return
  end
  if app~hasResult(id) then do
    if \r["spare"] then return           /* no backup in another site: even an answer from the journal waits */
    d=.directory~new; d["id"]=id; d["reply"]=app~result(id); d["digest"]=app~stateDigest; d["epoch"]=app~activationEpoch; d["dup"]=1
    ignore=self~tell(m["from"], "REPLY", p, d)
    self~log("DUPLICATE" p "request" id "from" m["from"]": answered from the journal, not run again")
    return
  end
  if r~hasIndex("cur") then if r["cur"]["id"]==id then return
  do q over r["queue"]; if q["id"]==id then return; end
  r["queue"]~append(m)
::method serviceTick
  expose name grid
  use strict arg p, r
  if \r["live"] | r["down"]==1 | r["failed"]==1 then return
  if self~minority then return              /* dev15: in a minority a live holds */
  numeric digits 20
  if r["wait"]\=="" then do               /* a record or a baseline is out: resend after 3 s, the backup answers a repeat */
    if r~hasIndex("sentAt") then if gridNowT()-r["sentAt"]>=3 then do
      r["sentAt"]=gridNowT(); ignore=self~tell(p".SPARE", r["sentType"], p, r["sent"]~copy)
    end
    return
  end
  if \r["spare"] then do                  /* a service never answers without a backup in another site */
    if gridNowT()-r["lastRespare"]>=3 then do; r["lastRespare"]=gridNowT(); self~respare(p, r); end
    return
  end
  if r["loading"]~items>0 then do         /* dev10: after a takeover, the objects the journal points at come first */
    if gridNowT()-r["loadAt"]>=3 then self~serviceLoad(p, r)
    return
  end
  if r~hasIndex("cur") then do
    c=r["cur"]
    if c["phase"]=="store-wait" then do; if gridNowT()-c["storeAt"]>=self~storeWait then self~serviceStore(p, r); return; end
    if c["phase"]=="effect-wait" then do  /* handle has run; the outside world confirms each effect, as a far end does */
      if c["acked"]>=c["sentCount"] then do
        self~trip(p, c["id"], "executed"); if \grid~isAlive(name) then return
        self~serviceAfterEffects(p, r)
      end
      else if gridNowT()-c["effectAt"]>=5 then do
        /* no confirmation: the live itself cannot know.  The request is answered UNCERTAIN and its state change
           is dropped, exactly as after a takeover; the effect is not sent again. */
        self~log("UNCERTAIN" p "request" c["id"]": the outside world did not confirm its effect in 5 s; it is not sent again")
        app=r["app"]; back=r["svcState0"]; if app~hasState then back=app~cState
        r["svc"]~state=back; c["reply"]="UNCERTAIN"; c["newState"]=back; c["phase"]="result-wait"
        c["writes"]=.array~new; c["ptrs"]=""     /* its writes are dropped with its state change */
        self~servicePropose(p, r)
      end
      return
    end
    /* the backup changed while this record was out: propose it again */
    if c["phase"]=="intent-wait" | c["phase"]=="result-wait" then self~servicePropose(p, r)
    return
  end
  if r["queue"]~items=0 then return
  m=r["queue"][1]; r["queue"]~delete(1)
  c=.directory~new; c["id"]=m["id"]~string; c["payload"]=m["payload"]; c["from"]=m["from"]; c["phase"]="new"
  r["cur"]=c
  self~trip(p, c["id"], "received"); if \grid~isAlive(name) then return
  signal on syntax name failed
  c["effects"]=r["svc"]~effects(c["payload"])~string~upper
  signal off syntax
  if c["effects"]=="EXTERNAL" then do; c["phase"]="intent-wait"; self~servicePropose(p, r); end
  else self~serviceExecute(p, r)
  return
failed:
  self~jobFailed(p, "request" c["id"], condition("O"), r["job"], r["label"], .true)
::method servicePropose
  expose sealer
  use strict arg p, r
  numeric digits 20
  c=r["cur"]; app=r["app"]
  if c["phase"]=="intent-wait" then state=app~proposeIntent(c["id"])
  else state=app~proposeResult(c["id"], c["reply"], c["newState"], c["ptrs"])
  seq=app~committedSequence+1; env=.AlchemyRTO~captureReplay(app, state, seq, app~committedSequence, sealer)
  d=.directory~new; d["env"]=env~toWire; d["seq"]=seq; d["epoch"]=app~activationEpoch
  r["state"]=state; r["wait"]=seq; r["sent"]=d; r["sentType"]="DELTA"; r["sentAt"]=gridNowT()
  ignore=self~tell(p".SPARE", "DELTA", p, d)
::method serviceExecute
  expose name grid
  use strict arg p, r
  c=r["cur"]
  signal on syntax name failed
  world=.GridWorld~new(c["effects"]=="EXTERNAL", c["id"], r["cache"])
  c["reply"]=r["svc"]~handle(c["payload"], world)~string
  c["newState"]=r["svc"]~state~string
  c["writes"]=world~writes; c["ptrs"]=""
  signal off syntax
  n=0
  do e over world~sent                    /* the effects go out now; the result is not yet in the journal */
    x=.directory~new; x["key"]=e[1]; x["text"]=e[2]; x["id"]=c["id"]; n+=1
    ignore=self~tell("WORLD."r["job"], "EFFECT", p, x)
  end
  if n>0 then do                          /* wait for the outside world to confirm them (serviceTick) */
    numeric digits 20
    c["phase"]="effect-wait"; c["sentCount"]=n; c["acked"]=0; c["effectAt"]=gridNowT()
    return
  end
  self~trip(p, c["id"], "executed"); if \grid~isAlive(name) then return
  self~serviceAfterEffects(p, r)
  return
failed:
  self~jobFailed(p, "request" c["id"], condition("O"), r["job"], r["label"], .true)
/* dev10: the request's writes become immutable objects at two lawful sites before its result is journalled */
::method serviceAfterEffects
  expose name grid
  use strict arg p, r
  c=r["cur"]
  if c["writes"]~items=0 then do; c["phase"]="result-wait"; self~servicePropose(p, r); return; end
  objs=.directory~new; e=r["app"]~activationEpoch
  do w over c["writes"]
    key="SVC."r["job"]"/"w[1]"@"c["id"]".e"e
    o=.directory~new; o["name"]=w[1]; o["data"]=w[2]; o["digest"]=.CryptoHash~hashString(w[2], "SHA256")~lower
    o["acks"]=.directory~new; objs[key]=o
  end
  c["objs"]=objs; c["phase"]="store-wait"; c["bad"]=.directory~new
  self~serviceStore(p, r)
::method storeWait
  expose grid
  if grid~isA(.Grid) then return 3
  return 10
::method serviceStore
  expose name grid
  use strict arg p, r
  numeric digits 20
  c=r["cur"]; now=gridNowT(); c["storeAt"]=now; short=0
  do key over c["objs"]~allIndexes
    o=c["objs"][key]
    if o["acks"]~items>=2 then iterate
    if o~hasIndex("asked") then do n over o["asked"]~allIndexes; if \o["acks"]~hasIndex(grid~site(n)) then c["bad"][n]=now; end
    o["asked"]=.directory~new
    want=2-o["acks"]~items; picked=.array~new
    if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="single-copy" then want=1-o["acks"]~items
    do pass=1 to 2 while picked~items<want
      do sn over grid~storageNodes
        if picked~items>=want then leave
        st=grid~site(sn)
        if pass=1 & st\==grid~site(name) then iterate
        if o["acks"]~hasIndex(st) | \grid~lawful(r["label"], sn) | \grid~isAlive(sn) | grid~age(name, sn)>=5 then iterate
        if c["bad"]~hasIndex(sn) then if now-c["bad"][sn]<10 then iterate
        skip=0; do x over picked; if grid~site(x)==st then skip=1; end
        if skip then iterate
        picked~append(sn)
      end
    end
    if picked~items<want then short=1
    do sn over picked
      m=.directory~new; m["obj"]=key; m["data"]=o["data"]; m["digest"]=o["digest"]; m["call"]=c["id"]
      m["epoch"]=r["app"]~activationEpoch; o["asked"][sn]=1
      ignore=self~tell(sn, "PUT", p, m)
    end
  end
  if short then do
    if r["susp"]\=="storage" then self~log("SUSPENDED" p r["label"] "at request" c["id"]": no lawful second site for its Storage Fabric write is up; holding, not leaving the zone")
    r["susp"]="storage"
  end
::method serviceSfAck
  expose name grid
  use strict arg p, r, m
  if \r~hasIndex("cur") then return
  c=r["cur"]; if c["phase"]\=="store-wait" then return
  o=c["objs"][m["obj"]]; if o==.nil then return
  st=m["status"]
  if st=="FENCED" then do
    r["down"]=1; r["live"]=0
    self~log("STALE:" p "write fenced by" m["node"]"; this MI stands down at epoch" r["app"]~activationEpoch)
    return
  end
  if st\=="STORED" & st\=="PRESENT" then do; self~log("FAIL" p "request" c["id"] m["obj"]": storage" st "at" m["node"]); return; end
  if m["digest"]\==o["digest"] | m["epoch"]\=r["app"]~activationEpoch then return
  first=(c["anyAck"]\==1); c["anyAck"]=1
  o["acks"][m["site"]]=m["key"]
  if first then do              /* dev12: the request's first copy acknowledged, none admitted yet */
    self~trip(p, c["id"], "ack1", m["site"]); if \grid~isAlive(name) then return
  end
  do s over o["acks"]~allIndexes             /* an ACK counts while its incarnation stands (dev8) */
    if \grid~storageLive(o["acks"][s]) then do; o["acks"]~remove(s); self~log("ACK from" m["key"] "no longer counts: that incarnation is gone"); end
  end
  /* negative control: GRID_NEGATIVE_CONTROL=single-copy stores one copy and counts it; a site lost after the result is
     journalled then takes the only copy, and the new live can never load it: the scenario must fail */
  if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="single-copy" then do
    if o["acks"]~items<1 then return
    keys=o["acks"]~allItems~makeString("L", " ")
  end
  else do
  if o["acks"]~items<2 then return
  ro=.StorageObject~new(.StorageRef~new(m["obj"], o["digest"]), m["obj"], 0); keys=""
  do s over o["acks"]~allIndexes
    k=o["acks"][s]; keys=keys k
    ro~addLocation(.StorageLocation~new("storage.fabric.emulator", k":"m["obj"], "", "AVAILABLE", "", .true, o["digest"], "SAFE", "STABLE", k, "emulator", s, s))
  end
  if \.StorageReplicaPolicy~new~assess(ro, .StorageReplicaRequirement~new(2, 0, 2, 2))~satisfied then return
  end
  numeric digits 24
  self~log("ADMITTED" p "call" m["obj"] "at" keys~strip "t="gridNowF())
  numeric digits 9
  need=2; if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="single-copy" then need=1
  do key over c["objs"]~allIndexes; if c["objs"][key]["acks"]~items<need then return; end
  ps=""; do key over c["objs"]~allIndexes; ps=ps c["objs"][key]["name"]"="key":"c["objs"][key]["digest"]; end
  c["ptrs"]=ps~strip
  if r["susp"]=="storage" then do; r["susp"]=""; self~log("RESUMED" p "at request" c["id"]": two lawful sites hold its writes again"); end
  self~trip(p, c["id"], "stored"); if \grid~isAlive(name) then return
  c["phase"]="result-wait"
  self~servicePropose(p, r)
/* dev10: after a takeover, every object the journal points at is read back from a standing storage node */
::method serviceLoad
  expose name grid
  use strict arg p, r
  numeric digits 20
  if r["loadAt"]=0 then r["loadFrom"]=gridNowT()
  else if gridNowT()-r["loadFrom"]>=10 & r["loadWarned"]\==1 then do
    r["loadWarned"]=1
    self~log("LOAD WAITING" p":" r["loading"]~items "object(s) the journal points at are on no standing node; requests wait (offline, not lost)")
  end
  r["loadAt"]=gridNowT()
  do nm over r["loading"]~allIndexes
    parse value r["loading"][nm] with key dg
    do sn over grid~storageNodes
      if \grid~isAlive(sn) | \grid~lawful(r["label"], sn) then iterate
      m=.directory~new; m["obj"]=key; m["digest"]=dg; m["name"]=nm
      ignore=self~tell(sn, "GET", p, m)
    end
  end
::method serviceGot
  expose name grid
  use strict arg p, r, m
  nm=m["name"]; if nm==.nil then return
  if \r["loading"]~hasIndex(nm) then return
  parse value r["loading"][nm] with key dg
  if m["obj"]\==key | \m["found"] then return
  if .CryptoHash~hashString(m["data"], "SHA256")~lower\==dg then return
  r["cache"][nm]=m["data"]; r["loading"]~remove(nm)
  if r["loading"]~items=0 then self~log("LOADED" p": every object the journal points at is read back from the Storage Fabric;" r["cache"]~items "objects")
::method serviceAck
  expose name grid
  use strict arg p, r, m
  app=r["app"]; c=r["cur"]; r["wait"]=""
  if \app~commitMirrored(r["state"], m["seq"]) then do; self~log("COMMIT REFUSED" p "request" c["id"]); return; end
  x=.directory~new; x["seq"]=m["seq"]; x["epoch"]=app~activationEpoch; ignore=self~tell(p".SPARE", "COMMIT", p, x)
  grid~committed(p, name, app~activationEpoch, m["seq"])      /* dev15: the split-brain audit */
  if c["phase"]=="intent-wait" then do
    self~trip(p, c["id"], "intent"); if \grid~isAlive(name) then return
    self~serviceExecute(p, r)
    return
  end
  if c["reply"]\=="UNCERTAIN" then do w over c["writes"]; r["cache"][w[1]]=w[2]; end   /* dev10 */
  self~trip(p, c["id"], "committed"); if \grid~isAlive(name) then return
  d=.directory~new; d["id"]=c["id"]; d["reply"]=c["reply"]; d["digest"]=app~stateDigest; d["epoch"]=app~activationEpoch; d["dup"]=0
  ignore=self~tell(c["from"], "REPLY", p, d)
  if app~cN//50=0 then self~log(p "request" c["id"] "answered:" app~cN "in the journal, mirrored to" m["from"])
  r~remove("cur")
  self~trip(p, c["id"], "replied")
/* the backup takes over: its state is the journal's; intents with no result are answered UNCERTAIN; the name moves */
::method serviceTakeOver
  expose name grid
  use strict arg p, r, e
  app=r["app"]
  if app~hasState then r["svc"]~state=app~cState
  r["cache"]=.directory~new; r["loading"]=.directory~new; r["loadAt"]=0; r["loadWarned"]=0   /* dev10 */
  ps=app~pointers; do nm over ps~allIndexes; r["loading"][nm]=ps[nm]; end
  do id over app~resolveUncertain
    self~log("UNCERTAIN" p "request" id": its intent is in the journal and its result is not; its external effect may or may not have happened and is not repeated")
  end
  r["queue"]=.array~new; r~remove("cur"); r["susp"]=""; r["lastRespare"]=0
  ignore=grid~publish("SVC."r["job"], name, e, name)
  self~log("SERVING" p "at epoch" e": SVC."r["job"] "is here now," app~cN "requests in the journal")
::method trip
  expose name grid
  use strict arg p, n, phase, extra=""
  grid~trip(p, n, phase, name, extra)
::method out
  use arg p, r
  app=r["app"]; d=.directory~new; d["seq"]=app~cIdx; d["acc"]=app~cAcc; d["done"]=app~finished; d["epoch"]=app~activationEpoch
  if app~hasMethod("WAVEFIRST") then d["first"]=app~waveFirst      /* dev27: a wave commits several steps at once */
  ignore=self~tell("JOB."r["job"], "OUT", p, d)
  if app~finished then self~log("FINISHED" p "at step" app~cIdx)
::method beat         /* heartbeats as this MI's MU sees them: an MI not seen for 5 seconds is down */
  expose name grid dead parts minority
  if \var("MINORITY") then minority=0
  /* dev15, quorum (architecture Tom Dyer; asked by the IMAP chat, REQ-00010177): this MI counts the MIs it can see
     (itself included; seen within 3 s) against the grid's whole membership.  Without a majority it is in a
     minority: its live parts hold (no new work, no new backup) and none of its backups takes over.  The majority side
     is the only side that can promote, and a backup there needs the live unseen for 5 s: the live has held for at
     least 2 s by then.  GRID_NEGATIVE_CONTROL=no-quorum turns this off (the split-brain audit must then fail). */
  parse value self~quorum with seenN quorumN allN .
  if seenN<quorumN & \minority then do
    minority=1
    self~log("QUORUM LOST: sees" seenN "of" allN "MUs (a majority is" quorumN"); live parts hold, no new backup, no takeover")
  end
  else if seenN>=quorumN & minority then do; minority=0; self~log("QUORUM BACK: sees" seenN "of" allN "MUs"); end
  do p over parts~allIndexes       /* a deposed live: the service has moved on, so it stands down */
    r=parts[p]
    now=grid~resolve(p".LIVE", name)      /* stand down for a newer epoch in the service table */
    /* dev14: or for the same epoch held by another MI: two backups promoted to one epoch, and the table took the
       other's.  The table is the authority; this MI was never the live at that epoch. */
    if r["live"] & r["down"]\==1 & now\==name & now\==p".LIVE"~upper & grid~liveEpoch(p".LIVE", name)>=r["app"]~activationEpoch then do
      r["down"]=1; r["live"]=0
      if r["durable"]==1 then r["platform"]~stop
      self~log("STALE:" p "is now live on" grid~resolve(p".LIVE", name)"; this MI stands down at epoch" r["app"]~activationEpoch)
    end
  end
  do u over grid~mis
    if u==name then iterate
    /* dev22: a backup killed and revived inside the heartbeat window never looked down: its new incarnation holds
       nothing, and the live waited for its baseline ACK for ever (found by platform.scn once Queue Fabric ran over
       XTP: the slower submission put the placement between the kill and the revive).  The live now compares the
       backup's incarnation with the one its HOST went to. */
    do p over parts~allIndexes
      r=parts[p]; if r["peer"]\==u | r["down"]==1 | \r["live"] | r["spareInc"]==.nil then iterate
      if grid~incarnation(u)==r["spareInc"] then iterate
      self~log(p "lost its backup" u": it came back as incarnation" grid~incarnation(u)", which holds nothing (the HOST went to incarnation" r["spareInc"]")")
      if r["durable"]==1 & datatype(r["wait"], "W") then r["lostIntent"]=1
      r["spare"]=0; r["wait"]=""; r~remove("spareInc")
      if \minority then self~respare(p, r)
    end
    age=grid~age(name, u)
    if age<5 then do; if dead~hasIndex(u) then do; dead~remove(u); self~log("SEES" u "again"); end; iterate; end
    if dead~hasIndex(u) then iterate
    dead[u]=1; self~log("NO HEARTBEAT from" u "for" format(age,,1)"s: down")
    do p over parts~allIndexes         /* a live whose backup is down takes a new one */
      r=parts[p]; if r["peer"]\==u | r["down"]==1 | \r["live"] then iterate
      self~log(p "lost its backup" u)
      /* dev14: an intent out to the lost backup is sent again to the new one once it holds the baseline */
      if r["durable"]==1 & datatype(r["wait"], "W") then r["lostIntent"]=1
      r["spare"]=0; r["wait"]=""
      if \minority then self~respare(p, r)   /* dev15: in a minority the new backup waits for the majority */
    end
  end
  /* dev14: a backup takes over when the MI holding the live is down, on every beat (not only at the moment that MI
     was first seen down), and only if it is the CURRENT backup in the service table.  A backup the live replaced
     (it was frozen or cut off while the live took another) holds old state and must never promote.  The holder is
     read from the table, not from the backup's own record of its peer: a backup baselined by two lives (one of
     them deposed) recorded the wrong one and promoted for neither. */
  do p over parts~allIndexes
    r=parts[p]; if r["live"] | r["down"]==1 | r["failed"]==1 then iterate
    holder=grid~resolve(p".LIVE", name)
    if holder==name | holder==p".LIVE"~upper then iterate
    /* dev16: the live is gone if it is down, or if it came back as a new incarnation (a rebuilt site): the name is the
       same, the MI is empty, and nothing runs the part (found by the no-witness control in witness.scn) */
    reborn=0
    if \dead~hasIndex(holder) & r["peerFrom"]==holder & r["peerInc"]\==.nil then reborn=(grid~incarnation(holder)\==r["peerInc"])
    if \dead~hasIndex(holder) & \reborn then iterate
    if reborn & r["rebornSaid"]\==holder grid~incarnation(holder) then do
      r["rebornSaid"]=holder grid~incarnation(holder)
      self~log("LIVE GONE" p": the live" holder "came back as incarnation" grid~incarnation(holder)", which holds nothing (this backup mirrored incarnation" r["peerInc"]")")
    end
    if minority then do                   /* dev15: a backup in a minority never takes over */
      if r["minoritySaid"]\==holder then do; r["minoritySaid"]=holder; self~log("NOT PROMOTED" p": the live" holder "is down, but this MI is in a minority"); end
      iterate
    end
    if grid~resolve(p".SPARE", name)\==name then do
      if r["notSpareSaid"]\==holder then do; r["notSpareSaid"]=holder; self~log("NOT PROMOTED" p": the live" holder "is down, but the current backup is" grid~resolve(p".SPARE", name)", not this MI"); end
      iterate
    end
    e=r["app"]~activationEpoch+1
    if \r["app"]~promote(e) then iterate
    if \grid~publish(p".LIVE", name, e, name) then do      /* threads mode: the table refused (another MI holds epoch e) */
      r["down"]=1; self~log("PROMOTION REFUSED" p "at epoch" e": the service table gave it to" grid~resolve(p".LIVE", name)"; this MI stands down")
      iterate
    end
    r["live"]=1; r["wait"]=""
    self~log("PROMOTED: now RUNNING" p "at epoch" e "from committed step" r["app"]~cIdx)
    /* dev22: the committed step's output went from the old live after its commit, so a kill between the two lost it
       (newshell_grid.scn on the host, dev21: "J1.P1 step 5 missing").  The new live sends it again; the job's
       collector keeps one per step. */
    if r["durable"]\==1 & r["service"]\==1 & r["app"]~cIdx>0 then self~out(p, r)
    if r["durable"]==1 then self~startJob(p, r)
    if r["service"]==1 then self~serviceTakeOver(p, r, e)
    r["spare"]=0; r["wait"]=""; self~respare(p, r)
  end
::method stillLive    /* dev15: a commit is made only by the live its MU's table still names.  An ACK the backup gave
                        before it took over (the old live was frozen with it in its queue) must not become a commit
                        after the new epoch began: found by the split-brain audit in customer_files.scn. */
  expose name grid
  use strict arg p, r, m=.nil
  /* dev16, process mode: a lease.  The table an MI process sees is its last VIEW; a process stopped (SIGSTOP) wakes
     with the one it had.  Older than 2.5 s (a takeover needs the live unseen for 5), the ACK waits for a fresh VIEW:
     a live replaced while it was stopped hears so before it can commit (found by the split-brain audit, processes.scn
     on the host, once dev16 restored the takeover there). */
  if grid~viewAge>2.5 then do
    if m\==.nil then do; r["heldAck"]=m; if r["heldSaid"]\==1 then do; r["heldSaid"]=1; self~log("HOLD" p": the view is" format(grid~viewAge,,1) "s old; the ACK waits for a fresh one before any commit"); end; end
    return 0
  end
  r["heldSaid"]=0
  now=grid~resolve(p".LIVE", name)
  if now==name | now==p".LIVE"~upper then return 1
  if grid~liveEpoch(p".LIVE", name)<r["app"]~activationEpoch then return 1
  r["down"]=1; r["live"]=0
  if r["durable"]==1 then r["platform"]~stop
  self~log("STALE AT COMMIT:" p "is now live on" now "at epoch" grid~liveEpoch(p".LIVE", name)"; this MI does not commit and stands down at epoch" r["app"]~activationEpoch)
  return 0
::method quorum       /* "seen quorum all" over MUs.  dev15: the architecture's rule, a quorum of several MUs decides a
                        dead MU.  dev16: the members are the MUs that host MIs and the WITNESS MUs, and an MU is
                        seen when its own beat (MU:<name>) reached this MI's MU within 3 s: a frozen MI on a
                        standing MU no longer takes its MU out of the count. */
  expose name mu grid
  members=grid~members~makeArray(" "); n=members~items; q=n%2+1
  if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="no-quorum" then return n q n
  k=0
  do m over members
    if m==mu then k+=1
    else if grid~age(name, "MU:"m)<3 then k+=1
  end
  return k q n
::method minority     /* dev15: 1 while this MI cannot see a majority of the grid's MIs */
  expose minority
  if \var("MINORITY") then return 0
  return minority
::method respare      /* a new backup: placement picks it; the live sends it the data, the class and its state */
  expose name grid sealer
  use arg p, r
  spare=self~pickSpare(r["label"], name, .array~of(name), r["durable"]==1 | r["service"]==1)
  if spare=="" then do
    if r["service"]==1 then do
      if r["susp"]\=="backup" then self~log("SUSPENDED" p r["label"]": no lawful backup in another site is up; requests wait rather than be served unprotected or leave the zone")
      r["susp"]="backup"; return
    end
    if r["durable"]==1 then do
      if r["susp"]\=="backup" then self~log("SUSPENDED" p r["label"]": no lawful backup in another site is up; holding at call" r["app"]~cN "rather than run unprotected or leave the zone")
      r["susp"]="backup"; return
    end
    self~log("NO LAWFUL BACKUP for" p r["label"]": running alone until one is up"); return
  end
  app=r["app"]; r["peer"]=spare; r["spareInc"]=grid~incarnation(spare); grid~publish(p".SPARE", spare, app~activationEpoch, name)
  h=r~copy; do k over .array~of("app", "live", "wait", "spare", "state", "down", "due", "to", "from", "durable", "jobObj", "platform", "io", "cur", "acks", "sentNodes", "bad", "susp", "lastRespare", "finSent", "ioAt", "sent", "sentType", "sentAt", "applied", "appliedEpoch", "svc", "queue", "svcState0", "cache", "loading", "lostIntent", "notSpareSaid", "minoritySaid", "peerFrom", "peerInc", "rebornSaid", "heldAck", "heldSaid", "spareInc", "held", "resolution", "leaseWait", "uncertainWait", "grantN", "grantAt", "gotN", "gotEpoch", "askAt", "askN", "refused", "waitSaid", "trippedN", "leasedTrip"); h~remove(k); end   /* dev14: this MI's own flags stay here */
  h["type"]="HOST"; h["role"]="REPLAY"; h["peer"]=name; h["epoch"]=app~activationEpoch
  ignore=grid~send(name, spare, h)
  env=.AlchemyRTO~captureReplay(app, app~rtoExportState, app~committedSequence, app~committedSequence, sealer)
  d=.directory~new; d["env"]=env~toWire; d["epoch"]=app~activationEpoch; r["wait"]="B"
  r["sent"]=d; r["sentType"]="BASELINE"; r["sentAt"]=gridNowT()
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

::routine gridUnitName public    /* dev23: a unit name the grid's addresses, files and logs can carry */
  use strict arg n
  if n~length<1 | n~length>32 then return .false
  if \datatype(n~left(1), "M") then return .false
  return n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-")==0

::routine mkdirs public
  use strict arg path
  p=""
  do part over path~makeArray("/"); if part=="" then iterate; p=p"/"part; if \SysIsFileDirectory(p) then call SysMkDir p; end

/* dev15: remove a directory tree the grid made (files, then folders, deepest first); no shell */
::routine gridRemoveTree public
  use strict arg root
  if root=="" | root=="/" | \SysIsFileDirectory(root) then return
  call SysFileTree root"/*", "f.", "FOS"
  do i=1 to f.0; call SysFileDelete f.i; end
  call SysFileTree root"/*", "d.", "DOS"
  list=.array~new; do i=1 to d.0; list~append(d.i); end
  do while list~items>0
    best=1; do i=2 to list~items; if list[i]~length>list[best]~length then best=i; end
    call SysRmDir list[best]; list~delete(best)
  end
  call SysRmDir root
/* dev30: the outside world's services that take ONCE effects (a bank, a mail gateway).  Each keeps a ledger of the
   effects it received, by key, and it does not deduplicate: sent twice, an effect happens twice.  A service may also
   answer CHECK (does this key exist?): OUTSIDE target CHECK in a scenario.  The ledgers are in GRID_OUTSIDE. */
::class GridOutside public
::method dir class
  d=value("GRID_OUTSIDE",,"ENVIRONMENT")
  if d=="" then raise syntax 93.900 array("GRID_OUTSIDE is not set: no outside services")
  return d
::method send class      /* .false when a FENCE service refuses an epoch older than one it has taken for the part */
  use strict arg target, key, digest, by, epoch=0
  call gridOutsideName target
  if SysFileExists(self~dir"/"target".fence") then do
    parse var key part "#" .
    top=self~topEpoch(target, part)
    if epoch<top then return .false
  end
  s=.stream~new(self~dir"/"target".ledger"); ignore=s~open("write append")
  ignore=s~lineout(key digest by epoch); ignore=s~close
  return .true
::method topEpoch class  /* dev31: the highest epoch a service has taken for a part's effects */
  use strict arg target, part
  f=self~dir"/"target".ledger"; top=0
  if \SysFileExists(f) then return 0
  s=.stream~new(f); ignore=s~open("read shared")
  do while s~lines>0
    l=s~linein; parse var l k . . e .; parse var k pp "#" .
    if pp==part & datatype(e, "W") then top=max(top, e)
  end
  ignore=s~close
  return top
::method canCheck class
  use strict arg target
  call gridOutsideName target
  return SysFileExists(self~dir"/"target".check")
::method has class
  use strict arg target, key
  return self~count(target, key)>0
::method count class
  use strict arg target, key
  f=self~dir"/"target".ledger"; n=0
  if \SysFileExists(f) then return 0
  s=.stream~new(f); ignore=s~open("read shared")
  do while s~lines>0; if s~linein~word(1)==key then n+=1; end
  ignore=s~close
  return n
::method audit class      /* every ledger: effects, keys received more than once */
  d=.directory~new; d["effects"]=0; d["twice"]=0; d["keys"]=""
  call SysFileTree self~dir"/*.ledger", "f.", "FO"
  do i=1 to f.0
    seen=.directory~new; s=.stream~new(f.i); ignore=s~open("read shared")
    do while s~lines>0
      k=s~linein~word(1); if k=="" then iterate
      d["effects"]+=1
      if seen~hasIndex(k) then do; d["twice"]+=1; d["keys"]=d["keys"] k; end
      seen[k]=1
    end
    ignore=s~close
  end
  return d
::routine gridOutsideName
  use strict arg t
  if t=="" | t~length>64 | t~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")>0 then raise syntax 93.900 array("an outside service is named by 1 to 64 letters, digits, - or _")
  return t
