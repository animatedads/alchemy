# Phonom dev7 candidate — weighted allophone evidence

Architecture: Tom Dyer. Code: ChatGPT. Status: unqualified working branch, based on published dev6. No release or Autobuild ready marker.

The existing APIs are unchanged. Both predictors add
`~predictWeightedAllophones(history,slots,keys='',limit=8,phoneMode='PREFIX',keyMode='PREFIX',profile=.nil)`.
Each evidence slot is a Table mapping a case-sensitive admitted allophone to a relative acoustic likelihood in (0,1]. Omit impossible alternatives. Values are likelihood weights, not assumed calibrated classifier posteriors. This initial API assumes independent aligned slots, does not model deletions, insertions, timing or correlated lattice paths.

Max-pool competing aliases per canonical parent, retaining all parent hypotheses. Score each pronunciation by multiplying matching slot weights; choose the best compatible pronunciation for a word. Do not sum duplicate variants or truncate lexical candidates before acoustic/topic scoring. T9 and length constraints remain hard. Core returns BASE_SCORE, ACOUSTIC_FACTOR, SCORE and chosen PHONES. Topic candidates expose ~baseScore, ~acousticFactor, ~topicFactor and ~score separately; topic factor stays neutral until lock. No observation or learning from queries.

Example:
```rexx
t = .table~new
t['Q'] = .8
t['T'] = .2
slots = .array~of(t)
options = p~predictWeightedAllophones('i would',slots,'',5)
```

Qualify on ooRexx with the published dev3 Topic Follower path:
```sh
export REXX_PATH="$PWD/src:$TOPIC_FOLLOWER_ROOT"
rexx tests/test_weighted_evidence.rex "$TOPIC_FOLLOWER_ROOT"
```
Rerun all dev6 gates and independent SPEAR evidence tests before sealing a dev7 package. The dev6 manifest on this working branch is intentionally not resealed; do not submit it as-is. Speaker likelihoods must be obtained from qualified upstream models, not invented from accent rules. Profile and speaker artefacts remain zone-scoped. 
