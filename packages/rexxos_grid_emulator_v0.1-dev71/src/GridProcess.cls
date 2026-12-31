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
::requires "QueueXtpListener.cls"           /* dev22: queue.transport/2 over XTP sessions on UDP (QueueXTPClientTransport) */
::requires "GridLabels.cls"

::class GridQf public
::method module_version class
  return "0.1-dev58"
::method module_lastChanged class
  return "2026-12-18"
/* dev22 (Tom Dyer, 13 Dec 2026: "ensure that queue fabric can be carried between tasks on the emulator ... using xtp
   over udp"): the carrier.  xtp-udp (the default): Queue Fabric's queue.transport/2 over XTP sessions on UDP, as the
   genuine grid carries it over L2 (QueueXTPClientTransport to send, QueueXtpListener to receive), with one XTP route
   file per run (XTP_ROUTE_FILE).  tcp: Queue Fabric's own socket transport, as up to dev21. */
/* dev28: stream is ChatGPT's queue.transport.stream (oorexx_queue_fabric_xtp_multipacket v0.1-dev1): one logical
   message up to 1 MiB of wire, packetised and reassembled by XTP.  Its three files are in carrier/stream, unchanged;
   bin/grid-emulator puts that folder, or carrier/kit, first on REXX_PATH. */
::method xtp class
  return self~xtpOf(self~carrier)
::method whole class           /* dev29: the carriers that send any message whole: ChatGPT's stream and qgraph2 services */
  return self~wholeOf(self~carrier)
::method service class
  return self~serviceOf(self~carrier)
/* dev58: the same for a named carrier: an MU listens and sends on the carrier of each of its MIs (MI ... carrier=C) */
::method xtpOf class
  use strict arg c
  return wordpos(c, "xtp-udp stream qgraph2")>0
::method wholeOf class
  use strict arg c
  return wordpos(c, "stream qgraph2")>0
::method serviceOf class
  use strict arg c
  if self~wholeOf(c) then return "queue.transport."c
  return "queue.transport"
::method carrier class
  c=value("GRID_QF_CARRIER",,"ENVIRONMENT")~lower
  if c=="" then c="xtp-udp"
  if wordpos(c, "xtp-udp stream qgraph2 tcp")=0 then raise syntax 93.900 array("GRID_QF_CARRIER must be xtp-udp, stream, qgraph2 or tcp, not" c)
  return c
::attribute port get
::attribute unit get
::attribute site
::attribute lastError get
::attribute carrierOf get                 /* dev58: this listener's and its lanes' carrier */
::method init
  expose unit dir key port getter lis open carrierOf
  use strict arg unit, dir, key, carrierOf=""
  if carrierOf=="" then carrierOf=.GridQf~carrier
  if wordpos(carrierOf, "xtp-udp stream qgraph2 tcp")=0 then raise syntax 93.900 array("GridQf: carrier" carrierOf "is not xtp-udp, stream, qgraph2 or tcp")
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
  expose unit dir key port ready getter lis open carrierOf
  use strict arg peers
  reply
  mgr=.ObjectQueueManager~new(dir"/units/"unit"/in", .QueueGraphPayloadCodec~new, "admin")
  if mgr~queue("INBOX")==.nil then do
    ignore=mgr~createQueue("INBOX", "PERMANENT", "GRID", 100000, "admin")
    ignore=mgr~grant("INBOX", "grid-peer", .QueueAccess~PUT, "admin")
  end
  fab=.QueueChannelFabric~new("GRID."unit, mgr, .QueueInProcessTransport~new, "admin")
  if .GridQf~wholeOf(carrierOf) then lis=.QueueXtpListener~new("GRID."unit, "127.0.0.1", 0, fab, , , .GridQf~serviceOf(carrierOf))
  else if carrierOf=="xtp-udp" then lis=.QueueXtpListener~new("GRID."unit, "127.0.0.1", 0, fab)
  else lis=.QueueSocketListener~new("GRID."unit, "127.0.0.1", 0, fab)
  do p over peers
    if fab~receiverChannel("IN."p)==.nil then ignore=fab~defineReceiverChannel("IN."p, "GRID."p, "grid-peer", "TEMPORARY", "admin")
    ignore=fab~startReceiverChannel("IN."p, "admin")
    ignore=lis~trustPeer("GRID."p, "grid-peer", "k1", key, .array~of("127.0.0.1"))
  end
  if \lis~start then do
    .error~lineout(time("L") unit "LISTENER did not start ("carrier carrierOf"):" lis~lastError~string~left(160))
    port=-1; ready=1; return
  end
  getter=mgr                       /* one manager for the listener and the reader: it holds the queue in memory */
  port=lis~port; open=1; ready=1
  signal on syntax name died
  bad=0
  if lis~hasMethod("SERVE") then do            /* dev26: the grid kit's session service serves until close */
    ignore=lis~serve
    return
  end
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
  if lis~isA(.QueueXtpListener) then do; ignore=lis~stop; return; end   /* its accept waits 250 ms at most */
  w=.Socket~new("AF_INET", "SOCK_STREAM", 0)            /* wake the accept, then stop the listener */
  if w~connect(.InetAddress~new("127.0.0.1", port))>=0 then ignore=w~close
  call SysSleep 0.2
  if lis\==.nil then ignore=lis~stop
