/* As400PowerHa.cls - a cluster of systems of this platform: nodes, device domains, resource groups, an independent ASP that is mirrored to
 * another node, switchover, failover, partition, and the administrative domain.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The nodes are systems in one laboratory.  They hear of one another only where a PING over their lines gets an answer: a cable that is pulled,
 * a port that is shut down or another VLAN is a cluster partition here, too.  Nothing asks the other system's memory past the wire.
 * An independent ASP is the folder NAME.ASP of a system.  The mirror copy is that folder at the other node, file by file, so what is varied on
 * after a switch is what really arrived there, and not what the first system knew.
 * Commands: IBM's CL reference for IBM i 7.3 and 7.2.  Behaviour: IBM Redbook SG24-8401 ("Red"), the pages stand where they count.
 * No text of IBM is here, and nothing was compared with a real cluster.  Message numbers ALC0370 to ALC0384 are ours. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Network.cls"
::requires "As400WorkList.cls"

::class As400HaModule public mixinclass As400Module
::method module_lastChanged class
  return "2026-12-28"
::method module_lastChanged
  return "2026-12-28"

/* Who is running in this process.  A system finds another one only by reach: over its lines */
::class As400Interconnect public inherit As400HaModule
::method running class
  expose running
  if \var("RUNNING") then running = .directory~new; return running
::method join class
  use strict arg system
  self~running[system~name] = system
::method leave class
  use strict arg system
  if self~running[system~name] == system then self~running~remove(system~name)
::method reach class                       /* the system of a node, or .nil: an address of it answers, and the system there really has that name and address */
  use strict arg from, node
  if node~name == from~name then return from
  s = self~running[node~name]; if s == .nil then return .nil
  do a over node~addresses
    r = from~network~ping(a); if r[2] \== "" | r[1] == "this system" then iterate
    if s~network~statusOf(a) == "ACTIVE" then return s
  end
  return .nil

/* ---- an independent ASP ---- */
::class As400AspDevice public subclass As400DeviceDescription inherit As400HaModule
::attribute mirror                         /* .true: this is the mirror copy, and nobody varies it on */
::method init
  use strict arg name, text = "", controller = ""
  self~init:super(name, text, ""); self~attribute = "ASP"; self~online = .false; self~mirror = .false
::method describe
  out = self~describe:super; if self~mirror then out~append("Copy . . . . : mirror copy"); return out
::method state
  d = self~state:super; d["MIRROR"] = self~mirror; return d
::method restore
  use strict arg d
  self~restore:super(d); self~mirror = d["MIRROR"] == 1; self~online = .false

/* ---- what a cluster is: the same at every node that is active ---- */
::class As400ClusterNode public inherit As400HaModule
::attribute name
::attribute addresses                      /* .Array, one or two */
::attribute state                          /* as all of them agreed: NEW ACTIVE INACTIVE FAILED */
::attribute seen                           /* as this system sees it: that, or PARTITION */
::attribute domain                         /* the device domain, or "" */
::method init
  use strict arg name, addresses
  self~name = name; self~addresses = addresses; self~state = "NEW"; self~seen = "NEW"; self~domain = ""

::class As400ClusterGroup public inherit As400HaModule      /* a cluster resource group *DEV */
::attribute name
::attribute status                         /* INACTIVE ACTIVE INDOUBT */
::attribute members                        /* .Array of .Array(node, preferred role, role now, site), in the order of the backups */
::attribute devices                        /* .Array of .Array(device, *ONLINE or *OFFLINE, takeover address or "") */
::method init
  use strict arg name
  self~name = name; self~status = "INACTIVE"; self~members = .array~new; self~devices = .array~new
::method member
  use strict arg node
  do m over self~members; if m[1] == node then return m; end; return .nil
::method primary
  do m over self~members; if m[3] == "*PRIMARY" then return m[1]; end; return ""
::method makePrimary                       /* the others are backups, in their order */
  use strict arg node
  was = self~primary; do m over self~members; if m[1] == node then m[3] = "*PRIMARY"; else if m[1] == was then m[3] = "*BACKUP"; end

::class As400AspSession public inherit As400HaModule        /* geographic mirroring of one ASP */
::attribute name
::attribute device
::attribute source
::attribute target
::attribute delivery                       /* *SYNC *ASYNC */
::attribute state                          /* ACTIVE SUSPENDED DETACHED */
::attribute bySystem                       /* suspended because the other node was not to be reached: it goes on by itself (Red 80) */
::attribute tracked                        /* .false: everything is copied again */
::attribute timeout
::method init
  use strict arg name, device, source, target
  self~name = name; self~device = device; self~source = source; self~target = target; self~delivery = "*SYNC"; self~state = "ACTIVE"; self~bySystem = .false; self~tracked = .true; self~timeout = 120

/* ---- the services of one node ---- */
::class As400Cluster public inherit As400HaModule
::attribute system get
::attribute name                           /* of the cluster, or "" */
::attribute nodes get                      /* .Array of As400ClusterNode */
::attribute groups get                     /* name -> As400ClusterGroup */
::attribute sessions get                   /* name -> As400AspSession */
::attribute admin                          /* .Directory NAME STATUS NODES OPTION, or .nil */
::attribute entries get                    /* of the administrative domain: "TYPE NAME" -> .Directory attribute -> value */
::attribute version get
::attribute allowed                        /* CHGNETA ALWADDCLU: *NONE *ANY */
::attribute queue                          /* CLUMSGQ: LIB/NAME or *NONE */
::attribute wait                           /* FLVWAITTIM: minutes, *NOWAIT, *NOMAX */
::attribute action                         /* FLVDFTACN */
::attribute question get                   /* As400FailoverQuestion while somebody is asked, or .nil */
::method init
  expose system nodes groups sessions entries version sent dirty question last busy
  use strict arg system
  sent = .directory~new; dirty = .false; question = .nil; last = 0; busy = .false; self~allowed = "*NONE"; self~blank; .As400Interconnect~join(system)
  f = system~root"/cluster"; if SysIsFile(f) then do; s = .stream~new(f); t = s~charIn(1, s~chars); s~close; self~take(t); do n over nodes; if n~name == system~name & n~state == "ACTIVE" then n~state = "INACTIVE"; n~seen = n~state; end; end   /* after an IPL a node is started by somebody */
::method blank
  expose nodes groups sessions entries version
  self~name = ""; nodes = .array~new; groups = .directory~new; sessions = .directory~new; entries = .directory~new; self~admin = .nil; version = 0; self~queue = "*NONE"; self~wait = "*NOWAIT"; self~action = "*PROCEED"
::method node
  expose nodes
  use strict arg name
  do n over nodes; if n~name == name~upper then return n; end; return .nil
::method me
  expose system
  return self~node(system~name)
::method active                            /* does this node take part? */
  m = self~me; if m == .nil then return .false; return m~state == "ACTIVE"
::method nodesSeen                         /* the names of the nodes that this one sees so */
  expose nodes
  use strict arg state
  out = .array~new; do n over nodes; if n~seen == state then out~append(n~name); end; return out
::method at                                /* the services of another node, or .nil when it is not to be reached */
  expose system
  use strict arg node
  if node~isA(.String) then node = self~node(node); if node == .nil then return .nil
  s = .As400Interconnect~reach(system, node); if s == .nil then return .nil; return s~cluster
::method say                               /* to the operator, and to the cluster's message queue */
  expose system
  use strict arg id, text
  m = .As400Message~new("*INFO", id, text); m~from = "QCLUSTER"; system~operatorQueue~send(m); system~record("QCLUSTER", m)
