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
  if \.EstateFs~mkdirs(dir, .true) then raise syntax 88.900 array("cannot prepare the secrets folder" dir)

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
    if \.EstateFs~writePrivate(path, .EstateFs~randomHex(32)) then raise syntax 88.900 array("cannot create the link key for" name)
    .EstateLog~progress("KEYS", "created link key" name "(256 bits, mode 600)")
  end
  mode = .EstateFs~mode(path)
  if mode \== "-rw-------" then raise syntax 88.900 array("link key for" name "has mode" mode || "; it must be 600 (-rw-------)")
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
  d["cpus"] = .EstateFs~cpus
  /* dev9: statvfs through NewShell Native Providers' POSIXProvider, not df */
  d["diskFreeMB"] = 0
  d["diskTotalMB"] = 0
  cap = .POSIXProvider~new~capacity(stateDir)
  if cap["OK"] == 1 then do
    numeric digits 20
    frag = cap["FRAGMENT_BYTES"]
    d["diskFreeMB"] = cap["AVAILABLE_BLOCKS"] * frag % 1048576
    d["diskTotalMB"] = cap["BLOCKS"] * frag % 1048576
  end
  d["arch"] = .EstateFs~machine
  /* dev9: "busiest" (from ps) is gone: an MI has no ps, and no decision
     used it */
  d["busiest"] = ""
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
  expose config topology id me isDecider peers nodeDir state stopping capacity pings counts startedAt plans inflight cooling waiting procs knobs adopted capGen obsSeq deciderKey snapshotReader snapshotSince stuckReported mesh foldHost director
  use strict arg config, id
  foldHost = .nil
  director = .nil
  snapshotReader = .nil
  snapshotSince = 0
  stuckReported = .false
  topology = .EstateTopology~new(config)
  me = topology~node(id)
  if me == .nil then raise syntax 88.900 array("no estate node called" id "in config/estate.json")
  id = me["id"]
  isDecider = topology~isDecider(id)
  peers = topology~peersOf(id)
  mesh = topology~meshOf(id)
  nodeDir = .EstateFiles~join(config~stateDir, "nodes/" || id~lower)
  if \.EstateFs~mkdirs(nodeDir || "/requests", .true) | \.EstateFs~mkdirs(nodeDir || "/qm", .true) then raise syntax 88.900 array("cannot prepare" nodeDir)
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
  adopted = .table~new
  /* this run of the node, as Job-to-Node sees it: a new capability
     generation each time the MI starts, a new observation each advert */
  capGen = .EstateClock~nowMs
  obsSeq = 0
  deciderKey = ""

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
  /* the MI stops a unit this long after its lease's expiry, and the
     decider re-assigns no sooner: an allowance for the two clocks */
  k["leaseAllowanceSeconds"] = valueOr(u, "leaseAllowanceSeconds", 30)
  k["journalRebaseBytes"] = valueOr(u, "journalRebaseBytes", 1048576)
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
  if .EstateCrypto~install(config) then .EstateLog~progress("BOOT", "crypto: SHA-256 answered by foreign.openssl.crypto")
  else .EstateLog~warn("BOOT", "crypto: native ooRexx fallback (about 200 times slower)")

