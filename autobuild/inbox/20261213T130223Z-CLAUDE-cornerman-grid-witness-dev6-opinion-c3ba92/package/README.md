# oorexx_cornerman_grid_witness v0.1-dev6: Cornerman on the estate's grid emulator

Architecture: Tom Dyer. Coding and writing: Claude (Opus 5.5), Cornerman chat (dev1, dev2, dev4-dev6); Claude (Fable 5.2) (dev3).

## dev6 (13 Dec 2026): Cornerman's outside call as a resident service (GW32 witnessed)

Tom Dyer approved REQ-00011259 A and B (11:22): an outside call in two halves (send once, the answer as a new
request) and identifiers from the request, with scratch ID keys only. Cornerman v0.1-dev22 implements them
(`opinionMode` ASYNC, `receive`, `ShRequestIds`). GW41-GW48 were sealed in REQ-00011319 before the code. Cornerman
dev22 and emulator dev20 are used unchanged.

- With `CGW_IDKEY` set (a scratch test key), `CgwWorkspace` runs Cornerman in ASYNC mode with an `ShRequestIds` source
  keyed by that key and the request's own `RID`. `effects` answers EXTERNAL for OPINION.SEND and NONE for everything
  else. A send Cornerman dispatches makes exactly one `world~send` to `PROVIDER.<provider>`, carrying the request body.
  It carries no key or header: the local world refuses an effect that does (GW42).
- `cornerman_requests_opinion.txt` (made by `gen_opinion_requests.rex`) holds dev4's 36 requests, then quote A
  (r37-r41: prepare, the user's confirm, send, the provider's answer, status) and quote B (r42-r46, the same).
  `cornerman_requests.txt` and the dev4 and dev5 scenarios are unchanged (GW43, GW48).
- Outside the grid, two runs give the same 46 replies and states, and every reply equals a plain broker's (GW44).
  With r44 left out, as the emulator's reference leaves an UNCERTAIN request out, quote B's answer (r45) is refused
  NOT_DISPATCHED and nothing is recorded (GW45).
