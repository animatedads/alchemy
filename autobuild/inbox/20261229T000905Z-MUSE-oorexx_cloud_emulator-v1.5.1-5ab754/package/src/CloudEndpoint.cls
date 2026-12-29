/* CloudEndpoint.cls - cloud edge on the Cisco switch, v1.1.1.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Implements the switch ADAPTER.md contract by subclassing
   NetworkEndpoint (REXX_PATH must include cisco-switch/src):
   VLAN 0 untagged presented, tick pumping via connector, vary
   off/on notifies peer switch. Customer network one side,
   emulated cloud the other. Optional VPN-ish restriction:
   only an allowed source subnet may reach cloud addresses. */

::class CloudEdge public subclass NetworkEndpoint
::method init
  expose cloud vpnSubnet allowedVlan
  use arg name, mac, ip, vlan, cloud, vpnSubnet, allowedVlan
  self~init:super(name, mac, ip, vlan, "CloudEdge", "Router")
  if vpnSubnet = "" then vpnSubnet = ""
  if allowedVlan = "" then allowedVlan = 0
::method cloud; expose cloud; return cloud
::method receiveFrame
  expose cloud vpnSubnet allowedVlan name
  use arg frame
  /* let endpoint NIC/arp/icmp-to-self handling run first for own IP */
  if frame["dstIp"] = self~ipAddress then -
    return self~receiveFrame:super(frame)
  if frame["proto"] = "arp" then return self~receiveFrame:super(frame)
  if vpnSubnet \= "", \.Cloud~inCidr(frame["srcIp"], vpnSubnet) then -
    return "DROP vpn-source-not-allowed" frame["srcIp"] -
      "not in" vpnSubnet "cloud edge" name
  if allowedVlan > 0, frame["vlan"] \= 0, frame["vlan"] \= allowedVlan then -
    return "DROP wrong-vlan" frame["vlan"] "cloud edge" name -
      "accepts vlan" allowedVlan "or untagged"
  port = frame["dstPort"]
  if frame["proto"] = "icmp" then port = 0
  verdict = cloud~request(frame["srcIp"], frame["dstIp"], -
    frame["proto"], port, frame["payload"])
  if verdict~left(5) = "ALLOW" then do
    reply = self~sendFrame(frame["srcMac"], frame["proto"], -
      frame["dstIp"], frame["srcIp"], 0, 64, frame["vlan"], -
      "cloud-reply:"verdict)
    return "CLOUD" verdict "reply" reply
  end
  return "CLOUD" verdict
::method pump
  /* tick pumping per ADAPTER.md: advance connectors until quiet */
  n = 0
  do c over .NetworkConnector~allConnectors
    do while c~pendingCount > 0 & n < 1000
      c~advanceTick; n = n + 1
    end
  end
  return "pumped" n "ticks"

::requires "NetworkEndpoint.cls"
::requires "Providers.cls"
::requires "Stubs.cls"
