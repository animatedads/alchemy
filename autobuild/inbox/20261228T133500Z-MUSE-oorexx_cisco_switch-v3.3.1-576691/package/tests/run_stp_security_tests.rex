/* v1.4 STP/security/SPAN/HSRP witnesses */
call testRootPrimary
call testRootGuard
call testBlocked
call testArp
call testSnoopDai
call testSpan
call testCefDefaultTimestamps
call testHsrp
call testLinkLossStpRole
say "ALL PASS stp-security"
exit 0
check: procedure; parse arg cond, label
  if \cond then do; say "FAIL" label; exit 1; end
  say "ok" label; return
testRootPrimary: procedure
  A=.CiscoSwitch~new; B=.CiscoSwitch~new
  A~cli(.array~of("enable","configure terminal","hostname RA",-
    "spanning-tree vlan 1 priority 8192"))
  B~cli(.array~of("enable","configure terminal","hostname RB",-
    "spanning-tree vlan 1 priority 8192",-
    "spanning-tree vlan 1 root primary"))
  /* relative: current root pri seen locally 8192 -> 4096, not fixed 24576 */
  call check B~stpPriorityFor(1)=4096, "root primary relative trap"
  call check B~cli(.array~of("enable","show spanning-tree summary"))~makeString("L")~pos("STP summary")>0, "stp modes summary"
  call check B~cli(.array~of("enable","configure terminal","spanning-tree mode mst"))~makeString("L")~pos("mst refused")>0, "mst refused named"
  return
testRootGuard: procedure
  A=.CiscoSwitch~new; B=.CiscoSwitch~new
  A~cli(.array~of("enable","configure terminal","hostname GA",-
    "spanning-tree vlan 1 priority 4096",-
    "interface Gi0/1","switchport mode trunk"))
  B~cli(.array~of("enable","configure terminal","hostname GB",-
    "spanning-tree vlan 1 priority 32768",-
    "interface Gi0/1","switchport mode trunk","spanning-tree guard root"))
  c=.NetworkConnector~new; c~connect(A~port(1),B~port(1),.NetworkConnector~fibre)
  out=B~cli(.array~of("enable","show spanning-tree"))~makeString("L")
  call check out~pos("BKN*")>0, "guard root BKN* root-inconsistent"
  d=B~injectFrame("0011.2233.4401","ffff.ffff.ffff","Gi0/1",1,"ip")
  call check d~pos("DROP")>0, "root-inconsistent drops data"
  return
testBlocked: procedure
  A=.CiscoSwitch~new; B=.CiscoSwitch~new; C=.CiscoSwitch~new
  do sw over .array~of(A,B,C)
    sw~cli(.array~of("enable","configure terminal","interface Gi0/1","switchport mode trunk","interface Gi0/2","switchport mode trunk"))
  end
  A~cli(.array~of("enable","configure terminal","spanning-tree vlan 1 priority 4096"))
  c1=.NetworkConnector~new; c1~connect(A~port(1),B~port(1),.NetworkConnector~fibre)
  c2=.NetworkConnector~new; c2~connect(B~port(2),C~port(1),.NetworkConnector~fibre)
  c3=.NetworkConnector~new; c3~connect(C~port(2),A~port(2),.NetworkConnector~fibre)
  out=C~cli(.array~of("enable","show spanning-tree blockedports"))~makeString("L")||B~cli(.array~of("enable","show spanning-tree blockedports"))
  call check out~pos("alternate")>0, "blockedports lists alternate"
  return
testArp: procedure
  sw=.CiscoSwitch~new
  sw~injectFrame("0011.2233.4455","ffff.ffff.ffff","Gi0/1",0,"arp","10.0.0.5","10.0.0.1",0)
  call check sw~cli(.array~of("enable","show ip arp"))~makeString("L")~pos("10.0.0.5")>0, "arp table learned"
  sw~cli(.array~of("enable","clear arp-cache"))
  call check sw~cli(.array~of("enable","show ip arp"))~makeString("L")~pos("10.0.0.5")=0, "arp clear"
  sw~cli(.array~of("enable","configure terminal","interface Gi0/5",-
    "switchport port-security","switchport port-security mac-address sticky"))
  sw~injectFrame("0011.aaaa.0001","ffff.ffff.ffff","Gi0/5",0,"ip")
  call check sw~cli(.array~of("end","show running-config"))~makeString("L")~pos("sticky 0011.AAAA.0001")>0, "sticky into running-config"
  return
