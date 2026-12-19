rows=.array~of('4 192.0.2.0/24 UK','4 192.0.2.64/26 US','4 192.0.2.80/28 BLOCK','4 192.0.2.88/30 UK','4 198.51.100.0/24 US','6 2001:db8::/32 UK','6 2001:db8:1::/48 BLOCK','6 2001:db8:2::/48 US')
t=.DnsGeoTable~new(rows)
call check '4','192.0.2.1','UK'
call check '4','192.0.2.64','US'
call check '4','192.0.2.80','BLOCK'
call check '4','192.0.2.89','BLOCK'
call check '4','192.0.2.96','US'
call check '4','192.0.2.128','UK'
call check '4','192.0.3.0','DEFAULT'
call check '4','198.51.100.255','US'
call check '4','255.255.255.255','DEFAULT'
call check '6','2001:db8::','UK'
call check '6','2001:db8:1::','BLOCK'
call check '6','2001:db8:2::1','US'
call check '6','2001:db8:3::','UK'
call check '6','2001:db9::','DEFAULT'
call check '6','::ffff:192.0.2.89','BLOCK'
call check '6','ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff','DEFAULT'
call check '4','nonsense',.nil
call check '6','fe80::1%eth0',.nil
call ck t~lookupRaw('4','c0000251'x)=='BLOCK','raw v4'
call ck t~lookupRaw('6','00000000000000000000ffffc0000251'x)=='BLOCK','raw mapped v6'
call ck t~lookupRaw('4','00'x)==.nil,'bad raw length'
root=.DnsGeoTable~new(.array~of('4 0.0.0.0/0 BLOCK','4 255.255.255.255/32 UK','6 ::/0 US','6 ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff/128 BLOCK'))
call ck root~lookup('4','255.255.255.255')=='BLOCK','v4 max'
call ck root~lookup('6','ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff')=='BLOCK','v6 max'
call ck root~lookup('6','::')=='US','v6 zero'
call ck rejected(.array~of('4 192.0.2.1/24 UK')),'host bits rejected'
call ck rejected(.array~of('4 192.0.2.0/24 UK','4 192.0.2.0/24 US')),'conflicting duplicate'
call ck rejected(.array~of('6 2001:db8::/129 US')),'invalid mask'
dup=.DnsGeoTable~new(.array~of('4 192.0.2.0/24 UK','4 192.0.2.0/24 BLOCK'))
call ck dup~lookup('4','192.0.2.1')=='BLOCK','duplicate block wins'
say 'PASS 28 source table assertions;'  t~count 'boundaries'
exit 0
check:
  use arg family,address,want
  actual=t~lookup(family,address)
  if actual\==want then do; say 'FAIL' family address actual want; exit 1; end
  return
ck: procedure
  use arg ok,why
  if \ok then do; say 'FAIL' why; exit 1; end
  return
rejected: procedure
  use arg rows
  signal on syntax name reject
  x=.DnsGeoTable~new(rows)
  return .false
reject:
  return .true
::requires 'DnsGeoTable.cls' 
