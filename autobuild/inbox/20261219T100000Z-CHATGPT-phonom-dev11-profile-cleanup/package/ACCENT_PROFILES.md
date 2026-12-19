# Loaded accent profiles — Phonom dev6

An accent profile is an explicit, replaceable symbolic mapping between
Phonom's canonical model phones and admitted surface variants. It does not
replace the language model, dictionary, T9 index or topic lock.

## ooRexx interface

```rexx
p = .PhonomPredictor~new('model-gb',
    'accents/en-GB-glottal-variants.tsv')
say p~allophonesToPhonemes('b ɹ ɪ Q ɪ ʃ')
/* B R IH T IH SH */
do pronunciation over p~wordToAllophones('british')
  say pronunciation~word pronunciation~phonemes
  say pronunciation~allophones
  /* B R IH T|Q IH SH */
end
do candidate over p~predictAllophones(.nil,'B R IH Q IH SH','',5,'COMPLETE')
  say candidate['WORD']
end
::requires 'PhonomPredictor.cls'
```

The profile can instead be loaded with `p~loadAccentProfile(path)`. That call
returns a native `PhonomAccentProfile` instance; `p~accentProfile` returns the
same instance (or `.nil` before loading). A failed load leaves the preceding
profile unchanged. All conversion calls accept an optional explicit profile
instance as their final argument; an override does not alter the loaded one.

| Method | Returns |
|---|---|
| `loadAccentProfile(path)` | Validated profile object |
| `allophoneToPhonemes(symbol[, profile])` | Array of all canonical parents |
| `allophonesToPhonemes(evidence[, profile])` | Canonical slot expression |
| `phonemeToAllophones(phone[, left, right, profile])` | Array of allowed surface tokens |
| `wordToPhonemes(word[, profile])` | Array of canonical dictionary pronunciations |
| `wordToAllophones(word[, profile])` | Array of native PhonomPronunciation objects |
| `predictAllophones(history, evidence, keys, limit, phoneMode, keyMode[, profile])` | Same ranked results as canonical predict |

Both `wordTo` methods retain all dictionary pronunciations, ignoring input
case and surrounding spaces; an unknown word returns an empty array. There
is no fabricated grapheme-to-phoneme result. `wordToPhonemes` also works
without a loaded profile and does not change the model's lexical contrasts.
Each `PhonomPronunciation` exposes immutable getters `~word`, `~phonemes`,
`~allophones`, `~accent` (the original native profile object), and
`~string` (the same expression as `~allophones`). Profile getters include
`~id`, `~modelProfile`, `~inventory`. Profile methods `~parentCodes`,
`~canonicalise`, `~realisePhone`, `~realise`, and `~display` can also be
used directly.

Evidence consists of whitespace-separated slots, with pipe-separated
alternatives **within** a slot, e.g. `B R IH T|Q IH SH`. A sequence of
different dictionary pronunciations is returned as an Array, never by
concatenating them into one expression. All admitted parents are retained
and deduplicated within each slot. Tokenised IPA aliases are supported
explicitly; an unsegmented IPA string is not automatically tokenised.
An unknown token, empty alternative, wrong model profile or invalid
profile raises a syntax condition. There is no implicit removal of silence,
guessing of unknown segments or mapping of arbitrary learned acoustic IDs.
Empty evidence is valid for ordinary next-word prediction.

The Topic Follower wrapper `PhonomTopicPredictor~predictAllophones` takes the
same arguments and delegates to its existing prediction method with canonical
evidence. Hard phoneme/T9 constraints, locked-topic ranking, native concept
identity and non-mutating queries remain unchanged.

## Supplied profiles

| File under accents/ | Canonical model | Purpose |
|---|---|---|
| en-GB-RP.tsv | en-GB-RP | Conservative British symbolic variants; aspirated stops, clear/dark L, tokenised IPA |
| en-GB-glottal-variants.tsv | en-GB-RP | Adds contextual optional glottal T hypotheses |
| en-US-flap-variants.tsv | en-US-CMU | Illustrates genuinely ambiguous flaps: FLAP or ɾ maps to T or D |

British `Q` is the existing SPEAR hypothesis of a realisation of canonical
T, not a claim that every raw glottal stop is a T. An unqualified `ʔ` token
is rejected. The conservative RP profile accepts an explicitly hypothesised
Q as evidence but does not emit it. For the US profile, the word 'better'
has a canonical pronunciation `B EH T ER` and an allowed expression
`B EH T|FLAP ER`; reversing the expression retains the ambiguity `T|D`.
This is intentionally not a lossless one-to-one mapping in that case.

These profiles are illustrative rules, not measured or fitted speaker
models. The dictionary has no stress annotations, so optional variants are
not claims about the acoustics or pronunciation of any given speaker.
A profile with different phonemic contrasts (for example a different BATH
vowel) needs its own compatible canonical dictionary/model. The rules below
describe one phone slot at a time and are word-local: they do not model
insertions, deletions, cross-word assimilation or continuous acoustic
recognition. Opaque learned SPEAR acoustic variants may only be admitted
through an explicit, profile-scoped mapping supported by upstream evidence.

## Custom profile file

UTF-8, tab-separated rows. Blank lines and lines starting with # are ignored.

```text
ACCENT  local-speaker  en-GB-RP
MAP     LOCAL_T       T         speaker-specific T variant
EMIT    T            IH        IH       T|LOCAL_T
```

The spaces between columns above stand for literal tabs. Exactly one ACCENT
header must precede any other rows. MAP rows admit a case-sensitive token
that is not a canonical phone, a pipe-separated set of canonical parents,
and its printable description. Canonical phone codes always map to
themselves and cannot be redefined. EMIT rows specify a canonical phone,
left-neighbour selector, right-neighbour selector, then a pipe-separated
list of admitted output tokens. Selectors may be a canonical phone,
a pipe-separated set, `#` (word boundary) or `*` (any context).
The first matching rule wins; no match emits the canonical phone. All
emission alternatives must map back to the rule's canonical phone.
Use `~display(token)` to obtain the explicit display label for a variant;
canonical tokens display their code.

## Qualification

`sh tests/run_accent_tests.sh` checks both conversion directions, UTF-8
aliases, native identity, profile override, failed-load atomicity, invalid
profiles, ambiguous parents, hard constraints, a custom profile, and all
16,024 British dictionary pronunciations under each GB profile. The existing
topic-lock gate additionally compares native concept identity, score,
lock identity, T9 exclusions and session state between allophonic and
canonical queries. The original model files and their hashes are unchanged.

Dev11 closes the profile input stream on validation and read errors before propagating the original condition. A bounded-descriptor regression repeatedly loads an invalid profile, then loads a valid one. The previous loader exhausted descriptors under the same test. Existing profile and ranking semantics remain unchanged.