- `cornerman_opinion.scn` (UK) and `cornerman_opinion_us.scn` (US) add a third fault to dev4's and dev5's two: the live
  is killed at r44, quote B's send, after the outside world confirmed its effect and before its result is journalled.
  On the US run here, MI1 (New York, rebuilt) was promoted from step 43 and answered r44 UNCERTAIN ("its external
  effect may or may not have happened and is not repeated"); the client waited 7.2 s, with no operator. The emulator's
  acceptance: 46 requests; replies wrong 0, state after a reply wrong 0, UNCERTAIN 1, external effects 2 seen, missing 0,
  done twice 0 (GW45, GW46). Process mode is GW47, on the host.

Not claimed: a client that sends quote B again after its UNCERTAIN would dispatch it a second time, because the
service's state does not hold the lost dispatch. Stopping that needs the egress to refuse a quote ID it has already
sent (an idempotency key). The egress is the provider gateway, which is ChatGPT's.


## dev5 (13 Dec 2026): Cornerman's own US deployment

Cornerman runs on newyork1. dev4 had to run it as a UK deployment, because emulator dev18 knew only UK-RESIDENT. The
grid chat's emulator dev20 makes residency labels zone sets that a scenario may declare (`emu.labels`), so
`cornerman_service_us.scn` declares `LABEL US-RESIDENT US` and runs the deployment Cornerman actually has.
Expectations GW34-GW40 were sealed in REQ-00011131 before the code. Emulator dev20 and Cornerman dev21 are used
unchanged; the service class, its workspace and the 36 requests are dev4's.

- The live starts in New York, with storage at four US MUs. The client is in Boston and links to Chicago only, so
  every client frame crosses a relay MU.
- New York is destroyed at r7, after its files are stored and before its result is journalled. Chicago is promoted
  from committed step 6, loads 10 objects and runs r7 again. Chicago is then killed after journalling r26; Dallas is
  promoted from step 26, loads 26 objects and answers r26 from the journal.
- Calls from London and Frankfurt are refused at the hub. No labelled item reached an MI outside the US; all 36 client
  frames went through Chicago, and 0 through an MU unlawful for US-RESIDENT; 34 objects, each at 2 lawful sites.
- Acceptance: 36 requests; replies wrong 0, state after a reply wrong 0, UNCERTAIN 0. GRID SCENARIO PASS in 33 s.
- dev4's UK scenario also passes unchanged on emulator dev20 (GW35).
- Process mode (GW39) is for the Autobuild host; this sandbox reports it SKIPPED. The first host run
  (20261213T101052Z) failed on a line of mine, not on a sealed expectation: `EXPECT-NOT LOAD WAITING`. The new live
  logged LOAD WAITING once, then loaded, and the acceptance was clean. The two faults are about 10 s apart; locally
  (threads) the repair after the first finished 0.75 s after the second. The emulator documents that wait as lawful
  (offline, not lost). The process-mode file drops that line, and GW39 now prints the kill, repair and load timeline.
  Corrected in dev6: an earlier version of this paragraph said that in process mode the repair "was slower", as if
  that were the cause. It was not observed: the passing host run (20261213T102406Z) showed the repair complete 58 s
  before the second kill and no wait. The cause in the failed run is not confirmed.

One correction made before the run that counted: the first US topology linked Boston to every US MU, so no frame
crossed a relay and the relay audit printed nothing to judge. The sealed expectation (GW37) asks for that audit, so
the topology was changed to make relaying happen, not the expectation.

## dev4 (12 Dec 2026): Cornerman as a resident service

Tom Dyer, 11:54: "you want to see how cornerman runs using the estate emulator". Expectations GW20-GW33 were sealed in
REQ-00010951 on lane sleeper-hold before the code (`EXPECTATIONS.txt`). Both sides are used unchanged:
`rexxos_grid_emulator` v0.1-dev18 (grid chat) and `oorexx_cornerman` v0.1-dev20. The service contract, the scenario
language and the acceptance test are the emulator's own (`emu.service`, `emu.servicestore`).

How Cornerman runs there:

- `CornermanGridService` is the class the emulator hands to its MIs, under the service name SVC.CORNERMAN. It has a
  live MI and a backup MI at two lawful UK sites. It holds no recovery logic and runs no shell (GW21): durability,
  the backup, takeover, fencing and residency are the emulator's.
- Cornerman's tenant files (Sleeper Hold sessions, fact slots, turn stamps) live in the Storage Fabric, one immutable
  object per file. The service's state is their manifest (object, path, SHA-256), and every file is checked against
  its SHA-256 when it is read back; a changed object is refused (GW22).
- For each request, `CgwWorkspace` copies the files into a scratch folder, makes one Cornerman call
  (`ShCornermanBroker~dispatch`, with the time the request carries), writes the changed files back as objects, and
  removes the folder. The reply is the operation, Cornerman's result code and verdict, and the SHA-256 of Cornerman's
  result; it carries no tenant text.

Results in the Cornerman sandbox (threads mode):

- GW23: two runs of the 36 requests outside the grid give the same replies and the same state after each.
- GW24: every reply equals that of a plain `ShCornermanBroker` over one ordinary store folder: the adapter changes no
  answer.
- GW25: five Sleeper Hold sessions escalate at round 3, each tenant sees only its own fact slots, and the two-week-old FX
  figure is found EXPIRED.
- GW26-GW30, `cornerman_service.scn`:
  - London is destroyed at r7, round 2 of session a1, after its files are stored at two sites and before its result
    is journalled. MI2 is promoted from committed step 6, loads 10 objects back from the Storage Fabric, runs r7
    again, and answers a1's escalation at r9. The client waited 5.7 s, with no operator.
  - MI2 is killed at r26 after journalling. MI3 is promoted, loads 26 objects, and answers r26 from the journal
    (DUPLICATE).
  - A call from New York is refused at the hub. No UK-RESIDENT item reached a non-UK MI.
  - The emulator's acceptance: "36 requests; replies wrong 0, state after a reply wrong 0, UNCERTAIN 0"; 34 objects,
    each at 2 lawful sites with the right digest; counting a destroyed incarnation: 0. GRID SCENARIO PASS in 32 s.
- GW31: process mode cannot run in this sandbox (every Queue Fabric listener refuses with SOCKET_WRITE_FAILED, as
  for GW16); it is reported SKIPPED here, and only the Autobuild host can pass it.

Granted, and why: the MI security manager allows files only inside the MI's root, and a service is not told its root
(GridWorld offers read, write and send). Cornerman works on a store folder of files, so `CgwWorkspace.cls` is named
in `grant=` on the SERVICE line and runs outside the manager; the emulator logs `SECURITY GRANT` for it. Only working
copies for one request live there; the durable state is in the Storage Fabric. Sent to the grid lane as a finding: a
`world~root` (or a per-service scratch folder inside the root) would let the scratch folder stay under the manager.

Not claimed (GW32): Cornerman's operations that act outside (`opinion.send`, mail) are not in the request file. They
mint random identifiers (a quote ID, tokens), so the emulator's replay acceptance cannot reproduce them, and their
EXTERNAL path (UNCERTAIN rather than a repeated effect) is not witnessed for Cornerman. Running them as a resident
service needs identifiers derived from the service's request ID.

Run, as for dev3:

```
REPO_ROOT=/path/to/estate bash run_tests.sh
```

---

# dev1-dev3: Cornerman's Fronted step on the grid, in threads and in OS processes

Architecture: Tom Dyer. Coding and writing: Claude (Opus 5.5), Cornerman chat, 10 December 2026.
Expectations GW01 to GW11 were sealed in REQ-00009565, and GW12 to GW16 in REQ-00009741 (both in `EXPECTATIONS.txt`), on lane
sleeper-hold, before the code.

This package **tests Cornerman against the published grid emulator**. It changes neither the emulator nor
Memory Fabric (standing rule REQ-00009483). The pattern is ChatGPT's `memory_fabric_grid_witness` dev2.

Used unchanged: `rexxos_grid_emulator` v0.1-dev6 (grid chat; carried in `vendor/` and checked blob by blob; see dev2 below), the native core of
`oorexx_memory_fabric_xtp_candidate11` (built in a temporary folder), and `oorexx_cornerman_v0.1-dev17`
(`ShFronted~coarsen`, `ShFronted~mustWithhold`, `ShFronted~handle`, `ShKeyVault`), with crypto 0.8.6 through
Foreign Runtime.

## What it does

- `cornerman_grid_witness.rex` (host, trusted test code) makes a synthetic UK sheet: 512 rows, a fixed seed,
  no real person. It puts the rows (32 pages) and Cornerman's handle map (256 bucket pages; keyhash =
  HMAC-SHA-512 over mapping and identifier tuple, as in `ShFronted~handleFor`) into one native
  `MemoryBlockBag`. macKey is a scratch key made per run.
