/* TwoSites.cls - the test network. Head office: switch HQ, VLAN 10,
   10.0.10.0/24, controller DC1, machine PC1. Branch: switch BR, VLAN 20,
   10.0.20.0/24, controller DC2, machine PC2. Router R1 between them.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::class TwoSites public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-28"
::attribute lab
::attribute router
::attribute hq
::attribute br
::attribute cables
::attribute pc1
::attribute pc2
::method init
  expose lab router hq br cables pc1 pc2
  cables = .directory~new
  hq = self~switch("HQ", 10); br = self~switch("BR", 20)
  router = .Router~new("R1")
  r1 = router~addInterface("Gi0/0", "0200.2222.0001", "10.0.10.1", "255.255.255.0", 10)
  r2 = router~addInterface("Gi0/1", "0200.2222.0002", "10.0.20.1", "255.255.255.0", 20)
  self~cable("hq-router", r1, hq, 1); self~cable("br-router", r2, br, 1)
  lab = .AdLab~new("corp.example")
  dc1 = lab~firstController("DC1", "0200.0000.0011", "10.0.10.11", 10, "Lab-Admin-1", "10.0.10.1", , "HQ")
  self~cable("dc1", dc1, hq, 2)
  dc2 = lab~nextController("DC2", "0200.0000.0021", "10.0.20.21", 20, "DC1", "10.0.20.1", , "BRANCH")
  self~cable("dc2", dc2, br, 2)
  e1 = .TcpEndpoint~new("PC1", "0200.0000.0051", "10.0.10.51", 10, "PC", "Host"); self~cable("pc1", e1, hq, 3)
  e2 = .TcpEndpoint~new("PC2", "0200.0000.0052", "10.0.20.52", 20, "PC", "Host"); self~cable("pc2", e2, br, 3)
  pc1 = lab~member(e1, "10.0.10.11", "10.0.10.1", , "HQ")
  pc2 = lab~member(e2, "10.0.20.21", "10.0.20.1", , "BRANCH")
::method switch private
  use arg name, vlan
  sw = .CiscoSwitch~new
  cmds = .array~of("enable", "configure terminal", "hostname" name, "vlan" vlan, "name SITE", "exit")
  do i = 1 to 4; cmds~appendAll(.array~of("interface GigabitEthernet0/" || i, "switchport access vlan" vlan, "no shutdown", "exit")); end
  cmds~append("end")
  sw~cli(cmds)
  return sw
::method cable private
  expose cables
  use arg name, end1, sw, port
  c = .NetworkConnector~new(name)
  r = c~connect(end1, sw~port(port), .NetworkConnector~fibre)
  if r~left(1) = "%" then raise syntax 93.900 array(r)
  cables[name] = c
::method cut
  expose cables
  use arg name
  return cables[name]~injectFault("link-down", "")
::method mend
  expose cables
  use arg name
  return cables[name]~clearFault("")
::requires "AdLab.cls"
::requires "CiscoSwitch.cls"
::requires "NetworkDevices.cls"
