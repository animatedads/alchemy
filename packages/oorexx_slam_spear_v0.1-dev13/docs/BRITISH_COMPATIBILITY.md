# SPEAR dev10: Phonom dev2 British profile
Architecture: Tom Dyer. Implementation: ChatGPT. Source-only research; private data excluded.

## Source and independence
The public Phonom dev2 British profile was read from
animatedads/alchemy main, packages/oorexx_slam_phonom_v0.1-dev2.
Model files match published MANIFEST.sha256:
- GB words d24e02a26d54ebfb317df3a090f597098ffd3a8861604fdcd4b178c1d684f16d
- GB bigrams 701e9e8c792913653cbe0ddd57eb2eb17d83f016661e7a157af2cd231f59bec0
- GB trigrams af1af1bd1c2ce70ed8fd5818b776fba01c31e9b00c7f56ebe95978fe827e3782
- profile 507559b77f3e1082647ce908b144991936c7953c7807b1e86c70bf0a4328744d
- original class f83768245cd03d5d53a27e5a990a1c2d10a82a934799c94c8ccf78ea8e13b70d
- metadata 534757cbe311cfd35defe53f4239fe477045961edfef93e0495f5d73a1dba27e

Profile choice is explicit through the provided directory and pinned model
digest; no guessed accent, network call or implicit profile selection.
The original US and GB data/classes remain unchanged. The private acoustic
model and source recordings are not on GitHub. No private payload was
transferred or published. This package does not copy the public dependency.

## Compatibility projection, not genuine British acoustic learning
The current acoustic model was weakly aligned to the US-CMU phone
inventory (39 speech symbols plus SIL). The GB dictionary has 45
canonical phonemes. A genuine GB acoustic expert needs new supervised
or reliably forced-aligned British labels. For now, the decoder creates
a temporary coarse pronunciation view from the full GB dictionary:
 
| GB canonical | Existing acoustic parent |
| --- | --- |
| LO | AA |
| AX | AH |
| IX | IY |
| IA | IH |
| EA | EH |
| UA | UH |

All other GB canonical symbols are identity. This deliberately collapses
contrasts; it is not a pronunciation-equivalence rule, and may be wrong
for particular speakers. No new phone arc, label, sound or timing is
inferred. No /r/ is invented for non-rhotic forms. Original variant
shares are retained even when two British pronunciations map to the
same coarse terminal. The native word-trie beam and phone projection
use only this compatibility view, not the original 45-label acoustics.

Q remains an upstream alias for T only when a glottal realisation of /t/
is hypothesised. The original Phonom API accepts it and returns T.
SPEAR does not yet have a validated glottal-stop prototype to emit Q.
The compatibility view rejects Q as a canonical dictionary phone.
No allophone identity is claimed for learned acoustic prototype IDs.

For GB projection, internal word prior weights use the documented 414,435
in-lexicon training tokens. The separate word-pair corpus is British
literary texts (not a speech corpus). Both profiles
use the same dev9 decoding algorithm and fixed settings. Actual API
scores are independently checked in tests/phonom_gb_test.rex; native
profile boundaries and exact graph membership are audited.

## Commands
Use the same CLI as dev9 with the separately retrieved model-gb
directory instead of model. The independent Phonom v0.1-dev2 class may
be placed on REXX_PATH to run GB API tests. For the private experiment
we retained the previously selected US development policy:
projection .5 weight / cap4 / order3;
word 64 beam / 50% context / .5 weight / cap4 / unknown10 / bias1.5.
Do not retune on the test set. Use genuinely unseen recordings.
The data and evaluation reference are unchanged CMU canonical captions.
Comparing GB and US changes lexicon, training corpus and phone mapping,
so the difference is not a controlled measure of British accent quality.

## Next genuine British acoustic increment
Expand the teacher inventory using the British lexicon, independently
validate disambiguated examples of LO/AA/AO, AX/AH, IX/IY, IA/EA/UA and
candidate Q/T realisations. Preserve existing 5 ms timing and rolling
120 s context, acquire the actual onset/body/release distributions and
learn a real British acoustic profile. Use a previously unseen video
for blind evaluation with human-checked phone/word reference samples.
Do not rename US prototypes to manufacture this evidence.

## Qualification
Use the independent GB and US predictor API tests and synthetic phone graphs. The coarse phone mapping is not a validated British acoustic model. All private recording evidence remains excluded.