/* ---- the same everywhere: as text, over the wire ---- */
::method text
  expose nodes groups sessions entries version
  t = .array~new; h = self~class~HEX; x = .array~of("CLUSTER", self~name, version, self~queue, self~wait, self~action, self~allowed); t~append(x)
  do n over nodes; t~append(.array~of("NODE", n~name, n~addresses~makeString("L", " "), n~state, n~domain)); end
  do g over groups~allItems; t~append(.array~of("GROUP", g~name, g~status)); do m over g~members; t~append(.array~of("MEMBER", m[1], m[2], m[3], m[4])); end; do d over g~devices; t~append(.array~of("DEVICE", d[1], d[2], d[3])); end; end
  do s over sessions~allItems; t~append(.array~of("SESSION", s~name, s~device, s~source, s~target, s~delivery, s~state, s~bySystem, s~tracked, s~timeout)); end
  if self~admin \== .nil then do; a = self~admin; t~append(.array~of("ADMIN", a["NAME"], a["STATUS"], a["NODES"]~makeString("L", " "), a["OPTION"])); do e over entries~allIndexes; do k over entries[e]~allIndexes; t~append(.array~of("ENTRY", e, k, entries[e][k])); end; end; end
  out = .array~new; do l over t; r = ""; do w over l; r = r h || w~string~c2x; end; out~append(r~strip); end; return out~makeString("L", "0A"x)
::constant HEX "="                         /* before each word, so that an empty one is seen */
::method take                              /* a text that another node sent, or that was kept */
  expose nodes groups sessions entries version
  use strict arg text
  mine = self~allowed; self~blank; g = .nil
  do l over text~makeArray("0A"x)
    w = .array~new; do x over l~makeArray(" "); w~append(x~substr(2)~x2c); end
    select case w[1]
      when "CLUSTER" then do; self~name = w[2]; version = w[3]; self~queue = w[4]; self~wait = w[5]; self~action = w[6]; if version = 0 | mine == "*NONE" then mine = w[7]; end
      when "NODE" then do; n = .As400ClusterNode~new(w[2], w[3]~makeArray(" ")); n~state = w[4]; n~seen = w[4]; n~domain = w[5]; nodes~append(n); end
      when "GROUP" then do; g = .As400ClusterGroup~new(w[2]); g~status = w[3]; groups[g~name] = g; end
      when "MEMBER" then g~members~append(w~section(2)); when "DEVICE" then g~devices~append(w~section(2))
      when "SESSION" then do; s = .As400AspSession~new(w[2], w[3], w[4], w[5]); s~delivery = w[6]; s~state = w[7]; s~bySystem = w[8] == 1; s~tracked = w[9] == 1; s~timeout = w[10]; sessions[s~name] = s; end
      when "ADMIN" then do; a = .directory~new; a["NAME"] = w[2]; a["STATUS"] = w[3]; a["NODES"] = w[4]~makeArray(" "); a["OPTION"] = w[5]; self~admin = a; end
      when "ENTRY" then do; if entries[w[2]] == .nil then entries[w[2]] = .directory~new; entries[w[2]][w[3]] = w[4]; end
      otherwise nop
    end
  end
  self~allowed = mine
::method keep
  expose system
  s = .stream~new(system~root"/cluster"); s~open("write replace"); s~charOut(self~text); s~close
::method agree                             /* a change: every active node that can be reached gets it */
  expose nodes version
  version += 1; self~keep; self~marks; t = self~text
  do n over nodes; if n == self~me | n~state \== "ACTIVE" then iterate; o = self~at(n); if o \== .nil then o~hears(t); end
::method hears
  expose nodes
  use strict arg text
  old = .directory~new; do n over nodes; old[n~name] = n~seen; end; self~take(text); do n over nodes; if n~state == "ACTIVE" & old[n~name] == "PARTITION" then n~seen = "PARTITION"; end; self~keep; self~marks
::method marks                             /* which of our ASP devices are mirror copies */
  expose system sessions
  do d over system~qsys~objects("*DEVD"); if \d~isA(.As400AspDevice) then iterate; m = .false; do s over sessions~allItems; if s~device == d~name & s~target == system~name & s~state \== "DETACHED" then m = .true; end; d~mirror = m; end
/* ---- refusals ---- */
::method must                              /* a cluster of that name, and this node takes part in it; whole: and nobody is out of reach */
  use strict arg given, whole = .true
  if self~name == "" then call as400Escape "ALC0370", "This system is in no cluster: CRTCLU, or CRTCLU at another node that names it."
  if given \== "*" & given \== self~name then call as400Escape "ALC0370", "The cluster here is" self~name", not" given"."
  if \self~active then call as400Escape "ALC0373", "Cluster services of this node are not active: STRCLUNOD."
  self~look(.true); if \whole then return; p = self~nodesSeen("PARTITION"); if p~items > 0 then call as400Escape "ALC0372", "The cluster is partitioned: node" p~makeString("L", ", ") "is not to be reached, and nobody knows whether it still works. Nothing is changed until it is back, or CHGCLUNODE OPTION(*CHGSTS) says that it has failed."
::method mustNode
  use strict arg name
  n = self~node(name); if n == .nil then call as400Escape "ALC0371", "There is no node" name~upper "in cluster" self~name"."; return n
::method mustGroup
  expose groups
  use strict arg name
  g = groups[name~upper]; if g == .nil then call as400Escape "ALC0374", "There is no cluster resource group" name~upper"."; return g
::method mustSession
  expose sessions
  use strict arg name
  s = sessions[name~upper]; if s == .nil then call as400Escape "ALC0377", "There is no session" name~upper"."; return s
/* ---- nodes ---- */
::method create
  expose nodes system
  use strict arg name, list, start
  if self~name \== "" then call as400Escape "ALC0370", "This system is in cluster" self~name "already."
  if list~items = 0 then call as400Escape "ALC0371", "A cluster has a node at least."; if list[1][1] \== system~name then call as400Escape "ALC0371", "The first node is this system," system~name"."
  signal on syntax name undone; self~name = name; do x over list; self~mayJoin(x[1], x[2]); nodes~append(.As400ClusterNode~new(x[1], x[2])); end; signal off syntax
  if start then do; do n over nodes; n~state = "ACTIVE"; n~seen = "ACTIVE"; end; end; self~agree; if start then self~say("ALC0370", "Cluster" name "is created with" nodes~items "nodes."); return
undone:
  c = condition("O"); a = self~allowed; self~blank; self~allowed = a; raise syntax 93.900 array(as400Caught(c))
::method mayJoin                           /* it answers, it is what it says, it wants to, and it is in no other cluster */
  expose system
  use strict arg name, addresses
  if self~node(name) \== .nil then call as400Escape "ALC0371", "Node" name "is in the cluster already."; if addresses~items = 0 | addresses~items > 2 then call as400Escape "ALC0371", "Node" name "has one or two addresses."
  do a over addresses; ignore = as400Address(a); end
  if name == system~name then do; do a over addresses; if system~network~statusOf(a) \== "ACTIVE" then call as400Escape "ALC0371", "This system has no active interface" a"."; end; return; end
  s = .As400Interconnect~reach(system, .As400ClusterNode~new(name, addresses)); if s == .nil then call as400Escape "ALC0371", "Node" name "does not answer at" addresses~makeString("L", " or ")"."
  if s~cluster~allowed \== "*ANY" then call as400Escape "ALC0380", "Node" name "does not let itself be added: CHGNETA ALWADDCLU(*ANY) there."
  if s~cluster~name \== "" then call as400Escape "ALC0370", "Node" name "is in cluster" s~cluster~name "already."
::method add
  expose nodes
  use strict arg name, addresses, start
  self~mayJoin(name, addresses); n = .As400ClusterNode~new(name, addresses); nodes~append(n); if start then do; n~state = "ACTIVE"; n~seen = "ACTIVE"; end; self~agree
::method remove
  expose nodes groups
  use strict arg n
  do g over groups~allItems; if g~member(n~name) \== .nil then call as400Escape "ALC0374", "Node" n~name "is in the recovery domain of" g~name"."; end
  if n == self~me & nodes~items > 1 then call as400Escape "ALC0371", "Remove a node from another node."
  o = .nil; if n~state == "ACTIVE" then o = self~at(n); nodes~removeItem(n); if o \== .nil then o~forgotten; if nodes~items = 0 then self~forgotten; else self~agree
::method forgotten
  expose system
  a = self~allowed; self~blank; self~allowed = a; self~marks; f = system~root"/cluster"; if SysIsFile(f) then call SysFileDelete f; if a \== "*NONE" then self~keep
