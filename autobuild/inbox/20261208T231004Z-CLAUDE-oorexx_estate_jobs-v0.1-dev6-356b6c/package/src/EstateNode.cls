/* EstateNode.cls - one Estate Jobs node, the decider or an MI, on Queue Fabric.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 *
 * Each node owns one queue manager with a durable store. Nodes are wired
 * with Queue Fabric's own pieces, and nothing here re-implements them:
 *   - sender and receiver channels over queue.transport/2 (encrypted,
 *     PSK-authenticated, exact source-IP allowlist);
 *   - seven named topics, each with its own ACL, under estate/jobs;
 *   - distributed topic peers, so an MI that subscribes to
 *     estate/jobs/assign/<mi> makes the decider send it that MI's
 *     assignments and no other MI's;
 *   - QueueBrokerService for the channel pump, the listener and the
 *     authenticated heartbeat, hosted by the Runtime Registry.
 *
 * The decider is the only publisher on ASSIGN, CONTROL and DECISION; an MI
 * is the only publisher of its own CAPACITY, PROGRESS and RESULT (topic
 * grants, below). Application authorization of submit, cancel and drain
 * (ApplicationAuthorization) is stage 3b; see docs/DESIGN.md.
 *
 * Stage 3a adds the work itself. The decider keeps every unit of every plan
 * in one durable queue, ESTATE.UNITS, with Queue Fabric's backout to
 * ESTATE.UNITS.DLQ, and the plan records in EstatePlan files. A unit is
 * claimed only when an MI has a free runner for it, is assigned under a
 * lease the MI's heartbeats renew, and is acknowledged only when its result
 * is recorded. An MI runs each assignment as its own process
 * (EstateRunner.cls) and reports what became of it.
 */

/* ------------------------------------------------------------------ */
/* Link keys: one 256-bit PSK per decider-MI link, in a file of mode 600 */
/* ------------------------------------------------------------------ */
::class EstateSecrets public

::method init
  expose dir
  use strict arg config
  dir = .EstateFiles~join(config~stateDir, "secrets")
  r = .EstateCommand~run("umask 077 && mkdir -p" .EstateCommand~quote(dir) "&& chmod 700" .EstateCommand~quote(dir))
  if \r["ok"] then raise syntax 88.900 array("cannot prepare the secrets folder" dir)

::method linkName
  use strict arg a, b
  a = a~lower
  b = b~lower
  if a > b then return b || "-" || a
  return a || "-" || b

::method keyId
  use strict arg a, b
  return "estate-" || self~linkName(a, b) || "-1"

/* The key itself. It is created once, with umask 077, from /dev/urandom,
   and is never written to a log, a status file or a message. For a link
   that crosses machines the same file is placed on the other machine by
   hand (never through git): see docs/DESIGN.md, Link keys. */
::method linkKey
  expose dir
  use strict arg a, b
  name = self~linkName(a, b)
  path = dir || "/" || name || ".psk"
  if \.EstateFiles~exists(path) then do
    q = .EstateCommand~quote(path)
    r = .EstateCommand~run("umask 077 && od -An -tx1 -N32 /dev/urandom | tr -d ' \n' >" q "&& chmod 600" q)
    if \r["ok"] then raise syntax 88.900 array("cannot create the link key for" name)
    .EstateLog~progress("KEYS", "created link key" name "(256 bits, mode 600)")
  end
  mode = .EstateCommand~run("stat -c %a" .EstateCommand~quote(path))["out"]
  if mode~items = 0 then raise syntax 88.900 array("cannot read the mode of the link key for" name)
  if mode[1] \== "600" then raise syntax 88.900 array("link key for" name "has mode" mode[1] || "; it must be 600")
  lines = .EstateFiles~readLines(path)
  key = ""
  if lines~items > 0 then key = lines[1]~strip
  if key~length \= 64 then raise syntax 88.900 array("link key for" name "is not 64 hex digits")
  if \datatype(key, "X") then raise syntax 88.900 array("link key for" name "is not hexadecimal")
  return key

/* ------------------------------------------------------------------ */
/* What this machine can give: memory, disk, load and the busiest       */
/* process, so the decider sees a box saturated by other work.          */
/* ------------------------------------------------------------------ */
::class EstateMachine public

::method sample class
  use strict arg stateDir
  d = .table~new
  d["memTotalMB"] = 0
  d["memFreeMB"] = 0
  do line over .EstateFiles~readLines("/proc/meminfo")
    parse var line key ":" kb .
    if key == "MemTotal" then d["memTotalMB"] = kb % 1024
    if key == "MemAvailable" then d["memFreeMB"] = kb % 1024
  end
  load = .EstateFiles~readLines("/proc/loadavg")
  d["load1"] = ""
  if load~items > 0 then parse value load[1] with l1 .
  if load~items > 0 then d["load1"] = l1
  cpus = .EstateCommand~run("nproc")["out"]
  d["cpus"] = 1
  if cpus~items > 0 then d["cpus"] = cpus[1]~strip
  df = .EstateCommand~run("df -Pm" .EstateCommand~quote(stateDir) "| tail -1")["out"]
  d["diskFreeMB"] = 0
  if df~items > 0 then do
    parse value df[1] with . . . avail .
    d["diskFreeMB"] = avail
  end
  top = .EstateCommand~run("ps -eo pcpu=,comm= --sort=-pcpu | head -1")["out"]
  d["busiest"] = ""
  if top~items > 0 then d["busiest"] = top[1]~space
  return d

/* ------------------------------------------------------------------ */
/* One node                                                             */
/* ------------------------------------------------------------------ */
::class EstateNode public
::attribute id get
::attribute state get

::constant ADMIN "estate.admin"
::constant DOMAIN "ESTATE"
::constant DEPTH 10000

/* the seven named topics: name, root, the role that publishes */
::method topicTable class
  t = .array~new
  t~append(.array~of("ESTATE.CAPACITY", "estate/jobs/capacity", "MI"))
  t~append(.array~of("ESTATE.DEMAND", "estate/jobs/demand", "SUBMIT"))
  t~append(.array~of("ESTATE.ASSIGN", "estate/jobs/assign", "DECIDER"))
  t~append(.array~of("ESTATE.CONTROL", "estate/jobs/control", "DECIDER"))
  t~append(.array~of("ESTATE.PROGRESS", "estate/jobs/progress", "MI"))
  t~append(.array~of("ESTATE.RESULT", "estate/jobs/result", "MI"))
  t~append(.array~of("ESTATE.DECISION", "estate/jobs/decision", "DECIDER"))
  return t

::method init
  expose config topology id me isDecider peers nodeDir state stopping capacity pings counts startedAt plans inflight cooling waiting procs knobs
  use strict arg config, id
  topology = .EstateTopology~new(config)
  me = topology~node(id)
  if me == .nil then raise syntax 88.900 array("no estate node called" id "in config/estate.json")
  id = me["id"]
  isDecider = topology~isDecider(id)
  peers = topology~peersOf(id)
  nodeDir = .EstateFiles~join(config~stateDir, "nodes/" || id~lower)
  r = .EstateCommand~run("umask 077 && mkdir -p" .EstateCommand~quote(nodeDir || "/requests") .EstateCommand~quote(nodeDir || "/qm"))
  if \r["ok"] then raise syntax 88.900 array("cannot prepare" nodeDir)
  state = "NEW"
  stopping = .false
  capacity = .table~new
  pings = .table~new
  counts = .table~new
  do k over .array~of("capacity", "demand", "progress", "result", "assign", "control", "published", "errors", "deadLettered", "units", "unitsOk", "unitsRetried", "unitsSplit", "unitsDead")
    counts[k] = 0
  end
  startedAt = .EstateNode~now
  plans = .table~new
  inflight = .table~new
  cooling = .table~new
  waiting = .table~new
  procs = .table~new
  knobs = .EstateNode~unitKnobs(config)

