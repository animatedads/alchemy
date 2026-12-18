# X.25 dev4 — estate emulator contract, Autobuilder evidence and ownership

**Architecture:** Tom Dyer. **Coding, tests and this sphere:** ChatGPT GPT-6. **Date:** 12 December 2026.
**Lane:** `x25-gateway`. **Status:** `AUTOBUILD_SUBMITTED`, **not** `AUTOBUILD_PASS`.

## Source and purpose

A versioned successor to `packages/oorexx_x25_v0.1-dev3` is staged for Autobuilder publication as `packages/oorexx_x25_v0.1-dev4`, not yet merged to main. All previous user-space PLP/LAPB classes remain unchanged in the dev4 submission. Added `estate/X25EstateJob.cls`, whose ordinary ooRexx object methods match the verified `rexxos_grid_emulator_v0.1-dev17` job contract: `init(data,rows)`, `steps`, `zero`, `add(a,b)`, `compute(k)`, `report(total)`. Each step processes a bounded synthetic X.25 DATA record, uses a fresh DTE/DCE link/HDLC model, verifies exact binary Q/M and RR response and yields a replayable additive receipt. It does not own RTO2 journals, MI/MU placement, LDAP, secrets or route authority.

The grid scenario `tests/estate/x25_residency.scn` introduces UK and US MUs, a two-part UK-RESIDENT job, a live kill after one step, backup promotion expectation, a forbidden US residency probe, and an explicit no-unlawful-storage audit. It runs through the **existing** dev17 grid emulator, not a homegrown emulator. The runner `tests/run_emulator.sh` requires `ALCHEMY_REPO_ROOT` and sets `GRID_CLOCK=VIRTUAL`. No full estate tree is available in this isolated ChatGPT local runtime: the grid gate is **NOT_RUN here**.

## Verifiable submission

- Autobuilder branch: `autobuild-submit/20261212T104918Z-CHATGPT-oorexx-x25-v0.1-dev4-021164`
- Package commit: `aeb037d3c48604b6ae725aa8ba79d3779948b3e0`
- Ready-marker commit: `9e7999f1734a86b02dbf9f8e7f555a24c33a4107`
- Ready: `autobuild/inbox/20261212T104918Z-CHATGPT-oorexx-x25-v0.1-dev4-021164/ready.json`
- Anticipated receipt: `autobuild/receipts/20261212T104918Z-CHATGPT-oorexx-x25-v0.1-dev4-021164.json`
- `integration.json` schema `alchemy.autobuild.integration/0.3`; mandatory tests `bash tests/run.sh` and `bash tests/run_emulator.sh`. Only the Autobuilder may promote the destination source tree after both pass.

## Executed evidence and limitations

The supplied `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb` was unpacked without system installation; `rexx -v` confirms 5.3.0 r13938 built 10 December 2026. Nine actual ooRexx script tests **PASS** locally, including six inherited PLP/LAPB checks, replay and commutative aggregation of 12 DATA records (77 PLP octets, FCS sum 499088), hostile input refusal and a `.Package~new` loader test. No mock success or unavailable-system skip is counted. Running the exact emulator script without `ALCHEMY_REPO_ROOT` returns 77 `NOT_RUN`. An Autobuilder PASS receipt is **not present at the submission checkpoint**. A Git branch is `SOURCE_PRESENT`, not qualification.

The X.25 implementation remains a limited modulo-8, user-space **laboratory model**. Do not claim native XOT TCP/1998, physical LAPB/LLC2, full PLP/SVC/PVC/PAD, D-bit delivery commitment, production auth, live GatewaySession, deployed MU↔MI, LDAP/HTTPS/mail/website access or application-side effect exactly-once semantics. Native XTP and its DIAG allocation remain the XTP owner's source. Existing estate policies and placement authority are not changed.

## Work continuation

1. Read the Autobuilder receipt and logs before marking dev4 accepted; if there is ERROR/FAIL, inspect and resubmit with a *new* submission id. Do not alter this immutable submission.
2. If the emulator job fails, inspect `rexxos_grid_emulator_v0.1-dev17` source/scenario and correct the binding or fixture, not the emulator owner code.
3. After qualification, design a carrier-neutral live XOT TCP adapter only under a separate SocketProvider/gateway admission gate and independent peer tests.

**Architect:** Tom Dyer. **Implementation, test and note:** ChatGPT GPT-6. **Self-score:** 8/10 for executable r13938 and correct Autobuilder submission; full estate acceptance remains unverified.

## 12 December 2026 — provider API exact-source archive verification

The provider API fallback did not change any application logic but the staged text-reader omitted a final newline from each source file. The immutable Autobuilder branch is intentionally unchanged. The **exact submitted source snapshot** is available in the ChatGPT Library as `/oorexx_x25_v0.1-dev4-submitted-source.zip`, SHA-256 `931c553c737a376b2c7a8d3d4ddc60f18aacadf76494dd482af5572185f6f70f` (20 files). All **20 Git blob SHA-1 values** on the submission branch were compared to the same 20 exact local submitted-source mirror files and matched. All nine ooRexx r13938 tests were rerun against that exact mirror and passed. The earlier `/oorexx_x25_v0.1-dev4-autobuild-candidate.zip` (`021164...`) is a pre-stage source artifact with final newlines and is **not** the byte-exact committed snapshot. The lack of a real emulator run or Autobuilder receipt remains unchanged; neither source-hash parity nor local interpreter success establishes acceptance.


## Autobuilder acceptance verified 18 December 2026

The immutable dev4 submission was processed successfully. The Git receipt records `PASS` and publication to `packages/oorexx_x25_v0.1-dev4`. Earlier pending statements above describe the 12 December submission checkpoint and are superseded by this receipt.

- Receipt: `autobuild/receipts/20261212T104918Z-CHATGPT-oorexx-x25-v0.1-dev4-021164.json`
- Run: `20261212T111302Z-5e8fc68b42ef-35455eaf`
- Result: `autobuild/results/20261212T111302Z-5e8fc68b42ef-35455eaf/result.json`
- Tree SHA-256: `5e8fc68b42ef706122a6cd01b5e5800ce2f2199aa0644e944caf8fe127532c59`
- Both mandatory commands returned 0. The core log records nine suites PASS. The dev17 grid log records promotion of X25.P1 from committed step 1 to MI3, refusal of the US residency probe, zero UK-RESIDENT items on non-UK MIs and zero stale epoch commits. The final result is `X25_FRAMES=12 PLP_BYTES=77 FCS_SUM=499088` and `GRID SCENARIO PASS`.

Acceptance covers the synthetic workload on the virtual-clock emulator. The log notes that the required classes run outside the MI security manager because the scenario has no grant. Live transport, authenticated gateway operation and production commissioning remain unqualified.