/* --- build the queue manager and its wiring, idempotently ----------- */
::method build
  expose config id me isDecider peers nodeDir manager codec channels topics remote listener service secrets knobs mesh
  admin = self~ADMIN
  codec = .QueueGraphPayloadCodec~new
  ignore = .QueueDistributedTopicSupport~registerTypes(codec)
  /* dev9: Queue Fabric's MI retention (review/queue-fabric-mi-retention,
     REQ-00009089/-9147): bounded traffic history, no traffic.log, capped
     transfer receipts. Used when config "queue": {"miRetention":
     "STANDALONE"} asks for it and the loaded Queue Fabric has it; a
     Queue Fabric without it is refused rather than run unbounded. */
  policy = .nil
  qcfg = config~setting("queue")
  if qcfg \== .nil then if qcfg~hasIndex("miRetention") then do
    if .context~package~findClass("QueueMiRetentionPolicy") == .nil then raise syntax 88.900 array("queue.miRetention is set but this Queue Fabric has no QueueMiRetentionPolicy")
    policy = .QueueMiRetentionPolicy~new(qcfg["miRetention"])
    .EstateLog~progress("QUEUE", "Queue Fabric MI retention:" qcfg["miRetention"] "(" || policy~maxEvents "events," policy~maxBytes "bytes of history; receipts capped at" policy~maxReceipts || ")")
  end
  if policy == .nil then manager = .ObjectQueueManager~new(nodeDir || "/qm", codec, admin)
  else manager = .ObjectQueueManager~new(nodeDir || "/qm", codec, admin, , , , , policy)
  do w over manager~recoveryWarnings
    .EstateLog~warn("QUEUE", "recovery:" w)
  end

  queues = .array~of("DT.CTRL", "DT.PUB", "DT.DIST")
  do p over peers
    queues~append(self~xmit(p["id"]))
  end
  do p over mesh
    queues~append(self~xmit(p["id"]))
  end
  if isDecider then inbound = .array~of("IN.CAPACITY", "IN.DEMAND", "IN.PROGRESS", "IN.RESULT")
  else inbound = .array~of("MI.ASSIGN", "MI.CONTROL", "MI.PAIR")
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
  /* dev9: the other MIs put pair traffic (LIVE to SPARE and back) on MI.PAIR */
  do p over mesh
    call must manager~grant("MI.PAIR", self~wirePrincipal(p["id"]), .QueueAccess~PUT, admin), "grant MI.PAIR to" p["id"]
  end

  secrets = .EstateSecrets~new(config)
  transport = .QueueSocketClientTransport~new(admin, codec)
  links = .array~new
  links~appendAll(peers)
  links~appendAll(mesh)
  do p over links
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
  /* dev9: a direct channel pair to every other MI, and <ID>.PAIR as the
     way to its MI.PAIR queue. Topics do not use these links. */
  do p over mesh
    out = self~channelName(id, p["id"])
    in = self~channelName(p["id"], id)
    if channels~senderChannel(out) == .nil then call must channels~defineSenderChannel(out, self~xmit(p["id"]), p["queueManager"], out, admin, self~wirePrincipal(id), 0, "PERMANENT", admin), "sender" out
    call must channels~startSenderChannel(out, admin), "start" out
    if channels~receiverChannel(in) == .nil then call must channels~defineReceiverChannel(in, p["queueManager"], self~wirePrincipal(p["id"]), "PERMANENT", admin), "receiver" in
    call must channels~startReceiverChannel(in, admin), "start" in
    pair = p["id"]~upper || ".PAIR"
    if channels~remoteQueue(pair) == .nil then call must channels~defineRemoteQueue(pair, "MI.PAIR", p["queueManager"], self~xmit(p["id"]), out, self~DOMAIN, "PERMANENT", admin, admin), "remote queue" pair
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
  do p over links
    key = secrets~linkKey(id, p["id"])
    call present listener~trustPeer(p["queueManager"], self~wirePrincipal(p["id"]), secrets~keyId(id, p["id"]), key, .array~of(p["address"])), "trust" p["id"]
    drop key
  end
  heartbeat = 30
  leases = config~setting("leases")
  if leases \== .nil then if leases~hasIndex("heartbeatSeconds") then heartbeat = "" || leases["heartbeatSeconds"]
  service = .QueueBrokerService~new("estate.broker." || id~lower, channels, listener, .nil, admin, 0.05, 0.25, 30, heartbeat)
  .EstateLog~progress("QUEUE", me["queueManager"] "ready:" queues~items "queues," .EstateNode~topicTable~items "topics," peers~items "peer(s)," mesh~items "pair link(s), store" nodeDir || "/qm")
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
    self~openPlacements
    self~openDirector
    self~seedCapacity
    self~loadPlans
  end
  else do
    self~clearOrphans
    self~openFoldHost
  end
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
    ok = ok & self~guarded("drain", "MI.PAIR", "onPairMessage")
    ok = ok & self~guarded("foldTick")
  end
  else do
    ok = ok & self~guarded("drain", "IN.CAPACITY", "onCapacity")
    ok = ok & self~guarded("drain", "IN.PROGRESS", "onProgress")
    ok = ok & self~guarded("drain", "IN.RESULT", "onResult")
    ok = ok & self~guarded("drain", "IN.DEMAND", "onDemand")
    ok = ok & self~guarded("checkLeases")
    ok = ok & self~guarded("directorTick")
    ok = ok & self~guarded("assignUnits")
    ok = ok & self~guarded("rebaseJournal")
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
  expose config id me nodeDir counts capGen obsSeq foldHost
  use strict arg interval
  d = .EstateMachine~sample(config~stateDir)
  /* Job-to-Node refuses an observation older than the last one it holds
     for the node, across MI restarts too: the advert's own time in UTC ms,
     kept strictly increasing */
  numeric digits 20
  obsSeq = max(obsSeq + 1, .EstateClock~nowMs)
  d["capGen"] = capGen
  d["obsSeq"] = obsSeq
  d["jurisdictions"] = valueOr(me, "jurisdictions", .array~new)
  /* dev9: the MI's site (e.g. uk-london): a SPARE is never placed at its LIVE's site */
  d["site"] = valueOr(me, "site", "")
  /* dev9: this MI's own public key: a SPARE checks its LIVE's seals with it */
  if foldHost \== .nil then d["nodeKey"] = foldHost~publicKey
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
  if kind \== "RENEWED" then .EstateLog~progress("CONTROL", "received" kind "from the decider")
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
  if kind == "RENEWED" then self~leaseRenewed(p)
  if kind == "DRAIN" then .EstateLog~warn("CONTROL", "drain requested; draining an MI is not built yet")