::method startNode                         /* STRCLUNOD, at any active node, or at the node itself */
  expose system nodes
  use strict arg n
  if n~state == "ACTIVE" then call as400Escape "ALC0373", "Node" n~name "is active."
  if \self~active then do
    if n \== self~me then call as400Escape "ALC0373", "Start this node first."
    do x over nodes; if x == n then iterate; o = self~at(x); if o == .nil then iterate; if o~name == self~name & o~active then do; o~startNode(o~node(system~name)); return; end; end      /* what the others agreed on meanwhile counts */
    n~state = "ACTIVE"; n~seen = "ACTIVE"; self~agree; self~say("ALC0373", "Node" n~name "is started."); return
  end
  o = self~at(n); if o == .nil then call as400Escape "ALC0371", "Node" n~name "is not to be reached."
  if o~name \== "" & o~name \== self~name then call as400Escape "ALC0370", "Node" n~name "is in cluster" o~name"."
  o~offline("its cluster services start"); n~state = "ACTIVE"; n~seen = "ACTIVE"; self~agree; self~say("ALC0373", "Node" n~name "is started."); self~look(.true)
::method endNode                           /* ENDCLUNOD: a primary that ends hands over */
  expose groups
  use strict arg n
  if n~state \== "ACTIVE" then call as400Escape "ALC0373", "Node" n~name "is not active."
  if n == self~me then do; self~goingDown("INACTIVE", "ended"); return; end
  o = self~at(n); if o == .nil then call as400Escape "ALC0371", "Node" n~name "is not to be reached."; o~goingDown("INACTIVE", "ended")
::method goingDown                         /* the word that a node still can send: then the others know, and that is a failover, no partition (Red 79) */
  expose nodes system
  use strict arg state, why
  if \self~active then return
  self~mirrorNow; self~offline("the node is" why); m = self~me; m~state = state; m~seen = state; self~keep
  do n over nodes; if n == m | n~state \== "ACTIVE" then iterate; o = self~at(n); if o \== .nil then o~nodeLost(system~name, state, why); end
::method offline                           /* our primary copies are varied off, and their addresses are free for the next primary */
  expose system groups
  use strict arg why
  do g over groups~allItems; if g~primary == system~name then do x over g~devices; if x[3] == "" then iterate; r = self~interfaceOf(x[3]); if r \== .nil then system~network~stop(r); end; end
  do d over system~qsys~objects("*DEVD"); if d~isA(.As400AspDevice) then if d~status == "AVAILABLE" & self~sessionOf(d~name) \== .nil then self~varyOff(d, why); end
::method nodeLost                          /* another node said that it goes, or somebody said that it has failed */
  expose nodes
  use strict arg name, state, why
  n = self~node(name); if n == .nil then return; if n~state \== "ACTIVE" then return; n~state = state; n~seen = state; self~say("ALC0371", "Node" name "is" why".")
  first = .nil; do x over nodes; if x~state == "ACTIVE" & x~seen == "ACTIVE" then do; first = x; leave; end; end; if first \== self~me then return      /* one of those that are left does it */
  self~agree; self~failover(name, .true)
::method changeStatus                      /* CHGCLUNODE *CHGSTS: a person says that a node out of reach has failed (Red 80) */
  use strict arg n
  if n~seen \== "PARTITION" then call as400Escape "ALC0372", "Node" n~name "is" n~seen~lower": only a node that is not to be reached is said to have failed."
  n~state = "FAILED"; n~seen = "FAILED"; self~agree; self~say("ALC0371", "Node" n~name "is said to have failed."); self~failover(n~name, .false)
/* ---- heartbeats ---- */
::method look                              /* who answers?  now: also when it was asked a moment ago */
  expose nodes system last busy
  use strict arg now = .false
  if busy | self~name == "" then return; if \self~active then return; numeric digits 20; t = time("F"); if \now & t - last < 1000000 then return
  busy = .true; last = t; signal on syntax name over; back = .false
  do n over nodes~copy
    if n == self~me | n~state \== "ACTIVE" then iterate; o = self~at(n)
    if o == .nil then do; if n~seen \== "PARTITION" then do; n~seen = "PARTITION"; self~say("ALC0372", "Node" n~name "does not answer: the cluster is partitioned. No failover happens by itself: nobody knows whether" n~name "still works."); end; iterate; end
    him = o~node(system~name); if o~active & him \== .nil then if him~state \== "ACTIVE" then do; self~deposed(o, him~state); leave; end      /* they went on without us, also when we had not noticed that we were alone */
    if n~seen == "PARTITION" | \o~active then do
      if \o~active then do; busy = .false; self~nodeLost(n~name, "FAILED", "not active any more"); busy = .true; iterate; end
      n~seen = "ACTIVE"; back = .true; self~say("ALC0372", "Node" n~name "answers again."); if o~version > self~version then self~hears(o~text)
    end
  end
  if back & self~active then self~resumed; if self~active then do; self~administer; self~asked; end; busy = .false; return
over:
  c = condition("O"); busy = .false; raise syntax 93.900 array(as400Caught(c))
::method deposed private                   /* while we were cut off, the others said that we had failed, and one of them is primary now */
  expose system
  use strict arg other, state
  self~offline("the cluster went on without this node"); self~me~state = state; self~me~seen = state; self~keep
  self~say("ALC0372", "While this node was cut off, node" other~system~name "went on without it: this node counts as" state~lower". Its copies are varied off. What was changed here since then is only here, and the next synchronization overwrites it. STRCLUNOD at" other~system~name "takes this node in again.")
::method tick                              /* from the turning of the system: heartbeats, and what goes over by itself */
  expose dirty
  numeric digits 20; self~look; if dirty \== .false then if time("F") - dirty > 1000000 then self~mirrorNow
/* ---- independent ASPs ---- */
::method device                            /* of a system, or .nil */
  use strict arg system, name
  d = system~qsys~find(name, "*DEVD"); if d~isA(.As400AspDevice) then return d; return .nil
::method sessionOf                         /* of a device, or .nil */
  expose sessions
  use strict arg device
  do s over sessions~allItems; if s~device == device then return s; end; return .nil
::method varyOn
  expose system groups
  use strict arg d
  if d~status == "AVAILABLE" then return
  if d~mirror then call as400Escape "ALC0376", d~name "is the mirror copy here: only the production copy is varied on. CHGCRGPRI changes the primary node, CHGASPSSN OPTION(*DETACH) parts the copies."
  s = self~sessionOf(d~name); if s \== .nil then if s~source \== system~name & s~state \== "DETACHED" then call as400Escape "ALC0376", d~name "belongs to node" s~source "now."
  if s \== .nil then if \self~active then call as400Escape "ALC0373", d~name "is a device of a cluster, and the cluster services here are not active: it may be in use at another node."
  system~mountAsp(d~name); d~status = "AVAILABLE"; d~touched
::method varyOff
  expose system
  use strict arg d, why = "it is varied off"
  if d~status \== "AVAILABLE" then return
  libs = system~librariesOf(d~name)
  do j over system~jobs
    if j~status \== "ACTIVE" then iterate; uses = .false; do l over libs; if j~libraryList~hasItem(l) then uses = .true; end; if \uses then iterate
    if j~run \== .nil then system~endedAtScreen(j); ignore = j~reclaim
    do l over libs; j~userList~removeItem(l); if j~currentLibrary == l then j~currentLibrary = system~library("QGPL"); end
    j~send(.As400Message~new("*DIAG", "ALC0376", "ASP" d~name "is gone from this job:" why"."))
  end
  self~mirrorNow; system~unmountAsp(d~name); d~status = "VARIED OFF"; d~touched
/* ---- mirroring: what was written goes to the other node ---- */
::method written                           /* a command is over: *SYNC at once, *ASYNC a second later, so a crash can lose it */
  expose sessions system dirty
  if self~admin \== .nil then if self~active then self~administer
  do s over sessions~allItems; if s~source \== system~name | s~state \== "ACTIVE" then iterate; if s~delivery == "*ASYNC" then do; numeric digits 20; if dirty == .false then dirty = time("F"); end; else self~mirror(s); end
