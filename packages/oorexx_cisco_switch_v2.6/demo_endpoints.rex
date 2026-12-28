/* demo_endpoints.rex - neighbours plug in, v0.5. Tom Dyer / Muse.
   An AlchemyOS4-like line and an S/370 3172-like station on one switch.
   VRYCFG *OFF drops the real port; *ON heals and relearns.
   Run: REXX_PATH=src rexx demo_endpoints.rex */
SW = .CiscoSwitch~new
SW~cli(.array~of("enable","configure terminal","hostname SWLAB", -
  "vlan 10","name SYSTEMS","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit","end"))

OS4 = .NetworkEndpoint~new("OS4LINE", "0200.0A0A.0001", "10.0.10.10", 10, -
  "AlchemyOS4", "Host")
MVS = .NetworkEndpoint~new("MVS3172", "0200.0B0B.0002", "10.0.10.20", 10, -
  "S/370 3172 station", "Host")

C1 = .NetworkConnector~new("os4-drop")
say C1~connect(OS4, SW~port(1), .NetworkConnector~fibre)
C2 = .NetworkConnector~new("mvs-drop")
say C2~connect(MVS, SW~port(2), .NetworkConnector~fibre)

say OS4~announce
say MVS~announce
say "--- ping OS4 -> MVS"
say OS4~ping(MVS~macAddress, MVS~ipAddress)
say OS4~ping(MVS~macAddress, MVS~ipAddress)
say "--- switch sees the neighbours"
do l over SW~cli(.array~of("show cdp neighbors detail","show mac address-table"))
  say l
end

say "--- VRYCFG *OFF OS4LINE"
say OS4~varyOff
say "port 1 linkState" SW~port(1)~linkState
do l over SW~cli(.array~of("show cdp neighbors","show mac address-table"))
  say l
end
say MVS~ping(OS4~macAddress, OS4~ipAddress)
say OS4~sendFrame(MVS~macAddress, "ip", "", MVS~ipAddress)

say "--- VRYCFG *ON OS4LINE"
say OS4~varyOn
say "port 1 linkState" SW~port(1)~linkState
say OS4~ping(MVS~macAddress, MVS~ipAddress)
say OS4~ping(MVS~macAddress, MVS~ipAddress)
do l over SW~cli(.array~of("show mac address-table")); say l; end
::requires "NetworkEndpoint.cls"
