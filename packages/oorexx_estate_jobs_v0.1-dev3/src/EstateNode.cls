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
 * (ApplicationAuthorization) is stage 3; see docs/DESIGN.md.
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
  expose config topology id me isDecider peers nodeDir state stopping capacity pings counts startedAt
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
  do k over .array~of("capacity", "demand", "progress", "result", "assign", "control", "published", "errors")
    counts[k] = 0
  end
  startedAt = .EstateNode~now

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
  expose config id me isDecider peers nodeDir manager codec channels topics remote listener service secrets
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
  if isDecider then queues~appendAll(.array~of("IN.CAPACITY", "IN.DEMAND", "IN.PROGRESS", "IN.RESULT"))
  else queues~appendAll(.array~of("MI.ASSIGN", "MI.CONTROL"))
  do q over queues
    if manager~queue(q) == .nil then call must manager~createQueue(q, "PERMANENT", self~DOMAIN, self~DEPTH, admin), "create queue" q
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
  if isDecider then self~seedCapacity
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
  end
  else do
    ok = ok & self~guarded("drain", "IN.CAPACITY", "onCapacity")
    ok = ok & self~guarded("drain", "IN.PROGRESS", "onProgress")
    ok = ok & self~guarded("drain", "IN.RESULT", "onResult")
    ok = ok & self~guarded("drain", "IN.DEMAND", "onDemand")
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
   handler fails is released for another try, never silently dropped */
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
      .EstateLog~error("QUEUE", queue handler "failed; message released for retry")
      ignore = manager~release(queue, package~packageId, package~claimToken, self~ADMIN, "handler failed")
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
  d["unitsRunning"] = 0
  d["assignmentsReceived"] = counts["assign"]
  d["at"] = .EstateNode~now
  d["nodeVersion"] = .EstateNode~module_version
  /* retained, and gone after three missed adverts: a dead MI stops being
     offered work without anyone having to notice it is dead */
  ignore = self~publish("ESTATE.CAPACITY", id~lower, d, .true, interval * 3)

::method onControl
  expose id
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
  if kind == "DRAIN" then .EstateLog~warn("CONTROL", "drain requested; unit execution arrives in stage 3, nothing to drain")

::method onAssign
  expose id
  use strict arg package
  p = package~payload
  self~count("assign")
  .EstateLog~progress("ASSIGN", "received unit" p["unit"] "(" || p["kind"] || ")")
  /* stage 3 runs units through QueueRexx under a Job-to-Node lease. Until
     then an assignment is acknowledged on the progress topic, so the whole
     path decider -> MI -> decider is proven end to end. */
  reply = .table~new
  reply["kind"] = "ASSIGN_SEEN"
  reply["mi"] = id~lower
  reply["unit"] = p["unit"]
  reply["nonce"] = p["nonce"]
  reply["at"] = .EstateNode~now
  ignore = self~publish("ESTATE.PROGRESS", id~lower || "/" || p["unit"], reply)

/* --- decider ----------------------------------------------------------- */
::method seedCapacity
  expose topics capacity
  n = 0
  do r over topics~retainedPublications
    if r~topicName \== "ESTATE.CAPACITY" then iterate
    p = r~payload
    capacity[p["mi"]] = p
    n += 1
  end
  .EstateLog~progress("DECIDE", "estate view seeded from" n "retained capacity advert(s)")

::method onCapacity
  expose capacity
  use strict arg package
  p = package~payload
  self~count("capacity")
  isNew = \capacity~hasIndex(p["mi"])
  capacity[p["mi"]] = p
  if isNew then .EstateLog~progress("DECIDE", "MI" p["mi"] "advertised:" p["runners"] "runner(s)," p["memFreeMB"] "MB free, load" p["load1"] "on" p["cpus"] "CPU(s), busiest:" p["busiest"])

::method onProgress
  expose pings
  use strict arg package
  p = package~payload
  self~count("progress")
  if p["kind"] == "PONG" | p["kind"] == "ASSIGN_SEEN" then do
    if pings~hasIndex(p["nonce"]) then do
      e = pings[p["nonce"]]
      e["answeredBy"] = p["mi"]
      e["answeredAt"] = .EstateNode~now
      e["kind"] = p["kind"]
    end
    .EstateLog~progress("DECIDE", p["kind"] "from" p["mi"] "nonce" p["nonce"])
  end

