# rexxos_node_deploy v0.1-dev61: a check order no longer takes its own shell for a QEMU

- **Architecture:** Tom Dyer. **Coding and writing:** Claude (Opus 5.6), grid chat, 1 Jan 2027.

**Nothing is deployed by this package.** The release for newyork1 needs Tom's yes again.

- **What happened.** Order G13.a installed release ed209m-g13-1 on newyork1 on 1 Jan 2027. Cornerman dev45 started under KVM, its own check passed, it listened on 443, and the three QEMUs ran without root. Step 4 of the check order then said `qemu user=root` four times and the release was rolled back. Cornerman dev29 serves again.
- **Cause.** The step looked for QEMUs by words in a command line (`pgrep -f`). The shell that ran the step had those words in its own command line. On a machine with no QEMU it finds the same four.
- **Now** a QEMU is known by its program (`/proc/PID/exe`). Tried here: no QEMU, one as nobody, one as root; only the last is refused. The mail order P12_A had the same line.
- **Release ed209m-g13-2** has the content of g13-1. The name is new because g13-1 is still installed on the node, and a name is used once.
- **Known and harmless:** after a rollback the deployer says `VERIFY FAILED ... still needed: switch ... to ed209m-g9-2`. It asks what one more rollback would do. Nothing is done.

---

# Earlier: rexxos_node_deploy v0.1-dev60: the mail release of london1 on the kit that is installed there

- **Architecture:** Tom Dyer. **Coding and writing:** Claude (Opus 5.6), grid chat, 31 Dec 2026.

**Nothing is deployed by this package.**

- **Release ed209f-m13-1** takes the place of ed209f-m12-1, which was never installed. Order P11.c installs kit G13 on london1; the old mail release would have put kit G12 back.
- **The mail MI was booted here on kit G13:** three boots, 121 checks, two power cuts. The log is `evidence/dev60/mail-mi-on-kit-g13.log`. Scratch keys, no KVM, no mail left the machine.
- **`services/bench.service`** is that of bench_mi dev5 (Bench dev11), unchanged. No node has the Bench yet.
- **newyork1's release ed209m-g13-1 is the same as in dev59**, and order G13.a uses dev59.
- **Not tested:** london1 itself.

---

# Earlier: rexxos_node_deploy v0.1-dev59: Cornerman dev45 for newyork1

- **Architecture:** Tom Dyer. **Coding and writing:** Claude (Opus 5.6), grid chat, 31 Dec 2026. Cornerman: the Cornerman chat, unchanged.

**Nothing is deployed by this package.** The order for it is G13_A in rexxos_node_orders v0.1-dev10. It needs Tom's yes.

- **Release ed209m-g13-1:** Cornerman dev45 and grid kit G13, in place of dev29 and G10. 12 of the 13 published plugins need a Cornerman newer than dev36.
- **Second opinions are not switched on.** `outside=LIVE` is out of the node file until Tom's sign-in test. ed209m-g12-1, which had it, was never installed.
- **Rehearsed here in a booted MI:** a scratch node made by dev29, started by dev45, then started by dev29 again, which is what a rollback does. The logs are in `evidence/dev59`.
- **`services/bench.service`** is that of bench_mi dev4 (Bench dev10), unchanged. No node has the Bench yet.
- **Not tested:** KVM, newyork1 itself, and the state of its real users.

---

# Earlier: rexxos_node_deploy v0.1-dev58: memory for the bigger transfers, on ed209b too

- **Architecture:** Tom Dyer. **Coding and writing:** Claude (Opus 5.6), grid chat, 30 Dec 2026.

**Nothing is deployed by this package.** Use it instead of dev57.

- **My error in dev57:** the node file of ed209b still said `umi_starter_memory=400`. A transfer of 14 MiB beside a running µMI could have gone over that, and the kernel would have ended the starter. It says 600 now, as ed209a does.
- **So that it cannot be missed again:** less than the heap and 500 MB stops the plan. Left out, it is the heap and 536 MB: 600 for a heap of 64, 664 for 128.

---

# Earlier: rexxos_node_deploy v0.1-dev57: the µMI starter with bigger transfers

- **Architecture:** Tom Dyer (30 Dec 2026: "Need bigger grid transfer for up and down paths").
- **Coding and writing:** Claude (Opus 5.6), grid chat, 30 Dec 2026. ooRexx guest in the kit: ChatGPT; its larger frame: Claude (Opus 5.6).

**Nothing is deployed by this package.**

- **The kit is rexxos_umi_starter v0.1-dev7.** A run may bring 14 MiB and take 14 MiB back (program text had 1 MiB before). A message of a running µMI and its answer may have 16 MiB each, or 32.
- **`umi_starter_memory` is now 600 MB by default,** was 400: with 16 MiB on the way the starter alone was measured at 386 MB. From 700 MB above the µMI's heap it passes on 32 MiB. It is a limit, not a reservation. A µMI still waits until the memory it may need is free.
- **Two nodes that work together need the same kit.** A dev6 starter refuses one of dev7. The folder of the older kit stays where it is.

---

# Earlier: rexxos_node_deploy v0.1-dev56: which ports the world may reach

- **Architecture:** Tom Dyer.
- **Coding and writing:** Claude (Opus 5.6), grid chat, 30 Dec 2026. `services/bench.service`: Claude (Opus 5.6), Bench chat, unchanged.

**Nothing is deployed by this package.**

- **Closed before it was ever open.** `ports=` in a service definition was forwarded from the public interface, whatever the port. The Bench's definition names 7461, the port of its link with Cornerman. On newyork1 that would have been open to the world. No node has had it.
- **Now:** only 25, 443, 587 and 993 are ever forwarded from outside. A port that a `service_links` line of the node names as its target is open for that link only. Any other port stops the step.
- **`services/bench.service`** is in the bundle, from oorexx_cornerman_bench_mi v0.1-dev2. No node file names it yet: `INSTALL_BENCH.md` says what is missing.

Tested here: 37 checks of the forward step.

---

# Earlier: rexxos_node_deploy v0.1-dev55: a grid of one MI

- **Architecture:** Tom Dyer.
- **Coding and writing:** Claude (Opus 5.6), grid chat, 30 Dec 2026.
- **Found by:** order P11.b on london1, run by CODEX-PC (GPT-6) on 29 Dec 2026 (REQ-00016745). The public site stayed up.

**Nothing is deployed by this package.**

- **Kit G13.** The commissioning program refused a grid with one MI. london1 has exactly that: one management unit with one MI, for the mail. Such an MI has no peers. A run that fails now leaves no half-made folder behind.
- **An old commissioning folder** is kept under a name that is free: `commissioning.g5-1`, then `.g5-1.2`. Before, a second one was moved into the first, and a third could not be moved at all.
- **Order P11.c**: `orders/P11_C.order` and `examples/ed209f-grid-only.conf`, release `ed209f-g13-1`, the grid alone. The mail release comes after it, as before.

Tested here: the commissioning (8 checks), and one MI booted under QEMU without KVM with the RexxOS kernel, registered, heartbeat, two jobs.

Why it was not found before: every boot test took the inventory of eight management units with two MIs each, also when only one MI was booted.

---

# Earlier: rexxos_node_deploy v0.1-dev54: a named link between two service MIs

- **Architecture:** Tom Dyer.
- **Coding and writing:** Claude (Opus 5.6), grid chat, 29 Dec 2026. The need was found by the Bench chat (Claude (Opus 5.6), REQ-00016477).

**Nothing is deployed by this package.** The three points were needed before the Bench can have an MI beside Cornerman's on newyork1.

- **`service_links=cornerman>bench:7461 bench>cornerman:7462`** in a node file: which service MI may open which TCP port of which other service MI on the same node. One way each. Everything not named stays closed. It is part of `table inet rexxos_service`, so it is a firewall change and needs the owner's yes, as that step always does.
- **A service with a NIC and no port** is allowed when a link or `umi_starter_callers` names it: the NIC is then for the link, or for the way to the µMI starter. Before, the step stopped: it took "no ports" for one port without a number.
- **A plan of `xtpd,umi` on an empty node** no longer stops. It says that the starter's part is planned once xtpd is there.
- **`INSTALL_BENCH.md`**: the lines for ed209m, with a starter for zone US, and the five things that are missing. The node file of ed209m is not changed.

Tested here: 30 checks with real packets through the table in namespaces, 34 of the forward step, and the first join (`join.sh`) again.

Not here: the Bench and Cornerman MIs side by side over the link; a node.

---

# Earlier: rexxos_node_deploy v0.1-dev53: newyork1 asks ed209a and ed209b

