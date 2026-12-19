/* ooRexx IP Multicast Socket Provider v0.1-dev2
 *
 * Spiral 1 COTS access route for IPv4 and IPv6 UDP/IP multicast.
 *
 * Common provider path:
 *   SocketAddressProvider -> SocketSelector -> RexxUdpSocketBinding ->
 *   IpMulticastSocketBackend -> injected native API -> RFC 3678/POSIX sockets.
 *
 * Direct standards access path:
 *   IpMulticastMembershipAccess -> injected native API -> RFC 3678.
 *
 * This file is pure Rexx and does not load the native package.  Requiring
 * IpMulticastNativeBinding.cls is the explicit native dependency boundary.
 */

::class IpMulticastBuild public
::constant VERSION "0.1-dev2"
::constant API "ip.multicast.socket/0.1"
::constant COTS_INTERFACE "RFC3678"
::constant HOST_MEMBERSHIP_PROTOCOL "RFC3376/RFC3810"
::constant IPV4_HOST_MEMBERSHIP_PROTOCOL "RFC3376"
::constant IPV6_HOST_MEMBERSHIP_PROTOCOL "RFC3810"

/* IPv6 multicast address for the same provider-neutral UDP binding.
 * NATIVEADDRESS is retained by identity when supplied (normally an
 * RxSock6 Inet6Address), but this package does not require RxSock6 merely to
 * expose RFC 3678.  The object must provide address/port/scopeId methods. */
::class IpMulticastInet6SocketAddress public
::method init
  expose logicalName nativeAddress metadata family
  use strict arg nativeAddressArg, logicalNameArg="", metadataArg=.nil
  if nativeAddressArg=.nil then raise syntax 88.900 array('IPv6 multicast address requires native address object')
  if \nativeAddressArg~hasMethod('ADDRESS') | \nativeAddressArg~hasMethod('PORT') | \nativeAddressArg~hasMethod('SCOPEID') then
    raise syntax 88.900 array('IPv6 multicast native address must expose address, port and scopeId')
  nativeAddress=nativeAddressArg
  if left(nativeAddress~address~string~lower,2)<>'ff' then
    raise syntax 88.900 array('IPv6 multicast address must be in ff00::/8')
  logicalName=logicalNameArg~string~strip
  if nativeAddress~port<0 | nativeAddress~port>65535 then raise syntax 88.900 array('IPv6 multicast port must be 0..65535')
  if metadataArg=.nil then metadata=.directory~new
  else metadata=metadataArg
  family=.SocketFamily~new(.SocketTransportKind~UDP,.SocketScheme~UDP,'INET6',-
      .SocketCapabilities~new(.SocketScheme~UDP,'INET6',.false,.true,.true,.false,.true))
::attribute logicalName get
::attribute nativeAddress get
::attribute metadata get
::method transport
  return .SocketTransportKind~UDP
::method scheme
  return .SocketScheme~UDP
::method addressFamily
  return 'INET6'
::method multicast
  return .true
::method securityProfile
  return ''
::method host
  expose nativeAddress
  return nativeAddress~address
::method port
  expose nativeAddress
  return nativeAddress~port
::method scopeId
  expose nativeAddress
  return nativeAddress~scopeId
::method family
  expose family
  return family
::method canonical
  expose logicalName nativeAddress
  return 'scheme=udp;family=INET6;transport=UDP;name='||logicalName||';address=['||nativeAddress~address||']:'||nativeAddress~port||';multicast=1;scopeId='||nativeAddress~scopeId

::class IpMulticastAddressFactory public
::method inet6 class
  use strict arg nativeAddress, logicalName="", metadata=.nil
  return .IpMulticastInet6SocketAddress~new(nativeAddress,logicalName,metadata)

::class IpMulticastSocketBackend public
::method init
  expose nativeApi configuration
  use strict arg nativeApi=.nil, configuration=.nil
  nativeApi=nativeApi
  configuration=configuration
::method requireNative private
  expose nativeApi
  if nativeApi=.nil then raise syntax 88.900 array('IP multicast native API is not configured; inject IpMulticastNativeApi from IpMulticastNativeBinding.cls')
  return nativeApi
::method sender
  use strict arg address
  self~validateAddress(address)
  return .IpMulticastProviderSocket~new(address,self~requireNative)
::method join
  use strict arg address, membershipRequest
  self~validateAddress(address)
  return .IpMulticastProviderMembership~new(address,membershipRequest,self~requireNative)
::method listenerOn
  use strict arg membership, address, backlog=32
  self~validateAddress(address)
  if membership=.nil then return .nil
  return .IpMulticastProviderListener~new(address,backlog,membership,.false)
::method listener
  use strict arg address, backlog=32
  self~validateAddress(address)
  m=address~metadata
  iface=.IpMulticastConfig~text(m,'interface','')
  source=.IpMulticastConfig~text(m,'source','')
  scope=.IpMulticastConfig~text(m,'scope','')
  request=.SocketMulticastMembershipRequest~new(address,iface,source,scope)
  membership=.IpMulticastProviderMembership~new(address,request,self~requireNative)
  return .IpMulticastProviderListener~new(address,backlog,membership,.true)
