/* GridProcess.cls -- rexxos_grid_emulator v0.1-dev5: one OS process per MI, the hub in the MU, Queue Fabric between.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.

   GridQf      a unit's Queue Fabric end: its own store and listener (receiver channel IN.<peer> per trusted peer into
               INBOX), and authenticated, encrypted sends (queue.transport/2) to another unit's listener.
   GridProxy   what an MI process holds instead of the Grid: the same methods MiEmulator calls, answered from the
               VIEW its MU sends every second (who is up, ages, services) and by sending everything else to the MU.
   GridSpawn   starts an MI process: no shell inside it where Linux user namespaces allow (an empty /bin, /usr/bin,
               /sbin, /usr/sbin mounted over the real ones), an address-space ceiling, the key in the environment. */

::requires "ObjectQueueSocketTransport.cls"
::requires "socket.cls"

::class GridQf public
::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2026-12-10"
::attribute port get
::attribute unit get
::attribute site
::attribute lastError get
::method init
  expose unit dir key port getter lis open
  use strict arg unit, dir, key
  call SysMkDir dir; call SysMkDir dir"/units"; call SysMkDir dir"/units/"unit
  port=0; getter=.nil; lis=.nil; open=0
::method listen      /* start the listener on its own thread; returns once the port is known */
  expose unit dir key port ready
  use strict arg peers
  ready=0
  self~serve(peers)
  guard on when ready
  return port
::method serve unguarded private
  expose unit dir key port ready getter lis open
  use strict arg peers
  reply
  mgr=.ObjectQueueManager~new(dir"/units/"unit"/in", .QueueGraphPayloadCodec~new, "admin")
  if mgr~queue("INBOX")==.nil then do
    ignore=mgr~createQueue("INBOX", "PERMANENT", "GRID", 100000, "admin")
    ignore=mgr~grant("INBOX", "grid-peer", .QueueAccess~PUT, "admin")
  end
  fab=.QueueChannelFabric~new("GRID."unit, mgr, .QueueInProcessTransport~new, "admin")
  lis=.QueueSocketListener~new("GRID."unit, "127.0.0.1", 0, fab)
  do p over peers
    if fab~receiverChannel("IN."p)==.nil then ignore=fab~defineReceiverChannel("IN."p, "GRID."p, "grid-peer", "TEMPORARY", "admin")
    ignore=fab~startReceiverChannel("IN."p, "admin")
    ignore=lis~trustPeer("GRID."p, "grid-peer", "k1", key, .array~of("127.0.0.1"))
  end
  if \lis~start then do; port=-1; ready=1; return; end
  getter=mgr                       /* one manager for the listener and the reader: it holds the queue in memory */
  port=lis~port; open=1; ready=1
  signal on syntax name died
  bad=0
  do while open
    r=lis~serveOne
    if \r~ok & open then do              /* a refused or failed delivery: say why, on this unit's log */
      bad+=1
      if bad<=20 | bad//100=0 then .error~lineout(time("L") unit "LISTENER refused #"bad":" r~code r~detail~makeString~left(160))
    end
  end
  return
died:
  .error~lineout(time("L") "GRIDQF LISTENER" unit "DIED:" condition("O")["CODE"] condition("O")["MESSAGE"])
::method close unguarded
  expose lis open port
  open=0
  w=.Socket~new("AF_INET", "SOCK_STREAM", 0)            /* wake the accept, then stop the listener */
  if w~connect(.InetAddress~new("127.0.0.1", port))>=0 then ignore=w~close
  call SysSleep 0.2
  if lis\==.nil then ignore=lis~stop
::method send unguarded /* one message to another unit's listener; .true when it was accepted there */
  expose unit dir key lastError
  use strict arg toUnit, toPort, msg
  signal on syntax name fail
  tag=unit"."time("L")~changestr(":","")~changestr(".","")"."random(1,999999)
  mgr=.ObjectQueueManager~new(dir"/units/"unit"/out", .QueueGraphPayloadCodec~new, "admin")
  r=mgr~createQueue("X."tag, "TEMPORARY", "GRID", 8, "admin"); if \r~ok then return .false
  tr=.QueueSocketClientTransport~new("admin")
  ignore=tr~registerEndpoint("GRID."toUnit, "127.0.0.1", toPort, "grid-peer", "k1", key)
  fab=.QueueChannelFabric~new("GRID."unit, mgr, tr, "admin")
  r=fab~defineSenderChannel("S."tag, "X."tag, "GRID."toUnit, "IN."unit, "admin", "grid-peer", 1, "TEMPORARY", "admin"); if \r~ok then return .false
  ignore=fab~startSenderChannel("S."tag, "admin")
  r=fab~defineRemoteQueue("R."tag, "INBOX", "GRID."toUnit, "X."tag, "S."tag, "GRID", "TEMPORARY", "admin", "admin"); if \r~ok then return .false
  ignore=fab~grantRemotePut("R."tag, "producer", "admin")
  opts=.table~new; opts["persistent"]=.true; opts["securityDomain"]="GRID"
  r=fab~put("R."tag, msg, opts, "producer"); if \r~ok then do; lastError="put" r~code r~detail~makeString~left(80); return .false; end
  r=fab~pump("S."tag, 1, "admin")
  if \r~ok then lastError="pump" r~code r~detail~makeString~left(80)
  return r~ok
fail:
  lastError="syntax" condition("O")["CODE"] (condition("O")["MESSAGE"]~string)~left(80)
  return .false
::method recv unguarded /* the next message in this unit's INBOX, or .nil */
  expose getter
  if getter==.nil then return .nil
  r=getter~get("INBOX", "admin")
  if \r~ok then return .nil
  p=r~value~payload
  if p~isA(.Directory) then return p
  return .nil

