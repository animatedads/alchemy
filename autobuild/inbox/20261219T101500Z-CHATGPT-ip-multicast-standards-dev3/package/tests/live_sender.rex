parse arg group port iface payload
if group='' then group='239.255.42.18'
if port='' then port=47018
if iface='' then iface='lo'
if payload='' then payload='SPIRAL1-RFC3678-LIVE'
m=.directory~new; m['loopback']=.true; m['ttl']=1; m['interface']=iface
a=.SocketAddresses~ipMulticast(group,port,'spiral1.live',m)
r=.RegisteredSocketAddressProvider~new~register('spiral1.live',a)
s=.SocketSelector~new(r)~registerBinding(.SocketTransportKind~UDP,.RexxUdpSocketBinding~new(.IpMulticastSocketBackend~new(.IpMulticastNativeApi~new)))
c=s~sender('spiral1.live')
if c=.nil then do; say 'FAIL|SENDER'; exit 2; end
n=c~send(payload)
c~close
if n<>length(payload) then do; say 'FAIL|SEND|'||n; exit 3; end
say 'SENT|'||n
exit 0
::requires 'SocketProvider.cls'
::requires 'IpMulticastSocketProvider.cls'
::requires 'IpMulticastNativeBinding.cls'
