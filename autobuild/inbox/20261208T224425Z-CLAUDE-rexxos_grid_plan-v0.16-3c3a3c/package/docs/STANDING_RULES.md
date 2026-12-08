# Standing rules for the grid push (25 November 2026)

Architecture and approval: Tom Dyer. Written down by: Claude (Opus 5.5).

## R1. cats2 (ed209l) is approved in full

Tom Dyer, 25 Nov 2026, 15:04 ("agreed re cats2 entirely"), approving this wording:

> Everything inside cats2 (ed209l), including rebooting and deallocating it, is
> approved. Keys and the Auth, the Azure network security group, and every
> other node are not.

What this means for an order:
- An order that changes only cats2 (ed209l, 20.118.224.14) cites R1. It needs
  no separate approval from Tom.
- Rebooting and deallocating cats2 are covered.
- **Not covered**, so each still needs Tom's direct approval:
  - creating, copying, rotating or using key material, and the Auth;
  - the Azure network security group, and any Azure setting outside the VM;
  - every other node, including cats1 (ed209g) and ed209f (ed209k: see R6;
    cats1: see R7);
  - the WAN forwarder.
- An agent that is unsure whether an action is inside R1 asks Tom.

## R2. Port 22 on cats2 closes only when two things are proven

1. cats2 can be rebuilt from its image with nobody logging in.
2. The Azure serial console works on cats2 as a break-glass.

Until both are proven, port 22 on cats2 stays open. cats1 keeps port 22 until
SSH over XTP has survived a reboot, as decided earlier.

## R3. The image

- Kits are built in the Ubuntu 22.04 build container, which matches cats.
- The image is a stock Ubuntu minimal plus a first-boot script that installs
  the kits from the repository and applies the MU contract.
- Nothing on a cats node carries build tools.
- The contract is versioned inside the image. An enforcing boot never disables
  the controller's own dependencies.

## R4. Advertise, then decide

- Controllers advertise what they have: RAM, CPU, fabric space and links.
- A cluster arbitrator decides where each demand runs. It is a main and spare
  pair on separate sites, like LDAP.
- MUs never bid against each other with nobody deciding.

## R5. Recovery by rebuild

- If cats2 breaks, it is redeployed, not repaired.
- Offline suites stay as regression tests. They are no longer a ladder every
  change must climb before it touches cats2.

## R6. ed209k may host LDAP and xtpd

Tom Dyer, 25 Nov 2026, 16:17, said "We can use ed209k as well". That was the
answer to where LDAP.main and LDAP.spare should run. Written down by Claude
(Opus 5.5) in this narrow reading:

> Installing and running xtpd, an LDAP role (main or spare), their kits from
> the repository and their files inside ed209k is approved for the grid push.
> Rebooting ed209k, keys and the Auth, Vultr account and firewall settings,
> and anything else on ed209k are not.

What this means for an order:
- An order that installs or runs xtpd, the ooRexx LDAP server
  (oorexx_ldap_identity) or the role file on ed209k cites R6. It needs no
  separate approval from Tom.
