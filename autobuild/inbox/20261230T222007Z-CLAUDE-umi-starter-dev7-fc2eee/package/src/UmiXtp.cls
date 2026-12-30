/* UmiXtp.cls -- the starter's records over XTP: from an MI to the starter of its management unit (dev5), and from node to node (dev4).
 * rexxos_umi_starter v0.1-dev5.  Architecture: Tom Dyer (25 Dec 2026: "Why do we need a TCP, we can use Xtp").
 * Queue Fabric: ChatGPT.  xtpd and XTP sessions: Claude (Opus 5.5), This file: Claude (Opus 5.6), 25 and 26 Dec 2026.
 *
 * The starter has no port, no route and no key for this.  xtpd, the one XTP daemon of a node, has them:
 *   the asking node   UmiXtpdOpener asks its own xtpd: OPEN umi.run.ed209m ed209a, and gets a connected descriptor
 *   the other node    its xtpd admits the session (peer, service, service key), runs bin/umi-xtp-hook.rex ed209m, and that hands
 *                     the descriptor to the starter (UmiXtpDoor) and ends.  No program stays between xtpd and the starter
 * Each asking node has a service of its own, so the service's key shows which node asks.  An MI is the same: service umi.run.mi-bench.
 *   the asking MI     has no xtpd.  UmiWireOpener (UmiXtpMi.cls) opens the session itself, at level 2, on the MI's service NIC: the wire
 *                     that ends at the management unit.  There the session goes the way above
 *
 * A session is an object with read(ms): bytes, "" when none came in time, .nil when it has ended; write(bytes, ms): how many were
 * taken, or -1; end: both directions, from any activity; close: by the reading activity, last.
 *
 * UmiXtpLink does what CmWire does for a link inside a node (open, post, stop; sink~arrived, sink~notSent), over one session that
 * stays open and carries both directions.  Queue Fabric's channels, envelopes and receipts are the same.  On the session:
 *   8 hex digits: how many bytes follow   1 kind (H hello, B a record, D an envelope, R its receipt)   16 number   the rest
 * dev7: a record of more than 4096 bytes goes as it is, in a frame B with the number of the envelope that follows it; the envelope
 * says only how long it is.  (Inside an envelope every byte is written as 16: 1.3 s for 1 MiB.)  Hello umi.xtp/2 says that a side
 * does this; to a side that said umi.xtp/1 everything goes in envelopes as before.
 * A session that ends is opened again by the asking node with its next record.  An envelope that was sent twice for that reason is
 * taken once: the receiving manager outlives its sessions.
 */
::class UmiXtpLink public
::constant PROTOCOL "umi.xtp/2"
::constant EARLIER "umi.xtp/1"
::constant PLAIN 4096                 /* up to here a record travels inside its envelope */
::constant STUB "umi.xtp raw"
::constant DOMAIN "PLUGIN"
::constant RENEW 4000
::constant TRY_SECONDS 8              /* how long a record waits for the other node to be there */
::constant RESULT_SECONDS 10          /* for a receipt after its record is written; then the session is taken for dead (XTP itself needs 30 s) */
::constant MOST_BYTES 25165824
::method module_version class
  return "0.1-dev7"
::method module_lastChanged class
  return "2026-12-30"
::attribute lastError get unguarded
::attribute sessions get unguarded
::method init
  expose me peer opener sink outbox bell stopping lastError session sessions results codec wlock number up raw rawIn both
  use strict arg me, peer, opener, sink      /* opener .nil: the other node opens, adopt is told */
  outbox=.queue~new; bell=.EventSemaphore~new; stopping=.false; lastError=""; session=.nil; sessions=0
  results=.directory~new; wlock=.MutexSemaphore~new; number=0; up=.true; raw=""; rawIn=.nil; both=.true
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
  expose session sessions rawIn
  use strict arg s
  session=s; sessions+=1; rawIn=.nil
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
  s~end                                    /* wakes the reading activity, which closes it */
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
  wlock~acquire; fine=.true; at=1
  signal on syntax name broken
  do while at<=b~length
    if session\==s then do; fine=.false; leave; end
    sent=s~write(b~substr(at, min(65536, b~length-at+1)), 500)
    if sent<0 then do; fine=.false; leave; end
    at+=sent                               /* 0: the other end reads slowly; XTP itself ends a session that is dead */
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
  have=.mutableBuffer~new(, 1048576); need=8; why="the session ended"
  do while session==s
    m=s~read(1000); if m==.nil then leave
    if m=="" then iterate
    have~append(m)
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
  expose results fab me codec rawIn both
  use strict arg s, f
  kind=f~left(1); n=f~substr(2, 16); body=f~substr(18)
  if n~verify("0123456789ABCDEF")>0 then return .false
  select case kind
    when "H" then do; both=(body~word(1)==self~PROTOCOL); return both | body~word(1)==self~EARLIER; end
    when "B" then do; rawIn=.array~of(n, body); return .true; end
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
  expose me sink codec qmIn fabIn rawIn
  use strict arg s, n, body
  signal on syntax name odd
  have=rawIn; rawIn=.nil; e=codec~decode(body)
  if have\==.nil then if have[1]\==n | e~payload\==self~STUB have[2]~length then raise syntax 93.900 array("the record is not the envelope's")
  if have==.nil then if e~payload~isA(.string) then if e~payload~left(self~STUB~length+1)==self~STUB" " then raise syntax 93.900 array("an envelope without its record")
  r=fabIn~receiveEnvelope(e, "TO."me, "link")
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
    if have==.nil then sink~arrived(g~value~payload); else sink~arrived(have[2])
  end
  if qmIn~transferReceiptCount>=self~RENEW then self~freshReceiver
/* ---- out: Queue Fabric's sender channel, with this object as its transport */
::method deliver unguarded
  expose results number codec lastError raw
  use strict arg remoteManager, remoteChannel, envelope, principal
  s=self~there
  if s==.nil then return .QueueOperationResult~failure("REMOTE_MANAGER_UNAVAILABLE", lastError)
  number+=1; n=number~d2x(16); w=.directory~new; w["bell"]=.EventSemaphore~new; w["row"]=.nil; results[n]=w
  fine=.true; if raw\=="" then fine=self~frame(s, "B", number, raw)
  if fine then fine=self~frame(s, "D", number, codec~encode(envelope))
  if fine then ignore=w["bell"]~wait(self~RESULT_SECONDS)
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
  expose stopping up lastError raw both
  use strict arg fab, qm, chan, opts, o
  signal on syntax name failed
  raw=""; say=o
  if both then if o~isA(.string) then if o~length>self~PLAIN then do; raw=o; say=self~STUB o~length; end
  r=fab~put("PEER", say, opts, "admin"); if \r~ok then return r~code r~detail~string~left(120)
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

::requires "ObjectQueueChannels.cls"
