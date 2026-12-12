# ooRexx D-Bus native qualification v0.1-dev4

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

Expected stdout contains three PASS markers. If the exact required runtime,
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

## dev2 — actual estate Grid scenario

`examples/GridAbiJob.cls` implements the real Grid job interface and invokes the native ABI marker in `compute`. `examples/grid_native_abi.scn` runs on the actual published emulator (rather than a job mock). `tests/run_grid.sh` requires the Grid emulator v0.1-dev18 and refuses missing dependencies rather than falsely passing. Autobuilder declares a separate Grid execution test. This proves only ooRexx native ABI invocation in an MI worker, not the historic DBus connector or live D-Bus IPC.

## dev3: Grid data header correction

The Grid JOB reader discards the first line of data as its header. The dev2 CSV omitted a header, so only `2` was seen; dev2 Autobuilder Grid test FAILED the `sum=3` expectation. dev3 prepends `value`, allowing both `1` and `2` to be processed. On failure this version includes bounded event diagnostics. No D-Bus transport semantics or original `dbusoorexx` C++ qualified.

## dev4 — test-only native libdbus method call and real Grid MI acceptance

This qualifier dynamically loads **the installed libdbus-1.so.3** to invoke
`org.freedesktop.DBus.ListNames` on a disposable session bus using ooRexx.
No D-Bus wire framing or production connector is implemented. The native
routine closes its private connection after a 1500 ms bounded reply wait,
returns only a status string, never uses the system bus, and does not log
contents or change daemon policy.

Local tests: four direct native ooRexx fixtures; private-bus method-return;
the same method from a standalone Grid job class; explicit unreachable-bus
negative control. With the published Grid emulator v0.1-dev18, two additional
Autobuilder scenarios test ABI execution and native IPC inside an actual MI.
The Grid D-Bus job must produce `PASS B ANY bus-ok=3`.

```sh
sh run_tests.sh
sh tests/run_private_bus.sh
ALCHEMY_REPO_ROOT=/path/to/alchemy sh tests/run_grid.sh
ALCHEMY_REPO_ROOT=/path/to/alchemy sh tests/run_grid_bus.sh
```

This is not the historical `dbusoorexx.cc` nor its `dbus.cls` API. Upstream
native build, signal callbacks, type signatures, daemon credentials, and
original compatibility remain separate NOT_RUN gates.