/* config "units", with the defaults written down in one place */
::method unitKnobs class
  use strict arg config
  u = .EstateFiles~plain(config~setting("units"))
  if u == .nil then u = .table~new
  k = .table~new
  k["leaseSeconds"] = valueOr(u, "leaseSeconds", 60)
  k["heartbeatSeconds"] = valueOr(u, "heartbeatSeconds", 5)
  k["stallSeconds"] = valueOr(u, "stallSeconds", 900)
  k["maxAttempts"] = valueOr(u, "maxAttempts", 2)
  k["splitOnKill"] = (valueOr(u, "splitOnKill", .true) == .true)
  k["minFreeMemoryPercent"] = valueOr(u, "minFreeMemoryPercent", 8)
  k["readQuotaBytes"] = valueOr(u, "readQuotaBytes", 0)
  k["writeQuotaBytes"] = valueOr(u, "writeQuotaBytes", 0)
  k["refusedCooldownSeconds"] = valueOr(u, "refusedCooldownSeconds", 30)
  return k

::method now class
  return date("S") time("L")

::method role
  expose isDecider
  if isDecider then return "decider"
  return "mi"

::method appPrincipal
  expose id isDecider
  if isDecider then return "estate.decider"
  return "estate.mi." || id~lower

::method wirePrincipal
  use strict arg nodeId
  return "estate.wire." || nodeId~lower

::method xmit
  use strict arg nodeId
  return "XMIT." || nodeId~upper

::method channelName
  use strict arg from, to
  return from~upper || ".TO." || to~upper

/* --- crypto first: every object made after this uses OpenSSL ------- */
::method installCrypto
  expose config
  libDir = .EstateNatives~new(config)~libDir
  broker = .RuntimeImplementationBroker~new
  installed = .CryptoForeignRuntimeInstaller~install(libDir || "/openssl_direct.bridge.json", broker, 1000, "foreign.openssl.crypto", libDir || "/openssl_compat.bridge.json")
  d = .SHA256~new("abc")~digest
  e = broker~lastEvidence
  accelerated = .false
  if e \== .nil then if e~providerId == "foreign.openssl.crypto" & e~outcomeCode == "COMPLETED" then accelerated = .true
  if d \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then raise syntax 88.900 array("SHA-256 gave a wrong answer at boot")
  required = .true
  c = config~setting("crypto")
  if c \== .nil then if c~hasIndex("requireAccelerated") then required = (c["requireAccelerated"] == .true)
  if accelerated then .EstateLog~progress("BOOT", "crypto: SHA-256 answered by foreign.openssl.crypto")
  else if required then raise syntax 88.900 array("crypto provider not answering and crypto.requireAccelerated is true; run: rexx bin/estate.rex check")
  else .EstateLog~warn("BOOT", "crypto: native ooRexx fallback (about 200 times slower)")
  return installed

/* --- build the queue manager and its wiring, idempotently ----------- */
::method build
  expose config id me isDecider peers nodeDir manager codec channels topics remote listener service secrets knobs
  admin = self~ADMIN
  codec = .QueueGraphPayloadCodec~new
  ignore = .QueueDistributedTopicSupport~registerTypes(codec)
  manager = .ObjectQueueManager~new(nodeDir || "/qm", codec, admin)
  do w over manager~recoveryWarnings
    .EstateLog~warn("QUEUE", "recovery:" w)
  end

  queues = .array~of("DT.CTRL", "DT.PUB", "DT.DIST")
  do p over peers
    queues~append(self~xmit(p["id"]))
  end
  if isDecider then inbound = .array~of("IN.CAPACITY", "IN.DEMAND", "IN.PROGRESS", "IN.RESULT")
  else inbound = .array~of("MI.ASSIGN", "MI.CONTROL")
  queues~appendAll(inbound)
  queues~append("NODE.DLQ")
  if isDecider then queues~appendAll(.array~of("ESTATE.UNITS", "ESTATE.UNITS.DLQ"))
  do q over queues
    if manager~queue(q) == .nil then call must manager~createQueue(q, "PERMANENT", self~DOMAIN, self~DEPTH, admin), "create queue" q
  end
  /* a unit that has failed units.maxAttempts times is moved to the dead
     letter queue by Queue Fabric itself, on the nack that reaches it */
  if isDecider then call must manager~configureBackout("ESTATE.UNITS", knobs["maxAttempts"], "ESTATE.UNITS.DLQ", admin), "backout ESTATE.UNITS"
  /* a message this node cannot handle three times is set aside in
     NODE.DLQ, so one bad message never stops the queue behind it */
  do q over inbound
    call must manager~configureBackout(q, 3, "NODE.DLQ", admin), "backout" q
  end
  do p over peers
    call must manager~grant("DT.CTRL", self~wirePrincipal(p["id"]), .QueueAccess~PUT, admin), "grant DT.CTRL to" p["id"]
    call must manager~grant("DT.PUB", self~wirePrincipal(p["id"]), .QueueAccess~PUT, admin), "grant DT.PUB to" p["id"]
  end

  secrets = .EstateSecrets~new(config)
  transport = .QueueSocketClientTransport~new(admin, codec)
  do p over peers
    key = secrets~linkKey(id, p["id"])
    call present transport~registerEndpoint(p["queueManager"], p["address"], p["listenPort"], self~wirePrincipal(id), secrets~keyId(id, p["id"]), key, 3000), "endpoint" p["id"]
    drop key
  end
  channels = .QueueChannelFabric~new(me["queueManager"], manager, transport, admin)
  do p over peers
    out = self~channelName(id, p["id"])
    in = self~channelName(p["id"], id)
    if channels~senderChannel(out) == .nil then call must channels~defineSenderChannel(out, self~xmit(p["id"]), p["queueManager"], out, admin, self~wirePrincipal(id), 0, "PERMANENT", admin), "sender" out
    call must channels~startSenderChannel(out, admin), "start" out
    if channels~receiverChannel(in) == .nil then call must channels~defineReceiverChannel(in, p["queueManager"], self~wirePrincipal(p["id"]), "PERMANENT", admin), "receiver" in
    call must channels~startReceiverChannel(in, admin), "start" in
    ctrl = p["id"]~upper || ".CTRL"
    pub = p["id"]~upper || ".PUB"
    if channels~remoteQueue(ctrl) == .nil then call must channels~defineRemoteQueue(ctrl, "DT.CTRL", p["queueManager"], self~xmit(p["id"]), out, self~DOMAIN, "PERMANENT", admin, admin), "remote queue" ctrl
    if channels~remoteQueue(pub) == .nil then call must channels~defineRemoteQueue(pub, "DT.PUB", p["queueManager"], self~xmit(p["id"]), out, self~DOMAIN, "PERMANENT", admin, admin), "remote queue" pub
  end

  topics = .QueueTopicFabric~new(manager, admin)
  do t over .EstateNode~topicTable
    if topics~topic(t[1]) == .nil then call must topics~defineTopic(t[1], t[2], "PERMANENT", self~DOMAIN, admin), "topic" t[1]
    publisher = ""
    if t[3] == "DECIDER" & isDecider then publisher = "estate.decider"
    if t[3] == "MI" & \isDecider then publisher = self~appPrincipal
    if t[3] == "SUBMIT" & isDecider then publisher = "estate.submit"
    if publisher \== "" then call must topics~grantTopicAccess(t[1], publisher, .QueueTopicAccess~PUBLISH, admin), "grant publish" t[1]
  end
  if isDecider then do
    call subscribeOnce topics, "D.CAPACITY", "ESTATE.CAPACITY", "+", "IN.CAPACITY", admin
    call subscribeOnce topics, "D.DEMAND", "ESTATE.DEMAND", "#", "IN.DEMAND", admin
    call subscribeOnce topics, "D.PROGRESS", "ESTATE.PROGRESS", "#", "IN.PROGRESS", admin
    call subscribeOnce topics, "D.RESULT", "ESTATE.RESULT", "#", "IN.RESULT", admin
  end
  else do
    call subscribeOnce topics, "MI.ASSIGN", "ESTATE.ASSIGN", id~lower, "MI.ASSIGN", admin
    call subscribeOnce topics, "MI.CONTROL.SELF", "ESTATE.CONTROL", id~lower, "MI.CONTROL", admin
    call subscribeOnce topics, "MI.CONTROL.ALL", "ESTATE.CONTROL", "all", "MI.CONTROL", admin
  end

  remote = .QueueDistributedTopicFabric~new(me["queueManager"], manager, topics, channels, "DT.CTRL", "DT.PUB", "DT.DIST", admin)
  do p over peers
    do t over .EstateNode~topicTable
      if remote~peer(p["queueManager"], t[1]) == .nil then call must remote~definePeer(p["queueManager"], t[1], t[1], p["id"]~upper || ".CTRL", p["id"]~upper || ".PUB", "PERMANENT", .false, admin), "topic peer" p["id"] t[1]
    end
  end

  listener = .QueueSocketListener~new(me["queueManager"], me["address"], me["listenPort"], channels, codec)
  do p over peers
    key = secrets~linkKey(id, p["id"])
    call present listener~trustPeer(p["queueManager"], self~wirePrincipal(p["id"]), secrets~keyId(id, p["id"]), key, .array~of(p["address"])), "trust" p["id"]
    drop key
  end
  heartbeat = 30
  leases = config~setting("leases")
  if leases \== .nil then if leases~hasIndex("heartbeatSeconds") then heartbeat = "" || leases["heartbeatSeconds"]
  service = .QueueBrokerService~new("estate.broker." || id~lower, channels, listener, .nil, admin, 0.05, 0.25, 30, heartbeat)
  .EstateLog~progress("QUEUE", me["queueManager"] "ready:" queues~items "queues," .EstateNode~topicTable~items "topics," peers~items "peer(s), store" nodeDir || "/qm")
  return self

