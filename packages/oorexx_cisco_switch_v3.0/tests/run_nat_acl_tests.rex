/* v1.6 NAT/ACL Packet pipeline */
r=.Router~new("NAT1")
inP=r~addInterface("GigabitEthernet0/0","0200.1111.0001","10.0.0.1","255.255.255.0",1)
outP=r~addInterface("GigabitEthernet0/1","0200.1111.0002","203.0.113.2","255.255.255.0",1)
r~addRoute("0.0.0.0","0.0.0.0","203.0.113.1","GigabitEthernet0/1")
r~enableNat("GigabitEthernet0/0","GigabitEthernet0/1")
trace=r~packetTest("10.0.0.10","203.0.113.80","tcp","GigabitEthernet0/0",80)
call check trace~pos("ACL_IN pre-NAT: permit 10.0.0.10")>0, "acl in pre-nat"
call check trace~pos("NAT inside->outside post-routing: 10.0.0.10 -> 203.0.113.2")>0, "nat after routing tuple before rewrite"
call check trace~pos("ACL_OUT post-NAT: permit 203.0.113.2")>0, "acl out post-nat"
call check r~showNatTranslations~pos("10.0.0.10")>0, "pat table inside local preserved"
call check r~showInternal~pos("Last packet trace")>0, "trace in show internal"
r2=.Router~new("NAT2")
r2~addInterface("GigabitEthernet0/0","0200.2222.0001","10.0.0.1","255.255.255.0",1)
r2~addInterface("GigabitEthernet0/1","0200.2222.0002","203.0.113.2","255.255.255.0",1)
r2~addRoute("0.0.0.0","0.0.0.0","203.0.113.1","GigabitEthernet0/1")
trace=r2~packetTest("10.0.0.10","203.0.113.80","tcp","GigabitEthernet0/0",80)
call check trace~pos("forgotten: NAT does nothing")>0, "nat inside/outside forgotten"
r~setNatOverload(.false)
trace=r~packetTest("10.0.0.11","203.0.113.80","tcp","GigabitEthernet0/0",80)
call check trace~pos("no-overload")>0, "missing overload second host fails"
call check r~showNatStatistics~pos("active translations")>0, "nat statistics"
call check r~clearNatTranslations~pos("sessions killed")>0, "clear translations kills sessions"
call check r~showNatTranslations~pos("no translations")>0, "translations cleared"
r3=.Router~new("FW1")
r3~addInterface("GigabitEthernet0/0","0200.3333.0001","10.0.0.1","255.255.255.0",1)
r3~addInterface("GigabitEthernet0/1","0200.3333.0002","203.0.113.2","255.255.255.0",1)
r3~addRoute("0.0.0.0","0.0.0.0","203.0.113.1","GigabitEthernet0/1")
r3~addAcl("GigabitEthernet0/1","in","permit","established","any","any",0)
r3~addAcl("GigabitEthernet0/1","in","deny","ip","any","any",0)
trace=r3~packetTest("203.0.113.80","10.0.0.10","tcp","GigabitEthernet0/1",12345)
call check trace~pos("ACL_IN pre-NAT: deny")>0, "stateless return blocked"
r3~markEstablished("10.0.0.10","203.0.113.80","tcp")
trace=r3~packetTest("203.0.113.80","10.0.0.10","tcp","GigabitEthernet0/1",12345)
call check trace~pos("ACL_IN pre-NAT: permit")>0, "established return permitted"
r3~setZone("GigabitEthernet0/0","inside"); r3~setZone("GigabitEthernet0/1","outside")
r3~addZonePair("inside","outside")
trace=r3~packetTest("203.0.113.80","10.0.0.10","tcp","GigabitEthernet0/1",12345)
call check trace~pos("ZBFW")>0, "zbfw established named"
call check r3~zbfwSelfLockout("GigabitEthernet0/1"), "zbfw self-zone lockout"
r3~addNumberedAcl(100,"deny","ip","any","any")
call check r3~numberedAclCheck(100,"tcp","1.2.3.4","5.6.7.8")~pos("deny")>0, "numbered acl deny"
r3~deleteNumberedAcl(100)
call check r3~numberedAclCheck(100,"tcp","1.2.3.4","5.6.7.8")~pos("fail-open")>0, "numbered delete empty permits all"
say "ALL PASS nat-acl"
exit 0
check: procedure; parse arg cond, label
  if \cond then do; say "FAIL" label; exit 1; end
  say "ok" label; return
::requires "NetworkDevices.cls"
