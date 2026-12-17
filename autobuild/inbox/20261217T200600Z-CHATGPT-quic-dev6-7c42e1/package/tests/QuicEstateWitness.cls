/* A grid job verifies the provider-neutral address and negotiation contract. */
::requires "QuicSocketProvider.cls"
::class QuicEstateWitness public
::method init
  use strict arg data, rows
::method steps
  return 1
::method zero
  return 0
::method add
  use strict arg a,b
  return a+b
::method compute
  use strict arg step
  addr=.QuicSocketAddress~new("127.0.0.1",28443,"ESTATE","QUIC")
  if addr~scheme<>"quic" | addr~multicast then return 0
  if \addr~family~capabilities~secure then return 0
  return 1
::method report
  use strict arg result
  return "quic-contract="result