::method send unguarded /* one message to another unit's listener; .true when it was accepted there */
  expose unit dir key lastError carrierOf
  use strict arg toUnit, toPort, msg
  signal on syntax name fail
  /* dev7: Queue Fabric dev8's long-lived sender (REQ-00009495).  One lane per destination (unit and port: a revived
     MI listens on a new port), kept for the run: one manager under QueueMiRetentionPolicy STANDALONE (no traffic.log,
     bounded diagnostics, no receipts: it never receives), one sender channel, put then pump.  Sends to one destination
     are serialised (one active pump per sender channel).  dev6 built a manager and its store for every send. */
  lane=self~lane(toUnit, toPort)
  /* dev53: plain Strings on every carrier.  dev28 did this for "whole" only; on xtp-udp a value read back from JSON
     (a backup's committed result, a JsonString) was refused ("Payload class is not queue-persistable: JsonString"),
     so the OUT a promoted backup sends again for its committed step (dev22) never left it, and a step was "missing"
     whenever the old live died between its commit and its own OUT (runner.scn on Autobuild, dev52). */
  ignore=gridPlain(msg, 0)
  /* dev26 (REQ-00011425): the genuine grid's sender refuses a message whose frame is over MAX_FRAME_BYTES (48 KB)
     with XTP_FRAME_TOO_LARGE; with Queue Fabric's encoding that is a message of about 2.6 KB.  dev22 cut every big
     message into pieces before sending, so a task that fails on ED209M passed here.  Now every message is first sent
     whole through the same transport, and its own size check decides.  Refused, it is taken out of the lane, and a
     line says so ("QF TOO BIG"); then, unless GRID_QF_STRICT=1, the emulator sends it in pieces, as the genuine grid
     does not, and says that too.  The audit counts them. */
  if .GridQf~wholeOf(carrierOf) then do        /* dev28: whole, whatever its size; the stream service's own limit decides */
    /* found here: the compact and stream services encode the payload again at deliver time and refuse a String
       subclass ("Payload class is not queue-persistable: JsonString", the values of a state read from JSON), after
       put has accepted the message; it then stays at the head of XMIT.  Reported to ChatGPT.  Until that is
       settled the emulator sends plain Strings. */
    if lane~send(msg) then return .true
    lastError=lane~lastError
    if lastError~pos("TOO_LARGE")>0 | lastError~pos("FRAME_REJECTED")>0 then do
      ignore=lane~discardPending
      what=""; if msg~isA(.directory) then what=msg["type"]
      if \self~told(msg) then self~note("QF TOO BIG" unit "to" toUnit": a" what "message is over the" .GridQf~serviceOf(carrierOf) "limit; it is not sent ("lastError~left(80)")")
    end
    return .false
  end
  if carrierOf=="xtp-udp" then do
    enc=self~codec~encode(msg)
    /* a frame carries the encoded message hex-encoded at least twice (the seal, the outer record), so a message of
       more than MAX_FRAME_BYTES/4 encoded bytes is refused for certain and is not built only to be refused (a 125 KB
       job would build a 2 MB frame).  Below that the transport's own check decides. */
    certain=(enc~length*4>.QueueXTPTransportBuild~MAX_FRAME_BYTES)
    if \certain then do
      if lane~send(msg) then return .true
      lastError=lane~lastError
      if lastError~pos("XTP_FRAME_TOO_LARGE")=0 then return .false
      ignore=lane~discardPending
    end
    why="was refused by the sender (XTP_FRAME_TOO_LARGE)"
    if certain then why="is over the sender's limit for certain (its frame would pass" .QueueXTPTransportBuild~MAX_FRAME_BYTES "bytes: XTP_FRAME_TOO_LARGE)"
    what=""; if msg~isA(.directory) then what=msg["type"]
    if .GridQf~strict then do
      if self~told(msg) then do; lastError="XTP_FRAME_TOO_LARGE (GRID_QF_STRICT=1)"; return .false; end   /* said once */
      self~note("QF TOO BIG" unit "to" toUnit": a" what "message of" enc~length "encoded bytes" why", as on the genuine grid; GRID_QF_STRICT=1, so it is not sent")
      lastError="XTP_FRAME_TOO_LARGE (GRID_QF_STRICT=1)"
      return .false
    end
    n=(enc~length+self~CHUNK-1)%self~CHUNK; id=unit"."self~nextChunkId
    self~note("QF TOO BIG" unit "to" toUnit": a" what "message of" enc~length "encoded bytes" why"; the genuine grid would not deliver it; the emulator sends it in" n "pieces (GRID_QF_STRICT=1 refuses it)")
    do i=1 to n
      d=.directory~new; d["type"]="QFCHUNK"; d["id"]=id; d["seq"]=i; d["n"]=n
      at=(i-1)*self~CHUNK+1
      d["data"]="<"enc~substr(at, min(self~CHUNK, enc~length-at+1))">"    /* framed, so blanks at its ends survive */
      if \lane~send(d) then do; lastError=lane~lastError "(piece" i "of" n")"; return .false; end
    end
    return .true
  end
  ok=lane~send(msg)
  if \ok then lastError=lane~lastError
  return ok
