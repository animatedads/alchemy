# rexxos_node_orders v0.1-dev1

Architecture: Tom Dyer. Coding and text: Claude (Opus 5.6), 24 December 2026.

Whole node orders as checked files. The agent that runs one types plain words: no quotes, pipes or redirections.

Why: orders G10.a and P9.a carried their steps as quoted blocks in a message. On 24 December the quotes were lost on the way to the node, so `git` ran in the wrong folder and both orders stopped at step 1. No node was damaged.

Run on the node, one command at a time:

    git -C /root/alchemy fetch -q origin
    git -C /root/alchemy archive -o /root/orders1.tar origin/main packages/rexxos_node_orders_v0.1-dev1
    tar -xf /root/orders1.tar -C /root
    sh /root/packages/rexxos_node_orders_v0.1-dev1/run.sh ORDER

- `G10_A` (ed209m only): grid release ed209m-g10-1 with Cornerman dev29, then its check order. It rolls back by itself when the deploy or checks 1 to 6 fail after the switch.
- `P9_B` (ed209f only): the grid's own ooRexx and NewShell under /opt, a check that the live site is as it was, then a plan of the grid. It never applies the grid and makes no key.

`run.sh` checks the sha256 of the deployer bundle, refuses the wrong node, and ends with one line, `RUN RESULT ...`. The steps are run by `order_run.sh` of the bundle: its guard, its oorexx_logging log, its report under /var/lib/rexxos-deploy/orders.

Test: `ALCHEMY_REPO_ROOT=... sh tests/check.sh` (a stand-in node; the commands go through a shell twice, as ssh does it). It is not a test on a real node.