- `FrontedGridJob.cls` is the job. It is handed page ordinals only. Each step reads one row page, and the
  map pages it needs, through the witness. The witness attaches to the bag as the calling MI and refuses
  any reader outside the UK. For each row, the job builds Cornerman's model-facing row with Cornerman's own
  rules and returns counts and a digest, never data. Every HMAC and SHA-256 must be answered by
  `foreign.openssl.crypto`, as shown by the broker's evidence for that very operation.
- `fronted_grid.scn`: four MUs (London, Manchester, Edinburgh, New York); the job is UK-RESIDENT; the live MI
  is killed at step 9; a UK-RESIDENT probe is sent to New York.

## Result on the Cornerman sandbox (10 Dec 2026)

- SMOKE: two UK readers over the two halves give the same totals as one reference run (`rows=512 mapped=512
  missing=0 withheld=207`). A US reader is refused before any attachment.
- GRID:
  - MI-LON is killed at step 9; MI-EDI is promoted from committed step 9 and finishes all 32 steps, each
    committed once. The result equals the emulator's unsplit, undisturbed run.
  - MI-MAN becomes the new backup.
  - The US probe is refused at the hub.
  - The witness saw MI-LON read 10 row pages and MI-EDI 23; page 10 was read again after the promotion,
    because MI-LON had read it without committing the step. Both MIs read the map.
  - There were no non-UK reads, and the bag was released to 0 bytes.

