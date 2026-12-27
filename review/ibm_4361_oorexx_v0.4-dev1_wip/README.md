# IBM 4361 ooRexx machine, v0.4-dev1 (work in progress)

Architecture: Tom Dyer. Code, tools and this file: Claude (Opus 5.6), 27 December 2026.
The rules for disks and channel ends draw on Safety24 to Safety30, code: ChatGPT. Lane: `ibm-4361-emulator`.

A System/370 in ooRexx: BC and EC mode, address translation, storage keys, program, supervisor, external, timer and I/O interrupts,
channels with data chaining, indirect addressing and PCI, count-key-data disks with track overflow. It loads MVS 3.8j TK5 and runs it
to JES2 and VTAM; the operator's commands are answered.

This is not a Hercules port. No Hercules code is in it. Hercules is the witness the machine is compared with, and its CKD_C370
files are the disk format.

| File | What |
|---|---|
| `isa/s370.isa` | the instruction table; `!` marks what is refused by name |
| `src/S370Cpu.cls` | processor |
| `src/S370Float.cls` | hexadecimal floating point |
| `src/S370Channel.cls` | channels, console, simple devices |
| `src/S370Dasd.cls` | volumes (never written; changes stay in the machine) and disks |
| `src/S370Machine.cls` | configuration, loading |
| `src/S370State.cls` | freeze and thaw, IBM4361_STATE/3 |
| `tools/boot.rex` | load and run, log, automatic replies, a state every 10 million instructions |
| `tools/operator.rex` | type commands at a frozen system |
| `tools/compare.rex` | our trace against the witness's, path and registers |
| `tools/last.rex` `ioerrors.rex` `iotrace.rex` `statediff.rex` | finding faults |

## Run

Needs ooRexx 5.3 and `msqlshim` for compressed volumes, both on REXX_PATH together with `src` and `isa`.
No guest software is here; TK5 comes from prince-webdesign.nl/tk5.

    rexx tools/boot.rex tools/tk5.conf FOLDER_WITH_TK5_VOLUMES 390 200000000 /tmp/mvs.log
    rexx tools/operator.rex tools/tk5.conf FOLDER /tmp/mvs.log.state /tmp/op.log 5000000 d t / d a,l

## Evidence, 27 December 2026

- Path and all 16 registers equal to the witness for 249,539 steps; path equal for 264,969. The registers that differ after that
  are the time of day. The paths part at a loop that waits for a time.
- After that point there is no step comparison. What the console says is the evidence.
- A frozen machine goes on exactly as one that was never stopped (`tests/test_state.rex`).
- About 110,000 to 240,000 instructions a second.

## Open

- No instruction suite of its own yet. Decimal, edit and most floating point have only been used by the guest, not checked one by one.
- Interpreter built from the GitHub mirror at 4b66b355, not the qualified r13196 package.
- Communication lines answer wrongly (`$HASP094` on LINE1), displays are never connected, no tape, no card input.
- DIAGNOSE, WRD, RDD are refused; dual address space and the E5xx assists are operation exceptions. PER is not modelled.
- Logs go to a plain file, not yet to oorexx_logging. The digest of a state is a checksum, not yet the estate's crypto.
