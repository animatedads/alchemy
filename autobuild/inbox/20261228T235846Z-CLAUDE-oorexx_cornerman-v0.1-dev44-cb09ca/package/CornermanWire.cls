/* CornermanWire.cls -- dev38: one end of a link between the core and a plugin's own MI, over Queue Fabric.
 * Architecture: Tom Dyer (9 Dec 2026: elements are wired through Queue Fabric; 24 Dec 13:04: "it will need it's own mi").
 * Queue Fabric: ChatGPT, used and not changed.  This file: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Sealed expectations: tests/ownmi/expected.txt OT01-OT03.
 *
 *  A link has two ends, CORE and HOST.  Each end listens for the other and sends to it; one connection carries one object,
 *  sealed with the key of this one link (queue.transport/2).  Two activities belong to an end: one sends, one receives.
 *  They touch nothing but the sink:
 *     sink~arrived(object)            an object of the other end, decoded, not yet checked by anybody
 *     sink~notSent(object, reason)    it could not be handed over
 *  Queue Fabric keeps a receipt for every object it received and never drops one.  The callers know their calls by an id
 *  of their own, so the receiving side starts afresh after RENEW objects and its memory stays bounded.
 */

::class CmWire public
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::constant DOMAIN "PLUGIN"
::constant RENEW 4000
::constant STALL_SECONDS 4        /* a peer that says nothing in the middle of a connection */
::constant TRY_SECONDS 8           /* how long an object waits for the other end to be there */
::constant FRAME 25165824         /* an answer of 1 MiB is 16 MiB on the wire: hex in hex in hex in hex */
::attribute lastError get unguarded       /* of the receiving side */
::attribute sendError get unguarded
::attribute sent get unguarded
::attribute received get unguarded
::attribute port get unguarded

::method init
  /* me, peer: names of the two ends; key: 64 hex; listen, to: "IP:PORT"; only the IP of "to" may connect */
  expose me peer key listenIp port toIp toPort sink outbox stopping lastError sendError sent received bell up listener
  use strict arg me, peer, key, listen, to, sink
  parse var listen listenIp ":" port
  parse var to toIp ":" toPort
  outbox = .queue~new
  bell = .EventSemaphore~new
  stopping = .false
  lastError = ""
  sendError = ""
  sent = 0
  received = 0
  up = .true
  listener = .nil

::method open
  /* .true when this end listens */
  expose listener lastError port key
  .CmPeerAddress~install      /* two activities in gethostbyname at once end the process */
  f = self~freshReceiver
  if \f[1]~start then do
    lastError = "NOT_LISTENING" f[1]~lastError
    return .false
  end
  listener = f[1]
  port = listener~port
  self~start("takes", f)
  self~start("sends")
  return .true

::method post
  expose outbox stopping bell
  use strict arg object
  if stopping then return .false
  outbox~queue(object)
  bell~post
  return .true

::method waiting
  expose outbox
  return outbox~items

::method next private
  expose outbox bell
  if outbox~items > 0 then return outbox~pull
  bell~reset
  return .nil

::method stop unguarded
  expose stopping listener bell
  stopping = .true
  bell~post
  if listener \== .nil then x = listener~stop

::method freshReceiver private unguarded
  /* a manager, its channel and its listener; the port stays the same */
  expose me peer key listenIp port toIp
  policy = .QueueMiRetentionPolicy~new("STANDALONE", 16, 65536, self~RENEW + 1000, 512)
  qm = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin", .nil, .nil, "STRICT", .nil, policy)
  self~must(qm~createQueue("INBOX", "TEMPORARY", self~DOMAIN, 256, "admin"))
  self~must(qm~grant("INBOX", "link", .QueueAccess~PUT, "admin"))
  fab = .QueueChannelFabric~new(me, qm, .QueueInProcessTransport~new, "admin")
  self~must(fab~defineReceiverChannel("TO." || me, peer, "link", "TEMPORARY", "admin"))
  self~must(fab~startReceiverChannel("TO." || me, "admin"))
  lis = .QueueSocketListener~new(me, listenIp, port, fab, .nil, .nil, .QueueSocketFramer~new(self~FRAME), .CmWireStreams~new(self~STALL_SECONDS))
  x = lis~trustPeer(peer, "link", "k1", key, .array~of(toIp))
  return .array~of(lis, qm)

::method takes unguarded
  expose sink stopping listener lastError received
  use strict arg f
  signal on any name odd
again:
  signal on any name odd
  do while \stopping
    r = f[1]~serveOne
    if stopping then leave
    if \r~ok then do
      lastError = r~code r~detail~string~left(80)
      if r~code~pos("LISTENER") = 1 | r~code~pos("ACCEPT") = 1 then call SysSleep .2
    end
    do forever
      g = f[2]~get("INBOX", "admin")
      if \g~ok then leave
      received = received + 1
      sink~arrived(g~value~payload)
    end
    if f[2]~transferReceiptCount >= self~RENEW then do
      x = f[1]~stop
      f = self~freshReceiver
      do 50 until f[1]~start | stopping
        call SysSleep .1
      end
      listener = f[1]
    end
  end
  return
