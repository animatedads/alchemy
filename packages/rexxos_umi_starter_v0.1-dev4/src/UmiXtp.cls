/* UmiXtp.cls -- the starter's records to another node over XTP.
 * rexxos_umi_starter v0.1-dev4.  Architecture: Tom Dyer (25 Dec 2026: "Why do we need a TCP, we can use Xtp").
 * Queue Fabric: ChatGPT.  xtpd and XTP sessions: Claude (Opus 5.5), used and not changed.  This file: Claude (Opus 5.6), 25 Dec 2026.
 *
 * The starter has no port, no route and no key for this.  xtpd, the one XTP daemon of a node, has them:
 *   the asking node   UmiXtpdOpener asks its own xtpd: OPEN umi.run.ed209m ed209a, and gets a connected descriptor
 *   the other node    its xtpd admits the session (peer, service, service key), runs bin/umi-xtp-hook.rex ed209m, and that hands
 *                     the descriptor to the starter (UmiXtpDoor) and ends.  No program stays between xtpd and the starter
 * Each asking node has a service of its own, so the service's key shows which node asks.
 *
 * UmiXtpLink does what CmWire does for a link inside a node (open, post, stop; sink~arrived, sink~notSent), over one session that
 * stays open and carries both directions.  Queue Fabric's channels, envelopes and receipts are the same.  On the session:
 *   8 hex digits: how many bytes follow   1 kind (H hello, D an envelope, R its receipt)   16 number   the rest
 * A session that ends is opened again by the asking node with its next record.  An envelope that was sent twice for that reason is
 * taken once: the receiving manager outlives its sessions.
 */
::class UmiXtpLink public
::constant PROTOCOL "umi.xtp/1"
::constant DOMAIN "PLUGIN"
::constant RENEW 4000
::constant TRY_SECONDS 8              /* how long a record waits for the other node to be there */
::constant RESULT_SECONDS 10          /* for a receipt after its record is written; then the session is taken for dead (XTP itself needs 30 s) */
::constant MOST_BYTES 25165824
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-25"
::attribute lastError get unguarded
::attribute sessions get unguarded
::method init
  expose me peer opener sink outbox bell stopping lastError session sessions results codec wlock number up
  use strict arg me, peer, opener, sink      /* opener .nil: the other node opens, adopt is told */
  outbox=.queue~new; bell=.EventSemaphore~new; stopping=.false; lastError=""; session=.nil; sessions=0
  results=.directory~new; wlock=.MutexSemaphore~new; number=0; up=.true
  codec=.QueueGraphPayloadCodec~new
  ignore=codec~typeRegistry~register(.QueueTransmissionEnvelope~PERSISTENT_TYPE, .QueueTransmissionEnvelopeFactory~new)
::method open
  self~freshReceiver; self~start("sends")
  return .true
::method post
  expose outbox stopping bell
  use strict arg object
  if stopping then return .false
  outbox~queue(object); bell~post
  return .true
::method next private
  expose outbox bell
  if outbox~items>0 then return outbox~pull
  bell~reset
  return .nil
::method stop unguarded
  expose stopping bell session
  stopping=.true; bell~post
  self~lost(session, "closed here")
/* ---- the session */
::method adopt unguarded                   /* the other node has opened a (new) session */
  expose session sessions stopping
  use strict arg s
  if stopping then do; s~close; return; end
  old=session; self~lost(old, "the other node opened another")
  self~take(s)
::method take private unguarded
  expose session sessions
  use strict arg s
  s~setNonBlocking(.true)
  session=s; sessions+=1
  self~start("reads", s)
::method lost unguarded                    /* once for each session, whoever sees it first */
  expose session results lastError
  use strict arg s, why
  if s==.nil then return
  guard on
  if session\==s then return
  session=.nil; lastError=why; waiting=results; results=.directory~new
  guard off
  do k over waiting~allIndexes; waiting[k]["bell"]~post; end
  s~shutdown                               /* wakes the reading activity, which closes it */
::method there private unguarded           /* a session, opened now if this is the side that opens */
  expose session opener me lastError stopping
  if session\==.nil then return session
  if opener==.nil | stopping then return .nil
  s=opener~stream
  if s==.nil then do; lastError=opener~lastError; return .nil; end
  self~take(s)
  if \self~frame(s, "H", 0, self~PROTOCOL me) then return .nil
  return session