/* registerEndpoint and trustPeer answer the endpoint or peer they made */
present: procedure
  use arg made, what
  if made == .nil then raise syntax 88.900 array(what "was not made")
  return

subscribeOnce: procedure
  use arg topics, name, topic, pattern, queue, admin
  if topics~subscription(name) == .nil then call must topics~subscribe(name, topic, pattern, queue, "PERMANENT", admin), "subscribe" name
  return

must: procedure
  use arg outcome, what
  if outcome == .nil then raise syntax 88.900 array(what "returned nothing")
  if \outcome~ok then raise syntax 88.900 array(what "failed:" outcome~code outcome~detail)
  return

/* --- the broker service, hosted by the Runtime Registry -------------- */
::method startBroker
  expose service kernel generation lease id
  .local["ESTATE.BROKER.SERVICE"] = service
  verifier = .RuntimePinnedSourceVerifier~new
  kernel = .RuntimeKernel~new(verifier)
  lines = .array~new
  lines~append("::class EstateBrokerModule public")
  lines~append("::method init")
  lines~append("  expose service")
  lines~append('  service = .local["ESTATE.BROKER.SERVICE"]')
  do m over .array~of("runtimeSelfTest", "runtimeStart", "runtimeQuiesce", "runtimeStop")
    lines~append("::method" m)
    lines~append("  expose service")
    lines~append("  return service~" || m)
  end
  lines~append("::method runtimePrepare")
  lines~append("  expose service")
  lines~append("  use arg context")
  lines~append("  return service~runtimePrepare(context)")
  lines~append("::method brokerState")
  lines~append("  expose service")
  lines~append("  return service~state")
  artifactId = "estate-broker:" || id~lower || ":" || .EstateNode~module_version
  artifact = .RuntimeArtifact~new("estate.broker.service", "SERVICE", .EstateNode~module_version, artifactId, "EstateBrokerModule", lines)
  call must verifier~pin(artifact~artifactId, artifact~sourceLines), "pin broker module"
  staged = kernel~stage("estate", artifact)
  call must staged, "stage broker module"
  generation = staged~value
  activated = kernel~activate("estate", "estate.broker.service", generation~generationId)
  if \activated~ok then do
    why = service~lastError
    if service~listener \== .nil then why = why service~listener~lastError
    ignore = service~stop
    raise syntax 88.900 array("activate broker module failed:" activated~code activated~detail "-" why)
  end
  acquired = kernel~acquire("estate", "estate.broker.service")
  call must acquired, "acquire broker module"
  lease = acquired~value
  if service~state \= .QueueBrokerServiceState~RUNNING then raise syntax 88.900 array("broker service is" service~state "after activation:" service~lastError)
  .EstateLog~progress("QUEUE", "broker running under the Runtime Registry (generation" generation~generationId || ", state" generation~state || ")")
  return

must: procedure
  use arg outcome, what
  if outcome == .nil then raise syntax 88.900 array(what "returned nothing")
  if \outcome~ok then raise syntax 88.900 array(what "failed:" outcome~code outcome~detail)
  return

/* --- run until a stop request ---------------------------------------- */
::method run
  expose config id me isDecider nodeDir manager topics remote service state stopping capacity startedAt
  /* time("T") is ten digits; at the default NUMERIC DIGITS 9 every
     deadline below would be rounded to ten seconds */
  numeric digits 20
  self~installCrypto
  self~build
  self~startBroker
  state = "RUNNING"
  self~writeBrokerFile
  if isDecider then do
    self~seedCapacity
    self~loadPlans
  end
  else self~clearOrphans
  interval = 15
  c = config~setting("capacity")
  if c \== .nil then if c~hasIndex("intervalSeconds") then interval = "" || c["intervalSeconds"]
  nextCapacity = 0
  nextStatus = 0
  .EstateLog~progress("RUN", self~role id "running on" me["address"] || ":" || me["listenPort"] "(" || me["queueManager"] || ")")
  do until stopping
    if \self~tick then call SysSleep 1
    if \isDecider then if time("T") >= nextCapacity then do
      if self~guarded("publishCapacity", interval) then nextCapacity = time("T") + interval
      else nextCapacity = time("T") + 5
    end
    if time("T") >= nextStatus then do
      ignore = self~guarded("writeStatus")
      nextStatus = time("T") + 2
    end
    call SysSleep 0.1
  end
  self~shutdown
  return 0

/* One pass: move Queue Fabric traffic, then this node's own queues and
   requests. A fault is logged and counted and the loop goes on: a node
   that stops on the first bad message is a node nobody can rely on. */
::method tick private
  expose remote isDecider
  ok = .true
  do step over .array~of("syncDirtyInterests", "pumpControlIngress", "pumpPublicationIngress", "pumpDistribution")
    if \self~guarded("fabric", step) then ok = .false
  end
  if \isDecider then do
    ok = ok & self~guarded("drain", "MI.CONTROL", "onControl")
    ok = ok & self~guarded("drain", "MI.ASSIGN", "onAssign")
    ok = ok & self~guarded("pollUnits")
  end
  else do
    ok = ok & self~guarded("drain", "IN.CAPACITY", "onCapacity")
    ok = ok & self~guarded("drain", "IN.PROGRESS", "onProgress")
    ok = ok & self~guarded("drain", "IN.RESULT", "onResult")
    ok = ok & self~guarded("drain", "IN.DEMAND", "onDemand")
    ok = ok & self~guarded("checkLeases")
    ok = ok & self~guarded("assignUnits")
  end
  ok = ok & self~guarded("takeRequests")
  return ok

::method fabric
  expose remote
  use strict arg step
  if step == "syncDirtyInterests" then r = remote~syncDirtyInterests(self~ADMIN)
  else r = remote~send(step, 0, self~ADMIN)
  if \r~ok then raise syntax 88.900 array(step "failed:" r~code r~detail)
  return

/* run one method; a syntax error in it is logged and answered .false */
::method guarded private
  use strict arg name, ...
  signal on syntax name fault
  args = arg(2, "A")
  if value("ESTATE_TRACE", , "ENVIRONMENT") == "1" then .EstateLog~progress("TRACE", name args~makeString("L", " "))
  self~sendWith(name, args)
  return .true
fault:
  co = condition("O")
  self~count("errors")
  .EstateLog~error("RUN", name || ":" co["MESSAGE"] "(line" co["POSITION"] || ")")
  return .false

::method count
  expose counts
  use strict arg k
  counts[k] = counts[k] + 1

