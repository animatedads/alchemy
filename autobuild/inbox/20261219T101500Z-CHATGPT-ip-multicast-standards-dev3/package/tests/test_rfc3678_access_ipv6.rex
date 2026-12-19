parse arg group port iface source
if group='' then group='ff02::114'
if port='' then port=47019
if iface='' then iface='lo'
if source='' then source='::1'
api=.IpMulticastNativeApi~new
say 'COTS_INTERFACE|'||.IpMulticastBuild~COTS_INTERFACE
say 'HOST_MEMBERSHIP|'||.IpMulticastBuild~IPV6_HOST_MEMBERSHIP_PROTOCOL
say 'NATIVE|'||api~version
a=.IpMulticastMembershipAccess~new(api,port,iface,.true,.true,'INET6')
if a~addressFamily<>'INET6' then call fail 'access family'
if a~descriptor<0 then call fail 'descriptor'
rc=a~joinGroup(group)
if rc<>0 then call fail 'IPv6 MCAST_JOIN_GROUP rc='rc
f=a~getFilter(group)
if f=.nil then call fail 'IPv6 get filter returned nil'
say 'FILTER|'||f
rc=a~leaveGroup(group)
if rc<>0 then call fail 'IPv6 MCAST_LEAVE_GROUP rc='rc
/* Exercise SSM independently.  Some hosts reject a source/group combination;
 * a non-zero result is reported as NOT_SUPPORTED_BY_HOST, never as PASS. */
ssm='ff32::114'
rc=a~joinSourceGroup(ssm,source)
if rc=0 then do
  say 'SSM|JOINED'
  f=a~getFilter(ssm)
  if f=.nil then call fail 'IPv6 SSM filter returned nil'
  say 'SSM_FILTER|'||f
  rc=a~leaveSourceGroup(ssm,source)
  if rc<>0 then call fail 'IPv6 MCAST_LEAVE_SOURCE_GROUP rc='rc
end
else say 'SSM|NOT_SUPPORTED_BY_HOST|rc='||rc
/* Full-state filter on an ASM membership. */
rc=a~joinGroup(group)
if rc<>0 then call fail 'IPv6 join for filter rc='rc
sources=.array~of(source)
rc=a~setFilter(group,'EXCLUDE',sources)
if rc=0 then do
  say 'MSFILTER|SUPPORTED'
  say 'FILTER|'||a~getFilter(group)
end
else say 'MSFILTER|NOT_SUPPORTED_BY_HOST|rc='||rc
rc=a~leaveGroup(group)
if rc<>0 then call fail 'IPv6 leave after filter rc='rc
a~close
say 'PASS IPv6 RFC3678 ASM access class route'
exit 0
fail: procedure
  parse arg why
  say 'FAIL' why
  exit 1
::requires 'IpMulticastNativeBinding.cls'
