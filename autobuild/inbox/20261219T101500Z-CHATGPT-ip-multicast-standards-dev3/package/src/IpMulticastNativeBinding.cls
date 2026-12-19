/* Explicit native boundary for ooRexx IP Multicast v0.1-dev2. */
::class IpMulticastNativeApi public
::method version
  return ipmNativeVersion()
::method senderOpen
  use strict arg group,port,interface,ttl,loopback
  return ipmNativeSenderOpen(group,port,interface,ttl,loopback)
::method senderSend
  use strict arg handle,bytes
  return ipmNativeSenderSend(handle,bytes)
::method membershipOpen
  use strict arg port,interface,loopback,reuse,addressFamily='INET'
  family=addressFamily~string~strip~upper
  if family='INET' then return ipmNativeMembershipOpen(port,interface,loopback,reuse)
  return ipmNativeMembershipOpenFamily(family,port,interface,loopback,reuse)
::method receive
  use strict arg handle
  return ipmNativeReceive(handle)
::method descriptor
  use strict arg handle
  return ipmNativeDescriptor(handle)
::method joinGroup
  use strict arg handle,group,interface
  return ipmNativeJoinGroup(handle,group,interface)
::method leaveGroup
  use strict arg handle,group,interface
  return ipmNativeLeaveGroup(handle,group,interface)
::method joinSourceGroup
  use strict arg handle,group,source,interface
  return ipmNativeJoinSourceGroup(handle,group,source,interface)
::method leaveSourceGroup
  use strict arg handle,group,source,interface
  return ipmNativeLeaveSourceGroup(handle,group,source,interface)
::method setFilter
  use strict arg handle,group,interface,mode,sourcesCsv
  return ipmNativeSetFilter(handle,group,interface,mode,sourcesCsv)
::method getFilter
  use strict arg handle,group,interface
  return ipmNativeGetFilter(handle,group,interface)
::method close
  use strict arg handle
  return ipmNativeClose(handle)

::routine ipmNativeVersion external "library oorexx_ip_multicast_native ipmNativeVersion"
::routine ipmNativeSenderOpen external "library oorexx_ip_multicast_native ipmNativeSenderOpen"
::routine ipmNativeSenderSend external "library oorexx_ip_multicast_native ipmNativeSenderSend"
::routine ipmNativeMembershipOpen external "library oorexx_ip_multicast_native ipmNativeMembershipOpen"
::routine ipmNativeMembershipOpenFamily external "library oorexx_ip_multicast_native ipmNativeMembershipOpenFamily"
::routine ipmNativeReceive external "library oorexx_ip_multicast_native ipmNativeReceive"
::routine ipmNativeDescriptor external "library oorexx_ip_multicast_native ipmNativeDescriptor"
::routine ipmNativeJoinGroup external "library oorexx_ip_multicast_native ipmNativeJoinGroup"
::routine ipmNativeLeaveGroup external "library oorexx_ip_multicast_native ipmNativeLeaveGroup"
::routine ipmNativeJoinSourceGroup external "library oorexx_ip_multicast_native ipmNativeJoinSourceGroup"
::routine ipmNativeLeaveSourceGroup external "library oorexx_ip_multicast_native ipmNativeLeaveSourceGroup"
::routine ipmNativeSetFilter external "library oorexx_ip_multicast_native ipmNativeSetFilter"
::routine ipmNativeGetFilter external "library oorexx_ip_multicast_native ipmNativeGetFilter"
::routine ipmNativeClose external "library oorexx_ip_multicast_native ipmNativeClose"

::requires 'IpMulticastSocketProvider.cls'