/* claim, handle, then ack: a message handled is acknowledged; one whose
   handler fails is given back for another try (nack), and after three
   failures Queue Fabric moves it to NODE.DLQ: never silently dropped, and
   never left at the head of the queue for ever */
::method drain
  expose manager
  use strict arg queue, handler
  do forever
    c = manager~claim(queue, self~ADMIN)
    if \c~ok then do
      if c~code \= "QUEUE_EMPTY" then .EstateLog~warn("QUEUE", queue "claim:" c~code c~detail)
      leave
    end
    package = c~value
    if self~guarded(handler, package) then ignore = manager~ack(queue, package~packageId, package~claimToken, self~ADMIN)
    else do
      r = manager~nack(queue, package~packageId, package~claimToken, self~ADMIN)
      if r~ok then if r~value~currentQueue == "NODE.DLQ" then do
        self~count("deadLettered")
        .EstateLog~error("QUEUE", queue handler "failed three times on message" package~packageId || "; moved to NODE.DLQ")
        iterate
      end
      .EstateLog~error("QUEUE", queue handler "failed; message given back for another try")
      leave
    end
  end

::method publish private
  expose topics
  use strict arg topic, subtopic, payload, retain = .false, expirySeconds = 0
  options = .table~new
  options["subtopic"] = subtopic
  options["persistent"] = .true
  options["retain"] = retain
  if expirySeconds > 0 then options["expirySeconds"] = expirySeconds
  options["securityDomain"] = self~DOMAIN
  principal = self~appPrincipal
  r = topics~publish(topic, payload, options, principal)
  if \r~ok then raise syntax 88.900 array("publish" topic subtopic "failed:" r~code r~detail)
  self~count("published")
  return r~value

/* --- MI ---------------------------------------------------------------- */
::method publishCapacity
  expose config id me nodeDir counts
  use strict arg interval
  d = .EstateMachine~sample(config~stateDir)
  d["mi"] = "" || id~lower
  d["queueManager"] = me["queueManager"]
  d["runners"] = valueOr(me, "runners", 1)
  d["workgroup"] = valueOr(me, "workgroup", "")
  d["abilities"] = valueOr(me, "abilities", .array~new)
  d["unitsRunning"] = self~unitsRunning
  d["assignmentsReceived"] = counts["assign"]
  d["at"] = .EstateNode~now
  d["nodeVersion"] = .EstateNode~module_version
  /* retained, and gone after three missed adverts: a dead MI stops being
     offered work without anyone having to notice it is dead */
  ignore = self~publish("ESTATE.CAPACITY", id~lower, d, .true, interval * 3)

::method onControl
  expose id procs
  use strict arg package
  p = package~payload
  self~count("control")
  kind = p["kind"]
  .EstateLog~progress("CONTROL", "received" kind "from the decider")
  if kind == "PING" then do
    reply = .table~new
    reply["kind"] = "PONG"
    reply["mi"] = id~lower
    reply["nonce"] = p["nonce"]
    reply["at"] = .EstateNode~now
    ignore = self~publish("ESTATE.PROGRESS", id~lower || "/ping", reply)
  end
  if kind == "CANCEL" then do
    proc = procs[p["attemptId"]]
    if proc == .nil then .EstateLog~detail("CONTROL", "cancel for" p["attemptId"] "- not running here")
    else do
      .EstateLog~warn("UNIT", p["attemptId"] "cancelled by the decider:" p["reason"])
      proc~cancel
    end
  end
  if kind == "DRAIN" then .EstateLog~warn("CONTROL", "drain requested; draining an MI is stage 3b")

::method onAssign
  expose id
  use strict arg package
  p = package~payload
  self~count("assign")
  if p["kind"] == "UNIT" then do
    self~startUnit(p)
    return
  end
  .EstateLog~progress("ASSIGN", "received unit" p["unit"] "(" || p["kind"] || ")")
  /* the stage 2 round trip, kept for estate.rex assign-test */
  reply = .table~new
  reply["kind"] = "ASSIGN_SEEN"
  reply["mi"] = id~lower
  reply["unit"] = p["unit"]
  reply["nonce"] = p["nonce"]
  reply["at"] = .EstateNode~now
  ignore = self~publish("ESTATE.PROGRESS", id~lower || "/" || p["unit"], reply)

/* --- MI: running units ------------------------------------------------- */
::method unitsDir
  expose nodeDir
  return nodeDir || "/units"

::method unitsRunning
  expose procs
  return procs~items

/* Unit processes left by an earlier run of this MI belong to attempts the
   decider has since given up on (their leases ran out with the MI). They
   are killed and their folders removed; the decider assigns the units
   again. */
::method clearOrphans
  dir = self~unitsDir
  ignore = .EstateFiles~mkdirs(dir)
  n = 0
  do f over .EstateCommand~run("ls -1" .EstateCommand~quote(dir))["out"]
    d = dir || "/" || f
    lines = .EstateFiles~readLines(d || "/pid")
    if lines~items > 0 then do
      ignore = .EstateCommand~run("kill -9 -- -" || lines[1]~strip "2>/dev/null; true")
    end
    ignore = .EstateCommand~run("rm -rf" .EstateCommand~quote(d))
    n += 1
  end
  if n > 0 then .EstateLog~warn("UNIT", "cleared" n "unit folder(s) left by an earlier run of this MI")

::method memoryPercentFree private
  total = 0
  avail = 0
  do line over .EstateFiles~readLines("/proc/meminfo")
    if word(line, 1) == "MemTotal:" then total = word(line, 2)
    if word(line, 1) == "MemAvailable:" then avail = word(line, 2)
  end
  if total = 0 then return 100
  return avail * 100 % total

::method memoryFreeMB private
  do line over .EstateFiles~readLines("/proc/meminfo")
    if word(line, 1) == "MemAvailable:" then return word(line, 2) % 1024
  end
  return 0

::method startUnit
  expose id me procs knobs config
  use strict arg p
  attemptId = p["attemptId"]
  if procs~hasIndex(attemptId) then do
    .EstateLog~detail("UNIT", attemptId "already running here; duplicate assignment ignored")
    return
  end
  runners = valueOr(me, "runners", 1)
  why = ""
  select
    when procs~items >= runners then why = "no free runner (" || procs~items "of" runners "busy)"
    when self~memoryPercentFree < knobs["minFreeMemoryPercent"] then why = "memory below the floor of" knobs["minFreeMemoryPercent"] || "% free"
    when self~memoryFreeMB < valueOr(p, "minMemoryMB", 0) then why = "the unit needs" p["minMemoryMB"] "MB and" self~memoryFreeMB "MB are free"
    otherwise nop
  end
  if why \== "" then do
    .EstateLog~warn("UNIT", "refused" attemptId || ":" why)
    ignore = self~sendProgress("REFUSED", attemptId, why)
    return
  end
  dir = self~unitsDir || "/" || .EstateUnitProcess~folderName(attemptId)
  r = .EstateCommand~run("rm -rf" .EstateCommand~quote(dir) "&& umask 077 && mkdir -p" .EstateCommand~quote(dir))
  if \r["ok"] then raise syntax 88.900 array("cannot make the unit folder" dir)
  spec = .table~new
  spec["attemptId"] = attemptId
  spec["attempt"] = p["attempt"]
  spec["unit"] = p["unit"]
  spec["readQuota"] = valueOr(p, "readQuota", 0)
  spec["writeQuota"] = valueOr(p, "writeQuota", 0)
  .EstateFiles~writeJson(dir || "/unit.json", spec)
  proc = .EstateUnitProcess~new(attemptId, dir, p)
  root = config~root
  command = .EstateNamespace~new(config)~command(.EstateFiles~join(root, "bin/unit.rex"), .EstateCommand~quote(root) .EstateCommand~quote(dir))
  pid = proc~start(command)
  procs[attemptId] = proc
  .EstateLog~progress("UNIT", "started" attemptId "(attempt" p["attempt"] || ", process" pid || ")")
  ignore = self~sendProgress("STARTED", attemptId, "process" pid)

