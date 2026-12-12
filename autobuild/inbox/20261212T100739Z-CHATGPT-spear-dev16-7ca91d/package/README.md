# SPEAR SLAM v0.1-dev16
Speaker-Profile Expert Acoustic Recognition

Architecture: Tom Dyer. Implementation: ChatGPT.
Source-only research prototype; publication of source approved by the
Architect. Private media, captions, speaker profiles, traces and real-recording
results are not distributed.

## New in dev15
- Released Topic Follower dev3 and actual Boston Crab 0.40 Reader ConceptStore.
- Exact live combat/marriage concepts (battle and betrothal, OEWN aliases
  00955670-n and 07242871-n) inside both competing timed object histories.
- No test-only import or extension for engagement. Retained Phonom dev4 and
  unchanged acoustic/lexical/semantic search; no new speech accuracy claim.

## New in dev14
- Continuous acoustic-event graph search: latent word boundaries, competing
  complete object paths, bounded lexical and semantic costs before beam pruning.
- Published Phonom dev4 and Topic Follower dev2; canonical concept references
  survive the native trie and timed recognition path.
- Independent timestamped evidence, expiring after 120 seconds; no predicted
  words are fed back as confirmation. Zero-topic and selected-only controls.
- Preserves acoustic timeline and seam eligibility; does not yet revise phone
  event boundaries or supply a new English speech accuracy claim.
  See docs/SEMANTIC_GRAPH.md.

## New in dev13
- Published Phonom dev3 native British English bridge, which considers all
  hard-compatible words before topic-aware top-K selection.
- Retained American lexical profile compatibility and native Topic Follower
  objects. Actual rolling phone/word-boundary integration remains experimental.
- Source-only Autobuilder manifest, synthetic qualification, private recording
  evidence excluded. See docs/PUBLICATION.md.

## New in dev12
- Native released Topic Follower dev1 + Phonom integration. Real
  LexicalForm, WordHypothesis, SenseHypothesis and TopicConcept objects,
  not the dev11 synthetic concept provider.
- A SPEAR history exports a native TopicSentence of TokenObservation
  objects; implicit Rexx concatenation and DO OVER work unchanged.
  Ambiguous or unknown concept slots remain .nil, with ranked alternatives.
- Isolated TopicSession replay from bounded, verified object evidence;
  separate bounded semantic ranking, never re-observing predictions.
  See docs/TOPIC_FOLLOWER_INTEGRATION.md and tests/run_follower.sh.
  This remains a word-span interface, not continuous audio integration.

## New in dev11
- Typed in-process concept graph, lexical sense, evidence, persistent branch
  state, observed word candidate, and speculative prefix forecast.
- Actual Phonom US/GB API adapter preserves homographs as separately ranked
  sense objects; no semantic state flattened into a prompt or transcript.
- Reference graph/provider qualification only, not a released trained Topic
  Follower dependency or a new end-to-end speech accuracy claim.
  See docs/TOPIC_OBJECTS.md and tests/run_topic.sh.

## New in dev10
- Explicit pinned Phonom dev2 British and retained US profiles.
- Temporary GB-to-existing-acoustic compatibility projection; full GB
  predictor remains intact. Q is not added to the learned inventory.
- Direct API checks against published Phonom dev2, separate GB and US
  experiments under the unchanged dev9 policy. See docs/BRITISH_COMPATIBILITY.md.

## New in dev9
- Real independently supplied Phonom SLAM dev1 integration, exact score
  parity against the original ooRexx API, unchanged acoustic learner.
- Bounded word-trie beam and conservative continuous phone projection.
  Phonom remains an independent dependency, not included in this archive.
- Development and retrospective evaluation plus explicit baseline
  controls; see docs/PHONOM_INTEGRATION.md.
  
## New in dev8
- Optional timed acoustic alternatives for each committed rolling event.
- Explicit score decomposition, one best local variant per canonical phone,
  top K plus the selected path if needed, and seam eligibility.
