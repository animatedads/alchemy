parse arg group port iface
if group='' then group='239.255.42.17'
if port='' then port=47017
if iface='' then iface='lo'
api=.IpMulticastNativeApi~new
say 'COTS_INTERFACE|'||.IpMulticastBuild~COTS_INTERFACE
say 'NATIVE|'||api~version
a=.IpMulticastMembershipAccess~new(api,port,iface,.true,.true)
if a~descriptor<0 then call fail 'descriptor'
rc=a~joinGroup(group)
if rc<>0 then call fail 'MCAST_JOIN_GROUP rc='rc
rc=a~leaveGroup(group)
if rc<>0 then call fail 'MCAST_LEAVE_GROUP rc='rc
rc=a~joinSourceGroup(group,'127.0.0.1')
if rc<>0 then call fail 'MCAST_JOIN_SOURCE_GROUP rc='rc
f=a~getFilter(group)
if f=.nil then call fail 'get filter returned nil'
say 'FILTER|'||f
rc=a~leaveSourceGroup(group,'127.0.0.1')
if rc<>0 then call fail 'MCAST_LEAVE_SOURCE_GROUP rc='rc
rc=a~joinGroup(group)
if rc<>0 then call fail 'join for full filter rc='rc
sources=.array~of('192.0.2.99')
rc=a~setFilter(group,'EXCLUDE',sources)
if rc<>0 then call fail 'MCAST_MSFILTER rc='rc
say 'FILTER|'||a~getFilter(group)
rc=a~leaveGroup(group)
if rc<>0 then call fail 'leave after filter rc='rc
a~close
say 'PASS RFC3678 access class route'
exit 0
fail: procedure
  parse arg why
  say 'FAIL' why
  exit 1
::requires 'IpMulticastNativeBinding.cls'
