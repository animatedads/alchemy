/* v1.8 CME overloadable */
sw=.CiscoSwitch~new
call check sw~cli(.array~of("enable","configure terminal","telephony-service"))~makeString("L")~pos("module not loaded")>0, "core without CME refused named"
svc=.TelephonyService~new
sw~registerCme(svc)
sw~cli(.array~of("end","configure terminal","interface Gi0/1","switchport voice vlan 20","switchport access vlan 10"))
phone=.PhoneEndpoint~new("P1","0011.2222.0001","10.0.20.50")
call check phone~boot(sw,1,svc)~pos("no option150")>0, "dhcp no option150 registering"
svc~setDhcpOption150("10.0.20.1"); svc~setIpSource("10.0.20.1")
call check phone~boot(sw,1,svc)~pos("cnf-files forgotten")>0, "create cnf-files forgotten"
sw~cli(.array~of("end","configure terminal","telephony-service","ephone-dn 1","create cnf-files"))
call check phone~boot(sw,1,svc)~pos("REGISTERED vlan 20")>0, "voice vlan mini-trunk registered"
call check phone~placeCall("1001")~pos("DSCP EF")>0, "qos trust dscp ef robot counters"
call check phone~hold~pos("hold")>0, "dual-line hold"
call check phone~transfer("1002")~pos("transferred")>0, "transfer"
sw~cli(.array~of("end","configure terminal","interface Gi0/2","switchport voice vlan 20","no cdp enable"))
p2=.PhoneEndpoint~new("P2","0011.2222.0002","10.0.10.50")
call check p2~boot(sw,2,svc)~pos("No CDP")>0, "no cdp data vlan registering"
sw~cli(.array~of("end","configure terminal","interface Gi0/3","power inline never"))
p3=.PhoneEndpoint~new("P3","0011.2222.0003","10.0.20.53")
call check p3~boot(sw,3,svc)~pos("POWER_DENIED")>0, "power inline never denied"
svc~setSviUp(.false)
p4=.PhoneEndpoint~new("P4","0011.2222.0004","10.0.20.54")
call check p4~boot(sw,1,svc)~pos("SVI down")>0, "ip source svi down unregistered"
svc~setSviUp(.true); svc~setMaxEphones(1)
p5=.PhoneEndpoint~new("P5","0011.2222.0005","10.0.20.55")
call check p5~boot(sw,1,svc)~pos("max-ephones")>0, "max-ephones reject"
svc2=.TelephonyService~new; svc2~setDhcpOption150("10.0.20.1")
svc2~setIpSource("10.0.20.1"); svc2~setAutoAssign(.true); svc2~generateCnf
p6=.PhoneEndpoint~new("P6","0011.2222.0006","10.0.20.56")
call check p6~boot(sw,1,svc2)~pos("CEO extension")>0, "auto assign CEO trap"
sw~registerCme(svc2)
sw~cli(.array~of("end","configure terminal","tftp-server brick-firmware.bin"))
p7=.PhoneEndpoint~new("P7","0011.2222.0007","10.0.20.57")
call check p7~boot(sw,1,svc2)~pos("bootloop")>0, "tftp firmware brick bootloop"
call check svc~onReload~pos("reload kills calls")>0, "reload kills calls"
sub=.LabCme~new; sub~setDhcpOption150("10.0.20.1"); sub~setIpSource("10.0.20.1"); sub~generateCnf
p8=.PhoneEndpoint~new("P8","0011.2222.0008","10.0.20.58")
call check p8~boot(sw,1,sub)~pos("subclass override")>0, "subclass assignDn overload"
sw~cli(.array~of("end","configure terminal","interface Gi0/4","switchport port-security","switchport port-security maximum 1","switchport port-security violation shutdown"))
sw~injectFrame("0011.2222.0001","ffff.ffff.ffff","Gi0/4",0,"ip")
d=sw~injectFrame("0011.9999.0001","ffff.ffff.ffff","Gi0/4",0,"ip")
call check sw~ifaceByName("Gi0/4")["errDisabled"], "port-security max1 phone+PC err-disable"
say "ALL PASS cme"
exit 0
check: procedure; parse arg cond, label
  if \cond then do; say "FAIL" label; exit 1; end
  say "ok" label; return
::class LabCme public subclass TelephonyService
::method assignDn
  use arg phone
  phone~extension="2000"
  return "2000 (lab subclass override)"
::requires "CiscoSwitch.cls"
::requires "Cme.cls"