::method mirrorNow
  expose sessions system dirty
  dirty = .false; do s over sessions~allItems; if s~source == system~name & s~state == "ACTIVE" then self~mirror(s); end
::method outOfSync                         /* the libraries of the production copy that the other one does not have so */
  expose system sent
  use strict arg s
  out = .array~new; if s~source \== system~name then return out; have = sent[s~name]; if have == .nil then have = .directory~new; now = system~stateOfAsp(s~device)
  do n over now~allIndexes~sort; if have[n] \== now[n] then out~append(n); end; do n over have~allIndexes~sort; if now[n] == .nil then out~append(n); end; return out
::method mirror
  expose system sent
  use strict arg s
  d = self~device(system, s~device); if d == .nil then return; if d~status \== "AVAILABLE" then return
  names = self~outOfSync(s); if names~items = 0 then return
  o = self~at(s~target); if o == .nil then do; s~state = "SUSPENDED"; s~bySystem = .true; self~keep; self~say("ALC0377", "Mirroring of" s~device "is suspended: node" s~target "is not to be reached. Changes are tracked."); return; end
  if \self~stillSource(s, o) then do; self~look(.true); return; end                       /* they went on without us: our copy does not go over theirs */
  self~transfer(s, o, names)
::method stillSource private                /* does the node of the mirror copy, too, think that we are the source?  Asked before each copy: the wire may have been cut and mended with nobody here noticing */
  expose system
  use strict arg s, o
  if \o~active then return .false; him = o~node(system~name); if him == .nil then return .false; if him~state \== "ACTIVE" then return .false
  t = o~sessions[s~name]; if t == .nil then return .false; if t~source \== system~name then return .false
  d = self~device(o~system, s~device); if d == .nil then return .false; return d~status \== "AVAILABLE"
::method transfer private
  expose system sent
  use strict arg s, o, names
  now = system~stateOfAsp(s~device); from = system~root"/"s~device".ASP"; to = o~system~root"/"s~device".ASP"
  do n over names; if now[n] == .nil then call haRemove to"/"n".LIB"; else call haCopy from"/"n".LIB", to"/"n".LIB"; end; sent[s~name] = now
::method synchronize                       /* all of it, or what is tracked; the state of the libraries tells which */
  expose sent
  use strict arg s
  o = self~at(s~target); if o == .nil then call as400Escape "ALC0371", "Node" s~target "is not to be reached."; d = self~device(o~system, s~device); if d == .nil then call as400Escape "ALC0376", "Node" s~target "has no ASP device" s~device"."
  if d~status == "AVAILABLE" then call as400Escape "ALC0376", s~device "is varied on at node" s~target": vary it off there first. What was changed there is overwritten."
  if \s~tracked then sent~remove(s~name); names = self~outOfSync(s); if \s~tracked | sent[s~name] == .nil then call haPrune o~system~root"/"s~device".ASP", names
  self~transfer(s, o, names); s~state = "ACTIVE"; s~bySystem = .false; s~tracked = .true; return names~items
::method resumed private                   /* the wire is back: what the system itself had suspended goes on (Red 80) */
  expose sessions system
  do s over sessions~allItems; if s~source == system~name & s~state == "SUSPENDED" & s~bySystem then do; d = self~device(system, s~device); if d == .nil then iterate; if d~status \== "AVAILABLE" then iterate; n = self~synchronize(s); self~agree; self~say("ALC0377", "Mirroring of" s~device "goes on;" n "libraries were synchronized."); end; end
/* ---- switchover and failover ---- */
::method start                             /* STRCRG */
  use strict arg g
  if g~status == "ACTIVE" then call as400Escape "ALC0374", g~name "is active."; p = self~mustNode(g~primary)
  if p~seen \== "ACTIVE" then call as400Escape "ALC0373", "The primary node" p~name "is" p~seen~lower"."; if g~devices~items = 0 then call as400Escape "ALC0374", g~name "has no device: ADDCRGDEVE."
  do x over g~devices
    if self~sessionOf(x[1]) == .nil then call as400Escape "ALC0377", x[1] "is not mirrored: CFGGEOMIR. Disks that two systems share are not modelled."
    if x[3] \== "" then do m over g~members; o = self~at(m[1]); if o == .nil then iterate; if o~interfaceOf(x[3]) == .nil then call as400Escape "ALC0381", "Node" m[1] "has no interface" x[3]": ADDTCPIFC there with AUTOSTART(*NO)."; end
  end
  g~status = "ACTIVE"; self~agree; o = self~at(p~name); do x over g~devices; o~bringUp(x, x[2] == "*ONLINE"); end
::method interfaceOf
  expose system
  use strict arg address
  do r over system~network~interfaces; if r[1] == address then return r; end; return .nil
::method bringUp                           /* here: the device and its takeover address */
  expose system
  use strict arg x, online
  d = self~device(system, x[1]); if d == .nil then return; self~marks; if online then self~varyOn(d)
  if x[3] \== "" & online then do; r = self~interfaceOf(x[3]); if r \== .nil then do; why = system~network~start(r); if why \== "" & why~pos("TCP1B05") > 0 then self~say("ALC0381", "The takeover address" x[3] "did not start:" why); end; end
::method takeDown
  expose system
  use strict arg x
  d = self~device(system, x[1]); if d \== .nil then self~varyOff(d, "node" system~name "is not its primary node any more"); if x[3] \== "" then do; r = self~interfaceOf(x[3]); if r \== .nil then system~network~stop(r); end
::method nextBackup private                /* the first in the order that is active */
  use strict arg g
  do m over g~members; if m[3] \== "*BACKUP" then iterate; n = self~node(m[1]); if n == .nil then iterate; if n~seen == "ACTIVE" then return m[1]; end; return ""
::method switch                            /* CHGCRGPRI: the six steps of Red 73 */
  expose sessions
  use strict arg g
  if g~status \== "ACTIVE" then call as400Escape "ALC0374", g~name "is" g~status~lower": STRCRG."; old = g~primary; new = self~nextBackup(g); if new == "" then call as400Escape "ALC0374", g~name "has no active backup node."
  a = self~at(old); b = self~at(new); if a == .nil | b == .nil then call as400Escape "ALC0371", "A node of" g~name "is not to be reached."
  do x over g~devices; s = self~sessionOf(x[1]); if s~target \== new then call as400Escape "ALC0377", x[1] "is mirrored to" s~target", not to" new"."; if s~state \== "ACTIVE" then call as400Escape "ALC0378", "Mirroring of" x[1] "is" s~state~lower": the copy at" new "is not what" old "has. CHGASPSSN OPTION(*RESUME)."; end
  do x over g~devices; a~takeDown(x); end
  g~makePrimary(new); do x over g~devices; s = self~sessionOf(x[1]); s~source = new; s~target = old; s~tracked = .false; end; self~agree
  do x over g~devices; b~bringUp(x, x[2] == "*ONLINE"); end
  do x over g~devices; if x[2] == "*ONLINE" then ignore = b~synchronize(b~sessionOf(x[1])); end; b~agree; self~say("ALC0374", "The primary node of" g~name "is" new "now; it was" old".")
::method failover                          /* the primary is gone.  known: it said so itself, and then the devices come up by themselves */
  expose groups system question
  use strict arg lost, known
  do g over groups~allItems
    if g~member(lost) == .nil then iterate
    if g~primary \== lost then do; do x over g~devices; s = self~sessionOf(x[1]); if s \== .nil then if s~target == lost & s~state == "ACTIVE" then do; o = self~at(s~source); if o \== .nil then o~halted(x[1]); end; end; iterate; end
    if g~status \== "ACTIVE" then iterate
    if known & self~queue \== "*NONE" & self~wait \== "*NOWAIT" then do; self~ask(g~name, lost); iterate; end
    if known & self~queue \== "*NONE" & self~action == "*CANCEL" then do; self~notTaken(g, "FLVDFTACN(*CANCEL)"); iterate; end
    self~takeOver(g, lost, known)
  end
