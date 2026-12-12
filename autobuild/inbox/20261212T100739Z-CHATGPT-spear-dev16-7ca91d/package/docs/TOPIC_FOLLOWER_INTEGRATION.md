# Native Topic Follower integration (SPEAR dev12, updated in dev13)

Architecture: The Architect (Tom Dyer). SPEAR source-only research. Private data excluded.

## Dependencies and authority

The independent Topic Follower v0.1-dev1 package is available at:
https://github.com/animatedads/alchemy/tree/main/packages/oorexx_slam_topic_follower_v0.1-dev1

RF request REQ-00008485 belongs to the Topic Follower-to-Boston Crab
coordination. This adapter implements that producer-side native sentence
contract; it does not claim Boston Crab's consumer modification or send
another RF message. All twelve upstream files retrieved from Git were
verified by blob SHA and the eleven listed SHA256 manifest entries.
Topic Follower's standalone qualification passed locally with 85/85 checks.

The graph and likelihood model belong to Topic Follower. SPEAR's dev11
synthetic graph classes remain only for historical qualification; dev12
uses no synthetic graph objects in its real provider adapter. Phonom dev3
source works with the pinned US and GB profiles. Topic Follower dev1's
semantic language en-GB is used for *both* English pronunciation profiles;
US pronunciation selection is not a separate US semantic training corpus.
The integration is standalone Topic Follower (no Boston Crab graph import
qualified here); the same API can accept an already loaded imported
TopicModel instance. Model graphs are treated as shared read-only objects.

## Call and object ownership

```rexx
model = .TopicModel~load(topicDataPath)
predictor = .PhonomPredictor~new(phonomDataPath)
history = .SpearFollowerHistory~new(.SpearFollowerState~new(model))
ranker = .SpearFollowerPhonom~new(predictor,.5,1,4)

/* Supply a word interval's physically supported phone-span alternatives. */
ranked = ranker~rank(history,spanObjects)
history = history~extend(ranked[1])
sentence = history~sentence
do o over sentence
  say o ' - ' o~concept
end
selectedConcepts = sentence~concepts
```

The returned sentence is a genuine upstream `TopicSentence`, subclass
Array; each element is a real `TokenObservation`, not a display string.
`~form`, `~senses` and `~concept` are upstream objects: graph identity
is preserved, and `~concept` returns .nil when no sense exceeds 0.5.
Unknown words also retain their positions. Each candidate also supports
`~string`, `~concept`, `~form` and `~senses`. Actual lexical spelling
is lower-case Phonom output (not inferred original orthography/case).
Sentence and sense arrays are reconstructed/copied so callers cannot
mutate the branch's stored alternative list by changing the exported
array. The underlying shared graph/lexical objects are native upstream
objects, not deeply immutable; consumers must not edit the model.

Independent verification can accompany a branch extension:

```rexx
verified = .SpearFollowerEvidence~new(candidate~form, -
  candidate~span~startMs,candidate~span~endMs,'VERIFIED-LEXICAL')
history = history~extend(candidate,verified)
```

Verification is a caller trust boundary, not a calibrated acoustic
confidence test. A verified word is not necessarily a verified meaning.
The provider receives the native lexical form and decides which topic
axes to update; no preferred meaning is independently asserted based on
homophonous acoustics. Native `~usedAsEvidence` is copied from the
provider's decision on the verified form. For a separately trusted
concept classification, the state may observe an actual TopicConcept
with EXTERNAL-CONFIRMATION provenance. It updates the subject, without
fabricating a register. Duplicate/overlapping evidence is rejected.
A predicted candidate is never automatically verified.

Dev1 TopicSession is mutable with no snapshot/fork API. To preserve
independent persistent histories, each call creates a fresh native
session and replays only that state's bounded confirmed objects (up to
128 nonoverlapping observations over a rolling 120-second window).
Time-based expiry is wrapper policy, not new Topic Follower training.
This is correct but not a measured 5ms hot-path implementation:
for continuous operation, use a provider snapshot/fork capability or
equivalent bounded incremental state and qualify throughput.

## Prediction and ranking

SPEAR's acoustic path alternatives retain their own interval, canonical
phones, delta cost, selected path and rolling seam eligibility.
The actual Phonom COMPLETE or PREFIX API generates words from these
phones, using up to two prior recognized word forms. That legacy API
requires a string projection of these forms and phones at its boundary,
not of topic, sense, or sentence objects.

Phonom results become genuine LexicalForm objects in the shared
TopicModel. TopicSession~predict receives these objects. Native
WordHypothesis supplies sense hypotheses and candidate-relative word
probability. Phonom and Topic Follower are applied independently to avoid
silently using the same Phonom prior twice. For word w:

  R = active TopicSession~wordScore(w)
  N = neutral TopicSession~wordScore(w)
  gain = (R-N)/(R+N)  (0 if denominator zero)
  topicBonus = cap*gain
  cost = acousticDelta + phonomCost - topicBonus

phonomCost = weight * (1 - SCORE / maxScore), illustrative dev12 policy.
The topic bonus is signed and bounded by cap. A zero cap is a word-
ranking ablation; the native concept selection remains visible for
diagnostic purposes. Topic probability is conditional on supplied
candidate pool, not absolute recognition confidence. Both the topic
and Phonom scores are available separately; topic can favour or suppress
a word but cannot create an unprovided acoustic path.

Prefix `~forecast(history, phoneArray)` returns distinct
SpearFollowerForecast instances with native lexical and concept references,
nextPhone(), full pronunciation and score decomposition. It cannot be
committed as an observed candidate. Full-word candidates need supplied
same-interval complete phone spans; both rank and forecast are limited
by the Phonom candidate pool. This experiment does not yet extract
variable word boundaries from the continuous dev10 phone graph.

## Test

```sh
sh tests/run_follower.sh ABS_TOPIC_PACKAGE ABS_US_MODEL ABS_GB_MODEL ABS_PHONOM_SRC
```

See evidence/topic-follower-integration.txt. These are deterministic
artificial phone-span tests using the real released trained models,
not recording-level PER/WER tests. Speaker-specific model learning,
rolling-window seams and continuous phone recognition from dev10 are
unchanged. The next engineering task is a variable-boundary phone-to-word
object decoder that maintains these native graph references and measures
semantic-on vs semantic-off on truly held-out audio.

Dev13 British integration uses upstream PhonomTopicPredictor as described in PUBLICATION.md; the preceding scoring paragraph describes the earlier dev12/US path.