- Local ooRexx predictive support ranker with independent scores and
  bounded influence; no actual phonome predictor connected.
- Exact dev7 path parity on synthetic/retrospective recordings.
  See docs/PREDICTOR_HANDOFF.md and tests/run_hypotheses.sh.

## New in dev7
- 5 ms temporal feature clock evaluated over 120-second rolling audio
  contexts, 100-second displacement, and 20-second overlap.
- Train in recording context, assigning each pinned phone interval once
  by its midpoint. Compact, validated little-endian numerical statistics
  reduce learner overhead without storing raw audio in the model.
- Recognize each long context, then choose exact or nearby agreeing
  canonical-phone boundaries in the overlap; no forced 12-second
  internal cuts. Every committed output interval remains contiguous.
- Full source-level corpus, acoustic, phonetic and rolling qualification;
  private recording results and model parameters are delivered separately.
  See docs/ROLLING.md.

## New in dev6
- Added timed, dictionary-free acoustic phone decoding and a distinct
  phone-sequence to word decoder (dev5).
- 5 ms center-assigned ticks; centered 15 ms windows, 13 MFCCs,
  median-relative log energy, and 14 local derivatives.
- Learn 1-4 candidate variants of each canonical phone (including SIL)
  from complete interval-level moment data, and three phase-specific
  diagonal emission distributions with shrinkage.
- Decoder uses explicit calibrated phone-event penalty, relative
  duration cost, repeated-phone handling and parent projection, with
  no word vocabulary or language model in the acoustic stage.
- See docs/TEMPORAL.md for model format, test split and exact commands.
  Actual private model weights and aggregate scores are in a separately
  saved private checkpoint, not in this source archive.

## What was added in dev3
- Feature-only selection among independent acoustic experts, common
  phone inventory, minimum coverage, frozen calibrated gain/margin/absolute
  cost thresholds, explicit pooled fallback for uncertainty.
- Separate artificial training/development/test cohort, independent
  unseen-profile keys, deterministic sampled exhaustive profile scoring,
  model snapshot isolation and versioned routing policy.
- GPU dev3 core and actual GpuPlacement / Maths PURE CPU_REFERENCE
  qualification. Live submit/attach is now fail-closed pending shared zone
  policy, route and authentication integration. No CPU-as-GPU claim.
- Evidence of the 256-profile synthetic routing loop and CPU reference
  attach/recovery; no hardware claim and no real English recognition result.

## Retained from dev2
- In-process C++/ooRexx MFCC, Welford moments and diagonal Gaussian costs.
- Training creates independent speaker phone experts and equal-corpus
  pooled control from precisely the same approved training frames.
- Models store phone feature and duration sufficient statistics; shared
  finite vocabulary, duration-aware semi-Markov word decoder.
- Optional bounded estate GPU matrix multiplication for acoustic
  emission scoring. Uses existing Gpu.cls; no separate scheduler or
  implicit provider. CPU remains the reference implementation.
- Synthetic tests generate artificial tone-like phone units rather than
  human voices. Regression and FP32 fixture checks are not English ASR
  results. Both experts and pooled control can decode the simple
  dev2 artificial examples; no specialization advantage has been shown.
- Retains dev1 strict corpus validation, byte verification, WER, rejection
  accounting, per-speaker seen/unseen and micro/macro summaries.

## Run from package root
Tested with ooRexx 5.3.0 r13196 on 64-bit Linux, C++17 and sha256sum.
Set OOREXX_INCLUDE to the location of oorexxapi.h and configure REXX_PATH/
LD_LIBRARY_PATH to find the interpreter and its libraries. For optional
GPU tests add the actual estate Gpu.cls directory to REXX_PATH.

