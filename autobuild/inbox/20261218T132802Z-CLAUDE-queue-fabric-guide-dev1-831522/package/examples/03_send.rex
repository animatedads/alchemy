/* 03_send.rex PORT COUNT -- an ooRexx queue manager QM.OUT that sends COUNT messages to QM.IN's INBOX over TCP:
   the channel set-up of 02_two_managers.rex with the socket client transport in place of the in-process one.
   The shared key comes from QF_KEY.  The receiver is 03_inbox.rex (ooRexx) or Inbox.nrx (NetRexx).
   Architecture: Tom Dyer.  Queue Fabric: ChatGPT.  This example: Claude (Opus 5.5), 18 Dec 2026. */
parse arg port count .
key = value("QF_KEY",, "ENVIRONMENT")
say "QM.OUT (ooRexx) crypto:" fastCrypto()
qm = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin")
call must qm~createQueue("XMIT", "TEMPORARY", "DEMO", 64, "admin"), "create XMIT"
tr = .QueueSocketClientTransport~new("admin")
ignore = tr~registerEndpoint("QM.IN", "127.0.0.1", port, "demo", "k1", key)   /* QM.IN is here (returns the endpoint) */
fab = .QueueChannelFabric~new("QM.OUT", qm, tr, "admin")
call must fab~defineSenderChannel("TO.IN", "XMIT", "QM.IN", "TO.IN", "admin", "demo", 1, "TEMPORARY", "admin"), "sender channel"
call must fab~startSenderChannel("TO.IN", "admin"), "start it"
call must fab~defineRemoteQueue("IN.INBOX", "INBOX", "QM.IN", "XMIT", "TO.IN", "DEMO", "TEMPORARY", "admin", "admin"), "remote queue"
call must fab~grantRemotePut("IN.INBOX", "producer", "admin"), "let producer put to it"
do i = 1 to count
  msg = .directory~new; msg["greeting"] = "hello"; msg["n"] = i; msg["from"] = "ooRexx"
  opts = .table~new; opts["securityDomain"] = "DEMO"
  call must fab~put("IN.INBOX", msg, opts, "producer"), "put" i
  r = fab~pump("TO.IN", 1, "admin")                      /* one connection: deliver, wait for QM.IN's receipt */
  if r~ok then say "QM.OUT (ooRexx) sent" i
  else say "QM.OUT (ooRexx) send" i "refused:" r~code r~detail~makeString~left(100)
end
exit 0

/* the OpenSSL provider through the Foreign Runtime, as the grid installs it; without it ooRexx's crypto is pure
   Rexx: the same bytes, but about ten seconds a connection instead of a fraction of one */
fastCrypto: procedure
  broker = .RuntimeImplementationBroker~new
  signal on syntax name pure
  ignore = .CryptoForeignRuntimeInstaller~install(, broker)
  ignore = .CryptoHash~hashString("probe", "SHA512")
  if broker~lastEvidence == .nil then return "pure ooRexx"
  return broker~lastEvidence~providerId
pure:
  return "pure ooRexx (no Foreign Runtime)"

must: procedure
  use arg result, what
  if \result~ok then do; say "FAILED:" what result~code result~detail; exit 1; end
  return
::requires "ObjectQueueChannels.cls"
::requires "ObjectQueueSocketTransport.cls"
::requires "crypto.cls"
::requires "CryptoForeignRuntimeProvider.cls"
::requires "RuntimeImplementationReference.cls"