::method halted                            /* the target is gone, and we go on alone */
  use strict arg device
  s = self~sessionOf(device); if s == .nil then return; if s~state \== "ACTIVE" then return; s~state = "SUSPENDED"; s~bySystem = .false; self~agree; self~say("ALC0377", "Mirroring of" device "is suspended: node" s~target "is not active. Changes are tracked; CHGASPSSN OPTION(*RESUME) when it is back.")
::method notTaken private
  use strict arg g, why
  g~status = "INDOUBT"; self~agree; self~say("ALC0374", "No failover of" g~name":" why". Its primary node is still" g~primary".")
::method takeOver
  use strict arg g, lost, known
  new = self~nextBackup(g); if new == "" then do; self~notTaken(g, "there is no active backup node"); return; end
  do x over g~devices; s = self~sessionOf(x[1]); if s~target \== new then do; self~notTaken(g, x[1] "is not mirrored to" new); return; end; if s~state == "DETACHED" | s~state == "SUSPENDED" & \s~bySystem then do; self~notTaken(g, "mirroring of" x[1] "was" s~state~lower", so its copy at" new "is old"); return; end; end
  g~makePrimary(new); do x over g~devices; s = self~sessionOf(x[1]); s~source = new; s~target = lost; s~state = "SUSPENDED"; s~bySystem = .false; s~tracked = .false; end; self~agree
  o = self~at(new); if known then do x over g~devices; o~bringUp(x, x[2] == "*ONLINE"); end
  t = "Failover of" g~name": the primary node is" new", it was" lost"."; if \known then t = t "Vary on its devices and start their takeover addresses yourself, when" lost "is surely down."; o~say("ALC0374", t)
::method ask private                       /* CPABB02 to the message queue of the cluster (Red 79) */
  expose system question
  use strict arg group, lost
  parse value self~queue with l "/" n; l = system~library(l); q = .nil; if l \== .nil then q = l~find(n, "*MSGQ"); if q == .nil then q = system~operatorQueue
  question = .As400FailoverQuestion~new(self, group, lost, self~wait); m = .As400Message~new("*INQ", "CPABB02", "Cluster resource group" group "is failing over to node" system~name". Reply G go on, C cancel."); m~from = "QCLUSTER"; m~job = question; question~message = m; q~send(m)
::method asked private                     /* is the time over? */
  expose question
  if question == .nil then return; if question~late then question~answer(word("G C", 1 + (self~action == "*CANCEL")))
::method answered
  expose question
  use strict arg group, lost, go
  question = .nil; g = self~mustGroup(group); if go then self~takeOver(g, lost, .true); else self~notTaken(g, "the reply was C")
/* ---- the administrative domain: what somebody changes at one node is changed at the others ---- */
::constant PROFILE "TEXT SPECIAL CLASS CURLIB INLPGM INLMNU LIMITED ENABLED GROUP SIGNSON"
::method valueOf                           /* of a resource here: .Directory attribute -> value, or .nil when it is not there */
  expose system
  use strict arg type, name
  d = .directory~new
  if type == "*SYSVAL" then do; if \system~valueNames~hasItem(name) then return .nil; d["VALUE"] = system~value(name); return d; end
  u = system~qsys~find(name, "*USRPRF"); if u == .nil then return .nil
  d["TEXT"] = u~text; d["SPECIAL"] = u~special; d["CLASS"] = u~userClass; d["CURLIB"] = u~currentLibrary; d["INLPGM"] = u~initialProgram; d["INLMNU"] = u~initialMenu; d["LIMITED"] = u~limited; d["ENABLED"] = u~enabled; d["GROUP"] = u~group; d["SIGNSON"] = u~signsOn; return d
::method giveValue
  expose system
  use strict arg type, name, d
  if type == "*SYSVAL" then do; system~setValue(name, d["VALUE"]); return; end
  u = system~qsys~find(name, "*USRPRF"); if u == .nil then u = system~createUser(name)
  u~text = d["TEXT"]; u~special = d["SPECIAL"]; u~userClass = d["CLASS"]; u~currentLibrary = d["CURLIB"]; u~initialProgram = d["INLPGM"]; u~initialMenu = d["INLMNU"]; u~limited = d["LIMITED"] = 1; u~enabled = d["ENABLED"] = 1; u~group = d["GROUP"]; u~signsOn = d["SIGNSON"] = 1; u~touched
::method different
  use strict arg a, b
  if a == .nil | b == .nil then return a \== b; do k over a~allIndexes; if a[k]~string \== b[k]~string then return .true; end; return .false
::method administer private                /* a value here that is not the agreed one: somebody changed it, and it goes to all */
  expose entries
  a = self~admin; if a == .nil then return; if a["STATUS"] \== "ACTIVE" then return; if \a["NODES"]~hasItem(self~me~name) then return; if self~nodesSeen("PARTITION")~items > 0 then return
  n = 0; do e over entries~allIndexes; parse var e type name; v = self~valueOf(type, name); if v == .nil then iterate; if \self~different(v, entries[e]) then iterate; do k over v~allIndexes; entries[e][k] = v[k]~string; end; n += 1; end
  if n > 0 then do; self~agree; self~spread; end
::method spread                            /* the agreed values to the nodes of the domain */
  expose entries
  do x over self~admin["NODES"]; o = self~at(x); if o == .nil then iterate; if \o~active then iterate; do e over entries~allIndexes; parse var e type name; if o~different(o~valueOf(type, name), entries[e]) then o~giveValue(type, name, entries[e]); end; end
::method stateOfEntry                      /* CONSISTENT, INCONSISTENT, or that nobody looks */
  expose entries
  use strict arg e
  if self~admin["STATUS"] \== "ACTIVE" then return "INCONSISTENT"; parse var e type name
  do x over self~admin["NODES"]; o = self~at(x); if o == .nil then return "INCONSISTENT"; if self~different(o~valueOf(type, name), entries[e]) then return "INCONSISTENT"; end; return "CONSISTENT"

/* what waits for the reply to CPABB02 */
::class As400FailoverQuestion public inherit As400HaModule
::attribute message
::method init
  expose cluster group lost until
  use strict arg cluster, group, lost, wait
  numeric digits 20; until = 0; if wait~datatype("W") then until = time("F") + wait * 60000000; self~message = .nil
::method late
  expose until
  numeric digits 20; if until = 0 then return .false; return time("F") >= until
::method answer
  expose cluster group lost
  use strict arg reply
  self~message~job = .nil; self~message~answer = reply; cluster~answered(group, lost, reply == "G")
::method string
  return "QCLUSTER"

/* ---- files ---- */
::routine haRead
  use strict arg f
  s = .stream~new(f); ignore = s~open("read"); t = ""; if s~chars > 0 then t = s~charIn(1, s~chars); s~close; return t
::routine haFolder
  use strict arg p
  if SysIsFileDirectory(p) then return; up = p~left(p~lastPos("/") - 1); if up \== "" & \SysIsFileDirectory(up) then call haFolder up; if SysMkDir(p) \= 0 & \SysIsFileDirectory(p) then call as400Escape "ALC0002", "The folder" p "cannot be made."
::routine haCopy                           /* a folder as it is there: what is different is written, what is gone goes */
  use strict arg from, to
  call haFolder to; call SysFileTree from"/*", "F.", "FOS"; there = .set~new
  do i = 1 to f.0; n = f.i~substr(from~length + 2); there~put(n); t = haRead(f.i); x = to"/"n; if SysIsFile(x) then if haRead(x) == t then iterate; call haFolder x~left(x~lastPos("/") - 1); s = .stream~new(x); ignore = s~open("write replace"); if s~charOut(t) \= 0 then call as400Escape "ALC0002", x "cannot be written."; s~close; end
  call SysFileTree to"/*", "G.", "FOS"; do i = 1 to g.0; if \there~hasIndex(g.i~substr(to~length + 2)) then call SysFileDelete g.i; end
