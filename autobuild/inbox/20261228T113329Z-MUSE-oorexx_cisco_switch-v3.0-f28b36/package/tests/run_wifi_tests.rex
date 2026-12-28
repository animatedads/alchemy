/* v2.0 model profiles + WiFi/WLC */
sw=.CiscoSwitch~new; sw~setModel("2960")
call check sw~cli(.array~of("enable","configure terminal","ip routing"))~makeString("L")~pos("Wrong model: 2960 is L2")>0, "2960 L2 gate"
sw~setModel("3560")
call check sw~cli(.array~of("ip routing"))~makeString("L")~pos("Wrong model")=0, "3560 L3 ip routing"
sw~setModel("5508")
call check sw~cli(.array~of("end","show version"))~makeString("L")~pos("AireOS 5508 non-IOS")>0, "aireos gate ios show"
aire=.AireOs5508~new
call check aire~cli("config wlan 1 CORP")~pos("AireOS syntax")>0, "aireos config wlan"
call check aire~cli("show wlan summary")~pos("CORP")>0, "aireos show wlan"
wlc=.Wlc9800~new
wlc~addWlan("CORP",20,"HQ"); wlc~addApGroup("HQ","CORP")
ap=.AccessPoint~new("AP1","0011.cccc.0001","10.0.0.11","local")
opts=.directory~new
opts["option43"]="f1040a000001"; opts["dns"]=""; opts["udpBlocked"]=.false
opts["clockSkew"]=0; opts["certValid"]=.true; opts["switchMode"]="access"; opts["group"]="HQ"
call check wlc~joinAp(ap,opts)~pos("tag soup")>0, "9800 missing tag broadcasts nothing"
wlc~setTag("AP1","HQ-TAG")
call check wlc~joinAp(ap,opts)~pos("CAPWAP joined via DHCP option43")>0, "capwap option43 hex join"
opts["option43"]=""; opts["dns"]="CISCO-CAPWAP-CONTROLLER"
call check wlc~joinAp(ap,opts)~pos("via DNS")>0, "capwap dns discovery"
opts["udpBlocked"]=.true
call check wlc~joinAp(ap,opts)~pos("UDP 5246/5247 blocked")>0, "capwap udp blocked"
opts["udpBlocked"]=.false; opts["clockSkew"]=9999
call check wlc~joinAp(ap,opts)~pos("DTLS fail")>0, "cert clock skew dtls"
opts["clockSkew"]=0
flex=.AccessPoint~new("AP2","0011.cccc.0002","10.0.0.12","flexconnect")
wlc~setTag("AP2","HQ-TAG")
call check wlc~joinAp(flex,opts)~pos("full bars, no traffic")>0, "flexconnect access mismatch"
opts["group"]="NOPE"
call check wlc~joinAp(ap,opts)~pos("invisible SSID")>0, "wlan ap group invisible"
call check wlc~rfPlan(ap,5,80)~pos("throughput")>0, "auto-rf interference"
call check ap~throughput<200, "auto-rf width penalty"
say "ALL PASS wifi"
exit 0
check: procedure; parse arg cond, label
  if \cond then do; say "FAIL" label; exit 1; end
  say "ok" label; return
::requires "CiscoSwitch.cls"
::requires "Wifi.cls"
