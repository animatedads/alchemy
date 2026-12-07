# SPEAR dev9 / supplied Phonom SLAM dev1 integration
Architecture: Tom Dyer. Implementation: ChatGPT. Source-only research; private data excluded.

## Independent systems
The unchanged supplied Phonom archive SHA256 is
2929daa4c6293dbd7ee2a63ae896919da86678ecda95a4c21ce4f55037104c6f.
The model's words/bigrams/trigrams bytes are pinned in lib/phonom.cls.
SPEAR acoustic models and private audio remain separate. No external
API, model retraining, GPU or publication. The new native C++ kernel
is local numerical search; Phonom itself is unchanged pure ooRexx.
40 model scores sampled from the actual .PhonomPredictor~predict API match
the native score formula within 1e-8 relative (1e-6 absolute tolerance).
The production joint search reads the pinned Phonom model tables instead
of invoking costly word scans for every competing prefix.

## Two inference paths
1. Exact fixed-boundary pronunciation-trie beam: state is partial word
   node, 2 preceding words, previous acoustic phone. In each interval,
   expand valid acoustic arcs only. Every known completed word matches a
   full pronunciation of the chosen phones, ignoring SIL. An unmatched
   phrase explicitly completes <unk>; it never invents a phone. Context
   mode 0 uses unigram prior, 1 uses Phonom's exact hierarchical score,
   2 blends 50% unigram and 50% contextual score. Cost is acoustic delta,
   repeated canonical non-SIL penalty 1.5, weighted negative log word
   score, word bias. Unknown cost is explicit, plus .8 per prefix phone.
   Scores are not calibrated probabilities (Phonom prunes context rows).
   Exact prefix lookahead uses maximum descendant prior and contextual
   overrides, bounded cache. Completed prefixes have reserved beam slots.
   Beam search is approximate. The word-route can choose any eligible
   observed SIL or speech arc; it does not manufacture evidence.

2. Continuous next-phone projection: derive phone uni/bi/trigram counts
   using the unchanged Phonom word priors, uniform pronunciation variant
   shares, and word bigram observed counts at word boundaries. Internal
   weights use 894,150 in-lexicon training tokens; no speaker audio or
   caption input. A word-pair contributes the phone pair across the
   boundary, and available triples spanning that boundary (not triples
   spanning three words). Smoothed conditional scores use 30-count
   backoff at each pair/triple level, add-one unigram. Exact DP over
   previous two speech phones, no word boundary requirement; preserves
   original SIL versus speech choice, continues phone history across SIL.
   Same repeat-penalty policy as acoustic decoder. K-best fixed-boundary
   graph limits possible revisions; an alternative cannot exceed the
   original local cost by cap. Ineligible overlap intervals only
   retain their original choice. It emits absolutely no word prediction;
   independent English mapper can consume reblocked phone stream.

Both routes process the complete precomputed rolling graph in this
prototype, preserving context across seams. They are not yet a live
incremental streaming beam or time-variable lattice. No extra phone event
can be created or split; all original intervals are retained.

## Commands
Build the usual native packages and `sh native/build_phonom.sh`.
Provide the separately supplied Phonom dev1 model directory:
```
rexx bin/decode_phonom_phone.rex model graph.tsv SHA phones.tsv trace.tsv MS .5 4 3
rexx bin/decode_phonom.rex model graph.tsv SHA phones.tsv words.tsv trace.tsv MS 64 2 .5 4 10 1.5
rexx bin/reblock_phonom.rex original.phones.tsv phones.tsv MS reblocked.tsv
rexx bin/phones_to_words.rex approvedLexicon reblocked.tsv MS english.tsv
rexx tests/audit_phonom_trace.rex model graph.tsv trace.tsv 4 phone
```
In the word route cap=-1 means selected-only reference. For projection
order=1 is frequency only, 2 phone pairs, 3 phone triples. Weight=0
recovers the original acoustic-only path on both evaluated recordings.

## Evaluation protocol
Use disjoint training, development and genuinely held-out recordings. Select prediction settings on development only. Caption-derived CMU pronunciations are weak canonical reference labels, not verified allophones. No private recording result or model is published. The independent continuous phone projection remains the primary path; joint word decoding is experimental.