::method validateAddress private
  use strict arg address
  if address=.nil then raise syntax 88.900 array('IP multicast backend requires SocketAddress')
  if address~transport<>.SocketTransportKind~UDP then raise syntax 88.900 array('IP multicast backend requires UDP SocketAddress')
  if address~addressFamily<>.SocketAddressFamily~INET & address~addressFamily<>'INET6' then
    raise syntax 88.900 array('IP multicast backend requires INET or INET6 address family')
  if \address~multicast then raise syntax 88.900 array('IP multicast backend requires explicitly multicast SocketAddress')
  return .true

::class IpMulticastProviderMembership public
::method init
  expose address request handle joined nativeApi joinKind joinSource
  use strict arg endpointAddress, membershipRequest=.nil, api
  nativeApi=api
  address=endpointAddress
  if membershipRequest=.nil then request=.SocketMulticastMembershipRequest~new(address)
  else request=membershipRequest
  if request~address \== address then
    raise syntax 88.900 array('IP multicast membership must retain the exact selected SocketAddress object')
  if address~addressFamily=.SocketAddressFamily~INET & request~scope<>'' then
    raise syntax 88.900 array('IPv4 multicast provider does not reinterpret generic scope; use the multicast group address and interface')
  iface=request~interfaceName
  if iface='' & address~addressFamily='INET6' & address~hasMethod('SCOPEID') then do
    if address~scopeId>0 then iface=address~scopeId~string
  end
  source=request~sourceAddress
  m=address~metadata
  loopback=.IpMulticastConfig~boolean(m,'loopback',.true)
  reuse=.IpMulticastConfig~boolean(m,'reuseAddress',.true)
  handle=nativeApi~membershipOpen(address~port,iface,loopback,reuse,address~addressFamily)
  if handle=0 then raise syntax 88.900 array('unable to create IP multicast membership socket')
  if source='' then do
    rc=nativeApi~joinGroup(handle,address~host,iface)
    joinKind='GROUP'; joinSource=''
  end
  else do
    rc=nativeApi~joinSourceGroup(handle,address~host,source,iface)
    joinKind='SOURCE'; joinSource=source
  end
  if rc<>0 then do
    ignore=nativeApi~close(handle)
    raise syntax 88.900 array('unable to join IP multicast group; native rc='||rc)
  end
  joined=.true
::attribute address get
::attribute request get
::method receive
  expose handle joined nativeApi
  if \joined then return .nil
  return nativeApi~receive(handle)
::method descriptor
  expose handle joined nativeApi
  if \joined then return -1
  return nativeApi~descriptor(handle)
::method leave
  expose address request handle joined nativeApi joinKind joinSource
  if \joined then return 0
  iface=request~interfaceName
  if joinKind='SOURCE' then rc=nativeApi~leaveSourceGroup(handle,address~host,joinSource,iface)
  else rc=nativeApi~leaveGroup(handle,address~host,iface)
  closeRc=nativeApi~close(handle)
  if rc=0 & closeRc=0 then joined=.false
  if rc<>0 then return rc
  return closeRc
::method joined
  expose joined
  return joined

::class IpMulticastProviderSocket public
::method init
  expose address handle closed nativeApi
  use strict arg endpointAddress, api
  nativeApi=api
  address=endpointAddress
  m=address~metadata
  iface=.IpMulticastConfig~text(m,'interface','')
  if iface='' & address~addressFamily='INET6' & address~hasMethod('SCOPEID') then do
    if address~scopeId>0 then iface=address~scopeId~string
  end
  ttl=.IpMulticastConfig~number(m,'ttl',1)
  loopback=.IpMulticastConfig~boolean(m,'loopback',.true)
  handle=nativeApi~senderOpen(address~host,address~port,iface,ttl,loopback)
  if handle=0 then raise syntax 88.900 array('unable to open IP multicast sender')
  closed=.false
::attribute address get
::method send
  expose handle closed nativeApi
  use strict arg bytes
  if closed then return -1
  return nativeApi~senderSend(handle,bytes)
::method recv
  use strict arg maximumBytes
  return .nil
::method descriptor
  expose handle closed nativeApi
  if closed then return -1
  return nativeApi~descriptor(handle)
::method close
  expose handle closed nativeApi
  if closed then return 0
  rc=nativeApi~close(handle)
  if rc=0 then closed=.true
  return rc

::class IpMulticastProviderListener public
::method init
  expose address membership ownsMembership closed backlog
  use strict arg endpointAddress, requestedBacklog=32, providerMembership=.nil, ownMembership=.true
  address=endpointAddress
  backlog=requestedBacklog
  membership=providerMembership
  ownsMembership=ownMembership
  if membership=.nil then raise syntax 88.900 array('IP multicast listener requires provider membership')
  if \membership~joined then raise syntax 88.900 array('IP multicast listener requires joined membership')
  closed=.false
::attribute address get
::attribute backlog get
::method membership
  expose membership
  return membership
