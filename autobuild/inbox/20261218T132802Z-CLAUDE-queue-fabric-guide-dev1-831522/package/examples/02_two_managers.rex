/* 02_two_managers.rex -- two queue managers joined by a channel, in one process.
   A put to a "remote queue" on QM.A lands in QM.A's transmission queue (XMIT); pumping the sender channel moves it
   to QM.B's INBOX, and QM.B gives back a receipt.  The transport here is in-process; examples 03 and 04 use the
   same channel calls over TCP.
   Architecture: Tom Dyer.  Queue Fabric: ChatGPT.  This example: Claude (Opus 5.5), 18 Dec 2026. */
wire = .QueueInProcessTransport~new
qa = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin")
qb = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin")
call must qa~createQueue("XMIT", "TEMPORARY", "DEMO", 20, "admin"), "QM.A: create XMIT"
call must qb~createQueue("INBOX", "TEMPORARY", "DEMO", 20, "admin"), "QM.B: create INBOX"
call must qb~grant("INBOX", "demo", .QueueAccess~PUT, "admin"), "QM.B: the channel's principal may put"

fa = .QueueChannelFabric~new("QM.A", qa, wire, "admin")
fb = .QueueChannelFabric~new("QM.B", qb, wire, "admin")
ignore = wire~registerEndpoint("QM.B", fb)          /* the wire knows QM.B (returns .true, not a result) */
/* sender channel A.TO.B: from XMIT to QM.B's receiver channel A.TO.B, as principal demo */
call must fa~defineSenderChannel("A.TO.B", "XMIT", "QM.B", "A.TO.B", "admin", "demo", 0, "TEMPORARY", "admin"), "sender channel"
call must fb~defineReceiverChannel("A.TO.B", "QM.A", "demo", "TEMPORARY", "admin"), "receiver channel"
call must fa~startSenderChannel("A.TO.B", "admin"), "start sender"
call must fb~startReceiverChannel("A.TO.B", "admin"), "start receiver"
/* B.INBOX on QM.A stands for INBOX on QM.B */
call must fa~defineRemoteQueue("B.INBOX", "INBOX", "QM.B", "XMIT", "A.TO.B", "DEMO", "TEMPORARY", "admin", "admin"), "remote queue"
call must fa~grantRemotePut("B.INBOX", "producer", "admin"), "let producer put to it"

msg = .directory~new; msg["greeting"] = "hello from QM.A"; msg["n"] = 1
opts = .table~new; opts["securityDomain"] = "DEMO"
call must fa~put("B.INBOX", msg, opts, "producer"), "put to B.INBOX"
say "XMIT on QM.A holds" qa~depth("XMIT", "admin")~value["ready"]
call must fa~pump("A.TO.B", 0, "admin"), "pump the channel"
say "XMIT on QM.A holds" qa~depth("XMIT", "admin")~value["ready"]", INBOX on QM.B holds" qb~depth("INBOX", "admin")~value["ready"]
r = qb~get("INBOX", "admin")
call must r, "QM.B: get"
say "QM.B got:" r~value~payload["greeting"]", n="r~value~payload["n"]"; receipts on QM.B:" qb~transferReceiptCount
exit 0

must: procedure
  use arg result, what
  if \result~ok then do; say "FAILED:" what result~code result~detail; exit 1; end
  return
::requires "ObjectQueueChannels.cls"
