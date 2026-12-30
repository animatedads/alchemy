# rexxos_umi_starter v0.1-dev7: µMIs that run outside the MI that controls them

- **Architecture:** Tom Dyer (24 Dec 2026: "it will need to be kick started. umi run outside the mi that controls the run for them"; messages between a µMI and its MI through the memory slot of the spec).
- **Coding:** Claude (Opus 5.6), grid chat.
- **Used unchanged:** the ooRexx guest (ChatGPT), QEMU cut and µMI BIOS (Muse), Queue Fabric (ChatGPT), `CornermanWire.cls` (Claude (Opus 5.6), Cornerman chat), `UmiNativeHost` and the message slot (rexxos_grid_emulator v0.1-dev70, grid chat). What a run needs, and the zone rule: Claude (Opus 5.6), lane cornerman-bench.
- **Written by:** Claude (Opus 5.6), 24 to 30 Dec 2026.

## New in dev7: bigger transfers, up and down

Tom Dyer, 30 Dec 2026: "Need bigger grid transfer for up and down paths."

- **A run** may bring 14 MiB of program, arguments and input files together, and take 14 MiB back. Until dev6 a program had at most 1 MiB. The Bench's C++ interpreter has 1.45 MB.
- **A message** of a running µMI, and its answer, may have 32 MiB each. Until dev6: 1 MiB up, 8 MiB down.
- **On XTP a record travels as it is.** Until dev6 Queue Fabric's envelope wrote every byte as 16. The envelope, its receipt and its repetition are unchanged; it now says how long the record beside it is. Both ends need dev7: an end that greets as dev6 is answered the old way, but a dev6 starter refuses a dev7 one that calls it.
- **`carry=`** on the STARTER line, 16 to 32 MiB: the longest message this place passes on. A longer one is an error for the job, by name, and the run goes on. The starter grows to about 390 MB with 16 MiB on the way and to 480 MB with 32.

Measured, an MI and two nodes on one computer with two processors, no KVM, every hop XTP:

| | dev6 | dev7 |
|---|---|---|
| an answer of 3 MB from the other node | 2.8 s | 1.0 s |
| an answer of 13 MB | refused | 3 s |
| 5 MiB there and 5 MiB back | refused | 2 s |
| a message answered with 32 MiB (`carry=32`) | refused | 10.5 s |

The TCP form of a link, which only tests use, still writes every byte as 16.

## New in dev6: an MI that uses XTP loads no TCP

The TCP link class (`CornermanWire.cls`) is loaded only for a `PLACE` or `LINK` line in the TCP form. Found with a booted MI, which has no `socket.cls` and does not need one.

## New in dev5: the MI's hop is XTP too

    MI --XTP level 2, the MI's own wire--> xtpd --hook--> starter --> xtpd ==XTP==> xtpd --hook--> starter

- **No TCP is left** between an MI and a run, on any hop. The starter needs no IP network at all.
- **In the MI,** `UmiXtpMi.cls` opens an XTP session at level 2 on the MI's service NIC, which ends at one interface of its management unit. No IP address and no port are part of it. One line of its places file:

      PLACE name=ed209m-umi zones=TEST,UKEU me=MI-BENCH xtp=umi.run.mi-bench mac=02:52:53:01:00:03 nic=eth1 key=/etc/bench/umi.keys

  `mac` is the management unit's end of the wire. `key` is a file in the form of xtpd's service.keys, with the one line of `umi.run.mi-bench`.
- **On the management unit,** xtpd (v0.1-dev4 or later) listens on that interface for that service alone, and the starter's file says `LINK caller=MI-BENCH xtp=mi-bench`.
- **Not on the grid's bridge.** A second XTP listener there makes the grid's own sessions fail (measured: 0 of 20).
- `UmiXtpd.cls` holds what asks xtpd. An MI does not load it, and loads the XTP classes only when a PLACE line has `xtp=`.
- The TCP form of `PLACE` and `LINK` (dev1) still works, for tests without root. The deployer writes it no more.

## New in dev4: node to node over XTP, not TCP

Tom Dyer, 25 Dec 2026: "Why do we need a TCP, we can use Xtp". dev3 had a TCP link with a port and a key file of its own between two nodes. That was my choice, for no better reason than that the code was there, and it is gone.

    starter --unix socket--> xtpd ==XTP session==> xtpd --hook--> starter

- **xtpd has the carrier, the route, the key and the firewall**, as for every other service of a node. The starter has none of them.
- **The asking node** asks its own xtpd: `OPEN umi.run.ed209m ed209a`, and gets a connected descriptor.
- **The other node** has the service registered in xtpd. For a session, xtpd runs `bin/umi-xtp-hook.rex`, which hands the descriptor to the starter and ends. No program stays between them.
- **A service for each asking node** (`umi.run.ed209m`), each with its own service key, so the key shows which node asks. xtpd checks the peer's address as well and requires encryption.
- **One session carries both directions** and stays open. When it ends, the asking node opens another with its next record; a record sent twice for that reason is taken once.
- **When the other node dies without a word:** a record that has no receipt after 10 seconds goes again on a new session. An xtpd that was killed and started again cost one run 11 seconds here.
- **Queue Fabric stays:** its channels, envelopes and receipts. A record takes about a quarter of the bytes it took over the TCP link, because XTP encrypts and nothing has to be put into hex for that.
- **In the starter's file:** `XTP door=SOCKET [xtpd=SOCKET]`, `PEER ... xtp=NODE/SERVICE` where runs are passed on, and `LINK caller=MU-ED209M xtp=ed209m` where they arrive. The old form of `PEER` is refused.
- **Still TCP in dev4:** the hop from an MI to the starter on its own management unit. dev5 ends that.