/* the MI's view of the grid: everything MiEmulator asks of the Grid */
::class GridProxy public
::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2026-12-10"
::attribute provider get
::attribute sealKey get
::method init
  expose me mu qf muPort view provider sealKey lastBeat inbox
  use strict arg me, mu, qf, muPort, provider, sealKey
  view=.directory~new; view["alive"]=.directory~new; view["age"]=.directory~new; view["svc"]=.directory~new
  view["site"]=.directory~new; view["mis"]=.array~new; view["sep"]=.directory~new
  view["site"][me]=qf~site
  lastBeat=0; inbox=.queue~new
::method say unguarded
  expose me mu qf muPort
  use arg who, zone, text
  m=.directory~new; m["type"]="LOG"; m["who"]=who; m["zone"]=zone; m["text"]=text; m["from"]=me
  ignore=qf~send(mu, muPort, m)
::method zoneOfSite
  use strict arg site
  return site~upper~left(2)
::method zone
  expose view
  use strict arg name
  s=view["site"][name]; if s==.nil then return "??"
  return self~zoneOfSite(s)
::method site
  expose view
  use strict arg name
  return view["site"][name]
::method lawful
  use strict arg label, name
  if label=="ANY" then return .true
  if label=="UK-RESIDENT" then return self~zone(name)=="UK"
  return .false
::method mis
  expose view
  return view["mis"]
::method isAlive
  expose me view
  use strict arg name
  if name==me then return .true
  return view["alive"][name]=="1"
::method isFrozen
  use strict arg name
  return .false              /* a frozen MI process does not run to ask */
::method age
  expose me view
  use strict arg observer, name
  a=view["age"][name]; if a==.nil then return 0
  return a
::method liveEpoch
  expose view
  use strict arg service
  e=view["sep"][service~upper]; if e==.nil then return 0
  return e
::method resolve
  expose view
  use strict arg service
  n=view["svc"][service~upper]; if n==.nil then return service~upper
  return n
::method publish
  expose me mu qf muPort view
  use strict arg service, name, epoch=0
  k=service~upper
  if epoch>=self~liveEpoch(k) then do; view["svc"][k]=name; view["sep"][k]=epoch; end
  m=.directory~new; m["type"]="PUBLISH"; m["service"]=k; m["name"]=name; m["epoch"]=epoch; m["from"]=me
  ignore=qf~send(mu, muPort, m)
::method beat        /* the heartbeat has its own thread (beater), as an MI agent does; a busy MI still beats */
  use strict arg name
::method beater unguarded
  expose me mu qf muPort
  reply
  do forever
    m=.directory~new; m["type"]="BEAT"; m["from"]=me; ignore=qf~send(mu, muPort, m)
    call SysSleep 0.5
  end
::method send        /* everything an MI sends goes to its MU, which routes it and checks residency */
  expose me mu qf muPort
  use strict arg from, to, m
  m["to"]=to; m["from"]=from
  do 3                       /* the MU's listener may be busy; Queue Fabric refuses nothing twice */
    if qf~send(mu, muPort, m) then return .true
    call SysSleep 0.2
  end
  .error~lineout(time("L") me "SEND to" mu "failed 3 times:" m["type"] m["part"] qf~lastError)
  return .false
::method recv        /* VIEW messages update the view here; the MI sees everything else */
  expose me qf view
  use strict arg name
  do forever
    m=qf~recv; if m==.nil then return .nil
    if m["type"]\=="VIEW" then return m
    do k over .array~of("alive", "age", "site")
      d=.directory~new
      do w over m[k]~makeArray(" "); parse var w a "=" z; if a\=="" then d[a]=z; end
      view[k]=d
    end
    do w over m["svc"]~makeArray(" ")   /* name@epoch; a newer local entry (our own publish in flight) is kept */
      parse var w a "=" z "@" e; if a=="" then iterate
      if e>=self~liveEpoch(a) then do; view["svc"][a]=z; view["sep"][a]=e; end
    end
    view["mis"]=m["mis"]~makeArray(" ")
  end

::class GridSpawn public
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-09"
::method nsOk class unguarded      /* can this host give a process an empty /bin and /usr/bin? */
  address system "unshare -rm --pid --fork --mount-proc sh -c 'mount -t tmpfs none /usr/bin' >/dev/null 2>&1"
  return rc=0
::method start class unguarded
  use strict arg rexx, script, args, memMb, noShell, logFile
  hide=""
  if noShell then do d over .array~of("/bin", "/sbin", "/usr/sbin", "/usr/bin")
    if \SysIsFileDirectory(d) | SysIsFileLink(d) then iterate
    if rexx~left(length(d)+1)==d"/" then iterate          /* never hide the interpreter itself */
    hide=hide "mount -t tmpfs -o size=1m none" d";"
  end
  inner="ulimit -v" memMb*1024";" hide "exec" rexx "'"script"'" args
  /* setsid: the MI is a process group, so KILL, FREEZE and THAW reach all of it.  With noshell the MI also gets
     its own PID namespace and /proc, so NewShell in the MI sees its own processes only, as on a real MI. */
  if noShell then cmd="setsid unshare -rm --pid --fork --mount-proc --kill-child sh -c" quoteSh(inner)
  else cmd="setsid sh -c" quoteSh(inner)
  pidf=logFile".pid"
  address system "nohup" cmd ">'"logFile"' 2>&1 & echo $! >'"pidf"'"
  pid=linein(pidf); call stream pidf, "c", "close"
  return pid
::routine quoteSh
  use strict arg s
  return "'"s~changestr("'", "'\''")"'"
