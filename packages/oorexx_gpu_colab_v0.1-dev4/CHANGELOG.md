# Changes

## 0.1-dev4 — 2026-12-03 (Claude, Opus 5.5)
Architecture: Tom Dyer.
- First live runs (CODEX-PC): ChatGPT's examples/named_session_canary.rex (and _foreign) used `use strict arg`, which fails from a command line (Error 40.3); one T4 session was created and stopped, nothing computed. Now `parse arg`, with a usage line.
- tests/run.sh keeps PYTHONUSERBASE on the real user site when it moves HOME to a scratch directory: on Tom's PC google-colab-cli is a pip --user install and the stand-in test could not import it.
- test_live_standin.rex runs the named-session example as the live brief runs it (34 assertions).
- FIXTURE behaviour `crash`: proves the worker releases the session after an unexpected condition (test_provider.rex, 58 assertions). Closes the gap named in 0.1-dev3.

## 0.1-dev3 — 2026-12-03 (Claude, Opus 5.5)
Architecture: Tom Dyer.
- tests/test_live_standin.rex + tests/standin/sitecustomize.py: the LIVE path end to end through the real bridge and real google-colab-cli, with only Google's client and the VM stood in (30 assertions). SKIPPED without the bridge.
- Fixed `.DateTime~now` (no such method) in ColabUpstreamTransport and ColabForeignTransport quota (ChatGPT's code, found by the stand-in).
- Fixed None-from-the-bridge (.nil) in ColabSessionControl allocate.
- Output text written as Rexx numbers (19, not 19.0), as oorexx_gpu_intel does.
- Failed allocation: endpoint from the session store or from the account's assignments before/after; confirmed only with proof; SUSPECT_ENDPOINTS reported, never unassigned automatically. colab_control.rex release and reap use the same rule. A worker condition after allocation still releases the session.
- Fixture behaviour `orphan` and five more provider assertions.

## 0.1-dev2 — 2026-12-03 (Claude, Opus 5.5; owner from this version)
Architecture: Tom Dyer.
- The missing authority, natively: ColabGpuProvider on oorexx_gpu_provider_kit; ColabSessionControl allocates through google-colab-cli's own `new` and releases with confirmation against the account's assignments (direct unassign when the CLI's stop does not take); replaces the estate runner oorexx_colab_job.
- bin/colab_worker.rex: session name recorded before allocation; release always attempted; SUCCEEDED only with a confirmed release.
- bin/colab_control.rex: release, usage, reap (never touches a session it did not start).
- Inputs as exact canonical FLOAT32 bytes (torch.frombuffer) instead of decimal literals; `v+0` coercion removed; output returned as values and as the VM's bytes and cross-checked.
- FLOAT64 refused until it has a receipt check.
- ChatGPT's fixture transport moved into src/ColabFixtures.cls (labelled fixture), with ColabFixtureControl.
- Tests: test_provider.rex (lifecycle, FIXTURE), test_release_library.rex (real colab_cli stop).

## 0.1-dev1 — 2026-12-03 (ChatGPT)
- Library-level Colab transport through the ooRexx/Python bridge; resident-object kernel; matmul operation; 39 fixture assertions.