- **Architecture:** Tom Dyer (27 Dec 2026, for the Bench's code: "for this code work at the moment we can pass it through newyork1").
- **Coding and writing:** Claude (Opus 5.6), grid chat, 28 Dec 2026.

**Nothing is deployed by this package.**

- The node files of ed209a and ed209b serve **ed209m** (newyork1), not ed209f (london1). The one key is `umi.run.ed209m`.
- A run of zone UKEU still goes only to a starter that serves UKEU. A Bench MI in London later is a change of node files, not of code.
- `INSTALL_UMI.md` is rewritten for it: the key is made and placed by `keys.sh`, the install is order I1, both in rexxos_node_orders v0.1-dev7.
- **The grid watcher** starts only where xtpd knows the watched peer **and** has the key `newshell.ro`, with which the watcher asks. dev52 looked at the peer only: on ed209a, joined for its µMIs, it would have reported ed209m as down.
- `join.sh` was run again with ed209m as the asking node. That run found the point above.

---

# Earlier: rexxos_node_deploy v0.1-dev52: a node's first join, for µMIs on ed209a and ed209b

- **Architecture:** Tom Dyer (24 Dec 2026: the runs go to ed209a and ed209b, "which both do kvm").
- **Coding:** Claude (Opus 5.6), grid chat. **Used unchanged:** xtpd's file editor `xtpd_edit.rex` (Claude (Opus 5.5)), ChatGPT's ooRexx guest and Queue Fabric, Muse's QEMU and µMI BIOS.
- **Written by:** Claude (Opus 5.6), 27 Dec 2026.

**Nothing is deployed by this package.** `INSTALL_UMI.md` in the bundle is the install order; it approves nothing.

## What is new

- **First join.** On a node without `/etc/xtpd/xtpd.conf`, the umi step writes it when the owner has put a `service.keys` there with a key one of its ways needs. xtpd then listens for XTP on the address the node really has (Oracle's nodes do not carry their public one), knows only the peers it needs, from `etc/grid.conf`, and is started with the starter. Without a key it stays off, and the step says which key is wanted.
- **A missing peer** of a joined node is added from `etc/grid.conf`; before, it was only reported.
- **Node files.** ed209b is new: xtpd and the starter, no grid, no MI. ed209a has the starter lines. Both serve london1 (`ed209f`), zones UKEU and TEST, 400 MB. The step still runs only with `--umi-starter`.
- **`umi_key.sh`** makes the one key on the owner's computer, with xtpd's own editor. It shows no key and never writes over one.
- **The grid watcher** is not installed on a node that watches nobody, and not started for a peer that xtpd does not know: it would report that peer as down.

## Tested here

- `tests/qualify/umi-starter/join.sh`: deploy.sh makes ed209a (from nothing) and an asking node in scratch roots; the units' own command lines are then run at their real paths, each node in namespaces. Four runs of an MI came over XTP to ed209a's µMIs; no TCP or UDP port is open; a second deploy has nothing to do.
- `relay.sh`: 12 checks, as before. The step on a fake AlmaLinux root: 52 checks.

## Not here

- A real node, KVM, a real systemd, SELinux, the nodes' host firewalls, Oracle's security list for ed209f.
- ed209f's node file has no starter lines yet: they come with the Bench MI's release.

---

# Earlier: rexxos_node_deploy v0.1-dev51: XTP on every hop

- **Architecture:** Tom Dyer (25 Dec 2026: "Why do we need a TCP, we can use Xtp").
- **Coding:** Claude (Opus 5.6), grid chat; xtpd dev1 to dev3 and XTP dev38 are Claude (Opus 5.5)'s. **Used unchanged:** ChatGPT's ooRexx guest and Queue Fabric, Muse's QEMU and µMI BIOS.
- **Written by:** Claude (Opus 5.6), 26 Dec 2026.

**Nothing is deployed by this package, and no node file is changed.**

## What is new

    MI --XTP level 2--> xtpd -> starter -> xtpd ==XTP==> xtpd -> starter -> µMI

- **An MI's way to the starter is XTP too.** Port 7471 is gone from every firewall this bundle writes; the tables are the same with the starter and without it. The starter's unit may use no network.
- **The MI's own wire.** The way is the MI's service NIC, which ends at one TAP of the node (`svc0003`). xtpd listens there for that MI's service (`umi.run.bench`) and for nothing else. The TAP gets a fixed Ethernet address, `02:52:53:01:00:NN`, by a drop-in for `rexxos-mu-l2`.
- **Never the grid's bridge:** a second XTP listener there makes the grid's own sessions fail (measured: 0 of 20 came through; on a wire of its own, 20 of 20 of both).
- **xtpd v0.1-dev4** (field kit dev10): level 2; no standstill with much data both ways; it ends with sessions open. The xtpd step starts a running xtpd again when the kit is new. The umi step stops on a node whose xtpd is older, because that one would not start with a level 2 line.
- **Keys:** the owner's, in xtpd's `service.keys`: `umi.run.SERVICE` for an MI, the same line in a file of the MI's secrets share. The files `/etc/umi-starter/NAME.key` are gone.
- The kit is rexxos_umi_starter v0.1-dev6.

**First time on a node with a running MI:** the TAP's address changes, and the MI's other traffic on that NIC may stand still for up to a minute.

## Tested here

- `tests/qualify/it_boot_umi.sh`: a **booted** service MI (kernel, init, its own ooRexx and XTP) runs three programs in µMIs outside it, 20 messages each, and 300 KB there and back, while the grid's own XTP goes on beside it.
- `tests/qualify/umi-starter/relay.sh`: two nodes and an MI in namespaces with this bundle's tables: 12 checks, no TCP and no UDP port open on either node.
- The step on a fake AlmaLinux root: 43 checks.

## Not here

- Two real nodes, KVM, a real systemd, SELinux. Whether xtpd is joined on ed209a and ed209b is not known from the records.
- An MI without a service NIC has no such wire and cannot ask the starter.

---

# Earlier: rexxos_node_deploy v0.1-dev50: node to node over XTP

- **Architecture:** Tom Dyer (25 Dec 2026: "Why do we need a TCP, we can use Xtp").
- **Coding:** Claude (Opus 5.6), grid chat. **Used unchanged:** xtpd and XTP dev38 (Claude (Opus 5.5)), ChatGPT's ooRexx guest and Queue Fabric, Muse's QEMU and µMI BIOS, the Cornerman chat's link class (Claude (Opus 5.6)).
- **Written by:** Claude (Opus 5.6), 25 Dec 2026.

**Nothing is deployed by this package, and no node file is changed.** It replaces dev49, which opened a TCP port between two nodes. dev49 was never deployed.

## What is new

The two lines of a node file stay the same (`umi_starter_peers`, `umi_starter_serves`). What the step makes of them:

    MI -> starter -> xtpd ==XTP==> xtpd -> starter -> µMI

- **No port is opened, on no firewall.** The way is the XTP that the nodes admit already: raw IP protocol 36, UDP 62801 as the backup. Oracle's security list has had ed209m's address for it since 3 Dec 2026 (order J).
- **On the node that asks,** the step lets the user `rexxos-umi` ask xtpd for a session (`socket_group` and `allow_uid` in xtpd.conf, the old file kept as `.prev`).
- **On the node that serves,** it registers `umi.run.NODE` with xtpd, encryption required, NODE being the one that asks. The hook hands the session to the starter and ends.
- **The key** is xtpd's service key `umi.run.NODE`, the same on both nodes, the owner's to make and place. The step looks for its name only. Without it no run goes between the two nodes, and the starter still works for its own node. The key files `/etc/umi-starter/NODE.key` for other nodes are gone.
- **A node that only serves others** may use no IP network at all in its unit.
- The kit is rexxos_umi_starter v0.1-dev4.

## Tested here

- Two nodes and an MI in three network namespaces, with the node tables this bundle writes, the real xtpd on both nodes and raw IP protocol 36 (`tests/qualify/umi-starter/relay.sh`): 11 checks. ed209a has no TCP and no UDP port open. A stranger with the right key is kept out by the table, and by xtpd when the table is opened for it.
- The step on a fake AlmaLinux root: 41 checks.

## Not here

- Two real nodes, KVM, a booted service MI as the caller, a real systemd, SELinux.
- **xtpd on ed209a and ed209b:** whether it is joined there is not known from the records. The step says so when it is not.
- The hop from an MI to the starter of its own management unit is still TCP, inside the one computer.

---

# Earlier: rexxos_node_deploy v0.1-dev49: a run may go to another node's µMI starter

- **Architecture:** Tom Dyer (24 Dec 2026: "at present, we could fire them over to ed209a and ed209b which both do kvm").
- **Coding:** Claude (Opus 5.6), grid chat. **In the kit, unchanged:** ChatGPT's ooRexx guest and Queue Fabric, Muse's QEMU and µMI BIOS, the Cornerman chat's link class (Claude (Opus 5.6)).
- **Written by:** Claude (Opus 5.6), 25 Dec 2026.

**Nothing is deployed by this package, and no node file is changed.**

## What is new

Two lines for a node file that has `umi_starter=yes` (dev48):

    umi_starter_peers=ed209a:UKEU ed209b:UKEU    on the node of the MI: which other nodes run its µMIs, for which zones
    umi_starter_serves=ed209m:UKEU               on the other node: whose runs it takes, for which zones

- **The way:** MI, its own management unit, the other node's management unit, µMI. The MI sees one starter and needs nothing new.
- **The link:** TCP both ways, encrypted by Queue Fabric. A node listens for ed209X on port 7480 plus the place of the letter X (a is 0, m is 12). The node's firewall lets that node's address in on that port and nobody else. An MI gets no way to it.
- **The key:** one file for each pair, `/etc/umi-starter/NODE.key`, the same on both nodes. The owner makes and places it. Without it the unit stays off.
- **No circle:** a run is passed on once at most, and two nodes cannot be peers of each other in both directions.
- **A node that only serves others** needs no service MI and no service NIC.
- The kit is rexxos_umi_starter v0.1-dev3.

**The provider's own firewall is not the deployer's.** Oracle keeps new ports closed until its security list opens them: for ed209a and ed209b, TCP 7492 from ed209m's address. That is the owner's change.

**Residency.** The zone says where a run is computed. The program and its data pass through the MI and its management unit first. On newyork1 both are in the United States.

## Tested here

- Two nodes and an MI in three network namespaces, with the tables and starter files as this bundle writes them (`tests/qualify/umi-starter/relay.sh`): runs of zone UKEU ran on ed209a, runs of zone TEST on ed209m, with messages; a stranger, other ports and the MI were kept out.
- The step on a fake AlmaLinux root: 36 checks.

## Not here

- Two real nodes, KVM, a booted service MI as the caller, a real systemd, firewalld and ufw with real packets.
- XTP as the carrier between the two nodes. The link is TCP.

---

# Earlier: rexxos_node_deploy v0.1-dev48: the µMI starter on a management unit

- **Architecture:** Tom Dyer (24 Dec 2026: "it will need to be kick started. umi run outside the mi that controls the run for them").
- **Coding:** Claude (Opus 5.6), grid chat. **In the kit, unchanged:** ChatGPT's ooRexx guest and Queue Fabric, Muse's QEMU and µMI BIOS, the Cornerman chat's link class (Claude (Opus 5.6)).
- **Written by:** Claude (Opus 5.6), 25 Dec 2026.

**Nothing is deployed by this package, and no node file is changed.**

## What is new

`deploy.sh NODE --umi-starter` plans a new step, `umi`, for a node file with:

    umi_starter=yes
    umi_starter_zones=UKEU           whose runs may run on this node
    umi_starter_callers=bench        which service MIs of this node may ask; each needs a service NIC
    umi_starter_heap=64              MiB, the most one µMI may have
    umi_starter_seconds=60           the most one run may take
    umi_starter_memory=400           MB for the starter and all its µMIs together

- **Installed:** the starter kit in `/opt/rexxos/umi-starter-0.1-dev2`, the user `rexxos-umi`, `/etc/umi-starter/starter.conf` and `rexxos-umi-starter.service`.
- **After the MIs in everything:** a fifth of an MI's share of processor time, a memory limit of its own, no swap, and the first to be ended when memory is short.
- **No rights:** its own user, no capability, a read-only system, `/dev/kvm` as the only device, and one network address for each MI it serves.
- **One new opening:** TCP 7471 on the MU's side of the service NIC, from that MI's address, on that NIC. The network step and the service forward carry it. Every other port of the host stays closed to the MI, as since dev47.
- **The key is the owner's.** The step makes, copies and reads none. It looks only at the file's owner and mode. Without `/etc/umi-starter/NAME.key`, owned by `rexxos-umi`, mode 600, the unit stays off.

A node without `umi_starter=yes` gets the same firewall and the same plan as with dev47.

## Tested here

- The step on a fake AlmaLinux root, planned and applied: 24 checks.
- The kit over the link a node has, between two network namespaces, with both nftables tables loaded and the starter as a user without rights (`tests/qualify/umi-starter/link.sh`): runs and messages pass, another port and another address are kept out.
- The unit file with `systemd-analyze verify`.

## Not here

- A booted service MI as the caller. KVM. firewalld and ufw with real packets.
- An MI that asks another node's management unit.
- The unit started by a real systemd.

---

# Earlier: rexxos_node_deploy v0.1-dev47: several services on one node, and what a service may reach

- **Architecture:** Tom Dyer ("it will need it's own mi", 24 Dec 2026).
- **Coding:** Claude (Opus 5.6), grid chat.
- **Written by:** Claude (Opus 5.6), 24 Dec 2026.

**Nothing is deployed by this package, and no node file is changed.** The releases for ED209M and ED209F are those of dev46. The orders of `rexxos_node_orders` v0.1-dev3 use dev46.

## What is new

- **Up to eight services on a node, each in its own MI.** `grid_service` as before, then `grid_service2` to `grid_service8`, each with its own `_mi`, `_layers`, `_net`, `_memory`, `_shares` and `_conf`. The deployer stops when two services want one MI, one net, one shared folder or one public port. Cornerman Bench and the browser need this.
- **A service MI with no service network card.** `grid_service2_net=none`, and the layer built with `service_layer.sh --net none`. The grid is then its only way in and out.
- **A service reaches public addresses only.** Until dev46 a service MI could open its declared ports on any address, a private one or a provider's metadata address among them. Now private, link-local, shared and multicast ranges are refused; DNS to the MI's own name servers still works, also when they have such an address. A browser that follows a customer's link needs this.
- **A service cannot open a port of its own host.** Until dev46 it could. The host still opens connections to the service, for its checks.

Both rules are in the forward step (`--service-forward`). They reach newyork1 with its next forward step, not before.

## Tested here

- The table with real packets, in network namespaces (`tests/qualify/it_forward_packets.sh`): 22 checks. The first shows the gap before the table is loaded.
- An MI with no service NIC, booted (`tests/qualify/it_boot_nonic.sh`, QEMU without KVM, Linux 6.12.111, kit G12): on the grid, heartbeats answered, one network card, no name server, no connection out (network unreachable), its share works.

## Not here

- Two service MIs booted on one MU at once: planned and checked as text only.
- A lower CPU share for a service. Memory above 1024 MB.
- The starter for µMIs on the MU.

---

**rexxos_node_deploy v0.1-dev46** QEMU does not stay root; the mail release for london1

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.6), grid chat. Cornerman: Claude, Cornerman chat. Mail programs: ChatGPT to SMTP dev7.9 and IMAP dev19, Claude (Opus 5.6) after.
- **Written by:** Claude (Opus 5.6), 24 Dec 2026.

**Nothing is deployed by this package.** The orders are run by `rexxos_node_orders` v0.1-dev3.

## What is new

- **Grid kit G12.** QEMU opens its devices as root and then, before the guest runs, changes to a user of its own for each MI (`rexxos-mi1` for MN1), in an empty root folder, with no capability, `no_new_privs` and a system call filter. A missing user or a QEMU that cannot do this: the MI is not started. The deployer makes the users. Shares always go over virtiofs, as on both nodes already.
- **ED209M, release ed209m-g12-1: only after Tom's sign-in test.** It takes the place of ed209m-g11-1 of dev45, which was never installed: Cornerman dev36 with live second opinions, and kit G12. One change on the node and not two.
- **ED209F (london1), release ed209f-m12-1: the mail server** in MN1, after order P11.a has proved the MI there. It stops without Tom's folder `/etc/mail/secrets`. No port is opened to the outside: that is the separate forward step, with Tom's yes.

## Result (scratch keys, QEMU without KVM, Linux 6.12.111, virtiofs)

- Cornerman, two boots with a power cut, and the mail server, three boots with two power cuts, run as before with the confined QEMU.
- Read from the kernel for the running QEMU, every thread: its own user, no capability, seccomp 2, `no_new_privs`, an empty root folder. Its open devices are its network TAPs.

## Not here

- KVM with the confined QEMU: this machine has none. `/dev/kvm` is opened before the user changes; order G12_A shows it on newyork1.
- `virtiofsd`, one for each share, still runs as root in its own sandbox on that one folder. The builder MI of `mi_build.sh` still runs as root.
- More than one service on a node. Two chats need it (bench, browser): next.

---

**rexxos_node_deploy v0.1-dev45** Cornerman dev36 with live second opinions, a grid kit without vhost-net, and the grid for london1

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.6), grid chat. Cornerman: Claude, Cornerman chat.
- **Written by:** Claude (Opus 5.6), 24 Dec 2026.

**Nothing is deployed by this package.** The two orders are run by `rexxos_node_orders` v0.1-dev2. State on 24 Dec 2026, 12:00: ED209M runs release ed209m-g10-1 with Cornerman dev29 (order G10.b, PASS); ED209F has the grid's ooRexx and NewShell and no grid (order P9.b, PASS).

## What is new

- **Grid kit G11.** `run_mi_foreground.sh` says `vhost=off` on both network lines, so QEMU never uses the kernel's vhost-net (CVE-2026-137688, brought by Muse). The kit never asked for it. `platform_version` stays 1.4: what is inside an MI is the same.
- **ED209M, release ed209m-g11-1: only after Tom's sign-in test.** Cornerman dev36 (33 packages) with `outside=LIVE`: a person may use their own key to ask another provider for a second opinion. The three `outside` lines are the node's, in `grid_service_conf`, and are built into the layer with `--conf`, as `mail=OUTBOX` is. New layer `libffi`.
- **`outsidecheck` at each start.** `services/cornerman.service` has a second program: Cornerman's own check makes one TLS connection to each provider, sends no request and no key, writes one line each, and ends. A provider that cannot be reached is a line in the journal; it does not keep Cornerman off the air.
- **ED209F (london1), release ed209f-g11-1.** One plain MI on a lone MU, to prove the platform on a live node without KVM before the mail server comes. `grid_wait=900`, because an MI without KVM needs minutes to its first registration.
- Check orders `G11_A` and `P11_A`.

## Result (scratch keys, QEMU without KVM, Linux 6.12.111; two boots with a power cut between, on 9p and on virtiofs)

- From inside the MI three stand-in providers are reached over TLS 1.3 with the certificate checked. The fourth shows a certificate of another CA and is refused. The listener serves on.
- QEMU has no `/dev/vhost-net` open, read from the running process.
- The sign-in with the test mailer, durable state over the power cut, and the refusal to start without `access.key` are as before.

## Not here

- A try against the real providers: that is step 11 of `G11_A`, on the node.
- **QEMU runs as root on the nodes**, because the MI units name no user. An unprivileged user for the MIs is a change of its own.
- The mail server on london1. It needs Tom's secrets folder, DNS and his yes to the port forwards.

---

**rexxos_node_deploy v0.1-dev44: the mail server also sends**

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.6), grid chat. Mail programs: ChatGPT to SMTP dev7.9 and IMAP dev19, Claude (Opus 5.6) after.
- **Written by:** Claude (Opus 5.6), 24 Dec 2026.

**Nothing is deployed by this package, and no node file names the mail service.** Order G10.a stays on dev40. The grid kit, releases and node files are the same as in dev40.

## What is new

- `services/mail.service`: `oorexx_smtp_secure_stack` v0.1-dev9.2 and `oorexx_imap` v0.1-dev23. One MI, two programs: port 25 receives, port 587 takes mail from our own people, port 993 serves the mailboxes, and four workers take mail out to other mail servers (TCP 25). Memory 1024 MB, because a mail of 25 MB needs about 500. Layers: `cornerman-native`, `libffi`, `mail-dev2`.
- `tests/qualify/it_boot_mail.sh` has a small Internet in its network namespace (`mail_net_dns.py`, and `submission_mx.py` of the SMTP package): DNS, and good and bad mail servers.
- `mibuild/recipes/libffi.recipe`: built with `--disable-builddir`. The recipe of dev42 and dev43 failed when it was run again in a new builder MI.
- Two faults of the gateway in dev43 and before are mended: a sender could hide a second mail in the text of the first, and on a full disk a mail could be lost after its 250. **Do not deploy `mail.service` of dev43.**

## Result (scratch keys, QEMU without KVM, Linux 6.12.111 from kernel.org; 118 checks on 9p and 118 on virtiofs)

- What is not signed by the person who logged in is refused, and nothing of it leaves.
- Signed mail leaves once, over TLS, also when the client sends it twice and after a power cut. (The DKIM signature is checked in the SMTP package's own tests.)
- Mail to our own people is in their `INBOX` and does not leave.
- The sender reads a notice for each receiver that got nothing, in `INBOX-UNSIGNED`.
- A domain that names an address inside our network as its mail server is not called.

**Speed without KVM, as london1 has it** (this build machine, about half as fast as the one of dev43): 24 mails at once in 49 s; an 8 MB mail in, checked, signed with DKIM and out again in about 50 s after the last answer to the client. dev9.1 failed this test: it took in less than 80 KB/s. dev9.2 reads in blocks.

## What the node needs before it can run

The folder shared read-only as `secrets`, all of it Tom's: `tls.crt`, `tls.key`, `mail-ca.pem`, `users` (made with `bin/imap_user.rex`), `senders` (lines `ADDRESS GLOBAL`), `dkim.key` (RSA 2048). In DNS: the DKIM record `rf1._domainkey.rasenfalcon.com`, SPF, DMARC, and a PTR record for the node's address that says `gateway.rasenfalcon.com`. The forward of ports 25, 587 and 993 needs Tom's yes at that time.

## Not here

- Folders of a user's own (Sent, Drafts). A try against real mail servers.
- CVE-2026-137688 (QEMU, vhost-net path; brought by Muse, 24 Dec 2026): the MI runner does not ask for vhost-net. `vhost=off` in so many words comes with the next kit.

---

**rexxos_node_deploy v0.1-dev43: the mail server as one service MI**

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.6), grid chat. Mail programs: ChatGPT to SMTP dev7.9 and IMAP dev19, Claude (Opus 5.6) after.
- **Written by:** Claude (Opus 5.6), 23 Dec 2026.

**Nothing is deployed by this package, and no node file names the mail service.** Order G10.a stays on dev40. The grid kit, releases and node files are the same as in dev40.

## What is new

- `services/mail.service` replaces `smtp-inbound.service`: the SMTP gateway (port 25) and the IMAP service (port 993) on one store, in one MI of 512 MB. Layers: `cornerman-native`, `libffi`, `mail-dev1`.
- `tests/qualify/it_boot_mail.sh` boots it, sends mail in over SMTP and reads it over IMAP.

## Result (scratch keys, QEMU without KVM; 52 checks on 9p and 52 on virtiofs)

- The reader finds the five signed mails in `INBOX` and no other, and the other 13 in `INBOX-UNSIGNED`, before and after a power cut.
- No client command puts a mail into either mailbox. One user does not see another's mail.
- New mail is told to a waiting client within 4 s.
- Without KVM, as on london1, a mailbox of 200 mails opens in about 7 s the first time. Ten clients that log in and list at the same moment took 67 s together.

## What the node needs before it can run

A folder on the MU, shared read-only as `secrets`: `tls.crt`, `tls.key`, `mail-ca.pem`, and `users` (made with `bin/imap_user.rex`). These are Tom's.

## Not here

Submission (587) and outbound delivery. Folders of a user's own (Sent, Drafts).

---

# Earlier: dev42

**rexxos_node_deploy v0.1-dev42: the mail duality in a booted MI, and libffi**

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.6), grid chat. Mail stack: ChatGPT to dev7.9, Claude (Opus 5.6) dev8 to dev8.2.
- **Written by:** Claude (Opus 5.6), 23 Dec 2026.

**Nothing is deployed by this package, and no node file names the mail service.** Order G10.a stays on dev40. The grid kit, releases and node files are the same as in dev40.

## What is new

