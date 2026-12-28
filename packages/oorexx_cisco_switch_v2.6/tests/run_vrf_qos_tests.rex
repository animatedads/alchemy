/* v1.5 VRF/IGMP/QoS/VTY/inventory */
sw=.CiscoSwitch~new
out=sw~cli(.array~of("enable","configure terminal","ip vrf RED","vlan 10","exit","interface Vlan10","ip address 10.10.0.1 255.255.255.0","ip vrf forwarding RED"))~makeString("L")
call check out~pos("removed due to enabling VRF RED")>0, "vrf forwarding wipes IP polite"
call check sw~cli(.array~of("end","show ip route vrf RED"))~makeString("L")~pos("10.10.0.0")=0, "vrf route empty after wipe"
sw~cli(.array~of("configure terminal","interface Vlan10","ip address 10.10.0.1 255.255.255.0"))
call check sw~cli(.array~of("end","show ip route vrf RED"))~makeString("L")~pos("10.10.0.0")>0, "vrf route after re-enter"
call check sw~cli(.array~of("ping vrf RED 10.10.0.1"))~makeString("L")~pos("success")>0, "ping vrf"
call check sw~cli(.array~of("ping vrf BLUE 10.10.0.1"))~makeString("L")~pos("not configured")>0, "ping vrf isolation"
sw~injectFrame("0011.0000.0001","0100.5e01.0101","Gi0/1",0,"udp","10.0.0.1","239.1.1.1",5000,64,"igmp-join:239.1.1.1")
sw~injectFrame("0011.0000.0001","0100.5e01.0101","Gi0/1",0,"udp","10.0.0.1","239.1.1.1",5000,64,"igmp-query")
call check sw~cli(.array~of("show ip igmp snooping groups"))~makeString("L")~pos("239.1.1.1")>0, "igmp group"
do i=1 to 15; sw~advanceTick; end
d=sw~injectFrame("0011.0000.0002","0100.5e01.0101","Gi0/2",0,"udp","10.0.0.2","239.1.1.1",5000)
call check d~pos("querier-aged-out")>0, "igmp querier aging silent death"
sw~cli(.array~of("end","configure terminal","ip mroute 239.2.2.2 10.0.0.9 GigabitEthernet0/1"))
sw~injectFrame("0011.0000.0001","0100.5e02.0202","Gi0/1",0,"udp","10.0.0.1","239.2.2.2",5000,64,"igmp-query")
d=sw~injectFrame("0011.0000.0002","0100.5e02.0202","Gi0/2",0,"udp","10.0.0.2","239.2.2.2",5000)
call check d~pos("mroute-rpf-fail")>0, "mroute RPF drop"
sw~cli(.array~of("end","configure terminal","interface Gi0/3","storm-control broadcast level 2 action shutdown"))
do i=1 to 4
  d=sw~injectFrame("0011.0000.0003","ffff.ffff.ffff","Gi0/3",0,"ip")
end
call check d~pos("storm-control")>0, "storm-control action shutdown"
call check sw~ifaceByName("Gi0/3")["errDisabled"], "storm err-disabled"
sw~cli(.array~of("end","configure terminal","policy-map P1","interface Gi0/4","service-policy input P1","mls qos trust dscp"))
call check sw~cli(.array~of("end","show mls qos"))~makeString("L")~pos("trust ignored")>0, "mls qos global off trust ignored"
sw~injectFrame("0011.0000.0004","ffff.ffff.ffff","Gi0/4",0,"ip")
call check sw~cli(.array~of("show policy-map interface Gi0/4"))~makeString("L")~pos("packets 1")>0, "policy-map counters"
sw~cli(.array~of("end","configure terminal","mls qos"))
call check sw~cli(.array~of("end","show mls qos"))~makeString("L")~pos("effective dscp")>0, "mls qos global trust change"
sw~cli(.array~of("end","configure terminal","line vty 0 4","exec-timeout 0 5"))
call check sw~cli(.array~of("end","show line"))~makeString("L")~pos("line vty 5-15 exec-timeout 0")>0, "vty split trap 5-15 untouched"
sess=.CiscoSession~new(sw); sess~setLineName("0-4")
sess~exec("enable")
do i=1 to 10; sw~advanceTick; end
call check sess~exec("show version")~pos("Exec-timeout")>0, "exec-timeout disconnects"
sess2=.CiscoSession~new(sw)
call check sess2~exec("suspend")~pos("suspended")>0, "suspend session"
call check sess2~exec("show version")~pos("suspended")>0, "suspended blocks"
call check sess2~exec("resume")~pos("resumed")>0, "resume session"
call check sw~cli(.array~of("disconnect" sess2~sessionId))~makeString("L")~pos("disconnected")>0, "disconnect session"
A=.CiscoSwitch~new; B=.CiscoSwitch~new
A~cli(.array~of("enable","configure terminal","interface Gi0/1","sfp media fibre"))
c=.NetworkConnector~new; c~connect(A~port(1),B~port(1),.NetworkConnector~copper)
call check A~cli(.array~of("end","show inventory"))~makeString("L")~pos("MISMATCH")>0, "inventory SFP mismatch"
say "ALL PASS vrf-qos"
exit 0
check: procedure; parse arg cond, label
  if \cond then do; say "FAIL" label; exit 1; end
  say "ok" label; return
::requires "CiscoSwitch.cls"
