## dev5 input admission update

Dev5 validates the exact optional fixture header, field count and decimal LCN syntax. It bounds input to 3,000,000 characters and 10,000 records. Added rejection tests for malformed or repeated headers, extra fields, nondecimal LCNs and size limits. Dev4 passed the estate grid gate. Dev5 requires its own Autobuilder result.

# ooRexx X.25 v0.1-dev5 — estate emulator-ready transport laboratory

**Architecture:** Tom Dyer. **Implementation, tests and documentation:** ChatGPT GPT-6, 12 December 2026.
**Status:** `LOCAL_PASS` on ooRexx 5.3.0 r13938 for synthetic X.25/LAPB and emulator job contract. Full grid-emulator execution is an obligatory **Autobuilder qualification gate**, not yet claimed as `PASS` without its receipt.

## Delivered increment

This is the full dev3 source retained as a versioned base: `src/X25Packet.cls`, `src/X25VirtualCircuit.cls` and `src/X25Lapb.cls`. No Linux AF_X25, hidden socket, clock, OS network privileges, Python runtime or new transport/SocketProvider implementation is introduced.

The new **`estate/X25EstateJob.cls`** is an ordinary, self-contained ooRexx workload for the existing `rexxos_grid_emulator_v0.1-dev17` **`JOB`** contract: `init(data,rows)`, `steps`, `zero`, `add(a,b)`, `compute(k)`, `report(total)`. It processes bounded binary PLP DATA records by establishing a fresh user-space DTE↔DCE LAPB link per record; transmits an I-frame through the ooRexx HDLC bit-stuffing model; checks exact PLP LCN, Q and M preservation, receiver record delivery, and RR acknowledgment. It computes a deterministic additive record/byte/FCS summary across partitions. Re-running a step has **no external effects or extra result settlement**. The emulator alone owns job identity, UK residency, replica placement, commit, fencing and failover; X.25 introduces **no shadow authority**.

`tests/estate/x25_residency.scn` models three UK MUs and one US MU, submits the two-part UK-RESIDENT X.25 workload, kills the live of part one after its first step, checks backup promotion and requires zero UK-RESIDENT objects on a US MI. `tests/run_emulator.sh` locates the **actual** dev17 grid emulator using `ALCHEMY_REPO_ROOT` and runs `GRID_CLOCK=VIRTUAL`. Missing repo or emulator returns `NOT_RUN` with **nonzero** code; it does **not** manufacture a mock PASS.

`tests/test_estate_job.rex`, `tests/test_estate_negative.rex`, `tests/test_package_loader.rex` validate the same application contract under the actual interpreter without requiring the complete estate. The loader test calls `.Package~new` with source lines, the grid's actual loading pattern. No untrusted input is eval'd with `INTERPRET`, and no application data leaves the injected test object.

## Run locally (ooRexx r13938)

```sh
# From this directory: choose the installed ooRexx interpreter.
REXX_BIN=/path/to/r13938/usr/local/bin/rexx \
LD_LIBRARY_PATH=/path/to/r13938/usr/local/lib \
  bash tests/run.sh
```

`tests/run.sh` fails if no interpreter can be found. It runs six inherited dev3 suites plus three new estate/loader suites. A passing lab run says nothing about an independent ISO 7776 peer, serial/LLC2 hardware or live X.25 SVC deployment.

## Run through estate grid emulator v0.1-dev17

```sh
ALCHEMY_REPO_ROOT=/path/to/full/alchemy \
REXX_BIN=/path/to/r13938/usr/local/bin/rexx \
  bash tests/run_emulator.sh
```

The emulator must be present at `packages/rexxos_grid_emulator_v0.1-dev17`, along with its declared Alchemy RTO/Storage/Crypto/Foreign Runtime dependencies. It is **not** replaced by an imitation. `tests/run_emulator.sh` sets `REXX_PATH` to this package's `src` and `estate` before the grid's own wrapper appends the estate's dependencies; `GRID_CLOCK=VIRTUAL` is the emulator's declared simulated clock, not a trusted Security Manager time assertion. `X25EstateJob` uses no system time.

## Autobuilder Git submission

Root `integration.json` is schema `alchemy.autobuild.integration/0.3`. It declares both `bash tests/run.sh` and **mandatory** `bash tests/run_emulator.sh`. Publication is restricted to `packages/oorexx_x25_v0.1-dev5` upon Autobuilder PASS. The preferred submission is `python3 tools/alchemy_submit.py --package <this directory> --submitted-by CHATGPT --json` from a full Git checkout. In a tool-only environment without an executable Git remote, the equivalent Git Data API fallback creates the package tree in **one commit**, the `ready.json` marker in a second and submits only `autobuild-submit/<submission_id>`. Never hand-copy to main or claim receipt without `autobuild/receipts/<submission_id>.json` showing PASS.

## Qualification and non-claims

See `docs/QUALIFICATION.md` for exact r13938 test evidence and emulator/AUTOBUILD states. The package is **estate-ready for qualification**, not estate-accepted until a real grid run and Autobuilder receipt pass. It does not implement live MU↔MI communications, XTP FIRST/CNTL authentication or persistent interactive stream context, LDAP, HTTPS, website, mail, a network-facing gateway, native XOT TCP/1998, LLC2 or a synchronous serial adapter. XTP 16–23 DIAG values belong to its separate owner; this job emits no XTP DIAG. The example uses a deterministic simulation of LAPB over ASCII bit strings, not wire-level serial hardware.

The non-ooRexx files are minimal interfaces: `.sh` wrappers invoke the interpreter/emulator and fail if missing, JSON is the mandated Autobuilder integration contract, `.scn` is the existing estate emulator scenario language, `.txt` is a bounded synthetic fixture, and Markdown captures qualification/ownership. All application behaviour stays in ooRexx classes.

**Source continuity:** `spheres/oorexx_x25_gopher_sphere_v0.1` and the X.25/Gateway specs under `docs/`. **Rasen Falcon lane:** `x25-gateway`. No edits to other agents' packages.