::method sendProgress private
  expose id
  use strict arg kind, attemptId, text = ""
  m = .table~new
  m["kind"] = kind
  m["mi"] = id~lower
  m["attemptId"] = attemptId
  m["text"] = text
  m["at"] = .EstateNode~now
  return self~publish("ESTATE.PROGRESS", id~lower || "/unit", m)

/* every pass: each unit's state, its heartbeat to the decider, the memory
   floor, and a result for every unit that has finished */
::method pollUnits
  expose id procs knobs
  numeric digits 20
  if procs~items = 0 then return
  now = time("T")
  /* the floor first: below it, the unit using most memory is killed, and
     the decider is told it was memory, so it splits rather than repeats */
  if self~memoryPercentFree < knobs["minFreeMemoryPercent"] then do
    biggest = .nil
    most = -1
    do proc over procs~allItems
      if proc~cancelling then iterate
      kb = proc~residentKB
      if kb > most then do
        most = kb
        biggest = proc
      end
    end
    if biggest \== .nil then do
      .EstateLog~warn("UNIT", "memory below" knobs["minFreeMemoryPercent"] || "% free: killing" biggest~attemptId "(" || most % 1024 "MB resident)")
      biggest~kill("KILLED_MEMORY")
    end
  end
  do attemptId over procs~allIndexes
    proc = procs[attemptId]
    o = proc~poll(knobs["stallSeconds"])
    if o == "" then do
      if now >= proc~nextBeat then do
        ignore = self~sendProgress("HEARTBEAT", attemptId, proc~phase)
        proc~nextBeat = now + knobs["heartbeatSeconds"]
      end
      iterate
    end
    m = .table~new
    m["kind"] = "UNIT"
    m["mi"] = id~lower
    m["attemptId"] = attemptId
    do k over o~allIndexes
      m[k] = o[k]
    end
    m["at"] = .EstateNode~now
    ignore = self~publish("ESTATE.RESULT", id~lower || "/unit", m)
    verbText = "finished"
    if o["disposition"] \== "COMPLETED" then verbText = "ended"
    status = ""
    if o~hasIndex("result") then status = o["result"]["status"] o["result"]["failClass"]
    .EstateLog~progress("UNIT", verbText attemptId || ":" o["disposition"] status o["detail"])
    procs~remove(attemptId)
    proc~remove
  end

/* --- decider ----------------------------------------------------------- */
::method seedCapacity
  expose topics capacity
  numeric digits 20
  n = 0
  do r over topics~retainedPublications
    if r~topicName \== "ESTATE.CAPACITY" then iterate
    p = r~payload
    p["seenT"] = time("T")
    capacity[p["mi"]] = p
    n += 1
  end
  .EstateLog~progress("DECIDE", "estate view seeded from" n "retained capacity advert(s)")

::method onCapacity
  expose capacity
  use strict arg package
  numeric digits 20
  p = package~payload
  self~count("capacity")
  isNew = \capacity~hasIndex(p["mi"])
  p["seenT"] = time("T")
  capacity[p["mi"]] = p
  if isNew then .EstateLog~progress("DECIDE", "MI" p["mi"] "advertised:" p["runners"] "runner(s)," p["memFreeMB"] "MB free, load" p["load1"] "on" p["cpus"] "CPU(s), busiest:" p["busiest"])

::method onProgress
  expose pings inflight cooling knobs manager
  use strict arg package
  numeric digits 20
  p = package~payload
  self~count("progress")
  kind = p["kind"]
  if kind == "PONG" | kind == "ASSIGN_SEEN" then do
    if pings~hasIndex(p["nonce"]) then do
      e = pings[p["nonce"]]
      e["answeredBy"] = p["mi"]
      e["answeredAt"] = .EstateNode~now
      e["kind"] = kind
    end
    .EstateLog~progress("DECIDE", kind "from" p["mi"] "nonce" p["nonce"])
    return
  end
  e = inflight[p["attemptId"]]
  if e == .nil then return
  if e["mi"] \== p["mi"] then do
    .EstateLog~warn("DECIDE", kind "for" p["attemptId"] "from" p["mi"] || ", which does not hold it; ignored")
    return
  end
  select
    when kind == "STARTED" | kind == "HEARTBEAT" then do
      /* the lease runs from the last word from the MI that holds it */
      e["deadline"] = time("T") + knobs["leaseSeconds"]
      e["phase"] = p["text"]
    end
    when kind == "REFUSED" then do
      .EstateLog~warn("DECIDE", p["mi"] "refused" p["attemptId"] || ":" p["text"] "- the unit goes back to the queue and" p["mi"] "rests" knobs["refusedCooldownSeconds"] "s")
      cooling[p["mi"]] = time("T") + knobs["refusedCooldownSeconds"]
      inflight~remove(p["attemptId"])
      ignore = manager~release("ESTATE.UNITS", e["packageId"], e["claimToken"], self~ADMIN, "refused by" p["mi"])
    end
    otherwise .EstateLog~warn("DECIDE", "unknown progress kind" kind "from" p["mi"])
  end

::method onResult
  expose inflight plans
  use strict arg package
  p = package~payload
  self~count("result")
  if p["kind"] \== "UNIT" then return
  if p~hasIndex("result") then if \p["result"]~isA(.MapCollection) then raise syntax 88.900 array("result for" p["attemptId"] "from" p["mi"] "carries a malformed verdict")
  attemptId = p["attemptId"]
  e = inflight[attemptId]
  if e == .nil then do
    self~lateResult(p)
    return
  end
  if e["mi"] \== p["mi"] then do
    .EstateLog~warn("DECIDE", "result for" attemptId "from" p["mi"] || ", which does not hold it; refused")
    return
  end
  inflight~remove(attemptId)
  self~settle(e, p["disposition"], valueOr(p, "result", .nil), valueOr(p, "detail", ""))

/* A result for an attempt this decider is not waiting for: one it gave up
   on (its lease ran out), or one from before a restart of this decider. A
   unit's work depends only on its definition, and its outputs are named by
   their content, so an OK result for a unit the plan still needs is as
   good as any; it is kept, and the queued copy is discarded when it comes
   round. Anything else is refused. */
::method lateResult private
  expose plans
  use strict arg p
  parse value p["attemptId"] with planId "/" unitId "#" .
  plan = plans[planId]
  res = valueOr(p, "result", .nil)
  if plan \== .nil & p["disposition"] == "COMPLETED" & res \== .nil then do
    if res["status"] == "OK" & plan~wants(unitId) then do
      why = self~outputsMissing(res)
      if why == "" then do
        plan~recordResult(unitId, res)
        self~count("unitsOk")
        .EstateLog~progress("DECIDE", "kept the OK result of" p["attemptId"] "from" p["mi"] "(an attempt from before; the unit's work is the same)")
        self~advance(plan)
        return
      end
    end
  end
  .EstateLog~warn("DECIDE", "result for" p["attemptId"] "(" || p["disposition"] || ") from" p["mi"] "refused: not an attempt this decider is waiting for")

/* the outputs a result names must be in the store, whole */
::method outputsMissing private
  expose store
  use strict arg res
  do o over res["outputs"]
    ref = .EstateMaterialRef~fromTable(o)
    known = store~describe(ref~objectId)
    if known == .nil then return "output" ref~objectId "is not in the store"
    if known~sha256 \== ref~sha256 | known~sizeBytes \= ref~sizeBytes then return "output" ref~objectId "does not match the store's record"
  end
  return ""

