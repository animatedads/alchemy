# rexxos_umi_starter v0.1-dev3: µMIs that run outside the MI that controls them

- **Architecture:** Tom Dyer (24 Dec 2026: "it will need to be kick started. umi run outside the mi that controls the run for them"; messages between a µMI and its MI through the memory slot of the spec).
- **Coding:** Claude (Opus 5.6), grid chat.
- **Used unchanged:** the ooRexx guest (ChatGPT), QEMU cut and µMI BIOS (Muse), Queue Fabric (ChatGPT), `CornermanWire.cls` (Claude (Opus 5.6), Cornerman chat), `UmiNativeHost` and the message slot (rexxos_grid_emulator v0.1-dev68, grid chat). What a run needs, and the zone rule: Claude (Opus 5.6), lane cornerman-bench.
- **Written by:** Claude (Opus 5.6), 24 and 25 Dec 2026.

## New in dev3: a run may go to another node's starter

    MI  -->  starter on its own MU  -->  starter on another MU  -->  µMI
    MI  <--  messages, answer       <--  messages, answer       <--

- **`PEER name=ed209a-umi zones=UKEU me=MU-ED209M listen=IP:PORT to=IP:PORT key=FILE`** in the starter's file names another node's starter and the zones it serves. The other node lists this one as a `CALLER`, with limits of its own.
- **`relay=1`** on a `CALLER` line lets that caller's runs be passed on. The default is 0, also for a peer, so a run is passed on once at most and never in a circle.
- **When:** the zone is not served here, or there is no room here within two seconds and a peer serves the zone.
- **The MI does not change.** Messages, files, heap and stop go the same way. A run that had an answer from its MI is not begun again at another peer.
- **The link between two nodes** is the same as between an MI and its starter: Queue Fabric over TCP, encrypted (ChaCha20, HMAC-SHA-512), a key for each link. Only the other node's address may connect.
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
| 20 messages from there | 2.1 s |

A program goes over the link once; the starter keeps the last 16 of each caller.

## Not yet

- No node runs it. rexxos_node_deploy v0.1-dev48 can place it on the management unit of the MI that asks.
- KVM: not tested with the present guest.
- Two starters: tested as two programs on one computer, not between two computers.
- One key for each link, in a file. A key is Tom's to make and place.

## Tests

`run_tests.sh` with `REPO_ROOT` set to a clone of the estate: `tests/unit_starter.rex` (one process, real guest, and turns with a stand-in) and `tests/unit_fabric.rex` (the starter as a program of its own, killed and started again), `tests/unit_relay.rex` (an MI and two starters, three programs), then the kit: made twice, the same bytes, unpacked, and its check.