fail:
  c=condition("O"); lastError="send" c["CODE"] (c["MESSAGE"]~string)~left(80)
  return .false
/* dev22: bytes of encoding per piece.  Measured here: a piece's frame is about 16.7 times the piece (the piece is a
   string in a Directory, encoded again in the envelope, sealed and hex-encoded), so 12000 gave 199942 bytes; 2400
   gives about 40 KB, under the 48 KB frame limit. */
::constant CHUNK 2400
::method strict class         /* dev26: GRID_QF_STRICT=1 refuses what the genuine grid refuses, with no pieces */
  return value("GRID_QF_STRICT",,"ENVIRONMENT")=="1"
::attribute reporter          /* dev26: an object with qfNote(text) that puts a line in the grid log; else stderr */
::method note unguarded
  expose reporter
  use strict arg text
  if var("REPORTER") then if reporter\==.nil then do; reporter~qfNote(text); return; end
  .error~lineout(time("L") text)
::method codec unguarded
  expose codec
  if \var("CODEC") then codec=.QueueGraphPayloadCodec~new
  return codec
::method told        /* dev26: .true when this message's refusal was already said (the MU offers it again) */
  expose toldSet
  use strict arg msg
  if \var("TOLDSET") then toldSet=.identityTable~new
  if toldSet~hasIndex(msg) then return .true
  toldSet[msg]=1
  return .false
::method nextChunkId
  expose chunkId
  if \var("CHUNKID") then chunkId=0
  chunkId+=1
  return chunkId
