/* Trusted transport adapter binds a TCP session to its actual socket peer.
   Every query still takes the current active generation. Never use EDNS ECS
   or application-supplied address data as the peer identity. */
::class DnsPeerView public
::method init
  expose active family address
  use strict arg active,family,address
::method answer unguarded
  expose active family address
  use strict arg packet,tcp=.true
  return active~answerFrom(packet,tcp,family,address)