::method accept
  expose membership closed address
  if closed then return .nil
  bytes=membership~receive
  if bytes=.nil then return .nil
  return .IpMulticastAcceptedSocket~new(address,bytes)
::method descriptor
  expose membership closed
  if closed then return -1
  return membership~descriptor
::method close
  expose membership ownsMembership closed
  if closed then return 0
  closed=.true
  if ownsMembership then return membership~leave
  return 0

::class IpMulticastAcceptedSocket public
::method init
  expose address buffer closed
  use strict arg endpointAddress, bytes
  address=endpointAddress
  buffer=bytes
  closed=.false
::attribute address get
::method send
  use strict arg bytes
  return -1
::method recv
  expose buffer closed
  use strict arg maximumBytes
  if closed then return .nil
  if maximumBytes<1 then return ''
  if length(buffer)=0 then return .nil
  take=maximumBytes
  if take>length(buffer) then take=length(buffer)
  out=substr(buffer,1,take)
  buffer=substr(buffer,take+1)
  return out
::method close
  expose closed buffer
  closed=.true
  buffer=''
  return 0

/* Direct Spiral 1 access class for the RFC 3678 host multicast interface.
 * Ordinary application paths use SocketProvider~join()/listenerOn().  This
 * class exists so the standard COTS interface itself can be demonstrated and
 * qualified without forcing RFC-specific calls into application code. */
::class IpMulticastMembershipAccess public
::method init
  expose nativeApi handle closed port interface addressFamily
  use strict arg api, bindPort=0, interfaceName='', loopback=.true, reuse=.true, requestedFamily='INET'
  if api=.nil then raise syntax 88.900 array('IpMulticastMembershipAccess requires native API')
  nativeApi=api
  port=bindPort+0
  interface=interfaceName~string~strip
  addressFamily=requestedFamily~string~strip~upper
  if addressFamily<>'INET' & addressFamily<>'INET6' then
    raise syntax 88.900 array('multicast access family must be INET or INET6')
  handle=nativeApi~membershipOpen(port,interface,loopback,reuse,addressFamily)
  if handle=0 then raise syntax 88.900 array('unable to open multicast membership socket')
  closed=.false
::attribute port get
::attribute interface get
::attribute addressFamily get
::method joinGroup
  expose nativeApi handle closed interface
  use strict arg group, interfaceName=.nil
  if closed then return -1
  if interfaceName=.nil then interfaceName=interface
  return nativeApi~joinGroup(handle,group,interfaceName)
::method leaveGroup
  expose nativeApi handle closed interface
  use strict arg group, interfaceName=.nil
  if closed then return -1
  if interfaceName=.nil then interfaceName=interface
  return nativeApi~leaveGroup(handle,group,interfaceName)
::method joinSourceGroup
  expose nativeApi handle closed interface
  use strict arg group, source, interfaceName=.nil
  if closed then return -1
  if interfaceName=.nil then interfaceName=interface
  return nativeApi~joinSourceGroup(handle,group,source,interfaceName)
::method leaveSourceGroup
  expose nativeApi handle closed interface
  use strict arg group, source, interfaceName=.nil
  if closed then return -1
  if interfaceName=.nil then interfaceName=interface
  return nativeApi~leaveSourceGroup(handle,group,source,interfaceName)
::method setFilter
  expose nativeApi handle closed interface
  use strict arg group, filterMode, sources=.nil, interfaceName=.nil
  if closed then return -1
  if interfaceName=.nil then interfaceName=interface
  if sources=.nil then sources=.array~new
  return nativeApi~setFilter(handle,group,interfaceName,filterMode,.IpMulticastConfig~sourceCsv(sources))
::method getFilter
  expose nativeApi handle closed interface
  use strict arg group, interfaceName=.nil
  if closed then return .nil
  if interfaceName=.nil then interfaceName=interface
  return nativeApi~getFilter(handle,group,interfaceName)
::method descriptor
  expose nativeApi handle closed
  if closed then return -1
  return nativeApi~descriptor(handle)
::method close
  expose nativeApi handle closed
  if closed then return 0
  rc=nativeApi~close(handle)
  if rc=0 then closed=.true
  return rc

::class IpMulticastConfig private
::method text class
  use strict arg d,key,defaultValue=''
  if d=.nil then return defaultValue
  v=d[key]
  if v=.nil then return defaultValue
  return v~string~strip
::method number class
  use strict arg d,key,defaultValue
  if d=.nil then return defaultValue
  v=d[key]
  if v=.nil then return defaultValue
  return v+0
::method boolean class
  use strict arg d,key,defaultValue
  if d=.nil then return defaultValue
  v=d[key]
  if v=.nil then return defaultValue
  if v=.true | v=1 | v~string~strip~upper='TRUE' then return .true
  return .false
::method sourceCsv class
  use strict arg sources
  if sources=.nil then return ''
  out=''; first=.true
  do source over sources
    if \first then out=out||','
    out=out||source~string~strip
    first=.false
  end
  return out

::requires 'SocketProvider.cls'