::method lane       /* guarded: one lane per destination, built on first use */
  expose unit dir key lanes carrierOf
  use strict arg toUnit, toPort
  if \var("LANES") then lanes=.directory~new
  k=toUnit":"toPort
  if lanes~hasIndex(k) then return lanes[k]
  l=.GridQfLane~new(unit, dir"/units/"unit"/send."toUnit"."toPort"."random(1,999999), key, toUnit, toPort, carrierOf)
  lanes[k]=l
  return l
/* A lane is never deleted while it may hold pending work (REQ-00009495): a failed pump leaves the package in XMIT and
   the next send to that destination retries it first.  A dead destination's lane stays as it is. */
::method recv unguarded /* the next message in this unit's INBOX, or .nil */
  expose getter
  if getter==.nil then return .nil
  do forever
    r=getter~get("INBOX", "admin")
    if \r~ok then return .nil
    p=r~value~payload
    if \p~isA(.Directory) then return .nil
    if p["type"]\=="QFCHUNK" then return p
    whole=self~piece(p)                 /* dev22: a piece of a bigger message; the whole once the last arrives */
    if whole\==.nil then return whole
  end

::method piece      /* dev22: keep a piece; the decoded message when it completes its set, else .nil */
  /* dev51 (REQ-00012389, the cREXX MI chat): a bad piece, or a set that does not decode, is refused with a coded line
     in the grid log naming the sender, and .nil is returned: one bad MI must not stop its MU's pump (a blank-padded
     last piece raised 93.931 in x2c and killed MU-SJC's pump thread, so the MU took no more beats). */
  expose pieces piecesN
  use strict arg p
  if \var("PIECES") then do; pieces=.directory~new; piecesN=.directory~new; end
  id=p["id"]; seq=p["seq"]; n=p["n"]; data=p["data"]
  from="?"; if id~isA(.string) then from=id~left(max(id~lastPos(".")-1, 0))
  why=""
  select
    when \id~isA(.string) then why="no id"
    when id=="" then why="no id"
    when \n~isA(.string) then why="n is not a whole number"
    when \n~dataType("W") then why="n is not a whole number"
    when n<1 then why="n is not a whole number"
    when \seq~isA(.string) then why="seq is not a whole number"
    when \seq~dataType("W") then why="seq is not a whole number"
    when seq<1 | seq>n then why="seq" seq "is outside 1 to" n
    when \data~isA(.string) then why="no data"
    when data~length<2 then why="data is not framed <...>"
    when data~left(1)\=="<" | data~right(1)\==">" then why="data is not framed <...>"
    otherwise nop
  end
  if why\=="" then do
    if id~isA(.string) then do; pieces~remove(id); piecesN~remove(id); end
    self~note("QF PIECE REFUSED from" from": QFCHUNK_BAD id" id~string "seq" seq~string "of" n~string":" why"; the set is dropped")
    return .nil
  end
  if \pieces~hasIndex(id) then do; pieces[id]=.array~new; piecesN[id]=n; end
  if piecesN[id]\=n then do
    had=piecesN[id]; pieces~remove(id); piecesN~remove(id)
    self~note("QF PIECE REFUSED from" from": QFCHUNK_BAD id" id "seq" seq": n" n "differs from the set's" had"; the set is dropped")
    return .nil
  end
  pieces[id][seq]=data
  set=pieces[id]
  if set~items<n then return .nil
  enc=""; do i=1 to n; x=set[i]; enc=enc||x~substr(2, x~length-2); end
  pieces~remove(id); piecesN~remove(id)
  signal on syntax name undecodable
  return self~codec~decode(enc)
undecodable:
  c=condition("O")
  self~note("QF PIECE REFUSED from" from": QFCHUNK_UNDECODABLE id" id "("n "pieces," enc~length "bytes):" c["CODE"] (c["MESSAGE"]~string)~left(100)"; the message is dropped")
  return .nil

/* the MI's view of the grid: everything MiEmulator asks of the Grid */
/* dev7: a long-lived Queue Fabric dev8 sender to one destination (architecture Tom Dyer; Queue Fabric and its MI
   retention policy by ChatGPT; this lane by Claude (Opus 5.5)). */
