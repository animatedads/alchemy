a=.SocketAddresses~ipMulticast('239.255.42.7',47007,'spiral1.mcast')
if a~transport<>.SocketTransportKind~UDP then call fail 'transport'
if a~scheme<>.SocketScheme~UDP then call fail 'scheme'
if a~addressFamily<>.SocketAddressFamily~INET then call fail 'family'
if \a~multicast then call fail 'multicast'
if \a~family~capabilities~multicast then call fail 'family capability'
if a~family~capabilities~stream then call fail 'udp must not claim stream'
r=.SocketMulticastMembershipRequest~new(a,'lo','192.0.2.10','')
if r~address \== a then call fail 'exact address identity'
if r~interfaceName<>'lo' then call fail 'interface'
if r~sourceAddress<>'192.0.2.10' then call fail 'source'
s=.SocketAddresses~udp('192.0.2.20',47008,'spiral1.udp')
if s~multicast then call fail 'unicast UDP marked multicast'
say 'PASS UDP/IP multicast SocketAddress + membership request contract'
exit 0
fail: procedure
  parse arg why
  say 'FAIL' why
  exit 1
::requires 'SocketProvider.cls'
