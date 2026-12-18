# Topic-aware next-word prediction: dev4 historical baseline

This document preserves dev4 results. Dev5 uses the same sparse algorithm
with [topic locking](TOPIC_LOCK.md) and Topic Follower dev3.

Runtime remains 100% ooRexx. This increment is a ranking optimisation, not a
new British language model. It uses the accepted Topic Follower dev1 API and
preserves the same hard phoneme/key constraints, topic multipliers, candidate
object interface and probability normalisation as dev3. No foreign runtime
or duplicate topic inference is introduced.

## Sparse exact ranking

For a word w, let U(w) denote its stored unigram prior on the 10^9 scale;
B(w), T(w) its retained bigram and trigram counts; b, t the stored context
totals; and F(w) the dev3 relative topic multiplier.

    S(w) = (T(w)*1e9 + 8*(B(w)*1e9 + 30*U(w))/(b+30))/(t+8)
    R(w) = F(w)*S(w)

The total mass over the complete dictionary is therefore

    mass = (sum(F*T)*1e9 + 8*(sum(F*B)*1e9 + 30*sum(F*U))/(b+30))/(t+8)

The unigram sum is available at construction. Since F defaults to 1,
adjustments are sparse:

    sum(F*U) = sum(U) + sum((F-1)*U for adjusted words)

All words with nontrivial topic factors or active context counts are ranked
first. Remaining words have F=1, B=T=0; their prior-sorted order supplies a
monotone bound, so after the bound is strictly below the current Kth score
no unseen word can enter the top K. Equal scores still use lexical order.
The same scalar arithmetic computes each shortlisted score; only the
summation order changes, introducing negligible 18-digit roundoff in
probability. The full denominator is independent of the requested limit.

The new core method ~nextWithFactors(history,factors,limit) accepts a sparse
Table keyed by dictionary word: positive numeric multipliers, missing=1.
It returns an Array of two items: the ranked [Directory, fused score,
multiplier] rows and full weighted mass. It is for the unconstrained bridge;
ordinary consumers should use PhonomTopicPredictor~predict.

The bridge lazily caches known-word multipliers, using the TopicSession's
evidence count to invalidate them when observations change the posterior.
Unknown words remain neutral. The neutral-session score cache is retained.
Models are immutable after load and sessions are owned by one caller; do not
mutate model internals or concurrently update the session during prediction.
A change to topic evidence refreshes the cache, so the first prediction
after such a change costs more. Blank phoneme/key input uses the sparse
path; constrained input continues to use the complete compatible set.
~predictExhaustive retains the dev3 scan for regression testing.

## Qualification

Local measurements (single ooRexx process, see qualification-dev4.log):
- 130 comparisons across 5 topic sessions, 7 histories, 3 cutoffs and
  constrained keypad cases. Identical word ordering, base and fused scores,
  evidence, graph concept identities and sense weights. Probability agreement
  within 1e-12.
- External text and concept observations, accept(), unknown observation and
  fast-path mode validation tested.
- Original 53 functional checks, 432 ranking equivalence checks and existing
  integrated Topic Follower checks unchanged.
- Cold topic-aware next-word query: approximately 168 ms.
- Warm queries (varying histories, no result memoisation): 5.3 ms mean.
- Exhaustive warm reference: 231 ms mean. Warm improvement approximately 44x.
- First query after topic update: approximately 132 ms.
- Warm 4-digit T9 prefix: 0.25 ms mean.

These timings are observations, not a latency SLA. Large imported
Boston Crab graphs may grow the size of the adjusted-word set.

## Independent British corpus check

Run tests/topic_heldout.rex on the unchanged 480 held-out British corpus rows.
Only the two recorded preceding words are supplied to the topic session and
the n-gram model; the target is never given to either. No tuning on these
results. 128 rows have usable Topic Follower evidence.

| Mode | Base top 1 | Topic top 1 | Base top 5 | Topic top 5 |
|---|---:|---:|---:|---:|
| T9 prefix (up to 3 digits) | 316 | 315 | 412 | 409 |
| Full T9 | 467 | 466 | 480 | 480 |
| First two phones | 323 | 318 | 415 | 415 |

Topic assistance is useful in demonstrated sustained domain context, but
this short-context test does not show a gain. The bridge is optional; leave
it disabled for a generic short-context keyboard if necessary. These rows
do not test full-document topic tracking. Next qualification should use an
independent domain-labelled British corpus with long preceding passages,
and measure how much evidence is needed before enabling topic weighting.

The dev4 speed changes do not alter dev3's ranking policy in response to
these results. Do not read its normalised scores as calibrated confidence.
