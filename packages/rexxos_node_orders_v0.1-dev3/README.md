# rexxos_node_orders v0.1-dev3

Architecture: Tom Dyer. Coding and text: Claude (Opus 5.6), 24 December 2026.

Whole node orders as checked files. The agent that runs one types plain words: no quotes, pipes or redirections.

Run on the node, one command at a time:

    git -C /root/alchemy fetch -q origin
    git -C /root/alchemy archive -o /root/orders3.tar origin/main packages/rexxos_node_orders_v0.1-dev3
    tar -xf /root/orders3.tar -C /root
    sh /root/packages/rexxos_node_orders_v0.1-dev3/run.sh ORDER

- `P11_B` (london1): the grid, release ed209f-g11-1 (deployer dev45), one plain MI. P11.a stopped, with nothing changed, because an RTO2 smoke release of October 2026 was there. P11_B expects it, makes sure that nothing of it runs or is enabled, and puts it back if the install or a check fails.
- `P12_R` (london1): only reads what the mail release has to know: interface, ports, how certificates are renewed, DNS names, and whether port 25 is open outwards.
- `P12_A` (london1): the mail server in the MI, release ed209f-m12-1 (deployer dev46). It stops without Tom's six files in `/etc/mail/secrets`. No port is opened to the outside. It rolls back to the plain MI by itself.
- `G12_A` (newyork1): **only after Tom's sign-in test.** Release ed209m-g12-1: Cornerman dev36, second opinions LIVE, QEMU not root. It rolls back by itself.

`run.sh` checks the sha256 of the deployer bundle, refuses the wrong node, and ends with one line, `RUN RESULT ...`.

Test: `ALCHEMY_REPO_ROOT=... sh tests/check.sh`, on stand-in nodes with a failure at each stage. It is not a test on a real node.
