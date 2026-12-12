# Dev6 temporal acoustic expert
Architecture: Tom Dyer. Implementation: ChatGPT. Source-only research; private data excluded.

## Purpose and limitations
Dev5 used one stationary Gaussian per phone/cluster and a normalized
duration plus uniform phoneme transition prior. It emitted about half the
canonical reference phones. Dev6 uses a higher-resolution feature clock
and phase-specific emissions. Its allophone candidates are latent
clusters conditioned on weak canonical phoneme labels, not verified
articulatory categories (e.g. the model does not assert IPA [tʰ] or [ɾ]).
The near-centre feature windows may cross teacher boundaries; teacher
labels are weak, not observed ground truth. The training set remains
speaker-attributed narration, not independently verified identity.

## Feature contract
- PCM S16LE, 16 kHz mono; 5 ms cells (80 samples), center at cell midpoint.
- 15 ms Hamming window (240 samples), 0.97 preemphasis, 512-point FFT;
  edge sample clamping at staged segment boundaries.
- 24 mel bands (80–7600 Hz), 13 non-C0 cepstra, median-relative log energy.
  Deltas are differences at ±10 ms divided by two. 28 dimensions total.
- A tick belongs to the phone whose interval includes its midpoint.
  Three phase intervals of sizes (d+1)/3, (2d+1)/3 minus first,
  remainder (integer arithmetic). One-tick events are body; two-tick
  events onset/release. Center-assignment preserves boundary ticks but
  can mix acoustic contexts within the 15 ms window.

## Learning and decoding
The ooRexx trainer validates recording-split/interval provenance,
rechecks source and alignment digests, and supplies native numerical
kernels with PCM and canonical phone intervals. Each interval emits
phase Welford moments. The learner aggregates over the same intervals
for K=1 and K<=4. K=min(maxVariants,max(1,N/60)), deterministic
farthest-first K-means 16 rounds on 28-D whole-interval centroids
standardized by parent pooled variance; back off K when any cluster has
fewer than 15 intervals. Within each variant, learn duration mean and
variance (floor 4 ticks squared), 3 phase emission Gaussians and global
emission Gaussian; phase means/variance shrunk toward global via
n/(n+12). Floors 0.5 for static and 0.08 for derivative variances.

Semi-Markov decoding uses 1 or 3 fixed relative phase boundaries in
segments, prefix sums for each phase, 1..min(120,ceil(mean+4sigma))
duration search with lower cap 12; SIL up to 120 ticks.
Score: acoustic NLL scaled by 0.07 (implemented .035 times quadratic
plus log variance), relative quadratic duration cost (no per-segment
normalizer), event penalty selected from development recording ONLY,
half negative log variant probability within parent, repeat-phone
cost 1.5 except SIL. No word or lexicon inputs. The acoustic stage emits
an exact contiguous timed canonical stream and variant sidecar. The
English decoder consumes canonical stream only. A hard Viterbi path
does not preserve posterior alternatives yet; future upgrades should
add better label quality, contextual variants, lattice and a shared LM.

## Build
Use existing interpreter and pinned public teacher dependencies, as in
README and CAPTION_LEARNING.md. From package root:
  sh native/build.sh
  sh native/build_teacher.sh
  sh native/build_lexical.sh
  sh native/build_phonetic.sh
  sh native/build_temporal.sh
  rexx tests/temporal_test.rex
Existing class contracts and prior tests retained. Live GPU dispatch or
cross-zone movement are not authorized/qualified; actual runs use CPU
native kernels. No Python model runtime.

## Commands
  rexx bin/train_temporal.rex validated_train.tsv fresh_output_dir
  rexx bin/decode_temporal.rex model.tsv EXPECTED_SHA256 pcm.s16le phones.tsv variants.tsv 3 1.5 12000
  rexx bin/phones_to_words.rex frozenLexiconDir phones.tsv pcmDurationMs words.tsv
  rexx bin/score_phones.rex publicDictionary captionVTT phones.tsv pcmDurationMs

A model TSV header defines variant ID, canonical parent, interval
support, parent support, duration mean/variance (5ms ticks), frame
count, then onset/body/release/global count, 28 means, 28 variances.
Loader validates all dimension/count constraints and parent totals;
decode pins model digest. Model variants are local to the checkpoint.
Train and decode stage paths must be staged without spaces.

## Evaluation
Fit on approved training recordings only. Tune on a disjoint development set and evaluate genuinely unseen recordings. Dictionary pronunciation references are provisional, not verified physical allophone truth. Full word reconstruction remains separate.