::routine haRemove
  use strict arg p
  if p~right(4) \== ".LIB" | p~pos(".ASP/") = 0 then call as400Escape "ALC0002", p "is no library of an independent ASP."; if \SysIsFileDirectory(p) then return
  call SysFileTree p"/*", "F.", "FOS"; do i = 1 to f.0; call SysFileDelete f.i; end; call SysFileTree p"/*", "D.", "DOS"; do i = d.0 to 1 by -1; call SysRmDir d.i; end; call SysRmDir p
::routine haPrune                          /* libraries of the target that the source does not have */
  use strict arg p, names
  call SysFileTree p"/*.LIB", "D.", "DO"; do i = 1 to d.0; n = filespec("name", d.i); n = n~left(n~length - 4); if \names~hasItem(n) then call haRemove d.i; end

/* ---- the commands ---- */
::class As400PowerHaCommands public mixinclass Object
::method clusterFor private                /* it changes the cluster: that needs *IOSYSCFG */
  use strict arg job, change = .true
  if change then self~special(job, "A cluster", "*IOSYSCFG"); return self~system~cluster
::method lists private                     /* ((A B) (C D)), or A B alone -> .Array of .Array of words */
  use strict arg text
  a = self~partsOf(text~strip); if a~items > 0 then if a[1]~left(1) \== "(" then a = .array~of("("text~strip")"); out = .array~new
  do x over a; if x~left(1) \== "(" then call as400Escape "CPD0084", "An element stands in brackets, not" x"."; w = .array~new; do y over self~partsOf(x~substr(2, x~length - 2)); if y~left(1) == "'" then y = y~substr(2, y~length - 2); else if y~left(1) \== "(" then y = y~upper; w~append(y); end; out~append(w); end; return out
::method nodeList private                  /* NODE((A '10.0.0.1') (B ('10.0.0.2' '10.1.0.2'))) */
  use strict arg text
  out = .array~new; do w over self~lists(text); if w~items < 2 then call as400Escape "CPD0084", "A node is (NAME 'address')."; n = as400Name(w[1], "node"); a = .array~new; do i = 2 to w~items; do x over self~partsOf(w[i]~strip~strip("L", "(")~strip("T", ")")); a~append(x~strip("B", "'")); end; end; out~append(.array~of(n, a)); end; return out
::method do_chgneta
  use strict arg job, p
  c = self~clusterFor(job); c~allowed = p["ALWADDCLU"]; c~keep; job~complete("ALWADDCLU is" c~allowed".")
::method do_crtclu
  use strict arg job, p
  c = self~clusterFor(job); if wordPos(p["FLVWAITTIM"], "*NOWAIT *NOMAX") = 0 then if \p["FLVWAITTIM"]~datatype("W") then call as400Escape "CPD0084", "FLVWAITTIM is minutes, *NOWAIT or *NOMAX."
  q = p["CLUMSGQ"]~upper; if q \== "*NONE" then q = self~find(job, self~qualifiedOf(q), "*MSGQ")~qualified; c~create(p["CLUSTER"], self~nodeList(p["NODE"]), p["START"] == "*YES")
  c~queue = q; c~wait = p["FLVWAITTIM"]; c~action = p["FLVDFTACN"]; c~agree; job~complete("Cluster" c~name "is created.")
::method do_dltclu
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); if c~groups~items > 0 then call as400Escape "ALC0374", "The cluster has resource groups: DLTCRG."; if c~sessions~items > 0 then call as400Escape "ALC0377", "Devices are mirrored: CFGGEOMIR ACTION(*DELETE)."
  n = c~name; do x over c~nodes~copy; if x == c~me then iterate; o = c~at(x); if o \== .nil then o~forgotten; end; c~forgotten; job~complete("Cluster" n "is deleted.")
::method do_addclunode
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); do x over self~nodeList(p["NODE"]); c~add(x[1], x[2], p["START"] == "*YES"); job~complete("Node" x[1] "is added to cluster" c~name"."); end
::method do_rmvclunode
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); n = c~mustNode(p["NODE"]); c~remove(n); job~complete("Node" n~name "is removed.")
::method do_strclunod
  use strict arg job, p
  c = self~clusterFor(job); if c~name == "" | c~name \== p["CLUSTER"] then call as400Escape "ALC0370", "This system is not in cluster" p["CLUSTER"]"."; n = c~mustNode(p["NODE"]); c~startNode(n); job~complete("Node" n~name "is started.")
::method do_endclunod
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"], .false); if p["NODE"] == "*ALL" then do; do g over c~groups~allItems; if g~status == "ACTIVE" then call as400Escape "ALC0374", g~name "is active: ENDCRG."; end; do x over c~nodes~copy; if x~state == "ACTIVE" & x \== c~me then c~endNode(x); end; c~endNode(c~me); job~complete("All nodes are ended."); return; end
  n = c~mustNode(p["NODE"]); c~endNode(n); job~complete("Node" n~name "is ended.")
::method do_chgclunode
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"], .false); n = c~mustNode(p["NODE"]); if p["OPTION"] == "*CHGSTS" then do; c~changeStatus(n); job~complete("Node" n~name "counts as failed."); return; end
  c~must(p["CLUSTER"]); old = p["OLDINTNETA"]; new = p["NEWINTNETA"]; a = n~addresses~copy; if p["OPTION"] \== "*ADDIFC" then do; i = a~index(old); if i == .nil then call as400Escape "ALC0371", "Node" n~name "has no address" old"."; a~delete(i); end; if p["OPTION"] \== "*RMVIFC" then do; ignore = as400Address(new); a~append(new); end
  if a~items = 0 | a~items > 2 then call as400Escape "ALC0371", "A node has one or two addresses."; n~addresses = a; c~agree; job~complete("Node" n~name "has" a~makeString("L", ", ")".")
::method do_adddevdmne
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); n = c~mustNode(p["NODE"]); if n~domain \== "" then call as400Escape "ALC0375", "Node" n~name "is in device domain" n~domain"."; n~domain = p["DEVDMN"]; c~agree; job~complete("Node" n~name "is in device domain" n~domain".")
::method do_crtdevasp
  use strict arg job, p
  self~special(job, "An ASP", "*IOSYSCFG"); s = self~system; if s~qsys~find(p["DEVD"], "*DEVD") \== .nil then call as400Escape "CPF5813", "There is a device" p["DEVD"]"."; d = .As400AspDevice~new(p["DEVD"], p["TEXT"]); d~owner = job~user~ownerOfNew; s~qsys~add(d); job~complete("Device" d~name "is created: an independent ASP. VRYCFG" d~name "*DEV *ON.")
::method do_dltdevd
  use strict arg job, p
  self~special(job, "A device", "*IOSYSCFG"); s = self~system; d = s~cluster~device(s, p["DEVD"]); if d == .nil then call as400Escape "CPF2702", "There is no ASP device" p["DEVD"]"."; if d~status == "AVAILABLE" then call as400Escape "CPF2640", d~name "is varied on."; if s~cluster~sessionOf(d~name) \== .nil then call as400Escape "ALC0377", d~name "is mirrored."
  call SysFileTree s~root"/"d~name".ASP/*.LIB", "D.", "DO"; if d.0 > 0 then call as400Escape "ALC0376", d~name "holds" d.0 "libraries: vary it on and delete them first."; s~qsys~remove(d); job~complete("Device" d~name "is deleted.")