::class GridQfLane public
::method module_version class
  return "0.1-dev58"
::method module_lastChanged class
  return "2026-12-18"
::attribute lastError get
::attribute sent get
::method init
  expose root mgr fab ready lastError sent
  use strict arg unit, root, key, toUnit, toPort, c=""
  if c=="" then c=.GridQf~carrier                      /* dev58: the lane's carrier is its GridQf's */
  lastError=""; ready=0; sent=0
  policy=.QueueMiRetentionPolicy~new("STANDALONE", 64, 32768, 0, 128)
  mgr=.ObjectQueueManager~new(root, .QueueGraphPayloadCodec~new, "admin", .nil, .nil, "STRICT", .nil, policy)
  r=mgr~createQueue("XMIT", "TEMPORARY", "GRID", 64, "admin"); if \r~ok then do; lastError="xmit" r~code; return; end
  if .GridQf~xtpOf(c) then do      /* dev22: XTP sessions on UDP; the receiver's route is in the run's route file */
    wire=.nil                              /* dev29: qgraph2 puts the object graph on the wire in binary (QGRAPH2) */
    if c=="qgraph2" then wire=.QueueXtpListener~package~findClass("QueueGraphBinaryCodec")~new(.QueueGraphPayloadCodec~new~typeRegistry)
    tr=.QueueXTPClientTransport~new(.GridQf~serviceOf(c), "admin", wire, .nil, "none")
    ignore=tr~registerEndpoint("GRID."toUnit, .QueueXtpListener~routeName("GRID."toUnit, toPort), value("XTP_ROUTE_FILE",,"ENVIRONMENT"), "grid-peer", "k1", key, 3000, 3)
  end
  else do
    tr=.QueueSocketClientTransport~new("admin")
    ignore=tr~registerEndpoint("GRID."toUnit, "127.0.0.1", toPort, "grid-peer", "k1", key)
  end
  tr=.GridQfTransportTrace~new(tr, unit, toUnit)   /* dev28: an exception in the transport is said, not swallowed */
  fab=.QueueChannelFabric~new("GRID."unit, mgr, tr, "admin")
  r=fab~defineSenderChannel("LINK", "XMIT", "GRID."toUnit, "IN."unit, "admin", "grid-peer", 1, "TEMPORARY", "admin")
  if \r~ok then do; lastError="channel" r~code; return; end
  ignore=fab~startSenderChannel("LINK", "admin")
  r=fab~defineRemoteQueue("REMOTE", "INBOX", "GRID."toUnit, "XMIT", "LINK", "GRID", "TEMPORARY", "admin", "admin")
  if \r~ok then do; lastError="remote" r~code; return; end
  ignore=fab~grantRemotePut("REMOTE", "producer", "admin")
  ready=1
::method send        /* guarded: one active pump on this lane */
  expose fab ready lastError sent pending
  use strict arg msg
  if \ready then return .false
  if var("PENDING") then do
    /* a package a failed pump left in XMIT goes first; a caller resending that same message only pumps */
    ignore=fab~startSenderChannel("LINK", "admin")    /* a failed pump may have left the channel RETRYING */
    if \self~pump then return .false
    same=(pending==msg); drop pending
    if same then return .true
  end
  opts=.table~new; opts["securityDomain"]="GRID"
  r=fab~put("REMOTE", msg, opts, "producer")
  if \r~ok then do; lastError="put" r~code r~detail~makeString~left(80); return .false; end
  pending=msg
  if \self~pump then return .false
  drop pending
  return .true
::method discardPending  /* dev26: the package the sender refused leaves XMIT, so the lane goes on */
  expose mgr fab pending
  r=mgr~get("XMIT", "admin")
  drop pending
  ignore=fab~startSenderChannel("LINK", "admin")
  return r~ok
::method pump private
  expose fab lastError sent
  r=fab~pump("LINK", 1, "admin")
  if \r~ok then do; lastError="pump" r~code r~detail~makeString~left(80); return .false; end
  sent+=1
  return .true

