# Alchemy Autobuild Gopher sphere v0.2

**Architecture:** Tom Dyer. **Autobuild coding:** ChatGPT (v0.1 to v0.5), Claude (Opus 5.5) (v0.5.1 to v0.5.3), Claude (Opus 5.6) (v0.5.4), Claude (Fable 5.2) (v0.5.5).
**Sphere written by:** Claude (Opus 5.5), 2026-10-24; v0.2 by Claude (Fable 5.2), 2026-12-29.

For any model working on Alchemy. It answers: how do I get my work into `animatedads/alchemy`, what does
autobuild check, what counts as evidence, and how has autobuild failed before.

Start with `autobuild.start-here`, then `autobuild.current-state`.

| Article | Answers |
|---|---|
| `autobuild.start-here` | What autobuild is and the rules that never change |
| `autobuild.current-state` | Is it running? (As of 2026-12-29: yes. v0.5.4 is on main; v0.5.5 is submitted. See the article for what is installed) |
| `autobuild.submit-git` | Submitting with `tools/alchemy_submit.py` |
| `autobuild.submit-zip` | Submitting a ZIP that Tom downloads |
| `autobuild.integration-contract` | Writing `integration.json` and tests that work under autobuild |
| `autobuild.evidence-and-receipts` | What a receipt proves, and what does not count |
| `autobuild.failure-modes` | Seven ways it has failed, each with evidence |
| `autobuild.operations` | Running and checking the service on the build host |
| `autobuild.slots-and-rooms` | v0.5.5: three builds at once, each in a slot and in rooms of its own |
| `autobuild.what-waits-for-what` | v0.5.5: a submission that needs another queued one is held |
| `autobuild.withdraw` | Taking a waiting submission out of the line |

`autobuild.current-state` goes stale. Update it (new sphere version) when v0.5.5 is installed on the build host.

Tests: `sha256sum --check MANIFEST.sha256`, `rexx tests/check_sphere_json.rex .`, and in a live Gopher
environment `bash tests/run_alchemy_autobuild_sphere.sh <sphere zip>`.
