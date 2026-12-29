# Cisco switch emulator v3.6.2

Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. Clean room:
IOS CLI shapes from general knowledge, no Cisco code or manual text.

Why: a switch is exactly what an LLM must never improvise. The
emulator holds state, decisions are deterministic, unknown or
ambiguous commands are refused by name. Model follows AlchemyOS4
(ooRexx objects emulating the whole system surface, checks counted)
and the S/370 machine's network state features.

## Surface
Modes user/enable/config/config-if/config-vlan/config-line/config-acl,
`?` help, unambiguous abbreviations, `% Invalid input` /
`% Ambiguous command` refusals. Hostname, enable secret (hashed,
never echoed in running-config), 24x GigabitEthernet + SVIs,
description, access/trunk, access vlan, trunk allowed list,
shutdown, SVI ip address, vlan name, spanning-tree portfast,
static MAC entries. Show running-config, vlan brief, interfaces
status, mac address-table, spanning-tree summary, version,
access-lists.

Forwarding: injectFrame(src,dst,port,vlan,proto,srcIp,dstIp,dstPort)
returns FORWARD/FLOOD/DROP with reason. MAC learning per
address+VLAN (Catalyst), unknown unicast and broadcast flood
within VLAN only, trunk allowed/prune, shutdown drop, hairpin.
A MAC known only in another VLAN is unknown here and floods this
VLAN only. Shutdown, unplug, link-down/cable-break and
storm-control err-disable clear dynamic MACs learned on the port
(static retained); clear mac address-table dynamic
[interface Gi0/x|vlan N] in enable mode does the same by scope.
Standard/extended ACLs,
first match, implicit deny, hit counters, in/out on interface/SVI.

Persistence: write memory / copy running-config startup-config,
reload exact, erase startup-config.

## State features (S/370 style)
- Journal: every CLI line and injected frame recorded; replaying a
  journal on a fresh switch reproduces identical state digest.
- Freeze/thaw: whole switch state serialised deterministically;
  thaw then freeze is byte-identical.
- State store: snapshots keyed by hash of journal prefix; replay
  jumps to longest known prefix and steps only the remainder.
- Vnet segments: named private networks; switches join via trunk
  ports and exchange frames through the segment, not direct calls.

## Run
REXX_PATH=src rexx tools/switch.rex
REXX_PATH=src rexx tests/run_tests.rex        (25 checks)
REXX_PATH=src rexx tests/run_state_tests.rex  (9 checks)
REXX_PATH=src rexx tests/run_fault_tests.rex  (34 checks)
REXX_PATH=src rexx tests/run_api_tests.rex    (27 checks)
REXX_PATH=src rexx tests/run_login_link_tests.rex (58 checks)
REXX_PATH=src rexx tests/run_endpoint_tests.rex   (56 checks)
REXX_PATH=src rexx tests/run_control_tests.rex    (81 checks)
REXX_PATH=src rexx tests/run_pcap_tests.rex       (58 checks)
REXX_PATH=src rexx tests/run_device_tests.rex     (37 checks)
REXX_PATH=src rexx tests/run_cli_tests.rex        (56 checks)
REXX_PATH=src rexx tests/run_footgun_tests.rex    (65 checks)
REXX_PATH=src rexx tests/run_adversarial_tests.rex (53 checks)
REXX_PATH=src rexx tests/run_bgp_tests.rex        (44 checks)
REXX_PATH=src rexx tests/run_ops_tests.rex        (51 checks)
REXX_PATH=src rexx demo_two_switches.rex
REXX_PATH=src rexx demo_endpoints.rex
REXX_PATH=src rexx demo_control_plane.rex
REXX_PATH=src rexx demo_pcap.rex
REXX_PATH=src rexx demo_network.rex
REXX_PATH=src rexx demo_bgp.rex
REXX_PATH=src rexx tests/run_hardening_tests.rex (61 checks)
REXX_PATH=src rexx demo_hardening.rex
REXX_PATH=src rexx tests/run_duplicate_console_tests.rex (57 checks)
REXX_PATH=src rexx tests/run_config_register_tests.rex (55 checks)
REXX_PATH=src rexx demo_duplicate_ip.rex
REXX_PATH=src rexx tests/run_sample_config_tests.rex (45 checks)
REXX_PATH=src rexx demo_sample_config.rex
REXX_PATH=src rexx tests/run_tftp_tests.rex (18 checks)
REXX_PATH=src rexx tests/run_mac_stp_fault_tests.rex (117 checks)

## Fault injection (v0.2)
Every link a frame crosses -- access port, trunk to vnet segment,
SVI, peer link -- is a NetworkConnection object; frames punch
through its traverse() ingress and egress. Faults are deterministic,
seeded, journalled as CLI, frozen/thawed with RNG state and counters,
and included in state digest. Unknown fault/connection refused by name.

CLI (enable mode): fault inject <connection> <type> [params],
fault clear <connection> [type], show faults, show connections.
Types: link-down, link-flap <period> <down> [seed], loss <pct> [seed],
loss-every <n>, latency <ticks> (advanceTick delivers, order kept),
corruption <pct> [seed] / corrupt-every <n> (FCS drop at receiver),
duplex-mismatch (collision when frame arrives within 2 ticks of last),
mtu <bytes> (oversize blackhole drop, named in decision),
storm-control <rate> (broadcast cap per 100-tick window),
wrong-vlan <vlan> (retag), mac-spoof <mac> (source rewrite, learning
follows), stp-blocking, cable-break <distance-m> (physical down:
STP/link/status notconnect at both ends, TDR distance). Frame size is injectFrame arg 9, default 64.