::method onAssign
  expose id foldHost
  use strict arg package
  p = package~payload
  self~count("assign")
  if p["kind"] == "PAIR" then do
    foldHost~onAssign(p)
    return
  end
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
  do f over .EstateFs~list(dir)
    d = dir || "/" || f
    lines = .EstateFiles~readLines(d || "/pid")
    if lines~items > 0 then do
      pid = lines[1]~strip
      /* the unit's whole process group, then the unit */
      if datatype(pid, "W") then do
        ignore = SysKill(-pid, 9)
        ignore = SysKill(pid, 9)
      end
    end
    ignore = .EstateFs~removeTree(d)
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
  why = self~leaseProblem(p)
  select
    when why \== "" then nop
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
  ignore = .EstateFs~removeTree(dir)
  if \.EstateFs~mkdirs(dir, .true) then raise syntax 88.900 array("cannot make the unit folder" dir)
  spec = .table~new
  spec["attemptId"] = attemptId
  spec["attempt"] = p["attempt"]
  spec["unit"] = p["unit"]
  spec["readQuota"] = valueOr(p, "readQuota", 0)
  spec["writeQuota"] = valueOr(p, "writeQuota", 0)
  .EstateFiles~writeJson(dir || "/unit.json", spec)
  proc = .EstateUnitProcess~new(attemptId, dir, p)
  proc~leaseExpiresMs = .EstateLeaseCheck~expiresMs(p["lease"])
  root = config~root
  command = .EstateNamespace~new(config)~command(.EstateFiles~join(root, "bin/unit.rex"), .EstateCommand~quote(root) .EstateCommand~quote(dir))
  pid = proc~start(command)
  procs[attemptId] = proc
  .EstateLog~progress("UNIT", "started" attemptId "(attempt" p["attempt"] || ", process" pid || ", lease" p["lease"]["placementId"] "checked)")
  ignore = self~sendProgress("STARTED", attemptId, "process" pid)

/* The decider's key is pinned the first time it is seen, in
   state/nodes/<mi>/decider.pub; a different key later is refused (a new
   decider key is an operator's act: remove that file). The link it came
   over is already authenticated by its PSK. */
::method leaseProblem private
  expose id nodeDir deciderKey knobs
  use strict arg p
  key = valueOr(p, "deciderKey", "")
  if key == "" then return "the assignment carries no decider key"
  /* dev9: where the grid names the decider keys an MI may trust
     (leases.trustedDeciderKeys: the public keys of every MI that may hold
     the decider, LIVE or SPARE), only those are accepted and nothing is
     pinned; otherwise the first key seen is pinned, as before */
  trusted = self~trustedDeciderKeys
  if trusted~items > 0 then do
    if \trusted~hasItem(key~lower) then return "the decider key" key~left(16) || "... is not one of the" trusted~items "trusted decider keys in leases.trustedDeciderKeys"
    return .EstateLeaseCheck~reason(p["lease"], key, id, self~leaseJobId(p), .EstateClock~nowMs, knobs["leaseAllowanceSeconds"] * 1000)
  end
  pin = nodeDir || "/decider.pub"
  if deciderKey == "" then do
    if .EstateFiles~exists(pin) then do
      lines = .EstateFiles~readLines(pin)
      if lines~items > 0 then deciderKey = lines[1]~strip
    end
    else do
      .EstateFiles~writeLines(pin, .array~of(key))
      deciderKey = key
      .EstateLog~progress("UNIT", "decider lease key pinned:" key~left(16) || "...")
    end
  end
  if key \== deciderKey then return "the decider key" key~left(16) || "... is not the pinned" deciderKey~left(16) || "... (remove" pin "if it was replaced on purpose)"
  return .EstateLeaseCheck~reason(p["lease"], deciderKey, id, self~leaseJobId(p), .EstateClock~nowMs, knobs["leaseAllowanceSeconds"] * 1000)

/* the Job-to-Node job a lease must name: the pair half's own id when the
   message carries one (plan/unit#LIVE), else the unit's */
::method leaseJobId private
  use strict arg p
  if p~hasIndex("jobId") then return p["jobId"]
  unit = p["unit"]
  return unit["planId"] || "/" || unit["unitId"]

/* --- dev9: units as RTO2 pairs (EstateFold.cls) --------------------------- */
/* MI: the parts this MI holds, and this MI's own signing key. On a grid MI
   the key is the one the commissioning issued (leases.signingKey); off the
   grid it is made once in the node's own folder. */
::method openFoldHost
  expose config id nodeDir foldHost knobs
  keyPath = nodeDir || "/node-signing.ed25519"
  issued = .false
  leases = config~setting("leases")
  if leases \== .nil then if leases~hasIndex("signingKey") then do
    sk = leases["signingKey"]
    if sk~hasIndex("path") then keyPath = sk["path"]
    if sk~hasIndex("issued") then issued = (sk["issued"] == .true | sk["issued"] == "true" | sk["issued"] == 1)
  end
  proof = .EstateLeaseProof~forFile(keyPath, issued)
  foldHost = .EstateFoldHost~new(self, id, .EstateMaterialStore~new(config), proof, knobs["leaseAllowanceSeconds"] * 1000)
  .EstateLog~progress("PAIR", "this MI can hold RTO2 pair halves; its key is" proof~publicHex~left(16) || "...")

::method openDirector
  expose director placements
  director = .EstateFoldDirector~new(self, placements)

::method foldTick
  expose foldHost
  if foldHost \== .nil then foldHost~tick

::method directorTick
  expose director
  if director \== .nil then director~tick

::method onPairMessage
  expose foldHost
  use strict arg package
  foldHost~onPair(package~payload)

/* MI to MI, over their direct channel */
::method pairPut
  expose channels
  use strict arg mi, m
  options = .table~new
  options["persistent"] = .true
  r = channels~put(mi~upper || ".PAIR", m, options, self~ADMIN)
  if \r~ok then do
    .EstateLog~warn("PAIR", "send to" mi "failed:" r~code r~detail)
    return .false
  end
  return .true

/* MI to the decider */
::method pairReport
  expose id
  use strict arg r
  r["at"] = .EstateNode~now
  ignore = self~publish("ESTATE.PROGRESS", id~lower || "/pair", r)

