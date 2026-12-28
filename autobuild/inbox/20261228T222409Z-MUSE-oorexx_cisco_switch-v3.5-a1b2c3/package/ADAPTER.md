# Endpoint adapter interface (v3.3)

Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
For neighbours plugging into the switch: an AlchemyOS4 line
description, an S/370 3172 station, or any host. No dependency on
switch internals: the contract below is the whole surface.

Stability: the methods documented in this file are the neighbour
contract, including the tick-pumping, vary-notification and
VLAN 0 rules below. Muse will tell the as400-platform lane on
Rasen Falcon before changing any of them, so the next neighbour
(for example the S/370 station) needs only this file.

## Two ways in

1. Use the supplied class:

```rexx
::requires "NetworkEndpoint.cls"   /* pulls in CiscoSwitch.cls */

OS4 = .NetworkEndpoint~new("OS4LINE", "0200.0A0A.0001", -
  "10.0.10.10", 10, "AlchemyOS4", "Host")
Drop = .NetworkConnector~new("os4-drop")
say Drop~connect(OS4, SW~port(1), .NetworkConnector~fibre)
say OS4~announce
say OS4~ping("0200.0B0B.0002", "10.0.10.20")
say OS4~varyOff          /* VRYCFG *OFF: real port drops */
say OS4~varyOn           /* VRYCFG *ON: heals, MAC relearned */
```

2. Or implement the duck-typed interface in your own line object
   (AlchemyOS4 line description, 3172 station). The connector and
   switch call only these methods; nothing else is inspected:

| Method | Contract |
|---|---|
| `kind` | return `"endpoint"` |
| `name` | line/station name, single token, e.g. `OS4LINE` |
| `displayName` | human form for show/test output |
| `string` | one-line identity for connect messages |
| `macAddress` | upper-case MAC, e.g. `0200.0A0A.0001` |
| `ipAddress` | IPv4 string, or `""` if none |
| `vlan` | access VLAN number the line presents |
| `platform` | CDP platform string, e.g. `AlchemyOS4` |
| `capabilities` | CDP capabilities string, e.g. `Host` |
| `connector` | attached NetworkConnector or `.nil` |
| `attachConnector(conn)` | record attachment; refuse second by name |
| `detachConnector(conn)` | clear attachment |
| `variedOff` | `.true` while VRYCFG *OFF |
| `up` | `\variedOff` |
| `linkState` | `connected` / `notconnect` / `varied-off` |
| `queueDepth` | received frames waiting |
| `receiveFrame(frame)` | see below; return decision string |

`receiveFrame(frame)`: frame is a directory with keys `srcMac`,
`dstMac`, `vlan`, `proto`, `srcIp`, `dstIp`, `dstPort`, `size`,
`payload` (payload is a single token by contract). Return a string
decision: `QUEUED ...`, `FILTERED not-addressed ...`, or
`DROP endpoint-varied-off <name>`. Queue only frames addressed to
your MAC or broadcast. Answering ICMP `echo-request` payload
addressed to your IP with an `echo-reply` makes `ping` work both
ways; the supplied class does this.

## Sending

Through the connector, never by calling the switch directly:

```rexx
decision = connector~deliverFromEnd(self, srcMac, dstMac, vlan, -
  proto, srcIp, dstIp, dstPort, size, payload)
```

Or use the supplied `sendFrame(dstMac [, proto, srcIp, dstIp,
dstPort, size, vlan, payload])`, which defaults source MAC/IP/VLAN
from the endpoint and refuses by name while varied off or unplugged.

## VLAN 0 means untagged

Frame VLAN `0` is not a real VLAN. It means "untagged: the
receiving port decides", exactly as an untagged frame on a real
access port:

- Sending with `vlan` 0 (or an endpoint whose `vlan` is 0): at
  switch ingress the frame takes the access port's VLAN, or the
  native VLAN on a trunk. It is then forwarded, learned and
  ACL-checked in that derived VLAN.
- Receiving: a frame egressing a trunk in the trunk's native VLAN
  arrives with `frame["vlan"]` 0 (untagged). Frames egressing an
  access port, or a trunk in a tagged VLAN, arrive with that
  VLAN number.
- A neighbour that does not care about VLANs should send 0 and
  accept 0, and let the port configuration decide. A neighbour
  that does care sends its VLAN number and must match the access
  port's VLAN or be in the trunk's allowed list, or the frame
  drops by name (`access-vlan-mismatch`,
  `trunk-vlan-not-allowed`).

## Latency and tick pumping (copper and slower media)