## New in dev3: a run may go to another node's starter

    MI  -->  starter on its own MU  -->  starter on another MU  -->  µMI
    MI  <--  messages, answer       <--  messages, answer       <--

- **`PEER name=ed209a-umi zones=UKEU me=MU-ED209M xtp=ed209a/umi.run.ed209m`** in the starter's file names another node's starter and the zones it serves. The other node lists this one as a `CALLER`, with limits of its own.
- **`relay=1`** on a `CALLER` line lets that caller's runs be passed on. The default is 0, also for a peer, so a run is passed on once at most and never in a circle.
- **When:** the zone is not served here, or there is no room here within two seconds and a peer serves the zone.
- **The MI does not change.** Messages, files, heap and stop go the same way. A run that had an answer from its MI is not begun again at another peer.
- **Residency:** the program, the arguments and the answer pass through the first management unit. A zone says where a run is computed, not where its data has been. A UK or EU customer whose data may not leave the UK and EU needs the MI there too.

## New in dev2: the starter as a kit for a management unit

- `kit/make_kit.sh PACKAGES OUT.tar.gz` puts the starter and all it needs into one folder of 6 MB. The same inputs give the same bytes, and `MANIFEST.sha256` names every file. The node's own ooRexx runs it.
- `umi-starter check` starts four µMIs one after the other and says whether this computer can run them, with or without KVM, and how fast. It opens no port, needs no key, and removes its own folder.
- `umi-starter run CONFIG FOLDER` is the resident program. rexxos_node_deploy installs it, with its unit and its link.

## What it is

A program on a management unit. An MI sends it one run: program, arguments, files, heap, time. It starts one fresh µMI, sends back one answer, and the µMI is gone. While the job runs it can ask its MI, and only its MI, through the message slot.

    MI  --Queue Fabric-->  umi-starter on the MU  --memory banks-->  µMI
    MI  <--messages, answer--                     <--messages, answer--

## The MI's side

    places=umiPlacesFrom(text)                          /* examples/places.conf */
    h=.UmiRemoteHost~new("bench1", places, "UKEU"); h~start
    h~provide(.UmiProvision~new~heap(64))
    r=h~run(h~load(source), "work", "J1.P1", 1, 1, args, 60000, "", handler)

`UmiRemoteHost` has the methods of `UmiHost` and `UmiNativeHost` that a job uses, so a program that had its µMIs beside it does not change. The Bench runs on it as it is (`tests/bench.sh`: C and C++, 25 answers, each the same as in one process). `handler` is optional: `umiOps` names what the MI offers, `umiService(op, data)` does it.

## Who decides

| The MI | The starter |
|---|---|
| what runs, in what order, when it is stopped | whether this caller may, and in this zone |
| which operations its µMI may ask for | when there is room: one µMI for each processor, or `most` |
| whether a lost run is tried again | how much heap and time a caller may have |

- **Zones** are checked twice: the MI sends a run only to a place that serves its zone, and the place refuses a run of any other.
- **Who is asking** follows from the link, each with its own key, never from the record.
- **A caller cannot name** a file, a command or a guest. A library is one of the starter's own, by name and SHA-256.
- **Turns** go to the caller with the fewest runs in work, so a hundred runs of one do not hold up one of another.
- **Memory:** the parent's rule of dev66 holds. A run waits until the computer has what the guest may write.

## When something goes wrong

- A place that does not answer, or answers wrongly, is left alone for 30 seconds and the run goes to the next place.
- A run whose µMI has already had an answer from its MI is **not** begun again elsewhere: it is LOST, and the MI decides.
- A starter that was killed and started again says so within about 5 seconds; one that is gone is noticed after 20, and a new run to it fails at once.
- What a killed starter left running is ended when it starts again in the same folder, or by itself 30 seconds after the run's time. A run with messages has an hour more, because the time its MI takes is not its own.

## Measured here (two processors, no KVM, two processes on one computer)

| | |
|---|---|
| a run, program already there | 0.26 s |
| first run with a 300 KB program | 0.6 s |
| an answer of 1 MiB / 3.5 MB | 1.3 s / 3.5 s |
| 20 small messages and one of 200 KB | 1.8 s |
| a run at the other starter, program already there | 0.3 s |
| 20 messages from there | 1.3 s |
| an answer of 3 MB from there | 2.8 s |

A program goes over the link once; the starter keeps the last 16 of each caller.

## Not yet

- No node runs it. rexxos_node_deploy v0.1-dev51 can place it on the management unit of the MI that asks.
- KVM: not tested with the present guest.
- Two starters with two xtpd: tested on one computer over level 2, raw IP protocol 36 and UDP, not between two computers.
- Keys are Tom's to make and place: the service key in xtpd's file for two nodes, a key file for the hop from an MI.

## Tests

`run_tests.sh` with `REPO_ROOT` set to a clone of the estate: `tests/unit_starter.rex` (one process, real guest, and turns with a stand-in) and `tests/unit_fabric.rex` (the starter as a program of its own, killed and started again), `tests/unit_relay.rex` (an MI and two starters, xtpd being a stand-in), `tests/xtp_nodes.sh` (the real xtpd on both sides; Autobuild runs it over UDP, `raw36` needs root: `evidence/`), then the kit: made twice, the same bytes, unpacked, and its check.