Witnessed: each fault before/during/after clear, seeded loss pattern
identical across runs, flap schedule + journal replay identical
digest, freeze/thaw with active fault byte-identical, two-switch
trunk link-down partitions then heals and relearns.
Growth: v0.1 723 lines/32 checks, v0.2 1037 lines/66 checks,
v0.3 1327 lines/93 checks, v0.4 1908 lines/151 checks,
v0.5 2308 lines/204 checks, v0.6 3949 lines/285 checks, v0.7 4656 lines/343 checks,
v0.8 5809 lines/380 checks, v0.9 6359 lines/436 checks, v1.0 6708 lines/501 checks, v1.1 6926 lines/554 checks, v1.2 7537 lines/598 checks, v1.3 7977 lines/649 checks, v1.4 8333 lines/675 checks, v1.5 8598 lines/695 checks, v1.6 8795 lines/711 checks, v1.7 8876 lines/724 checks, v1.8 9138 lines/740 checks, v1.9 9318 lines/757 checks, v2.0 9467 lines/771 checks, v2.1 9567 lines/783 checks, v2.2 9594 lines/795 checks, v2.3 9864 lines/859 checks, v2.4 10369 lines/971 checks, v2.5 sample-config 10514/1016, v2.6 TFTP 10685 lines/1034 checks, v2.7 IPv6 11442 lines/1084 checks, v2.8 virtual hosts 12247 lines/1153 checks (src/*.cls),
v2.8.1 adapter contract documented in ADAPTER.md (tick pumping,
vary notification, VLAN 0 untagged; docs only, same checks),
v2.9 submode globals + ping source/VLAN 12540 lines/1210 checks,
v3.0 extended ACL address crash fixed + named no forms +
integration.json in tree/zip 12570 lines/1247 checks, 31 suites,
v3.1 TCP 13213 lines/1279 checks, 32 suites,
v3.2 MAC/STP/fault fixes 13360 lines/1398 checks, 33 suites,
v3.3 UDP1+SNMP 14407 lines/1445 checks, 34 suites.

## Tom API (v0.3)
    A = .CiscoSwitch~new
    B = .CiscoSwitch~new
    Bridge = .NetworkConnector~new
    Bridge~connect(A~port(1), B~port(22), .NetworkConnector~fibre)
    A~cli
    B~cli
Port objects from switch~port(n): name, linkState, connector,
injectFault/clearFault, injectFrame. Connector media class methods
fibre/copper/dac/serial/wireless with named properties (speed, mtu,
latency ticks, maxLength): fibre 10000/9000/0, copper 1000/1500/1,
dac 10000/9000/0, serial 2/1500/4, wireless 300/1500/3.
NetworkConnector is itself a NetworkConnection: Bridge~injectFault
or CLI fault inject bridge link-down; link state notconnect at both
ends. connect refuses double-connected ports, connector reuse,
self-connect, shutdown ports and unknown media by name. Frames
traverse connector, trunk VLAN tags preserved, peer forwarding
decision returned. Medium MTU drops oversize by name; latency
delivers on advanceTick.
cli: A~cli(arrayOfLines) scripted, returns prompt+output array,
session persists across calls; A~cli alone stdin loop with prompt
per mode/hostname until exit/quit/EOF.
Freeze includes connector (medium, local port, peer hostname/port,
faults); thaw restores stub byte-identical, stub~reconnect(peerPort)
completes it. Demo: demo_two_switches.rex.

## Limits, named
Routing is connected SVI VLANs only (v3.6.2), no real packets
or sockets, no LLDP,
no MST/RSTP timers (PVST convergence is synchronous BPDU rounds),
ACL subset only, journal contains CLI lines as typed
(including enable secret line: treat journals as sensitive),
segment delivery is in-process; STP runs over connectors, vnet
segments do not carry BPDUs. Fault model is
frame-count/tick based, not wall-clock; latency queue is per-switch;
ACL counter freeze not implemented (refused as unknown fault).

## Friendly login, link, internal (v0.4)
Interactive cli: banner motd/login (configurable, friendly default),
Username:/Password: prompts when line console 0 has login local
(default is no login, named in show users). Users:
username X privilege 15 secret Y (hashed, never echoed; privilege
1 default without privilege clause). Three failed attempts
disconnect by name. Privilege 1 cannot configure terminal;
enable with enable secret raises to 15. Logout/exit at user level
returns to login interactively. Scripted cli(array) supplies login
lines (password masked in echoed output) or second argument
"bypass-login", named in output, never silent.
See the link: show link / show connector / show interfaces Gi0/1
detail (medium, peer switch/port, linkState both ends, negotiated
speed/duplex/MTU, latency, faults, in/out/drop/error counters,
last-flap-tick), show cdp neighbors [detail] (absent named when
link down), ping and traceroute over SVI/connector topology,
test link [port] probe with replies/round-trip ticks/loss.
Determine all internal settings: show internal / show tech-support
full deterministic dump (config, login/users hashed, VLANs,
interfaces, MAC table, ACL counters, connections/faults/RNG,
connectors, spanning-tree, buffers/queues, journal length,
digests, tick); show internal json machine-readable variant.
Secrets absent plaintext in both.

## Endpoint adapter (v0.5)
Neighbours plug in. NetworkEndpoint (src/NetworkEndpoint.cls) is a
generic endpoint -- name, MAC, IP, VLAN, platform, capabilities --
connectable via NetworkConnector to a switch port, or endpoint to
endpoint. sendFrame/receiveFrame with a receive queue and NIC
filtering, ICMP echo answered so ping works end to end, linkState,
connector faults via the endpoint. varyOff/varyOn are VRYCFG
*OFF/*ON: off drops the real port (linkState notconnect, CDP
neighbour disappears, learned MAC ages out, frames refused/dropped
by name), on restores and a gratuitous-ARP announce relearns the
MAC. Switch ping/traceroute reach endpoint IPs; show link, CDP
detail and show internal (text + JSON) name endpoint peers.
ADAPTER.md is the exact duck-typed interface an AlchemyOS4 line
description or S/370 3172 station implements/calls, with no
dependency on switch internals. Demo: demo_endpoints.rex (OS4-like
line + MVS-like station, ping, vary off partition, vary on heal).
Endpoint freeze/thaw byte-identical incl queue and varied state;
switch freeze names endpoint peers, thawed stub reconnects to the
endpoint. Limits: in-process, payload single token, one
connector/MAC/IP/VLAN per endpoint, no DHCP/ARP resolution beyond
announce.

## L2 control plane (v0.6)
Deterministic cursed control plane, all reconverging on connect,
disconnect, fault inject/clear, config change and VRYCFG vary:
- STP (PVST subset): per-VLAN root election by priority then
  bridge MAC (derived from hostname unless
  `spanning-tree bridge-address` set), simultaneous BPDU exchange
  rounds, root/designated/alternate-blocking roles, port-priority
  and cost, root guard, BPDU guard err-disable on portfast ports,
  topology-change count with selective MAC fast-aging, BPDU
  journal. `show spanning-tree [detail|vlan N|interface X]`.
  Blocking ports drop data frames by name; broadcast loops are
  broken by the alternate port. Ping/test-link respect blocking.
- EtherChannel: `channel-group N mode active|passive|on`
  (LACP), `desirable|auto` (PAgP subset), logical Port-channel
  interface, flow-hash member selection
  (`port-channel load-balance`), member fault failover,
  passive/passive suspended by name. `show etherchannel
  [summary|detail]`, `show lacp neighbor`.
- Port-security: maximum, sticky (learned MACs in running-config),
  static secure MACs, violation restrict/shutdown, err-disable
  with manual clear, shutdown/no-shutdown recovery, timed
  `errdisable recovery cause psecure-violation interval`.
  `show port-security [interface X]`.
- DTP: `switchport mode dynamic auto|desirable`, nonegotiate,
  negotiated mode drives forwarding/STP/VTP. `show dtp`.
- VTP: domain/mode server|client|transparent|off, version 1|2
  (3 refused by name), password, revision propagation over
  trunks, transparent relay, client database read-only, equal-
  revision conflict named, and the revision trap: a higher
  revision overwrites even a server, named in `show vtp status`
  events. `show vtp [status|counters]`.
Control state (STP roles/BPDU journal, VTP counters/events,
port-security dynamic MACs/violations/err-disable) is in freeze/
thaw, state digest, show internal text and JSON.
Demo: demo_control_plane.rex.

## Pcap replay/capture (v0.7)
Classic pcap only (src/Pcap.cls): both endians, micro/nano
resolution, LINKTYPE_ETHERNET. Pcapng and other linktypes refused
by name; truncated/corrupt records refused by name with file
offset, no partial replay. Ethernet/VLAN (stacked tags)/IPv4/
TCP/UDP/ICMP/ARP headers parsed deterministically; payloads are
never executed, only length/hex carried.
- `.Pcap~read(file)`, `.Pcap~write(file, frames, "little micro")`
  (raw frames round-trip byte-identical), `.Pcap~show(file)`,
  `.Pcap~buildFrame(spec)` with real IP/TCP/UDP/ICMP checksums.
- `.Pcap~replay(file, switch~port(n)|endpoint, "fast|recorded|10x
  filter <expr>")`: recorded relative ticks or fast, decisions
  journalled on the switch, replay digest deterministic.
- Filter subset: host, src/dst host, ether host, port, src/dst
  port, vlan, proto, tcp/udp/icmp/arp/ip, broadcast, and/or/not
  and parentheses. Unknown tokens refused by name.
- Capture egress: `switch~startCapture(file)` /
  `stopCapture`, CLI `capture start <file>` / `capture stop`;
  trunk egress VLAN-tagged in the capture.
- CLI: `show pcap <file>`, `replay pcap <file> interface Gi0/1
  [fast|recorded|10x] [filter <expr>]`.
Demo: demo_pcap.rex.

## Internet + test devices (v0.8)
src/NetworkDevices.cls (require it; it pulls in CiscoSwitch+Pcap):
deterministic in-process devices speaking frame tokens through
NetworkConnectors and switches. Services answer named tokens;
unknown names/hosts/ports refused by name; no payload execution.
Latency/loss are connector faults; device sends pump connector
ticks deterministically (bounded) so copper latency elapses.
- .TestHost(name,mac,ip,vlan): port, dhcp client, arp, ping,
  dnsLookup, tcpConnect probe, httpGet token, ntp; answers ICMP/
  ARP. Freeze/thaw byte-identical (connector reconnected by
  topology, not frozen).
- .TestServer(name,mac,ip,vlan): http pages, dns records, open
  ports (7/53/80 default), echo/http/dns/ntp/icmp/arp services,
  counters. Freeze/thaw.
- .Internet(name): wan port, gateway 203.0.113.1, DNS
  203.0.113.53, NTP 203.0.113.123, public hosts by name/IP
  (addPublicHost), DHCP pool (setDhcpPool), NXDOMAIN / unknown
  host / pool exhaustion / closed port refused by name.
  Freeze/thaw incl pool and allocations.
- .Router(name): addInterface returns DevicePort, static routes
  (longest prefix, connected), NAT inside/outside with reverse
  mappings, ACLs first-match with hit counters, DHCP relay.
  .Firewall is Router with default policy deny (router permits).
  No-route/ACL-deny/unknown-ARP named drops. Freeze/thaw.
- .Network~new(name): add(device/switch), link(aPort,bPort,
  medium) returns connector, topology, sendHttp(host,name,path),
  captureStart/captureStop merges switch egress captures into one
  pcap of the run (device-only links not captured, named limit),
  freeze is a topology/journal manifest (device freeze separate).
Demo: demo_network.rex -- OS4 endpoint + host + switch + router/
NAT + internet: DHCP via relay, ARP/ping OS4, DNS+HTTP through
NAT captured to pcap, NXDOMAIN named, VRYCFG off/on partition/heal.

## CLI fidelity (v0.9)
From Tom's IOS cheat sheet, each witnessed in run_cli_tests.rex:
- `do <exec-command>` in any config mode, stays in config mode;
  refused by name in exec mode.
- Output pipes: `show ... | include|exclude|section|begin <pat>`
  (regex if it parses, else substring; section = header plus its
  indented body). Unknown pipe refused by name.
- `interface range Gi0/1-20` (also comma lists): bulk config
  applies to every member, prompt (config-if-range)#, invalid
  ranges refused by name.
- no-forms reverse config: no description, no switchport access
  vlan (back to 1), no ip address, no hostname (back to Switch),
  no enable secret, no banner motd/login, no ip default-gateway,
  no switchport trunk allowed vlan (back to all), no ip
  access-group in/out, no spanning-tree cost/port-priority, no name.
- Trunk allowed trap exactly: plain `switchport trunk allowed
  vlan 30` REPLACES the list; `add`/`remove`/`except`/`none`/`all`
  adjust it. Bad VLANs refused by name.
- `show startup-config` reads nvram (write memory saves in-memory
  and to file if set; unsaved running changes diverge, witnessed).
  Reload resets to factory then applies startup; no startup =
  factory defaults, named.
- `show logging buffered`: deterministic tick-timestamped log of
  link up/down, shutdown, fault inject/clear, err-disable, reload,
  write memory.
- `ip default-gateway` + `show ip route` (connected C, candidate
  default S*, gateway of last resort), `show ip int br` wording.
- `end` and Ctrl-Z token (^Z / ctrl-z) leave config for enable.
- Tab completion in scripted cli: unambiguous completes, ambiguous
  refused by name with candidates. `?` at argument position lists
  next words / argument shapes (interface, vlan, gateway, trunk
  allowed options with the replace trap named).

## Foot-gun fidelity (v1.0)
Tom's darker side, each witnessed in run_footgun_tests.rex:
trunk allowed plain list replaces; `vlan database` modal edits
vlan.dat separate from running-config (exit applies, abort
discards; vlan.dat survives write erase + reload); VTP higher
revision overwrites; `no switchport` routed port wipes L2 config
and drops L2 frames by name; `debug all` CPU pegs (CLI lag
5 ticks/command) until `undebug all`, `show debugging`;
`reload in N` parachute + `reload cancel`, unsaved config lost
on reload; `write erase` vs `wr`; typo at exec with
ip domain-lookup freezes 30 ticks translating, `no ip
domain-lookup` invalid immediately; `logging synchronous`
reprints log + prompt inline; `ip routing` ignores
ip default-gateway (named in show ip route); MAC table hyphen
vs dot by train setting (`train mac-format hyphen`); show ip
int br wording; ACL implicit deny on `access-class` VTY lockout;
`transport input ssh` before RSA keys lockout until
`crypto key generate rsa`; `service password-encryption` type 7
reversible weak (named in running-config, decode witnessed) vs
enable secret type 5 hash.
Torture test for LLMs: tools/torture.rex questions prints 15
decision scenarios; score answers.txt (id=token lines) scores
them against the witnessed key.

## Adversarial batch 3 (v1.1)
Witnessed in run_adversarial_tests.rex: portfast+BPDU-guard
err-disable limbo, shutdown/no-shutdown and timed errdisable
recovery; native VLAN mismatch untagged cross-VLAN delivery
with %CDP-4-NATIVE_VLAN_MISMATCH; duplex auto vs hardcoded full
falls back half with late collisions under load (logged);
copy startup-config running-config merges vs configure replace
replaces (vlan.dat VLANs survive both, trap); wrong-args refused
per command by name; numbered ACL no access-list deletes whole
list vs named ACL no <sequence> deletes one line; DTP dynamic
desirable/auto accidental trunk; enable secret overrides enable
password; banner delimiter truncation executing the rest;
clock set lost on reboot, log timestamps use clock while set;
terminal monitor copies console logs to VTY, off by default.

## BGP deterministic (v1.2)
On .Router (src/NetworkDevices.cls): router~bgpCli(arrayOfLines)
with IOS shapes -- router bgp ASN, bgp router-id, neighbor
remote-as/next-hop-self/soft-reconfiguration inbound/activate/
route-map in|out/prefix-list in|out/shutdown, network mask,
route-map permit/deny seq with match ip address prefix-list /
match as-path and set local-preference/metric/weight,
ip prefix-list seq permit/deny, no bgp default ipv4-unicast +
address-family ipv4 neighbor activate.
States Idle/Active (failing named: peer-not-found, peer-no-bgp,
remote-as-mismatch, not reciprocally configured)/Established.
network exact-match only, otherwise silent nothing. iBGP
next-hop unchanged and unreachable unless next-hop-self.
Route-map and prefix-list implicit deny. Accidental transit
between two eBGP peers witnessed, stopped by prefix-list
outbound or route-map inbound. clearBgp("*","hard"|"soft-in"|
"soft-out"); soft-reconfiguration received-routes pre-policy,
absent named without it. Address-family activate trap:
Established but no routes until activated.
showBgpSummary/Table/Advertised(peer)/Received(peer). Best path
deterministic subset named: weight, local-pref, locally
originated, AS-path length, origin, MED, eBGP>iBGP, oldest,
router-id; unreachable next-hop loses. AS-loop rejected.
Demo: demo_bgp.rex (switch + three routers, transit leak then
prefix-list). Freeze/thaw includes BGP config.

## OSPF and operations (v1.3)
Router OSPF: ospfCli router ospf/router-id/network wildcard
area/passive-interface default + no passive-interface/
redistribute connected [subnets]. Adjacency Down (passive
trap)/Init/ExStart (MTU mismatch stuck, named)/Full;
redistribute without subnets classful only; router-id change
pending until clearOspfProcess. showOspfNeighbor/Routes.
Switch: show ip route codes C/L/S/O/B with local /32;
etherchannel summary flags P/I/s/D; show power inline budget
granted/denied (power inline consumption/never); show env all;
show processes cpu sorted (debug all pegs top); TDR cable
diagnostics copper only with distance to cable-break fault;
dir flash:/show boot; delete flash:vlan.dat vs write erase
leaving VLANs; config-register 0x2142 skip startup blank boot;
show archive config differences; terminal length pagination
--More--, length 0 disables.

## STP/security/SPAN/HSRP (v1.4)
STP mode pvst/rapid-pvst (mst refused named), summary with
blocked ports, show spanning-tree blockedports, root primary
relative priority trap (8192 -> 4096, not fixed 24576), guard
root BKN* root-inconsistent drops data. ARP table learned,
show ip arp, clear arp-cache (static retained). DHCP snooping:
untrusted server offers dropped named, trusted uplink passes,
bindings learned; DAI drops ARP without binding (static server
disappears) until ip arp inspection binding added. Port-security
sticky into running-config witnessed. SPAN monitor session
source/destination: destination stops normal traffic, mirrored
frames to pcap file. show ip cef cached table diverges from
route after change until clear ip cef. default interface wipes.
service timestamps log datetime msec verbose log stamps.
HSRP/VRRP standby group priority election Active/Standby,
failover when active shuts/faults. show standby brief.

## VRF/multicast/QoS/VTY/inventory (v1.5)
ip vrf + ip vrf forwarding wipes interface IP with polite
notice; ping vrf/show ip route vrf isolation. IGMP snooping
groups, querier aging silent multicast death, ip mroute RPF
drops. storm-control broadcast level action shutdown
err-disables. policy-map/service-policy counters, mls qos
global off makes interface trust ignored, on makes effective.
exec-timeout per VTY range, line vty 0-4 vs 5-15 split trap
(show line), suspended sessions suspend/resume/disconnect,
show inventory SFP media mismatch vs connector.

## NAT/ACL Packet pipeline (v1.6)
Tom glass-box design: Packet object with trace array, strict
order ACL_IN pre-NAT, outside->inside NAT before routing,
routing, inside->outside NAT after routing, ACL_OUT post-NAT,
verdicts named per stage. NAT tuple recorded before srcIP
rewrite (inside local preserved in PAT table). Trace exposed
via packetTest and Router showInternal. Forgotten ip nat
inside/outside does nothing named; missing overload first host
grabs address, rest fail; PAT translations/statistics, clear
translations kills sessions. Stateless ACL return blocked vs
established permit; ZBFW zone-pair inspect + self-zone lockout;
numbered ACL delete leaves empty list permitting all fail-open.

## Multi-admin (v1.7)
Concurrent VTY sessions (newVtySession) same running-config,
no lock, last-writer-wins; show users/who asterisk own;
clear line vty N boots admin; copy running startup persists
other admin half-finished work; configuration mode exclusive
lock, hung session blocks, clear line recovery; reload in
collision named, show reload; VTY exhaustion refused.
Journal records line+username+command (who typed what).

## VoIP/CME overloadable (v1.8)
CME is separate optional src/Cme.cls: TelephonyService, Ephone,
EphoneDn, CnfFileGenerator, TftpServer, PhoneEndpoint. Core
knows only registerCme hook; without module telephony commands
refused module-not-loaded. Subclass/override registerPhone,
generateCnf, assignDn, firmwareLoad (demo_cme.rex LabCme).
Voice VLAN mini-trunk, CDP tells phone voice VLAN (no cdp ->
data VLAN wrong DHCP no option150 Registering), DHCP option150,
PoE POWER_DENIED budget/never, port-security max1 phone+PC
err-disable, QoS DSCP EF counters, create cnf-files forgotten,
ip source-address SVI down UNREGISTERED, max-ephones, auto
assign CEO extension, TFTP brick bootloop, reload kills calls,
dual-line hold/transfer.

## AAA/RADIUS overloadable (v1.9)
Separate optional src/Aaa.cls: AaaService + RadiusProvider
endpoint via NetworkConnector to switch port. Core hook
registerAaa; without module AAA commands refused named.
aaa new-model lockout no local fallback dead server; fallback
only unreachable not Access-Reject; deadtime+timeout hang
ticks; source-interface NAS mismatch silent drop ping
reachable; 802.1X/MAB sessions VLAN assignment; test aaa;
show aaa servers ALIVE/DEAD; RADIUS priv-lvl av-pair; TACACS+
per-command contrast/subset. Provider disconnect()/varyOff/
cable pull, faults, reconnect heals, accidental disconnect
during 802.1X named. Duplicate provider same IP/MAC/name:
ARP flap, seeded answer race, wrong shared secret reject,
flapping ALIVE/DEAD, duplicate detection named.

## Model profiles + WiFi/WLC overloadable (v2.0)
Switch models gate commands wrong-model named: 2960 L2
(ip routing/CME refused), 3560/3750 L3, 9800 WLC IOS XE,
AireOS 5508 non-IOS syntax. Separate optional src/Wifi.cls:
Wlc9800, AireOs5508, AccessPoint endpoint, Wlan. CAPWAP join
DHCP option43 hex/DNS discovery, UDP5246/7 blocked, cert/
clock skew DTLS fail, FlexConnect trunk vs Local access
mismatch full bars no traffic, WLAN/AP group invisible SSID,
9800 tag soup missing tag broadcasts nothing, Auto-RF channel
width interference throughput. Overload joinAp/assignWlan/
rfPlan by subclassing.

## Web GUI stub (v2.1)
No actual web server. Optional src/WebGui.cls HttpRequest/
WebGuiStub; core hook registerWebGui, module-not-loaded named.
ip http server/secure-server, authentication local/aaa
mismatch cannot login GUI, self-signed cert CPU spike ticks,
GUI change ugly CLI block journalled as GUI session, Express
Setup MODE wipe/10.0.0.1, CCP/SDM generated ACL names refuse
hand-edited parse, ASDM preview commands, Java plugin 404
while CLI says Enabled. HttpRequest returns status/body token.

## STP role on link loss (v2.2)
Gemini-spotted cosmetic fixed: show link / show spanning-tree no
longer print designated/forwarding on a dead link. STP role/state
flip disabled/disabled on link-down fault, local or peer shutdown,
and endpoint varyOff; restore on heal/no shutdown/varyOn. Peer
shutdown also reads notconnect at the far end.

## Hardening workflow telnet -> SSH (v2.3)
Scripted scenario + CLI gaps: ip domain-name (crypto key generate
rsa modulus N refused named before it), ip ssh version 2 (refused
before keys), show ip ssh, per-range VTY state (0-4 vs 5-15:
transport input, login local, exec-timeout, access-class;
line vty 0 15 covers both). Remote sessions are real VTY
allocations: connectTelnet/connectSsh(user,password,srcIp[,line])
return a session or "% Connection refused..." named; show users
names protocol/source. Default transport input all means telnet
is open on a fresh switch. Accidental hole witnessed: hardening
vty 0-4 only leaves 5-15 at default all, show running-config |
section line shows only the 0-4 section and looks done, telnet
to vty5 succeeds unauthenticated, show security audit /
show hardening audit flags FAIL telnet open on line vty 5-15
(plus login local, domain, keys/modulus, ssh version, priv15
user, exec-timeout, lingering telnet sessions). transport input
ssh refuses only NEW sessions; active telnet keeps executing
until clear line. Wrong order lockouts named (transport ssh
before domain/keys/user; closing telnet before SSH proven);
console session is unaffected and is the recovery path. Workflow:
reload in 5 parachute (ticks in this model) + show reload,
prove SSH in a second session, clear lingering telnet, reload
cancel prints *** SHUTDOWN ABORTED ***, write memory only after;
unsaved hardening is rescued/lost by parachute reload to startup.
Demo: demo_hardening.rex.

## Duplicate management IP + console cable (v2.4)
Copied config witness: two switches, same hostname/SVI IP/users/
static ARP, distinct hardware MACs (hwMac, frozen). %IP-4-DUPADDR
logged. ManagementHost admin station: seeded ARP resolution flaps
between claimants, sessions land on wrong box (prompt identical),
ARP flap log; static ARP pins (clear ip arp retains static, no arp
removes). Isolate uplink, console-fix B unique IP/hostname, no arp,
clear ip arp, reconnect, verify distinct MACs per IP.
ConsoleCable network object: admin/endpoint to console port, works
when VTY locked out / IP duplicated, one console session only,
disconnect frees, exec-timeout + logging synchronous on console.
Baud hunt: line con speed, mismatch deterministic garbage named,
huntBaud cycles 9600/115200/38400/57600/19200 Enter prompt
resolves, live speed change terminal must follow, 8N1/flow-control
format mismatch named (hunt cannot fix format).
Config-register exact 16-bit map: boot field bits0-3 (0 ROMMON,
1 first image, 2+ boot system), ignore NVRAM bit6 (0x2142 blank
next reload despite wr OK), break-disable bit8 (bad image +
bit13 clear = bootloop, break cannot interrupt; break enabled =
ROMMON), baud bits12/11/5 table 9600/4800/2400/1200/19200/38400/
57600/115200 (0x2102..0x3922 presets tested), fallback bit13
(bad image falls back to first image). Active+pending registers
in show version with will-be and decode; no write memory needed.
Demo: demo_duplicate_ip.rex.

## Sample running-config + import parser (v2.5)
fixtures/sample-running-config.txt: Tom sample, example secret
hashes/keys DO NOT USE. importConfig/importConfigFile applies line
by line, unknown/refused lines collected named (REFUSED line =>
reason), known lines still applied; module-absent AAA/http refused
named. Semantic round-trip: VLANs/trunk/native, voice VLAN,
port-security max3 restrict, NAT inside/outside overload, EDGE-IN
(established/eq parsing fixed: established no longer permit-all),
AAA radius source-interface Vlan99 (key hashed in show run), VTY
0-4 and 5-15 both ssh audit PASS, banner ^C, http secure only.
Demo load sample + phone/host/internet NAT traffic.
## TFTP (v2.6)
src/Tftp.cls TftpServer network endpoint: disconnectable (timeout
ticks + retries named), duplicate same IP/MAC seeded race wrong
file, block size (512 default, tftp blocksize), wrong filename
named, NO AUTHENTICATION named on every transfer. copy
running-config tftp:, copy tftp: running-config MERGE trap
(existing retained, import report), copy flash: tftp: firmware
both ways, boot system tftp netboot (fallback bit13 first image,
bit13 clear + bit8 bootloop), ip dhcp pool + option 150 ip phone
config fetch.

## IPv6 (v2.7)
Optional overloadable src/Ipv6.cls (Ipv6Addr, Ipv6Host endpoint,
Ipv6Service; registerIpv6 hook, module-not-loaded refused named;
overload raFor/dhcpv6Assign/ndResolve/aclEval). Address/link-local
EUI-64 (U/L flip, fffe), per-interface ipv6 enable/address/
autoconfig, dual-stack SVI, global ipv6 unicast-routing trap
(address alone: no RA, no forwarding), SLAAC RA with DAD to
solicited-node multicast, RA suppress, M/O flags, DHCPv6 stateful
pool + dns-server, ND NS/NA neighbor cache (no ARP, no broadcast),
clear ipv6 neighbors, link-local ping zone-id and link-local
next-hop egress-interface traps, ACLv6 traffic-filter first-match
implicit deny counters, RA guard rogue RA drop/trust, ND
inspection + DHCPv6 guard first-hop security (spoofed NA, static
host no-binding), OSPFv3 per-interface area over link-local (dead
without unicast-routing), BGP no bgp default ipv4-unicast +
address-family ipv6 neighbor activate trap (Idle until activated),
NPTv6 prefix rewrite (NAT66 stateful named not used), ping ipv6,
show ipv6 interface/route/neighbors/access-list/dhcp/ospf/nat/
first-hop-security, show bgp ipv6 unicast summary. Demo:
demo_ipv6.rex. Limits: no extension-header parsing, no
privacy-address (RFC4941) IID, DHCPv6 relay not modelled.

## Virtual Windows/Linux hosts (v2.8)
src/VirtualHosts.cls: VirtualWindowsServer + VirtualLinux, each a
TestHost/NetworkEndpoint plugged via NetworkConnector into a switch
access port (demo: Windows DHCP VLAN 10, Linux static VLAN 20,
inter-VLAN router with NAT inside on both LAN interfaces
(addNatInside), internet object). PowerShell session shapes:
Get-NetIPAddress, Get-NetAdapter, ipconfig /all, route print,
Test-NetConnection [-Port], Resolve-DnsName, Get-Service,
Invoke-WebRequest, ping, whoami; unknown cmdlet refused in
PowerShell shape. Bash session shapes: ip addr/route, ping -c,
dig, curl [-I], ss -tlnp, systemctl status/is-active, cat
/etc/resolv.conf, hostname/whoami/id/uname; unknown command
"bash: X: command not found". Commands send real frame tokens
through switch/router/NAT/internet (DHCP relay lease, DNS,
HTTP, TCP to listening service ports, closed port rst); connector
link-down/disconnect observed by both shells (adapter
Disconnected / ip addr state DOWN, ping loss), heal/replug
restores. Shell journal records who typed what
([user@host shell] line); pcap via Network capture; freeze/thaw
byte-identical incl services, addressing mode, shell journal.
Adapter: sessions are overloadable classes
(VirtualShellSession/PowerShellSession/BashSession);
host~setShellSessionClass(cls,name) installs a replacement
answering new(host,user,shellName)+execute(line) and calling
host~recordShell(user,shell,line). The estate has a virtual
PowerShell and newshell packages; this is the interface for them,
integration NOT done or claimed. Demo: demo_virtual_hosts.rex.
Limits: clean-room output shapes only, single-token HTTP content,
no real sockets/processes/filesystem, service set is a table.

## Submode globals and ping source (v2.9, Claude REQ-00016187)
Global config commands typed in config-if/config-vlan/config-line/
config-acl are accepted as IOS does; mode-changing ones
(vlan/interface/line/ip access-list...) change mode, others run
once and stay in the submode (interface range survives a global
command; the global never runs per port). Pasted configurations
without exit between blocks work and journal-replay identically.
Vlan database modal stays modal.
Switch ping/traceroute now source from an addressed SVI in the
destination vlan and subnet, or a routed path (ip routing egress
SVI, or default-gateway reachable in an addressed SVI vlan;
ip routing ignores default-gateway). No addressed SVI, wrong
vlan, wrong subnet, trunk/access port not carrying the
destination vlan: 0/5 with the reason named, nothing learned.
A successful ping names its source and learns destination MAC
(toward the destination, every switch on the path) and ARP, so
show mac address-table agrees with the ping. Tests:
tests/run_submode_ping_tests.rex (54 checks).

## Extended ACL addresses and named no forms (v3.0, Claude REQ-00016211)
Every extended access-list line with an address crashed with
93.907 (deny tcp any host 10.0.10.10 eq 23): parseAddr returns
"host A <next>" and parse-with put "A <next>" in one variable.
Fixed with Claude's exact two lines in aclRule, both places.
Host, subnet+wildcard, any, src eq port and established forms
parse and evaluate; numbered extended ACLs share the path.
no ip access-group NAME in/out accepted (wrong name refused by
name, applied ACL stays; unnamed form unchanged).
no ip access-list extended|standard NAME deletes the whole list
(missing list and kind mismatch refused by name).
integration.json now lives in the tree and the zip, version 3.0,
publish path packages/oorexx_cisco_switch_v3.0.
Tests: tests/run_acl_address_tests.rex (37 checks, incl journal
replay digest identical).

## TCP through the switch (v3.1)
Real byte payloads (arbitrary bytes, hex on the wire/journal/freeze)
and a TCP state machine in src/Tcp.cls: TcpEndpoint subclass of
NetworkEndpoint, SYN/SYN-ACK/ACK, seq/ack, window, retransmit on
fault loss (RTO 3 ticks, named timeout), RST on closed port, FIN
close with TIME-WAIT. TelnetServer (23) and FtpServer (21) handlers;
extended ACL eq 23 blocks telnet by name while FTP passes; NAT PAT
tuple reused per session and rewritten both ways; pcap capture and
replay carry real TCP flags/seq/ack. Also fixed: `interface vlan 10`
SVI config mode (IP lands on the SVI, not the previous port).
Demo: REXX_PATH=src rexx demo_tcp.rex
Tests: tests/run_tcp_tests.rex (32 checks).
Limits: in-process, tick timers not wall-clock, MSS 512, no SACK/
timestamps/options, FTP data on control connection (shaped subset).

## MAC/STP/fault fixes (v3.2, Claude REQ-00016205)
Five observations from the MVS cursed network (same on v2.6/v2.9),
all fixed and witnessed in tests/run_mac_stp_fault_tests.rex
(117 checks):
1. cable-break is physical down everywhere link-down is: STP
   edges/roles, linkState, show interfaces status, show link,
   endpoint/device link state, HSRP, AAA/TFTP reachability. A
   three-switch ring with the direct cable broken at 40 m heals
   via the alternate path, ping 10/10 both ways; clear restores.
   CLI fault inject Gi0/x cable-break (port connection) and
   port/connector injectFault agree at both ends. Injecting
   link-down/cable-break also clears dynamic MACs learned on
   the affected switch ports, as a real link loss does.
2. MAC table keyed by address+VLAN everywhere: learning, lookup,
   show mac address-table (one line per MAC+VLAN), static
   entries and running-config, forgetMac, ping learning,
   freeze/thaw (same line shape, thaw reconstructs the key),
   journal replay, endpoint vary. Lookup is macEntry(mac,vlan);
   macs is keyed "MAC|vlan" and each entry carries "mac".
   No more mac-in-other-vlan drop: correcting a wrong trunk
   native VLAN recovers ping 10/10, the stale wrong-VLAN entry
   coexisting harmlessly. Same MAC in two VLANs forwards per
   VLAN; twin-card duplicate MAC taken-back recovers by
   shutdown/clear + relearn.
3. shutdown (access or trunk) and unplugging a connector clear
   dynamic MACs learned on that port, all VLANs; static kept.
4. storm-control action shutdown err-disable clears its dynamic
   MACs too (static kept, errTick set, topology change noted).
5. clear mac address-table dynamic, ... dynamic interface Gi0/x
   and ... dynamic vlan N, enable mode only, abbreviations
   accepted, invalid interface/VLAN refused by name, counts
   reported, static retained, journalled so replay reproduces
   the digest.
integration.json version 3.2, publish path
packages/oorexx_cisco_switch_v3.2.

## UDP bytes + SNMP agent (v3.3, Claude as400-platform)
Canonical UDP byte form adopted from Claude's AlchemyOS4 SNMP
work, following TCP1: proto "udp", dstPort = receiver port,
size = 42 + bytes, payload "UDP1 SRCPORT HEXDATA" ("-" empty).
src/Udp.cls: .UdpDatagram encode/decode/frameSize, .UdpEndpoint
bind(port [, handler onDatagram]), sendUdp, nextDatagram;
unbound port drops named udp-no-listener, counted. Extended
ACL "deny udp any host H eq 161" stops SNMP; frame larger than
connector-facing ingress port MTU drops named mtu-exceeded
(jumbo over fibre needs interface mtu raised, as IOS).
SNMP optional module src/SwitchSnmp.cls (registerSnmp; without it
snmp-server/show snmp refuse by name): community RO/RW,
snmp-server host traps, location/contact, enable traps,
show snmp counters incl badCommunity. Built on estate
oorexx_snmp_v0.1-dev2 (implementation map, definitions,
varbinds, transport/session, SnmpAgent projection; declared in
integration.json REXX_PATH with oorexx_event_runtime_v0.1-dev1).
That package has no codec. Codec is Claude's SnmpWire.cls from
oorexx_snmp_wire v0.1-dev1, PASS (BER/SnmpValue/SnmpMessage/
SnmpAgentWire view-door contract); v3.3 hand-rolled the lot.
SNMPv1/v2c get/getNext/getBulk/set, wrong community silent +
counted + %SNMP-3-AUTHFAIL. MIB-II system group + ifTable;
sysName/sysContact/sysLocation and ifAdminStatus writable RW.
Traps v2 to UDP 162: linkDown/linkUp, config-change at end of
config session. Codec interface view/door compatible with
Claude's SnmpWire shape (.SnmpAgentWire~new(view,door),
answer(bytes,from)); manager side .SnmpMessage/.SnmpWireTransport.
Demo: REXX_PATH=src rexx demo_snmp.rex
Tests: tests/run_snmp_udp_tests.rex (55 checks).
Limits: community only (no v3/USM), no informs, tick sysUpTime,
trap delivery needs ARP/MAC knowledge or trap sink.
integration.json version 3.4, publish path
packages/oorexx_cisco_switch_v3.4.
v3.4 (Claude joint-loop findings): switch answers ARP who-has
for its own up SVI/management address in that SVI's VLAN
(arp-reply:<ip>:<hwMac> back out the ingress connector, decision
ARP-REPLY; wrong VLAN, shutdown SVI and other people's addresses
get no reply and flood/forward as before). Ports with no cable
report notconnect, not up: linkState, show interfaces status,
show link, show ip interface brief (down/down) and SNMP
ifOperStatus (2; connected/SVI-up is 1) agree. Bare-port
injectFrame forwarding model unchanged. SnmpWire dependency now
oorexx_snmp_wire_v0.1-dev1 in integration.json and run_tests.sh.

v3.5 (Claude Fable, REQ-00016411): VirtualHost byte TCP -
VirtualLinux/VirtualWindowsServer answer TcpEndpoint interface
(connect/listen/tcpSendData/pump/advanceTick/callbacks) on the
same one card, service table == listeners, tcpConnect unchanged,
nextHopMac documented for neighbours. LDAP bytes witnessed
PC->DC. Tests run_virtual_host_tcp_tests.rex 33 checks.
integration.json version 3.5, publish path
packages/oorexx_cisco_switch_v3.5.

## High availability (v3.6)
Yes, it has HA now, and split brain is reproduced rather than
sanitised. src/HighAvailability.cls:
- FirstHopGroup HSRP/VRRP: priority, virtual MAC
  (0000.0c07.acXX / 0000.5e00.01XX), hello/hold timers, track
  interface decrement, preempt with delay, gratuitous ARP on
  becoming Active, failover on interface down. CLI: standby/vrrp
  ip/priority/preempt [delay minimum N]/timers/track, show standby
  with effective priority. VRRP config round-trips as vrrp, not
  standby.
- StackWiseCluster: member number/priority, master election,
  power-off failover, returning old master does not reclaim,
  duplicate member number named and renumbered on merge, stack
  cable partition. CLI: switch priority, switch N provision,
  show switch.
- DualSupervisor: SSO/RPR, standby sync, unsynced/version-mismatch
  SSO switchover refused by name, failure promotion, heartbeat
  partition promotion. CLI: redundancy mode sso|rpr, show redundancy.
- Split-brain fencing (the OS4 stale-primary fault, applied here):
  HaFence epoch + witness reachability. A partition can make two
  Actives/Masters/supervisors; only the witness side can claim the
  next epoch. The stale primary's replicated writes and whole-state
  copies are refused by name (FENCED stale-primary), and on heal
  epoch beats priority: stale steps down and resyncs, never copies
  stale state over the new primary.
Demo: REXX_PATH=src rexx demo_ha.rex
Tests: tests/run_ha_tests.rex (65 checks).
Limits: tick timers, stack/heartbeat paths are modelled links
(cutLink/healLink), witness is an explicit reachable set,
replicated state is a key/value model of config/booking state,
not NSF forwarding-plane continuity.
integration.json version 3.6, publish path
packages/oorexx_cisco_switch_v3.6.

## v3.6.1: HSRP hellos on the wire (Claude's both-Active finding)
v3.6 CLI election only looked at the directly connected peer
interface, so SVI groups (no connector on an SVI) each saw only
themselves, and equal priorities tie-broke to self: two switches
pinging happily both said Active. Hellos are now real multicast
frames (224.0.0.2/1985, VRRP 224.0.0.18) sent out the actual
ports carrying the group VLAN, traversing port/connector faults,
STP blocking, trunk pruning and ACLs, flooded in-VLAN by
receivers (duplicate-suppressed), and recorded only where they
arrive. Election is directed, from heard hellos: priority, then
higher interface IP, then higher MAC; preempt/delay and track
decrement apply. FirstHopGroup uses the same frames, so an
unplugged group never elects as one. Cut the cable (or prune the
hello VLAN) and both sides go Active; heal and one steps down.
show standby names the heard peer and hello tx/rx counters.
SVI standby config also round-trips in running-config now.
Tests: tests/run_ha_tests.rex (78 checks).
integration.json version 3.6.1, publish path
packages/oorexx_cisco_switch_v3.6.1.

## v3.6.2: PC traffic, lease fence, hold timers, speed
Claude's attacks REQ-00016589 (5 fails) and REQ-00016545
(6 left) fixed at cause; each reproduced failing first.
- PC's own traffic: a frame addressed to the switch (hardware
  MAC, or virtual MAC while Active) is taken, not flooded.
  ICMP echo to an SVI's own address or to the VIP is answered
  (VIP replies from the virtual MAC); ARP who-has for the VIP
  is answered only by the Active, with the virtual MAC -- a
  Standby stays silent and L2-forwards the broadcast, so an
  Active beyond it still hears it. With ip routing, gateway
  frames are routed between connected SVI VLANs (longest-prefix
  connected route; no static-route CLI modelled), resolving the
  destination by ARP in the egress VLAN and originating out the
  real ports/connectors with the egress virtual MAC while
  Active. Decisions name it: LOCAL-REPLY, ROUTED ... via MAC,
  DROP no-ip-routing / no-route / arp-no-reply. PC to server
  works before, during (after hold) and after failover/heal
  with no change on the PC.
- Typed hold timers steer the typed election: standby waits
  the configured hold ticks since the last Active hello before
  taking over (timers 1 8: still Standby after 2 ticks).
  Immediate takeover only on initial election, a peer heard
  alive but not Active, or direct link loss.
- Lease fence: the epoch holder renews each tick while up,
  Active/Master and witness-reachable. A partition challenger
  where both sides reach the witness cannot steal the lease
  from a renewing holder (claim refused, token 0, writes
  fenced; it may still go Active for local hosts). Claim
  succeeds on lease expiry, or forced when the holder is down
  or was heard and is being preempted. On heal, higher
  priority + preempt retakes Active with a new epoch, as the
  typed standby does; a stale write before that tick is still
  fenced, and data is never copied stale over new. Without
  preempt a returning higher priority stays Standby.
- Write gates: power-off stack master, shut-down HSRP active
  and down/not-active supervisors cannot write before the next
  tick (FENCED not-master / not-active, named).
- Stack renumber: master keeps its number, then higher
  priority, then earlier joiner; the newcomer is renumbered.
- Dual supervisor heartbeat is one link with two ends: cutting
  or healing by either name acts on the same link, and a healed
  short cut no longer counts toward the next promotion.
- Speed: STP is no longer recomputed for every hello frame.
  Edges are computed once per converge, an unchanged topology
  fingerprint returns the cached state, and the frame path
  skips STP while clean (changes announce themselves).
  Witness here: 20 ticks of a 3-switch triangle 6.5s -> 0.24s.
Tests: tests/run_ha_tests.rex (116 checks, was 78); full
run_tests.sh 37 suites ALL PASS.
Limits: connected routes only (no static/default route
forwarding, no TTL decrement modelled), one pending local/
routed delivery per switch at a time (synchronous model),
lease span is the group hold timer (FirstHop) or 3 ticks
(stack/supervisor).
integration.json version 3.6.2, publish path
packages/oorexx_cisco_switch_v3.6.2.
