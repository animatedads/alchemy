# Emulated common cloud platforms v1.5.1

Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.

A customer models their cloud setup — AWS firewall, Azure, Google, Oracle,
IBM, an I series in the cloud — on the other side of the virtual
network, breaks it safely, and rewinds. Steel Cage material: no
sockets, no real cloud, nothing can be plugged into the wrong network.

## Shape

- `src/Cloud.cls` — `.Cloud` provider-neutral base: account/tenant,
  region, VPC/VNet, public/private subnets, route tables (main-table
  fallback trap included), internet gateway, NAT gateway, security
  groups (stateful, allow-only, default-deny ingress), NACLs
  (stateless, lowest number wins, ephemeral-return trap), instances,
  load balancer (round-robin, skips unhealthy), DNS zone with TTL
  cache, object buckets, IAM users/roles/policies (explicit deny
  wins, implicit deny named), quotas, journal of who did what,
  deterministic ticks, freeze/thaw by journal replay (state digest
  identical), fault injection, audit findings. Named refusals —
  nothing silently succeeds.
- `src/Providers.cls` — dialects as subclasses with their own CLI
  shapes and traps, faithfully reproduced, not sanitised:
  - **AWS** (`aws ec2 ...`): SG default deny, 0.0.0.0/0 ssh foot-gun
    works and audit flags it, route-table association forgotten,
    NAT in a private subnet created happily and never works, IGW
    detached = public subnet dark, S3 public bucket, IAM `*:*`,
    default SG self-referencing all ports.
  - **Microsoft Azure** (`az ...`, `src/Azure.cls`): resource
    groups own everything (deleting one deletes its contents),
    VNet/subnets, NSGs stateful priority 100-4096 with defaults
    65000 AllowVnetInBound / 65001 AllowAzureLoadBalancerInBound /
    65500 DenyAllInBound (and outbound pair), subnet NSG and NIC
    NSG must BOTH allow, ASGs, UDRs (None blackholes,
    VirtualAppliance forces Azure Firewall, which demands
    AzureFirewallSubnet), Bastion (AzureBastionSubnet /26+),
    public IP Basic open-by-default vs Standard secure-by-default,
    default outbound access implicit SNAT, VNet peering
    non-transitive with gateway-transit escape, managed identity
    + RBAC scope inheritance (Contributor cannot grant), storage
    account public access two switches. az CLI create/show/list/
    delete/revoke equivalents, options by name.
  - **Google Cloud** (`gcloud compute ...`): firewall priority
    (lowest number wins), implied deny ingress, target tags vs
    untagged, shared VPC host/service project refusal.
  - **Oracle OCI** (`oci ...`): compartments required, security
    lists (subnet-level) vs NSGs (instance-level), route rules.
  - **IBM Cloud** (`ibmcloud is ...`): VPC, security groups,
    floating IP, PowerVS IBM i — a virtual I series in the cloud.
- `src/Stubs.cls` — behavioural stubs (instance ping/http/ssh-shaped,
  database SELECT/INSERT, IBM i 5250 sign-on) and the adapter hook:
  subclass `.CloudBehaviour`, override `answer(cloud, instance,
  proto, port, payload)`, `cloud~registerBehaviour("mine", .Mine~new)`,
  `cloud~setBehaviour(instance, "mine")`. Plug your own work in the
  same way.
- `src/CloudEndpoint.cls` — `.CloudEdge` endpoint for the Cisco
  switch (`~/workspace/cisco-switch/`, ADAPTER.md contract: VLAN 0
  untagged, tick pumping, vary notify). Customer network one side,
  cloud the other; optional VPN-shaped trusted source subnet and
  allowed-VLAN restriction. Wrong VLAN / wrong source dropped by name.

## Packet evaluation

`cloud~evaluate(srcIp, dstIp, proto, port)` walks the glass box and
names the hop that kills it: no-route, igw-detached, nat-outbound-only,
nat-has-no-internet-route, nacl-inbound/return-deny, sg-ingress-deny,
gcp-implied-deny, az-outage, cert-expired, quota, and so on.
`cloud~request(...)` adds the stub's answer when it gets through.
Trusted networks (`addTrustedNetwork`, VPN/DirectConnect-shaped)
reach private addresses; the internet does not.

## Chaos

`injectFault(name, target)`: `az-outage`, `route-blackhole`,
`sg-rule-deleted` (by other-admin, journalled as such; target
`sg|dir|proto|cidr|ports`), `dns-stale`, `nat-exhaustion`,
`clock-skew` (cert expiry), `quota-exceeded`, `region-evacuation`.
`clearFault` reverses; unknown faults refused by name.

## Run

```
REXX_PATH=src rexx tests/run_tests.rex
REXX_PATH=src:../cisco-switch/src rexx tests/run_endpoint_tests.rex
REXX_PATH=src:../cisco-switch/src rexx demo_cloud.rex
REXX_PATH=src rexx demo_azure.rex
REXX_PATH=src rexx demo_interrogate.rex
REXX_PATH=src rexx demo_change_tester.rex
```

304 checks (257 package + 28 change-tester + 18 v1.5 return-path + 1 endpoint), ALL PASS, including a 5250 reply from the IBM i stub
through the real switch to a PC endpoint.

## v1.1 (Claude REQ-00016225)

- CLI options parsed by name in any order (`--opt value` and
  `--opt=value`) in all four dialects; unknown options, missing
  values and missing required options refused by name.
- AWS instance with no SG gets the VPC default SG
  (`default-<vpc>`), inbound same-group only — not open, not the
  whole VPC cidr.
- Duplicate private IP in a subnet refused; overlapping subnet
  CIDRs in a VPC refused (same CIDR in another VPC is fine);
  subnet wider than its VPC refused.