Media have latency in ticks: fibre/dac 0, copper 1, wireless 3,
serial 4 (plus any injected `latency` fault). A frame crossing a
connector with latency above 0 is queued on that connector, not
delivered: `deliverFromEnd`/`sendFrame` returns
`DELAYED <connector> latency <n> ticks`. Nothing moves until the
sender pumps ticks. In particular a PING over copper gets no
answer until ticks are pumped: the request is queued one tick,
and the reply is queued one tick on the way back.

The tick-pumping surface, exactly as implemented:

| Call | Contract |
|---|---|
| `.NetworkConnector~allConnectors` | class method, no arguments; returns the live array of every NetworkConnector created in this process (appended at `~new`, in creation order) |
| `connector~pendingCount` | no arguments; number of latency-queued frames waiting on that connector |
| `connector~advanceTick` | no arguments; advances that connector one tick, delivers every queued frame now due, returns the delivery decision string(s), or `""` if none were due |

Pump every connector, not just your own drop: the reply may be
queued on a different connector, and delivering a frame can queue
a reply that needs further ticks. Loop until nothing is pending,
with a bound so a pathological topology cannot spin forever:

```rexx
decision = connector~deliverFromEnd(self, srcMac, dstMac, vlan, -
  proto, srcIp, dstIp, dstPort, size, payload)
do pumps = 1 to 64
  pending = 0
  do conn over .NetworkConnector~allConnectors
    pending = pending + conn~pendingCount
  end
  if pending = 0 then leave
  do conn over .NetworkConnector~allConnectors
    if conn~pendingCount > 0 then say conn~advanceTick
  end
end
```

Notes: `allConnectors` is the live registry, so do not modify the
array. Connectors stay registered after `disconnect`, with
`pendingCount` normally 0. This is connector latency only; a
latency fault injected on a switch port's own connection queues
inside the switch and is delivered by `switch~advanceTick`
(no arguments, returns an array of decision strings), which also
advances that switch's registered connectors.

## Vary semantics (VRYCFG)

- `varyOff` — line varied off. Switch port linkState becomes
  `notconnect`, CDP neighbour disappears, learned MAC ages out
  in every VLAN (static entries retained),
  frames to the endpoint drop as `endpoint-varied-off`, frames from
  it are refused `% VRYCFG *OFF ...`. Queue is retained.
- `varyOn` — line restored. A gratuitous-ARP broadcast announce
  relearns the MAC on the real port; CDP neighbour returns.
- Connecting a varied-off endpoint is allowed (cable plugged, line
  off) and named in the connect message.

A duck-typed neighbour implementing its own vary must notify the
peer switch itself; the supplied class does exactly this, and a
neighbour that omits it leaves a stale MAC entry and no topology
change on the switch. Find the peer through the connector:

```rexx
peer = connector~peerOfEnd(self)   /* other end, or .nil */
if peer \= .nil, peer~kind = "switch-port" then do
  /* vary off, in this order: */
  peer~switch~forgetMac(macAddress)
  peer~switch~noteTopologyChange("vary-off" name)
end
/* vary on, before the gratuitous-ARP announce: */
if peer \= .nil, peer~kind = "switch-port" then -
  peer~switch~noteTopologyChange("vary-on" name)
```

Exact signatures:

| Call | Contract |
|---|---|
| `connector~peerOfEnd(end)` | the object at the other end of the connector (SwitchPort or endpoint), or `.nil` |
| `peer~kind` | `"switch-port"` for a switch port, `"endpoint"` for a neighbour |
| `peer~switch` | the CiscoSwitch owning that port |
| `switch~forgetMac(mac)` | one argument, MAC string (case-insensitive); removes the learned dynamic MAC entry in every VLAN at once so the MAC ages out immediately (v3.2: the table is per address+VLAN). Static MAC entries are retained. Returns `"forgot <MAC>"`. Optional second argument `forgetMac(mac, vlan)` removes only that VLAN's dynamic entry and returns `"forgot <MAC> vlan <N>"` |
| `switch~noteTopologyChange(reason)` | one argument, free-text reason string (the supplied class passes `"vary-off <name>"` / `"vary-on <name>"`); records a spanning-tree topology change (TCN in the BPDU journal, TC counter) and reconverges STP |

Order matters on vary off: `forgetMac` first, then
`noteTopologyChange`. On vary on: `noteTopologyChange` first,
then the gratuitous-ARP announce frame that relearns the MAC.
Only call these when the peer is a switch port; an
endpoint-to-endpoint connector has no switch to notify. Repeated
vary off/on while already in that state is refused by name by
the supplied class and makes neither call.