/* the decider to an MI */
::method pairAssign
  use strict arg mi, m
  m["at"] = .EstateNode~now
  ignore = self~publish("ESTATE.ASSIGN", mi~lower, m)

/* "" when the lease in a pair message is the decider's, for this MI and
   that half, and current; for a LIVE also that its epoch is the one asked */
::method pairLeaseProblem
  use strict arg p, checkEpoch
  why = self~leaseProblem(p)
  if why \== "" then return why
  if checkEpoch then do
    lease = .EstatePlacements~decode(p["lease"])
    if lease~ownershipEpoch \= p["epoch"] then return "the lease's epoch" lease~ownershipEpoch "is not the epoch asked," p["epoch"]
  end
  return ""

::method jurisdictions
  expose me
  return valueOr(me, "jurisdictions", .array~new)

/* decider: MIs whose adverts are fresh, each with its advert */
::method freshMis
  expose capacity config
  numeric digits 20
  interval = 15
  c = config~setting("capacity")
  if c \== .nil then if c~hasIndex("intervalSeconds") then interval = "" || c["intervalSeconds"]
  now = time("T")
  out = .table~new
  do mi over capacity~allIndexes
    p = capacity[mi]
    if now - p["seenT"] > interval * 3 then iterate
    if \p~hasIndex("nodeKey") then iterate           /* an MI that cannot hold a pair half */
    out[mi] = p
  end
  return out

::method siteOf
  expose capacity
  use strict arg mi
  if \capacity~hasIndex(mi) then return ""
  return valueOr(capacity[mi], "site", "")

::method nodeKeyOf
  expose capacity
  use strict arg mi
  if \capacity~hasIndex(mi) then return ""
  return valueOr(capacity[mi], "nodeKey", "")

::method leaseSeconds
  expose knobs
  return knobs["leaseSeconds"]

/* decider: a part is done: its total is the unit's result */
::method pairDone
  expose plans
  use strict arg planId, unitId, p, c
  plan = plans[planId]
  if plan == .nil then return
  if \plan~isOpen then return
  if plan~hasResult(unitId) then return
  counters = .table~new
  counters["acc"] = "" || p["acc"]
  counters["steps"] = "" || p["step"]
  counters["epoch"] = "" || p["epoch"]
  counters["alone"] = "" || valueOr(p, "alone", 0)
  counters["promotions"] = "" || c["promotions"]
  counters["mi"] = "" || p["mi"]
  plan~recordResult(unitId, .EstateUnitResult~ok(counters)~toTable)
  self~count("unitsOk")
  self~advance(plan)

/* decider: the job itself failed: the plan fails, nothing is promoted */
::method pairFailed
  expose plans director
  use strict arg planId, unitId, reason
  plan = plans[planId]
  if plan == .nil then return
  if \plan~isOpen then return
  plan~setState("FAILED", "unit" unitId || ":" reason)
  director~drop(planId, "the plan failed")
  self~count("unitsDead")
  .EstateLog~error("DECIDE", "plan" planId "FAILED: unit" unitId || ":" reason)

::method pairStatusLines
  expose foldHost director
  if foldHost \== .nil then return foldHost~statusLines
  if director \== .nil then return director~statusLines
  return .array~new

/* a renewed lease from the decider: checked like the first, then the unit
   may run until its new expiry */
::method leaseRenewed private
  expose id procs deciderKey knobs
  use strict arg p
  proc = procs[p["attemptId"]]
  if proc == .nil then return
  keys = self~trustedDeciderKeys
  if keys~items = 0 then keys = .array~of(deciderKey)
  /* the renewal must verify under one of the keys this MI trusts */
  why = ""
  do k over keys
    why = .EstateLeaseCheck~reason(p["lease"], k, id, p["jobId"], .EstateClock~nowMs, knobs["leaseAllowanceSeconds"] * 1000)
    if why == "" then leave
  end
  if why \== "" then do
    .EstateLog~warn("UNIT", "renewal for" p["attemptId"] "refused:" why)
    return
  end
  proc~leaseExpiresMs = .EstateLeaseCheck~expiresMs(p["lease"])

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
  nowMs = .EstateClock~nowMs
  do attemptId over procs~allIndexes
    proc = procs[attemptId]
    /* fencing: a unit whose lease has run out (and the allowance with it)
       stops here, whether or not the decider can still say so */
    if \proc~cancelling then if nowMs > proc~leaseExpiresMs + knobs["leaseAllowanceSeconds"] * 1000 then do
      .EstateLog~warn("UNIT", attemptId || ": its lease expired" (nowMs - proc~leaseExpiresMs) % 1000 "s ago with no renewal; stopping it")
      proc~cancel
    end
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
    ignore = self~observeForPlacement(p)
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
  if \self~observeForPlacement(p) then .EstateLog~warn("DECIDE", "Job-to-Node refused the capacity observation" p["obsSeq"] "of" p["mi"])
  if isNew then .EstateLog~progress("DECIDE", "MI" p["mi"] "advertised:" p["runners"] "runner(s)," p["memFreeMB"] "MB free, load" p["load1"] "on" p["cpus"] "CPU(s), busiest:" p["busiest"])