::method do_crtcrg
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); if p["CRGTYPE"] \== "*DEV" then call as400Escape "ALC0374", "CRGTYPE("p["CRGTYPE"]") is not modelled: *DEV."; if p["EXITPGM"]~upper \== "*NONE" then call as400Escape "ALC0374", "An exit program is not modelled: EXITPGM(*NONE)."
  if c~groups[p["CRG"]] \== .nil then call as400Escape "ALC0374", "There is a group" p["CRG"]"."; g = .As400ClusterGroup~new(p["CRG"]); order = 0; domain = .nil
  do w over self~lists(p["RCYDMN"]); n = c~mustNode(w[1]); if g~member(n~name) \== .nil then call as400Escape "ALC0374", "Node" n~name "is named twice."; if n~domain == "" then call as400Escape "ALC0375", "Node" n~name "is in no device domain: ADDDEVDMNE."; if domain \== .nil & domain \== n~domain then call as400Escape "ALC0375", "The nodes are not in one device domain."; domain = n~domain
    r = w[2]; if r == .nil then r = "*BACKUP"; if wordPos(r, "*PRIMARY *BACKUP") = 0 then call as400Escape "ALC0374", r": the roles here are *PRIMARY and *BACKUP."; site = w[4]; if site == .nil then site = "*NONE"; if r == "*PRIMARY" & g~primary \== "" then call as400Escape "ALC0374", "There is one primary node."; g~members~append(.array~of(n~name, r, r, site)); end
  if g~primary == "" then call as400Escape "ALC0374", "The recovery domain has no primary node."; c~groups[g~name] = g; c~agree; job~complete("Cluster resource group" g~name "is created.")
::method do_dltcrg
  use strict arg job, p
  c = self~clusterFor(job); c~must("*"); g = c~mustGroup(p["CRG"]); if g~status == "ACTIVE" then call as400Escape "ALC0374", g~name "is active: ENDCRG."; c~groups~remove(g~name); c~agree; job~complete("Cluster resource group" g~name "is deleted.")
::method do_addcrgdeve
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); g = c~mustGroup(p["CRG"])
  do w over self~lists(p["CFGOBJ"]); n = as400Name(w[1], "device"); if w[2] \== .nil & w[2] \== "*DEVD" then call as400Escape "ALC0374", w[2]": only ASP devices are modelled."; online = w[3]; if online == .nil then online = "*OFFLINE"; if online == "*PRIMARY" then online = "*ONLINE"; if wordPos(online, "*ONLINE *OFFLINE") = 0 then call as400Escape "CPD0084", online": *ONLINE or *OFFLINE."
    a = w[4]; if a == .nil then a = ""; if a == "*NONE" then a = ""; if a \== "" then ignore = as400Address(a); do x over c~groups~allItems; do y over x~devices; if y[1] == n then call as400Escape "ALC0374", n "is in group" x~name "already."; end; end
    do m over g~members; o = c~at(m[1]); if o == .nil then iterate; if o~device(o~system, n) == .nil then call as400Escape "ALC0376", "Node" m[1] "has no ASP device" n": CRTDEVASP there."; end; g~devices~append(.array~of(n, online, a)); job~complete("Device" n "is in group" g~name"."); end
  c~agree
::method do_strcrg
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); g = c~mustGroup(p["CRG"]); c~start(g); job~complete("Cluster resource group" g~name "is started.")
::method do_endcrg
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); g = c~mustGroup(p["CRG"]); if g~status == "INACTIVE" then call as400Escape "ALC0374", g~name "is not active."; g~status = "INACTIVE"; c~agree; job~complete("Cluster resource group" g~name "is ended. Its devices stay as they are.")
::method do_chgcrgpri
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); g = c~mustGroup(p["CRG"]); c~switch(g); job~complete("The primary node of" g~name "is" c~mustGroup(g~name)~primary".")
::method do_cfggeomir
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); n = p["ASPDEV"]; s = c~sessionOf(n)
  if p["ACTION"] == "*DELETE" then do; if s == .nil then call as400Escape "ALC0377", n "is not mirrored."; do g over c~groups~allItems; if g~status == "ACTIVE" then do x over g~devices; if x[1] == n then call as400Escape "ALC0374", g~name "is active: ENDCRG."; end; end; c~sessions~remove(s~name); c~agree; c~marks; do x over .array~of(s~source, s~target); o = c~at(x); if o \== .nil then o~marks; end; job~complete("Mirroring of" n "is deleted; both copies stay."); return; end
  if s \== .nil then call as400Escape "ALC0377", n "is mirrored by session" s~name"."; g = .nil; do x over c~groups~allItems; do y over x~devices; if y[1] == n then g = x; end; end; if g == .nil then call as400Escape "ALC0374", n "is in no cluster resource group: ADDCRGDEVE."
  if g~members~items \= 2 then call as400Escape "ALC0374", "Mirroring here is between two nodes;" g~name "has" g~members~items"."; from = g~primary; if from \== self~system~name then call as400Escape "ALC0377", "Configure it at the primary node," from"."; to = ""; do m over g~members; if m[1] \== from then to = m[1]; end
  name = p["SSN"]~upper; if name == "*NONE" then name = n; s = .As400AspSession~new(as400Name(name, "session"), n, from, to); s~delivery = p["DELIVERY"]; s~timeout = p["SSPTIMO"]; if s~timeout < 60 | s~timeout > 3600 then call as400Escape "CPD0084", "SSPTIMO is 60 to 3600."; if c~sessions[s~name] \== .nil then call as400Escape "ALC0377", "There is a session" s~name"."
  s~tracked = .false; d = c~device(self~system, n); was = d~status == "AVAILABLE"; if \was then c~varyOn(d); k = c~synchronize(s); c~sessions[s~name] = s; c~agree; c~marks; if \was then c~varyOff(d); job~complete(n "is mirrored from" from "to" to "by session" s~name";" k "libraries were copied.")
::method do_chgaspssn
  use strict arg job, p
  c = self~clusterFor(job); s = c~mustSession(p["SSN"]); c~must("*", wordPos(p["OPTION"], "*SUSPEND *DETACH *CHGATTR") = 0); o = c~at(s~source); if o == .nil then call as400Escape "ALC0371", "Node" s~source "is not to be reached."; s = o~mustSession(s~name); track = p["TRACK"] == "*YES"
  select case p["OPTION"]
    when "*CHGATTR" then do; if p["DELIVERY"] \== "*SAME" then s~delivery = p["DELIVERY"]; if p["SSPTIMO"] \== "*SAME" then do; if \p["SSPTIMO"]~datatype("W") then call as400Escape "CPD0084", "SSPTIMO is 60 to 3600."; if p["SSPTIMO"] < 60 | p["SSPTIMO"] > 3600 then call as400Escape "CPD0084", "SSPTIMO is 60 to 3600."; s~timeout = p["SSPTIMO"]; end; end
    when "*SUSPEND" then do; if s~state \== "ACTIVE" then call as400Escape "ALC0377", "Session" s~name "is" s~state~lower"."; o~mirrorNow; s~state = "SUSPENDED"; s~bySystem = .false; s~tracked = track; end
    when "*DETACH" then do; if s~state == "DETACHED" then call as400Escape "ALC0377", "Session" s~name "is detached."; if s~state == "ACTIVE" then o~mirrorNow; s~state = "DETACHED"; s~bySystem = .false; s~tracked = track; end
    when "*RESUME", "*REATTACH" then do; if s~state == "ACTIVE" then call as400Escape "ALC0377", "Session" s~name "is active."; if (s~state == "DETACHED") \= (p["OPTION"] == "*REATTACH") then call as400Escape "ALC0377", "Session" s~name "is" s~state~lower": *RESUME after a suspend, *REATTACH after a detach."
      d = o~device(o~system, s~device); if d~status \== "AVAILABLE" then call as400Escape "ALC0376", s~device "is varied off at" s~source"."; n = self~node_active(c, s~target); if s~state == "DETACHED" then s~tracked = .false; k = o~synchronize(s); job~complete(k "libraries were synchronized."); end
    otherwise call as400Escape "ALC0377", "OPTION("p["OPTION"]") is not modelled."
  end
  o~agree; do x over .array~of(s~source, s~target); y = c~at(x); if y \== .nil then y~marks; end; job~complete("Session" s~name "is" s~state~lower".")
::method node_active private
  use strict arg c, name
  n = c~mustNode(name); if n~seen \== "ACTIVE" then call as400Escape "ALC0373", "Node" name "is" n~seen~lower": STRCLUNOD."; return n
