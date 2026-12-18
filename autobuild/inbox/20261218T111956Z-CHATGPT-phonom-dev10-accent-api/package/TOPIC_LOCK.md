# Phonom dev5 — explicit subject-topic lock

Architecture: The Architect (Tom Dyer). Implementation and qualification:
ChatGPT, 2026-12-07.

Topic weighting is a conditional aid, not a replacement for the phonetic/T9
and sequence-language-model evidence. The Architect's requirement is that
the benefit should appear once a topic is locked. In dev5 the default
lexical ranking remains exactly neutral until that condition holds.

## Policy

Using only existing TopicSession~rank('subject') and
~axisEvidence['subject'], a lock is present iff:

- at least 3 subject-bearing, confirmed observations;
- the leading leaf probability is at least 0.75;
- the leading probability exceeds the runner-up by at least 0.25.

These are initial conservative engineering thresholds, not statistically
calibrated estimates of correctness. They are not tuned on the held-out
British samples. No private Topic Follower state is read. The margin
protects the policy if callers choose less restrictive thresholds.

The condition is evaluated on each evidence revision, with no hysteresis
dependent on prediction call frequency. An old lock is lost immediately
when the posterior fails the condition; a different subject may acquire a
lock when it meets the same condition. The evidence count is the session's
cumulative confirmed subject observation count, not a count of distinct
words or of cues specific to the current leading topic. Unknown and
ignored tokens do not change the posterior. Applications should start a
fresh TopicSession when starting an unrelated document or conversation.

With no lock, every candidate's topicFactor is exactly 1, even if some
tentative subject posterior is present. With a lock, the existing relative
TopicSession~wordScore / neutral wordScore factor (clamped 0.125 to 8) is
enabled. This score also contains the register mixture as before; subject
lock is the gate, not a separate register-confidence lock. All hard
phoneme/T9 compatibility constraints and full candidate normalisation
remain unchanged. No additional topic factors are calculated while
unlocked, and the sparse next-word algorithm avoids the expensive full
vocabulary scan.

Sense inference is a distinct Topic Follower responsibility: even an
unlocked word hypothesis may contain a selected sense when its semantic
probability exceeds 0.5. All sense alternatives remain native objects.
A locked lexical topic does not guarantee any individual meaning.

## Public objects

~~~rexx
policy = .PhonomTopicLockPolicy~new(3,.75,.25)
f = .PhonomTopicPredictor~new(p,session,policy)
lock = f~topicLock
say lock~state lock~probability lock~evidence
if lock~locked then say lock~node~id
do o over f~predict(.nil,'','364',5)
  say o '-' o~concept o~topicFactor o~topicLock
end
~~~

Lock snapshot: ~state ('LOCKED' or 'UNLOCKED'), ~locked boolean,
~node (actual TopicNode or .nil), ~leader (actual leading TopicNode even
when unlocked), ~probability, ~margin and ~evidence. The bridge reuses the
same snapshot until evidence changes; candidates retain their own snapshot
even when the live session changes. Calling predict never updates topic
evidence. ~accept(candidate[,surface[,offset]]) confirms the lexical word
and returns the real TokenObservation; the session determines the sense
at the moment of acceptance. The optional offset is the 1-based byte
position of the confirmed surface in the caller's sentence.

## Real estate integration

Pin Topic Follower v0.1-dev3 and Boston Crab v0.40 (the latter is an optional
runtime store supplied when loading TopicModel). Topic Follower dev3
resolves the OEWN aliases oewn:00955670-n and oewn:07242871-n to the real
Boston battle and betrothal concept instances. Do NOT hard-code the old
tf: IDs or create aliases as duplicated concept objects.

The Boston test compiles the actual v0.40 source into a temporary directory;
it injects Reader~cs into TopicModel, predicts engagement with exact
phonemes/T9, confirms the observation at byte offset 5, then passes the
native observation sequence to Reader~readObservations. The candidate,
confirmed observation and resulting Boston entity all carry the exact same
canonical concept instance. Both meanings verified, not just display text.

## Qualification

- Existing standalone US/GB regression: 53 functional, 432 ranking
  equivalence checks. Bridge: 130 fast/exhaustive comparisons; preserves
  full candidate mass to 1e-12, graph identity and sense weights.
- Lock acquisition, loss, switch, unknown tokens, no self reinforcement,
  custom thresholds, external observation, confirmation and batch versus
  stepwise evidence replay pass.
- Real Boston v0.40 graph, canonical concepts, confirmed offsets, sentence
  and proposition interoperation pass.
- Independent British 480-row short-context test: 128 rows have some
  topic evidence; zero locks. All per-row top-five words and raw scores
  identical to standalone, not merely aggregate counts.
- 36 authored diagnostic passages in domain-context.tsv (six per subject:
  warfare, marriage, legislation, litigation, protocols, authentication).
  Each passage excludes the scored target; two preceding words supply
  the same local history to both predictors. Include generic target words
  as well as domain words. Diagnostic examples are authored to illustrate
  these domains and not a representative/unbiased corpus. All cases retained.
  22/36 acquired a lock, and all 22 led with the intended subject; 14
  abstained. In the locked subset:

| Mode | Baseline top 1 | Locked top 1 | Baseline top 5 | Locked top 5 |
|---|---:|---:|---:|---:|
| Next word, no evidence | 0 | 0 | 0 | 1 |
| 3-digit T9 prefix | 3 | 5 | 6 | 9 |
| First two phones | 3 | 3 | 6 | 11 |

All 36, T9 top-five 12 -> 15; two-phone top-five 11 -> 16; next word
top-five 1 -> 2. These small samples demonstrate the intended mechanism,
not general corpus accuracy. More independent domain documents and lock
calibration are needed.

Local locked warm next-word prediction ~4.9 ms, first prediction after
updated locked evidence ~119 ms; the latter remains a performance target
for a future batch-scoring API in Topic Follower. Dev5 eliminates that
cost for unlocked subjects (0.39 ms first, 0.90 ms warm mean locally).

See tests/qualification-dev5.log and the published Autobuilder result.