::method onProgress
  expose pings inflight adopted cooling knobs manager placements director
  use strict arg package
  numeric digits 20
  p = package~payload
  self~count("progress")
  kind = p["kind"]
  if kind \== .nil then if kind~left(5) == "PAIR." then do
    director~onReport(p)
    return
  end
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
  /* an attempt this decider adopted from its journal after a restart and
     whose queue message it has not claimed yet: its lease still renews */
  if e == .nil then e = self~adoptedAttempt(p["attemptId"])
  if e == .nil then return
  if e["mi"] \== p["mi"] then do
    .EstateLog~warn("DECIDE", kind "for" p["attemptId"] "from" p["mi"] || ", which does not hold it; ignored")
    return
  end
  select
    when kind == "STARTED" | kind == "HEARTBEAT" then do
      e["phase"] = p["text"]
      self~renewLease(e)
    end
    when kind == "REFUSED" then do
      .EstateLog~warn("DECIDE", p["mi"] "refused" p["attemptId"] || ":" p["text"] "- the unit goes back to the queue and" p["mi"] "rests" knobs["refusedCooldownSeconds"] "s")
      cooling[p["mi"]] = time("T") + knobs["refusedCooldownSeconds"]
      inflight~remove(p["attemptId"])
      self~releaseLease(e)
      if e~hasIndex("packageId") then ignore = manager~release("ESTATE.UNITS", e["packageId"], e["claimToken"], self~ADMIN, "refused by" p["mi"])
      self~saveInflight
    end
    otherwise .EstateLog~warn("DECIDE", "unknown progress kind" kind "from" p["mi"])
  end

/* the decider keys this MI trusts: leases.trustedDeciderKeys (a list of
   public keys), and/or leases.trustedDeciderKeysFile (on the grid
   /etc/grid/estate-decider-keys, issued by the commissioning: one line per
   MI that may hold the decider, "<node> <public key hex>"; REQ-00009499).
   Read when the node starts, never mid-lease. */
::method trustedDeciderKeys private
  expose config trustedKeys
  if symbol("trustedKeys") == "VAR" then if trustedKeys \== .nil then return trustedKeys
  out = .array~new
  leases = config~setting("leases")
  if leases \== .nil then do
    if leases~hasIndex("trustedDeciderKeys") then do k over leases["trustedDeciderKeys"]
      out~append(("" || k)~lower)
    end
    if leases~hasIndex("trustedDeciderKeysFile") then do
      f = leases["trustedDeciderKeysFile"]
      if \.EstateFiles~exists(f) then raise syntax 88.900 array("the trusted decider keys file" f "is missing")
      do l over .EstateFiles~readLines(f)
        if l~strip == "" | l~strip~left(1) == "#" then iterate
        parse var l node key .
        key = key~lower
        if key~length \= 64 | key~verify("0123456789abcdef") \= 0 then raise syntax 88.900 array("bad public key for" node "in" f)
        out~append(key)
      end
      .EstateLog~progress("UNIT", out~items "trusted decider key(s) read from" f)
    end
  end
  trustedKeys = out
  return out

/* --- decider: Job-to-Node leases --------------------------------------- */
::method openPlacements
  expose config id nodeDir placements adopted
  secrets = .EstateFiles~join(config~stateDir, "secrets")
  if \.EstateFs~mkdirs(secrets, .true) then raise syntax 88.900 array("cannot prepare" secrets)
  /* dev9: on a grid MI the key is issued by the commissioning
     (leases.signingKey: {"path": "/etc/grid/lease-signing.key", "issued":
     true}); off the grid it is made once in state/secrets */
  keyPath = secrets || "/lease-signing.ed25519"
  issued = .false
  leases = config~setting("leases")
  if leases \== .nil then if leases~hasIndex("signingKey") then do
    sk = leases["signingKey"]
    if sk~hasIndex("path") then keyPath = sk["path"]
    if sk~hasIndex("issued") then issued = (sk["issued"] == .true | sk["issued"] == "true" | sk["issued"] == 1)
  end
  placements = .EstatePlacements~new(keyPath, nodeDir || "/placements.journal", id~lower, issued)
  rr = placements~restore
  if \rr~ok then raise syntax 88.900 array("Job-to-Node journal" nodeDir || "/placements.journal" "did not restore:" rr~code "- move it aside only if every unit it holds may be re-run")
  .EstateLog~progress("DECIDE", "Job-to-Node journal restored:" rr~restored "current lease(s)," rr~expired "expired; lease key" placements~proof~publicHex~left(16) || "...")
  /* attempts that were running when this decider stopped, whose leases are
     still current: they are adopted, not run again */
  path = nodeDir || "/inflight.json"
  if \.EstateFiles~exists(path) then return
  t = .EstateFiles~plain(.EstateFiles~readJson(path))
  do attemptId over t~allIndexes
    e = t[attemptId]
    cur = placements~current(e["planId"] || "/" || e["unitId"])
    if cur == .nil then iterate
    if cur~placementId \== e["lease"]["placementId"] then iterate
    e["leaseObject"] = cur
    e["lease"] = .EstatePlacements~encode(cur)
    e["deadlineMs"] = cur~expiresEpochMs
    e["phase"] = "adopted"
    e~remove("packageId")
    e~remove("claimToken")
    adopted[attemptId] = e
    .EstateLog~progress("DECIDE", "adopted" attemptId "on" e["mi"] "from before the restart (lease" cur~placementId "current)")
  end

