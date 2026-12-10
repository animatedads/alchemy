#!/usr/bin/env rexx
/* transport_probe.rex - can Queue Fabric's encrypted socket transport carry
 * work between two brokers on THIS machine, with THIS ooRexx build?
 *
 * Run by "estate.rex check" under the verified namespace, with an external
 * time limit. It answers two lines:
 *   ONEWAY OK | ONEWAY FAIL <code>   one delivery A -> B over queue.transport/2
 *   TWOWAY OK | TWOWAY FAIL <code>   A -> B and B -> A pumped at the same time
 * A TWOWAY that never answers is a deadlock; the caller's time limit says so.
 *
 * Both brokers are in this process, on 127.0.0.1, ephemeral ports, a fresh
 * random key that is never written anywhere. Nothing is kept.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
parse arg libDir .
signal on syntax name broken
if libDir = "" then raise syntax 88.900 array("explicit native provider directory required")
ignore = .CryptoForeignRuntimeInstaller~install(libDir || "/openssl_direct.bridge.json", .nil, 1000, "foreign.openssl.crypto", libDir || "/openssl_compat.bridge.json")
v = .SHA256~new("abc")~digest
if v \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then raise syntax 88.900 array("SHA256 vector")
e = .RuntimeImplementationSwitch~broker~lastEvidence
if e~providerId \== "foreign.openssl.crypto" | e~outcomeCode \== "COMPLETED" then raise syntax 88.900 array("SHA256 native evidence")
v = .SipHash128~new("vector","000102030405060708090a0b0c0d0e0f")~mac("")
if v \== "a3817f04ba25a8e66df67214c7550293" then raise syntax 88.900 array("SipHash vector")
e = .RuntimeImplementationSwitch~broker~lastEvidence
if e~providerId \== "foreign.openssl.crypto" | e~outcomeCode \== "COMPLETED" then raise syntax 88.900 array("SipHash native evidence")
say "NATIVE CRYPTO PROVIDER OK"
/* a throwaway key for this probe only: never stored, never logged */
key = ""
do 32
  key = key || random(0, 255)~d2x(2)
end
a = .ProbeBroker~new("QM.PROBE.A", "A")
b = .ProbeBroker~new("QM.PROBE.B", "B")
/* both listeners trust their peer and start before either side links out,
   because a listener with an empty allowlist refuses to start */
a~trust(b, key)
b~trust(a, key)
a~linkOut(b, key)
b~linkOut(a, key)

/* one way: A puts for B, A's channel pumps, B's listener accepts */
b~serve(1)
ok = a~send("one way")
b~waitServed
if ok \== "" then do
  say "ONEWAY FAIL" ok
  exit 1
end
else if b~depth \= 1 then do
  say "ONEWAY FAIL NOT_RECEIVED"
  exit 1
end
else say "ONEWAY OK"

/* two ways at once: each pumps while the other's listener receives */
a~serve(1)
b~serve(1)
pa = .Message~new(a, "send", "I", "A to B")
pb = .Message~new(b, "send", "I", "B to A")
pa~start
pb~start
ra = pa~result
rb = pb~result
a~waitServed
b~waitServed
if ra \== "" | rb \== "" then do
  say "TWOWAY FAIL" ra rb
  exit 1
end
if a~depth \= 1 | b~depth \= 2 then do
  say "TWOWAY FAIL WRONG_DEPTH"
  exit 1
end
say "TWOWAY OK"
exit 0

broken:
  co = condition("O")
  say "ONEWAY FAIL PROBE_ERROR" co["MESSAGE"]
  exit 1

::class ProbeBroker
::attribute name
::attribute manager
::attribute channels
::attribute listener

::method init
  expose name tag manager channels listener transport
  use strict arg name, tag
  codec = .QueueGraphPayloadCodec~new
  manager = .ObjectQueueManager~new("", codec, "admin")
  do q over .array~of("XMIT", "INBOX")
    r = manager~createQueue(q, "TEMPORARY", "PROBE", 10, "admin")
    if \r~ok then raise syntax 88.900 array("create" q r~code)
  end
  transport = .QueueSocketClientTransport~new("admin", codec)
  channels = .QueueChannelFabric~new(name, manager, transport, "admin")
  listener = .QueueSocketListener~new(name, "127.0.0.1", 0, channels, codec)

::method trust
  expose name manager listener
  use strict arg other, key
  ignore = manager~grant("INBOX", "wire." || other~name, .QueueAccess~PUT, "admin")
  ignore = listener~trustPeer(other~name, "wire." || other~name, "probe", key, .array~of("127.0.0.1"))
  if \listener~start then raise syntax 88.900 array("listener" name listener~lastError)

::method linkOut
  expose name manager channels transport outName
  use strict arg other, key
  ignore = transport~registerEndpoint(other~name, "127.0.0.1", other~listener~port, "wire." || name, "probe", key, 3000)
  out = name || ".TO." || other~name
  outName = out
  r = channels~defineSenderChannel(out, "XMIT", other~name, out, "admin", "wire." || name, 0, "TEMPORARY", "admin")
  if \r~ok then raise syntax 88.900 array("sender" out r~code)
  ignore = channels~startSenderChannel(out, "admin")
  r = channels~defineRemoteQueue("REMOTE.INBOX", "INBOX", other~name, "XMIT", out, "PROBE", "TEMPORARY", "admin", "admin")
  if \r~ok then raise syntax 88.900 array("remote queue" r~code)
  self~defineReceiverFrom(other)

::method defineReceiverFrom
  expose name channels
  use strict arg other
  in = other~name || ".TO." || name
  if channels~receiverChannel(in) == .nil then do
    r = channels~defineReceiverChannel(in, other~name, "wire." || other~name, "TEMPORARY", "admin")
    if \r~ok then raise syntax 88.900 array("receiver" in r~code)
  end
  ignore = channels~startReceiverChannel(in, "admin")

/* answer "" when the package was delivered, else the failure */
::method send unguarded
  expose name channels outName
  use strict arg text
  r = channels~put("REMOTE.INBOX", text, .nil, "admin")
  if \r~ok then return "PUT_" || r~code
  p = channels~pump(outName, 1, "admin")
  if \p~ok then return p~code || ":" || p~detail
  return ""

::method serve unguarded
  expose listener served
  use strict arg count = 1
  served = .Message~new(listener, "serveOne")
  served~start

::method waitServed unguarded
  expose served
  ignore = served~result

::method depth
  expose manager
  return manager~depth("INBOX", "admin")~value["ready"]

::requires "ObjectQueueSocketTransport.cls"
::requires "CryptoForeignRuntimeProvider.cls"
