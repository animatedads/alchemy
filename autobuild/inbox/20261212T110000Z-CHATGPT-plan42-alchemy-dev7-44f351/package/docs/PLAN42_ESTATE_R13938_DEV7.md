# Plan42–Alchemy dev7: ooRexx r13938 and estate-emulator gates

**2026-12-12.** Architecture: Tom Dyer. Integration and test work: ChatGPT (GPT-6). Component lane: `plan42-alchemy`. Not RX2CPP's own compiler lane.

## What changed and why

Prior dev6 qualification passed 66 Python tests with `rexx` absent. On a host with the supplied ooRexx 5.3.0 r13938 package, two previously hidden issues surfaced:

1. `AlchemyPlan42Service` used `.ExternalCall` without importing its package, so the class was unresolved when invoked from its own package. It now requires `external/ExternalCall.cls` explicitly. The bundled compatibility copy of `ExternalCall.cls` no longer requires `monitors/BusinessRulesMonitor.cls` merely to load: monitoring is an injected object supplied through the container and not used in the Plan42 smoke path. This is **not** a new transport implementation or the current canonical estate transport.
2. `--engine auto` formerly switched *all* native-capable targets to the historical ooRexx generator whenever `rexx` appeared on PATH. Under r13938 that could produce invalid Python even though the Python compiler route works. `auto` now selects the Python canonical generator for Python/Bash/Regina; only explicit `--engine native` (or the ooRexx-specific targets under `auto`) chooses the ooRexx generator. Selection never depends on incidental presence of `rexx` for Python.
3. The native emitter returned success while writing literal `/* ... not implemented ... */` placeholders in a generated ooRexx program. The adapter now rejects these with `native-incomplete` before replacing the previously accepted artifact, and makes no silent fallback. Explicit native Python generation is additionally syntax checked without execution. These are **fail-closed gates**, not a claim that native Plan42 supports every Plan42 node.

## Executed qualifications

The supplied package `/mnt/data/oorexx-5.3.0-13938.ubuntu2404.x86_64.deb` was extracted under a temporary root, **not installed on the host**. `rexx -v` returned Open Object Rexx 5.3.0 r13938 (build 10 Dec 2026). Run from the source package root:

```sh
OO_ROOT=/path/to/extracted/usr/local \
REXX_BIN=/path/to/extracted/usr/local/bin/rexx \
bash tests/run_estate_qualification.sh
```

This runs the real ooRexx `AlchemyPlan42Service` against an inert injected transport (no subprocess or server), a pure ooRexx Grid JOB semantic oracle, all Python bridge/integrity suites, and compiler syntax checks. On 12 Dec 2026: **68 Python tests, one skip; two native ooRexx tests PASS**. The skip belongs to a Python regression for the *absent-interpreter* case; on r13938 the native tests cover the present-interpreter case. The full run made no outbound network calls or estate service changes.

The Grid Emulator dev17 scenario is under `tests/estate_emulator/plan42.scn`; its class implements the emulator's published `init/steps/zero/add/compute/report` JOB ABI, exercises five read-only Plan42 façade operations, and requests `UK-RESIDENT` placement plus a live MI kill. The scenario and runner are included, but **the real Grid Emulator was not available in this container**; therefore its process-mode admission and kill/replay have **not** been qualified here. Run on an Alchemy estate checkout with its current dependencies:

```sh
export REPO_ROOT=/absolute/path/to/alchemy
export REXX_BIN=/absolute/path/to/rexx  # or use PATH
bash tests/estate_emulator/run_emulator.sh
```

The runner requires Grid Emulator v0.1-dev17, a `GRID SCENARIO PASS` marker, and a UK-resident job completion; it exits nonzero when a dependency or expected result is absent. It may need adaptation if later emulator versions revise the scenario ABI; no attempt is made to change emulator ownership here.

## Admission and authority boundaries

- The manifest declares the Python suite, syntax checks, r13938 native suite, and **the actual emulator scenario**. The Autobuild receiver must not promote dev7 unless all declared tests pass on the estate host.
- `CODELET:DEFINE`, registry publication, class hot-swap, and native `.so` execution were **not** performed.
- RX2CPP's immutable pin remains `9047f0e` (2026-10-15). Later GitHub heads are observations, not automatic acceptance. RX2CPP C++17 differential qualification is an independent gate.
- The Plan42 compiler has no authority to deploy the Rasen Falcon website, SMTP/IMAP, LDAP, HTTPS or XTP; this test does not assert any such deployment.
- No production credentials, LDAP configuration or network endpoints are present in the package or tests.