/* what becomes of an attempt, by what the MI saw and what the unit said */
::method settle private
  expose plans manager knobs apps pctx
  use strict arg e, disposition, res, detail
  plan = plans[e["planId"]]
  unitId = e["unitId"]
  status = ""
  failClass = ""
  reason = detail
  if res \== .nil then do
    status = res["status"]
    failClass = res["failClass"]
    reason = res["reason"]
  end
  where = e["attemptId"] "on" e["mi"]
  if plan == .nil | \plan~wants(unitId) then do
    .EstateLog~warn("DECIDE", where "settled for a plan that no longer needs it; message removed")
    ignore = manager~ack("ESTATE.UNITS", e["packageId"], e["claimToken"], self~ADMIN)
    return
  end
  memory = disposition == "KILLED_MEMORY"
  if status == "FAILED" & failClass == "ENVIRONMENT" & reason~left(6) == "MEMORY" then memory = .true
  select
    when disposition == "COMPLETED" & status == "OK" then do
      why = self~outputsMissing(res)
      if why \== "" then do
        .EstateLog~error("DECIDE", where "answered OK but" why || "; counted as a failed attempt")
        self~retry(plan, e, "OK without its outputs:" why)
        return
      end
      plan~recordResult(unitId, res)
      ignore = manager~ack("ESTATE.UNITS", e["packageId"], e["claimToken"], self~ADMIN)
      self~count("unitsOk")
      .EstateLog~progress("DECIDE", "unit" unitId "of" plan~planId "done on" e["mi"] self~countersText(res))
      self~advance(plan)
    end
    when memory then do
      unit = plan~unit(unitId)
      kind = apps~app(plan~appId)~kindNamed(unit~kind)
      parts = .nil
      if knobs["splitOnKill"] & kind \== .nil then if kind~splittable then parts = apps~app(plan~appId)~split(unit, pctx)
      if parts == .nil then do
        .EstateLog~warn("DECIDE", where "ran out of memory and cannot be split")
        self~retry(plan, e, "memory:" reason)
        return
      end
      plan~replaceLeaf(unitId, parts)
      ids = .array~new
      do u over parts
        self~queueUnit(plan~planId, u~unitId)
        ids~append(u~unitId)
      end
      plan~markQueued(ids)
      ignore = manager~ack("ESTATE.UNITS", e["packageId"], e["claimToken"], self~ADMIN)
      self~count("unitsSplit")
      .EstateLog~warn("DECIDE", where "ran out of memory: split into" ids~makeString("L", ", "))
    end
    when status == "FAILED" & (failClass == "INPUT" | failClass == "CODE") then do
      /* the same unit would fail the same way again: no retry */
      self~deadLetter(e, failClass || ":" reason)
      plan~setState("FAILED", "unit" unitId "failed (" || failClass || "):" reason)
      .EstateLog~error("DECIDE", "plan" plan~planId "FAILED: unit" unitId failClass reason)
    end
    when disposition == "COMPLETED" & status == "REFUSED" then do
      .EstateLog~warn("DECIDE", where "refused by the application:" reason)
      self~coolDown(e["mi"])
      ignore = manager~release("ESTATE.UNITS", e["packageId"], e["claimToken"], self~ADMIN, "application refused on" e["mi"])
    end
    otherwise self~retry(plan, e, space(disposition status failClass reason))
  end

::method coolDown private
  expose cooling knobs
  use strict arg mi
  numeric digits 20
  cooling[mi] = time("T") + knobs["refusedCooldownSeconds"]

/* a failed attempt: back to the queue, or, at units.maxAttempts, to the
   dead letter queue by Queue Fabric's backout, and the plan fails */
::method retry private
  expose manager
  use strict arg plan, e, why
  r = manager~nack("ESTATE.UNITS", e["packageId"], e["claimToken"], self~ADMIN)
  if \r~ok then do
    .EstateLog~error("DECIDE", "nack of" e["attemptId"] "failed:" r~code r~detail)
    return
  end
  if r~value~currentQueue == "ESTATE.UNITS.DLQ" then do
    self~count("unitsDead")
    plan~setState("FAILED", "unit" e["unitId"] "failed" r~value~backoutCount "times; last:" why)
    .EstateLog~error("DECIDE", "plan" plan~planId "FAILED: unit" e["unitId"] "dead-lettered after" r~value~backoutCount "attempts; last:" why)
    return
  end
  self~count("unitsRetried")
  .EstateLog~warn("DECIDE", e["attemptId"] "on" e["mi"] "failed (" || why~strip || "); queued again")

/* straight to the dead letter queue, with the reason, then removed */
::method deadLetter private
  expose manager
  use strict arg e, why
  m = .table~new
  m["planId"] = e["planId"]
  m["unitId"] = e["unitId"]
  m["attemptId"] = e["attemptId"]
  m["reason"] = why
  options = .table~new
  options["persistent"] = .true
  r = manager~put("ESTATE.UNITS.DLQ", m, options, self~ADMIN)
  if \r~ok then raise syntax 88.900 array("cannot dead-letter" e["attemptId"] || ":" r~code r~detail)
  ignore = manager~ack("ESTATE.UNITS", e["packageId"], e["claimToken"], self~ADMIN)
  self~count("unitsDead")

::method countersText private
  use strict arg res
  c = res["counters"]
  if c == .nil then return ""
  text = ""
  do k over c~allIndexes~sort
    text = text k || "=" || c[k]
  end
  if text == "" then return ""
  return "(" || text~strip || ")"

/* every leaf done: the reduce unit, if the application has one; the
   reduce done, or no reduce: commit */
::method advance private
  expose apps pctx
  use strict arg plan
  if \plan~isOpen then return
  app = apps~app(plan~appId)
  if plan~state == "RUNNING" then do
    if \plan~leavesDone then return
    unit = app~reduceUnit(plan~planId, plan~leafResults, pctx)
    if unit \== .nil then do
      plan~setReduce(unit)
      self~queueUnit(plan~planId, unit~unitId)
      plan~markQueued(.array~of(unit~unitId))
      .EstateLog~progress("DECIDE", "plan" plan~planId || ": every unit done; reducing in" unit~unitId)
      return
    end
    outputs = .array~new
    do id over plan~leaves
      do r over plan~result(id)~outputs
        outputs~append(r)
      end
    end
  end
  else do
    if \plan~hasResult(plan~reduceId) then return
    outputs = plan~result(plan~reduceId)~outputs
  end
  summary = app~commit(plan~planId, outputs, pctx)
  plan~finish(summary)
  m = .table~new
  m["kind"] = "PLAN"
  m["planId"] = plan~planId
  m["state"] = "COMMITTED"
  m["summary"] = summary
  m["at"] = .EstateNode~now
  ignore = self~publish("ESTATE.DECISION", "plan/" || plan~planId, m)
  .EstateLog~progress("DECIDE", "plan" plan~planId "COMMITTED:" summary)

::method queueUnit private
  expose manager
  use strict arg planId, unitId
  m = .table~new
  m["planId"] = planId
  m["unitId"] = unitId
  options = .table~new
  options["persistent"] = .true
  r = manager~put("ESTATE.UNITS", m, options, self~ADMIN)
  if \r~ok then raise syntax 88.900 array("cannot queue unit" unitId "of" planId || ":" r~code r~detail)
  self~count("units")

/* --- decider: plans ---------------------------------------------------- */
::method plansDir
  expose nodeDir
  return nodeDir || "/plans"

::method loadPlans
  expose config plans apps store pctx
  store = .EstateMaterialStore~new(config)
  pctx = .EstatePlanContext~new(store)
  apps = .EstateApps~new(config)
  dir = self~plansDir
  ignore = .EstateFiles~mkdirs(dir)
  open = 0
  do f over .EstateCommand~run("ls -1" .EstateCommand~quote(dir))["out"]
    if \.EstateFiles~exists(dir || "/" || f || "/plan.json") then iterate
    plan = .EstatePlan~load(dir || "/" || f)
    plans[plan~planId] = plan
    if plan~state == "PLANNING" then do
      /* planning is not resumable: some of its units may be queued and some
         not. Its queued units are discarded as they come round. */
      plan~setState("FAILED", "the decider stopped while planning; submit the request again")
      .EstateLog~warn("DECIDE", "plan" plan~planId "was interrupted while planning: FAILED")
      iterate
    end
    if \plan~isOpen then iterate
    open += 1
    /* a unit recorded without its queue message (the decider stopped
       between the two) is queued now; one queued twice runs once, because a
       recorded result discards every later copy */
    missing = .array~new
    do u over plan~pending
      if \plan~isQueued(u) then do
        self~queueUnit(plan~planId, u)
        missing~append(u)
      end
    end
    if missing~items > 0 then plan~markQueued(missing)
    .EstateLog~progress("DECIDE", "resuming" plan~progressLine)
    self~advance(plan)
  end
  .EstateLog~progress("DECIDE", plans~items "plan(s) on record," open "open")

