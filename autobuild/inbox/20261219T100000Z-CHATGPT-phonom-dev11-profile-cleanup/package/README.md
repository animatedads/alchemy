# Phonom SLAM — 0.1-dev11



## Loaded accent profiles and bidirectional pronunciation

**New in dev6:** [Accent profile contract and examples](ACCENT_PROFILES.md).
Load a native accent profile to convert allophone evidence to canonical
phonemes, obtain dictionary pronunciations, and return the allowed
context-dependent allophone alternatives for a word. The British profiles
are the primary examples; the US flap profile demonstrates ambiguous
canonical parents. Both standalone and topic-locked prediction accept
allophone evidence without changing the canonical ranking contract.

## Public accent conversion methods (dev10)

Load an accent profile once and reuse it for allophone input, canonical phone
lookup, pronunciation lookup and ranked word suggestions. The profile argument
is optional on methods that use the currently loaded profile.

```rexx
p = .PhonomPredictor~new('model-gb')
accent = p~loadAccentProfile('accents/en-GB-glottal-variants.tsv')
phones = p~allophonesToPhonemes('b ɹ ɪ Q ɪ ʃ', accent)
say 'Canonical phones:' phones
do phoneSet over p~wordToPhonemes('water', accent)
  say 'Dictionary pronunciation:' phoneSet
end
do form over p~wordToAllophones('water', accent)
  say form~phonemes '->' form~allophones
end
do candidate over p~predictAllophones('', 'b ɹ ɪ Q ɪ ʃ', '', 5, 'COMPLETE', 'PREFIX', accent)
  say candidate['WORD'] candidate['PHONES'] candidate['SCORE']
end
::requires 'PhonomPredictor.cls'
```

## Topic locking and canonical Boston objects

**New in dev5:** [Topic lock policy and qualification](TOPIC_LOCK.md).
Rank with the ordinary phoneme/T9/n-gram model until a confirmed subject
passes the lock thresholds. Topic Follower dev3 and Boston Crab v0.40 now
interoperate with the same canonical concept instances. The user-visible
candidate includes a snapshot of the topic lock used to rank it.

## Faster topic-aware prediction

**New in dev4:** [Exact sparse ranking and independent held-out results](TOPIC_PERFORMANCE.md).
No changes to the public prediction or native graph-object contract. The
bridge caches likelihoods for an unchanged TopicSession and computes the
full normalisation mass algebraically for unconstrained next-word queries.
The exhaustive implementation remains available for qualification.

## Topic Follower integration

**New in dev3:** [Topic-aware British English prediction](TOPIC_INTEGRATION.md),
using Topic Follower (now dev3). Existing standalone Phonom
callers are unchanged. The optional bridge returns ranked native word and
concept objects while retaining all hard phoneme/T9 constraints.

## British English is now available

**New in dev2:** [British English profile (en-GB-RP)](GB_PROFILE.md), a separate
pronunciation dictionary and n-gram model trained on British English.

Use `model-gb` for British English and `model` for the original American
profile. The CLI defaults to `model-gb`; programmatic callers supply a directory
explicitly. The information below describes the unchanged American dev1
baseline except where noted. Both models are qualified by tests/run_tests.sh.

A small deterministic phoneme-aware word predictor for speech systems and text entry.
The application runtime is **100% ooRexx**. It needs no acoustic model, Python
runtime, API, neural network, GPU or internet. Python is only used to compile an
offline model and verify its hashes in qualification.

## Contract

```rexx
p = .PhonomPredictor~new("model")
options = p~predict("i would", "L", "", 5)
do option over options
  say option["WORD"] option["PHONES"] option["SCORE"]
end
::requires "PhonomPredictor.cls"
```

Construct once, then reuse. The constructor loads a model directory with
`words.tsv`, `bigrams.tsv`, `trigrams.tsv`. The methods are:

- `predict(history="", evidence="", keys="", limit=8, phoneMode="PREFIX", keyMode="PREFIX")`
- `vocabularySize()`
- `predictExhaustive(...)` (reference ranking for qualification, not normal use).