- AWS `create-security-group`, `describe-security-groups`,
  `describe-instances`, `describe-route-tables`,
  `revoke-security-group-ingress`/`-egress`; IBM equivalents
  `security-group-create`, `security-groups`, `instances`,
  `routing-tables`, `security-group-rule-add`/`-delete`.
  Describe of an unknown name is refused by name.

## v1.4.0 — test the firewall change script

`src/ChangeTester.cls`: snapshot the cloud, run a customer script
(aws/az/gcloud/oci/ibmcloud-shaped lines, generic DSL, or `rexx:`
ooRexx lines) against the emulation, then probe flows with
`evaluate()` against named assertions (`expect` flow ALLOW/DROP,
`expectAudit` present/absent). PASS/FAIL per assertion, named:
script said OK but nothing changed (`ok-but-no-change`), wrong
account/region (declared or `--region` inside the script; nothing
applied), partial failure mid-script (line named, skipped counted,
earlier lines already applied), eventual consistency (stale-read
window in ticks, converged after), non-idempotent second run
(duplicate authorize flagged; revoke-then-authorize is the safe
shape). Rollback plan generated from the journal delta, newest
first, manual steps named never omitted; `applyRollback` verifies
the digest returns to the snapshot. Demo: ssh opened to the world
by mistake is caught by probe and audit, rolled back, corrected
script passes. Limits: eventual consistency is simulated at the
tester (stale verdict labelled, ticks advanced), rollback covers
journalled DSL actions, creates need manual deletes in the model.

## v1.3.0 — interrogate the horrible APIs

`interrogate aws|azure|gcp|oci|ibm firewall` (also via each
dialect's `cli`, plus native `gcloud compute firewall-rules list`
and `oci network security-list list`): vendor-shaped verbose
describe output, authentically useless — AWS ARNs/RequestId,
Azure etag/provisioningState/resource ids, GCP selfLink/
fingerprint, OCI ocids/lifecycle-state, IBM crn/href/total_count —
with pagination (`--page-size`, opaque `NextToken`, invented
tokens refused in vendor error shape), throttling
(`--throttle-after N`: ThrottlingException / 429 TooManyRequests /
RESOURCE_EXHAUSTED) and eventual consistency (`--stale` serves
the snapshot from the last fresh read and says so; the audit
believes the stale page, as yours would).

Underneath, the audit layer the vendors do not give you:
`firewallAudit()` plain-English verdict per rule — EXPOSED
(0.0.0.0/0 ssh/rdp/database/all-ports), SHADOWED (lower priority
number covers it), REDUNDANT, UNUSED (hit count 0; counters
instrument SG/NACL/GCP/Azure NSG+firewall evaluation),
DOES-NOTHING (attached to nothing / tag no instance has),
WRONG-LAYER (allows here, denied at subnet/NIC/NACL layer) —
plus `effectiveRules(instance)` layer by layer. `--audit-only`
and `--raw-only` split the two. Ids/timestamps deterministic
from names/ticks. Hit counters and API state are not frozen;
thaw resets them.

## v1.2.0

- Azure dialect above. Also fixed journal replay of
  create-instance with no security group (field shift).

## Limits (named)

- In-process only; no sockets, no real provider APIs, CLI subsets only.
- Payloads are tokens, not protocol bytes; stubs answer shapes.
- One region/AZ set per cloud object; no cross-region peering model yet.
- IPv4 only. No BGP/DirectConnect routing beyond trusted-network flag.
- Freeze/thaw replays the journal; faults and behaviour objects are
  not replayed (re-register behaviours after thaw).
- Journal contains actions as typed; treat as sensitive.

## v1.5.0 — return path to own network (REQ-00016447)

A machine in the virtual cloud can now open connections back to the
customer's own network, so a second domain controller there gets its
copy of the domain. `createVpnGateway`/`attachVpnGateway`/
`createVpnConnection(name, remoteCidr)`, route target `vpn:name`
(longest-prefix, so it beats the NAT default), `openConnection
(instance, dstIp, proto, port)`, and `domainReplication(instance,
dcIp)` checking AD ports 53/88/135/389/445/464/636/3268/3269 with
per-port verdicts and REPLICATION-OK/BLOCKED. Stateful return is
exact: reply to the ephemeral port the cloud machine opened from
(`ephemeralFor`) needs no SG ingress rule, over VPN or NAT; any
other inbound port is a new connection and stays SG-gated. Traps
named: private destination via NAT/IGW refused
(`private-destination-via-nat` — NAT cannot carry own network back),
detached gateway, remote mismatch, `vpn-tunnel-down` fault.
Freeze/thaw replays VPN setup from the journal.

## v1.5.1 — two wrong verdicts fixed (REQ-00016485)

- **VPN tunnel down is down both ways.** With `vpn-tunnel-down`
  injected, cloud->home was dropped but home traffic still got in:
  the trusted-network entry added at `createVpnConnection` (and
  established-flow state) bypassed the tunnel check on the inbound
  path. Inbound from a down tunnel's remote network now drops
  `vpn-tunnel-down`, new connections and established returns alike;
  clearing the fault restores both directions. A trusted network
  with no VPN is unaffected.
- **No false REPLICATION-OK.** `domainReplication` tested the nine
  fixed AD ports but not the dynamic RPC port replication moves to
  after endpoint mapper 135, so nine-open said OK while real
  controllers fail with error 1722. It now also checks the whole
  dynamic range (default 49152-65535) exactly, by probing SG/NACL
  rule boundaries, and names `rpc-dynamic-blocked`,
  `first-blocked-port` and `error-1722`. Pass a third argument to
  model a restricted/static NTDS RPC port (`"50000"`) or the
  legacy range (`"1024-5000"`).
