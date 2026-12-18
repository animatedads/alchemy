/* 03_inbox.rex DIR COUNT -- an ooRexx queue manager QM.IN that takes messages over TCP (Queue Fabric's socket
   transport, queue.transport/2: authenticated with a shared key, sealed with ChaCha20 and HMAC-SHA-512).
   It listens on 127.0.0.1 on a free port, writes the port to DIR/inbox.port, serves COUNT connections, then prints
   what reached its INBOX.  The shared key (64 hex digits) comes from the environment, QF_KEY, never the command
   line.  The sender is 03_send.rex (ooRexx) or Send.nrx (NetRexx); both are manager QM.OUT, channel TO.IN.
   Architecture: Tom Dyer.  Queue Fabric: ChatGPT.  This example: Claude (Opus 5.5), 18 Dec 2026. */
parse arg dir count .
key = value("QF_KEY",, "ENVIRONMENT")
say "QM.IN (ooRexx) crypto:" fastCrypto()
qm = .ObjectQueueManager~new("", .QueueGraphPayloadCodec~new, "admin")
call must qm~createQueue("INBOX", "TEMPORARY", "DEMO", 100, "admin"), "create INBOX"
call must qm~grant("INBOX", "demo", .QueueAccess~PUT, "admin"), "the channel's principal may put"
fab = .QueueChannelFabric~new("QM.IN", qm, .QueueInProcessTransport~new, "admin")
call must fab~defineReceiverChannel("TO.IN", "QM.OUT", "demo", "TEMPORARY", "admin"), "receiver channel TO.IN"
call must fab~startReceiverChannel("TO.IN", "admin"), "start it"
lis = .QueueSocketListener~new("QM.IN", "127.0.0.1", 0, fab)          /* port 0: any free port */
ignore = lis~trustPeer("QM.OUT", "demo", "k1", key, .array~of("127.0.0.1"))
if \lis~start then do; say "listener did not start:" lis~lastError; exit 1; end
call charout dir"/inbox.port.tmp", lis~port; call charout dir"/inbox.port.tmp"
call SysFileMove dir"/inbox.port.tmp", dir"/inbox.port"
say "QM.IN (ooRexx) listening on 127.0.0.1:"lis~port
do count
  r = lis~serveOne
  if r~ok then say "served:" r~detail
  else say "refused:" r~code r~detail
end
ignore = lis~stop
do forever
  r = qm~get("INBOX", "admin")
  if \r~ok then leave
  p = r~value~payload
  say "QM.IN got:" p["greeting"]", n="p["n"]", from" p["from"]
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