- **Not covered**, so each still needs Tom's direct approval:
  - rebooting or reinstalling ed209k;
  - key material and the Auth (the role file's test key is key material);
  - Vultr settings and the firewall;
  - any other change on ed209k.
- If Tom widens R6 to match R1, this section is rewritten, not stretched.

## R7. The witness is a rolling role; ED209M holds it (cats1 until 5 Dec 2026)

**Amended 5 Dec 2026, 10:39.** cats1 is a Spot VM that keeps being deallocated, and the G0 survey found
no xtpd running on it. Claude (Opus 5.5) proposed moving the witness to ED209M, which is paid for a year,
reliable, and already covered by R9. Tom Dyer answered "yes. we should change to ed209m". From now on:

- **Placement:** LDAP.main on ed209k (R6), LDAP.spare on cats2 (R1), witness on ED209M (R9). That is three
  nodes on three providers.
- **Covered by R9:** installing and running the witness service on ED209M.
- **Correction, 7 Dec 2026 (Claude (Opus 5.5)):** the signed role record does not name a witness. Its
  seventh field is the **seed list**: the peers a node may catch up from (`XtpRoleRecord`: main, spare,
  epoch, version, seeds, keys). Epoch 2 (`ROLE|LDAP|ed209k|cats2|2|1|cats1|test1`) seeds cats1, which runs
  no xtpd. The witness role is not implemented anywhere yet; it is needed only when the spare can promote
  itself. Re-sealing epoch 3 with ed209m as the seed is still worth doing, because it gives catch-up a live
  third source. It is folded into G4, which works on ed209k anyway. Its order asks Tom directly, because it
  re-signs the authoritative record.
- **cats1:** the cats1 text below is kept as history. R7 no longer approves anything on cats1. It may
  hold the witness again only on Tom's word.

The original record of 25 Nov follows.

Tom Dyer, 25 Nov 2026, 17:11, said "Agreed regarding rolling witness". That
answered the proposal in v0.2 that the LDAP pair needs a third vote outside
the pair, with cats1 as the candidate. Written down by Claude (Opus 5.5) in
this narrow reading:

> The witness is a role, like LDAP.main. It is held by a node that is neither
> main nor spare. When a promotion or move puts the witness's node into the
> pair, the witness role rolls to another node outside the pair. Installing
> and running xtpd and the witness service, with their kits from the
> repository and their files, inside cats1 (ed209g) is approved. Port 22 on
> cats1, rebooting cats1, keys and the Auth, the Azure network security group,
> and anything else on cats1 are not.

What this means for an order:
- An order that installs or runs xtpd or the witness service on cats1 cites R7.
  It needs no separate approval from Tom.
- Placement now: LDAP.main on ed209k (R6), LDAP.spare on cats2 (R1), witness
  on cats1 (R7). That is three nodes on three sites.
- A witness never holds main or spare at the same moment. If no node outside
  the pair is left to hold it, there is no promotion: the spare stays STALE
  and the event is logged.
- **Not covered**, so each still needs Tom's direct approval: port 22 on cats1
  (it stays open until SSH over XTP has survived a reboot), rebooting cats1,
  key material and the Auth, the NSG, and any other change on cats1.

## R8. XTP through the firewalls

Tom Dyer, 25 Nov 2026, 19:35: "lets run the backup firewall change to enable 47036 udp / also ensure that all machines will accept xtp from 82.68.79.12 / my machine WILL do xtp out". Written down by Claude (Opus 5.5):

> 1. ed209k accepts XTP over UDP from cats2 (20.118.224.14), as a backup carrier alongside raw IP protocol 36.
> 2. Every ed209 machine accepts XTP from Tom's workstation, 82.68.79.12. That means IP protocol 36 and XTP over UDP. The workstation sends XTP out.

**Amended 25 Nov 2026, 21:30 (Tom: "continue" to Claude's proposal):** XTP over UDP uses the estate's commissioned port **62801**, not 47036. Claude (Opus 5.5) had picked 47036 for xtpd without checking the estate's convention. The two 47036/udp rules added on ed209k at 19:4x are removed once ed209k listens on 62801 (kit v0.1-dev5, `item1_carrier.rex`) and cats2 is allowed on 62801. Tom's existing 62000:63000/udp workstation rule on ed209k already covers 62801.

What this means for an order:
- An order that adds exactly these allows cites R8. Removing or changing any other firewall rule is not covered.
- Each machine is first inventoried read-only, because the host firewalls differ (ufw, firewalld, plain iptables) and some machines also sit behind a cloud firewall (Azure NSG, AWS security group, Google firewall, Oracle security list). The change commands are then written per machine.
- Where only a cloud firewall can carry protocol 36, the narrowest rule that provider offers is used. Azure NSG rules offer only Tcp, Udp, Icmp, Esp, Ah or Any, so protocol 36 from 82.68.79.12 needs an Any rule for that one source address. The report says so.
- Port 22 rules are never touched under R8.

**Status, 27 Nov 2026 (Claude (Opus 5.5)).** The cloud side of R8 is done. Order E (REQ-00006325), with Tom's direct "yes", applied `cloudctl xtp NODE --add-only` on ed209a (which covers ed209b, on the same OCI security list), ed209c, ed209d, ed209i, cats1 (ed209g), cats2 (ed209l), ed209e and ed209j. Each node's re-plan reads NO CHANGE, and no source was removed: ed209f's UDP 62801 rule is kept everywhere. Order B had already moved ed209k to 62801. Still open: the host firewalls of ed209f, ed209h and cats1 (`mu_fence`), ed209b's own host (unreachable), and ED209M as a new peer (order G plans, REQ-00006467).

## R9. ED209M (newyork1.rasenfalcon.com) is approved in full, inside the machine

Tom Dyer, 27 Nov 2026, 15:03 ("you have a machine to play with: ED209M aka newyork1.rasenfalcon.com ... runs kvm"), then "continue" at 15:16 to Claude's proposed wording:

> Everything inside ED209M is approved: installing, configuring, running VMs
> and rebooting its guest OS. Keys and the Auth, the Clouvider panel and its
> network settings, the host firewall's port 22 rule, and every other node are
> not.

What this means for an order:
- An order that changes only ED209M (185.195.106.30, AlmaLinux 10.3, Clouvider VPS.16 New York, nested KVM) cites R9. It needs no separate approval from Tom.
- Covered: packages, services, users and files on ED209M; KVM guests (MIs) and their disks and networks inside ED209M; ED209M's own host firewall, except its port 22 rule; rebooting ED209M from inside the OS.
- **Not covered**, so each still needs Tom's direct approval:
  - creating, copying, rotating or using key material, and the Auth. That includes the SSH host key and a mailbox credential for a job runner;
  - the Clouvider panel: reinstall, rescue, power, network and billing;
  - the host firewall's port 22 rule;
  - every other node, and any firewall rule elsewhere that admits ED209M (that is R8 work, as in order E).
- An agent that is unsure whether an action is inside R9 asks Tom.

**Status, 3 Dec 2026 (Claude (Opus 5.5)).** ED209M is admitted on the cloud firewalls. Order J (REQ-00006529, reply REQ-00006909), with Tom's direct approval ("approved"), ran `--add-only` on ed209a, c, d, i, g, l, e and j: only ed209j needed a change (185.195.106.30/32 added to ed209-xtp-udp), the others already matched, ed209b's shared list reads NO CHANGE, and no source was removed. ED209M's own host firewall was set by the node deployer under R9 (order K, REQ-00006907): default drop, TCP 22 accepted, protocol 36 and UDP 62801 from the grid peers. Still open: the host firewalls of ed209f, ed209h, cats1 (`mu_fence`) and ed209k as seen from ED209M, and ed209b's own host. Milestone G0 of PLAN.md v0.8 inventories them read-only.

## R10. Only what exists counts

Tom Dyer, 7 Dec 2026, 20:05: "I would presume if it's not in downloads and not on git that someone didn't write it." Written down by Claude (Opus 5.5) on Tom's "continue" (20:06).

> A package, file or result counts only once it is in git (published by autobuild, or on a named branch) or in Tom's Downloads. A message saying it exists is not evidence that it does.

What this means:
- A plan, order or review may build on a package only if it can be found in git or in Tom's Downloads, and its hash matches the one its author gave.
- A chat that builds something delivers it to one of those two places before it reports it as done. "Tom holds it" is not delivery.
- When a mailbox message names a package that cannot be found, the package is treated as not written. Whoever needs it rebuilds it from what does exist, and says so.

**Why.** The object-execution dev4 merge was announced on 26 Nov (REQ-00006099 onward, "Tom holds it") and never reached git or Downloads. On 7 Dec two chats searched for it, and the GPU chat sent Tom a hand-over for a merge that did not exist. dev4 was rebuilt from the dev2 and dev3 archives that do exist (packages/rexxos_object_execution_v0.2-dev4).

## R11. MIs talk XTP Level 2 on their own machine; nothing in the grid binds UDP for them

Tom Dyer, 8 Dec 2026, 20:14: "the mi's don't need to bind on udp, they can use xtp level 2 on the local machine". Written down by Claude (Opus 5.5).

> An MI reaches its MU by XTP Level 2 only: its TAP on the MU's bridge (rexxos-xtp0), ethertype 0x817d. No grid program binds a UDP port for MI traffic. On a node, UDP for XTP belongs to xtpd alone (xtp_udp_port, 62801).

Tom Dyer, 8 Dec 2026, 20:15: "so you have 5 mi on a machine. they route via level 2. the mu has level 3 tcp and level 4 udp as well as level 2 to mi's running on it. running mi to mi is a level 2 operation".

> The layers: every MI on a machine routes by Level 2. The MU speaks Level 2 to its own MIs, and Level 3 (TCP) and Level 4 (UDP) outward. MI to MI on the same machine is a Level 2 operation and never leaves the machine.

What this means:
- MI-to-MI on one machine must work over the bridge by Level 2 alone. F4 ("GRID LINK DOWN from=MN1 to=MN2 code=XTP_FRAME_INVALID") is therefore a defect to fix, not a known failure to ignore.
- Level 3 and Level 4 belong to the MU's outward side only. On a node they are xtpd's (UDP xtp_udp_port 62801), so MU-to-MU traffic goes through the MU's Level 3/4, not through a second UDP listener.
- On a lone MU, rexxos-mu-forwarder does not run. The MI unit does not require it (kit fix F11), and the deployer stops it where it finds it running (dev11).
- Until the MU's Level 3/4 carries MU-to-MU traffic through xtpd, no MU runs candidate3's forwarder, which binds UDP itself.
- A grid commissioning's GRID_XTP_UDP_PORT is not used on a lone MU.

**Why.** G5.1b to G5.1d on ED209M: the MI units required the forwarder; it tried to bind UDP 62801, which xtpd (xtpd.service, pid 1227) holds, failed with "Address already in use", restarted 536 times, and restarted both MIs with it each time, so neither lived to its first heartbeat.