```sh
sha256sum -c MANIFEST.sha256
rexx tests/selftest.rex
rexx bin/spear.rex validate fixtures/valid.tsv
rexx bin/spear.rex score fixtures/valid.tsv fixtures/predictions.tsv
rexx bin/spear.rex verify fixtures/verified_source.tsv
sh tests/run_acoustic.sh
# Requires Gpu.cls 0.1-dev3 (see integration document) and preceding acoustic test:
sh tests/run_gpu.sh
sh tests/run_profile.sh
# Extra optional test with actual estate CPU_REFERENCE dependencies on REXX_PATH:
sh tests/run_estate_cpu.sh
```

The source archive is intentionally buildable rather than shipping native
binary artifacts or generated synthetic speech. MFCC native library
builds in native/, generated fixture data and test-only library in work/.
CPU training/decoding and WER do not require GPU classes or a network.

Class API:
- .SpearTrainer~new~train(trainManifest) returns Array(pooled, expert Directory).
- .SpearAcousticModel~save(path), .SpearAcousticModel~load(path) (V2 format).
- SpearFeatures(pcm) takes signed 16-bit little-endian mono 16 kHz, max 60s.
- .SpearLexicon~load(path) expects TSV word<TAB>phones (space-delimited phones).
- .SpearWordDecoder~new~decode(frames,model,lexicon[,costDirectory])
  returns Array(text, cost); nil cost means rejection.
- .SpearGpuEmission~new~prepare(...) and ~collect(...) are optional;
  read docs/ESTATE_INTEGRATION.md before any dispatch.

In dev2 the local manifest audio reference must point to already
materialized S16LE mono 16 kHz PCM with a digest, and phone_alignment_ref
must be SHA256:path of TSV phone/start_ms/end_ms, segment-relative.
Train-only manifest must not contain dev/test labels. Source-byte
validation and pinned sidecar checks do not independently validate rights
or label truth. Only frames entirely within a phone interval are learnt.
No independent real-world test is presented: duration parameters were
added after an initial artificial failure. The negative initial run is
retained in evidence/; subsequent checks are regression tests.

## Not done
Real estate Media, Queue, Storage, Memory,
Security Manager and zonal Job-to-Node composition remain integration
gates. GPU dev3 actual CPU reference is a local synthetic fixture only.
Speaker-profile routing is implemented; meaningful validation on real English,
unbiased training-volume ladder, Whisper benchmark, and scalable
shortlisting remain needed. No general-vocabulary ASR capability yet.
Never send raw or derived private voice data to an unapproved provider.

See docs/CONTRACT.md (dev1 corpus/scoring contract),
docs/ESTATE_INTEGRATION.md, docs/PROFILE_ROUTING.md,
docs/DEPENDENCIES.tsv and evidence/.

## dev4: caption-guided local speech learning

See docs/CAPTION_LEARNING.md for the first real-recording protocol, teacher
dependencies and distinct generic-model comparison. New modules:
`lib/caption.cls`, `lib/lexical.cls`, `native/spear_teacher.cpp`,
`native/spear_beam.cpp`, and bin/{train,freeze,decode,score}_captioned.rex
plus decode_generic.rex. Run tests/lexical_test.rex after building the
native lexical library. Source-only package excludes private real-recording evidence, videos, audio, captions and transcripts.

## Dev16 — aligned evidence and neutral shortlist

Architecture Tom Dyer; implementation ChatGPT. The exact-path adapter preserves
native span, event and candidate identity. Independent-slot unit weights are
neutral compatibility only, not calibrated acoustic likelihoods. The GB zero
cap control now selects the neutral shortlist before pruning, using Phonom dev8's
native method (legacy fallback uses raw Phonom plus native sense annotation).
The new integration gate pins Phonom dev8 and Topic Follower dev7 alongside the
unchanged legacy dependency gate. The current Topic Follower gates lexical
influence until independently observed cues establish a lock; senses remain objects.
Boston Crab v0.40 remains the legacy live-store qualification pin. No private audio,
weights, transcripts or new accuracy claim. Review fixture requalified locally;
full current-provider gate is an Autobuilder requirement.
