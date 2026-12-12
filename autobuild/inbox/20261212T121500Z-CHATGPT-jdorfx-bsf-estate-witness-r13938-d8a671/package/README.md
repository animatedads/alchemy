# JDORFX / BSF4ooRexx estate witness v0.1-dev1

Architecture: Tom Dyer. ooRexx implementation/qualification: ChatGPT GPT-6, 12 Dec 2026.

Purpose: verify a specific native interpreter error/GC regression on **ooRexx 5.3.0 r13938**, plus give RTO2 Grid MIs an administrative, evidence-only readout of BSF/JDORFX qualification. **No BSF/JDORFX actual runtime tests are claimed; no JavaFX runs in an MI.** A JavaFX GUI must be qualified separately on a graphics-capable host.

The `.deb` shipped by the architect is a runtime prerequisite, not vendored. Extracted prefix is the package's `usr/local/` directory (or install to `/usr/local`). On the author's qualification host it reported `Open Object Rexx Version 5.3.0 r13938` built 2026-12-10. On Autobuilder, `OO_ROOT=/usr/local`; if the host lacks that exact interpreter, tests **fail**. They never silently fall back to another runtime.

`tests/run_local.sh` executes native API `gate.rex` against a small C++ EXTERNAL fixture that sends an invalid native call, forces GC, and checks immediate `CheckCondition=1`, `afterGC=SURVIVED`, and `SYNTAX 88.922`. This is a **LOCAL_PASS** of the historical #2116 reproducer, not evidence that every interpreter/BSF crash is fixed. The remaining runtime qualification is BRIDGE_NOT_RUN, JDORFX_NOT_RUN.

`src/JdorfxBsfEvidenceService.cls` is an actual ooRexx **estate MI service** with `handle`, `effects=NONE`, and string `state` getter/setter for checkpoint/failover. It accepts declarative SOURCE_PRESENT/LOCAL_PASS/NOT_RUN/FAIL claims with exact 64-lowercase-hex digest; duplicates are idempotent, conflicts fail closed. FIELD_PASS is denied and STATUS always says BLOCKED. This service cannot install a deployment, authenticate an external witness, verify that a test really ran, or transition into FIELD_PASS. It deliberately does **not** use shell, Python, Java or direct networking inside MI. The RTO2 emulator owns journaling, replay, epochs and UK zone placement.

`estate.scn` selects the actual `rexxos_grid_emulator_v0.1-dev18`, uses separate MI processes with a UK-resident service, kills London at a committed request, checks replay, duplicate response, split-brain audit and 12 in-order requests. The emulator is a pinned source dependency from `REPO_ROOT`, not reimplemented by a mock. 

Run locally:

```
OO_ROOT=/absolute/to/extracted/usr/local bash tests/run_local.sh
REPO_ROOT=/absolute/checkout OO_ROOT=/usr/local bash tests/run_estate.sh
```

The repo's canonical `tools/alchemy_submit.py` two-commit Git branch intake is used to submit this package through Autobuilder, with `integration.json` schema `alchemy.autobuild.integration/0.3`. Autobuilder publishes only after **both** declared tests pass; its receipt (not a test run here) decides integration. No existing v0.1 path is modified or overwritten.

Prior work: `packages/jdorfx_bsf_qualification_v0.1`; Gopher sphere `spheres/jdorfx_bsf_qualification_gopher_sphere_v0.1`. Important upstream interpreter issues: #2116 native argument/GC, #2104 nested traps, #2123 non-SYNTAX error propagation. The present fixture proves only the #2116 behavior under r13938. JDORFX source archive, compatibility matrix and actual JavaFX graphics tests remain missing.