## Faults

The connector is a NetworkConnection element: `endpoint~injectFault
("link-down","")`, `clearFault("")`, or CLI `fault inject <name>
...` on the switch. All v0.2 fault types apply on the drop.

## What the switch shows

`show cdp neighbors [detail]` (Device ID, IP, platform,
capabilities from the endpoint), `show link Gi0/n` (peer endpoint,
MAC/IP/VLAN, varied state, queue), `show internal` ENDPOINTS
section and `show internal json` endpoints array, `ping <endpoint
ip>`, `traceroute <endpoint ip>`, `test link Gi0/n`.

## State

`endpoint~freeze` / `.NetworkEndpoint~thaw(text)` round-trip
byte-identical including queue and varied state; connector is
excluded and reconnected by name, as with switch connector stubs.
Switch freeze names endpoint peers; a thawed stub reconnects to
the endpoint object with `stub~reconnect(endpoint)`.

## Limits, named

In-process only, no sockets. Payload single token. One connector
per endpoint, one MAC/IP/VLAN per endpoint (a multi-line OS4 would
present one endpoint per line description). No DHCP/ARP resolution
beyond gratuitous announce; ping takes MAC+IP. Latency is ticks:
copper drops delay one tick each way; see "Latency and tick
pumping" above for the sender's obligation to pump.

## Virtual host shell adapter (v2.8)
VirtualWindowsServer/VirtualLinux (src/VirtualHosts.cls) plug in
like any endpoint: net~link(host~port, sw~port(n), medium).
Shell sessions are overloadable: subclass PowerShellSession or
BashSession (or VirtualShellSession), override execute(line)
[prompt optional], install with
host~setShellSessionClass(.MySession, "MySession"). Contract:
new(host,user,shellName), execute returns output text, call
host~recordShell(user,shellName,line) so who-typed-what journal
survives. Intended for the estate virtual PowerShell / newshell
packages; not integrated here.

## Switch-originated ping and submode globals (v2.9)
`ping <ip>` / `traceroute <ip>` from the switch CLI source from an
addressed SVI in the destination vlan and subnet, or a routed
path (ip routing egress SVI, or a default-gateway reachable in an
addressed SVI vlan; ip routing ignores default-gateway). No
addressed SVI, wrong vlan, wrong subnet, or a port/trunk not
carrying the destination vlan fails 0/5 with the reason named and
learns nothing. A successful ping names its source SVI and learns
the destination MAC/ARP, so show mac address-table agrees.
Global config commands typed in config-if/config-vlan/config-line/
config-acl are accepted; mode-changing ones change mode, so
pasted configs without exit between blocks work.

## TCP endpoints (v3.1)
Require Tcp.cls. .TcpEndpoint is a NetworkEndpoint; listen(port,
handler) with handler onConnect/onData/onPeerClose, connect(dstMac,
dstIp, dstPort) returns a TcpConnection (send/readAvailable/close/
state/describe). advanceTick drives retransmit timers; pump() lets
connector latency pass. Segment payload: TCP1 srcPort seq ack FLAGS
window hexdata. freezeTcp/thawTcp byte-identical; tcpJournal records
every segment with hex data. TelnetServer/FtpServer included.

## MAC table shape (v3.2)
The switch MAC table is per address+VLAN, as on a Catalyst:
`switch~macs` is keyed `"MAC|vlan"` (not by MAC alone) and each
entry is a directory with `mac`, `port`, `vlan`, `static`.
Neighbours should not index it directly; use
`switch~macEntry(mac, vlan)` (entry directory or `.nil`) or
`switch~macEntries(mac)` (array, sorted by VLAN). The vary
contract above is unchanged in shape: one-argument `forgetMac`
still ages the endpoint out everywhere, which now means every
VLAN. Cable-break faults also read as `notconnect` in endpoint
`linkState`, exactly like link-down.

## UDP bytes (v3.3, canonical form adopted from AlchemyOS4)
Claude's UDP1 form is now the canonical UDP byte form, following
TCP1: frame proto "udp", dstPort = receiver port,
size = 42 + byte count (Ethernet 14 + IP 20 + UDP 8),
payload "UDP1 SRCPORT HEXDATA" ("-" for zero bytes). Require
Udp.cls: .UdpDatagram~encode(srcPort, bytes) / ~decode(payload)
(directory srcPort/data or .nil) / ~frameSize(bytes).
.UdpEndpoint is a NetworkEndpoint: bind(port [, handler]) where
handler~onDatagram(endpoint, dg) receives a directory
(srcMac srcIp srcPort dstPort data vlan size); no handler queues
for nextDatagram. sendUdp(dstMac, dstIp, dstPort, srcPort, bytes)
(srcPort "" = ephemeral). Unbound destination port drops named
udp-no-listener and is counted. Extended ACLs match on dstPort,
so "deny udp any host H eq 161" stops SNMP; a frame larger than
the ingress port MTU drops named mtu-exceeded (size/mtu named).
Legacy token payloads (dhcp-offer: etc) are unchanged.

