# rexxos_netrexx_mi v0.1-dev4: a RexxOS MI in NetRexx

A RexxOS machine instance (MI) written in NetRexx. It runs as its own OS process in the RexxOS grid emulator, beside ooRexx MIs and the cREXX MI. It hosts plain step parts of a split job and mirrors each step to a backup MI with RTO2 replay images. When the live fails, it takes over as backup, and every block is still counted exactly once.

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5). This covers every file in `src/` except `CustomerFile.nrx`, plus `native/`, `tests/` and `build.sh`.
- **The job, `src/CustomerFile.nrx`:** Marc Remes, unchanged (SHA-256 `74866b35…bbc5f`).
- **Queue Fabric in NetRexx:** `netrexx_queue_fabric` v0.1-dev4 (Claude), which this package builds from `packages/`.
- **The ooRexx MI it matches, RTO2 core dev4–dev6, and ClusterPart:** Claude. RTO2 core dev3 and Queue Fabric are by ChatGPT.
- **NetRexx:** RexxLA.
- **Written by:** Claude (Opus 5.5), 18 Dec 2026.

## What changed in dev4

The test runner's exit trap now kills only this run's processes (REQ-00012937, from the grid chat). dev3's trap also ran
`pkill -9 -f "$EMU/bin/mi-process.rex"`, which matches every ooRexx MI of that grid emulator version on the machine.
It now exports `GRID_WORK=$W` and kills a process only when GRID_WORK in its environment, or its command line, holds
this run's work folder, as the grid emulator's own runner does (dev56). Nothing else changed.

## What changed in dev3

