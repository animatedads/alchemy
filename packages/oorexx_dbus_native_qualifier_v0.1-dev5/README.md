# ooRexx D-Bus native qualification v0.1-dev5

This package is **not a D-Bus implementation**. It verifies that the native
package ABI for a standalone ooRexx extension builds and executes under the
user-supplied ooRexx 5.3.0 r13938 Ubuntu 24.04 x86_64 package. No Java,
BSF4ooRexx, Alchemy, RPC, ConnectSelector, Python or D-Bus C library is required
by the test module.

The historical native `dbusoorexx.cc` and `dbus.cls` remain authoritative for
actual D-Bus semantics. This smoke module has an intentionally distinct package
and function name so it cannot shadow the real implementation.

## Source and qualification

`native/dbusqual.cpp` exports one test-only ooRexx native routine.
`src/DBusNativeQualification.cls` is an ooRexx object façade for the ABI check.
`examples/estate_job.rex` is the same executable entrypoint that can be run by
an estate emulator MI; its execution locally is not an emulator pass.

To test with a system installation:

    sh run_tests.sh

To test with a staged/runtime-registry-selected interpreter:

    REXX_BIN=/chosen/runtime/bin/rexx \
    OO_REXX_INCLUDE=/chosen/runtime/include sh run_tests.sh

The script confines dynamic-loader path changes to the test invocation. Binary
outputs under `.build/` are transient and must never be committed or promoted.
Production packages must use deterministic registry/loader paths, not ambient
`LD_LIBRARY_PATH` or whichever library a search happens to find.

Expected stdout contains four direct ooRexx fixture PASS markers. If the exact required runtime,
C++ compiler or headers are missing, the script fails with exit 77 (BLOCKED).
A PASS proves native extension load/return only, **not** that `dbusoorexx` C++
compiles or that its D-Bus calls, signal callbacks or object lifetimes work.

## Autobuilder

`integration.json` uses `alchemy.autobuild.integration/0.2`. Tests run from
archive root and publish to a versioned component tree only after acceptance.
The package is designed for source submission to `autobuild-submit/` through
the canonical sender or the documented provider-API fallback.

## Runtime provenance

User-supplied `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb` SHA-256:
`5610f2dc6369fb26995668d66d075192b9cde6b0d8f7fff273a4680aecb1ea94`

No ELF or system installation from this user-supplied package is redistributed.

## dev2: real Grid emulator job

`examples/GridAbiJob.cls` implements the actual Grid `init/steps/zero/add/compute/report` interface. Its `compute` calls the C++ native ooRexx routine through `DBusNativeQualification.cls`. `examples/grid_native_abi.scn` schedules the job on an emulator MI and requires `PASS D ANY sum=3` and `GRID SCENARIO PASS`. `tests/run_grid.sh` invokes the actual published `rexxos_grid_emulator_v0.1-dev18/bin/grid-emulator`, refusing a missing emulator with exit 77 rather than falling back to a local mock. `integration.json` declares this as a second Autobuilder test and requires exact versioned publication.

This is a native ABI job inside a real emulated MI, **not** an original `dbusoorexx` bus integration. Running as a Grid job does not imply D-Bus message bus transport, signal delivery or native callback qualification.

## dev3 correction — CSV header

The real Grid emulator discards the first line of each JOB data CSV as its header. dev2 fixture contained only `1` and `2`, causing the emulator to see `2` alone and fail the `sum=3` expectation. dev3 uses a header followed by `1` and `2`, and retains bounded event logs on emulator failure. dev2 Autobuilder FAIL was a fixture bug, not a passed Grid qualification.

## dev4 — native libdbus private-session method-call qualification

This is an **acceptance probe only**, not a competing D-Bus connector. It uses
`dlopen`/`dlsym` to call the installed system `libdbus-1.so.3`; there is no
D-Bus wire-protocol implementation and no native `dbusoorexx` source copied.
The additional ooRexx routine asks the standard
`org.freedesktop.DBus` service for `ListNames` on a **private session bus**
created by `dbus-run-session`. It asserts a method-return reply type, without
retaining names or connecting to the system bus. Its result contains only an
operational status string. The test additionally checks that an explicit
unreachable session-bus address fails closed. Calls have a 1500 ms timeout.

Run on a compatible Linux host after the native ABI test:

```sh
sh run_tests.sh
sh tests/run_private_bus.sh
```

With an accepted Grid emulator v0.1-dev18 and `ALCHEMY_REPO_ROOT` set:

```sh
sh tests/run_grid.sh
sh tests/run_grid_bus.sh
```

The latter wraps the **actual Grid emulator MI** in a disposable session bus:
`GridDBusProbeJob~compute` invokes the native ooRexx routine which calls
`libdbus`, and the scenario accepts only `PASS B ANY bus-ok=3`. Tests use
`::requires DBusNativeQualification.cls` as an explicit grid grant. Missing
`dbus-run-session`, native symbols, bus service or Grid emulator is a hard
qualification failure/blocker, not a silent skip.

**Not claimed:** the upstream native `dbusoorexx.cc` has not been obtained,
compiled or regression-tested; `dbus.cls` public API, Unix credential
restrictions, signals, type marshalling and callback lifetime are still open.
A passing test does not authorise changing D-Bus daemon policy, exporting
services or treating D-Bus as an authenticated inter-MU transport.

## dev5 — typed replies and connection lifecycle

The private-bus fixture now verifies the exact ListNames reply signature (as)
without reading or recording names. The direct test repeats 16 complete
connection and reply lifecycles. The Grid MI fixture uses the same typed
check. Original dbusoorexx compatibility remains unqualified.