::method observeForPlacement private
  expose placements config
  use strict arg p
  interval = 15
  c = config~setting("capacity")
  if c \== .nil then if c~hasIndex("intervalSeconds") then interval = "" || c["intervalSeconds"]
  return placements~observe(p, interval)

::method adoptedAttempt private
  expose adopted
  use strict arg attemptId
  return adopted[attemptId]

::method requestFor private
  expose plans apps placements
  use strict arg e
  plan = plans[e["planId"]]
  unit = plan~unit(e["unitId"])
  kind = apps~app(plan~appId)~kindNamed(unit~kind)
  return placements~request(e["planId"], e["unitId"], kind)

/* renew when half the lease is gone: each renewal is a signed journal
   checkpoint, so not on every heartbeat */
::method renewLease private
  expose placements knobs
  use strict arg e
  numeric digits 20
  nowMs = .EstateClock~nowMs
  lease = e["leaseObject"]
  if lease == .nil then return
  if lease~expiresEpochMs - nowMs > knobs["leaseSeconds"] * 500 then return
  d = placements~renew(lease, self~requestFor(e), knobs["leaseSeconds"])
  if \d~placed then do
    .EstateLog~warn("DECIDE", "renewal of" e["attemptId"] "on" e["mi"] "refused by Job-to-Node:" d~code)
    return
  end
  e["leaseObject"] = d~lease
  e["lease"] = .EstatePlacements~encode(d~lease)
  e["deadlineMs"] = d~lease~expiresEpochMs
  m = .table~new
  m["kind"] = "RENEWED"
  m["attemptId"] = e["attemptId"]
  m["jobId"] = e["planId"] || "/" || e["unitId"]
  m["lease"] = e["lease"]
  m["at"] = .EstateNode~now
  ignore = self~publish("ESTATE.CONTROL", e["mi"], m)
  self~saveInflight

::method releaseLease private
  expose placements
  use strict arg e
  lease = e["leaseObject"]
  if lease == .nil then return
  if \placements~release(lease) then .EstateLog~detail("DECIDE", "Job-to-Node release of" lease~placementId "refused (already superseded or released)")
  e~remove("leaseObject")

/* the Job-to-Node journal, rebased when it passes units.journalRebaseBytes
   onto the units that can still be placed (EstatePlacements~rebase) */
::method rebaseJournal
  expose placements plans inflight adopted knobs
  if placements~journalBytes < knobs["journalRebaseBytes"] then return
  keep = .array~new
  do plan over plans~allItems
    if \plan~isOpen then iterate
    do u over plan~pending
      keep~append(plan~planId || "/" || u)
    end
  end
  do group over .array~of(inflight, adopted)
    do e over group~allItems
      keep~append(e["planId"] || "/" || e["unitId"])
    end
  end
  out = placements~rebase(keep)
  .EstateLog~progress("DECIDE", "Job-to-Node journal rebased:" out[1] "->" out[2] "bytes," out[3] "epoch(s) and" out[4] "current lease(s) kept")
  /* each inflight attempt's lease object is unchanged: the same signed
     lease is current in the new registry */

/* the attempts in flight, for the next run of this decider */
::method saveInflight private
  expose inflight adopted nodeDir
  t = .table~new
  do group over .array~of(inflight, adopted)
    do attemptId over group~allIndexes
      e = group[attemptId]
      if \e~hasIndex("lease") then iterate
      x = .table~new
      do k over .array~of("attemptId", "planId", "unitId", "mi", "attempt", "lease")
        x[k] = e[k]
      end
      t[attemptId] = x
    end
  end
  .EstateFiles~writeJson(nodeDir || "/inflight.json", t)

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
  self~releaseLease(e)
  self~settle(e, p["disposition"], valueOr(p, "result", .nil), valueOr(p, "detail", ""))
  self~saveInflight

/* A result for an attempt this decider is not waiting for: one it gave up
   on (its lease ran out), or one from before a restart of this decider. A
   unit's work depends only on its definition, and its outputs are named by
   their content, so an OK result for a unit the plan still needs is as
   good as any; it is kept, and the queued copy is discarded when it comes
   round. Anything else is refused. */
::method lateResult private
  expose plans adopted
  use strict arg p
  e = adopted[p["attemptId"]]
  if e \== .nil then do
    adopted~remove(p["attemptId"])
    self~releaseLease(e)
    self~saveInflight
  end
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
    if app~hasMethod("isFold") then do
      summary = app~foldSummary(plan, pctx)
      plan~finish(summary)
      m = .table~new
      m["kind"] = "PLAN"
      m["planId"] = plan~planId
      m["state"] = "COMMITTED"
      m["summary"] = summary
      m["at"] = .EstateNode~now
      ignore = self~publish("ESTATE.DECISION", "plan/" || plan~planId, m)
      .EstateLog~progress("DECIDE", "plan" plan~planId "COMMITTED:" summary)
      return
    end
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
  expose config plans apps store pctx director
  store = .EstateMaterialStore~new(config)
  pctx = .EstatePlanContext~new(store)
  apps = .EstateApps~new(config)
  dir = self~plansDir
  ignore = .EstateFiles~mkdirs(dir)
  open = 0
  do f over .EstateFs~list(dir)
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
    if apps~app(plan~appId)~hasMethod("isFold") then do
      director~adopt(plan, .true)
      .EstateLog~progress("DECIDE", "resuming" plan~progressLine "(RTO2 pairs)")
      self~advance(plan)
      iterate
    end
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
  expose apps pctx director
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
  /* dev9: a fold plan's units run as RTO2 pairs, placed by the director;
     they never go through the unit queue */
  if app~hasMethod("isFold") then do
    ids = .array~new
    do u over units
      ids~append(u~unitId)
      self~count("units")
    end
    plan~markQueued(ids)
    plan~setState("RUNNING")
    director~adopt(plan)
    return
  end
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
  expose capacity inflight adopted cooling config
  numeric digits 20
  interval = 15
  c = config~setting("capacity")
  if c \== .nil then if c~hasIndex("intervalSeconds") then interval = "" || c["intervalSeconds"]
  now = time("T")
  busy = .table~new
  /* adopted attempts are running too: their MIs' runners are taken */
  do group over .array~of(inflight, adopted)
    do e over group~allItems
      busy[e["mi"]] = valueOr(busy, e["mi"], 0) + 1
    end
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
/* MIs with a free runner (this decider's count) and the kind's memory free;
   abilities, workgroup and everything else are Job-to-Node's to judge */
