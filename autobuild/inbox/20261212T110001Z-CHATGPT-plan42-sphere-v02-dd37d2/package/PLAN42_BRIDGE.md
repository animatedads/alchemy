# Plan42 / Alchemy / RX2CPP estate qualification (12 December 2026)

**Lane:** `plan42-alchemy` on authenticated Rasen Falcon. RX2CPP's internal compiler is separately owned by the `rx2cpp` lane. Architecture: Tom Dyer. Test adapter/code: ChatGPT (GPT-6).

## Current measured evidence

The user-supplied ooRexx 5.3.0 r13938 (build 10 December 2026) was extracted and run without installing system packages. The AlchemyPlan42Service native façade ran with an injected, inert ExternalCall transport; its arguments, refusal paths, JSON decode and malformed-response refusal were tested. A pure ooRexx JOB with `init/steps/compute/zero/add/report` passed five independent semantic checks and is suitable for the Grid Emulator dev17 JOB ABI. 68 Python regression tests passed, one conditional absent-interpreter test skipped, and Python compilation checks passed.

## Corrections to dev6

- The service explicitly `::requires 'external/ExternalCall.cls'`, avoiding unresolved `.ExternalCall` references across ooRexx package boundaries.
- The historic bundled transport does not require `BusinessRulesMonitor.cls` merely to load. Runtime business rules remain injected separately through its container.
- Ambient `rexx` on PATH must not select the ooRexx emitter for Python/Bash/Regina by default; canonical Python generation remains deterministic.
- The legacy native emitter can return success with `/* ... not implemented ... */` output. The bridge refuses these placeholders before replacing an accepted artifact; native Python output additionally receives syntax-only validation.
- The Grid Emulator dev17 scenario under `tests/estate_emulator/plan42.scn` requests UK-resident placement and a live MI kill. Its full estate run is **required for acceptance but NOT RUN** in the source environment. Use `REPO_ROOT=<full alchemy checkout> bash tests/estate_emulator/run_emulator.sh` on the estate. The runner requires an actual `GRID SCENARIO PASS`, a UK-resident job PASS and no refusal. No mock Grid Emulator receipt is accepted.

## Non-claims and boundaries

Nothing in this candidate authorises deployment, RPC calls, mail/LDAP/HTTPS/XTP access, `CODELET:DEFINE`, Runtime Registry publication, or class hot replacement. The RX2CPP source pin remains `9047f0e` from 15 October 2026; later GitHub commits have not been promoted by Plan42. No C++ differential or live native `.so` test was run. Both compiler and object inventory stay subordinate to interpreter and Alchemy source/identity authority.

**Recipe:** Source package root `bash tests/run_estate_qualification.sh` with `OO_ROOT`/`REXX_BIN` set for native r13938. Full Grid Emulator: `REPO_ROOT=/alchemy bash tests/estate_emulator/run_emulator.sh`; the second command must run on an estate checkout with emulator dev17 dependencies.
