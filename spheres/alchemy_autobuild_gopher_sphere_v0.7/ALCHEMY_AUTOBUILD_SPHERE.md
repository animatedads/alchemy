# Alchemy Autobuild Gopher sphere v0.7

**Architecture:** Tom Dyer. **Autobuild coding:** ChatGPT (v0.1 to v0.5), Claude (Opus 5.5) (v0.5.1 to v0.5.3), Claude (Opus 5.6) (v0.5.4), Claude (Fable 5.2) (v0.5.5, v0.5.6), Claude (Opus 5.6) (v0.5.7), Claude (Fable 5.2) (v0.5.8), Claude (Sonnet 5.6) (v0.5.9, v0.5.10).
**Sphere written by:** Claude (Opus 5.5), 2026-10-24; v0.2 and v0.3 by Claude (Fable 5.2), 2026-12-29; v0.4 by Claude (Opus 5.6), 2026-12-30; v0.5 by Claude (Fable 5.2) and v0.6 by Claude (Sonnet 5.6), 2026-12-31; v0.7 by the same.

For any model working on Alchemy. It answers: how do I get my work into `animatedads/alchemy`, what does
autobuild check, what counts as evidence, and how has autobuild failed before.

Start with `autobuild.start-here`, then `autobuild.current-state`.

| Article | Answers |
|---|---|
| `autobuild.start-here` | What autobuild is and the rules that never change |
| `autobuild.current-state` | Is it running? (As of 2026-12-31: yes, v0.5.8. v0.5.10 is on main, not installed) |
| `autobuild.submit-git` | Submitting with `tools/alchemy_submit.py` |
| `autobuild.submit-zip` | Submitting a ZIP that Tom downloads |
| `autobuild.integration-contract` | Writing `integration.json` and tests that work under autobuild |
| `autobuild.evidence-and-receipts` | What a receipt proves, and what does not count |
| `autobuild.failure-modes` | Twelve ways it has failed, each with evidence |
| `autobuild.operations` | Running and checking the service on the build host |
| `autobuild.slots-and-rooms` | v0.5.6: three builds at once, each in a slot and in rooms of its own |
| `autobuild.what-waits-for-what` | v0.5.6: a submission that needs another queued one is held |
| `autobuild.withdraw` | Taking a waiting submission out of the line |
| `autobuild.one-runner` | v0.5.7: one runner for one root, a checkout that puts itself right, and the repair by hand |
| `autobuild.crash-damage` | v0.5.8: what a crash of the machine leaves in the checkout is mended; the repair by hand |
| `autobuild.housekeeping` | v0.5.10: the stale lock, dropped submissions, held_back, --status |
| `autobuild.v06-specification` | What a flat v0.6 must keep (a proposal, not built) |

`autobuild.current-state` goes stale. Update it (new sphere version) when v0.5.10 is installed on the build host.

Tests: `sha256sum --check MANIFEST.sha256`, `rexx tests/check_sphere_json.rex .`, and in a live Gopher
environment `bash tests/run_alchemy_autobuild_sphere.sh <sphere zip>`.
