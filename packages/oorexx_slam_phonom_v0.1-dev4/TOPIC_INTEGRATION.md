# Phonom + Topic Follower — dev3/dev4

Architecture: The Architect. Phonom remains the phoneme/T9 and local
word-sequence predictor. Topic Follower supplies longer-range subject and
register evidence and native graph-backed senses. The two models remain
separate; the bridge is optional, British English only, and needs no Python
at runtime.

## Use the actual published Topic Follower package

From the Phonom package root, with ooRexx installed:

```sh
export TOPIC_FOLLOWER_ROOT="$PWD/../oorexx_slam_topic_follower_v0.1-dev1"
export REXX_PATH="$PWD/src:$TOPIC_FOLLOWER_ROOT"
rexx examples/topic_predict.rex "$TOPIC_FOLLOWER_ROOT"
sh tests/run_topic_tests.sh
```

The core predictor API is unchanged. The bridge accepts an existing model
and session, so a caller can retain the same graph/session used by other
SLAMs, including a TopicModel constructed with its optional Boston Crab
source adapter. It does not import a second graph or reconstruct concepts
from strings.

```rexx
model = .TopicModel~load(topicRoot'/data')
session = model~session~observe('The couple chose their wedding date')
p = .PhonomPredictor~new('model-gb')
f = .PhonomTopicPredictor~new(p,session)
options = f~predict(.nil,'','7464',5)
do o over options
  say o ' - ' o~concept
end
observation = f~accept(options[1])
::requires 'PhonomTopicPredictor.cls'
```

The bridge uses the same `predict(history,evidence,keys,limit,phoneMode,keyMode)`
signature as the standalone core. `history` is local language-model context;
pass .nil to disable its n-gram contribution. Topic evidence is maintained
independently in the caller's session. Predictions themselves never update
it; accept a confirmed word or use the normal TopicSession observation API.

Each candidate is a PhonomTopicCandidate with the following read-only
attributes/methods:

- ~string, ~form, ~concept, ~senses, ~probability: native Topic Follower
  WordHypothesis interface; ~hypothesis exposes the actual object.
- ~baseScore, ~topicFactor, ~score: Phonom ranking score, relative topic
  weight and their product.
- ~phones, ~t9: compatible dictionary pronunciation and keypad signature.
- ~session: source session. ~accept(candidate[,surface]) returns the real
  TokenObservation and refuses cross-session candidates.

~concept is a reference to the selected graph object, or .nil for an
unresolved word/sense. A probability of 1 for the word itself does not mean
its sense has been resolved. All available sense alternatives are retained.

## Ranking and scope

The new core method ~compatibleCandidates(history,evidence,keys,phoneMode,
keyMode) returns every compatible dictionary word (one Directory per word,
same fields as ~predict; order is not a ranking). With no input constraints
it returns all words, not just the most frequent 100. This matters: the
topic prior must be able to rescue something that would have been outside
a lexical top-K list.

For known forms, the bridge divides the session's TopicSession~wordScore
by the same model's neutral-session wordScore, clamps the relative likelihood
to [0.125, 8], and multiplies it by the Phonom score. Unknown forms and
unobserved sessions use factor 1. This prevents duplicating the background
lexical prior and bounds the topic's influence. Every phoneme/T9 prefix
or complete match is enforced first. No incompatible word can be inserted
by topic inference. The sorted options have probabilities normalised over
all compatible fused scores, not merely the visible options.

Examples with .nil local history and identical keypad evidence:
- 7464 PREFIX: neutral single, ring; marriage ring, single.
- 364 PREFIX: neutral doing, engagement; military engagement, doing.
- IH N G EY JH M AX N T + 3642436368 COMPLETE: engagement in all cases;
  unresolved without topic, combat engagement with military evidence,
  marriage engagement with wedding evidence.

This is a heuristic reranking layer, not a calibrated next-word or
sense-confidence model. Topic Follower's small authored corpus is not an
independent evaluation corpus. The tests establish behaviour, object identity
and evidence safety, not a general improvement in prediction accuracy.
Dev4 avoids the full scan for unconstrained queries; see [performance and
qualification](TOPIC_PERFORMANCE.md). The dev3 full-scan algorithm remains
available as ~predictExhaustive for testing.
