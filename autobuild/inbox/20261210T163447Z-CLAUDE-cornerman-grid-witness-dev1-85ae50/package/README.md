# oorexx_cornerman_grid_witness v0.1-dev1: Cornerman's Fronted step on the grid, data in Memory Fabric

Architecture: Tom Dyer. Coding and writing: Claude (Opus 5.5), Cornerman chat, 10 December 2026.
Expectations GW01 to GW11 (`EXPECTATIONS.txt`) were sealed before the code, in REQ-00009565 on lane sleeper-hold.

This package **tests Cornerman against the published grid emulator**. It changes neither the emulator nor
Memory Fabric (standing rule REQ-00009483). The pattern is ChatGPT's `memory_fabric_grid_witness` dev2.

Used unchanged: `rexxos_grid_emulator_v0.1-dev2` (grid chat), the native core of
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