::method candidatesFor private
  expose capacity
  use strict arg kind, free
  out = .array~new
  do mi over free~allIndexes~sort
    if capacity[mi]["memFreeMB"] >= kind~minMemoryMB then out~append(mi)
  end
  return out

::method assignUnits
  expose manager plans inflight adopted apps knobs waiting placements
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
    jobId = planId || "/" || unitId
    request = placements~request(planId, unitId, kind)
    d = placements~place(request, self~candidatesFor(kind, free), knobs["leaseSeconds"])
    if \d~placed & d~code == "ACTIVE_PLACEMENT_EXISTS" then do
      /* a current lease holds this unit: an attempt adopted after a restart
         takes this queue message; any other holder is waited for */
      held = .nil
      do x over adopted~allItems
        if x["planId"] || "/" || x["unitId"] == jobId then held = x
      end
      if held \== .nil then do
        adopted~remove(held["attemptId"])
        held["packageId"] = package~packageId
        held["claimToken"] = package~claimToken
        inflight[held["attemptId"]] = held
        self~saveInflight
        .EstateLog~progress("DECIDE", "the queue message of" jobId "joined adopted attempt" held["attemptId"] "on" held["mi"])
        iterate
      end
      ignore = manager~release("ESTATE.UNITS", package~packageId, package~claimToken, self~ADMIN, "a current lease holds it")
      if \waiting~hasIndex(jobId) then .EstateLog~warn("DECIDE", "unit" jobId "waits: a current Job-to-Node lease" d~lease~placementId "on" d~lease~nodeId "holds it")
      waiting[jobId] = .true
      return
    end
    if \d~placed then do
      /* nowhere for it now: back to the head of the queue until an MI that
         can take it advertises a free runner */
      ignore = manager~release("ESTATE.UNITS", package~packageId, package~claimToken, self~ADMIN, "no MI can take it now")
      if \waiting~hasIndex(jobId) then .EstateLog~warn("DECIDE", "unit" jobId "waits: Job-to-Node" d~code self~exclusionsText(d) "(" || kind~abilities~makeString("L", " ") kind~minMemoryMB "MB)")
      waiting[jobId] = .true
      return
    end
    waiting~remove(jobId)
    lease = d~lease
    mi = lease~nodeId
    attempt = package~backoutCount + 1
    attemptId = jobId || "#" || package~deliveryCount
    e = .table~new
    e["attemptId"] = attemptId
    e["planId"] = planId
    e["unitId"] = unitId
    e["packageId"] = package~packageId
    e["claimToken"] = package~claimToken
    e["mi"] = mi
    e["attempt"] = attempt
    e["leaseObject"] = lease
    e["lease"] = .EstatePlacements~encode(lease)
    e["deadlineMs"] = lease~expiresEpochMs
    e["phase"] = "assigned"
    inflight[attemptId] = e
    self~saveInflight
    m = .table~new
    m["kind"] = "UNIT"
    m["attemptId"] = attemptId
    m["attempt"] = attempt
    m["lease"] = e["lease"]
    m["deciderKey"] = placements~proof~publicHex
    m["minMemoryMB"] = kind~minMemoryMB
    m["readQuota"] = knobs["readQuotaBytes"]
    m["writeQuota"] = knobs["writeQuotaBytes"]
    m["unit"] = unit~toTable
    m["at"] = .EstateNode~now
    ignore = self~publish("ESTATE.ASSIGN", mi, m)
    .EstateLog~progress("DECIDE", "assigned" attemptId "to" mi "(attempt" attempt || ", Job-to-Node lease" lease~placementId "epoch" lease~ownershipEpoch || ", expires in" (lease~expiresEpochMs - .EstateClock~nowMs) % 1000 "s)")
    free[mi] = free[mi] - 1
    if free[mi] <= 0 then free~remove(mi)
  end

::method exclusionsText private
  use strict arg d
  counts = .table~new
  do a over d~assessments
    do r over a~reasons
      counts[r] = valueOr(counts, r, 0) + 1
    end
  end
  text = ""
  do r over counts~allIndexes~sort
    text = text r || "x" || counts[r]
  end
  return text~strip