- **A carrier per MI.** From grid emulator dev58, each MI line names its own carrier and the MUs forward between them
  (Tom Dyer's design). The scenarios now run on dev59 with `MI MI4 MU-SJC runner=netrexx carrier=tcp`: the NetRexx MI on
  TCP, the ooRexx MIs on XTP, and every DELTA, ACK and COMMIT between them crossing carriers through the MUs.
  `GRID_QF_CARRIER` is no longer set. The MI itself did not change.
- **Three Rexxes in one grid.** Step 7, `three_rexxes.scn`, runs one job through all three:
  - MI3, ooRexx on TCP, is the live; it is killed at step 5.
  - MI4, the cREXX MI (rexxos_crexx_mi v0.1-dev3, on XTP), is promoted at epoch 2 and picks MI1 as its new backup.
  - MI1, the NetRexx MI on TCP, is promoted at epoch 3 when the cREXX live is killed at step 15, pairs with an ooRexx
    backup on XTP, and finishes.
  - At step 25 the cREXX MI comes back through its runner as incarnation 2, empty.

  It must give "J1.P1 steps 1-40 each committed once, run by MI3 MI4 MI1" and a result equal to the undisturbed run.
  It is grid emulator dev59's `rexxes_carriers.scn` (grid chat) with the NetRexx MI in MI1's place: MI1 is the backup
  the cREXX MI picks, so the NetRexx MI is the one promoted. Step 7 builds the cREXX MI from `packages/` with its own
  build.sh, the grid emulator's XTP core and the cREXX develop snapshot.

## What changed in dev2

dev1 failed on Autobuild at the standby scenarios: MI4 never started. Its runner named java as `readlink -f` of the java on PATH. On the build host, `/usr/bin/java` goes through an alternatives dispatcher (`alts`) that picks its program by the name it is called as. Resolved, the path was the dispatcher, which answered "Invalid option on command-line".

`build.sh` now takes the real binary from the JVM's own `java.home`, which also lies outside `/usr/bin`, the folder noshell hides. It fails the build if that binary does not run `-version`; dev1 logged the error and carried on. Nothing else changed: steps 1–4 (build, job, RTO2 wire and refusals) passed on the host in dev1.

## What it is

`MiNetRexx` is a port of the cREXX MI (`rexxos_crexx_mi`, `mi.crexx`), which is itself matched rule for rule to the ooRexx MI process: `bin/mi-process.rex`, `GridProxy` and `MiEmulator` of `rexxos_grid_emulator`. It handles:

- **Messages in:** HOST, BASELINE and DELTA in, answered with ACK and BASELINE_ACK; also COMMIT and FAILED.
- **As the live:** steps, the ACK leading to commit, then COMMIT to the backup and OUT to the job; an image is resent after 3 s.
- **The failure detector:** quorum, stand-down of a deposed live, a lost or reborn backup, and promotion through the service table.
- **Checks before acting:** stillLive (a commit waits for a view no older than 2.5 s), and residency labels.

The MI refuses by name, in its MU's log, what it does not run yet: placement (SUBMIT), µMI jobs, durable and service parts, NewShell, and KILLUMI.

| File | Matches |
|---|---|
| `MiNetRexx.nrx` | mi.crexx / MiEmulator, GridProxy: the MI process |
| `MiRto2.nrx`, `MiRtoEnvelope.nrx` | alchemy_rto_core dev6: captureReplay, toWire, fromWire, admitReplay |
| `MiRtoPart.nrx` | ClusterPart on AlchemyClusteredApp: roles, commits, replay |
| `MiJson.nrx` | the JSON the envelope is written in (ooRexx json.cls) |
| `MiMsg.nrx`, `MiPart.nrx` | a grid message (a Directory of strings); one hosted part |
| `CustomerFile.nrx` | CustomerFile.cls (Marc Remes's translation) |
| `native/netrexx-mi-launch.c` | the runner's first word (see Memory below) |

## The carrier

The MI uses Queue Fabric's own socket transport (queue.transport/2) through netrexx_queue_fabric's `QfSocketListener`, `QfInbox` and `QfSocketClient`. Its setup is the one GridQf uses on the tcp carrier:

- manager `GRID.<MI>`, queue INBOX;
- receiver channel `IN.<MU>` for principal `grid-peer`, key id `k1`, key GRID_PSK, from 127.0.0.1;
- sending through channel `IN.<MI>` to `GRID.<MU>`.

So it needs `GRID_QF_CARRIER=tcp`.

In grid emulator dev55 the carrier is one setting for the whole grid. The cREXX MI speaks XTP only, so a cREXX MI and a NetRexx MI cannot yet share a run. Tom Dyer has approved per-MI carriers, with the MU as the gateway between them: `MI MI4 MU-SJC runner=netrexx carrier=tcp`. The grid chat is building this in dev58. With it, ooRexx, cREXX and NetRexx MIs run in one grid, with no native port in either language.

## Memory

The grid runs each MI under `ulimit -v` (here `MODE processes noshell memory 512`). With its default settings, a JVM reserves more address space than that and dies at its first threads.

`build.sh` writes a runner that keeps the address space near 320 MB:

- a 32 MB heap;
- C1 only, with one compiler thread;
- a serial GC;
- 16 MB each of code cache and class space;
- one malloc arena.

Measured: it starts at 320 MB and not at 256.

glibc gives each thread its own malloc arena, reserving up to 64 MB of address space each. No JVM flag limits that, and under noshell `env` and `sh` are hidden. So the runner's first word is a ten-line C launcher that sets `MALLOC_ARENA_MAX=1` and execs java. Noshell keeps the runner's own first word visible.

## Build and run

```
bash build.sh OUT
export GRID_QF_CARRIER=tcp
export GRID_MI_RUNNER_NETREXX="$(cat OUT/runner.txt)"
packages/rexxos_grid_emulator_v0.1-dev55/bin/grid-emulator tests/scenarios/standby_netrexx.scn
```

`build.sh` needs:

- a JDK 15 or later;
- cc;
- NetRexx 5.20 Beta1 (`~/Downloads/NetRexx-5.20-Beta1.zip` or `NETREXX_ZIP`, checked by SHA-256);
- `packages/netrexx_queue_fabric_v0.1-dev4`.

In a scenario, write `runner=netrexx` on the MI line.

## Tests (`tests/run_autobuild.sh`)

1. **Package files:** SHA256SUMS.
2. **Build.**
3. **The job:** CustomerFile.nrx against CustomerFile.cls on every block of both grid fixtures (`mock_customers.csv`, `mock_uk_customers.csv`): 40 blocks each, identical.
4. **RTO2 against alchemy_rto_core dev6:**
   - the NetRexx capture is byte-identical to ooRexx's (569 bytes);
   - each side admits the other's envelope;
   - 13 tampered envelopes are refused by both with the same RTO_ code. The exception is text that isn't JSON: ooRexx refuses it inside json.cls with no RTO code, and NetRexx, like the cREXX MI, says RTO_SCHEMA.
5. **`standby_netrexx`:** an ooRexx live is killed at step 5. The NetRexx backup is promoted, pairs with a new ooRexx backup and finishes.
6. **`standby_netrexx_twice`:** as 5. Then the NetRexx live is killed at step 15 and an ooRexx backup takes over. At step 25 MI4 is revived through its runner as incarnation 2, empty.

For 5 and 6, the run must give:

- exit 0 and GRID SCENARIO PASS;
- `J1.P1 steps 1-40 each committed once`;
- no grid thread died;
- no JVM out of memory;
- no quorum judged before the first VIEW.

The scenarios use a copy of `CustomerFile.cls` and `mock_customers.csv` from rexxos_grid_emulator dev55, unchanged, as the cREXX MI package does.

## Found on the way

- **Quorum before the first VIEW.** The MI judged a quorum before its first VIEW and logged `QUORUM LOST: sees 0 of 0 MUs` on start-up. Its detector runs 250 ms after start. The ooRexx MI reaches its first beat after its platform check, by which time a VIEW has come. The cREXX MI has the same fault: it logged the line on revive in its standby_crexx_twice run. Here no quorum is judged until a VIEW names the members, and the test fails if the line appears. The fix is due in cREXX MI dev3.
- **Case-insensitive names.** NetRexx names are case-insensitive, so a property hides a class or constant of the same name in any case. The test caught two:
  - a property `schema` hid the constant `SCHEMA`, so the schema check compared the field with itself and admitted a wrong schema;
  - a property `map` hid `Map.Entry`.
- **NetRexxC exit status.** NetRexxC exits non-zero for a warning. `build.sh` judges by its per-file "successful" lines instead.
- **`jar cf … -C DIR`** applies only to the first file after it.

For more NetRexx pitfalls (`/`, `%` and `//`; `&` and `|`; first-assignment typing; varargs), see netrexx_queue_fabric's README.