`history` is a space-separated sequence of normalised words, with only the final
two used by this release. Empty history means the beginning of a sentence;
`.nil` disables context and ranks purely by lexical frequency. Begin a new
sentence with empty history. Case is normalised. Supply tokenised history, not
raw punctuation or sentences.

`evidence` is a space-separated sequence of CMU/ARPAbet phoneme tokens, case
insensitive; vowel stress digits 0/1/2 are stripped. `K AE|EH T` accepts either
vowel in the second slot; alternatives are unweighted. Prefix mode predicts
incomplete words. Complete mode requires exactly the same number of phonemes.
Blank evidence means no acoustic constraint.

`keys` is a T9 digit string (2–9). Punctuation is not encoded; dictionary
apostrophes are omitted from T9 signatures. Prefix mode accepts a partially
entered keypad sequence; complete mode requires the exact signature. Phone and
T9 constraints can be combined. Blank keys means no keypad constraint.

`limit` is 1–100. Results are an ordered ooRexx Array of newly-created
Directory objects containing WORD, PHONES (one matching dictionary variant),
T9, SCORE, PRIOR, BIGRAM, TRIGRAM. Scores use a common 10^9 ranking scale.
They are **not calibrated confidence probabilities**. Ties break lexically;
one word appears only once even when multiple pronunciations match. Contradictory
evidence yields an empty array; malformed evidence raises a syntax condition.

This API is deliberately independent of acoustic recognition. A phone detector
can submit each successive phoneme prefix or alternative slot as it becomes
available, and consume the same short ranked list throughout a word. T9 clients
can use the same class without supplying phonemes.

## Demonstration

From the package root:

```sh
export REXX_PATH="$PWD/src"
rexx examples/predict.rex 'model;i would;L;;5;PREFIX;PREFIX'
rexx examples/predict.rex 'model;there are;T UW;;5;COMPLETE;PREFIX'
rexx examples/predict.rex 'model;i want;T UW;;5;COMPLETE;PREFIX'
rexx examples/predict.rex 'model;at;;4663;5;PREFIX;COMPLETE'
rexx examples/predict.rex 'model;i feel;;4663;5;PREFIX;COMPLETE'
```

Semicolon separates fields in the optional CLI demo. Phone alternatives
use the vertical bar, so they remain intact in the third field.

Observed:

| History | Evidence | First five options |
|---|---|---|
| i would | L (prefix) | like, look, lose, little, long |
| there are | T UW (complete) | two, to, too, tew, thuy |
| i want | T UW (complete) | to, two, too, tew, thuy |
| at | 4663 (complete T9) | home, good, gone, hood, hone |
| i feel | 4663 (complete T9) | good, home, gone, hood, hone |

## Model and ranking

The shipped model is trained from 458 Brown documents; 42 held-out documents
were excluded **before** any counts were collected. There are 124,101 word
forms, 132,768 stress-normalised pronunciation variants, 894,150 training
tokens that match the lexicon, 215,912 retained bigram rows and 54,146 trigram
rows. All are local model data, not hard-coded demonstration examples.

Lexicon entries contain a smoothed unigram prior and the stress-normalised
pronunciation variants. Runtime indexes the first one/two phonemes and first
one/two/three T9 digits. Ranking interpolates the unigram with bigram counts
(alpha=30) and then trigram counts (beta=8):

    S1 = smoothed unigram probability * 1,000,000,000
    S2 = (bigram_count * 1,000,000,000 + 30*S1) / (bigram_total + 30)
    S3 = (trigram_count * 1,000,000,000 + 8*S2) / (trigram_total + 8)

Context rows are capped (64 bigram and 32 trigram candidates per context;
trigram candidates need two observations). These counts use the original
context total, not just the retained rows. Pruning removes some probability
mass, so the result remains a ranking score, not a calibrated probability.

Indexes remain prior-sorted. For broad queries, explicit context candidates
are scored first, then the remaining candidates have a monotonically falling
upper bound from the unigram prior. Once the bound cannot beat the Kth result,
ranking stops. Alternative-slot unions use exhaustive ranking within their
index because they are not globally sorted. Reference ranking and optimised
ranking were checked for exact agreement.

