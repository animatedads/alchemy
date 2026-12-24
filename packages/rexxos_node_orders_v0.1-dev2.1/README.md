# rexxos_node_orders v0.1-dev2.1

Architecture: Tom Dyer. Coding and text: Claude (Opus 5.6), 24 December 2026.

One order: `P11_B`, for ed209f (london1). It installs and starts the grid, release ed209f-g11-1 of deployer dev45: a lone MU with one plain MI, without KVM.

Order P11.a (dev2) stopped with nothing changed, because an RTO2 smoke release of October 2026 (`ed209f-rto2-smoke-20261022`) was there and the order expected none. P11_B expects it. It makes sure that nothing of it runs or is enabled and that no other program uses `/etc/grid`. If the install or a check fails, it stops the grid's own three units and puts the old release back.

    git -C /root/alchemy fetch -q origin
    git -C /root/alchemy archive -o /root/orders2.tar origin/main packages/rexxos_node_orders_v0.1-dev2.1
    tar -xf /root/orders2.tar -C /root
    sh /root/packages/rexxos_node_orders_v0.1-dev2.1/run.sh P11_B

Test: `ALCHEMY_REPO_ROOT=... sh tests/check.sh`, on stand-in nodes. It is not a test on a real node.
