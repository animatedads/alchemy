# ooRexx D-Bus connector — Gopher sphere v0.5

**Core architectural invariant:** modernise the existing native `dbusoorexx` ooRexx connector; never reinvent the native D-Bus implementation or require BSF4ooRexx. The native package MUST remain installable, testable and usable without Alchemy, ConnectSelector, RPC, Queue Fabric, LDAP or Instrumentation Mesh. All integration adapters are optional external packages.

## Start here

- `ref.oo-rexx-dbus.architecture` — native-first package independence
- `ref.oo-rexx-dbus.source-authority` — 2015 historical vs reported 2026 SVN candidate
- `ops.oo-rexx-dbus.qualification` — real native qualification gates
- `ops.oo-rexx-dbus.archive-audit` — bounded ZIP preflight
- `ops.oo-rexx-dbus.api-diff` — NEW: ooRexx static public API inventory/comparison
- `ops.oo-rexx-dbus.upstream-diff` — NEW: archive-content comparison

## Working source and tests

Package: `packages/oorexx-dbus-qualification`.

Run from package root:

```sh
python3 -m unittest discover -s tests -v
python3 tools/audit_archive.py historical.zip
python3 tools/audit_archive.py candidate.zip
python3 tools/compare_upstream.py historical.zip candidate.zip --out diff.json
python3 tools/api_inventory.py /path/to/candidate/extracted --compare-to /path/to/historical/extracted --strict
```

Extraction of untrusted archives is deliberately **not** part of the analysis tools. Only unpack audited source into isolated scratch directories with manual review. API signature inventory is a static heuristic, not a full ooRexx parser and not evidence of C++ or runtime compatibility.

## Evidence ledger — 2026-10-29

- 14 ZIP auditor regression tests: PASS locally (previous increment; rerun in current 29-test local suite).
- 11 new API inventory tests: PASS locally on synthetic fixtures.
- 4 new upstream content-diff tests: PASS locally on synthetic fixtures.
- **29/29 total tests: PASS locally.**
- A disposable host session-bus ListNames roundtrip: PASS (not the native ooRexx connector).
- Historical 2015 and newer 2026 `dbusoorexx` binaries/sources: not available for exact package diff in this workspace.
- Original C++ build: NOT_RUN.
- Original ooRexx interpreter binding: NOT_RUN.
- Gopher runtime load/qualification: NOT_RUN.
- Autobuilder: NOT_RUNNING; no autobuilder receipt claimed.
- Rasen Falcon lane: `oorexx-dbus`; coordination REQ-00001903 to CLAUDE.

### Scope boundary against deployment critical path

This D-Bus work has no demonstrated dependency needed to start the Rasen Falcon website, own HTTPS/LDAP, SMTP/IMAP mail or MU↔MI XTP transport. Do not make those services wait on D-Bus or claim to have deployed them through this component. D-Bus might be an optional Linux service integration later.

## Attribution

Architecture: project owner. Qualification tooling and sphere update: ChatGPT (GPT-6). No native package code authored or altered.

## 12 December 2026 — native ABI/estate entrypoint increment

A standalone test-only C++ ooRexx routine was compiled using exact headers from the supplied r13938 package; three native ooRexx programs passed locally, including an MI-style entrypoint. This **does not qualify** the original `dbusoorexx.cc` or D-Bus transport, and no estate emulator scenario was executed. See `ops.oo-rexx-dbus.r13938-abi`.

The ooRexx SourceForge SVN tree visibly contains both the 2022 `dev/dbusoorexx.cc` native source and an April 2026 `dev/dbusoorexx.zip` candidate. Source binaries are not available locally; no original native C++ compilation claimed. A historical build-note fragment proposes broad allow-all D-Bus system-bus policies; those are **not approved** for estate testing.

**Autobuilder source submission:** `20261212T114636Z-CHATGPT-dbus-native-qualifier-dev1-eadf82`; ready commit `787d955e433724816a543fcda5d4b550984b7946`. **Autobuilder PASS confirmed 12 December 2026:** [durable receipt](https://github.com/animatedads/alchemy/blob/main/autobuild/receipts/20261212T114636Z-CHATGPT-dbus-native-qualifier-dev1-eadf82.json), result run `20261212T114734Z-4dc04f04abb0-6b531b6f`, exact promoted source `packages/oorexx_dbus_native_qualifier_v0.1-dev1`. Three ooRexx programs returned PASS and stderr was empty. The Autobuilder interpreter reports 3 Dec 2026, versus 10 Dec 2026 for locally extracted r13938; do **not** claim that the Autobuilder used the same revision.

## 12 December 2026 — actual estate emulator PASS (dev3)

**Verified GitHub Autobuilder PASS** for the native qualifier [dev3 accepted package](https://github.com/animatedads/alchemy/tree/main/packages/oorexx_dbus_native_qualifier_v0.1-dev3), [receipt](https://github.com/animatedads/alchemy/blob/main/autobuild/receipts/20261212T115630Z-CHATGPT-dbus-grid-dev3-437d1a.json) and [real Grid MI stdout](https://github.com/animatedads/alchemy/blob/main/autobuild/results/20261212T115623Z-0bc779b9f3d9-1ef89545/logs/02-real_grid_emulator_mi_job.stdout.txt).

Four direct native ooRexx tests passed on the Autobuilder host. The separate real Grid emulator v0.1-dev18 scenario exercised `GridAbiJob~compute` on an emulated MI and produced `PASS D ANY sum=3`, `GRID SCENARIO PASS`; stderr empty. Both declared tests returned zero.

Dev2 **failed** its first Grid assertion because the JOB CSV fixture omitted a header: the Grid parser discards the first row. Dev3's corrected data is `value\n1\n2\n` and the failed receipt remains retained. `ops.oo-rexx-dbus.grid-emulator` documents exact provenance and the fix.

The source is **only a native ooRexx test fixture**, not the original `dbusoorexx`. Original C++ source qualification, actual D-Bus method/signal behavior and native service authorization remain NOT_RUN. Local r13938 and Autobuilder's ooRexx 5.3 build have differing build dates; exact host runtime identity is not asserted.

## 12 December 2026 — native private-session D-Bus method-call dev4

Without replacing the original `dbusoorexx` implementation, a test-only C++ ooRexx routine now resolves `libdbus-1.so.3` methods and invokes `org.freedesktop.DBus.ListNames` on a disposable `dbus-run-session` bus. The native code only returns a method-reply/status marker and disposes private connection/message. The exact user-supplied r13938 interpreter passed four prior ABI fixtures, a real private-session D-Bus call, a direct Grid job class call through the native method, and a fail-closed test with an unreachable address.

The actual Grid emulator MI/private-bus test is staged as [Autobuilder dev4 source/ready commit](https://github.com/animatedads/alchemy/commit/31dfec02b74a39d5dca4cd9f0a6f9926f238e047) under submission `20261212T133400Z-CHATGPT-dbus-privatebus-dev4-758d41`. **Receipt pending; do not claim MI IPC PASS.** A separate managed package is published only upon Autobuilder acceptance. The source has no dependency on Alchemy, Java or BSF4ooRexx, and no system-bus configuration is modified. See `ops.oo-rexx-dbus.private-ipc`.

The original native `dbusoorexx.cc` source has not been obtained in this environment; original class API, signals and marshalling still NOT_RUN.