::method frame private unguarded           /* one frame, whole; .false when the session is gone */
  expose wlock stopping session
  use strict arg s, kind, n, body
  b=(body~length+17)~d2x(8)kind || n~d2x(16)body
  wlock~acquire; fine=.true; at=1; idle=0; wait=.array~of(.UnixPollWatch~write(s))
  signal on syntax name broken
  do while at<=b~length
    if session\==s then do; fine=.false; leave; end
    r=.UnixPoll~wait(wait, 500)
    if r==.nil then do; fine=.false; leave; end
    if r~items=0 then iterate              /* the other end reads slowly; XTP itself ends a session that is dead */
    sent=s~send(b~substr(at, min(65536, b~length-at+1)))
    if sent>0 then do; at+=sent; idle=0; end
    else do; idle+=1; if idle>5 then do; fine=.false; leave; end; end
  end
  signal done
broken:
  fine=.false
done:
  wlock~release
  if \fine then self~lost(s, "the session ended while it was written")
  return fine
::method reads unguarded
  expose session stopping
  use strict arg s
  signal on syntax name broken
  have=.mutableBuffer~new(, 1048576); need=8; watch=.array~of(.UnixPollWatch~read(s)); why="the session ended"
  do while session==s
    r=.UnixPoll~wait(watch, 1000); if r==.nil then leave
    if r~items=0 then iterate
    m=s~recvMessage(65536, 0); if m==.nil then leave
    if m~data=="" then leave
    have~append(m~data)
    do while have~length>=need
      if need=8 then do
        h=have~substr(1, 8); if h~verify("0123456789ABCDEF")>0 then do; why="not a frame"; leave; end
        n=h~x2d; if n<17 | n>self~MOST_BYTES then do; why="a frame of" n "bytes"; leave; end
        need=8+n; iterate
      end
      f=have~substr(9, need-8); have~delete(1, need); need=8
      if \self~framed(s, f) then do; why="a frame that has no place here"; leave; end
    end
    if why\=="the session ended" then leave
  end
  signal over
broken:
  why="reading:" condition("O")~message~string~left(120)
over:
  self~lost(s, why)
  signal on syntax name gone
  s~close
gone:
  return
::method framed private unguarded
  expose results fab me codec
  use strict arg s, f
  kind=f~left(1); n=f~substr(2, 16); body=f~substr(18)
  if n~verify("0123456789ABCDEF")>0 then return .false
  select case kind
    when "H" then return body~word(1)==self~PROTOCOL
    when "R" then do
      w=results[n]; if w==.nil then return .true     /* nobody waits for it any more */
      w["row"]=.QueueRecordCodec~decode(body); w["bell"]~post
      return .true
    end
    when "D" then do; self~taken(s, n, body); return .true; end
    otherwise return .false
  end
/* ---- in: envelopes to the sink, receipts back */
::method freshReceiver private unguarded
  expose me peer qmIn fabIn
  policy=.QueueMiRetentionPolicy~new("STANDALONE", 16, 65536, self~RENEW+1000, 512)
  qmIn=.ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin", .nil, .nil, "STRICT", .nil, policy)
  self~must(qmIn~createQueue("INBOX", "TEMPORARY", self~DOMAIN, 256, "admin"))
  self~must(qmIn~grant("INBOX", "link", .QueueAccess~PUT, "admin"))
  fabIn=.QueueChannelFabric~new(me, qmIn, .QueueInProcessTransport~new, "admin")
  self~must(fabIn~defineReceiverChannel("TO."me, peer, "link", "TEMPORARY", "admin"))
  self~must(fabIn~startReceiverChannel("TO."me, "admin"))
::method taken private unguarded           /* only the reading activity of the one session comes here */
  expose me sink codec qmIn fabIn
  use strict arg s, n, body
  signal on syntax name odd
  r=fabIn~receiveEnvelope(codec~decode(body), "TO."me, "link")
  signal answer
odd:
  signal off syntax
  r=.QueueOperationResult~failure("ENVELOPE_DECODE_FAILED")
