/* Architecture: Tom Dyer. Implementation and documentation: ChatGPT.
   Listener-facing UDP composition. Supply the transport-observed source address
   and monotonic time; this object always applies the worker-local UDP guard. */
::class DnsGuardedUdpResponder public
::method init
  expose activeView guard
  use strict arg activeViewArg,guardArg
  if activeViewArg==.nil | guardArg==.nil then raise syntax 88.900 array("Active view and UDP guard required")
  activeView=activeViewArg
  guard=guardArg
::method reply unguarded
  expose activeView guard
  use strict arg family,address,packet,now
  response=activeView~answerFrom(packet,.false,family,address)
  return guard~filter(family,address,packet,response,now)
::method stats unguarded
  expose guard
  return guard~stats