/* estate.rex submit: plan the request and queue its units */
::method submitPlan
  expose plans apps pctx
  use strict arg appId, requestPath, nonce
  planId = "plan-" || nonce
  if plans~hasIndex(planId) then do
    .EstateLog~warn("DECIDE", "plan" planId "already exists; submit ignored")
    return
  end
  request = .EstateFiles~plain(.EstateFiles~readJson(requestPath))
  plan = .EstatePlan~create(self~plansDir, planId, appId, request)
  plans[planId] = plan
  why = self~try("planUnits", plan, request)
  if why \== "" then do
    plan~setState("FAILED", "planning failed:" why)
    .EstateLog~error("DECIDE", "plan" planId "FAILED while planning:" why)
    return
  end
  .EstateLog~progress("DECIDE", "plan" planId "of" appId "RUNNING with" plan~leaves~items "unit(s)")

::method planUnits private
  expose apps pctx
  use strict arg plan, request
  app = apps~app(plan~appId)
  units = app~plan(plan~planId, request, pctx)
  if units == .nil then raise syntax 88.900 array("plan() answered nothing")
  if units~items = 0 then raise syntax 88.900 array("plan() answered no units")
  do u over units
    if app~kindNamed(u~kind) == .nil then raise syntax 88.900 array("unit" u~unitId "is of kind" u~kind || ", which" plan~appId "does not declare")
    plan~addLeaf(u)
  end
  plan~save
  ids = .array~new
  do u over units
    self~queueUnit(plan~planId, u~unitId)
    ids~append(u~unitId)
  end
  plan~markQueued(ids)
  plan~setState("RUNNING")

/* run one method; answer "" or what went wrong */
::method try private
  use strict arg name, ...
  signal on syntax name fault
  self~sendWith(name, arg(2, "A"))
  return ""
fault:
  co = condition("O")
  m = co["MESSAGE"]
  if m == .nil then m = co["ERRORTEXT"]
  return m "(line" co["POSITION"] || ")"

/* --- decider: placing units -------------------------------------------- */
/* MIs that can take a unit now: a fresh advert, a free runner by this
   decider's own count, and not resting after a refusal */
::method freeRunners private
  expose capacity inflight cooling config
  numeric digits 20
  interval = 15
  c = config~setting("capacity")
  if c \== .nil then if c~hasIndex("intervalSeconds") then interval = "" || c["intervalSeconds"]
  now = time("T")
  busy = .table~new
  do e over inflight~allItems
    busy[e["mi"]] = valueOr(busy, e["mi"], 0) + 1
  end
  free = .table~new
  do mi over capacity~allIndexes
    p = capacity[mi]
    if now - p["seenT"] > interval * 3 then iterate
    if p~hasIndex("suspectSince") then if p["seenT"] <= p["suspectSince"] then iterate
    if cooling~hasIndex(mi) then do
      if now < cooling[mi] then iterate
      cooling~remove(mi)
    end
    n = p["runners"] - valueOr(busy, mi, 0)
    if n > 0 then free[mi] = n
  end
  return free

/* the MI with the most free runners that has the kind's abilities,
   workgroup and memory; .nil if none */
::method placeFor private
  expose capacity
  use strict arg kind, free
  best = .nil
  bestFree = 0
  bestMem = -1
  do mi over free~allIndexes~sort
    p = capacity[mi]
    ok = .true
    do a over kind~abilities
      if \p["abilities"]~hasItem(a) then ok = .false
    end
    if kind~workgroup \== "" & p["workgroup"] \== kind~workgroup then ok = .false
    if p["memFreeMB"] < kind~minMemoryMB then ok = .false
    if \ok then iterate
    if free[mi] > bestFree | (free[mi] = bestFree & p["memFreeMB"] > bestMem) then do
      best = mi
      bestFree = free[mi]
      bestMem = p["memFreeMB"]
    end
  end
  return best

::method assignUnits
  expose manager plans inflight apps knobs waiting
  numeric digits 20
  free = self~freeRunners
  do while free~items > 0
    c = manager~claim("ESTATE.UNITS", self~ADMIN)
    if \c~ok then do
      if c~code \= "QUEUE_EMPTY" then .EstateLog~warn("QUEUE", "ESTATE.UNITS claim:" c~code c~detail)
      return
    end
    package = c~value
    planId = package~payload["planId"]
    unitId = package~payload["unitId"]
    plan = plans[planId]
    if plan == .nil then do
      .EstateLog~warn("DECIDE", "unit" unitId "of unknown plan" planId "discarded")
      ignore = manager~ack("ESTATE.UNITS", package~packageId, package~claimToken, self~ADMIN)
      iterate
    end
    if \plan~wants(unitId) then do
      .EstateLog~detail("DECIDE", "unit" unitId "of" planId "is no longer needed (" || plan~state || "); its queued copy discarded")
      ignore = manager~ack("ESTATE.UNITS", package~packageId, package~claimToken, self~ADMIN)
      iterate
    end
    unit = plan~unit(unitId)
    kind = apps~app(plan~appId)~kindNamed(unit~kind)
    mi = self~placeFor(kind, free)
    if mi == .nil then do
      /* nowhere for it now: back to the head of the queue until an MI
         that can take it advertises a free runner */
      ignore = manager~release("ESTATE.UNITS", package~packageId, package~claimToken, self~ADMIN, "no MI can take it now")
      if \waiting~hasIndex(planId "/" unitId) then .EstateLog~warn("DECIDE", "unit" unitId "of" planId "waits: no MI with a free runner has" kind~abilities~makeString("L", " ") "and" kind~minMemoryMB "MB")
      waiting[planId "/" unitId] = .true
      return
    end
    waiting~remove(planId "/" unitId)
    attempt = package~backoutCount + 1
    attemptId = planId || "/" || unitId || "#" || package~deliveryCount
    e = .table~new
    e["attemptId"] = attemptId
    e["planId"] = planId
    e["unitId"] = unitId
    e["packageId"] = package~packageId
    e["claimToken"] = package~claimToken
    e["mi"] = mi
    e["attempt"] = attempt
    e["deadline"] = time("T") + knobs["leaseSeconds"]
    e["phase"] = "assigned"
    inflight[attemptId] = e
    m = .table~new
    m["kind"] = "UNIT"
    m["attemptId"] = attemptId
    m["attempt"] = attempt
    m["leaseSeconds"] = knobs["leaseSeconds"]
    m["minMemoryMB"] = kind~minMemoryMB
    m["readQuota"] = knobs["readQuotaBytes"]
    m["writeQuota"] = knobs["writeQuotaBytes"]
    m["unit"] = unit~toTable
    m["at"] = .EstateNode~now
    ignore = self~publish("ESTATE.ASSIGN", mi, m)
    .EstateLog~progress("DECIDE", "assigned" attemptId "to" mi "(attempt" attempt || ", lease" knobs["leaseSeconds"] "s)")
    free[mi] = free[mi] - 1
    if free[mi] <= 0 then free~remove(mi)
  end

/* a lease not renewed in time: the attempt is withdrawn and counts as a
   failed one; the MI is told to stop it, if it is still there to hear */
::method checkLeases
  expose inflight plans capacity
  numeric digits 20
  now = time("T")
  do attemptId over inflight~allIndexes
    e = inflight[attemptId]
    if now <= e["deadline"] then iterate
    inflight~remove(attemptId)
    /* an MI that let a lease run out gets no new work until it advertises
       again: its last advert may still look fresh while it is dead */
    if capacity~hasIndex(e["mi"]) then capacity[e["mi"]]["suspectSince"] = now
    .EstateLog~warn("DECIDE", "lease on" attemptId "held by" e["mi"] "ran out (last:" e["phase"] || ")")
    m = .table~new
    m["kind"] = "CANCEL"
    m["attemptId"] = attemptId
    m["reason"] = "lease ran out"
    m["at"] = .EstateNode~now
    ignore = self~publish("ESTATE.CONTROL", e["mi"], m)
    self~settle(e, "LEASE_EXPIRED", .nil, "lease ran out on" e["mi"])
  end

