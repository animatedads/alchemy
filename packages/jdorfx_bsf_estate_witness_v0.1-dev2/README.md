# JDORFX/BSF estate evidence witness v0.1-dev2

Pure ooRexx 5.3 service to run inside RTO2 Grid emulator v0.1-dev18 MI processes. No Java launch, no external network calls, and no authority to grant production acceptance. Its state can be checkpointed and restored; recorded claims are idempotent, conflict-refusing and marked CLAIM_ONLY. The added `REPORT` command provides a deterministic state snapshot without promoting an assertion. State setter rejects noncanonical checkpoint counters.

Architecture: Tom Dyer; implementation: ChatGPT (GPT-6).

## Split qualifications

* `bash tests/run_unit.sh` runs the service under the **available** ooRexx 5.3.0 interpreter, reporting the exact revision. This is a compatibility test and can pass on the Autobuilder host's older interpreter. It is NOT evidence that bug #2116 is fixed or JavaFX works.
* `bash tests/run_estate.sh` requires `REPO_ROOT` (Autobuilder exports `ALCHEMY_REPO_ROOT`), executes the **real** Grid dev18 process-mode kill-site scenario and fails if its dependency is absent. The grid itself owns MI, failover, journaling and residency.
* `OO_ROOT=/path/to/extracted/usr/local bash tests/run_native_r13938.sh` runs only under exactly ooRexx 5.3.0 r13938, forces GC in an invalid-argument native call and checks CheckCondition=1, survival and SYNTAX 88.922. This was independently run locally on the supplied `.deb`. **Not** an Autobuilder gate on a host still at r13196.

The Autobuilder `integration.json` has two gates: ooRexx source unit and a genuine Grid dev18 process-mode scenario. A PASS receipt qualifies these declared gates **only**. It does not establish runtime admission for BSF4ooRexx850, JDORFX graphics or the separate r13938-native proof. The previous v0.1-dev1 failed receipt is retained and is not relabeled.

The native r13938 regression is still a mandatory, separate future admission prerequisite. Please do not alter the interpreter version check in `tests/run_native_r13938.sh`.