answer:
  ok="0"; id=""; pk=""; qn=""; at=""; sm=""; dup="0"; c=r~value
  if r~ok & c\==.nil then do; ok="1"; id=c~transferId; pk=c~packageId; qn=c~queueName; at=c~acceptedAt; sm=c~sourceManager; if c~duplicate then dup="1"; end
  ignore=self~frame(s, "R", n~x2d, .QueueRecordCodec~encode("RESULT", .array~of(ok, r~code, r~detail, id, pk, qn, at, sm, dup)))
  do forever
    g=qmIn~get("INBOX", "admin"); if \g~ok then leave
    sink~arrived(g~value~payload)
  end
  if qmIn~transferReceiptCount>=self~RENEW then self~freshReceiver
/* ---- out: Queue Fabric's sender channel, with this object as its transport */
::method deliver unguarded
  expose results number codec lastError
  use strict arg remoteManager, remoteChannel, envelope, principal
  s=self~there
  if s==.nil then return .QueueOperationResult~failure("REMOTE_MANAGER_UNAVAILABLE", lastError)
  number+=1; n=number~d2x(16); w=.directory~new; w["bell"]=.EventSemaphore~new; w["row"]=.nil; results[n]=w
  if self~frame(s, "D", number, codec~encode(envelope)) then ignore=w["bell"]~wait(self~RESULT_SECONDS)
  results~remove(n); r=w["row"]
  if r==.nil then do; self~lost(s, "no receipt"); return .QueueOperationResult~failure("TRANSPORT_FAILURE", "no receipt:" lastError); end
  if r~items\=10 | r[1]\=="RESULT" then return .QueueOperationResult~failure("TRANSPORT_PROTOCOL_ERROR", "RESULT_INVALID")
  if r[2]\=="1" then return .QueueOperationResult~failure(r[3], r[4])
  if r[5]\==envelope~transferId | r[7]~translate\==envelope~destinationQueue~translate | r[9]\==envelope~sourceManager then
    return .QueueOperationResult~failure("TRANSPORT_PROTOCOL_ERROR", "RESULT_RECEIPT_MISMATCH")
  return .QueueOperationResult~success(.QueueTransferReceipt~new(r[5], r[6], r[7], r[8], r[9], r[10]=="1"))
::method sends unguarded
  expose me peer sink stopping bell up
  policy=.QueueMiRetentionPolicy~new("STANDALONE", 16, 65536, 0, 1)
  qm=.ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin", .nil, .nil, "STRICT", .nil, policy)
  self~must(qm~createQueue("XMIT", "TEMPORARY", self~DOMAIN, 16, "admin"))
  fab=.QueueChannelFabric~new(me, qm, self, "admin"); chan="TO."peer
  self~must(fab~defineSenderChannel(chan, "XMIT", peer, chan, "admin", "link", 0, "TEMPORARY", "admin"))
  self~must(fab~startSenderChannel(chan, "admin"))
  self~must(fab~defineRemoteQueue("PEER", "INBOX", peer, "XMIT", chan, self~DOMAIN, "TEMPORARY", "admin", "admin"))
  opts=.table~new; opts["securityDomain"]=self~DOMAIN
  do while \stopping
    o=self~next
    if o==.nil then do; ignore=bell~wait(.5); iterate; end
    why=self~carry(fab, qm, chan, opts, o); up=(why=="")
    if \up then sink~notSent(o, "DOWN")
  end
::method carry private unguarded           /* one record to the other node: "" or why not */
  expose stopping up lastError
  use strict arg fab, qm, chan, opts, o
  signal on syntax name failed
  r=fab~put("PEER", o, opts, "admin"); if \r~ok then return r~code r~detail~string~left(120)
  t0=.DateTime~new
  do tries=1
    r=fab~pump(chan, 1, "admin"); if r~ok then do; lastError=""; return ""; end
    if stopping | \up then leave
    if tries>1 & (.DateTime~new-t0)~totalSeconds>self~TRY_SECONDS then leave      /* a new session is always tried once */
    call SysSleep .25
  end
  why=r~code r~detail~string~left(120)
  do until \r~ok; r=qm~get("XMIT", "admin"); end      /* not tried again later: the caller has been told */
  lastError=why
  return why
