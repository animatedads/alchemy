/* Cme.cls - optional CME overloadable class set, v1.8.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Switch core knows only registerCme + handle/showTelephony hook.
   Subclass TelephonyService and override registerPhone,
   generateCnf, assignDn, firmwareLoad to change behaviour. */

::class EphoneDn public
::method init
  expose number extension
  use arg number, extension
::method number; expose number; return number
::method extension; expose extension; return extension

::class Ephone public
::method init
  expose number mac dn state
  use arg number, mac
  dn = .nil; state = "UNREGISTERED"
::method number; expose number; return number
::method mac; expose mac; return mac
::method dn; expose dn; return dn
::method "dn="; expose dn; use arg dn
::method state; expose state; return state
::method "state="; expose state; use arg state

::class CnfFileGenerator public
::method generate
  use arg service
  return "CNF files generated for" service~ephones~items "ephones"

::class TftpServer public
::method init
  expose files brickFirmware
  files = .directory~new; brickFirmware = .false
::method addFile
  expose files brickFirmware; use arg name
  files[name] = 1
  if name~pos("brick") > 0 then brickFirmware = .true
  return "tftp-server" name
::method brickFirmware; expose brickFirmware; return brickFirmware

::class PhoneEndpoint public subclass NetworkEndpoint
::method init
  expose pcMac state extension callState packets dscp bootCount
  use arg name, mac, ip
  self~init:super(name, mac, ip, 1, "IP Phone", "Phone PC-port")
  pcMac = ""; state = "Registering"; extension = ""
  callState = "idle"; packets = 0; dscp = "EF"; bootCount = 0
::method state; expose state; return state
::method "state="; expose state; use arg state
::method extension; expose extension; return extension
::method "extension="; expose extension; use arg extension
::method callState; expose callState; return callState
::method packets; expose packets; return packets
::method bootCount; expose bootCount; return bootCount
::method setPcMac; expose pcMac; use arg pcMac
::method pcMac; expose pcMac; return pcMac
::method placeCall
  expose callState packets
  use arg target
  callState = "connected" target
  packets = packets + 100
  return "call connected" target "DSCP EF packets" packets "robot-voice counters fine"
::method hold
  expose callState
  callState = "hold"
  return "call on hold (dual-line)"
::method transfer
  expose callState
  use arg target
  callState = "transferred" target
  return "call transferred to" target
::method boot
  /* boot(switch, portNumber, service): CDP voice vlan, DHCP
     option150, PoE, firmware. Returns named state. */
  expose state bootCount
  use arg sw, portNum, service
  bootCount = bootCount + 1
  f = sw~ifaceByName("GigabitEthernet0/"portNum)
  poe = sw~poeVerdict(f, 15)
  if poe~pos("POWER_DENIED") > 0 then do
    state = "POWER_DENIED"
    return poe
  end
  if service~firmwareLoad(self) = "brick" then do
    state = "bootloop"
    return "% Phone firmware brick: bootloop (TFTP image corrupt)"
  end
  if f["voiceVlan"] > 0, \f["cdpEnabled"] then do
    state = "Registering"
    return "% No CDP: phone in data VLAN" f["vlan"] -
      "wrong DHCP, no option150, Registering"
  end
  vlan = f["vlan"]
  if f["voiceVlan"] > 0 then vlan = f["voiceVlan"]
  if service~dhcpOption150 = "" then do
    state = "Registering"
    return "% DHCP no option150 on VLAN" vlan "; Registering"
  end
  return service~registerPhone(self, sw, vlan)

::class TelephonyService public
::method init
  expose maxEphones maxDn ipSource autoAssign cnfGenerated -
    ephones dns tftp dhcpOption150 cnfGenerator sviUp
  maxEphones = 24; maxDn = 48; ipSource = ""
  autoAssign = .false; cnfGenerated = .false
  ephones = .directory~new; dns = .directory~new
  tftp = .TftpServer~new; dhcpOption150 = ""
  cnfGenerator = .CnfFileGenerator~new; sviUp = .true
::method ephones; expose ephones; return ephones
::method dns; expose dns; return dns
::method dhcpOption150; expose dhcpOption150; return dhcpOption150
::method setDhcpOption150
  expose dhcpOption150; use arg dhcpOption150
::method setMaxEphones; expose maxEphones; use arg maxEphones
::method setIpSource; expose ipSource; use arg ipSource
::method setAutoAssign; expose autoAssign; use arg autoAssign
::method setSviUp; expose sviUp; use arg sviUp
::method generateCnf
  expose cnfGenerated cnfGenerator
  cnfGenerated = .true
  return cnfGenerator~generate(self)
::method assignDn
  expose dns autoAssign
  use arg phone
  if autoAssign then do
    /* trap: first auto-assigned DN is the CEO extension */
    if \dns~hasIndex(1) then dns[1] = .EphoneDn~new(1, "1000")
    phone~extension = "1000"
    return "1000 (auto-assign CEO extension trap)"
  end
  do n over dns~allIndexes~sort
    phone~extension = dns[n]~extension
    return dns[n]~extension
  end
  return ""
::method firmwareLoad
  expose tftp
  use arg phone
  if tftp~brickFirmware then return "brick"
  return "ok"
::method registerPhone
  expose ephones maxEphones cnfGenerated ipSource sviUp
  use arg phone, sw, vlan
  if \cnfGenerated then do
    phone~state = "UNREGISTERED"
    return "% create cnf-files forgotten: nothing changes, phone UNREGISTERED"
  end
  if ipSource = "" | \sviUp then do
    phone~state = "UNREGISTERED"
    return "% ip source-address SVI down/unset: all UNREGISTERED"
  end
  if ephones~items >= maxEphones then do
    phone~state = "UNREGISTERED"
    return "% max-ephones" maxEphones "reached: phone rejected"
  end
  n = ephones~items + 1
  ep = .Ephone~new(n, phone~macAddress)
  ep~state = "REGISTERED"
  ephones[n] = ep
  ext = self~assignDn(phone)
  phone~state = "REGISTERED"
  return "Phone REGISTERED vlan" vlan "extension" ext "via option150" -
    self~dhcpOption150
::method onReload
  expose ephones
  do n over ephones~allIndexes
    ephones[n]~state = "UNREGISTERED"
  end
  return "reload kills calls: all ephones UNREGISTERED"
::method handle
  expose maxEphones ipSource tftp ephones dns
  use arg pat, toks, sw
  select
    when pat = "telephony-service" then -
      return "telephony-service max-ephones" maxEphones -
        "ip source-address" ipSource
    when pat = "create cnf-files" then return self~generateCnf
    when pat = "tftp-server *" then return tftp~addFile(toks[2])
    when pat = "ephone *" then do
      n = toks[2]
      ephones[n] = .Ephone~new(n, "")
      return "ephone" n
    end
    when pat = "ephone-dn *" then do
      n = toks[2]
      dns[n] = .EphoneDn~new(n, "10"right(n,2,"0"))
      return "ephone-dn" n "extension" dns[n]~extension
    end
    otherwise return "% CME unhandled" pat
  end
::method showTelephony
  expose ephones dns maxEphones ipSource cnfGenerated
  o = "Telephony-service max-ephones" maxEphones -
    "ip source-address" ipSource "cnf-files" cnfGenerated
  do n over ephones~allIndexes~sort
    o = o || "0a"x || "ephone" n ephones[n]~mac ephones[n]~state
  end
  do n over dns~allIndexes~sort
    o = o || "0a"x || "ephone-dn" n "extension" dns[n]~extension
  end
  return o

::requires "NetworkEndpoint.cls"
