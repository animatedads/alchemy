/* v2.5 Tom sample running-config fixture + import parser */
fails=0; checks=0
sw=.CiscoSwitch~new
sw~registerAaa(.AaaService~new); sw~registerWebGui(.WebGuiStub~new)
rep=sw~importConfigFile("fixtures/sample-running-config.txt")
say rep
call check rep~pos("refused 0")>0, "sample import zero refused"
call check sw~hostname="EDGE-SW1", "hostname"
run=sw~runningConfig
call check run~pos("vlan 10")>0 & run~pos("name USERS")>0, "vlan10 users"
call check run~pos("name VOICE")>0, "vlan20 voice"
call check run~pos("switchport mode trunk")>0 & run~pos("allowed vlan 10,20,99")>0, "trunk allowed"
call check run~pos("native vlan 99")>0, "trunk native 99"
call check run~pos("switchport voice vlan 20")>0, "voice vlan port"
call check run~pos("port-security maximum 3")>0 & run~pos("violation restrict")>0, "port-security max3 restrict"
call check run~pos("ip nat inside")>0 & run~pos("ip nat outside")>0, "nat inside/outside"
call check run~pos("overload")>0, "nat overload"
call check run~pos("EDGE-IN")>0 & run~pos("deny tcp any any eq 23")>0, "EDGE-IN telnet deny"
call check sw~aclCheck("EDGE-IN","tcp","198.51.100.9","203.0.113.2",23)=.false, "EDGE-IN blocks telnet"
call check sw~aclCheck("EDGE-IN","tcp","198.51.100.9","203.0.113.2",443)=.false, "EDGE-IN implicit deny https unsolicited"
call check run~pos("aaa new-model")>0 & run~pos("radius-server host 10.0.99.50")>0, "aaa radius host"
call check run~pos("ip radius source-interface Vlan99")>0, "radius source-interface"
call check run~pos("EXAMPLE-RADIUS-KEY")=0, "radius key not plaintext in run"
call check run~pos("line vty 0 4")>0 & run~pos("line vty 5 15")>0, "vty split both ranges"
call check sw~hardeningAudit~pos("AUDIT PASS")>0, "audit pass both ssh"
call check run~pos("banner motd ^C Authorized access only")>0, "banner ^C round-trip"
call check run~pos("no ip http server")>0 & run~pos("ip http secure-server")>0, "http secure only"
call check run~pos("ip http server")=run~pos("no ip http server")+3, "no plain http server line"
call check run~pos("enable secret 5 $1$EXAM")>0, "sample hash kept as sample"
/* round-trip semantic: fresh switch imports show run */
sw2=.CiscoSwitch~new
sw2~registerAaa(.AaaService~new); sw2~registerWebGui(.WebGuiStub~new)
rep2=sw2~importConfig(run)
say rep2
call check rep2~pos("refused 0")>0, "round-trip import zero refused"
run2=sw2~runningConfig
do needle over .array~of("hostname EDGE-SW1","name VOICE","voice vlan 20", -
  "maximum 3","violation restrict","ip nat outside","overload","EDGE-IN", -
  "source-interface Vlan99","line vty 5 15","banner motd ^C", -
  "ip http secure-server","transport input ssh")
  call check run2~pos(needle)>0, "round-trip keeps" needle
end
call check sw2~hardeningAudit~pos("AUDIT PASS")>0, "round-trip audit pass"
/* unknown lines refused named, known still applied */
sw3=.CiscoSwitch~new
rep3=sw3~importConfig("hostname KNOWN"||"0a"x||"ip dhcp pool LAN"||"0a"x|| -
  "spanning-tree mst configuration"||"0a"x||"frobnicate the widget")
say rep3
call check sw3~hostname="KNOWN", "known line applied despite unknowns"
call check rep3~pos("refused 2")>0, "two unknown refused (dhcp pool now known v2.6)"
call check rep3~pos("REFUSED spanning-tree mst")>0, "mst refused named"
call check rep3~pos("REFUSED frobnicate")>0, "frobnicate refused named"
/* module absent: aaa/http refused named not silently stored */
sw4=.CiscoSwitch~new
rep4=sw4~importConfig("aaa new-model"||"0a"x||"ip http secure-server")
call check rep4~pos("refused 2")>0 & rep4~pos("module not loaded")>0, "module absent refused named"
/* traffic: phone voice vlan, host users vlan, internet NAT */
phone=.NetworkEndpoint~new("PHONE1","0200.5555.0001","10.0.20.50",20,"Phone","VoIP")
host=.NetworkEndpoint~new("HOST1","0200.5555.0002","10.0.10.50",10,"Host","PC")
c1=.NetworkConnector~new; c1~connect(phone, sw~port(1), .NetworkConnector~copper)
c2=.NetworkConnector~new; c2~connect(host, sw~port(2), .NetworkConnector~copper)
out=phone~sendFrame("0200.5555.0002","voice-rtp")
call check out~pos("DELAYED")>0 | out~pos("deliver")>0 | out~pos("flood")>0, "phone voice traffic:" out
out=host~sendFrame("0200.5555.0001","host-data")
say "host frame:" out
router=.Router~new("EDGE")
rin=router~addInterface("GigabitEthernet0/0","0200.6666.0001","10.0.10.1","255.255.255.0",10)
rout=router~addInterface("GigabitEthernet0/1","0200.6666.0002","203.0.113.2","255.255.255.252",1)
router~addRoute("0.0.0.0","0.0.0.0","203.0.113.1","GigabitEthernet0/1")
router~enableNat("GigabitEthernet0/0","GigabitEthernet0/1")
trace=router~packetTest("10.0.10.50","203.0.113.80","tcp","GigabitEthernet0/0",443)
say trace
call check trace~pos("NAT inside->outside")>0 & trace~pos("203.0.113.2")>0, "host NAT overload to internet"
call check router~showNatTranslations~pos("10.0.10.50")>0, "nat translation table"
if fails=0 then say "SAMPLE CONFIG TESTS ALL PASS ("checks" checks)"
else do; say "SAMPLE CONFIG TESTS FAIL" fails "of" checks; exit 1; end
exit 0
check: procedure expose fails checks
  parse arg ok, name; checks=checks+1
  if ok then say "PASS" name; else do; say "FAIL" name; fails=fails+1; end
  return
::requires "CiscoSwitch.cls"
::requires "NetworkEndpoint.cls"
::requires "NetworkDevices.cls"
::requires "Aaa.cls"
::requires "WebGui.cls"
