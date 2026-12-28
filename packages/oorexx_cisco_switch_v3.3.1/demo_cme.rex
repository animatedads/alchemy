/* Demo: CME subclass overloading assignDn */
svc=.LabCme~new
sw=.CiscoSwitch~new
say sw~registerCme(svc)
sw~cli(.array~of("enable","configure terminal","interface Gi0/1","switchport voice vlan 20"))
svc~setDhcpOption150("10.0.20.1"); svc~setIpSource("10.0.20.1")
say sw~cli(.array~of("end","configure terminal","telephony-service","create cnf-files"))~makeString("L")
phone=.PhoneEndpoint~new("PHONE1","0011.2222.3333","10.0.20.50")
say phone~boot(sw,1,svc)
say sw~cli(.array~of("end","show telephony-service"))~makeString("L")
exit 0
::class LabCme public subclass TelephonyService
::method assignDn
  use arg phone
  phone~extension="2000"
  return "2000 (lab subclass override)"
::requires "CiscoSwitch.cls"
::requires "Cme.cls"