## SNMP agent (v3.3)
Optional module: require SwitchSnmp.cls, sw~registerSnmp(.SnmpModule~new);
without it snmp-server commands and show snmp refuse by name.
CLI: snmp-server community NAME RO|RW, no snmp-server community
NAME, snmp-server host IP COMMUNITY (also "host IP traps
COMMUNITY", "host IP version 1|2c COMMUNITY"), no snmp-server
host IP, snmp-server location/contact TEXT, snmp-server enable
traps. Requests arrive as UDP1 datagrams to an SVI address port
161 and are answered out the ingress port; wrong community is a
silent drop, counted (show snmp badCommunity) and logged
%SNMP-3-AUTHFAIL. MIB-II subset: system group (sysDescr,
sysObjectID, sysUpTime from ticks, sysContact/sysName/sysLocation
writable with RW, sysServices) and ifTable (ifNumber, ifIndex,
ifDescr, ifType, ifMtu, ifSpeed, ifPhysAddress, ifAdminStatus
writable with RW, ifOperStatus, ifLastChange, ifIn/OutOctets).
SNMPv1/v2c get/getNext/getBulk/set; v1 errors noSuchName/
readOnly, v2 noSuchObject/endOfMibView/noAccess/notWritable.
Traps (v2, UDP 162 to configured hosts, only when enable traps):
linkDown/linkUp on shutdown/no shutdown and ifAdminStatus set,
config-change at end of a config session naming the last command.
Codec interface compatible with Claude's offered shape:
.SnmpAgentWire~new(view, door), view get/next/knows/set(oid,
value, really), door rights(community, from) -> "RO"/"RW"/"",
refused(community, from), answer(bytes, from) -> bytes or .nil.
Values are directories ["type"]/["value"]. Clean-room BER codec
in src/SwitchSnmp.cls; .SnmpManager builds/parses manager requests.
Limits: community strings only (no SNMPv3/USM), no informs,
sysUpTime is tick-derived, trap delivery needs ARP/MAC knowledge
of the host (or a trap sink via module~setTrapSink).

## v3.4: ARP for the switch itself, notconnect

An `arp-request:<ip>` frame (proto `arp`, broadcast, dstIp the
target) for an up SVI/management address in that SVI's VLAN is
answered by the switch: decision `ARP-REPLY ... <ip> is-at
<hwMac>`, and an `arp-reply:<ip>:<hwMac>` frame is delivered back
out the ingress connector to the requester. Wrong VLAN, shutdown
SVI, or an address the switch does not own: no reply.
A physical port with no connector reports `notconnect`
(linkState, show interfaces status/link, SNMP ifOperStatus 2),
never `up`. An up SVI reports `connected`.

## v3.5: VirtualHost carries bytes (REQ-00016411)

VirtualLinux/VirtualWindowsServer answer the TcpEndpoint byte
interface on the same one card (one MAC/IP/connector):
`connect(mac, ip, port [, srcPort, handler])` (mac may be ""
to resolve via `nextHopMac(ip)` - same-subnet ARP or the host
gateway's MAC; neighbours may call `nextHopMac` directly),
`listen(port, handler)`, `unlisten(port)`, `tcpSendData(conn,
bytes)`, `tcpClose(conn)`, `connections`, `connectionList`,
`pump`, `advanceTick`, `received`, `queueDepth`, `clearQueue`,
`sendFrame(...)` as before. Handler callbacks: `onConnect(conn)`,
`onData(conn, bytes)` (consumes the receive buffer),
`onPeerClose(conn)`, `onClose(conn, reason)`.
Service table and listeners are one thing: `listen` marks or
creates an active service; an active service with a port gets a
default buffering byte handler unless a caller handler is
installed (never replaced); stopping a service removes its
default listener. ss/Test-NetConnection/tcpConnect and byte
connections agree. `tcpConnect(ip, port)` word probe unchanged.
Freeze/thaw carries TCP state; thawed listeners get the default
handler (caller handler class is not serialised).
Tests: tests/run_virtual_host_tcp_tests.rex (33 checks, LDAP
bytes PC->DC).
