# Cloud adapter interface v1.0

Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.

## Plug your own work in as an instance behaviour

```rexx
::class Mine public subclass CloudBehaviour
::method answer
  use arg cloud, instance, proto, port, payload
  return "my-service answers" payload
::requires "Stubs.cls"
```
Then `cloud~registerBehaviour("mine", .Mine~new)` and
`cloud~setBehaviour("web1", "mine")`. `cloud~request(...)` calls it
only after the packet survives routing, NACL, firewall and SG.

## Plug the cloud into the switch

`.CloudEdge~new(name, mac, ip, vlan, cloud, vpnSubnet, allowedVlan)`
is a `NetworkEndpoint` (cisco-switch ADAPTER.md contract). Connect
with `.NetworkConnector`, pump ticks with `edge~pump`, vary off/on
inherited. Frames to cloud addresses are evaluated by the cloud;
ALLOW replies through the switch, DROP names the hop. Source
outside `vpnSubnet` or on the wrong VLAN is dropped by name.
