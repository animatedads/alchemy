# oorexx_cornerman_grid_witness v0.1-dev3: Cornerman's Fronted step on the grid, in threads and in OS processes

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
