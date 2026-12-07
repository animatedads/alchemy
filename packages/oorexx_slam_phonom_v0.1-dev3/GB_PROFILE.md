# British English profile — en-GB-RP (v0.1-dev2)

A dedicated, separately trained British pronunciation and contextual model.
It is **not** an American dictionary with a British spelling substitution.
It uses Britfone 3.0.1 (MIT), a Received Pronunciation/Standard Southern
British dictionary with frequent English words and UK place names.

## Select a profile

```rexx
british = .PhonomPredictor~new("model-gb")
american = .PhonomPredictor~new("model")
say british~profileId  -- en-GB-RP
say american~profileId -- en-US-CMU
say british~phonemeInventory
do candidate over british~predict("i am","B R IH Q IH SH","",5,"COMPLETE")
  say candidate["WORD"] candidate["PHONES"]
end
::requires "PhonomPredictor.cls"
```

The default model folder of the CLI demo is now model-gb; explicit model
paths and the original US dictionary, corpus and prediction behaviour
are retained. The deployed predictor is pure ooRexx, as before.

## British canonical inventory

ASCII tokens represent canonical phonemes, not arbitrary acoustic variations.
Britfone's stress-marked IPA tokens are converted with explicit mappings.
Stress and lexical alternatives are handled as in dev1, but the new profile
preserves distinctions lost by using the General American inventory.

| Token | IPA | Example |
|---|---|---|
| AA | /ɑː/ | bath, car |
| AE | /æ/ | bat |
| LO | /ɒ/ | cot |
| AO | /ɔː/ | caught |
| AH | /ɐ/ (traditional STRUT /ʌ/) | button |
| AX | /ə/ | water |
| ER | /ɜː/ | bird |
| OW | /əʊ/ | go |
| IA | /ɪə/ | here |
| EA | /ɛə/ | hair |
| UA | /ʊə/ | tour |
| IX | /i/ | happy |
| IY | /iː/ | fleece |
| Y | /j/ | new (N Y UW) |

The full inventory is in model-gb/profile.tsv and model-gb/metadata.json.
The profile file comprises PROFILE, PHONES, and optional ALIAS rows
(tab-separated); aliases must resolve directly to a canonical token.
Profile-free model directories maintain the original CMU inventory. The
US model has no British-only tokens or glottal alias.

### Brit'ish / glottal T

Q describes a glottal stop **when an upstream recogniser hypothesises
it is a realisation of the phoneme /t/**. In this profile only, Q is an
explicit acoustic-evidence alias for T:

    B R IH Q IH SH -> british
    B AH Q AX N   -> button
    W AO Q AX     -> water

The canonical pronunciation returned still contains T. T|Q produces only
one slot, not duplicate candidates. Q is not an independent contrastive
phoneme, nor a general rule treating every glottal onset as /t/. The
acoustic front end is responsible for this hypothesis. Canonical RP
pronunciations do not claim to describe every British regional accent;
a future Northern, Scottish, Welsh or other profile may use a distinct
dictionary and inventory.

### British orthography

Train-time normalisation uses a small documented list of unambiguous
orthographic equivalents where both dictionary entries share a pronunciation.
The GB spelling receives a declared small smoothed prior advantage even
when an equivalent is unseen. No raw-text truth is rewritten during
held-out evaluation. Explicit T9 constraints retain their exact spelling:
for example, a spoken K AH L AX favours colour, but the complete digits
26567 request color. Context and real acoustic evidence still determine
the ranking. Do not collapse pairs with distinct British uses, such as
programme/program, metre/meter, or licence/license. Both -ise and -ize
forms can be valid British English.

## Data and results

- 15,147 word forms; 16,024 stress-normalised pronunciations.
- 448,057 training word tokens, of which 414,435 are in the dictionary.
- 85,834 bigram rows; 34,042 trigram rows.
- Independent held-out books contain 156,004 word tokens, 144,241 in the
  dictionary (92.46% dictionary coverage).
- 480 in-dictionary held-out tokens, sampled deterministically.

The language model uses British public-domain prose by Austen, Carroll and
Chesterton. Entire held-out books were excluded from training. This is a
useful British baseline but not a modern conversation corpus.

| Test evidence | Top 1 | Top 5 | Mean warm query |
|---|---:|---:|---:|
| Context alone | 69/480 | 147/480 | 0.514 ms |
| First phoneme | 203/480 | 326/480 | 1.731 ms |
| First two phonemes | 323/480 | 415/480 | 0.339 ms |
| Complete phonemes | 470/480 | 480/480 | 0.304 ms |
| First three T9 digits | 316/480 | 412/480 | 0.246 ms |
| Complete T9 | 467/480 | 480/480 | 0.566 ms |
| Complete T9 (unigram only) | 463/480 | 480/480 | 0.504 ms |
| Complete phonemes (unigram only) | 470/480 | 480/480 | 0.244 ms |

All 33 functional checks and 288 indexed/exhaustive comparisons passed.
These timings are illustrative. Dictionary coverage is separately measured;
the top-K evaluations are conditional on known pronunciations and are not
a speech-recognition accuracy claim. The US and GB evaluations use different
corpora and samples, so do not interpret them as a direct accuracy comparison.

## Rebuild

```sh
git clone https://github.com/JoseLlarena/Britfone.git
git -C Britfone checkout 1062be14adc96c358f2087ac5449d72130c7a6f4
git clone --branch gh-pages --filter=blob:none --no-checkout https://github.com/nltk/nltk_data.git
git -C nltk_data show 550b6625bcef1f2abff2ff770a5a0d272c9c6b2a:packages/corpora/gutenberg.zip > gutenberg.zip
python3 tools/train_uk.py \
  --dictionary Britfone/britfone.main.3.0.1.csv --gutenberg gutenberg.zip \
  --out model-gb --heldout tests/heldout-gb.tsv \
  --dictionary-source 'JoseLlarena/Britfone@1062be14adc96c358f2087ac5449d72130c7a6f4 (3.0.1)' \
  --corpus-source 'nltk/nltk_data@550b6625bcef1f2abff2ff770a5a0d272c9c6b2a (Gutenberg British books)'
python3 tools/verify_model.py
sh tests/run_tests.sh
```

The compiler is offline Python tooling only; ooRexx uses the resulting local
TSV data. Britfone's notice and the CMU dictionary copyright notice are
included; the original US model is retained without modification.
No personal/speaker recordings or private material enter this profile.
