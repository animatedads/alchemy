# SPEAR caption-guided local learning protocol

Architecture: Tom Dyer; implementation: ChatGPT. Source-only research. No private media, labels or learned weights are distributed.

## Reproducible local pipeline

1. In an approved local workspace, extract mono signed 16-bit little-endian
   PCM at 16 kHz and the embedded WebVTT using the estate media boundary.
   The prototype used local FFmpeg 7.1.5; the actual estate media/queue/
   storage composition remains a separate gate. Neither media nor
   voice-derived tensors were sent to a third-party service.
2. Pin the original attachment/derived PCM/A/V timestamp mapping and
   embedded-caption digest. Keep different recordings in separate splits.
3. `bin/train_captioned.rex modelRoot derivedPCM captionVTT outputDir`
   parses the overlapping VTT display cues, identifies each start and
   following cue start, normalizes punctuation and numbers, and builds
   bounded nonoverlapping consecutive known-pronunciation groups.
   It rejects OOV groups, incomplete paths, and extremely short/long
   phone intervals. Number expansion is approximate and English-specific.
4. Native PocketSphinx .so.3 uses a generic public acoustic model,
   single-phone pseudo-words and a JSGF grammar constrained to the caption
   phone sequence. It also separately decodes all-phone recognition with
   the same generic model. Each accepted group must have its complete
   constrained path and at least 20% interval/label agreement with the
   unrestricted path among reasonable-duration phones. This is weak
   supervision, not true ground truth. Both paths use the same teacher
   model; only the unrestricted path is caption-independent.
5. Train the existing SPEAR 13-dimensional diagonal-Gaussian phone model
   and duration moments on accepted phone intervals, excluding MFCC
   windows crossing a phone boundary. Record full sidecar digests and
   weak-label provenance rather than alleging manual verification.
6. `bin/freeze_captioned.rex trainingVTT modelDir` creates smoothed
   training-word counts, opaque word mapping and generic comparison
   grammar, and digests for the frozen six model/vocabulary components.
   Acoustic scale 0.2 and word penalty 1 are fixed experimental heuristics.
7. `bin/decode_captioned.rex modelDir testPCM predictionTSV 12000`
   uses fixed 12-second audio-only chunks, a native lexical-trie Viterbi,
   unigram costs, geometric duration transitions and the trained Gaussian
   emissions. Does not read held-out captions. The silence token does
   not emit a word. This is closed vocabulary, not arbitrary English.
8. `bin/decode_generic.rex modelRoot modelDir testPCM predictionTSV 12000`
   uses the generic PocketSphinx acoustic model with exactly the same
   frozen word pronunciation inventory and smoothed unigram weights.
   Different acoustic model topology, frontend and search scaling;
   not a matched-architecture control, and not Whisper.
9. After both predictions on both recordings are complete, extract
   their caption references and use
   `bin/score_captioned.rex captionVTT predTSV modelDir expectedWholeMs`.
   All audio intervals must be covered. Native exact edit distance
   preserves the original diagonal/deletion/insertion tie order; tested
   against the ooRexx implementation for 961 pairs. Caption WER is
   provisional, because embedded captions have not been independently
   corrected. Report OOV rates, rejects, substitutions, deletions and
   insertions. No post-test tuning for this evaluation.

## Local dependencies

ooRexx 5.3.0 r13196, C++17, POSIX SHA-256, FFmpeg, PocketSphinx .so.3
and libsphinxbase.so.3 ABI (verified on this Linux sandbox). Build from
package root with native/build.sh, native/build_teacher.sh,
native/build_lexical.sh. Set OOREXX_INCLUDE and LD_LIBRARY_PATH as
in README, plus public model directory. Do not vendor or distribute
the public model without its license notice; dependencies are excluded
from the archive. Source from cmusphinx/pocketsphinx main, content pinned:

| Path under model/en-us | Git blob SHA-1 |
|---|---|
| en-us/feat.params | d73869ede67dddcb8b46a20db4f82e4098af978e |
| en-us/mdef | 3c3b496daef797836c4c00486bd2a1cd14a7d1ca |
| en-us/means | 0f6c18617e2b772b81c94c1b0a203de859f818ec |
| en-us/variances | 8b2bf2f1e2092adeda81c7632f67e252ec6ee576 |
| en-us/sendump | 4b1ff8019137b574db4d85bd2701aa996cc2e239 |
| en-us/transition_matrices | e028aff36be75e7ed3f5017b5ab14c2de2d20926 |
| en-us/noisedict | 620e140a906a494ea0d2d1b0abd2f382c718ef73 |
| en-us-phone.lm.bin | 1a92001dbe0a0a4a0fcebb4aeeaedb9bb89fb9b0 |
| cmudict-en-us.dict | 5972a9f67843d6b7cfc6b21196a4ba04d1b814de |

The build links installed PocketSphinx .so.3 (legacy API; not newer
PocketSphinx 5.x configuration ABI). Native source declares exactly
the functions used by the installed legacy library; actual fixture and
real-recording code were exercised. Native decoder is CPU-only in this
experiment; the estate GPU classes remain available for qualified
synthetic emission jobs, and LIVE dispatch stays fail-closed.

## Interpretation and controls

One speaker means no distinct equal-corpus pooled multi-speaker control.
Generic PocketSphinx is a useful reference, not the definitive hypothesis
test. The vocabulary must be learnt only from training
captions; words absent from the lexicon impose an OOV error floor on
ordinary reference scoring. The generic baseline uses the same lexicon.
Do not interpret these results as open-vocabulary recognition, a quality
comparison with Whisper, or speaker-independent generalization.
A real experiment needs more speakers, a shared substantial independent
dictionary/language model, verified references and speech-only/overlap
labels. Any further tuning must use a separate development recording,
not the test holdouts. No external data retention policy or live zonal
placement has been modified. Never publish this private data or model.
