# Windows RC executable resource tree sphere v0.1

## Ownership and purpose

This sphere owns knowledge, design decisions, compatibility evidence, and next actions for interpreting Microsoft Windows resource scripts (.rc/.h), building an **executable ooRexx resource/application-object tree**, and presenting that single semantic tree through a native Windows renderer or the Wire UI family.

Project source boundary: `packages/oorexx_rc_executable_tree/`.
GitHub development: `feature/windows-rc-executable-tree-qualification` (draft PR #15).
The sphere is **not** authority for the separate ooDialog-on-Linux compatibility port; that port may consume stable contracts without waiting for this project.

## Invariants

1. **100% Windows-first** is the initial acceptance target, not a delivered achievement. OS/2 Presentation Manager support is a separate future grammar/provider; it must not contaminate Windows syntax.
2. Parsing and round-tripping preserve source locations, raw statements, language scope, preprocessor conditions and unresolved evidence. Unknown syntax must remain visible and fail a strict semantic acceptance gate, not disappear.
3. An .rc `IDC_STATIC`/negative or repeated control ID is *not* a unique object identity. Distinguish source occurrence/semantic tree UID, resource ID, and handler identity.
4. Real ooRexx methods are installed via `.Method~new` and `setMethod` using approved discovery/operation definitions, like `packages/oorexx_odoo_crm_provider/src/OdooDynamicObject.cls`. Never compile or execute arbitrary resource text.
5. Events are attached to the live application tree. Handler outcomes may include validated declarative tree mutations, with authorization, limits, lifecycle and eventual atomicity; they are not executable scripts embedded in JSON.
6. Native Windows and Wire UI are peer projection targets. Neither is the application's source of truth or owner of application logic. Do not assume ooDialog's widget hierarchy is the common architecture.
7. Do not confuse parser syntax acceptance, identifier/style/asset semantic resolution, Windows resource-compiler parity, or runtime ooDialog callback/lifecycle equivalence.

## Architecture

```text
Win32 .rc + .h + binary assets
    -> Windows lexing / preprocessing and source provenance
    -> typed resource syntax and semantic JSON
    -> approved method discovery / real ooRexx instances
    -> canonical executable UI tree + retained state + event/mutation contract
       |-> native Win32 projection (renderer only)
       |-> Wire UI projection (renderer only)
```

Windows resource families in the qualification inventory include dialog/dialogex, menu/menuex, accelerator tables, string tables, icons, cursors, bitmaps, raw data, version information, manifests, HTML and message tables where applicable. Support must include nesting, defines/conditional evaluation, SDK includes, styles, assets, language/localization, and compiler dialect differences. The supplied example-resource fixture's 10 recognised declarations is **not** a measure of comprehensive family coverage.

## Grounded history and evidence (2026-10-23)

Standalone development artifacts v5–v14 were reported and exercised in conversation/local runtime, but the historical ooRexx parser/classes have **not yet been fully imported into GitHub**. Do not mark the source-qualified head as v14.

Last explicitly preserved evidence:
- Three **upstream-derived excerpts** (`comboBoxTypes.rc`, `toolBar.rc`, `imageButton.rc`) passed structural recognition; 23 controls total.
- The three excerpts had 15 unresolved control-ID occurrences and none met fully resolved semantic acceptance.
- The official ooRexx 26-file sample manifest is known, but **zero complete original files were executed** in the earlier regression suite.
- No Windows resource compiler differential qualification or native runtime event/focus parity proven.
- A v9 local proof reportedly established per-object method binding, retained duplicate-ID separation, handler-returned declarative mutations, and JSON reconstruction. This is prior local evidence, not GitHub qualification.

Direct GitHub sources of truth are `packages/oorexx_rc_executable_tree/README.md`, `docs/INTEGRATION.md`, `corpus/official_oodialog.txt`, `tools/corpus_inventory.py`, and `tests/test_corpus_inventory.py`.

## Testing and non-negotiable acceptance

**Stage A — acquisition:** obtain original pinned official ooRexx .rc, companion .h, and .rex source files with hashes; no excerpts substituted for originals. Test corpus availability with:

```bash
python3 packages/oorexx_rc_executable_tree/tools/corpus_inventory.py --checkout /path/to/ooRexx
python3 -m unittest discover -s packages/oorexx_rc_executable_tree/tests -v
```

**Stage B — lexical/preprocessor:** expand supported includes and directives with explicit unresolved diagnostics, conditional branch semantics, source provenance, syntax errors, delimiters and literal escaping.

**Stage C — semantic:** resolve IDs/styles/control classes and correct resource kinds, preserve duplicates, language, binary asset references and block hierarchy, plus JSON round trip.

**Stage D — compiler differential:** compare with `rc.exe`, GNU `windres`, `llvm-rc` where dialects overlap. Require documented exceptions rather than silent discrepancies.

**Stage E — executable behaviour:** associate companion ooDialog Rexx event declarations, test handler signatures, control lifecycle, focus, command routing, owner draw, dialog modality, and dynamic mutation results.

**Stage F — both renderers:** native Windows and Wire UI consume equivalent stable semantic snapshots; an event reaches the *same* real ooRexx handler and makes the *same* state transition, with renderer-specific presentation alone differing.

A completed parse that leaves unresolved identifiers is a **semantic failure**. Unavailable original files are **NOT RUN**, never PASS. Full Windows coverage cannot be claimed until all stage gates pass.

## Project interfaces and adjacencies

- `packages/oorexx_odoo_crm_provider/src/OdooDynamicObject.cls`: pattern for authorized per-instance dynamic method discovery.
- `spheres/sphere_wire_ui/` and `spheres/wire_ui_swing_gopher_sphere_v0.1/`: Wire presentation authority constraints.
- `packages/oorexx_rc_executable_tree/docs/INTEGRATION.md`: coordination with native ooDialog compatibility effort.
- OS/2 PM (`DLGTEMPLATE`, `ENTRYFIELD`, `ACCELTABLE`, pointer, help resources) is deferred, but preserve extensible parser-provider boundary and explicit source geometry units/origin.

## Immediate continuation order

1. Import and review actual v11–v14 .rex parser and v9/v10 ooRexx object/event classes into this GitHub package; keep author/provenance hashes and do not overwrite stronger current source.
2. Execute the existing Python inventory unit tests and pin original upstream source corpus + includes.
3. Run **all** original .rc files and attach machine-readable failure classes and metrics.
4. Address unresolved SDK symbols/headers, resource-asset grammar and preprocessor shortcomings with regression tests.
5. Exercise compiler comparisons and companion .rex method/event linkage.
6. Qualify renderer-neutral snapshots and live dispatch against a native Windows and Wire UI host.

## Rejected shortcuts

- Treating nine or ten recognised example resource statements as 100% Windows coverage.
- Inventing sample source or counting absent upstream originals as passing.
- Turning a native renderer or Qt-based ooDialog implementation into the application's authoritative object model.
- Generating ooRexx executable source from untrusted .rc/JSON event fields.
- Merging OS/2 PM grammar into the Windows parser to accelerate the eventual legacy-port story.


## 2026-10-29 recovery and direct-publication update

Rasen Falcon component lane **windows-rc-tree** created and linked to package/sphere artifacts. The coordinator was informed by immutable Rasen Falcon request **REQ-00001877**. Automated builder is currently stopped; use direct audited GitHub commits instead of claiming autobuild results.

Recovered historical ZIP packages from the Library and checked that each is a valid ZIP, passes CRC, and contains the required filenames:

| Version | SHA-256 |
|---|---|
| v9 | `9843d0b6b5c77b9cecf586315a21e426602bb542603d7ef2e80d8bb1de0275d8` |
| v10 | `4c987a9dbf646bca074b22862d4abb2e9d5572fcca7475e2d3be25b50d7de7b9` |
| v11 | `b3019b6142cd65e631efa5ca6fbe38865358f96a1b770e8dd7f197f7c06c31c9` |
| v12 | `ce14d03a1afb976a71b4dc72fb8620142bf2f19f42e4471776f9f0b4a40e7ea1` |
| v13 | `0f91f97161f320bdc902ccad8c81cd77db05bb41fff583a730804d57b83d1e01` |
| v14 | `69d2d1ff4c4f530b5d1b08dd19758e090b97d64c205ecdbba30511478dfb08ac` |

Reproduction tool: `packages/oorexx_rc_executable_tree/tools/verify_release_archives.py --directory /path/to/archive-directory`.

**Qualification boundary:** this proves archive integrity, not verified ooRexx execution, full Windows semantic compatibility, or upstream corpus coverage. The recovered actual source archives are locally available, but the historical parser and class source remain to be individually imported and verified on GitHub.

Critical deployment priorities (Rasen Falcon website, native HTTPS, SMTP/IMAP, LDAP and XTP MI↔MU) belong to their own lanes. This Windows resource-tree lane does not deploy or modify those services; keep its progress scoped and report blockers without hijacking their ownership.


## 2026-12-12 — r13938 qualification and code restoration

The user supplied `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb`. Extracted and invoked its own `rexx` interpreter with matching `LD_LIBRARY_PATH` and `REXX_PATH`.

Verified local execution with the historical Library ZIPs:
- v9 `test.rex`, `test_append.rex`, `test_reject.rex`: 3/3 PASS, exit 0.
- v10 `test_projection.rex`: PASS, exit 0. Both Windows and Wire snapshots use the same tree; dispatch, dynamic `onClick`, and serialization reconstruction pass.
- v11 `rc_to_json_v11.rex resource.rc`: PASS, exit 0, ten resources. JSON differs from prior fixture only at the `source` provenance path.
- Full estate emulator: not yet executed. Autobuilder result: not yet received. Do **not** label as estate PASS.

GitHub restoration on branch `feature/windows-rc-executable-tree-qualification`:
- `src/RcExecutableTree.cls` imported from recovered v10 ZIP, commit `31ff698a2866d336f762f51c19dae5bd3cb0473b`.
- `src/RcRendererProjection.cls` imported from v10, commit `f009867a5e172159c1e381acdab895723950973d`.
- `tests/test_projection.rex` imported from v10, commit `abf7a043322313ae075a3ce4489ca9367439da41`.
- `docs/ESTATE_R13938_QUALIFICATION.md` records commands, source checksums, and limitations.
- Exact SHA-256 for original v10 `RcExecutableTree.cls`: `a8ca048723d6c8ec7e5b3dc55e3464ca29eb5e628b297ad5fc9d9e45eb1bfaf7`.

Rasen Falcon communications: `REQ-00010943` to CODEX-PC requests **test-only** Autobuilder/estate emulator qualification with r13938, and `REQ-00010945` informs CLAUDE about delivered source and coordination with competing PR #146. Those requests are asynchronous coordination, not evidence of actual execution.

**Next:** import v11 source parser and original .rc regressions into Git; run full 26-source corpus and compiler differential stage D. Reconcile ooRexx replacement tooling from CLAUDE's PR #146 rather than overwriting it. Stage-D tests must not depend on Python by default.


## 2026-12-12 (later) — real v11 parser and qualification entrypoint committed

The **original** v11 Windows RC parser was recovered from `oorexx_windows_rc_v11.zip` and committed verbatim:
- `packages/oorexx_rc_executable_tree/src/rc_to_json_v11.rex`
- Source SHA-256 `a808c2244e4463e9a8493fa4db4251677aa80da7ddd2f2e1535a4a433701ee0e`
- Git commit `b2e916cc6d7c92ed90b301c7c51840f7793a3a3b`.

New repo-local entrypoint:
```sh
sh packages/oorexx_rc_executable_tree/tests/qualify_r13938.sh \
  /path/to/oorexx-5.3.0-13938.ubuntu2404.x86_64.deb
```
Files `fixtures/resource.rc`, `fixtures/resource.h`, `tests/test_parser_v11.rex`, `tests/qualify_r13938.sh` are Git-published. Entrypoint extracts the exact user-supplied deb in a disposable temporary directory, sets native ooRexx library and package paths, executes renderer projection test and parser, then verifies the ten recognised resource families using ooRexx only. It requires dpkg-deb, realpath, mktemp, and POSIX sh; no Python or runtime substitute.

**Executed locally on 2026-12-12:** projection PASS, parser emitted ten resources, parser assertions PASS, all process exit codes 0. The entrypoint explicitly states that native test success does **not** equal estate-emulator execution. No compiler differential or 26-full-file qualification was performed in this increment.

Qualification ZIP stored at Library `/Alchemy/WindowsRC/windows_rc_r13938_estate_qualification.zip`, SHA-256 `893451b12154eaa6f3006d10c213886d97ba6e444ecc6ed33ba3472ab99dec2a`.

The CODEX-PC reply to Rasen request REQ-00010943 states native projection PASS but Autobuilder/estate blocked by missing integration manifest/scenario. This new entrypoint closes the native-command gap, but an estate emulator scenario and documented Autobuilder action still require verification. Do not claim an Autobuilder commit before a returned build receipt.

PR #146 from CLAUDE replaces Python qualification tooling with ooRexx. Preserve it; these restored parser/fixtures are additive, on PR #15, with no conflict resolution or merge implied.