failed:
  lastError="sending:" condition("O")~message~string~left(120)
  return lastError
::method must private unguarded
  use strict arg r
  if \r~ok then raise syntax 93.900 array("the XTP link cannot be set up:" r~code r~detail)

/* asks this node's xtpd for a session: a connected UnixSocket, or .nil and lastError */
::class UmiXtpdOpener public
::attribute lastError get unguarded
::method init
  expose path service peer lastError
  use strict arg path, service, peer
  lastError=""
::method stream unguarded
  expose path service peer lastError
  signal on syntax name failed
  c=.UnixSocket~new("SOCK_STREAM")
  if c~connect(.UnixAddress~pathname(path))\=0 then do; lastError="this node's xtpd is not there:" path; c~close; return .nil; end
  c~sendAll("OPEN" service peer"0a"x)
  r=.UnixPoll~wait(.array~of(.UnixPollWatch~read(c)), 10000)       /* xtpd gives the other node 5 seconds */
  if r==.nil | r~items=0 then do; lastError="xtpd did not answer"; c~close; return .nil; end
  m=c~recvMessage(512, 1); c~close
  if m==.nil then do; lastError="xtpd ended without an answer"; return .nil; end
  if m~descriptors~items=0 then do; lastError="xtpd:" m~data~makeArray("0a"x)~firstItem; return .nil; end
  return .UnixSocket~fromHandle(m~descriptors[1]~transferHandle)
failed:
  lastError="asking xtpd:" condition("O")~message~string~left(120)
  return .nil

/* where xtpd's hook hands over the sessions that other nodes have opened; only root and this program's own user are heard */
::class UmiXtpDoor public
::method init
  expose path links log stopping sock
  use strict arg path, log=.nil
  links=.directory~new; stopping=.false; sock=.nil
::method add
  expose links
  use strict arg node, link
  links[node]=link
::method open
  expose path sock
  ignore=.UnixSocket~unlinkSocketPath(path)
  sock=.UnixSocket~new("SOCK_STREAM")
  if sock~bind(.UnixAddress~pathname(path))\=0 then raise syntax 93.900 array("cannot open" path":" sock~errorText)
  ignore=.UnixSocket~chmodSocketPath(path, "0600"); sock~listen(8)
  self~start("loop")
::method close unguarded
  expose stopping
  stopping=.true
::method loop unguarded
  expose stopping sock path
  w=.array~of(.UnixPollWatch~read(sock))
  do while \stopping
    r=.UnixPoll~wait(w, 500); if r==.nil then leave
    if r~items=0 then iterate
    c=sock~accept; if c\==.nil then self~hear(c)
  end
  sock~close; ignore=.UnixSocket~unlinkSocketPath(path)
::method hear private unguarded
  expose links log
  use strict arg c
  signal on syntax name failed
  who=c~peerCredentials; ok=.false; node=""
  if who\==.nil then if who["UID"]=0 | who["UID"]=SysGetuid() then do
    d=.nil; t=""                           /* one byte with the descriptor, then the name of the node and a line end */
    do 100 while t~pos("0a"x)=0
      r=.UnixPoll~wait(.array~of(.UnixPollWatch~read(c)), 2000); if r==.nil then leave
      if r~items=0 then leave
      m=c~recvMessage(200, 1); if m==.nil then leave
      if m~data=="" then leave
      if m~descriptors~items=1 then d=m~descriptors[1]
      t=t||m~data
    end
    parse var t word node "0a"x .
    if word=="S" & d\==.nil & links[node]\==.nil then do; links[node]~adopt(.UnixSocket~fromHandle(d~transferHandle)); ok=.true; end
    else if d\==.nil then d~close
  end
  if ok then c~sendAll("K"); else c~sendAll("NOT EXPECTED"||"0a"x)
  if log\==.nil then if ok then log~note("XTP session from node" node); else log~note("a session was refused:" node~left(40))
  c~close
  return
failed:
  if log\==.nil then log~note("a session was refused:" condition("O")~message~string~left(120))

::requires "unixsocket.cls"
::requires "ObjectQueueChannels.cls"
::requires "rxunixsys" library
