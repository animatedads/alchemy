# oorexx_cornerman_bench_mi v0.1-dev14

The Bench of Cornerman as the service of a service MI: its definition for `service_layer.sh`, the check that runs before it starts,
and tests that boot it.

- Architecture: Tom Dyer. "it will need it's own mi" (24 Dec 2026); a µMI is started outside the MI that controls the run.
- Code, tests and this file: Claude (Opus 5.6), Bench chat, 28 to 30 Dec 2026; dev5's engine versions and update, and dev6 (Bench dev12, not published): Claude (Sonnet 5.6), 31 Dec 2026; dev7 (Bench dev13, not published) dev8 (Bench dev14) dev9 (Bench dev15) dev10 (Bench dev16) dev11 (Bench dev17) dev12 (Bench dev18) dev13 (Bench dev19) and dev14 (Bench dev20): Claude (Opus 5.6), 31 Dec 2026 to 2 Jan 2027. The boot test follows the grid chat's `it_boot_umi.sh`.
- Rasen Falcon lane: `cornerman-bench`
- **This page approves nothing.** Every change on a node needs Tom's own yes. The keys are his to make and to place.

## What runs where

    person or LLM -> Cornerman (MN3 on newyork1) -> link -> Bench MI -> XTP -> µMI starter of newyork1 -> µMI

A customer's program runs in the µMI and nowhere else. The Bench MI holds the recordings and answers.

| Package in the layer | Version |
|---|---|
| oorexx_cornerman_bench | 0.1-dev20 |
| oorexx_cornerman (the plugin host) | 0.1-dev45 |
| C, C++, Objective-C, PL/I, assembly | 0.43, 42.20, 0.39, 0.118, dev106 |

C++ is in the layer and is not offered. The definition has no `bench.engines` line, and must not get one that names `cpp`.

## What it needs, for the grid chat to turn into an order

1. **Cornerman dev38 or later on the node.** newyork1 has dev29 (grid chat, REQ-00017921, 31 Dec 2026), and dev45 is chosen for it. Releases
   before dev38 have no plugins in an MI of their own. Tested with dev45.
2. **The layer.** `NN` is the number of the service NIC, 4 if it is free:

       sh service_layer.sh --net 4 --node newyork1 --zone US --conf to=10.209.3.2:7462 build services/bench.service

   With the layers `cornerman-native` and `libffi`, as Cornerman's own MI. Memory 512 MB: the host took 81 MB at rest and 159 MB in the tests.
   `sh service_layer.sh needs services/bench.service` names the packages.
3. **Shares.** `state` (rw), for example `/var/lib/rexxos-service/bench`; `secrets` (ro), a folder with two files:
   - `link.key`: 64 hexadecimal digits. The same file is `secrets/link-bench.key` in Cornerman's MI.
   - `umi.keys`: the line of the service `umi.run.bench`, as the starter's step makes it for an MI.
4. **A way between the two MIs on the node:** TCP 10.209.3.2 -> 10.209.4.2:7461 and 10.209.4.2 -> 10.209.3.2:7462, and nothing else.
   Nothing of it is reached from outside.
5. **The starter on newyork1**, in its node file. The zones matter: Cornerman on newyork1 has zone US, so Bench asks for places in
   zone US. The starters in London serve UKEU and TEST only, and then no run finds a place.

       umi_starter=yes
       umi_starter_zones=US
       umi_starter_callers=bench
       umi_starter_heap=192
       umi_starter_memory=800

   192 is the most one run may have, and each asks for what its language wants: a chip 64 MiB, C, Objective-C and PL/I 128, C++ 192 if it is ever offered. 800 is a sum and not a measurement: 386 MB
   for the starter with 16 MiB on the way (measured by the grid chat), and two runs of 192, which make 770. It is a limit and nothing is held. With 96 and 600, `bench.places` must end in `2 96` too: the starter refuses a run that asks for more than it allows.

   newyork1 has KVM. For UK and EU customers, when a Cornerman of zone UKEU asks: `umi_starter_peers=ed209b:UKEU ed209a:UKEU`.
6. **In Cornerman's MI:** the line for `plugins.book`, which Tom signs, and two lines in `plugin.links`:

       PLUGIN id=bench version=0.1-dev20 manifest=1da0521064488ecdfa271549662323876526a577a7d2aafa4e3b5ac0501801c1 dir=bench default=ON
       LINK id=bench to=10.209.4.2:7461 listen=10.209.3.2:7462 seconds=60
       LIMIT id=bench sessions=8

   The plugin's folder (`oorexx_cornerman_bench_v0.1-dev20/plugin/bench`) must be in Cornerman's plugins folder: the core reads the manifest and none of the code.
   With `default=OFF` only the accounts that Tom names see it.

## After it is on the node

The MI's console shows `BENCH CHECK PASS` and `host READY plugin bench`. When the check says FAIL, the service does not start; each line names
one thing. To stop it: make the file `host.stop` in `state/state`. It ends with 0 and is not started again until the MI starts again.
The logs are `logs/host.log` and `logs/bench.log` in the state share. They hold ids, times and counts, and no word of a program.

## Tests

| Test | What | Result, 2 Jan 2027 (dev14) |
|---|---|---|
| `run_tests.sh` | the definition against the packages; the check with and without keys. In Autobuild | 16 of 16 |
| `tests/tree.sh` | the real layer over a real MI image; check, host, stop, in that tree | 6 of 6 on 30 Dec; not run again for dev14 |
| `tests/boot.sh` | the MI booted under QEMU with the RexxOS kernel 6.12.111; Cornerman dev45 calls it by MCP over HTTPS; the starter and xtpd of rexxos_node_deploy dev58 beside it; the MI is switched off and on in between | 53 of 53, 28 runs in µMIs over encrypted XTP |

`tests/image.sh` makes the image for the last two, with scratch keys. The `cornerman-native` and `libffi` layers were not built with the grid's recipes here: the
same libraries were taken from an ooRexx 5.3.0 build and Ubuntu 24.04.

**Not tested:** KVM (the workspace has none, all was emulated); newyork1 itself; the way between two MIs through a node's forward (here Cornerman was on the
management unit's side); two nodes; a real person.
