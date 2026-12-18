# Plan42–Alchemy bridge 0.1-dev6

Dev6 adds path-component symlink protection for generated ooRexx sources and compilation receipts, and full visible RX2CPP compiler-tree cleanliness checking before any proposed native build arguments. No execution, registry publication, or upstream repin occurs. See [dev6 documentation](docs/PLAN42_RX2CPP_DEV6_PATH_AND_TREE_INTEGRITY.md).

# Plan42 integration into Alchemy — v0.1-dev4 candidate

The source is extracted from the accepted Alchemy 65 / Plan42 dev4 candidate. The
package contains Plan42 compiler entry points, ooRexx service facade, read-only
RX2CPP native-plan and object-model inventory import, manifest and regression tests.

**Authority:** This is a development candidate. It is NOT the full modern Alchemy
source estate; its `runner.rex` belongs to the older framework65 baseline. No
live ooRexx/native/C++ execution, registry publication or class replacement
was qualified by this package.

`plan42.integration.json` is the Plan42 service descriptor, distinct from the
root `integration.json` which directs Alchemy Autobuild. The `rx2cpp.upstream.pin`
file is historical provenance; do not mistake it for current GitHub `main`.

## Qualification

Run `python3 -m unittest discover -s tests -p 'test_plan42*.py' -v`.
A test run without `rexx` only qualifies the Python bridge and mock receipt/
inventory contracts. Native RX2CPP requires a pinned checkout and differential
run against ooRexx / GCC / Clang before promotion.

See `docs/PLAN42_RX2CPP_OBJECT_MODEL_DEV4.md` and `provenance.json`.

## Dev5 (2026-10-27) — RX2CPP pinned working-tree verification

`native-plan` now verifies all seven declared RX2CPP interface Git blobs against on-disk sources, not simply `HEAD`. See [dev5 checkout integrity](docs/PLAN42_RX2CPP_DEV5_CHECKOUT_INTEGRITY.md). The observed newer main `e3d8d00` is a review candidate; the 2026-10-15 pin remains unchanged. No native compilation or automated publication occurs.

## Dev7 (2026-12-12) — estate r13938 qualification and emulator scenario

The supplied ooRexx 5.3.0 r13938 exposed an unresolved `ExternalCall` import, an ambient-interpreter route change that made Python output invalid, and native generated ooRexx placeholders that had been accepted as success. These are corrected or rejected before output publication. `tests/run_estate_qualification.sh` runs native ooRexx and Python validations. `tests/estate_emulator/run_emulator.sh` is the **separate, mandatory** Grid Emulator dev17 qualification entrypoint for Autobuild. See [dev7 estate evidence](docs/PLAN42_ESTATE_R13938_DEV7.md). No live Grid Emulator or RX2CPP native binary was run locally.

## Dev8 scenario correction

Autobuild dev7 passed Python and native ooRexx tests but failed Grid comparison (10 versus 5). The Grid repeats the job step range per partition. The probe now uses one partition with a live and backup, retaining the kill/replay test. The five-step oracle is unchanged. Grid acceptance awaits Autobuild.

## Dev9 qualification evidence

Dev8 passed all four Autobuild gates, including Grid. The host reported ooRexx 5.3.0 r13762. The native test name now avoids asserting r13938 on a different host, and the runner prints the full interpreter version. The Grid scenario now explicitly requires promotion of J1.P1 after the simulated kill. The runner checks the promotion evidence. Dev9 requires a fresh Autobuild run.
