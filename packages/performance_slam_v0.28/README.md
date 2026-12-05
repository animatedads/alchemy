# Performance SLAM v0.28 — real learner integration

Architecture: Tom Dyer. Learner v0.2.5: Claude (Opus 5.5). Engine adapter,
expression matching and qualification: ChatGPT.

This additive package bridges the Learner's actual private retained NPZ
captures and gesture windows to the existing v0.17 X Bot IK retargeter and
v0.27 semantic performer. No source media, private identity key, captions,
landmarks, learned motion tensor, or profile-specific data is in Git.
The source cohort from a feedback recording is not a production profile.
AN and WT were deliberately not supplied and are not processed.

## Local prerequisites

- Source archive retained by the Architect; Learner v0.2.5 from its
  independent Autobuild artifact, ooRexx 5.3.0, json.cls, and Josep Maria
  Blasco's upstream in-process python.cls with NumPy.
- C++17, Node.js (Playwright and Chromium for browser tests); frozen v0.23
  hydrated fixtures, v0.25 prepared character overlay, v0.27 baseline.
- This run built the ooRexx source at c0188e0744c1803ee95abce50b72fe4df42f0225
  and upstream bridge at bd54d66af487ab64fcad966c5abb70558678d418. The local
  portable Python distribution reports an unrelocated LIBDIR; a local
  metadata-only probe wrapper corrected that path. NumPy 2.3.5 ran
  in-process. No detached Python implementation was substituted for
  Claude's learner, retargeter or composer. A git checkout without SVN
  metadata prints r0; the source revision, not that banner, identifies it.

## Import and test

1. Copy the supplied private work tree into the learner's local workspace,
   configure only received channels/performers (keep feedback/private
   sources private), then run Learner `rexx bin/learn.rex learn <channel>`.
   Never run ingest/fetch, or forget, to reconstruct a transfer.
2. Create a local config (never commit) with these keys:
   `work` (private work folder), `library` (one opaque p-reference
   library), `profile` (opaque p-reference), `performer` and `channel`
   (private IDs from the owner), `suffix` (empty for single full-frame
   capture or the exact recorded suffix), `outputDir` (fresh local
   directory), and `calibration`, `names`, `mapping` (absolute paths
   to v0.14/data/body_calibration.json, frozen_metadata.json,
   facecap_mapping.json). Reject missing, orphaned or withdrawn inputs.
   With Learner src/vendor on REXX_PATH:
   
       ./adapt_profile.sh /path/to/private-config.json

3. Adapter: inspect original shot-local measurements. Assign unique,
   monotonically ordered observed face samples to 40 ms engine times;
   <=34 ms timing delta addresses irregular 33/67 ms source sampling,
   not face interpolation. At every 80 ms body time require finite pose,
   visible shoulders, elbows and wrists (>=0.55), valid arm geometry;
   retain the longest uninterrupted run of at least five pairs.
   Observed hands require finite 21-point directions, independently
   confirmed nearest wrist and an unambiguous spatial match; missing
   hands stay missing. Require >=0.22 of all possible hand-sides.
   Recompute hand shape on retained observed sides. Provenance preserves
   original learner ID, opaque source/shot, and actual sample times in
   local admission/JSONL files. Old limb IK may estimate missing hands
   at playback; those estimates are *never* counted as observations.
   The original FK audit recomputes canonical shoulder-relative traits.
   No new samples are manufactured.
4. Select one adapted cohort and its **same-profile** learned expression
   library, without mixing it into the previous 100-clip pool:

       ./rebuild_trial.sh /path/to/adapted /path/to/expression_library.json

   Source event matching is an authored-channel coactivation proxy, not
   a detector of emotional meaning. It uses distinct compatible speaking
   events and preserves authored signs, adjusting only existing permitted
   expression deltas with bounded amplitudes and onset/release times.
   Jaw/mouth articulation channels remain protected exactly, except
   the independent smile/frown/dimple corners. Audio and transcript stay
   the same as v0.27. Learned visemes are not activated: these small
   cohorts have sparse or all-phone-labelled data.
   Run native collision and rate guards before any browser playback.
5. Rebuild v0.27 with its unchanged script; prepare v0.25 with the
   authorised local stock assets and hair, then:

       ./prepare_player.sh
       node tests/qualify_trial.cjs player report /path/to/adapted/traits.json

   Set CHROMIUM_PATH or SPARTICUZ_MODULE as required. CAPTURE=1 and
   FIRST_FRAME/LAST_FRAME optionally capture A/B frames. The comparison
   uses identical face/body/hair/audio assets, with v0.27 frozen motion
   versus v0.28 new cohort. The new cohort is deliberately independent,
   so quality is not directly a measure of improvement over the old
   100-clip collection. Do not infer identity, fluent signing or emotional
   accuracy from these tests.

`code/curate_expression.rex` removes source words and retains only
opaque provenance, measurements and event timing for an engine-only
private handover. Never publish the generated data. Keep the learner's
private key separately on the authorised machine for deletion requests.

## Executed evidence

The actual delivered subset reconstructed 94 learner gesture candidates,
6,160 expression events, 28.97 minutes across four cohorts. The two
movement-bearing cohorts admitted 8/14 and 14/80 through the canonical
capture adapter and IK/FK audit. The other two are not motion pools. See
`evidence/cohort_admission_summary.json` (aggregate only).

The commentary-only 14-clip trial, compared with the existing 100-clip
v0.27 baseline, selected 10 distinct clips across 14 cues, matching 12/14
desired hand shapes, and 14 distinct speaking expression events. All
735 actual player frames have zero collision hits and full hand visibility;
21 protected articulation channels x 735 frames = 15,435 exact audio values.
All rate caps passed, max hair-attachment relative matrix error < 3e-14,
and the browser reported no errors. See `evidence/browser_qualification.json`.

**Keep v0.27 as production baseline.** Actual mean wrist-peak distance to
authored accent increased from 223.57 ms to 449.29 ms, compared with
planned 62.78 ms versus 95.51 ms. This new isolated cohort is much smaller
and less balanced. It demonstrates real integration, not superiority.
No learned visemes enabled or naturalness claimed. The larger omitted
cohorts are necessary for the planned diversity comparison.

Three isolation regressions passed: wrong opaque profile rejected,
withdrawn profile rejected, cross-profile expression mix rejected.
Use `node tests/test_isolation.cjs private-config.json /path/to/adapted`
after the first successful trial config. It uses temporary copies only.