/* A lease that ran out: the MI is told to stop the unit at once; after the
   clock allowance (by when the MI has stopped it in any case) the attempt
   counts as a failed one and the unit may be placed again. An adopted
   attempt whose lease runs out is dropped: its queue message is READY. */
::method checkLeases
  expose inflight adopted plans capacity knobs
  numeric digits 20
  nowMs = .EstateClock~nowMs
  allowanceMs = knobs["leaseAllowanceSeconds"] * 1000
  do attemptId over adopted~allIndexes
    e = adopted[attemptId]
    if nowMs <= e["deadlineMs"] + allowanceMs then iterate
    adopted~remove(attemptId)
    self~releaseLease(e)
    .EstateLog~warn("DECIDE", "adopted" attemptId "on" e["mi"] "let its lease run out; the unit will be placed again")
    self~saveInflight
  end
  do attemptId over inflight~allIndexes
    e = inflight[attemptId]
    if nowMs <= e["deadlineMs"] then iterate
    if \e~hasIndex("cancelSent") then do
      e["cancelSent"] = .true
      /* an MI that let a lease run out gets no new work until it advertises
         again: its last advert may still look fresh while it is dead */
      if capacity~hasIndex(e["mi"]) then capacity[e["mi"]]["suspectSince"] = time("T")
      .EstateLog~warn("DECIDE", "lease on" attemptId "held by" e["mi"] "ran out (last:" e["phase"] || "); stopping it, placing it again in" knobs["leaseAllowanceSeconds"] "s")
      m = .table~new
      m["kind"] = "CANCEL"
      m["attemptId"] = attemptId
      m["reason"] = "lease ran out"
      m["at"] = .EstateNode~now
      ignore = self~publish("ESTATE.CONTROL", e["mi"], m)
    end
    if nowMs <= e["deadlineMs"] + allowanceMs then iterate
    inflight~remove(attemptId)
    self~releaseLease(e)
    self~settle(e, "LEASE_EXPIRED", .nil, "lease ran out on" e["mi"])
    self~saveInflight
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
  files = .EstateFs~list(nodeDir || "/requests")
  do f over files
    path = nodeDir || "/requests/" || f
    lines = .EstateFiles~readLines(path)
    ignore = .EstateFs~remove(path)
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
  expose nodeDir id me isDecider manager service state capacity pings counts startedAt plans inflight procs snapshotReader snapshotSince stuckReported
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
  /* dev9: at most one reader at a time. dev8 started a new one every 2 s
     even when the last had never returned, so a broker stuck on its guard
     (the Queue Fabric hang, REQ-00009155) piled up threads: 37 in the
     decider. Now a reader still out is waited on, and after 10 s the
     broker is reported stuck. */
  numeric digits 20
  if snapshotReader == .nil then do
    snapshotReader = .Message~new(self, "brokerSnapshot")
    snapshotReader~start
    snapshotSince = time("T")
  end
  limit = time("T") + 1
  do while \snapshotReader~completed & time("T") < limit
    call SysSleep 0.02
  end
  if snapshotReader~completed then do
    do line over snapshotReader~result
      s~append(line)
    end
    snapshotReader = .nil
  end
  else do
    waited = time("T") - snapshotSince
    if waited >= 10 then do
      s~append("broker STUCK: one status read has waited" waited "s for the broker's guard")
      if \stuckReported then .EstateLog~warn("BROKER", "stuck: a status read has waited" waited "s for the broker's guard; no further readers are started")
      stuckReported = .true
    end
    else s~append("broker busy (a delivery is in progress; counters next time)")
  end
  if snapshotReader == .nil then stuckReported = .false
  /* never read the listener's attributes from here: they are guarded, and
     the listener activity holds its guard while it waits in accept */
  line = "counts"
  do k over .array~of("capacity", "demand", "progress", "result", "assign", "control", "published", "errors", "deadLettered", "units", "unitsOk", "unitsRetried", "unitsSplit", "unitsDead")
    line = line k || "=" || counts[k]
  end
  s~append(line)
  if value("ESTATE_TRACE", , "ENVIRONMENT") == "1" then .EstateLog~progress("TRACE", "status: depths")
  do l over self~pairStatusLines
    s~append(l)
  end
  do q over .array~of("DT.CTRL", "DT.PUB", "DT.DIST", "IN.CAPACITY", "IN.RESULT", "MI.ASSIGN", "MI.PAIR", "NODE.DLQ", "ESTATE.UNITS", "ESTATE.UNITS.DLQ")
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
      s~append("attempt" attemptId "mi=" || e["mi"] "lease=" || e["lease"]["placementId"] "epoch=" || e["lease"]["ownershipEpoch"] "leaseLeft=" || (e["deadlineMs"] - .EstateClock~nowMs) % 1000 "phase=" || e["phase"]~translate("_", " "))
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
  ignore = .EstateFs~remove(nodeDir || "/broker.txt")
  .EstateLog~progress("RUN", id "stopped")

::method module_version class
  return "0.1-dev9"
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
::requires "EstateCrypto.cls"
::requires "EstateLeases.cls"
::requires "ObjectQueueSocketTransport.cls"
::requires "ObjectQueueDistributedTopics.cls"
::requires "ObjectQueueBrokerService.cls"
::requires "RuntimeRegistry.cls"
::requires "CryptoForeignRuntimeProvider.cls"
::requires "POSIXProvider.cls"
::requires "EstateFold.cls"