/* dev28: Queue Fabric turns any exception in a transport's deliver into "delivery adapter exception" and drops the
   condition.  This stands in front of the transport and writes the condition to stderr first. */
::class GridQfTransportTrace public
::method init
  expose tr unit toUnit
  use strict arg tr, unit, toUnit
::method deliver
  expose tr unit toUnit
  use strict arg a, b, c, d
  signal on syntax name said
  r=tr~deliver(a, b, c, d)           /* not forward: the trap must still be this method's when it fails */
  return r
said:
  co=condition("O")
  .error~lineout(time("L") "QF TRANSPORT EXCEPTION" unit "to" toUnit":" co["CODE"] co["MESSAGE"]~string~left(200) "at" co["PROGRAM"]~string~reverse~left(40)~reverse "line" co["POSITION"])
  raise propagate
::method unknown
  expose tr
  use arg name, args
  forward to (tr) message (name) arguments (args)

::class GridProxy public
::method module_version class
  return "0.1-dev53"
::method module_lastChanged class
  return "2026-12-18"
::attribute provider get
::attribute sealKey get
::method init
  expose me mu qf muPort view provider sealKey lastBeat inbox viewAt
  use strict arg me, mu, qf, muPort, provider, sealKey
  numeric digits 20; viewAt=time("F")
  view=.directory~new; view["alive"]=.directory~new; view["age"]=.directory~new; view["svc"]=.directory~new
  view["site"]=.directory~new; view["mis"]=.array~new; view["sep"]=.directory~new
  view["site"][me]=qf~site
  lastBeat=0; inbox=.queue~new
  qf~reporter=self                    /* dev26: what the Queue Fabric end says goes to the MU's log */
::method qfNote unguarded            /* dev26 */
  expose me
  use strict arg text
  self~say(me, "", text)
::method say unguarded
  expose me mu qf muPort
  use arg who, zone, text
  m=.directory~new; m["type"]="LOG"; m["who"]=who; m["zone"]=zone; m["text"]=text; m["from"]=me
  if \qf~send(mu, muPort, m) then .error~lineout(time("L") me "LOG to" mu "port" muPort "not accepted:" qf~lastError "|" text~left(80))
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
::method lawful           /* dev20: the label table, as the grid has it (GRID_LABELS) */
  use strict arg label, name
  return .GridLabels~lawful(label, self~zone(name))
::method mis
  expose view
  return view["mis"]
::method ended unguarded   /* dev8: this MI process is ending (its MU is gone); every loop that asks stops */
  expose ended
  if \var("ENDED") then return .false
  return ended
::method endAll unguarded
  expose ended
  ended=.true
::method isAlive
  expose me view
  use strict arg name
  if name==me then return \self~ended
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
  use strict arg service, by=""     /* dev15: the view is this MI's own MU's table already */
  e=view["sep"][service~upper]; if e==.nil then return 0
  return e
::method resolve
  expose view
  use strict arg service, by=""
  n=view["svc"][service~upper]; if n==.nil then return service~upper
  return n
::method incarnation   /* dev16: an MI's incarnation, from the VIEW */
  expose view me
  use strict arg n
  if \view~hasIndex("inc") then return ""
  parse value " "view["inc"]" " with " "(n)"=" i " "
  return i
::method members       /* dev16: the quorum's membership, from the VIEW */
  expose view
  if \view~hasIndex("members") then return ""
  return view["members"]
::method muOf          /* dev15: from the VIEW (MI=MU pairs) */
  expose view mu me
  use strict arg n
  if n==me then return mu
  if \view~hasIndex("mu") then return ""
  parse value " "view["mu"]" " with " "(n)"=" m " "
  return m
::method publish
  expose me mu qf muPort view
  use strict arg service, name, epoch=0, by=""
  k=service~upper
  if epoch>=self~liveEpoch(k) then do; view["svc"][k]=name; view["sep"][k]=epoch; end
  m=.directory~new; m["type"]="PUBLISH"; m["service"]=k; m["name"]=name; m["epoch"]=epoch; m["from"]=me
  ignore=qf~send(mu, muPort, m)
  return 1                 /* dev9: as Grid~publish returns; the MU's table decides, and a refusal is logged there */
