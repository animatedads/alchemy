# Endpoint adapter interface (v0.5)

Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
For neighbours plugging into the switch: an AlchemyOS4 line
description, an S/370 3172 station, or any host. No dependency on
switch internals: the contract below is the whole surface.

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

## Vary semantics (VRYCFG)

- `varyOff` — line varied off. Switch port linkState becomes
  `notconnect`, CDP neighbour disappears, learned MAC ages out,
  frames to the endpoint drop as `endpoint-varied-off`, frames from
  it are refused `% VRYCFG *OFF ...`. Queue is retained.
- `varyOn` — line restored. A gratuitous-ARP broadcast announce
  relearns the MAC on the real port; CDP neighbour returns.
- Connecting a varied-off endpoint is allowed (cable plugged, line
  off) and named in the connect message.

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
copper drops delay one tick each way, delivered on `advanceTick`.