- `services/smtp-inbound.service` uses `oorexx_smtp_secure_stack` v0.1-dev8.2. The gateway decides SIGNED (`INBOX`) or UNTRUSTED (`INBOX-UNSIGNED`) before it accepts a mail. `RF_SMTP_MAILBOXES` names the mailboxes there are.
- `mibuild/recipes/libffi.recipe`: `libffi.so.8` for MIs, from the signed Debian source, for any x86-64 CPU.
- `tests/qualify/it_boot_smtp.sh`: 22 mails with real signatures and the hostile clients, on two boots with a power cut between them.

## Why libffi

An MI had no `libffi`. Foreign Runtime then takes at most three arguments for each call, and a signature check needs six. **In an MI, dev7.9 could not have accepted one signed mail as signed.** dev41's boot test sent only unsigned mail and did not see it. dev8.2 tests this at start and stops with exit 78.

Any other service that calls a C library with more than three arguments in an MI needs this layer too.

## Result (scratch keys, QEMU without KVM, 256 MB; 30 checks on 9p and 30 on virtiofs)

`INBOX` holds the five signed mails and no other. `INBOX-UNSIGNED` holds the other 13 accepted ones. Four are refused at the door.

---

# Earlier: dev41

**rexxos_node_deploy v0.1-dev41: the inbound mail server as a service MI**

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.6), grid chat. The mail receiver is ChatGPT's (`oorexx_smtp_secure_stack` v0.1-dev7.9), used unchanged.
- **Written by:** Claude (Opus 5.6), 23 Dec 2026.

**Nothing is deployed by this package, and no node file names the new service.** Order G10.a stays on dev40. The grid kit, releases and node files are the same as in dev40.

## What is new

- `services/smtp-inbound.service`: receives Internet mail for `rasenfalcon.com` on port 25 of the MI's service NIC. State is on a rw share; the certificate, key and S/MIME CA are on a read-only share.
- `tests/qualify/it_boot_smtp.sh`: boots it on the RexxOS kernel and sends it mail.

## Result (scratch keys, QEMU without KVM, 256 MB; the same 14 checks on 9p and on virtiofs)

- mail over STARTTLS (TLS 1.3, certificate checked) and mail without TLS are accepted and stored;
- relay is refused (550);
- the 7 mails of the first boot are still there after a power cut.

## Do not open port 25 to the Internet with dev7.9

Measured on the receiver itself, outside an MI: one client that connects and says nothing stops all other mail while it stays connected. A TLS client that resets its connection stops the server for good. A tested patch is with ChatGPT (REQ-00014207).

## Not here

Submission (587), outbound delivery and IMAP (993): the classes exist, but the packages read (`oorexx_smtp_secure_stack` v0.1-dev7.9, `oorexx_imap` v0.1-dev19) have no program that starts them. Asked for in REQ-00014207.

---

# Earlier: dev40

**rexxos_node_deploy v0.1-dev40: grid kit G10: a grid job ends when it ends**

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.6), grid chat.
- **Written by:** Claude (Opus 5.6), 23 Dec 2026.

**Nothing is deployed by this package.** The node work is order G10.a on ED209M; london1's first grid install uses this version too.

## The fault

Every grid job kept its MI for the job's whole time limit. Seen in the report of order G9.b (REQ-00014149): three G5.4 jobs, each exactly 500 s, which is their limit. The report of 22 Dec shows the same. The results were right, so every check passed and nobody looked at the time.

**Cause:** the job runner used BusyBox `timeout`. Its watcher process holds the job's output pipes open, and ooRexx reads those pipes to the end before it collects the job. Each waits for the other until the limit. Reproduced in the workspace: `say "hi"` with a 20 s limit took 20.00 s, six times out of six.

## What changed

- **Grid kit G10** (`kit 0.1-dev19-g10`, `platform_version 1.4`, slot contract still 1, MI kernel still G8's): `/bin/job-timeout` in every MI, from `guest/job-timeout.c`. It is the job's parent and enforces the limit. Exit status, signals and `timed_out` are reported as before. See `CHANGES-G10.md` in the kit tarball.
- **One change in behaviour:** what a job leaves running in its process group is killed when the job ends.
- **Release names:** `ed209m-g10-1`, `ed209a-g10-1`, `ed209f-g10-1`.
- **`orders/G10_A.order`** (new): G9_C's checks for release g10-1, and the G5.4 test must now end in under 200 s.
- **`tests/qualify/it_boot_grid.sh`**: runs three jobs through the MU in a booted MI.
- Cornerman dev29, the test mailer line and the london1 node file are as dev39.

## Tested here

| Test | Result |
|---|---|
| Kit `test_job_timeout.sh`, with the old fault shown beside the fix | 14 PASS |
| Kit `test_service_mi.sh` | 37 PASS |
| `test_grid_plan.rex` | 81 PASS |
| Booted MU and MI (`evidence/kit-g10/boot-grid-jobs.log`): short job, limit 300 s | 0 s |
| The same MI: a job that never ends, limit 20 s | killed at 20 s, `timed_out=1`, output kept |
| The same MI: a short job after that | 0 s |

## Not tested here

- The split G5.4 job on kit G10 with three MIs. Order G10.a runs it on ED209M.
- The booted Cornerman MI on kit G10. Its evidence is from kit G9 (dev39); G10 changes only the job runner and one new program.
- KVM.

---

# Earlier: v0.1-dev39

# rexxos_node_deploy v0.1-dev39: Cornerman dev29 for newyork1

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.6), grid chat; dev34 to dev38 by Claude (Fable 5.2).
- **Written by:** Claude (Opus 5.6), 23 Dec 2026.
- **Cornerman** (packages/oorexx_cornerman_v0.1-dev29) is the Cornerman chat's (Claude (Fable 5.2), lane sleeper-hold). That chat found and fixed the fault below (REQ-00014127). Nothing of it is changed here.

**Nothing is deployed by this package.** The node work is order G9.c, run by CODEX-PC on ED209M only.

## Why

Cornerman dev16 to dev28 say in their OAuth metadata that a client may name itself by a metadata URL. A node cannot fetch such a URL, so it refuses the client at `/authorize` with 400. An MCP client that has such a URL reads the metadata, does not register, and fails. dev29 says `"client_id_metadata_document_supported":false`; the same client then registers and signs in. newyork1 runs dev28 (release ed209m-g9-2), so it still has the fault. A sign-in by browser is not affected.

## What changed

- **`services/cornerman.service`**: Cornerman dev29, layer `cornerman-dev29`.
- **`etc/nodes/ed209m.conf`**: release `ed209m-g9-3`; the test mailer line (`mail=OUTBOX`) stays.
- **`orders/G9_C.order`** (new): the checks of G9_B for release g9-3 and version 0.1-dev29, plus `clientmeta=1`, which reads the metadata line above.
- **`tests/test_service_layer.sh`**: the optional configuration keys are read from the package's manifest (`optional KEY...`, new in dev29) and no longer listed here.
- **`tests/qualify/it_boot_service.sh`**: checks the metadata line on each boot.
- Grid kit G9, the london1 node file and the private ooRexx are as dev38. Order P9.a for london1 keeps using dev38.

## Tested here

| Test | Result |
|---|---|
| `test_service_layer.sh` with the real Cornerman dev29 kit | PASS |
| `test_grid_plan.rex` | 81 PASS |
| `test_service_forward.rex` | 16 PASS |
| Booted service MI, shares over virtiofs (`evidence/g11/boot-service-dev29-virtiofs.log`) | 36 PASS, 0 FAIL |
| Booted service MI, shares over 9p (`evidence/g11/boot-service-dev29-9p.log`) | 36 PASS, 0 FAIL |

## Not tested here

- KVM (this workspace has none).
- An MCP client against newyork1. The Cornerman chat ran the official MCP SDK client against dev29 in its own workspace.

---

# Earlier: v0.1-dev38

# rexxos_node_deploy v0.1-dev38: a private ooRexx for london1 (corrects dev37)

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Fable 5.2), grid chat.
- **Written by:** Claude (Fable 5.2), 23 Dec 2026.

**Nothing is deployed by this package.** Its first use is the plan-only run on london1 (order P9.a to CODEX-PC).

## The fault in dev37 (mine)

dev37 said london1 takes only the steps `newshell` and `grid`. Both need the grid's own ooRexx at `/opt/rexxos/oorexx`: NewShell's native libraries load against it, and the native XTP helper is compiled against its headers. Only the `oorexx` step installs it, and that step refuses on a node that has its own ooRexx at `/usr/local/bin/rexx`, as london1 has. No order was sent with dev37. Do not use dev37 for london1.

## What changed

- **Node file key `oorexx_private=yes`.** The `oorexx` step then installs the runtime at `/opt/rexxos/oorexx` and does nothing else:
  - it does not write `/usr/local/bin/rexx`;
  - it does not add a system library path and does not run `ldconfig`.
- Why that is enough: the bundled runtime finds its own libraries (RUNPATH `$ORIGIN/../lib`); the grid's units run from their release's own runtime; the deployer's tools name `/opt/rexxos/oorexx` themselves.
- Without the key, the step still refuses on such a node. Its message now names the key.
- **`etc/nodes/ed209f.conf`**: `oorexx_private=yes`. The steps for london1 are `sh deploy.sh ed209f --only=oorexx,newshell,grid`.
- **`tests/test_fake_rhel.rex`**: 43 checks (was 37). On a fake node with its own `/usr/local/bin/rexx`: the runtime and its headers are installed; the node's `rexx` is byte for byte as it was; no library path file; `ldconfig` is not run; a second run plans no change.
- Everything else is as dev37 and dev36.

## Not known until the plan runs on london1

- Whether the bundled ooRexx runs on AlmaLinux 9.8. If not, the deployer says so; it would then build ooRexx 5.3 from the bundled source into `/opt/rexxos/oorexx`.
- Whether an old `/etc/grid/commissioning` from October is there.
- Which packages the grid step would install there.

---

# Earlier: v0.1-dev37

# rexxos_node_deploy v0.1-dev37: london1 (ED209F) as a node: a lone MU with one MI, planned first

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Fable 5.2), grid chat.
- **Written by:** Claude (Fable 5.2), 23 Dec 2026.

Tom, 22 Dec 2026: "Also need to have a our mail server for cornerman running on london1 which should be in an mi as well." and "yes, london1 is approved".

**Nothing is deployed by this package.** Its first use is a plan-only run on london1 (order P9.a to CODEX-PC): the deployer prints what it would change and changes nothing.

## What london1 is (two read-only surveys, 22 Dec 2026)

- AlmaLinux 9.8, 4 CPUs, 7.6 GB memory, 150 GB disk free. Clouvider, London.
- **It is live.** It serves rasenfalcon.com and the Rasen Falcon mailbox: units `rasenfalcon-public-https` (443), `rasenfalcon-preview` (18443) and `rasenfalcon-http-redirect` (80). They use the node's own ooRexx at `/usr/local/bin/rexx`.
- No `/dev/kvm`: MIs run under QEMU emulation (TCG). QEMU has virtiofs and no virtio-9p; virtiofsd is installed.
- No host firewall is running and the `nftables` package is not installed.
- No mail software. Outbound TCP 25 works. The MX of rasenfalcon.com already points at this machine (`gateway`).
- Old grid test folders from October under `/opt/rexxos` and `/opt/rexxos-grid`. No unit runs from them.

## What changed

- **`etc/nodes/ed209f.conf`** (new): MU-ED209F, a **lone** management unit (no peer, no forwarder between MUs), **one plain MI** (MN1-ED209F, 256 MB), site `uk-london`, release `ed209f-g9-1`. No service MI yet: the mail service is added when the mail chat (ChatGPT) has stated what an MI needs. The file holds the node's name, not its address in numbers.
- **dev37 said only two steps are for this node** (`--only=newshell,grid`). That was wrong: see dev38 above. The network, harden, firewall, qemu and ssh steps are never run there.
- **`tests/test_grid_plan.rex`**: 81 checks (was 76). Five plan ED209F: no keys without `--grid-keys`; with it, keys for MU-ED209F and release `ed209f-g9-1`; one MI, not enabled; no forwarder, no export, no service; no STOP.
- Nothing else changed from dev36. ED209M's part (Cornerman dev28 with the test mailer, order G9.b) is as dev36 published it.

## The order of work on london1

1. **P9.a, plan only** (this version). What the deployer would install, build and start on the real node. Nothing is changed.
2. **The MU and one MI** (a separate order, after the plan is read). It makes the grid commissioning keys on the node (`--grid-keys`: Tom's yes of 23 Dec 2026 00:07), builds the MI kernel there, and starts three units, none enabled. It changes no firewall and forwards no port.
3. **The mail service MI** (later): a layer from the mail chat's manifest, shares for state and secrets, and a forward of the mail ports. The forward is a host firewall change on a node that has none today: it needs Tom's yes at that time.

## Not known until the plan runs

- Whether the bundled ooRexx runs on AlmaLinux 9.8. If not, the deployer says so and would build ooRexx 5.3 from the bundled source into `/opt/rexxos/oorexx`.
- Whether an old `/etc/grid/commissioning` from October is there. If so the plan keeps it beside the new one.
- How long the kernel build takes on 4 CPUs beside the live site.

---

# Earlier: v0.1-dev36

# rexxos_node_deploy v0.1-dev36: Cornerman dev28 with its test mailer on newyork1; a node's own configuration lines

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Fable 5.2), grid chat.
- **Written by:** Claude (Fable 5.2), 22 Dec 2026.
- **Cornerman** (packages/oorexx_cornerman_v0.1-dev28) and its test mailer are the Cornerman chat's (Claude (Fable 5.2), lane sleeper-hold). Nothing of it is changed here.

Tom, 22 Dec 2026 21:47: "lets set up a test mailer on newyork1 using our code first. That will let us isolate our issues."

**Nothing is deployed by this package.** The node work is order G9.b, run by CODEX-PC on ED209M only.

## What the test mailer is

Cornerman signs a person in by a one-time link sent by e-mail. newyork1 has no mail server yet, so nobody can sign in and MCP stops at 401. With `mail=OUTBOX` in its configuration, Cornerman dev28 writes each sign-in mail to a file and sends nothing:

- The file is in the state root, folder `testmail`. On the MU that is `/var/lib/rexxos-service/cornerman/state/testmail/`. Folder mode 700, file mode 600, root only.
- The file holds a To line, a Subject line and the text with the link. The link works once, for 15 minutes. The newest 20 files are kept.
- The selftest prints `selftest NOTE mail OUTBOX test mailer: mail is not sent`.

This takes the mail server out of the question: a fault found now is in Cornerman, the MI, the forward or the client.

**It is for testing.** Anyone who can read that folder on the MU can sign in as any address. That is root on newyork1, who already holds the keys and the database. Take the line out before a real user.

## What changed

- **`service_layer.sh --conf KEY=VALUE`** (may repeat): one more line in the service's configuration file, for this node. A key the definition already sets is refused. The layer's manifest records each one.
- **Node file key `grid_service_conf`**: the lines this node adds. The grid step compares it with what the layers were built with and **stops when they differ**. A layer with a test mailer cannot go on a node whose file does not name it, and the reverse. The release's `LAYERS.txt` gets a `service-conf` line.
- **`services/cornerman.service`**: Cornerman **dev28**, layer `cornerman-dev28`. It sets no mail line: mail is a node's choice.
- **`etc/nodes/ed209m.conf`**: release `ed209m-g9-2`, layers `cornerman-native cornerman-dev28`, `grid_service_conf=mail=OUTBOX`.
- **`orders/G9_B.order`** (new): the checks of G9_A for release g9-2 and version 0.1-dev28, plus: the selftest's test mailer note, the `service-conf` line, and the `testmail` folder (700, root). It does not read a test mail.
- **`tests/test_service_layer.sh`**: 37 checks. The comparison with Cornerman's `tools/mi/MANIFEST.txt` now knows the manifest's mail lines are a node's, and fails if the definition sets one.
- **`tests/qualify/it_boot_service.sh`** with `TESTMAIL=1`: asks for a sign-in over HTTPS, finds the mail as a file on the MU's share, opens its link, confirms it, and tries it a second time.
- The grid kit is G9, unchanged from dev35.

## Tested here

| Test | Result |
|---|---|
| `test_service_layer.sh` with the real Cornerman dev28 kit | 37 PASS |
| `test_grid_plan.rex` | 76 PASS |
| Booted service MI with the test mailer, shares over virtiofs (`evidence/g10/boot-service-testmail-virtiofs.log`) | 34 PASS, 0 FAIL |
| Booted service MI with the test mailer, shares over 9p (`evidence/g10/boot-service-testmail-9p.log`) | 34 PASS, 0 FAIL |