::method do_dspaspssn
  use strict arg job, p
  c = self~clusterFor(job, .false); s = c~mustSession(p["SSN"]); if c~active then c~look(.true); s = c~mustSession(p["SSN"]); o = c~at(s~source); n = "?"; t = "UNKNOWN"; if o \== .nil then do; n = o~outOfSync(s)~items; d = o~device(o~system, s~device); if d \== .nil then t = d~status; end
  use = "USABLE"; if s~state == "SUSPENDED" & \s~tracked then use = "UNUSABLE"
  job~show(.array~of("Session  . . . . . . . :" s~name, "Type . . . . . . . . . : *GEOMIR", "Source node  . . . . . :" s~source, "Target node  . . . . . :" s~target, "Transmission delivery  :" s~delivery, "Suspend timeout  . . . :" s~timeout, "Libraries out of sync  :" n, "", "Device     Node       Role        State      Data", s~device~left(10) s~source~left(10) "PRODUCTION " t~left(10) "USABLE", s~device~left(10) s~target~left(10) "MIRROR     " s~state~left(10) use))
::method do_dspcluinf
  use strict arg job, p
  c = self~clusterFor(job, .false); if c~name == "" | (p["CLUSTER"] \== "*" & p["CLUSTER"] \== c~name) then call as400Escape "ALC0370", ("This system is in no cluster" p["CLUSTER"]~strip("L", "*"))~strip"."; c~look(.true)
  job~show("Cluster  . . :" c~name "   as node" self~system~name "sees it"); job~show("Consistent . :" word("No Yes", 1 + (c~active & c~nodesSeen("PARTITION")~items = 0))); job~show("Messages . . :" c~queue "wait" c~wait "then" c~action); job~show(""); job~show("Node       Status     Domain     Addresses"); do n over c~nodes; job~show(n~name~left(10) n~seen~left(10) n~domain~left(10) n~addresses~makeString("L", ", ")); end
::method do_dspcrginf
  use strict arg job, p
  c = self~clusterFor(job, .false); if c~name == "" then call as400Escape "ALC0370", "This system is in no cluster."; c~look(.true)
  if p["CRG"] == "*LIST" then do; job~show("Group      Type   Status     Primary"); do n over c~groups~allIndexes~sort; g = c~groups[n]; job~show(n~left(10) "*DEV  " g~status~left(10) g~primary); end; return; end
  g = c~mustGroup(p["CRG"]); job~show(g~name "*DEV" g~status); job~show("Node       Preferred  Now        Status     Site"); do m over g~members; job~show(m[1]~left(10) m[2]~left(10) m[3]~left(10) c~node(m[1])~seen~left(10) m[4]); end; do d over g~devices; job~show("Device" d[1] d[2] "takeover address" word(d[3] "*NONE", 1)); end
::method do_wrkclu
  use strict arg job, p
  c = self~clusterFor(job, .false); if c~name == "" then call as400Escape "ALC0370", "This system is in no cluster."; c~look(.true)
  if p["OPTION"] == "*CRG" then do; w = .As400WorkList~new("Work with Cluster Resource Groups", "Group      Type   Status     Primary", "(no groups)")~option(3, "Change primary", "CHGCRGPRI" c~name "&CRG")~option(5, "Display", "DSPCRGINF *" "&CRG")~option(8, "Start", "STRCRG" c~name "&CRG")~option(9, "End", "ENDCRG" c~name "&CRG"); do n over c~groups~allIndexes~sort; g = c~groups[n]; w~row(n~left(10) "*DEV  " g~status~left(10) g~primary, "CRG", n); end; end
  else do; w = .As400WorkList~new("Work with Cluster Nodes:" c~name "at" self~system~name, "Node       Status     Device domain", "(no nodes)")~option(4, "Remove", "RMVCLUNODE" c~name "&NODE")~option(6, "Say that it failed", "CHGCLUNODE" c~name "&NODE *CHGSTS")~option(8, "Start", "STRCLUNOD" c~name "&NODE")~option(9, "End", "ENDCLUNOD" c~name "&NODE"); do n over c~nodes; w~row(n~name~left(10) n~seen~left(10) n~domain, "NODE", n~name); end; end; job~work(w)
/* the administrative domain */
::method domainOf private
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); if c~admin == .nil then call as400Escape "ALC0379", "There is no administrative domain."; if c~admin["NAME"] \== p["ADMDMN"] then call as400Escape "ALC0379", "The administrative domain is" c~admin["NAME"]"."; return c
::method do_crtcad
  use strict arg job, p
  c = self~clusterFor(job); c~must(p["CLUSTER"]); if c~admin \== .nil then call as400Escape "ALC0379", "There is a domain" c~admin["NAME"]"; a node is in one only."; if p["SYNCOPT"] \== "*LASTCHG" then call as400Escape "ALC0379", "SYNCOPT(*ACTDMN) is not modelled."
  a = .directory~new; a["NAME"] = p["ADMDMN"]; a["STATUS"] = "INACTIVE"; a["OPTION"] = p["SYNCOPT"]; l = .array~new; do x over p["DMNNODL"]; l~append(c~mustNode(x~text)~name); end; if l~items = 0 then call as400Escape "ALC0379", "The domain has no nodes."; a["NODES"] = l; c~admin = a; c~agree; job~complete("Administrative domain" a["NAME"] "is created.")
::method do_strcad
  use strict arg job, p
  c = self~domainOf(job, p); c~admin["STATUS"] = "ACTIVE"; c~agree; c~spread; job~complete("Administrative domain" c~admin["NAME"] "is active.")
::method do_endcad
  use strict arg job, p
  c = self~domainOf(job, p); c~admin["STATUS"] = "INACTIVE"; c~agree; job~complete("Administrative domain" c~admin["NAME"] "is ended.")
::method do_dltcad
  use strict arg job, p
  c = self~domainOf(job, p); if c~admin["STATUS"] == "ACTIVE" then call as400Escape "ALC0379", "The domain is active: ENDCAD."; c~admin = .nil; c~entries~empty; c~agree; job~complete("The administrative domain is deleted.")
::method do_addcadmre
  use strict arg job, p
  c = self~domainOf(job, p); if wordPos(p["RSCTYPE"], "*USRPRF *SYSVAL") = 0 then call as400Escape "ALC0379", "RSCTYPE("p["RSCTYPE"]") is not modelled: *USRPRF and *SYSVAL."; n = p["RESOURCE"]~upper; if p["RSCTYPE"] == "*USRPRF" & n == "QSECOFR" then call as400Escape "ALC0379", "QSECOFR stays each node's own here."
  v = c~valueOf(p["RSCTYPE"], n); if v == .nil then call as400Escape "ALC0379", "There is no" p["RSCTYPE"] n "here."; if p["RSCTYPE"] == "*SYSVAL" & wordPos(n, "QDATE QTIME QMODEL QCCSID QSECURITY QMQMSTS") > 0 then call as400Escape "ALC0379", n "is not a value that goes from node to node."
  d = .directory~new; do k over v~allIndexes; d[k] = v[k]~string; end; c~entries[p["RSCTYPE"] n] = d; c~agree; if c~admin["STATUS"] == "ACTIVE" then c~spread; job~complete(p["RSCTYPE"] n "is monitored.")
::method do_rmvcadmre
  use strict arg job, p
  c = self~domainOf(job, p); e = p["RSCTYPE"] p["RESOURCE"]~upper; if c~entries~remove(e) == .nil then call as400Escape "ALC0379", e "is not monitored."; c~agree; job~complete(e "is not monitored any more.")
::method do_wrkcadmre
  use strict arg job, p
  c = self~clusterFor(job, .false); if c~admin == .nil then call as400Escape "ALC0379", "There is no administrative domain."; if c~active then c~look(.true); w = .As400WorkList~new("Monitored Resources:" c~admin["NAME"] c~admin["STATUS"], "Type       Resource   Status", "(nothing is monitored)")~option(4, "Remove", "RMVCADMRE" c~name c~admin["NAME"] "&RSC &TYPE"); do e over c~entries~allIndexes~sort; parse var e type name; w~row(type~left(10) name~left(10) c~stateOfEntry(e), "RSC", name, "TYPE", type); end; job~work(w)