odd:
  lastError = "RECEIVER" .CmFault~of(condition("O"))~string
  if stopping then return
  call SysSleep .2
  signal again

::method sends unguarded
  expose me peer key toIp toPort sink stopping sendError sent bell up
  up = .true
  policy = .QueueMiRetentionPolicy~new("STANDALONE", 16, 65536, 0, 1)
  qm = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin", .nil, .nil, "STRICT", .nil, policy)
  self~must(qm~createQueue("XMIT", "TEMPORARY", self~DOMAIN, 16, "admin"))
  tr = .QueueSocketClientTransport~new("admin", .nil, .nil, .QueueSocketFramer~new(self~FRAME), .CmWireStreams~new(self~STALL_SECONDS))
  x = tr~registerEndpoint(peer, toIp, toPort, "link", "k1", key, 2000)
  fab = .QueueChannelFabric~new(me, qm, tr, "admin")
  chan = "TO." || peer
  self~must(fab~defineSenderChannel(chan, "XMIT", peer, chan, "admin", "link", 0, "TEMPORARY", "admin"))
  self~must(fab~startSenderChannel(chan, "admin"))
  self~must(fab~defineRemoteQueue("PEER", "INBOX", peer, "XMIT", chan, self~DOMAIN, "TEMPORARY", "admin", "admin"))
  opts = .table~new
  opts["securityDomain"] = self~DOMAIN
  do while \stopping
    o = self~next
    if o == .nil then do
      x = bell~wait(.5)
      iterate
    end
    why = self~carry(fab, qm, chan, opts, o)
    up = why == ""
    if up then sent = sent + 1
    else do
      sendError = why
      sink~notSent(o, "DOWN")
    end
  end

::method carry private unguarded
  /* one object to the other end: "" or why not */
  expose stopping up
  use strict arg fab, qm, chan, opts, o
  signal on any name failed
  r = fab~put("PEER", o, opts, "admin")
  if \r~ok then return r~code r~detail~string~left(120)
  t0 = time("E")
  do forever
    r = fab~pump(chan, 1, "admin")
    if r~ok then return ""
    /* an end that was away gets one try for each object, so that a row of them does not wait one after another */
    if stopping | \up | time("E") - t0 > self~TRY_SECONDS then leave
    call SysSleep .25
  end
  why = r~code r~detail~string~left(120)
  do until \r~ok      /* not tried again later: the caller has been told */
    r = qm~get("XMIT", "admin")
  end
  return why
failed:
  return "SENDER" .CmFault~of(condition("O"))~string

::method must private unguarded
  use strict arg r
  if \r~ok then raise syntax 93.900 array("the link cannot be set up:" r~code r~detail)

/* ------------------------------------------------------------------ */
::class CmWireStreams
/* Queue Fabric's stream factory: the established socket gives up on a silent peer */
::constant module_version "0.1-dev38"
::constant module_lastChanged "2026-12-24"
::method init
  expose seconds
  use strict arg seconds
::method wrap unguarded
  expose seconds
  use strict arg socket
  if socket~ioctl("FIONBIO", 0) == .nil then return .nil      /* the connector leaves it non-blocking */
  x = socket~setOption("SO_RCVTIMEO", seconds * 1000)
  x = socket~setOption("SO_SNDTIMEO", seconds * 1000)
  return .QueueSocketByteStream~new(socket)

/* ------------------------------------------------------------------ */
::class CmPeerAddress public
/* InetAddress sends a dotted address through SockGetHostByName, which keeps
   its answer in one static place: 16 activities doing so crash the process
   (librxsock hostEntToStem, SIGSEGV) or could read each other's address.
   install gives InetAddress the same method without the needless lookup.
   A host name is still looked up as before. Remove when ooRexx is fixed.  */
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-21"
::method install class
  .InetAddress~define("ADDRESS=", self~method("DOTTED")~source)
::method DOTTED
  expose address
  use strict arg address
  if address~upper == "INADDR_ANY" then return
  parts = address~makeArray(".")
  dotted = parts~items = 4 & address~verify("0123456789.") = 0
  if dotted then do p over parts
    if p == "" | p~length > 3 then dotted = .false
    else if p > 255 then dotted = .false
  end
  if dotted then return
  retc = SockGetHostByName(address, "hostinfo.!")
  if retc = 1 then parse var hostinfo.!addr address    /* InetAddress's own variable, not a command */
  if address~verify("0123456789.") <> 0 then raise syntax 93.953 array(1, "dotted decimal internet address")

::requires "CornermanFault.cls"
::requires "ObjectQueueChannels.cls"
::requires "ObjectQueueSocketTransport.cls"