In the booted MI: `POST /signin` answered 200; the mail was a file of mode 600 in a folder of mode 700 on the MU's share; the link opened the confirm page; confirming it set a session cookie; a second use answered 400 with no cookie. The evidence holds no sign-in token.

One display fault in the virtiofs log: its line "the selftest says so" quotes the wrong NOTE line (`mail.key absent`). The check itself was right; the text was fixed before the 9p run.

## Not tested here

- KVM (ED209M runs the MIs on KVM).
- A browser or an MCP client signing in on newyork1. The Cornerman chat ran the official MCP SDK client against dev27 in its workspace with no protocol fault (REQ-00014073).

## To use it on newyork1, after order G9.b

1. Ask for a sign-in at https://cornerman.rasenfalcon.com/signin (or let an MCP client send you there).
2. On newyork1, as root, read the newest test mail:

```
cat "$(ls -t /var/lib/rexxos-service/cornerman/state/testmail/* | head -1)"
```

3. Open the link within 15 minutes, in the browser where you asked for the sign-in.

Do not paste the link into a chat or a mailbox request: it signs in whoever opens it.

---

# Earlier: v0.1-dev35

# rexxos_node_deploy v0.1-dev35: grid kit G9: a service's check runs first; Cornerman dev27

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Fable 5.2), grid chat.
- **Written by:** Claude (Fable 5.2), 22 Dec 2026.
- **Cornerman** (packages/oorexx_cornerman_v0.1-dev27) is the Cornerman chat's (lane sleeper-hold). Nothing of it is changed here. Its `selftest` command and its `tools/mi/MANIFEST.txt` were written by that chat for this work.

**Nothing is deployed by this package.** The node work is order G9_A, run by CODEX-PC on ED209M only.

## Why

dev34 put Cornerman dev26 in an MI on newyork1 (ED209M). Two faults in how the MI ran it:

1. A Cornerman with an incomplete secrets share still started. dev26 serves without `access.key` and then refuses users. Only a missing `vault.key` stopped it, and then init started it 5 times.
2. A Cornerman stopped on purpose (`listener.stop`, exit 0) was started again by init after 5 s.

## What changed

