# rexxos_node_orders v0.1-dev2

Architecture: Tom Dyer. Coding and text: Claude (Opus 5.6), 24 December 2026.

Whole node orders as checked files. The agent that runs one types plain words: no quotes, pipes or redirections. dev1 (orders G10.b and P9.b) passed on both nodes on 24 December 2026.

Run on the node, one command at a time:

    git -C /root/alchemy fetch -q origin
    git -C /root/alchemy archive -o /root/orders2.tar origin/main packages/rexxos_node_orders_v0.1-dev2
    tar -xf /root/orders2.tar -C /root
    sh /root/packages/rexxos_node_orders_v0.1-dev2/run.sh ORDER

- `P11_A` (ed209f, london1): installs and starts the grid, release ed209f-g11-1: a lone MU with one MI, without KVM. Before: the live site is up, QEMU can run without KVM, and nothing uses the old `/etc/grid`, which the deployer renames and keeps. The build has the lowest priority. After: the live site, its ooRexx and its library path are as before. If the install or a check fails, it stops the grid's own three units and nothing else.
- `G11_A` (ed209m, newyork1): **only after Tom's sign-in test.** Release ed209m-g11-1: Cornerman dev36, grid kit G11, second opinions LIVE. It rolls back by itself when the deploy or checks 1 to 6 fail after the switch.

`run.sh` checks the sha256 of the deployer bundle, refuses the wrong node, and ends with one line, `RUN RESULT ...`.

Test: `ALCHEMY_REPO_ROOT=... sh tests/check.sh`: 42 checks on stand-in nodes, with failures at each stage. It is not a test on a real node.
