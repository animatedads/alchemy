/* Normal application route: semantic socket objects, explicit membership,
 * no RFC-specific calls above the provider boundary. */
meta=.directory~new
meta['interface']='eth0'
address=.SocketAddresses~ipMulticast('232.1.2.3',5000,'telemetry',meta)
addresses=.RegisteredSocketAddressProvider~new~register('telemetry',address)
sockets=.SocketSelector~new(addresses)
sockets~registerBinding(.SocketTransportKind~UDP,.RexxUdpSocketBinding~new(.IpMulticastSocketBackend~new(.IpMulticastNativeApi~new)))
request=.SocketMulticastMembershipRequest~new(address,'eth0','192.0.2.10')
membership=sockets~joinAt(address,request)
listener=sockets~listenerOn(membership)
/* The application has not called setsockopt(), IGMP, or libnorm. */
::requires 'SocketProvider.cls'
::requires 'IpMulticastSocketProvider.cls'
::requires 'IpMulticastNativeBinding.cls'