::method storageLive   /* dev8: a storage incarnation (name#n) counts while it is the one standing and seen up */
  expose view
  use strict arg key
  parse var key n "#" .
  if view["skeys"]==.nil then return .false
  return wordpos(key, view["skeys"])>0 & self~isAlive(n)
::method storageNodes  /* dev6: the Storage Fabric nodes this MI's MU sees */
  expose view
  s=view["sns"]; if s==.nil then return .array~new
  return s
::method committed     /* dev15: a commit, for the MU's split-brain audit */
  expose me mu qf muPort
  use strict arg part, mi, epoch, seq
  m=.directory~new; m["type"]="COMMITTED"; m["part"]=part; m["epoch"]=epoch; m["seq"]=seq; m["from"]=me
  ignore=qf~send(mu, muPort, m)
::method trip          /* dev6: a trap at this call and phase: the MU fires it (a bulldozer does not wait) */
  expose me mu qf muPort
  use strict arg part, n, phase, who, extra=""
  k=part~upper":"n":"phase~lower
  if wordpos(k, value("GRID_TRAPS",,"ENVIRONMENT"))=0 then return
  m=.directory~new; m["type"]="TRIP"; m["part"]=part; m["n"]=n; m["phase"]=phase; m["from"]=me; m["extra"]=extra
  ignore=qf~send(mu, muPort, m)
  call SysSleep 3            /* if the command takes this MI, it dies here, mid-commit */
::method declare     /* dev21: this MI's platform, to its MU (which registers it, or refuses it) */
  expose me mu qf muPort
  use strict arg name, inc, decl
  m=.directory~new; m["type"]="DECLARE"; m["from"]=me; m["incarnation"]=inc; m["decl"]=decl
  if \qf~send(mu, muPort, m) then .error~lineout(time("L") me "DECLARE to" mu "not accepted:" qf~lastError)
::method platformFailed   /* dev21: this MI's platform check failed: its MU takes it out */
  expose me mu qf muPort
  use strict arg name, inc, n
  m=.directory~new; m["type"]="PLATFORM-FAIL"; m["from"]=me; m["incarnation"]=inc; m["n"]=n
  ignore=qf~send(mu, muPort, m)
::method beat        /* the heartbeat has its own thread (beater), as an MI agent does; a busy MI still beats */
  use strict arg name
::method beater unguarded
  expose me mu qf muPort
  reply
  numeric digits 20
  lastOk=time("T")
  do forever
    m=.directory~new; m["type"]="BEAT"; m["from"]=me
    if qf~send(mu, muPort, m) then lastOk=time("T")
    /* dev8: an MI whose MU has not taken a heartbeat for 30 s ends itself.  A driver that died hard (a segmentation
       fault, SIGKILL) used to leave its MI processes running with nobody to answer. */
    else if time("T")-lastOk>=30 then do
      .error~lineout(time("L") me "MU" mu "has not taken a heartbeat for 30 s: this MI process ends")
      self~endAll
      leave
    end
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
  /* dev53: in the grid log as well; dev22's resend after a promotion failed here unseen on xtp-udp */
  self~say(me, "", "SEND FAILED" m["type"] m["part"] "to" to "via" mu": QF_SEND_FAILED" (qf~lastError)~string~left(160))
  return .false
::method viewAge       /* dev16: seconds since the last VIEW: a process that was stopped (SIGSTOP) wakes with an old one */
  expose viewAt
  numeric digits 20
  return (time("F")-viewAt)/1000000
::method recv        /* VIEW messages update the view here; the MI sees everything else */
  expose me qf view viewAt
  use strict arg name
  do forever
    m=qf~recv; if m==.nil then return .nil
    if m["type"]\=="VIEW" then return m
    numeric digits 20; viewAt=time("F")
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
    if m~hasIndex("mu") then view["mu"]=m["mu"]          /* dev15: MI=MU pairs, for the quorum by MU */
    if m~hasIndex("members") then view["members"]=m["members"]   /* dev16 */
    if m~hasIndex("inc") then view["inc"]=m["inc"]               /* dev16 */
    if m~hasIndex("sns") then view["sns"]=m["sns"]~makeArray(" ")
    if m~hasIndex("skeys") then view["skeys"]=m["skeys"]
  end

