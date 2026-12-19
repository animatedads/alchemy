native=.Inet6Address~new('ff02::114',47019,1,0)
m=.directory~new; m['interface']='lo'; m['loopback']=.true; m['reuseAddress']=.true
address=.IpMulticastAddressFactory~inet6(native,'spiral1.mcast6',m)
if address~nativeAddress \== native then call fail 'native Inet6Address identity'
if address~transport<>.SocketTransportKind~UDP then call fail 'transport'
if address~scheme<>.SocketScheme~UDP then call fail 'scheme'
if address~addressFamily<>'INET6' then call fail 'family'
if \address~multicast then call fail 'multicast'
if \address~family~capabilities~multicast then call fail 'family multicast capability'
if address~family~capabilities~stream then call fail 'udp6 multicast must not claim stream'
request=.SocketMulticastMembershipRequest~new(address,'lo','','link')
if request~address \== address then call fail 'membership exact address identity'
if address~nativeAddress \== native then call fail 'identity after request'
say 'PASS IPv6 multicast SocketAddress preserves native Inet6Address identity'
exit 0
fail: procedure
  parse arg why
  say 'FAIL' why
  exit 1
::requires 'SocketProvider.cls'
::requires 'IpMulticastSocketProvider.cls'
::requires 'socket6.cls'