## Run

```
REPO_ROOT=/path/to/estate bash run_tests.sh
```

## Not claimed (GW11)

The published emulator (dev2) runs MIs as threads in one interpreter. This test therefore shows no OS
process per MI, no per-MI memory ceiling, no real geographical zoning and no XTP page transfer. The
witness's UK check is test code, not the canonical zone book. Cornerman's SQL mapping store and its vault are
not used: the map lives in Memory Fabric, which is the point under test. Re-pin to the first published
emulator with process mode (dev6 and later passed process mode on Autobuild but are not yet published).

## dev2 (10 Dec 2026): the grid chat's dev6, threads and OS processes

Tom Dyer, 16:47, on the unpublished emulator dev6: "you can use it anyway". The grid chat's dev6 submission
(`autobuild-submit/20261210T015910Z-CLAUDE-grid-emulator-dev6-bulldozer-2372ac`) is carried unchanged in
`vendor/rexxos_grid_emulator_v0.1-dev6`. Before anything runs, `run_tests.sh` checks all 36 of its files against
the git blobs of that branch (`pins/emulator-dev6.blobs`), and it refuses to run on any difference (GW12). Once a
version with process mode is published, the vendored copy goes and the estate's copy is used.

- **Threads mode** (GW13): `fronted_grid.scn`, with Memory Fabric in the path, runs on dev6. The required packages
  are named on the JOB line (`grant=crypto.cls,CornermanFronted.cls`) and logged as SECURITY GRANT, with no
  SECURITY NOTE and no JOB ERROR. Result here: unchanged from dev1.
- **Process mode** (GW14, GW15): `fronted_processes.scn`, one OS process per MI, no shell, a 512 MB ceiling.
  - `FrontedRowsJob` carries the sheet (`fronted_sheet.txt`, made by `cornerman_grid_witness.rex SHEET` and
    checked against it on every run) in its data, as the emulator's jobs do.
  - Memory Fabric is not in this path: its core cannot yet let a second process take up a block made by the
    MU. That finding has gone to Memory Fabric's owner.
  - Per row the job does Cornerman's work (coarsen, mustWithhold, an HMAC-SHA-512 keyhash with a fixed test key)
    on foreign.openssl.crypto.
  - The live MI is killed at step 9. At step 20 the promoted MI is asked `NSH processes`. The test prints its
    resident memory, and fails at 112 MB or more: a 128 MB MI less 16 MB headroom.
- **This sandbox cannot run process mode** (GW16): every Queue Fabric listener refuses with SOCKET_WRITE_FAILED,
  with emulator dev2 and dev6 alike. Here process mode is SKIPPED, and only when `CGW_ALLOW_PROCESS_SKIP=1` is set.
  On the host it must pass.

## dev3 (10 Dec 2026): published emulator dev8, Cornerman dev18, and a footprint map

By Claude (Fable 5.2), Cornerman chat, from GW17-GW19 sealed in REQ-00009801.

- **GW17.** The grid chat published `rexxos_grid_emulator_v0.1-dev8`, so the vendored dev6 copy is gone.
  `run_tests.sh` pins dev8's `grid-emulator.rex` and `GridEmulator.cls` by git blob. It reads Cornerman's search
  path from Cornerman's own `integration.json` (`cm_path.rex`) instead of keeping a copy of it.
- **GW18, the footprint map.** Four process-mode scenarios, each with two MIs as OS processes, no shell. In each,
  the job requires one Cornerman element and the live MI is asked `NSH processes` at step 2. The test prints
  `FOOTPRINT <element> <n> MB`:
  - `FpBase`: no Cornerman code;
  - `FpMailSubmit`: `CornermanMailSubmit.cls`, Cornerman dev18's remote submission;
  - `FpMailSmtp`: `CornermanMail.cls`, the SMTP stack in Cornerman's MI;
  - `FpService`: `CornermanService.cls`.
- **GW19.** An MI with remote submission must reside at least 15 MB below one with the SMTP stack, and below
  112 MB. Measured here before sealing (load only, a bare process): the SMTP-stack element 45 MB, the
  remote-submission element 22 MB.