testSnoopDai: procedure
  sw=.CiscoSwitch~new
  sw~cli(.array~of("enable","configure terminal","ip dhcp snooping",-
    "ip dhcp snooping vlan 1","ip arp inspection vlan 1"))
  d=sw~injectFrame("0011.0000.0001","0011.0000.0002","Gi0/1",0,"udp","10.0.0.1","10.0.0.2",68,64,"dhcp-offer:10.0.0.50")
  call check d~pos("dhcp-snooping-untrusted")>0, "snooping untrusted uplink starves"
  sw~cli(.array~of("enable","configure terminal","interface Gi0/1","ip dhcp snooping trust"))
  d=sw~injectFrame("0011.0000.0001","0011.0000.0002","Gi0/1",0,"udp","10.0.0.1","10.0.0.2",68,64,"dhcp-ack:10.0.0.50")
  call check d~pos("DROP")=0, "trusted uplink dhcp ack passes"
  call check sw~cli(.array~of("enable","show ip dhcp snooping"))~makeString("L")~pos("10.0.0.50")>0, "binding learned"
  d=sw~injectFrame("0011.9999.9999","ffff.ffff.ffff","Gi0/2",0,"arp","10.0.0.99","10.0.0.1",0)
  call check d~pos("dai-invalid-arp")>0, "DAI static server disappears"
  sw~cli(.array~of("end","configure terminal",-
    "ip arp inspection binding 0011.9999.9999 vlan 1 10.0.0.99 interface Gi0/2"))
  d=sw~injectFrame("0011.9999.9999","ffff.ffff.ffff","Gi0/2",0,"arp","10.0.0.99","10.0.0.1",0)
  call check d~pos("dai-invalid")=0, "DAI binding restores server"
  return
testSpan: procedure
  sw=.CiscoSwitch~new
  sw~cli(.array~of("enable","configure terminal",-
    "monitor session 1 source interface Gi0/1",-
    "monitor session 1 destination interface Gi0/2",-
    "monitor session 1 destination file /tmp/span14.pcap"))
  call check sw~cli(.array~of("enable","show monitor"))~makeString("L")~pos("normal traffic stopped")>0, "span show"
  d=sw~injectFrame("0011.0000.0001","ffff.ffff.ffff","Gi0/2",0,"ip")
  call check d~pos("span-destination")>0, "span destination stops normal"
  sw~injectFrame("0011.0000.0001","ffff.ffff.ffff","Gi0/1",0,"ip","10.0.0.1","10.0.0.2",80)
  out=sw~cli(.array~of("enable","configure terminal","no monitor session 1"))~makeString("L")
  call check out~pos("Monitor session 1 removed")>0, "span stop writes pcap"
  call check .Pcap~show("/tmp/span14.pcap")~pos("frames 1")>0, "mirrored capture pcap"
  return
testCefDefaultTimestamps: procedure
  sw=.CiscoSwitch~new
  sw~cli(.array~of("enable","configure terminal","interface Vlan1","ip address 10.0.0.1 255.255.255.0","exit","ip default-gateway 10.0.0.254"))
  call check sw~cli(.array~of("enable","show ip cef"))~makeString("L")~pos("10.0.0.0")>0, "cef table"
  sw~cli(.array~of("enable","configure terminal","ip default-gateway 10.0.0.253"))
  call check sw~cli(.array~of("enable","show ip cef"))~makeString("L")~pos("diverged")>0, "cef vs route divergence"
  sw~cli(.array~of("end","clear ip cef"))
  call check sw~cli(.array~of("enable","show ip cef"))~makeString("L")~pos("diverged")=0, "cef refresh"
  sw~cli(.array~of("enable","configure terminal","interface Gi0/3","description UPLINK","switchport access vlan 20"))
  sw~cli(.array~of("end","configure terminal","default interface Gi0/3"))
  rc=sw~cli(.array~of("enable","show running-config"))~makeString("L")
  call check rc~pos("UPLINK")=0, "default interface wipe"
  sw~cli(.array~of("end","configure terminal","service timestamps log datetime msec",-
    "interface Gi0/4","shutdown"))
  call check sw~cli(.array~of("enable","show logging buffered"))~makeString("L")~pos("Jan")>0, "service timestamps verbose"
  return
