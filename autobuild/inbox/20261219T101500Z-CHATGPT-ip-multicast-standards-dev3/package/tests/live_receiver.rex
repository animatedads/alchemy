parse arg group port iface
if group='' then group='239.255.42.18'
if port='' then port=47018
if iface='' then iface='lo'
m=.directory~new; m['loopback']=.true; m['reuseAddress']=.true
a=.SocketAddresses~ipMulticast(group,port,'spiral1.live',m)
r=.RegisteredSocketAddressProvider~new~register('spiral1.live',a)
s=.SocketSelector~new(r)~registerBinding(.SocketTransportKind~UDP,.RexxUdpSocketBinding~new(.IpMulticastSocketBackend~new(.IpMulticastNativeApi~new)))
request=.SocketMulticastMembershipRequest~new(a,iface)
mship=s~joinAt(a,request)
if mship=.nil then do; say 'FAIL|JOIN'; exit 2; end
say 'JOINED|'||mship~address~canonical||'|descriptor='||mship~descriptor
l=s~listenerOn(mship)
if l=.nil then do; say 'FAIL|LISTENER_ON'; exit 3; end
c=l~accept
if c=.nil then do; say 'FAIL|ACCEPT'; exit 4; end
b=c~recv(65535)
say 'RECEIVED|'||b
c~close
l~close
if \mship~joined then do; say 'FAIL|LISTENER_LEFT_MEMBERSHIP'; exit 5; end
say 'LISTENER_CLOSED|MEMBERSHIP_STILL_JOINED'
if \mship~leave then do; say 'FAIL|LEAVE'; exit 6; end
say 'LEFT|'||mship~state
exit 0
::requires 'SocketProvider.cls'
::requires 'IpMulticastSocketProvider.cls'
::requires 'IpMulticastNativeBinding.cls'