::method onDemand
  use strict arg package
  self~count("demand")
  .EstateLog~warn("DECIDE", "demand received on the topic; submission through ApplicationAuthorization is stage 3b, held")

/* --- the local request inbox ------------------------------------------
   A file per request in state/nodes/<id>/requests (mode 700), written by
   estate.rex on this machine. It is the local operator's door only;
   remote and application doors go through ApplicationAuthorization. */
::method takeRequests
  expose nodeDir isDecider stopping pings
  files = .EstateCommand~run("ls -1" .EstateCommand~quote(nodeDir || "/requests"))["out"]
  do f over files
    path = nodeDir || "/requests/" || f
    lines = .EstateFiles~readLines(path)
    ignore = .EstateCommand~run("rm -f" .EstateCommand~quote(path))
    if lines~items = 0 then iterate
    parse value lines[1] with verb target .
    nonce = word(lines[1], words(lines[1]))
    select
      when verb == "stop" then do
        .EstateLog~progress("RUN", "stop requested")
        stopping = .true
      end
      when isDecider & verb == "submit" then do
        /* submit <appId> <request file> <nonce> */
        ignore = self~guarded("submitPlan", target, word(lines[1], 3), nonce)
      end
      when isDecider & (verb == "ping" | verb == "assign-test") then do
        e = .table~new
        e["mi"] = target
        e["verb"] = verb
        e["sentAt"] = .EstateNode~now
        pings[nonce] = e
        m = .table~new
        m["nonce"] = nonce
        m["at"] = e["sentAt"]
        if verb == "ping" then do
          m["kind"] = "PING"
          ignore = self~publish("ESTATE.CONTROL", target, m)
        end
        else do
          m["kind"] = "TEST"
          m["unit"] = "test-" || nonce
          ignore = self~publish("ESTATE.ASSIGN", target, m)
        end
        .EstateLog~progress("DECIDE", verb "sent to" target "nonce" nonce)
      end
      otherwise .EstateLog~warn("RUN", "ignored request" f || ":" lines[1])
    end
  end

/* --- files other processes read ---------------------------------------- */
::method writeBrokerFile private
  expose nodeDir me id
  lines = .array~new
  lines~append("id" id)
  lines~append("pid" SysQueryProcess("PID"))
  lines~append("queueManager" me["queueManager"])
  lines~append("address" me["address"])
  lines~append("port" me["listenPort"])
  lines~append("startedAt" .EstateNode~now)
  .EstateFiles~writeLines(nodeDir || "/broker.txt", lines)

::method writeStatus
  expose nodeDir id me isDecider manager service state capacity pings counts startedAt plans inflight procs
  s = .array~new
  s~append("node" id)
  s~append("role" self~role)
  s~append("state" state)
  s~append("version" .EstateNode~module_version)
  s~append("queueManager" me["queueManager"])
  s~append("listen" me["address"] || ":" || me["listenPort"])
  s~append("startedAt" startedAt)
  s~append("updatedAt" .EstateNode~now)
  /* The broker's attributes are guarded, and a pump cycle can hold that
     guard for as long as a network delivery takes. The snapshot is read
     in its own activity and waited for briefly, so a slow peer can delay
     this line of the status, never the node's loop. */
  snap = .Message~new(self, "brokerSnapshot")
  snap~start
  numeric digits 20
  limit = time("T") + 1
  do while \snap~completed & time("T") < limit
    call SysSleep 0.02
  end
  if snap~completed then do line over snap~result
    s~append(line)
  end
  else s~append("broker busy (a delivery is in progress; counters next time)")
  /* never read the listener's attributes from here: they are guarded, and
     the listener activity holds its guard while it waits in accept */
  line = "counts"
  do k over .array~of("capacity", "demand", "progress", "result", "assign", "control", "published", "errors", "deadLettered", "units", "unitsOk", "unitsRetried", "unitsSplit", "unitsDead")
    line = line k || "=" || counts[k]
  end
  s~append(line)
  if value("ESTATE_TRACE", , "ENVIRONMENT") == "1" then .EstateLog~progress("TRACE", "status: depths")
  do q over .array~of("DT.CTRL", "DT.PUB", "DT.DIST", "IN.CAPACITY", "IN.RESULT", "MI.ASSIGN", "NODE.DLQ", "ESTATE.UNITS", "ESTATE.UNITS.DLQ")
    if manager~queue(q) == .nil then iterate
    d = manager~depth(q, self~ADMIN)
    if d~ok then s~append("depth" q "ready=" || d~value["ready"] "inflight=" || d~value["inflight"])
  end
  if isDecider then do
    do mi over capacity~allIndexes~sort
      p = capacity[mi]
      s~append("mi" mi "runners=" || p["runners"] "memFreeMB=" || p["memFreeMB"] "diskFreeMB=" || p["diskFreeMB"] "load1=" || p["load1"] "cpus=" || p["cpus"] "at=" || p["at"]~translate("_", " ") "busiest=" || p["busiest"]~translate("_", " "))
    end
    do nonce over pings~allIndexes~sort
      e = pings[nonce]
      answered = "-"
      if e~hasIndex("answeredBy") then answered = e["answeredBy"]
      s~append("request" nonce e["verb"] "to=" || e["mi"] "answeredBy=" || answered)
    end
    do planId over plans~allIndexes~sort
      s~append(plans[planId]~progressLine)
    end
    numeric digits 20
    now = time("T")
    do attemptId over inflight~allIndexes~sort
      e = inflight[attemptId]
      s~append("attempt" attemptId "mi=" || e["mi"] "leaseLeft=" || (e["deadline"] - now) "phase=" || e["phase"]~translate("_", " "))
    end
  end
  else do attemptId over procs~allIndexes~sort
    p = procs[attemptId]
    s~append("unit" attemptId "pid=" || p~pid "phase=" || p~phase~translate("_", " "))
  end
  .EstateFiles~writeLines(nodeDir || "/status.txt", s)

::method brokerSnapshot unguarded
  expose service
  lines = .array~new
  lines~append("broker" service~state "cycles" service~cycles "sent" service~sentCount "failures" service~failureCount "heartbeats" service~heartbeatCount "lastHeartbeat" service~lastHeartbeatAt)
  if service~lastError \== "" then lines~append("brokerLastError" service~lastError)
  return lines

::method shutdown private
  expose service nodeDir state kernel id
  numeric digits 20
  state = "STOPPING"
  .EstateLog~progress("RUN", "draining the broker")
  /* Queue Fabric v0.9-dev7 wakes the listener's blocked accept on stop;
     dev3 had to connect to itself here to do it */
  q = service~quiesce(.true)
  .EstateLog~detail("RUN", "quiesce answered" q~code)
  limit = time("T") + 10
  do while service~state = .QueueBrokerServiceState~DRAINING & time("T") < limit
    call SysSleep 0.1
  end
  .EstateLog~detail("RUN", "broker state" service~state "- stopping")
  ignore = service~stop
  .EstateLog~detail("RUN", "broker stopped")
  state = "STOPPED"
  self~writeStatus
  ignore = .EstateCommand~run("rm -f" .EstateCommand~quote(nodeDir || "/broker.txt"))
  .EstateLog~progress("RUN", id "stopped")

::method module_version class
  return "0.1-dev6"
::method module_lastChanged class
  return "2026-12-08"

::routine valueOr
  use arg t, k, default
  if t~hasIndex(k) then return t[k]
  return default

::requires "EstateKit.cls"
::requires "EstateLog.cls"
::requires "EstateTopology.cls"
::requires "EstateApps.cls"
::requires "EstatePlan.cls"
::requires "EstateRunner.cls"
::requires "ObjectQueueSocketTransport.cls"
::requires "ObjectQueueDistributedTopics.cls"
::requires "ObjectQueueBrokerService.cls"
::requires "RuntimeRegistry.cls"
::requires "CryptoForeignRuntimeProvider.cls"