::method onResult
  use strict arg package
  self~count("result")

::method onDemand
  use strict arg package
  self~count("demand")
  .EstateLog~warn("DECIDE", "demand received; planning arrives in stage 3, held")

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
    parse value lines[1] with verb target nonce .
    select
      when verb == "stop" then do
        .EstateLog~progress("RUN", "stop requested")
        stopping = .true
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
  expose nodeDir id me isDecider manager service state capacity pings counts startedAt
  s = .array~new
  s~append("node" id)
  s~append("role" self~role)
  s~append("state" state)
  s~append("version" .EstateNode~module_version)
  s~append("queueManager" me["queueManager"])
  s~append("listen" me["address"] || ":" || me["listenPort"])
  s~append("startedAt" startedAt)
  s~append("updatedAt" .EstateNode~now)
  if value("ESTATE_TRACE", , "ENVIRONMENT") == "1" then .EstateLog~progress("TRACE", "status: broker")
  s~append("broker" service~state "cycles" service~cycles "sent" service~sentCount "failures" service~failureCount "heartbeats" service~heartbeatCount "lastHeartbeat" service~lastHeartbeatAt)
  if service~lastError \== "" then s~append("brokerLastError" service~lastError)
  /* never read the listener's attributes from here: they are guarded, and
     the listener activity holds its guard while it waits in accept */
  line = "counts"
  do k over .array~of("capacity", "demand", "progress", "result", "assign", "control", "published", "errors")
    line = line k || "=" || counts[k]
  end
  s~append(line)
  if value("ESTATE_TRACE", , "ENVIRONMENT") == "1" then .EstateLog~progress("TRACE", "status: depths")
  do q over .array~of("DT.CTRL", "DT.PUB", "DT.DIST", "IN.CAPACITY", "MI.ASSIGN")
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
  end
  .EstateFiles~writeLines(nodeDir || "/status.txt", s)

::method shutdown private
  expose service nodeDir state kernel id quiescing
  numeric digits 20
  state = "STOPPING"
  .EstateLog~progress("RUN", "draining the broker")
  /* Queue Fabric v0.9-dev6: QueueSocketListener~stop is a guarded method,
     and so is serveOne, which the listener activity sits in, blocked in
     accept. Stopping would wait for ever unless a connection arrives, so
     one is made, from this node to itself, while quiesce waits. */
  quiescing = .true
  waker = .Message~new(self, "wakeListener")
  waker~start
  q = service~quiesce(.true)
  quiescing = .false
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

/* unguarded: the main activity holds this node's guard for as long as
   run lasts, so a guarded method started from it would never begin. It
   reads only its own flag, never the broker service, whose guard is busy
   for as long as the pump runs. */
::method wakeListener unguarded
  expose me quiescing
  signal on syntax name wakeFault
  do 40 while quiescing
    call SysSleep 0.25
    if \quiescing then leave
    s = .Socket~new("AF_INET", "SOCK_STREAM", 0)
    c = s~connect(.InetAddress~new(me["address"], me["listenPort"]))
    ignore = s~close
    .EstateLog~detail("RUN", "listener wake: connect answered" c)
  end
  return
wakeFault:
  co = condition("O")
  .EstateLog~error("RUN", "listener wake failed:" co["MESSAGE"] "(line" co["POSITION"] || ")")
  return

::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-08"

::routine valueOr
  use arg t, k, default
  if t~hasIndex(k) then return t[k]
  return default

::requires "EstateKit.cls"
::requires "EstateLog.cls"
::requires "EstateTopology.cls"
::requires "ObjectQueueSocketTransport.cls"
::requires "ObjectQueueDistributedTopics.cls"
::requires "ObjectQueueBrokerService.cls"
::requires "RuntimeRegistry.cls"
::requires "CryptoForeignRuntimeProvider.cls"
::requires "socket.cls"