testHsrp: procedure
  A=.CiscoSwitch~new; B=.CiscoSwitch~new
  A~cli(.array~of("enable","configure terminal","hostname HA",-
    "interface Gi0/1","switchport mode trunk","standby 1 ip 10.0.0.254","standby 1 priority 110"))
  B~cli(.array~of("enable","configure terminal","hostname HB",-
    "interface Gi0/1","switchport mode trunk","standby 1 ip 10.0.0.254","standby 1 priority 100"))
  c=.NetworkConnector~new; c~connect(A~port(1),B~port(1),.NetworkConnector~fibre)
  call check A~cli(.array~of("enable","show standby brief"))~makeString("L")~pos("Active")>0, "hsrp active"
  call check B~cli(.array~of("enable","show standby brief"))~makeString("L")~pos("Standby")>0, "hsrp standby"
  A~cli(.array~of("end","configure terminal","interface Gi0/1","shutdown"))
  call check B~cli(.array~of("enable","show standby brief"))~makeString("L")~pos("Active")>0, "hsrp failover on fault/shutdown"
  return
testLinkLossStpRole: procedure
  /* Gemini-spotted v2.1 cosmetic: STP role must flip disabled on
     link loss (fault, shutdown, varyOff), restore on heal, and
     show spanning-tree must agree with show link. */
  A=.CiscoSwitch~new; B=.CiscoSwitch~new
  A~cli(.array~of("enable","configure terminal","hostname LA",-
    "interface Gi0/1","switchport mode trunk"))
  B~cli(.array~of("enable","configure terminal","hostname LB",-
    "interface Gi0/22","switchport mode trunk"))
  bridge=.NetworkConnector~new
  bridge~connect(A~port(1),B~port(22),.NetworkConnector~fibre)
  out=A~cli(.array~of("enable","show link Gi0/1"))~makeString("L")
  call check out~pos("STP role designated forwarding")>0, "stp role forwarding healthy"
  bridge~injectFault("link-down")
  out=A~cli(.array~of("enable","show link Gi0/1"))~makeString("L")
  call check out~pos("is notconnect")>0, "link-down fault notconnect"
  call check out~pos("STP role disabled disabled")>0, "stp role disabled on link-down fault"
  call check out~pos("designated forwarding")=0, "no designated forwarding on dead link"
  out=A~cli(.array~of("enable","show spanning-tree interface Gi0/1"))~makeString("L")
  call check out~pos("disabled")>0 & out~pos("forwarding")=0, "show spanning-tree disabled on fault"
  bridge~clearFault("link-down")
  out=A~cli(.array~of("enable","show link Gi0/1"))~makeString("L")
  call check out~pos("STP role designated forwarding")>0, "stp role restored on heal"
  B~cli(.array~of("enable","configure terminal","interface Gi0/22","shutdown"))
  out=A~cli(.array~of("enable","show link Gi0/1"))~makeString("L")
  call check out~pos("is notconnect")>0 & out~pos("STP role disabled disabled")>0, -
    "peer shutdown notconnect + stp disabled"
  B~cli(.array~of("enable","configure terminal","interface Gi0/22","no shutdown"))
  A~cli(.array~of("enable","configure terminal","interface Gi0/1","shutdown"))
  out=A~cli(.array~of("enable","show link Gi0/1"))~makeString("L")
  call check out~pos("STP role disabled disabled")>0, "local shutdown stp disabled"
  A~cli(.array~of("enable","configure terminal","interface Gi0/1","no shutdown"))
  out=A~cli(.array~of("enable","show link Gi0/1"))~makeString("L")
  call check out~pos("STP role designated forwarding")>0, "stp role restored after no shutdown"
  C=.CiscoSwitch~new
  C~cli(.array~of("enable","configure terminal","hostname LC",-
    "interface Gi0/3","switchport mode access","switchport access vlan 10"))
  ep=.NetworkEndpoint~new("OS4LINE","0011.2233.4455","10.0.0.5",10,"IBM i","Host")
  conn=.NetworkConnector~new
  conn~connect(C~port(3),ep,.NetworkConnector~copper)
  ep~varyOff
  out=C~cli(.array~of("enable","show link Gi0/3"))~makeString("L")
  call check out~pos("STP role disabled disabled")>0, "varyOff stp disabled"
  out=C~cli(.array~of("enable","show spanning-tree interface Gi0/3"))~makeString("L")
  call check out~pos("disabled")>0 & out~pos("forwarding")=0, "show spanning-tree disabled on varyOff"
  ep~varyOn
  out=C~cli(.array~of("enable","show link Gi0/3"))~makeString("L")
  call check out~pos("STP role designated forwarding")>0, "varyOn stp forwarding restored"
  return
::requires "CiscoSwitch.cls"
::requires "NetworkEndpoint.cls"
::requires "Pcap.cls"
