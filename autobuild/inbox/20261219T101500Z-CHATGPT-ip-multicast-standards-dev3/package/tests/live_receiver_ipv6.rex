parse arg group port iface scopeId
if group='' then group='ff02::115'
if port='' then port=47020
if iface='' then iface='lo'
if scopeId='' then scopeId=0
native=.Inet6Address~new(group,port,scopeId,0)
meta=.directory~new; meta['interface']=iface; meta['loopback']=.true; meta['reuseAddress']=.true
address=.IpMulticastAddressFactory~inet6(native,'spiral1.live6',meta)
r=.RegisteredSocketAddressProvider~new~register('spiral1.live6',address)
s=.SocketSelector~new(r)~registerBinding(.SocketTransportKind~UDP,.RexxUdpSocketBinding~new(.IpMulticastSocketBackend~new(.IpMulticastNativeApi~new)))
request=.SocketMulticastMembershipRequest~new(address,iface,'','link')
if request~address \== address then do; say 'FAIL|REQUEST_IDENTITY'; exit 2; end
mship=s~joinAt(address,request)
if mship=.nil then do; say 'FAIL|JOIN'; exit 3; end
if mship~address \== address then do; say 'FAIL|MEMBERSHIP_IDENTITY'; exit 4; end
if mship~address~nativeAddress \== native then do; say 'FAIL|NATIVE_IDENTITY'; exit 5; end
say 'JOINED|'||mship~address~canonical||'|descriptor='||mship~descriptor
l=s~listenerOn(mship)
if l=.nil then do; say 'FAIL|LISTENER_ON'; exit 6; end
c=l~accept
if c=.nil then do; say 'FAIL|ACCEPT'; exit 7; end
b=c~recv(65535)
say 'RECEIVED|'||b
c~close
l~close
if \mship~joined then do; say 'FAIL|LISTENER_LEFT_MEMBERSHIP'; exit 8; end
say 'LISTENER_CLOSED|MEMBERSHIP_STILL_JOINED'
if \mship~leave then do; say 'FAIL|LEAVE'; exit 9; end
say 'LEFT|'||mship~state
exit 0
::requires 'SocketProvider.cls'
::requires 'IpMulticastSocketProvider.cls'
::requires 'IpMulticastNativeBinding.cls'
::requires 'socket6.cls'
