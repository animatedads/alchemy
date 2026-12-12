# SPEAR v0.1-dev3 — acoustic profile selection

Architecture: Tom Dyer. Implementation: ChatGPT. Source-only research; private data excluded.

## Problem and decision

Choose an acoustic recognizer for an unlabeled English audio segment from
a bank of speaker-trained experts, including previously unseen voices.
This is selecting the best acoustic model, not establishing the speaker's
personal identity. The profile key is an internal opaque key. Never claim
that two voices belong to the same person. Do not use face, captions,
speaker name, filename, transcript or the evaluation answer as a router input.

Use the exact common phone inventory of the shared decoder lexicon. A
candidate with incomplete coverage, inadequate per-phone frame count,
missing duration data or an unsupported duration is excluded, not rewarded
for modelling an easier subset. Pooled model must cover the inventory.
Copy models and lexicon at construction to prevent post-freeze mutation.
Each phone follows the existing diagonal Gaussian. The native router uses
equal phone priors:

  score(expert) = mean over sampled frames of
      -log[(1/P) sum over phones exp(-NLL(frame, phone, expert))]

NLL omits the common dimension-dependent Gaussian constant, as in dev2.
Computing logsumexp relative to the smallest NLL avoids underflow.
Using equal phone priors makes scores comparable; using a mixture rather
than a transcript hypothesis reduces, but does not eliminate, differences
due to linguistic content. MFCCs alone are susceptible to microphone,
environment, emotion, phonetic composition, and speech style. This
prototype does not do VAD, diarization, overlap handling or voice biometrics.

Evaluate every admitted expert on deterministic uniformly spaced frames
(up to the configured 256-frame ceiling). Rank by low score. Require:
- at least minFrames of input;
- minPhoneFrames for every needed phone in all candidates;
- best score no larger than the frozen absolute maxCost;
- positive minGain improvement over equally trained pooled control;
- positive minMargin separation from second best.
No runner-up means pooled; ties or uncertainty mean pooled; OOD means
pooled. Pooled fallback is not a guarantee of accurate text. A decoder
failure is still scored as a rejection, never silently removed.

Reason codes: TOO_SHORT, NO_ELIGIBLE_EXPERT, OUT_OF_PROFILE,
POOLED_PREFERRED, NO_RUNNER_UP, AMBIGUOUS, EXPERT. Policy has no defaults;
the development owner must select explicit parameters. Policy is a
versioned one-record TSV, not an authority record. Save exact hashes of
policy, lexicon, expert model bank and corpus split before evaluation.

Bounds: 6000 feature frames, 256 sampled frames, 256 phones, 4096
candidate profiles. CPU-native Gaussian reductions avoid GPU launch and
tensor transport for small batches. This is exhaustive O(profiles x phones
x sampledFrames x 13), not a scalable nearest-neighbor index. Beyond the
bounded envelope a subsequent increment must profile/qualify a shortlist
method and measure missed-best risk on development. Do not silently truncate.

## APIs

```rexx
/* Example parameters are explicit placeholders; use your dev-calibrated policy. */
policy=.SpearRoutePolicy~new(20,128,8,1,2,50)
policy~save("routing_policy.tsv")
policy=.SpearRoutePolicy~load("routing_policy.tsv")
/* pooled and experts returned by SpearTrainer from approved train rows */
router=.SpearProfileRouter~new(pooled,experts,lexicon,policy)
decision=router~route(frames)
say decision["PROFILE"] decision["REASON"]
answer=router~recognize(frames)
say answer["TEXT"]
::requires "lib/profile.cls"
```

route returns a fresh Directory (PROFILE, REASON, FRAMES, SAMPLED, SCORES,
BEST, BEST_COST, MARGIN, GAIN, POOLED); .nil for undefined values. PROFILE
is @POOLED or an opaque eligible expert key. inventory reports excluded
and eligible keys and the required phone list. selectedModel(profile)
returns a deep snapshot for separately admitted emission computation.
recognize decodes with the frozen model and shared lexicon. It emits
no external requests. Keep per-expert scores internal; they are not
identity probabilities or calibrated confidence. Use the same lexicon
with the optional GPU emission adapter for a selected model.

## Synthetic protocol

The separate routing corpus is generated with seed sequence starting at
92000, six train recordings, six development recordings, and eight test
recordings, with different unseen development and test keys. Different
frequency shifts produce two synthetic acoustic families and a deliberately
different third one. Artificial tones are not human speech.
The policy is fitted on development scores only: half the smallest
positive gain and margin, midpoint between the largest in-family and
smallest OOD best score. The fixture writes and reloads the policy and
saves models before extracting test features. It emits predictions without
reference text as an argument, then uses test labels for checks/scoring.

See evidence/dev3_profile.txt. 6/6 intended acoustic matches and 2/2
out-of-profile fallbacks. Both pooled and routed arms have 5/24 word errors
(20.8333% WER), all on out-of-domain clips. No recognition advantage.
The fixtures are transparent reproducible tests, not a sealed independent
scientific benchmark. The 256-profile scaling check deliberately replicates
two artificial models; ties must remain ambiguous. Wall timing is local only.

## Real corpus protocol

Face-derived speaker-turn labels can give audio-independent training
attribution, but jaw movement can be wrong for laughter/crosstalk and is
not ground truth. Use reviewed clean single-speaker segments; preserve
independent recording groups, source and derived digests, source intervals,
language, consistent phone alignment inventory, transcript provenance,
confidence/verification, and original permission. Use pseudo-keys for
traceability and removal. Rebuild the pooled model when a source is revoked;
deleting an expert file alone is insufficient. Derived model weights,
features and score logs inherit data restrictions.

Claude's REQ-00008289 offered two podcast turn timelines and a total of
206,473 attributed speech phones. REQ-00008291 corrected the audio
availability: the originals were deleted under Tom's tidy rule.
Turn metadata alone is not a usable acoustic training corpus.
No second download, no retention change, no real audio import, and no
external sharing occurred. Use future approved segments retained under
an explicitly authorized retention policy, or an independently approved
local corpus. Neither is available in this sandbox as of this increment.

Real WHAT? evaluation must freeze thresholds on independent development
speakers and recordings, keep holdout references inaccessible to trainer/
recognizer, and compare routed and pooled arms plus Whisper on exact
same evaluation segments, report enrolled/unseen strata and coverage,
and measure paired uncertainty. Include failed files, reject counts and
speaker-level WER. Run other data-volume tiers using identical
speaker/recording groups and compute budget. Only real approved data
can answer the core research hypothesis.
