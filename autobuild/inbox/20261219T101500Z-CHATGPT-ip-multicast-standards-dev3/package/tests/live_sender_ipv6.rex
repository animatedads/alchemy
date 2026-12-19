parse arg group port iface payload scopeId
if group='' then group='ff02::115'
if port='' then port=47020
if iface='' then iface='lo'
if payload='' then payload='SPIRAL1-RFC3678-IPV6-LIVE'
if scopeId='' then scopeId=0
native=.Inet6Address~new(group,port,scopeId,0)
meta=.directory~new; meta['interface']=iface; meta['loopback']=.true; meta['ttl']=1
address=.IpMulticastAddressFactory~inet6(native,'spiral1.live6',meta)
r=.RegisteredSocketAddressProvider~new~register('spiral1.live6',address)
s=.SocketSelector~new(r)~registerBinding(.SocketTransportKind~UDP,.RexxUdpSocketBinding~new(.IpMulticastSocketBackend~new(.IpMulticastNativeApi~new)))
c=s~sender('spiral1.live6')
if c=.nil then do; say 'FAIL|SENDER'; exit 2; end
if c~address \== address then do; say 'FAIL|ADDRESS_IDENTITY'; exit 3; end
if c~address~nativeAddress \== native then do; say 'FAIL|NATIVE_IDENTITY'; exit 4; end
n=c~send(payload)
c~close
if n<>length(payload) then do; say 'FAIL|SEND|'||n; exit 5; end
say 'SENT|'||n
exit 0
::requires 'SocketProvider.cls'
::requires 'IpMulticastSocketProvider.cls'
::requires 'IpMulticastNativeBinding.cls'
::requires 'socket6.cls'
