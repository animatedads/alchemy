# rexxos_node_orders v0.1-dev12

Architecture: Tom Dyer. Coding and text: Claude (Opus 5.6), 24 December to 1 January 2026.

Whole node orders as checked files. The agent that runs one types plain words: no quotes, pipes or redirections.

Run on the node, one command at a time:

    git -C /root/alchemy fetch -q origin
    git -C /root/alchemy archive -o /root/orders12.tar origin/main packages/rexxos_node_orders_v0.1-dev12
    tar -xf /root/orders12.tar -C /root
    sh /root/packages/rexxos_node_orders_v0.1-dev12/run.sh ORDER

- `U1` (newyork1; ed209a or ed209b only with Tom's yes for that node): can this node run µMIs, with KVM, and how fast? It unpacks the starter kit of deployer dev48, starts four µMIs one after the other as a user of their own with no network and 430 MB at most, and takes everything away again.
- **dev12: G13_A installs ed209m-g13-2.** On 1 Jan 2027 it installed g13-1 and rolled it back for a fault in its own step 4. It now also runs on a node where the three users of the QEMUs exist.
- **dev11: P12_A installs ed209f-m13-1 on kit G13** (deployer dev60). Nothing else changed.
- **dev10: G13_A in place of G12_A.** The other orders are the same as in dev9.
- **dev9: I1 installs deployer dev58,** with the µMI starter for bigger transfers (Tom Dyer, 30 Dec 2026). Only the bundle and its SHA-256 differ from dev8, here and in `keys/keys.sh`; the other orders are the same.
- **dev8: the check gives its output to the journal.** Up to dev7 it handed a file to the service manager. SELinux on ed209a and ed209b refused that, and no µMI was ever started there. The nodes and KVM were not at fault.
- **On Tom's PC the packages come from a fresh clone over SSH in a folder of its own.** Never `git fetch` in the checkout of Autobuild.
- `u1/umi-check.tar.gz`: order U1 as one file, for a node without git (ed209a) or without an ooRexx in `/opt/rexxos`. Copied to the node with sshnode.sh, unpacked, run with sudo; it removes itself. `u1/make.sh` makes it from the published bundle of deployer dev48.
- `x1/look.sh` (ed209a, ed209b, ed209f): order X1, only reads: is xtpd there, and joined? It prints addresses as x.x.x.x and does not open the key file. One file, copied with sshnode.sh and run with sudo.
- `keys/keys.sh NODE...`: **for Tom, by hand, on his PC; no agent runs it.** Makes the key `umi.run.ed209m` once, in `~/umikey`, and puts the same key on ed209m and ed209b (ed209a when he has approved it). A node that has keys keeps them; the line is added. No key is printed.
- `i1/install.sh NODE BUNDLE` (ed209b only): order I1, xtpd and the µMI starter from deployer dev58, in two steps, each planned first. It changes nothing unless bundle, KVM, key, memory and disk are right; it touches no firewall, key, grid part or MI; when it fails it stops the units that it started. One flaw of dev53 is passed by here: its `INSTALL_UMI.md` plans both steps together, and on an empty node that plan stops.
- `P11_C` (london1): the grid, release ed209f-g13-1 (deployer dev55), one plain MI. P11.b stopped on 29 Dec 2026, because the grid kit refused a grid of one MI; the site stayed up. P11_C is the same order with that mended. It makes sure that nothing of the old smoke release runs, and puts it back if the install or a check fails.
- `P12_R` (london1): only reads what the mail release has to know: interface, ports, how certificates are renewed, DNS names, and whether port 25 is open outwards.
- `P12_A` (london1): the mail server in the MI, release ed209f-m13-1 (deployer dev61). It stops without Tom's six files in `/etc/mail/secrets`. No port is opened to the outside. It rolls back to the plain MI by itself.
- `G13_A` (newyork1): **only after Tom's yes.** Release ed209m-g13-2 (deployer dev61): Cornerman dev45 in place of dev29, QEMU not root, the test mailer as before, no second opinions. Cornerman is off the air for 1 to 3 minutes. It rolls back by itself; dev29 was started here on a state that dev45 had used. It takes the place of G12_A, which was never run.

`run.sh` checks the sha256 of the deployer bundle, refuses the wrong node, and ends with one line, `RUN RESULT ...`.

Tests: `ALCHEMY_REPO_ROOT=... sh tests/check.sh` and `tests/check_i1.sh`, on stand-in nodes with a failure at each stage. It is not a test on a real node.