::class GridSpawn public
::method module_version class
  return "0.1-dev58"
::method module_lastChanged class
  return "2026-12-18"
::method nsOk class unguarded      /* can this host give a process an empty /bin and /usr/bin? */
  address system "unshare -rm --pid --fork --mount-proc sh -c 'mount -t tmpfs none /usr/bin' >/dev/null 2>&1"
  return rc=0
::method start class unguarded
  use strict arg rexx, script, args, memMb, noShell, logFile, env=""    /* dev58: env "NAME=value ..." for this MI alone */
  /* dev50: script "" means rexx is a whole command (a runner from GRID_MI_RUNNER_NAME): its first word is the
     executable, kept visible as the interpreter is */
  exe=rexx; if script=="" then exe=rexx~word(1)~strip("B", "'")~strip("B", '"')
  hide=""
  if noShell then do d over .array~of("/bin", "/sbin", "/usr/sbin", "/usr/bin")
    if \SysIsFileDirectory(d) | SysIsFileLink(d) then iterate
    if exe~left(length(d)+1)==d"/" then iterate          /* never hide the interpreter (or the runner) itself */
    hide=hide "mount -t tmpfs -o size=1m none" d";"
  end
  if script=="" then inner="ulimit -v" memMb*1024";" hide "exec" rexx args
  else inner="ulimit -v" memMb*1024";" hide "exec" rexx "'"script"'" args
  if env\=="" then inner="export" env";" inner
  /* setsid: the MI is a process group, so KILL, FREEZE and THAW reach all of it.  With noshell the MI also gets
     its own PID namespace and /proc, so NewShell in the MI sees its own processes only, as on a real MI. */
  if noShell then cmd="setsid unshare -rm --pid --fork --mount-proc --kill-child sh -c" quoteSh(inner)
  else cmd="setsid sh -c" quoteSh(inner)
  /* dev8: the MI, and every process between it and the driver (setsid, unshare's parent), starts with only fds 0-2.
     Before this an MI inherited the driver's sockets, the MUs' listening sockets among them: when the driver died, a
     connection to an MU's port was completed by the kernel on an inherited socket that nobody read, and the sender
     waited in recv for ever (seen here, an MI holding two MU listeners).  bash, because dash closes fds 0-9 only. */
  closeFds="for f in /proc/self/fd/*; do n=${f##*/}; case $n in 0|1|2) ;; *) eval ""exec $n>&-"" ;; esac; done;"
  cmd="bash -c" quoteSh(closeFds "exec" cmd)
  pidf=logFile".pid"
  address system "nohup" cmd ">'"logFile"' 2>&1 & echo $! >'"pidf"'"
  pid=linein(pidf); call stream pidf, "c", "close"
  return pid
::routine gridPlain public     /* dev28: every String-subclass value in a message (Directories, Arrays, Tables) made a plain String */
  use strict arg o, depth
  if depth>12 then return o
  if o~isA(.String) then do; if o~class==.String then return o; return ""||o; end
  if o~isA(.Directory) | o~isA(.Table) then do k over o~allIndexes; o[k]=gridPlain(o[k], depth+1); end
  else if o~isA(.Array) then do i=1 to o~size; if o[i]\==.nil then o[i]=gridPlain(o[i], depth+1); end
  return o
::routine removeTree       /* a send's own store: its files, then the folder (one level is all a store has) */
  use strict arg d
  call SysFileTree d"/*", "f.", "FO"
  do i=1 to f.0; call SysFileDelete f.i; end
  call SysFileTree d"/*", "s.", "DO"
  do i=1 to s.0; call removeTree s.i; end
  call SysRmDir d
::routine quoteSh
  use strict arg s
  return "'"s~changestr("'", "'\''")"'"