## Qualification

```sh
sh tests/run_tests.sh
```

Runtime qualification used ooRexx 5.3.0 r0, built from official GitHub
ooRexx/ooRexx commit 3b5febd72dc3d26b90051de411a1d1b30fbbb3cd. The local
interpreter build skipped the optional ncurses extension because its development
headers were unavailable. No predictor functionality depends on ncurses.

20 functional checks and 144 optimised/exhaustive comparisons passed.
The separate test set is a deterministic sample of 240 word tokens from the
42 held-out Brown documents, conditional on those tokens having a dictionary
pronunciation. The evidence in these tests is the known dictionary pronunciation
or T9 signature, not phonemes inferred from real speech. See the measured test
log in `tests/qualification.log`. The frequency-only exact T9 baseline is
included, and is deliberately independent of context.

| Evidence | Top 1 | Top 5 | Mean warm query |
|---|---:|---:|---:|
| Context only | 26/240 | 63/240 | 1.546 ms |
| First phoneme | 85/240 | 136/240 | 1.112 ms |
| First two phonemes (or whole word if one phoneme) | 137/240 | 190/240 | 3.482 ms |
| Full pronunciation | 237/240 | 240/240 | 3.684 ms |
| First three T9 digits (or full code if shorter) | 136/240 | 187/240 | 1.259 ms |
| Exact T9 code | 238/240 | 240/240 | 4.850 ms |
| Exact T9 frequency-only baseline | 237/240 | 240/240 | 2.843 ms |
| Full pronunciation frequency-only baseline | 234/240 | 240/240 | 2.610 ms |

Timings measured in this sandbox are illustrative, not an SLA. Differences
of a few hits on 240 words are not proof of better population accuracy.
Cold loading is separate from warm prediction; do not reload per word.

## Rebuild the model

```sh
git clone https://github.com/cmusphinx/cmudict.git
git -C cmudict checkout 74790861f652b15e4ac49015a90074ad62a27690
git clone --branch gh-pages --filter=blob:none --no-checkout https://github.com/nltk/nltk_data.git
git -C nltk_data show 550b6625bcef1f2abff2ff770a5a0d272c9c6b2a:packages/corpora/brown.zip > brown.zip
python3 tools/train.py --dictionary cmudict/cmudict.dict --brown brown.zip \
  --out model --heldout tests/heldout.tsv \
  --dictionary-source 'cmusphinx/cmudict@74790861f652b15e4ac49015a90074ad62a27690' \
  --corpus-source 'nltk/nltk_data@550b6625bcef1f2abff2ff770a5a0d272c9c6b2a (Brown)'
python3 tools/verify_model.py
```

Source attribution and redistribution notices are in licenses/. SHA256 values
and exact source revisions are in model/metadata.json. No raw Brown corpus is
shipped; derived n-gram counts and a limited held-out token fixture are included.
The compile tool has no third-party Python dependencies.

## Current limits and scope

- CMU phoneme inventory is mainly North American English. Future accent
  profiles must preserve lexical identity and supply their own variant
  mappings; no cross-accent or allophone coverage is claimed here.
- The corpus is edited English, not an actual speech corpus, so conversational
  styles, contemporary vocabulary and domain-specific words require additional
  datasets and held-out evaluation.
- Count-based context is only two preceding words. No speaker profile,
  personalised lexicon, weighted acoustic beam, silence/word-boundary
  decoding, or online training yet. The recogniser remains responsible for
  acoustic evidence and token boundaries.
- The predictor runs wholly locally (no provider calls). Any future custom
  data models must remain in their permitted data zone and should be scoped to
  an authorised corpus/profile rather than mixed across users or zones.
- A Python model compiler and a Python SHA verifier run only at build/test
  time, not in the runtime predictor.

The package includes an Alchemy Autobuild integration manifest. The speech
package remains unchanged; see the build receipt for estate qualification.