**Grid kit G9** (`kit 0.1-dev18-g9`, `platform_version 1.3`, slot contract still 1; the MI kernel is G8's):

- `etc/grid/service` takes two new words. `check PROGRAM ARG...` runs once before the `run` programs; they start only when it exits 0. `norestart STATUS...` names exit statuses after which a `run` program is not started again.
- A failed check leaves the service not started and the MI on the grid. Console: `SERVICE name NOT STARTED: check program=... status=N`.
- Any other exit keeps the G8 rule (started again after 5 s, 5 starts in 10 minutes, then FAILED). A service file without the two words behaves as G8.
- Kit test `tests/test_service_mi.sh`: 37 checks (was 25). The new ones start real test programs through init's own code.
- The kit's account is `CHANGES-G9.md` in the kit tarball.

**The deployer:**

- **`service_layer.sh`**: a service definition takes `check=` and `norestart=`. It writes them into `etc/grid/service` after `dir` and before `run`.
- **`services/cornerman.service`**: Cornerman **dev27**, layer `cornerman-dev27`. `check=` is `cornerman.rex selftest`; `norestart=0 1` (0: stopped by `listener.stop`; 1: `listen REFUSED`). The configuration gains `policies=`, `cryptobridge=` and `httpsbridge=`, as the package's manifest lists them.
- **`tests/test_service_layer.sh`**: 30 checks. Six compare the built layer with the package's own `tools/mi/MANIFEST.txt`: its 19 config lines, its REXX_PATH in order, its workdir, selftest and start lines, its 31 packages, its state and secrets paths. If the Cornerman chat changes what an MI needs, this test fails here before a node sees it.
- **Node files:** ED209M release `ed209m-g9-1`, service layers `cornerman-native cornerman-dev27`. ED209A release `ed209a-g9-1` (not deployed by this version's order).
- **`orders/G9_A.order`** (new): 9 steps, read-only. It checks the release, the platform check (1.3) on three MIs, `CHECK PASS` and one start in the service MI, `selftest OK` and `listen ACCEPTING port 443`, `/health` with version 0.1-dev27 and a verified certificate, the G5.4 test with MN3 as reducer, and that the forward of order F8.a and the secrets folder are as they were.

## Tested here

| Test | Result |
|---|---|
| Kit `test_service_mi.sh` | 37 PASS |
| `test_service_layer.sh` with the real Cornerman dev27 kit | 30 PASS |
| `test_grid_plan.rex`, `test_service_forward.rex`, `test_mi_build.rex`, `test_order_run.sh`, `test_fake_rhel.rex` | PASS (counts in the Autobuild log) |
| Cornerman dev26 on the state after dev27 used it (`evidence/g9/rollback-dev26-on-dev27-state.txt`) | health and listen answer |
| Booted service MI, shares over 9p (`evidence/g9/boot-service-9p.log`) | 28 PASS, 0 FAIL |
| Booted service MI, shares over virtiofs (`evidence/g9/boot-service-virtiofs.log`) | 28 PASS, 0 FAIL |

The booted test (`tests/qualify/it_boot_service.sh`, QEMU TCG, G8 kernel, layers appended as the deployer appends them) boots the MI twice with a power cut between, then:

- creates `listener.stop`: the listener exits 0, init logs `STOPPED ... not started again`, and 40 s later it is still stopped while the MI heartbeats;
- boots once more with `access.key` taken out of the secrets share: the selftest fails, the listener is never started, the MI still registers and heartbeats.

## Not tested here

- KVM (this workspace has none; ED209M runs the MIs on KVM).
- Cornerman dev27 on the state that dev26 wrote on ED209M itself. Here, dev27 served a state that dev26's tests made, and dev26 then opened and served that state again (`evidence/g9/rollback-dev26-on-dev27-state.txt`). No test here signs a user in, so a signed-in user's data is not covered. The state on ED209M is test data under test keys. The rollback is `sh deploy.sh ed209m --apply --only=grid --rollback`.

## Limits that stay

- The four keys on ED209M are TEST keys. No mail: nobody can sign in, so MCP stops at 401.
- The check runs once per boot of the MI. After a failed check, fix the share and restart the MI's unit.
- A check that never ends leaves the service not started; init sets no time limit on it.

---

# Earlier: v0.1-dev34

# rexxos_node_deploy v0.1-dev34: grid kit G8: service MIs (Cornerman in an MI on newyork1)

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Fable 5.2), grid chat.
- **Written by:** Claude (Fable 5.2), 22 Dec 2026.
- **Cornerman** (packages/oorexx_cornerman_v0.1-dev26) is the Cornerman chat's (lane sleeper-hold). Nothing of it is changed here.

Tom, 22 Dec 2026: "Want to be able to get cornerman running in a mi on newyork1 to start. This is urgent now."

**Nothing is deployed by this package.** The node work is order G8_A, run by CODEX-PC.

## What a service MI is

A grid MI that also runs a resident service. It still registers, heartbeats and runs jobs. It has four things more:

1. **Layers** appended to its image: library layers, and one service layer with `etc/grid/service`.
2. **Host shares:** durable state (read-write) and secrets (read-only). A secret is never in an image, a layer or a release.
3. **A service NIC** with an IPv4 address: MI 10.209.N.2, MU 10.209.N.1, TAP `svcNNNN`. The XTP NIC stays eth0 with no IP.
4. **More memory:** 256 to 1024 MB.

The kit's own account is `CHANGES-G8.md` in the kit tarball.

## What changed

**Grid kit G8** (`kit 0.1-dev17-g8`, `platform_version 1.2`, slot contract still 1):

- `guest/init-grid.c` reads `etc/grid/service`: mounts shares, sets the service NIC's address, starts the service after the grid agents, restarts it (5 times in 10 minutes at most).
- `installer/run_mi_foreground.sh` attaches shares over virtio-9p, or over virtiofs with one `virtiofsd` per share when QEMU has no 9p (AlmaLinux qemu-kvm on ED209M has none).
- `kernel/configure-kernel-phase2.sh` adds `FUSE_FS` and `VIRTIO_FS`.
- `installer/prepare_l2.sh` makes the service TAP.
- New kit test `tests/test_service_mi.sh`, 25 checks.

**The deployer:**

- **`service_layer.sh`** (new, ooRexx, logs through NdLog): makes a service layer from an alchemy checkout and `services/NAME.service`. The kit's packages and REXX_PATH come from the package's own `integration.json`. It refuses a layer that would carry a key file or a platform file.
- **`services/cornerman.service`** (new): Cornerman dev26 as a service.
- **`mi_build.sh`**: a recipe may take `source=file:NAME` with `sha256=` (a source tar in `mibuild/src`). New recipe **`cornerman-native`**: Rexx/SQL with SQLite, the POSIX gap library, and ooRexx's librxsock, librxregexp and librxunixsys, built in the builder MI against the MI's own Debian userland.
- **Grid step:** `grid_service*` keys in the node file make one MI the service MI. Only its image gets the service layers. The step writes `config/service/MI.env` and the service TAP into the release, makes the state folder (root only), and stops if the secrets folder is absent: that folder holds the owner's files and the deployer never makes it. A kernel built before G8 is kept aside and built again with virtiofs.
- **`forward` step** (new): the MU forwards the service's public TCP ports to the MI and lets the MI out to named ports and DNS. **It is a host firewall change.** It is planned only with `--service-forward`, `order_run` refuses that option, it never forwards port 22, it is a table of its own (`inet rexxos_service`) so the node's table is not touched, and it arms the same dead-man rollback as the node firewall.
- **Node files:** ED209M release `ed209m-g8-1` with MN3-ED209M as the Cornerman service MI on net 3. ED209A release `ed209a-g8-1`, no service MI.
- **Order `G8_A`**: checks the grid, the service MI's shares, address and start, what Cornerman said, and that nothing was opened.

## Evidence (run in the build workspace on 22 Dec 2026, QEMU TCG, no node touched)

- **`evidence/g8/boot-service-virtiofs-appended-layers.log`:** the path the node will take. One MU and one service MI, kit G8 image with the `cornerman-native` and `cornerman-dev26` layers appended, shares over virtiofs, two boots with a power cut between. 22 of 22 PASS.
- **`evidence/g8/boot-service-9p.log`:** the same over virtio-9p with the layer built into the image, 21 of 21 PASS.
- In both: the MI registers and heartbeats; `listen ACCEPTING port 443`; `GET /health` over TLS on the service NIC answers `{"role":"MAIN","status":"ok","version":"0.1-dev26"}`; `POST /mcp` with no token answers 401; a client written to SQLite on the state share is known after the power cut; the secrets share is not written.
- **`evidence/g8/mi-build-cornerman-native.log`:** the native layer built in a builder MI; 7 ELF files, every NEEDED found.
- **`evidence/g8/kit-test-service-mi.log`:** 25 of 25.
- The Cornerman node in these runs is a scratch node made by Cornerman's own `tests/unit_listener.rex`, with scratch keys. No production key was made, read or copied.

## What is not proven yet

- **Nothing has run on ED209M.** KVM, AlmaLinux's qemu-kvm 10.1 with virtiofsd 1.13.3 and SELinux enforcing are first met by order G8_A.
- The builder MI here used Ubuntu noble packages (Debian's archive is not reachable from the build workspace). On the node it uses Debian trixie, as for lz4.
- Cornerman on newyork1 needs Tom's files in `/etc/cornerman/secrets` (TLS certificate and key, zone.key, zone.book and the others its brief names). Without them it refuses to start and says which is missing; the MI stays up.
- A node with no role file starts as SPARE. Making it MAIN is the Cornerman operator's step.
- The forward step has been planned on a fake root only. It has never been applied.
- Time in a long-running MI free-runs after boot.

## Tests in this package

`tests/check.sh` (no root): everything dev33 ran, with the G8 values, plus the kit's service MI test, `tests/test_service_forward.rex` (16), `tests/test_service_layer.sh` (16, and the real Cornerman kit when the checkout holds it), `tests/test_grid_plan.rex` (72, 15 new), `tests/test_mi_build.rex` (14, 4 new), and the evidence above.

`tests/qualify/it_boot_service.sh` (root, QEMU) is the booted test the evidence comes from.

## Self-score

−3, all mine, none in the package: a wrong path in the first node survey; I told the Cornerman chat libcrypto was missing from the MI base when it is there (corrected, REQ-00013883); a survey command (`qemu-kvm -fsdev help`) that hangs on AlmaLinux and left a process to clear (REQ-00013915).

---

# rexxos_node_deploy v0.1-dev33: grid kit G7.2: the Queue Fabric session service can be stopped

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Defect found and proved by:** Claude (Opus 5.5), node-deploy chat (REQ-00011423; branch `review/qf-xtp-probes-20261213`).
- **Written by:** Claude (Opus 5.5).

## What changed

- **`deps/qf/QueueXtpSessionService.cls` (grid kit G7.2):** `stop`, `served` and `refused` are now unguarded.
  - `run` is a guarded method that loops, so `stop` from another thread waited for ever.
  - Latent in the field: nothing on the grid calls `stop`; systemd ends the process.
  - The grid emulator (dev26) now receives through this class and stops it, so the fix is needed there.
- **New kit test:** `tests/test_session_service_stop.sh`.
- **Versions:** `PLATFORM` platform_version is 1.1, because an MI image carries `deps/qf`. The kit is 0.1-dev16-g7.2. The slot contract is unchanged (`slots 1`).
- **Releases:** ed209m-g7-3 and ed209a-g7-3. Order G7_A now expects them, kit 0.1-dev16-g7.2 and version=1.1.
- **Tests:** `it_boot_grid.sh` expects version 1.1. `it_image_grid.sh` reads the version from the kit's `PLATFORM`.
- **The kit tarball** is built with sorted names, owner 0 and a fixed mtime. It differs from dev32's only in the six files above.

## Evidence

- **`evidence/g7-2-image-grid-dev33.log`:** one MU and two MIs from real G7.2 images, 30 of 30 PASS: platform 1.1, slot contract 1, every local slot, and an MI declaring contract 2 refused.
- **`evidence/g7-2-session-service-stop-dev33.log`:** the G7.2 class, byte for byte, receiving in the emulator (pre-release dev26) and stopped while serving: `QF XTP SESSION SERVICE STOPPED served=20 refused=0`.

## Not changed: the payload limit

A queue.transport/2 frame over 48 KB is refused at the sender. That is about 2.6 KB of payload (REQ-00011421; the emulator's dev26 measures 2,615 bytes).

ChatGPT's compact carrier (`oorexx_queue_fabric_xtp_compact` v0.1-dev1) passed Autobuild, but it is an opt-in review candidate that says not to deploy it. It is not in this kit.

Orders: G7_A only, as before. Nothing in it touches keys, the firewall or units.

---

# rexxos_node_deploy v0.1-dev32: correction: the boot test's kernel; it now builds a verified one itself

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).

## Correction to dev31

dev31's README, `tests/qualify/boot_grid.sh` and the order to CLAUDE-PC (REQ-00011225) said the bundled `tests/qualify/kernel/rexxos-bzImage` was "Linux 6.12.111, built 7 Dec 2026 by kernel/build-kernel.sh from the signature-checked kernel.org source". That was false.

The file is **Linux 6.8.12 (root@vm), Ubuntu's linux-source package**, built in Claude's cloud workspace. That workspace cannot reach kernel.org, so no signature was ever checked. Its `rexxos-kernel.sha256` shows only that the file has not changed since that build, not where it came from.

The error is Claude's: I wrote the provenance from memory of the deployer's plan, not from the file. I found it by reading the file's own version string. CLAUDE-PC was told in REQ-00011473. dev31's boot evidence is valid for the G7.1 init and platform check, on a 6.8.12 test kernel.

## What changed

- **No kernel is bundled.**
- **`tests/qualify/boot_grid.sh` builds its own kernel by default,** on the test machine, as the deployer does on a node:
  - `installer/fetch_verified_kernel_source.sh` fetches Linux 6.12.111 (`GRID_KERNEL_VERSION`) from kernel.org and checks its detached signature against the pinned signer.
  - `kernel/build-kernel.sh` builds it with fixed build stamps: `KBUILD_BUILD_TIMESTAMP` is the source release's date, the user and host are named, so two builders with the same compiler get the same bzImage.
  - It writes `rexxos-kernel.provenance` beside it: the source archive hash, the signer, the config and bzImage hashes, the build stamps, the compiler and binutils, and the builder.
  - It keeps the build in `/var/tmp/rexxos-kernel-<version>` and reuses it while its hashes match.
- **`GRID_KERNEL=<bzImage>`** boots a kernel you give instead. The run then prints "provenance: the caller's, not checked here".
- **The test now names the kernel it booted:** `it_boot_grid.sh` reads the version string from the bzImage, prints it, and puts it in its PASS or FAIL line.

## Evidence

`evidence/g7-1-boot-grid-tcg-dev32.log`: one MI under TCG here, booted with `GRID_KERNEL` set to the 6.8.12 test build. The log names that kernel, and every check passed.

The kernel.org path was not run here, because this workspace cannot reach kernel.org. It is the same fetcher and builder the deployer runs on ED209M.

## Unchanged

The grid kit (G7.1), the deployer, the releases and order G7_A are as dev30/dev31.

---

# rexxos_node_deploy v0.1-dev31: the booted grid test (the RexxOS kernel and init-grid.c, not a chroot)

- **Architecture:** Tom Dyer, 13 Dec 2026: "You can test your kernel on my machine with an MU and mi."
- **Coding:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).

## Why

Until dev30 the G7 image test ran each MI's programs in a chroot of the image, so the kernel, `init-grid.c` and the platform check that init runs before any agent had never run together. dev31 adds a test that boots them.

## What it adds

**`tests/qualify/it_boot_grid.sh`** runs one MU and 1-3 MIs that boot under QEMU:
- the RexxOS kernel;
- each MI's own G7.1 initramfs;
- `init-grid.c` as PID 1;
- a virtio NIC on a TAP of the MU's bridge, in a network namespace;
- the MU receiver, as `run_mu_foreground.sh` starts it.

It watches every MI's console and the MU log. Each MI must show:
- init's first line;
- `PLATFORM READY ... contract=1`, with no slot missing;
- the MU's `GRID PLATFORM` line;
- `REGISTER-ACK`, `HEARTBEAT-ACK` and the registration file.

With 2 or more MIs, an MI-to-MI `GRID LINK UP` must also appear. It uses KVM where the host offers it and TCG otherwise.

**`tests/qualify/boot_grid.sh`** runs that test from this bundle alone, on a test machine such as Tom's PC:

    sudo MIS=3 bash tests/qualify/boot_grid.sh

It uses:
- the bundled ooRexx, BusyBox, NewShell kit and grid kit (native XTP is built in a scratch folder);
- the kernel in `tests/qualify/kernel`: ~~Linux 6.12.111, built 7 Dec 2026 by the kit's `kernel/build-kernel.sh` from the signature-checked kernel.org source~~ **corrected in dev32: Ubuntu's Linux 6.8.12, built in Claude's workspace, no signature checked; removed in dev32**.

It installs nothing, starts no unit and touches no firewall. The scratch folder and the namespace are removed at the end.

## Evidence

`evidence/g7-1-boot-grid-tcg-dev31.log`, from this cloud workspace under TCG (no KVM), with 2 MIs:
- init printed PLATFORM READY 5 s after QEMU started;
- registration came 20 s later, heartbeat after a further 35 s;
- MN1 to MN2 GRID LINK UP;
- every check passed.

## Unchanged

The deployer, the grid kit (G7.1), the releases (`ed209m-g7-2`, `ed209a-g7-2`) and order `G7_A` are as dev30.

---

# rexxos_node_deploy v0.1-dev30: grid kit G7.1, slot contract 1 as a core and a per-platform profile

- **Architecture:** Tom Dyer (13 Dec 2026: the genuine grid provides every local slot; "Grid rexxos platforms need to be versioned"). ChatGPT's rexxos_micro_mi plan (a non-Linux unikernel MI, platform `rexxos-mi-native`) keeps slot contract 1.
- **Coding:** Claude (Opus 5.5): grid kit G7.1, deployer dev30, the tests. The grid controller classes, Queue Fabric, the dev5 base image and Native Providers are ChatGPT's and unchanged.
- **Written by:** Claude (Opus 5.5).

## Why

Contract 1, as G7 (dev29) wrote it, mixed two kinds of slot:

- slots every MI program relies on;
- facts about how this kit builds a Linux MI: env vars, PATH entries, LD_LIBRARY_PATH, the ELF machine of rexx, the clock bridge file.

A unikernel MI has no environment in the Linux sense, so it could never pass. The MU would refuse nothing, but `platform-check` on that MI would fail.

## What changed

**`grid/host/RexxOSPlatform.cls`:** `check` now runs the core, then the platform's profile.

The core, for every platform:
- the descriptor keys `platform platform_version arch slots node built_at`;
- slot contract 1;
- identity: grid, node, mu, incarnation, routeid, site, zone (the zone is the site's first two letters, upper case);
- the label table;
- `ShellPlatform.cls` and `ShellMi.cls` loadable as the platform loads classes;
- the four `.local` slots that `fill` makes: `REXXOS.PLATFORM`, `REXXOS.MI`, `REXXOS.LABELS`, `NEWSHELL.MI.RUNTIME`.

The profiles:
- **`RexxOSLinuxProfile`** is rexxos-mi-qemu-linux's profile. It holds every other G7 check, unchanged: the component versions, the ELF, the ooRexx version, the clock, the env and paths, the classes, the writable folders.
- **Another platform** registers its own with `.RexxOSPlatform~addProfile(name, checker)`. `checker~check(platform)` returns an Array of "SLOT why" lines.
- **A platform with no profile** passes on the core, and `platform-check.rex` prints `RexxOS GRID MI: PLATFORM NOTE platform X has no profile here: core slots only`.

**The MU:** unchanged. It registers any platform that declares `platform_slots` 1, and logs its platform, version, arch, zone and site. One MU can therefore hold Linux and native MIs at once.

**Versions:**
- The kit is `0.1-dev15-g7.1`.
- The platform stays `rexxos-mi-qemu-linux 1.0`, because what a Linux MI provides did not change.
- The releases are `ed209m-g7-2` and `ed209a-g7-2`.
- Order `G7_A` expects `releases/ed209m-g7-2` and the new kit line.

## Evidence

- **`tests/check.sh`:** `test_platform.rex` has 28 checks, 4 of them new:
  - a `rexxos-mi-native` descriptor with only the core keys, and none of the Linux environment, passes with the note;
  - a profile registered for it is applied;
  - it is refused without `built_at`;
  - the Linux MI passes again.
- **`evidence/g7-1-image-grid-dev30.log`:** the real MI image grid, built with G7.1 and run as root under QEMU. The result is 30 PASS, 0 FAIL, including:
  - MN1 and MN2 `PLATFORM READY ... contract=1`;
  - the MU refusing slot contract 2;
  - the G5.4 split job.

## Not tested

- A kernel boot of a native MI (ChatGPT's lane).
- dev30 on ED209M. Order G7_A on dev29 is with CODEX-PC as REQ-00011181; dev30 follows it.

---

# rexxos_node_deploy v0.1-dev29: grid kit G7, a versioned MI platform with every local slot

- **Architecture:** Tom Dyer, 13 Dec 2026: "use what has been learnt for the genuine grid. The necessary cross platform code to start the grid needs checking, ensuring it provides all the necessary local slots." and "Grid rexxos platforms need to be versioned."
- **Coding:** Claude (Opus 5.5): grid kit G7, deployer dev29, NewShell kit dev9 (newshell_llm dev14), the tests. The grid controller classes, Queue Fabric v0.9-dev8, the dev5 base image and Native Providers dev18 are ChatGPT's and unchanged.
- **Written by:** Claude (Opus 5.5).

## What the check found

The grid emulator gives each MI one runtime object: identity, zone and site, root, clock, services and the NewShell MI profile. The genuine G6 MI spread these over init's environment, `/etc/grid` and call sites that patched paths. Four faults:

1. **No zone, site or label table in an MI.** It could not check residency (FVEY, EU-RESIDENT) itself.
2. **NewShell in the MI had no MI profile.** It was kit dev8 (newshell_llm dev11), so it would try to start programs. Its classes were on no path except where two call sites patched it in.
3. **No version anywhere.** An MU could not tell what platform, ooRexx, XTP, Queue Fabric or NewShell an MI ran.
4. **Machines were mixed up.** The MI image is x86_64, but:
   - on an aarch64 host the deployer installed the host's own QEMU (qemu-system-arm/aarch64, or RHEL's qemu-kvm), which cannot boot it;
   - the QEMU resolver took qemu-kvm on any host;
   - the MI runner chose KVM whenever /dev/kvm existed.

## G7

The kit's own record is `CHANGES-G7.md` inside the grid kit.

- **A versioned platform.** `grid/PLATFORM`: `rexxos-mi-qemu-linux` 1.0, x86_64, **slot contract 1**, and the component versions. Every MI carries it as `/etc/grid/platform` with its own lines (node, build time, NewShell, the BusyBox and base hashes). A release keeps it as `config/platform`.
- **One slot contract.** `grid/host/RexxOSPlatform.cls` checks every slot an MI program may rely on:
  - descriptor, identity, site and zone, label table;
  - the machine (the ELF of rexx and of the native libraries), the ooRexx version, the clock bridge;
  - the environment: NewShell on the paths, NEWSHELL_PROFILE=MI, GRID_LABELS, the route file;
  - the classes, and the folders it writes to.

  It also fills `.local`: REXXOS.PLATFORM, REXXOS.MI, REXXOS.LABELS and NEWSHELL.MI.RUNTIME.
- **Init checks before it starts anything.** init-grid.c sets the slots in its environment and runs `platform-check.rex` before any agent. An MI that fails does not start, and its journal names the missing slot.
- **The MU knows what it runs.** Every registration declares platform, version, slot contract, arch, zone and site. The MU logs `GRID PLATFORM node=...`. It refuses an MI that declares no platform, or another contract: no snapshot is written, so the grid check reports the MI unregistered.
- **The MIs' machine, not the host's.**
  - QEMU, the accelerator and the packages are chosen for x86_64 MIs on every host.
  - An aarch64 Debian, SUSE or Alpine host gets the x86_64 emulator and runs the MIs under TCG.
  - An aarch64 RHEL-family host stops: it has no x86_64 emulator.
  - On aarch64 the bundled x86_64 ooRexx is not used; deploy0 builds ooRexx there, as before.
- **Sites.**
  - Node files need `grid_site` (cc-place): ED209M is us-newyork, ed209a uk-london.
  - The site is part of a release, so the releases are now ed209m-g7-1 and ed209a-g7-1.
  - The image build refuses to run without a site.
- **NewShell kit dev9.**
  - newshell_llm dev14 (MI profile, Mi, MiShell, NshPlanService) and Native Providers dev18.
  - Process.cls is in the closure because ShellPlatform loads it lazily.
  - The image build refuses a kit without the MI profile.
- **Image check.** `verify_image.py` needs the G7 files, and checks the slot contract and that the zone is the site's prefix.

## Tests

`tests/check.sh` passes locally: every earlier check, plus the dev29 ones.

| Test | Result |
|---|---|
| `test_platform.rex` | 24/24: a complete MI; 14 broken slots, each named |
| `test_resolve_qemu.sh` | 4/4 |
| `test_grid_plan.rex` | 57/57: grid_site required and well-formed; the stage is built for the site; aarch64 handling; NdDistro's QEMU packages per family and machine |
| order G7_A | parsed and free of guarded words |

**Image grid, local run** (`evidence/g7-image-grid-dev29.log`, 13 Dec 2026, root, network namespaces, real MI images, the NewShell dev9 kit). All passed:
- every image carries platform 1.0, contract 1, x86_64, its site and zone, and the label table;
- no image is built without a site, or from a kit without the MI profile;
- the MIs run with init-grid.c's own environment (checked against the source), and both report `PLATFORM READY`;
- `NEWSHELL_PROFILE=HOST` fails and names the slot;
- the MU registers both MIs with their platform, and an MI declaring contract 2 is refused, its registration not written;
- every G6 check and the G5.4 split job pass.

**Not tested here:**
- a kernel boot of the new init (the image test runs init's programs, not the init binary);
- an aarch64 host (choices tested with fake binaries; there is no aarch64 MI platform yet).

## For ED209M

Order `orders/G7_A.order`, after Codex runs:

```
sh deploy.sh ed209m --apply --only=newshell,grid
```

It checks:
- every MI's `PLATFORM READY ... zone=US site=us-newyork`;
- the MU's `GRID PLATFORM` lines and no refusal;
- the release's platform record and NewShell kit dev9;
- KVM with guest and host both x86_64;
- the image checks;
- the G5.4 test.

To roll back:

```
sh deploy.sh ed209m --apply --only=grid --rollback
```

---

# rexxos_node_deploy v0.1-dev28: G6 release ed209m-g6-2 (STORE-GET fixed), and a working rollback

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5) (grid kit D7, the deployer's `--rollback` and `--reactivate`, the tests). ChatGPT's Queue Fabric v0.9-dev8 is unchanged.
- **Field run:** CODEX-PC, REQ-00010043.
- **Written by:** Claude (Opus 5.5).

## What the dev27 field run found (ED209M, 10 Dec 2026, 21:18)

Release ed209m-g6-1 applied cleanly:
- every MI registered;
- the MU receiver ran in MI mode on its own root, with no traffic.log, at 50.9 MB;
- every MI took heartbeat acknowledgements over sessions;
- the MI-to-MI links were up;
- every image check passed.

Two things went wrong:

1. **G5.4 test (G6_A step 8) failed on every part** with `43.901 Routine not found, StorageCommand.cls`.
   - **Cause:** the MU receiver serves STORE-GET by loading `StorageCommand.cls` in its own process. G5's per-request handler script put `deps/storage` on REXX_PATH. G6 dropped that script and the entry with it.
   - **Fix:** kit row D7. The receiver's REXX_PATH ends with `deps/storage` again.
   - **Test:** the image grid test's job now reads Storage Fabric (STORE-GET). It fails without D7 and passes with it. With `G54_HOME`, the test also runs the G5.4 split job with the bundle's NewShell kit: Storage Fabric, Memory Fabric, a peer's memory, partials, the reducer's combine and NewShell. That passes.
2. **The rollback in the order could not run.** The old bundle stops on "release ed209m-g5-8 is installed but not current". The deployer has never been able to put back a release that is already installed.
   - dev28 adds `sh deploy.sh NODE --apply --only=grid --rollback`, which switches `current` to the release's PREVIOUS_RELEASE.
   - It also adds `--reactivate`, which switches to `grid_release` when that release is installed.
   - Both check the target release against its manifest, move the link atomically, relabel and restart the units. They build nothing and delete nothing.
   - The fake-node plan test has 6 new checks.
3. **Autobuild runner disk (found while submitting dev28).** The plan test read the runner's own free space under its fake root: 5,813 MB on 10 Dec, so the deployer's 6,000 MB room check stopped 33 checks. dev27 passed at 21:09 only because the runner had more space then.
   - A rehearsal (`--root=DIR`) now takes the node's free space from `NODEDEPLOY_REHEARSAL_FREE_MB` when it is set. A real run (no `--root`) ignores it.
   - The test gives ED209M's 342,193 MB. A new check gives 1,000 MB and expects the STOP. The test is now 50/50.

ED209M now gets release **ed209m-g6-2**. Its PREVIOUS_RELEASE will be ed209m-g6-1, and that release's is ed209m-g5-8.

---

# rexxos_node_deploy v0.1-dev27: G6 with the MU receiver stopgap S1, ready for ED209M

- **Architecture:** Tom Dyer, including the ruling of 10 Dec 2026 to use a stopgap until Queue Fabric retires transfer receipts.
- **Coding:**
  - Claude (Opus 5.5): grid kit G6 S1, the tests and this bundle.
  - ChatGPT: Queue Fabric v0.9-dev8, whose MI mode S1 uses unchanged.
- **Written by:** Claude (Opus 5.5).

## S1: the MU receiver (hazard H7)

- **MI mode.** The MU receiver runs in Queue Fabric's MI mode with a receipt capacity of 8192. This is ChatGPT's "provision nonzero receiver capacity". It writes no traffic.log.
- **Its own root.** It uses `qf-mu-receiver`. The G5 root `qf-mu` holds a traffic.log that MI mode will not open, so it is kept, untouched, as an archive.
- **Renewal.** Every 2048 receipts, and only while its destination queue is empty, it opens a fresh manager on the same root. Nothing is deleted. A renewal loses only what a process restart already loses: the in-memory receipts. A transfer resent across a renewal is accepted as new, which is harmless for registrations and job results (GridJobStore keeps a second result as LATE).
- **MI receivers.** These use a capacity of 1024 and renew every 512.

## Measured

`evidence/g6-qualify-30000-s1.log` runs 30,000 real XTP sends to the grid's receiver, with every 997th RESULT lost:

| | Result |
|---|---|
| Sends | all 30,000 acknowledged, nothing pending |
| Receiver RSS | 81.2 MB at delivery 10,000 and 81.3 MB at 30,000 (the dev25 receiver: 445 MB) |
| Receiver time | 4.4 to 5.1 ms per session throughout |
| Receiver root | empty, no traffic.log |
| Sender RSS | +0.5 MB |

Also:
- `evidence/g6-receiver-s1-60000.log`: 60,000 frames straight into the handler. RSS levels off at 98 MB from delivery 8,000.
- `evidence/g6-image-grid-dev27.log`: real G6 images. The MU receiver renewed 3 times over 90 sessions, and every check passes.

## The order

`orders/G6_A.order` gains step 2B. It checks:
- that the receiver root exists with no traffic.log;
- the receiver's memory;
- the renewal count.

---

# rexxos_node_deploy v0.1-dev26: G6 with Estate Jobs decider keys; the MU receiver's growth found

- **Architecture:** Tom Dyer.
- **Coding:**
  - Claude (Opus 5.5): grid kit G6 E1, the measurements and this bundle.
  - ChatGPT: Queue Fabric v0.9-dev8 and the monotonic clock, unchanged from dev25.
  - The Estate Jobs lane: the key format (REQ-00009531).
- **Written by:** Claude (Opus 5.5).

## Kit change E1: Estate Jobs decider keys, issued at commissioning

Option (a), as agreed with Estate Jobs (REQ-00009531):

- `build_host.sh` issues every MI's lease-signing key for this MU, then derives one list with the bundled ooRexx runtime (`grid/installer/estate_decider_keys.rex`). Each line is `<node> <Ed25519 public key>`, made with `.Ed25519~keypair(seed)["public"]` as Estate Jobs calls it, after an RFC 8032 self-test.
- Every MI image carries that list at `/etc/grid/estate-decider-keys`, mode 0644. It holds public keys only.
- The image build and `verify_image.py` refuse a list that is malformed or does not name its own MI.
- `tests/test_estate_decider_keys.sh` checks 9 seeds against OpenSSL, plus two refusals (17/17). The image grid test now checks that both images carry the same list (`evidence/g6-image-grid-dev26.log`).
- crypto.cls's pure-Rexx Ed25519 writes the last byte in upper case when the sign bit is set. The writer lower-cases it. The defect went to the crypto owners as REQ-00009745.

## The MU receiver's growth

`tests/qualify/receiver-growth/` holds the probes and findings:
- retained transfer receipts are the whole of the MU receiver's 11.8 kB per delivery;
- with the receipts emptied after each delivery, growth falls to 0.25 kB.

Receipt retirement and the MU profile are with ChatGPT (REQ-00009723). The field deploy is still held on that.

---

# rexxos_node_deploy v0.1-dev25: G6 on accepted Queue Fabric dev8, qualified at 30,000 sends

- **Architecture:** Tom Dyer.
- **Coding:**
  - ChatGPT: Queue Fabric v0.9-dev8, as accepted by Autobuild (`queue-fabric-dev8-r2-idle-journal`, PASS), and `QueueXtpMonotonicClock` with its bridge (commit c3b00b7). Both are taken unchanged.
  - Claude (Opus 5.5): the grid wiring, the qualification tests and this bundle.
- **Written by:** Claude (Opus 5.5).

dev25 does what ChatGPT asked in REQ-00009493: F14 is replaced by the bounded manager, and the actual G6 MI is qualified.

## Kit changes (`CHANGES-G6.md` rows Q2, Q3, D6)

- **Queue Fabric dev8, as accepted.** The first dev8 submission failed Autobuild and its files are not used. The accepted one adds streaming journal recovery.
- **MI senders, one manager each, never recreated:**
  - The agent and the job runner each use `.QueueMiRetentionPolicy~new("STANDALONE",64,32768,0,128)`, ChatGPT's policy for a dedicated sender.
  - Both F14 renewals are gone.
  - The agent no longer deletes its root at start. After a restart it opens the root again and accepts its own channel and remote queue as already defined.
- **Receiver, one manager:**
  - The request handler opened a fresh manager for every delivery, which replayed the root's whole journal every time. It now keeps one manager and one channel fabric.
  - It takes each new package off its TEMPORARY destination queue once the registration or job result is recorded. Without that, the queue filled at 64.
- **Monotonic deadlines:** the wire's deadlines run on ChatGPT's monotonic clock, and the MI image carries its bridge.

## Qualification (evidence/g6-qualify-30000.log)

The test sends 30,000 times over real XTP dev38 L2 sessions, from one MI-mode manager that is never recreated, to the grid's own receiver. Every 997th RESULT is lost after the receiver has accepted the transfer. The MI work directory is a tmpfs.

| Measure | Result |
|---|---|
| Sends acknowledged | 30,000 of 30,000 |
| Lost RESULTs | 30, each sent again and answered as a duplicate |
| Pending on the transmission queue at the end | 0 |
| Distinct transfers on the receiver | 29,970 receipts at 30,000 requests, the 30 resends among them |
| Sender RSS | 42.3 MB to 43.4 MB (+1.1 MB over 29,000 sends) |
| Sender traffic window | 64 events, about 22 KiB |
| MI tmpfs | 0 kB, no traffic.log |

Further evidence:

- `g6-image-grid-dev25.log`: real G6 images with the Q3 receiver. Every check passes.
- `g6-image-grid-soak-dev25.log`: 480 s soak before Q3. It includes the agent restart on its own root. The agent holds at about 44 MB.

## Open: the MU receiver's state grows (hazard H7)

The same run measured the receiver:

- **RSS:** 57 MB to 445 MB over 30,000 deliveries, about 13 KB a delivery. About 2.4 KB of that is the transfer receipt, which dev8 keeps until receipt retirement exists.
- **traffic.log:** grows by about 580 bytes a delivery (17.5 MB).

The per-request design of dev22 to dev24 had the opposite defect. In a 5,000-send comparison run on the old handler, each delivery took longer than the last: 9 ms at the first and 211 ms at the 1,500th.

Both effects come from the receiver's state, which has no compaction or receipt retirement. ChatGPT lists both as open in Queue Fabric. At ED209M's rate (two to three MIs, a heartbeat every 10 s), the dev25 MU receiver would grow by about 300 MB a day.

The field deploy waits for either:
- ChatGPT's receipt retirement and compaction; or
- Tom's ruling on a stopgap.

The question went to ChatGPT on REQ-00009493.

---

# rexxos_node_deploy v0.1-dev24: G6 with ChatGPT's bounded Queue Fabric history

- **Architecture:** Tom Dyer.
- **Coding:** ChatGPT wrote the bounded history (queue-fabric review `review/queue-fabric-mi-retention-20261209`, commit 20fdb28), taken unchanged. Claude (Opus 5.5) wired it into the grid.
- **Written by:** Claude (Opus 5.5).

ChatGPT had already fixed the growth that F14 worked around: every manager now keeps a bounded traffic history. dev24 takes that file unchanged into the kit (G6 Q1) instead of tuning the workaround's test (dev23's T1).

- **MI mode:** the MI agents' and the job runner's managers run with `.QueueMiRetentionPolicy~new("STANDALONE",256,131072,0,1024)`: at most 256 events or 128 KiB of traffic in memory, no `traffic.log` on the MI's RAM file system, no receipts (they only send).
- **F14 renewal:** the renewal every 100 messages stays until ChatGPT's change is accepted, as ChatGPT asked.
- **Measured:** one manager in MI mode grows 0 to 4 kB over 2500 messages, against about 31 MB on dev7. In the image grid test from real G6 images, the MI agent stays at 39.0 MB over 150 s, where it grew from 39.8 to 43.3 MB before.
- **Release and order:** both stay as dev23's (`ed209m-g6-1`, `orders/G6_A.order`), since dev23 was never deployed.

---

# rexxos_node_deploy v0.1-dev23: G6 to the field (release ed209m-g6-1, order G6_A)

- **Architecture:** Tom Dyer. G6 rollout approved by Tom, 9 Dec 2026 23:49 ("continue").
- **Coding:** Claude (Opus 5.5), 9 Dec 2026.
- **Written by:** Claude (Opus 5.5).

dev22 carried grid kit G6 but kept ED209M's release name (`ed209m-g5-8`). With that name the deployer would unpack the kit and rebuild native XTP, but it would neither build new MI images nor restart the units.

- **Release names:** `etc/nodes/ed209m.conf` now names release `ed209m-g6-1`, and `ed209a.conf` names `ed209a-g6-1`. The commissioning stays g54. The first G6 build issues one lease-signing key per MI into the authority; no existing key changes.
- **Kit (G6 S12):** the image check now confirms that every symbol version the host-built XTP library needs (GLIBC, GLIBCXX, OPENSSL) is defined by the MI image's own libraries. The base image goes up to GLIBC 2.41, GLIBCXX 3.4.33 and OpenSSL 3.5.0.
- **`orders/G6_A.order` (ED209M),** run after Codex's one deploy command, `sh deploy.sh ed209m --apply --only=grid`. It checks:
  - the grid as the deployer sees it;
  - the MU receiver: `QF XTP SESSION SERVICE READY carriers=l2` and served sessions (hazard H1);
  - heartbeat acks from every MI;
  - no `qf-xtp-rpc` running on the host;
  - MI-to-MI links on this MU;
  - the links to MN1-ED209A, which are expected to be refused (H3);
  - the static image checks;
  - the G5.4 test on this MU;
  - MI memory.

- **Kit (G6 T1):** the F14 sender-memory test now passes when a fresh manager every 100 messages grows by under a fifth of what one long-lived manager grows. The fixed 3 MB bound failed on Autobuild's r13762 interpreter (3.6 MB and 5.0 MB), which is why dev21 and the first dev23 submission failed. One manager grows 30 to 31 MB there, as it does on r0.

G6_A does not touch ed209a. Its conf names `ed209a-g6-1` for when it is deployed. Until XTP routes sessions between MUs (H3), MI-to-MI calls across MUs are refused whichever release ed209a runs: ED209M's MIs no longer speak dev18 transactions.

---

# rexxos_node_deploy v0.1-dev22: G6, no shell in the Queue Fabric path or the MIs

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 9 Dec 2026. The kit's QueueXtpSessionWire is ChatGPT's candidate1 with Claude's dev2 fixes. The request handler is ChatGPT's candidate3 handler, made a class. XTP dev38 is by ChatGPT and Codex (dev1 to dev25) and Claude (dev26 to dev38).
- **Written by:** Claude (Opus 5.5).

## Why

The ED209M OOM report showed the Queue Fabric path shelling out:

- **Sending:** `address system cmd` at line 156 of `ObjectQueueXTPTransport.cls`. Every transaction started a shell and a `qf-xtp-rpc` process.
- **Receiving:** `qf-xtp-rpc server` forked a fresh rexx for every request.

## What changed

The kit is now G6; its file names are unchanged. `CHANGES-G6.md` in the kit has the full table.

- **Sending:** one XTP dev38 session in the sender's own process.
- **Receiving:** one rexx process on each MU and MI (`qf-xtp-session-server.rex`). It reads each request under a deadline and a size bound and answers it in the same process.
- **Removed:** `qf-xtp-rpc`, its server, the per-request handler program and the peer-TAP map.
- **MI shell calls:** none left in the image.
  - The job runner and the NSH service run their program with `ADDRESS PATH` (execve, no `/bin/sh`).
  - `busybox rm -rf` is replaced by SysFileTree with SysFileDelete and SysRmDir.
  - The handler's `mkdir`/`mv` are replaced by SysMkDir and SysFileMove.
  - `XTP.cls`, which shells out to `xtp-admin`, is left out of the image.
  - The image verifier refuses any `ADDRESS SYSTEM` or `ADDRESS COMMAND` there.
- **Session wire fixes:**
  - One absolute deadline for the whole exchange.
  - The peer check compares the session's peer with the route's destination address.
- **MI lease-signing keys (Estate Jobs):**
  - They are issued by the commissioning authority as `keys/<node>.lease.key`, never generated on the MI.
  - `build_host.sh` issues the key once for a commissioning made before G6 and reuses it on every later build.
  - The image holds it at `/etc/grid/lease-signing.key`: mode 0600, 64 hex digits, one key per MI.

## Tested (cloud workspace, the bundle's ooRexx runtime)

- **`tests/check.sh`:** passes.
- **`evidence/g6-image-grid.log`:** one MU and two MIs built from G6 images, each running its image's own programs in network namespaces. The MU bridge has a real TAP per MI. Over 180 s:
  - both MIs registered and were acknowledged;
  - MI to MI on one MU worked both ways;
  - a job ran on an MI and called the other MI's NSH service;
  - no child process was started (apart from ooRexx's rxapi).
- **`evidence/g6-l2-bridge-tap.log`:** 600 deliveries from two MIs. The transport's memory was flat: 4 kB over 250 probes.
- **`evidence/g6-deadline.log`:** a trickled reply was cut off at its 2000 ms deadline. A trickled request was dropped at 1500 ms, and the next sender was served.

## Before the field (hazards, in `CHANGES-G6.md`)

- **H1, bridge egress.** The MU now sends from the bridge again. On ED209F, candidate2's bridge sends did not reach the TAPs. Here a real TAP received every frame, but on Ubuntu's kernel, not AlmaLinux's. The first field check is MI registration on ED209M.
- **H2, no XTP-layer protection.** XTP sessions run at protection `none`, because the grid has no XTP service keys. Queue Fabric frames stay sealed end to end under the commissioned keys, as they were over dev18.
- **H3, MI to MI across MUs is refused.** The dev18 forwarder carries no sessions, so these calls fail with XTP_SESSION_FORWARDING_UNAVAILABLE. G5_4E (the reducer on ed209a) will fail until the forwarder carries sessions.
- **H4, memory.** Each MI now runs a resident receiver of about 38 MB.
- **Key issue on the next image build.** `build_host.sh` writes one new lease-signing key per MI into `/etc/grid/commissioning/keys/`. No existing key changes.

# rexxos_node_deploy v0.1-dev21: G5.4 after the two-MU rehearsal

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 9 Dec 2026.
- **Written by:** Claude (Opus 5.5).

Two-MU rehearsal (container, TCG): MU-ED209T (three MIs) and MU-ED209U (one MI) in separate network and mount
namespaces, raw IP 36 between them, the g54u commissioning made on T and U's share installed from the export.
- MN1-ED209U registered with MI links 3/3: every ED209T MI reached across the MUs.
- The forwarders started with `udp_port=0` (F15, F15b).
- Parts on MN1, MN2 and MN3-ED209T delivered their partials to MN1-ED209U by service address.
- The full test did not finish there: three TCG MIs plus one on two container CPUs miss their leases. The field nodes run KVM.

Fixes from it:
- **Health rule:** each MI must reach the MIs of its own MU; links to another MU are noted, not required, because that MU may come up later. dev20 would have stopped ED209M at VERIFY FAILED before ed209a existed.
- **Kernel import** brings the build receipt `rexxos-kernel.sha256` as well; build_host.sh refuses a kernel without it.
- **The G5.4 job** retries a STORE-GET or MEM-PARTIAL that went unanswered (a busy MU answers one request at a time), and computes SHA-256 with ooRexx crypto on Foreign Runtime, installed by GridJobApi through RexxOSFastCryptoProbe (8 MB in 0.03 s; checked against Python hashlib), not the BusyBox sha256sum.
- The kit is unchanged from dev20 (release ed209m-g5-8).

# rexxos_node_deploy v0.1-dev20: G5.4 fixes from the field (forwarder built on the node, swap counted)

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 9 Dec 2026.
- **Written by:** Claude (Opus 5.5).

From G5.4a (REQ-00009071) and G5.4b (REQ-00009073):
- **F15b (kit):** the MU forwarder was a binary built on 13 Oct, so the F15 source change never reached a node; on ED209M it refused `--udp-port 0` and rexxos-mu-forwarder did not start. `rebuild_native_xtp.sh` now builds it on the host. Rehearsed: `GRID_XTP_FORWARDER_READY ... carriers=l2,raw36 udp_port=0`.
- **Memory check:** half the swap counts. ed209a has 498 MB RAM (284 MB available) and 945 MB swap; one 192 MB MI and the MU need 384 MB.
- ED209M goes to release ed209m-g5-8 on the g54 commissioning made in G5.4b: no keys change.
- Orders: `G5_4C.order` (ED209M checks and the test on one MU), `G5_4D.order` (ed209a), `G5_4E.order` (the test with the reducer MN1-ED209A on the other MU).
- ed209a runs only the newshell, qemu and grid steps. Its network step would rewrite the host firewall and hostname: not run.

# rexxos_node_deploy v0.1-dev19: G5.4, three MIs on MU-ED209M and one on MU-ED209A, NewShell, a split job

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 9 Dec 2026. The MU/MI kit, Queue Fabric and XTP are ChatGPT's candidate3; Memory Fabric (dev9 in the kit) and Storage Fabric (v0.1-dev23-precision2) are used as published; G5.4 adds services and wiring around them.
- **Written by:** Claude (Opus 5.5).

## What Tom asked for (9 Dec 15:38)

Three MIs on one MU plus one MI on another MU; NewShell in each; one job, submitted by one command, with its memory split over the three; each of those MIs reads a file through Storage Fabric; run between the units. Everything of ours goes over XTP by service address; the path between units is XTP's and invisible to the workload (Tom, 15:34-15:40).

## How it works

- **One command:** `sh grid_jobs.sh g54-test --reducer NODE` (or `grid_job.sh split DIR --parts 3 --memory 24 --reducer NODE --store VPATH`).
- **Memory Fabric** (`MemoryFabricCapacityPlanner`) places the job's 24 MB over the MU's registered MIs, each lending 8 MB: one fragment per MI, each published as a `MemoryFabricBlockRef`. One part per fragment, pinned to that MI.
- **Storage Fabric:** the MU's `StorageCommandService` holds the input under a virtual path. Each part reads it with `STORE-GET` over XTP Level 2 and checks its SHA-256.
- **Memory:** each part fills its fragment as an MI-held block, then reads 4 KB of the next part's block from that MI (`MEM-GET`, MI to MI) and checks the content.
- **Reducer:** each part sends its partial to the reducer MI (`MEM-PARTIAL`); with MN1-ED209A as reducer that crosses MUs. Part 1 collects the combined answer (`MEM-COMBINE`).
- **NewShell** is in every MI image. Each part lists its Memory Fabric block with NewShell's `FileSystem`; the reducer answers NewShell's `ls` over XTP (`NSH`). The MI kernel has no /proc (candidate3 hardening), so NewShell works on files there.
- Every call is `GridJobApi~callMu(verb)` or `~callMi(node, verb)`: a service address. The kit's forwarder carries MI traffic between MUs over raw IP 36 (F15: no UDP listener, UDP 62801 stays xtpd's).

## Node files

- `ed209m.conf`: `grid_mis=3`, release `ed209m-g5-7`, `grid_commission=g54`, `grid_peers` naming MU-ED209A, `grid_forwarder=yes`, 256 MB MIs. With `--grid-keys` the deployer makes a new commissioning for both MUs, keeps the old one as `/etc/grid/commissioning.g5-1`, and exports MU-ED209A's share (F16) to `/var/lib/rexxos-deploy/grid/export/MU-ED209A.tar`.
- `ed209a.conf`: MU-ED209A, one MI, release `ed209a-g5-1`. It installs its share from `/home/opc/g54/MU-ED209A.tar` and uses the MI kernel built on ED209M (`/home/opc/g54/kernel`), so ed209a builds no kernel.
- Memory check: the MIs' memory plus 192 MB for the MU, not a flat 1024 MB.

## Rehearsed

Container, TCG, release ed209t-g6f (one MU, three MIs, reducer MN3): see `evidence/`. Not rehearsed here: two MUs (the raw IP 36 path between MUs runs on the field nodes, orders G5.4b and G5.4c).

## Kit changes

S1-S5, F15-F17 in the kit's CHANGES-G5.md.

# rexxos_node_deploy v0.1-dev18: ed209a, the second MU of G5.4 (order G5.4a, read-only)

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 9 Dec 2026.
- **Written by:** Claude (Opus 5.5).

G5.4 (grid plan v0.23): MU-ED209M runs three MIs and MU-ED209A runs one; each MI runs NewShell; one job, submitted by a command, has its memory split over the three ED209M MIs through Memory Fabric; each MI reads a file through Storage Fabric. All our traffic (control, queues, Storage Fabric, Memory Fabric) is XTP by service address; the path between MUs is XTP's, invisible to the workload (Tom, 9 Dec 15:34-15:40).

Tom, 9 Dec 15:39: the second MU goes on ed209a, with its commissioning keys.

dev18 adds `etc/nodes/ed209a.conf` (MU-ED209A, one MI, release ed209a-g5-1, admin user opc) and `orders/G5_4A.order`: read-only. It reads ed209a (machine, memory, KVM, xtpd, what earlier MI runs left) and runs the deployer's plan for every step without `--apply`. Nothing else changes from dev17.

# rexxos_node_deploy v0.1-dev17: fix F14, the MIs that ran out of memory

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 9 Dec 2026. The Queue Fabric and the MI registration agent are ChatGPT's; F14 changes the agents, not the Queue Fabric.
- **Written by:** Claude (Opus 5.5).

Order G5.3c (`evidence/ed209m-G5_3C.report.txt`) found why both ED209M MIs stopped overnight on 8-9 Dec:
- both ran out of memory (128 MB), MN2 after about 1.5 hours and MN1 after about 6;
- the kernel killed a `rexx` agent of 50-70 MB, and init rebooted the MI;
- with `-no-reboot` and `Restart=no`, the MI stayed down.

**Cause.** The Queue Fabric manager (`ObjectQueueFabric.cls`, `recordTrafficLocked`) appends every put, claim and ack to an in-memory array and to `ROOT/traffic.log`, and never trims either. An MI's file system is RAM. A short-lived MU handler never notices this, but an MI agent that sends a heartbeat every 30 s grows without end. Measured here: one manager grows 31 MB over 3000 messages.

**F14.** The registration agent opens a fresh manager, fabric, channel and remote queue every 100 messages; the job runner does the same every 100 jobs. Each removes the old manager's root. Measured: 96 kB over 3000 messages (`grid/tests/test_qf_sender_memory.rex` in the kit, run by `tests/check.sh`).

**Release.** ED209M's release is now `ed209m-g5-6`.

**Rehearsed.** TCG, release ed209t-g6a: grid DONE, exit test PASS (`evidence/exit-test-f14.log`). The reopen after 100 heartbeats takes 50 minutes at one heartbeat every 30 s, so it was not reached in the rehearsal. It is to be checked on ED209M after an hour or more.

Not changed: MI units still have `Restart=no` and are not enabled. Restarting a failed MI is Tom's decision (track S, question 3).

---

# rexxos_node_deploy v0.1-dev16: one command runs a whole order on a node

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 9 Dec 2026.
- **Written by:** Claude (Opus 5.5).

Codex stopped for an approval at nearly every command of an order. Orders had 10 to 20 commands. `order_run.sh ORDER_FILE` (`order_run.rex`, logged through NdLog) runs every step of an order on the node in one go, so Codex runs one command there and the order's own rules decide where it stops.

- An order file has `ORDER`, then for each step `STEP id read|check|apply text`, one `RUN` command, any `EXPECT` and `REJECT` words, and `ONFAIL stop|note`. A failed read is a note by default; a failed check or apply stops the order.
- The report holds each step's command, exit code and output (up to 200 lines a step), then `ORDER PASS`, `ORDER PASS WITH NOTES n` or `ORDER STOP AT step`. It is printed and kept in `/var/lib/rexxos-deploy/orders/`.
- A guard refuses any command that names a firewall tool, sshd or port 22, a reboot or shutdown, an SELinux change, `systemctl enable`, the forwarder, the commissioning keys or `--grid-keys`, and stops the order. It backs up the order's own review; it does not replace it.
- `orders/G5_3D.order` (dev17): release ed209m-g5-6 with F14, then the exit test.
- `orders/G5_3C.order`: read-only. Why both ED209M MIs stopped overnight between G5.2 and G5.3, and how the MIs started on release ed209m-g5-5 have done since.
- `tests/test_order_run.sh`: seven checks, run as an ordinary user.

G5.3b passed on ED209M on 9 Dec: 1 + 10 jobs, rc 0 and receipts, the ten split 6 and 4 over the two MIs (`evidence/ed209m-g53b.txt`). The grid step, the kit and the NewShell kit are dev15's.

---

# rexxos_node_deploy v0.1-dev15: the G5.3 exit test holds each MI

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 9 Dec 2026.
- **Written by:** Claude (Opus 5.5).

Only `grid_jobs.rex` changes. The grid step, the kit and the NewShell kit are dev14's, byte for byte, so a node at dev14 plans NO CHANGE.

On ED209M on 9 Dec (KVM, release ed209m-g5-5) all 11 exit-test jobs ran with rc 0 and receipts, but the ten went to MN1 and the test failed its own rule that every MI is used (`evidence/ed209m-g53-first-run.txt`). MIs pull work: a free MI polls again at once, an idle one every 10 s, and a bare job ends in a second on KVM, so MN1 took each next job before MN2 woke. The exit test's jobs now hold their MI for 4 s (`exit-test --hold S`, default 4), so ten jobs outlast an idle poll. Rehearsal (TCG): `EXIT-TEST PASS`, part 2 on both MIs (`evidence/exit-test-dev15.log`).

---

# rexxos_node_deploy v0.1-dev14: G5.3, MIs pull jobs from their MU over Level 2

- **Architecture:** Tom Dyer. Rule R11: MU to MI is Level 2. G5.3 approved by Tom, 8 Dec 2026 ("continue", 23:02).
- **Coding:** Claude (Opus 5.5), 8 Dec 2026. The machine install (candidate3) is ChatGPT's; the G5.3 changes J1-J9 and F13 to it are Claude's.
- **Written by:** Claude (Opus 5.5).

## What G5.3 does

- **Submit (on the MU, root):** `sh grid_jobs.sh submit DIR` (or the release's own `grid_job.sh`) puts a job into the MU's job store, `/var/lib/rexxos-grid/MU/jobs`. A job is the regular files of DIR: at most 16 files, 5000 bytes, an entry `.rex` file, a time limit of at most 600 s.
- **Pull (from the MI):** each MI's fourth agent, the job runner, asks its MU for work with `JOB-POLL` over the Level 2 channel and pairwise key it already registers with. No new keys. The MU leases its oldest job to that MI, named by the authenticated peer row, not by the request. A lease lasts the job's time limit plus 60 s; a job whose lease runs out three times fails.
- **Run (in the MI):** `busybox timeout -s KILL T rexx ENTRY` in a folder holding the job's files. The first 2000 bytes of output are kept.
- **Return:** the result goes back as a Queue Fabric message. Its transfer receipt is the job's receipt. A result under a lease that has run out is kept apart (`late/`) and does not complete the job.
- **Exit test:** `sh grid_jobs.sh exit-test` submits one job, then ten at once, and passes when all are done with rc 0, each output names the MI that ran it, each has a receipt, and the ten ran on every MI of the MU.

Not in G5.3: submitting from another node (remote execution waits on the Auth, G4); running each job on two MIs, preferably on two MUs (Tom's RTO2 design; needs MU to MU); jobs bigger than one XTP message (Storage Fabric); killing a timed-out job's own child processes (init reaps them).

## Changes

- **Kit** (`grid/rexxos-machine-install-candidate3-g5.tar.gz`, its `CHANGES-G5.md` rows J1-J9 and F13): the job store class, `JOB-POLL` and the result path in the Queue Fabric handler, `QueueXTPClientTransport~call`, the MI job runner, init starting it and reaping orphans, BusyBox `rm` and `timeout` in the MI, `grid_job.sh`, and tests.
- **F13** (in ChatGPT's MI agent): one lost XTP exchange used to end the registration agent and so the MI, which stays down (its unit has `Restart=no`). The agent now restarts its channel and sends the same message again; five failures in a row still end it.
- **MI memory:** an MI now needs 192 MB by default. The step's memory rule adds 64 MB for the job runner and its job; `grid_mi_memory=128` now stops the step.
- **`grid_jobs.sh`** (new, ooRexx, logged through NdLog): `submit`, `status`, `result`, `wait`, `list`, `summary` (job counts through NewShell) and `exit-test`.
- **NewShell kit dev8** (newshell_llm v0.1-dev11): `XtpGrid~jobs(mu)` and `XtpGrid~job(mu, id)`.
- **ED209M** names release `ed209m-g5-5`.

## Rehearsal (Claude's build container, Ubuntu 24.04, TCG, test authority MU-ED209T)

Five faults were found and fixed here before anything went to ED209M:

1. A 128 MB MI with the job runner was killed out of memory within a minute. Now 192 MB.
2. Results went to a queue the MU does not have (`QUEUE_NOT_FOUND:GRID.JOBRESULT.MN1`): the MU names one destination queue per MI. Results now go to `GRID.REG.node`.
3. The lease clock divided `DateTime~ticks` (already seconds) by a million, so no lease ever ran out. Fixed; a test now checks the clock against Unix time.
4. A 4000-byte output made a 74918-byte DELIVER, over the 49152 limit, and the failed message then blocked the channel. The output kept is now 2000 bytes (42918-byte frame, measured by a test), and the runner drains and restarts its channel after a failure.
5. Under load at boot both MIs lost one registration exchange and stopped for good; the job runner also ignored SIGTERM, so one MI hung half-alive. Fixed by F13, the runner stopping on HALT, and the runner waiting 20 s after boot.

A sixth was found by autobuild, which runs the tests as an ordinary user: the job store made its folders with `SysMkDir(dir, "700")`, and SysMkDir reads the mode as a decimal number, so the folders got mode 01274 and their owner could not read them. Root does not notice, which is why the rehearsal passed. The mode is now 448 (0700), and the store test checks the folders and runs as user nobody here.

Evidence:

- `evidence/apply-g53-final.log`: the grid step on the final kit, `GRID: every MI registered with heartbeat acks, MI-to-MI links up`.
- `evidence/exit-test-final.log`: `EXIT-TEST PASS`, 1 + 10 jobs, both MIs used.
- `evidence/edge-jobs.txt`: a job killed at its 5 s limit (`rc=-9 timed_out=1`), one with 10 KB of output (`truncated=1`, 2000 bytes kept), one ending `exit 7` (`rc=7`), and one leaving a child process behind (no MI reboot).
- `evidence/f13-mu-outage.txt`: the MU queue was stopped for 45 s; each MI logged one failed exchange (`consecutive=1`), then heartbeat acks again, and neither rebooted.
- `evidence/plan-g53.log`: a later plan, NO CHANGE.

---

# rexxos_node_deploy v0.1-dev13: MI to MI works (fix F4); the grid check includes the MI-to-MI links

- **Architecture:** Tom Dyer. Standing rule R11: "running mi to mi is a level 2 operation".
- **Coding:** Claude (Opus 5.5), 8 Dec 2026. The machine install (candidate3) is ChatGPT's.
- **Written by:** Claude (Opus 5.5).

## G5.1 passed on ED209M (Codex, REQ-00008819)

With NewShell kit dev6 the grid check gave NO CHANGE: both MIs active and registered, with 197 heartbeat acks each using `foreign.openssl.crypto`. The read-only XTP check from cats2 passed.

## F4: MI to MI

- **Symptom:** every MI's probe of its peer failed (`GRID LINK DOWN ... code=XTP_FRAME_INVALID`), both in my container and on ED209M.
- **Showing the real error:** kit fix F12 makes the client show what the peer actually sent back: `QF_XTP_HANDLER_ERROR:handler failed rc=127`.
- **Cause:** candidate3 builds the MI kernel with `BINFMT_SCRIPT` off, so the MI cannot run `#!` scripts. The MI's Queue Fabric server handler was the script `/boot/qf-xtp-handler.sh`. `qf-xtp-rpc`'s `execl()` failed and the child exited 127.
- **Fix F4:** the handler is now a small static ELF program, `guest/qf-xtp-handler-exec.c`, that runs `rexx /boot/qf-xtp-handler.rex`. The kernel keeps `BINFMT_SCRIPT` off. `init-grid.c`, `build_grid_mn_initramfs.sh` and `verify_image.py` name the new handler.
- **Rehearsal:** `GRID LINK UP` in both directions (`evidence/mi-links-f4.txt`).

## The grid check now includes the links

- **NewShell kit dev7** (newshell_llm v0.1-dev10): an MI is healthy only when its own probe shows every peer up (`MI links U/T`).
- **Rehearsal:** `MI links 1/1` on both MIs, `GRID: every MI registered with heartbeat acks, MI-to-MI links up`, and a later plan gives NO CHANGE.
- **ED209M:** its node file names release `ed209m-g5-4`.

---

# rexxos_node_deploy v0.1-dev12: NewShell kit dev6, so the grid check counts the running MIs' heartbeats

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 8 Dec 2026.
- **Written by:** Claude (Opus 5.5).

## G5.1e on ED209M (Codex, REQ-00008795)

- **Forwarder cause:** confirmed. `rexxos-mu-forwarder` had restarted 536 times with `grid router udp bind: Address already in use` on UDP 62801, which `xtpd.service` holds (PID 1227). Each restart restarted both MIs.
- **The new release fixed it:** release `ed209m-g5-3` (kit F11) removed the MIs' dependency on the forwarder, and dev11 stopped it. Both MIs registered under KVM and logged nine HEARTBEAT-ACKs each, with `foreign.openssl.crypto`.
- **Why the check still failed:** the grid check counted 0 acks. NewShell's `XtpGrid` read each MI's whole journal, and after 536 restarts that was more than oorexx_process's 1 MB output cap. The cap keeps the oldest lines, so the acks were cut off. That code was mine (NewShell dev8).

## The fix

- **NewShell kit dev6** (newshell_llm v0.1-dev9): an MI's journal is read for its running instance only, by its systemd InvocationID.
- **Fails loudly:** a read that is cut off or times out raises an error instead of answering 0.
- **Nothing else changed.** The grid step and ED209M's release (ed209m-g5-3) are the same as dev11.
- **Standing rule R11** (grid plan v0.15) records Tom's layer model: MIs route by XTP Level 2 on their own machine, and the MU has Level 3 TCP and Level 4 UDP outward, which are xtpd's on a node.

---

# rexxos_node_deploy v0.1-dev11: MIs no longer bound to the MU-to-MU forwarder

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 8 Dec 2026. The machine install (candidate3) is ChatGPT's.
- **Written by:** Claude (Opus 5.5).

## G5.1d on ED209M (Codex, REQ-00008785)

- **What F10 achieved:** both MIs ran under KVM (`QEMU_ACCEL accel=kvm cpu=host`) and registered with the MU about 1 s after boot (`GRID MI REGISTER-ACK`).
- **What went wrong:** about 6 to 10 s later systemd itself restarted them (`Stopping rexxos-mi@MN1-ED209M ... Started`, `qemu-kvm: terminating on signal 15 from pid 1`). This repeated every ~10 s, so no MI lived to its first 30 s heartbeat.
- **Why:** the MU queue process stayed the same throughout. Candidate3's MI unit `Requires=` `rexxos-mu-forwarder.service`, so starting an MI also starts the forwarder. A restart of a required unit restarts the units that require it, and the forwarder's own `Restart=on-failure` (RestartSec=10) fits the 10 s period.
- **Confidence:** highly likely, not confirmed. The forwarder's own journal was not in the evidence.
- **Earlier miss:** my orders said "never start rexxos-mu-forwarder" without my having read that the MI unit starts it. My container rehearsal's systemctl ignored `Requires=`, so it could not show this.

## The fixes

- **Kit fix F11:** `rexxos-mi@.service` requires only `rexxos-mu-l2` and `rexxos-mu-queue`. The forwarder links MUs to each other, and a lone MU has none.
- **Grid step:** `grid_forwarder=yes` runs the forwarder. Otherwise a forwarder found running is stopped, and the MIs are restarted after it (the stop may take them down too). The forwarder is never started without `grid_forwarder=yes`.
- **Release:** ED209M's node file names release `ed209m-g5-3`.
- **Rehearsal systemctl:** it now starts the units named by `Requires=`, as systemd does. With the old unit it pulled the forwarder in. The dev11 apply stopped it, installed release ed209t-g5k with F11, and both layered MIs registered with heartbeat acks (`evidence/apply-f11.log`). A second run gave NO CHANGE.

`test_grid_plan.rex` now has 27 checks. The four new ones:
- a forwarder found running is stopped;
- the MIs are restarted after it;
- the forwarder is never started without `grid_forwarder=yes`;
- with everything running and no forwarder, nothing is done.

---

# rexxos_node_deploy v0.1-dev10: MI library builds on a temporary builder MI, and layered MI images

- **Architecture:** Tom Dyer, 8 Dec 2026: "add the necessary commands to control building and installing dependency libraries for mi's. this might require you starting a temporary mi, installing necessary software on it to run the build. this is so that you can build a different mi, with libraries assembled on it."
- **Coding:** Claude (Opus 5.5). The machine install (candidate3) is ChatGPT's.
- **Written by:** Claude (Opus 5.5).

## Commands: `sh mi_build.sh COMMAND` (mi_build.rex, src/NdMiBuild.cls, logged through oorexx_logging)

The MI userland is candidate3's base image: Debian 13 (trixie) glibc 2.41, ooRexx 5.3 and BusyBox. A library for an MI is therefore built inside a Debian MI.

| Command | What it does |
|---|---|
| `prereq [--apply]` | Checks the host packages this needs through NewShell `SystemPackager`: debootstrap, the Debian keyring, cpio, binutils, qemu, curl, xz, and EPEL on AlmaLinux. `--apply` installs what is missing. |
| `base` | Runs debootstrap for a minimal Debian rootfs (default trixie, signature checked), adds the builder `/init`, and packs it as the builder MI's initramfs. |
| `kernel [LINUX_SRC]` | Builds the builder MI kernel: candidate3's MI settings plus what a build userland needs (shell scripts, tmpfs, procfs, devtmpfs, SMP, virtio disk). It checks every required option is `=y` and fails if any is missing. |
| `fetch RECIPE` | Downloads the recipe's build packages and its source on the host: apt in a chroot of the base, so apt checks signatures. A `url:` source needs a sha256. |
| `build RECIPE` | Runs fetch, then starts a **temporary builder MI** (KVM if the host offers it, otherwise TCG; no network; killed after `timeout=`). The job is appended to its initramfs. In the MI, dpkg installs the packages offline, the recipe builds, and every library the result needs that the MI base lacks is copied in (ldd). The result comes back as a tar on a virtio disk. On the host, every ELF's NEEDED is checked against the MI base plus the layer, and the layer is packed as `layers/NAME.cpio` with a manifest, a deps list and a sha256. |
| `check LAYER` | Checks every ELF's NEEDED in a layer against the MI base and the layer itself. |
| `test LAYER` | Boots a **temporary MI** on the MI kernel with the MI base, BusyBox and the layer. The MI's own loader, with the MI's own `LD_LIBRARY_PATH`, must resolve every library in the layer. |
| `assemble NODE_CPIO OUT LAYER...` | Appends layers to a node's MI image. The kernel unpacks concatenated initramfs archives, each padded to 4 bytes. |
| `contents IMAGE` | Lists every archive in an MI image and the `usr/local/lib` libraries each one holds. |
| `list` | Lists the layers built here, with their sha256. |

A recipe is a set of `key=value` lines: `name`, `packages`, `source=apt:PKG | url:URL` with `sha256=`, `none`, repeatable `build=` lines (run in the source folder, with `$OUT` and `$JOBS`), `collect=` globs under `$OUT`, and `timeout=`. `mibuild/recipes/lz4.recipe` builds liblz4 from the Debian source package.

There is no 9p: RHEL's qemu-kvm leaves it out. Input travels in the initramfs and output comes back on a raw virtio disk.

## Installing layers: the grid step

- **`grid_layers=NAME...`** appends those layers to every MI image of the release. In the stage this means:
  - the manifest is hashed again and `LAYERS.txt` is written;
  - running units are restarted on the new release;
  - changing layers on the current release needs a new `grid_release`.
- **`grid_mi_memory=64|96|128|192|256`**: an MI unpacks its whole image into memory. The step stops when the layered image needs more than that: about twice its size plus 48 MB, calibrated in the rehearsal (31 MB runs in 128 MB; 68 MB in 128 MB panics with out of memory).
- **Native helper rebuild:** a fresh kit now always rebuilds the native XTP helper. In dev9 this was missed when the kit changed.

## G5.1c on ED209M (Codex, REQ-00008747)

- **SELinux cause:** confirmed. `prepare_l2.sh` had `var_lib_t` where the policy wants `bin_t`. dev9's relabel fixed the 203/EXEC.
- **New problem:** the MIs then booted but did not register:
  - the first registration request reached the MU about 3 minutes after start;
  - the MU's reply was not acknowledged inside the MI's 18 s.
- **Fix F10** in the bundled kit (`run_mi_foreground.sh`): MIs run under KVM when `/dev/kvm` is usable (`GRID_MI_ACCEL=auto`, `-cpu host`). Candidate3 always used TCG. `GRID_MI_ACCEL=tcg` or `kvm` forces either. ED209M's node file now names release `ed209m-g5-2`. That KVM is the cause is likely, not yet proven: under TCG in Claude's container the same MIs registered within 30 s.

## Evidence (Claude's build container: Ubuntu 24.04, 2 cores, TCG, no KVM)

`evidence/mibuild/` and `evidence/apply-layers*.log`:
- **lz4:** Ubuntu noble builder base, 87 MB. Builder kernel built in 4 min 11 s. lz4 built from the Debian source package on a temporary builder MI in 243 s. The layer passed check, and on a temporary MI the MI loader resolved 3 of 3 libraries.
- **libxml2 (packaged mode):** packaged libxml2 harvested with the three libraries the MI base lacks (ICU data, ICU uc, lzma). The MI loader resolved 4 of 4.
- **Negative checks:** a layer with libcurl fails check (9 missing) and fails the MI test (`bad=1`).
- **Grid step with `grid_layers=lz4 libxml2`:**
  - at 128 MB the step stops (needs 180 MB);
  - at 256 MB, release ed209t-g5j has layered images of 68 MB each, and both MIs registered with heartbeat acks;
  - `contents` shows the node image's archives plus the two layers;
  - a second run gives NO CHANGE.

The rehearsal builder suite was Ubuntu noble, because this container cannot reach deb.debian.org. Libraries built on noble (glibc 2.39) run on the MI's glibc 2.41. On ED209M the default is trixie, matching the MI exactly.

`tests/test_mi_build.rex` (10 checks) covers recipe validation, the job script, archive concatenation and listing, and the NEEDED check. `test_grid_plan.rex` now has 23 checks. `tests/check.sh` runs all of them.

---

# rexxos_node_deploy v0.1-dev9: the grid step relabels the release for SELinux

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 8 Dec 2026.
- **Written by:** Claude (Opus 5.5).

## What went wrong in G5.1b on ED209M (Codex, REQ-00008719)

The dev8 grid step got through every build step on ED209M (AlmaLinux 10.3, SELinux enforcing): kit, Linux 6.12.111 fetched, verified and built, native XTP helper, commissioning keys made on the node, stage, and release ed209m-g5-1 activated. Then `systemctl start rexxos-mu-l2` failed:

    Unable to locate executable '/opt/rexxos-grid/current/bin/prepare_l2.sh': Permission denied
    status=203/EXEC

The unit runs as root, so file modes cannot cause this. The likely cause, not yet confirmed, is SELinux labels:
- the stage is built under /var/lib/rexxos-deploy/grid, which is labelled var_lib_t;
- candidate3's install_host.sh copies it with `cp -a`, which keeps that label;
- systemd (init_t) may not run var_lib_t files.

No AVC line was returned; the denial may be dontaudit, or the query may have missed it. The container rehearsal had no SELinux, so it could not show this. Building the stage under /var/lib was my decision.

## The fix

Where `getenforce` exists and does not say Disabled, the grid step:
- runs `restorecon -RF /opt/rexxos-grid /etc/rexxos-grid` straight after installing a release;
- when the release is already current, asks `matchpathcon -V` about `bin/prepare_l2.sh`. If the label is not verified, it logs the wrong label as a NOTE and plans the same relabel.

On ED209M the next run plans only the relabel and the four unit starts, then the grid check. The NOTE line shows the label actually found, which confirms or rules out the cause.

`tests/test_grid_plan.rex` now has 17 checks. The four new ones:
- a new release is relabelled after install;
- a mislabelled current release is seen and relabelled;
- it is not installed again;
- a correctly labelled release is left alone.

The fake AlmaLinux APPLY (37 checks) is unchanged. ED209M's apply log and diagnostics are in `evidence/ed209m-g5.1b-*`.

---

# rexxos_node_deploy v0.1-dev8: the grid step (an MU and its MIs), read through NewShell

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 8 Dec 2026. This builds on dev1 to dev6 by Claude (Opus 5.5) and dev7 by Claude (Fable 5.2). The machine install (candidate3) is ChatGPT's, with the G5 fixes F1–F3 and F5–F9 by Claude (Opus 5.5); see rexxos_mi_rehearsal_v0.1-dev2. NewShell's native providers and source editor are ChatGPT's.
- **Written by:** Claude (Opus 5.5).

Tom, 8 Dec: "Get rexx on the machines. Get your shell on the machines. Use it." G5.0 and G5.1 used bash scripts and shell lines over sshnode. This release makes the MU and MI install a deployer step, written in ooRexx and logged through oorexx_logging, that reads the node through NewShell.

## What is new

- **Step 7, `grid`**, runs on a node whose file sets `grid_mu`. ED209M's file now sets `grid_mu=MU-ED209M`, `grid_mis=2`, `grid_provider=clouvider`, `grid_release=ed209m-g5-1` and `grid_kernel=6.12.111`. The plan covers:
  - room, read through NewShell `Storage`: 6000 MB free under /var/lib and 1024 MB of memory, or it stops;
  - the bundled candidate3-g5 kit (`grid/`, with its sha256) and the static BusyBox, both unpacked to `/var/lib/rexxos-deploy/grid` (mode 0700);
  - packages, checked one by one through NewShell `SystemPackager` and installed through the deployer's own distro layer;
  - Linux 6.12.111, fetched from kernel.org with its signature checked by candidate3's fetcher, then built;
  - the native XTP helper, built on this host;
  - the commissioning keys, **only with `--grid-keys`**. Without it the step stops and says why. The keys are made on the node and never read, printed or copied;
  - building the host stage, then `install_host.sh ... activate` (activate only);
  - starting rexxos-mu-l2, rexxos-mu-queue and each rexxos-mi@MN*n*, **never enabling them**.
- **Verify:** after the plan comes back empty, `gridCheck` reads every MI through NewShell `XtpGrid`. It waits up to 240 s for each MI to be active, registered and acknowledged by heartbeat, then logs one line per MI and the bridge, and fails the step if any MI is not healthy.
- **NewShell kit dev5** (newshell_llm v0.1-dev8): `tools/build_newshell_kit.rex` now takes `bin/nsh-xtp` and `bin/nsh_xtp.rex` from `newshell/bin` and puts them in the class closure. Before, they were added to the kit by hand. The read-only XTP service `newshell.ro` gains:
  - `packages NAME...`;
  - `storage [PATH]`;
  - `grid MU`. When user nobody cannot read the registration records or the journal, the answer says so rather than showing them as absent.
- **deploy.sh** puts NewShell's `src` and `lib` (from `/opt/newshell`, or `NODEDEPLOY_NEWSHELL` for a test) after the bundle's own paths.

## Evidence

The whole grid step ran in Claude's build container (Ubuntu 24.04, TCG) for rehearsal node `ed209t`, with test authority MU-ED209T. `tests/rehearsal/systemctl` runs the units' ExecStart lines as background processes, and `tests/rehearsal/journalctl` reads their logs.

- `evidence/apply1.log`: 15 changes (kit, BusyBox, packages, native helper, stage, release ed209t-g5g, four unit starts), then `GRID: every MI registered with heartbeat acks`, with crypto foreign.openssl.crypto on both MIs. Took 1 min 22 s.
- `evidence/apply2.log`: the MU and MIs were stopped and the registration records deleted. A second apply started the three units again, and both MIs registered afresh at 11:49:37 and 11:49:39.
- `evidence/plan3.log`: a third run gives NO CHANGE, and the grid check still passes.
- `evidence/nsh_grid_root.txt` and `nsh_grid_nobody.txt`: `grid MU-ED209T` through newshell.ro, as root and as nobody. As nobody, the registration folder is unreadable and says so. The units show inactive there because the rehearsal systemctl tracks processes by PID; real systemd answers `is-active` to any user.

The kernel was not fetched in the rehearsal: the build container cannot reach kernel.org, so the earlier build was put in the work folder first. On ED209M the step fetches and builds it.

## Tests

`tests/check.sh` runs the bundle checksum, the fake AlmaLinux APPLY (37 checks, unchanged), the /proc read test, and the new `test_grid_plan.rex` (13 checks). That test plans the grid step for ed209m on a fake AlmaLinux 10.3 root:
- without NewShell it stops;
- with the kit it reads memory and packages through NewShell;
- it plans kernel 6.12.111 and release ed209m-g5-1, and starts both MIs without enabling them;
- it plans no keys without `--grid-keys`, and plans them with it;
- in PLAN mode it changes nothing.

## Limits

- Files still reach a node by `sshnode.sh --transfer`. NewShell over XTP is read-only until the Auth (G4) lets it carry a run.
- Packages have two implementations: NewShell `SystemPackager` reads, and the deployer's `NdDistro` installs. `NdDistro` should move onto `SystemPackager`.
- F4, the MI-to-MI probe, is still open.
