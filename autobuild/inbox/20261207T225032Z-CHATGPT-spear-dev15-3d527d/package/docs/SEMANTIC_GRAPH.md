# SPEAR 0.1-dev15 — continuous semantic graph search

Architecture: Tom Dyer. Implementation: ChatGPT.

SPEAR consumes the timed acoustic alternatives emitted by the existing
5 ms clock / 120-second rolling recogniser. Word closure is now a search
decision, not an externally supplied word boundary. The Phonom dev4
GB pronunciation trie uses the existing acoustic compatibility mapping.
Topic Follower dev3 receives each complete candidate word at closure,
before native beam pruning, and returns its actual TokenObservation
(including ranked SenseHypothesis objects) and bounded topic gain.
This is not a new acoustic learner or a retrained British speaker profile.

Example (model and graph file names are supplied by the application):

```rexx
model = .TopicModel~load(topicData, bostonRoot, sharedConceptStore)
evidence = .array~of(.SpearFollowerEvidence~new(,
  sharedConceptStore~concept('military-personnel'),0,400,,
  'EXTERNAL-CONFIRMATION'))
scorer = .SpearGraphTopicScorer~new(model,evidence)
options = .array~of(64,2,.5,4,10,1.5,1,4)
paths = .SpearSemanticGraph~decode(gbModel,graphFile,,
  .SpearAudio~sha256(graphFile),scorer,options)
sentence = paths[1]~sentence
do o over sentence
  say o ' - ' o~concept
end
::requires 'lib/semantic_graph.cls'
```

The application owns the shared concept store; no duplicate graph object
is created. Without a bound store, the Topic Follower source snapshot
provides source-only concepts, not canonical live instances. Unresolved
senses are .nil, and the ranked alternatives remain available. The
canonical combat/marriage IDs are battle and betrothal; their OEWN
aliases are oewn:00955670-n and oewn:07242871-n. The exported results remain objects; SAY and
~string are presentation only.

Each SpearGraphPath supplies ~objective, ~events, ~words (timed
word-closure events), and ~sentence (a native TopicSentence).
Events preserve start/end, phone, variant, selected flag, acoustic delta,
seam eligibility, optional wordStartMs and actual TokenObservation.
~lexicalCost and ~topicBonus keep the scoring contributions separate.
The caller receives defensive copies of the result collections, retaining
the original lexical and graph references.

## Search policy and controls

The eight options are beam width, contextual order (0, 1, 2 previous
words), Phonom cost weight, maximum alternative acoustic delta (-1 for
selected-only), unknown cost, word insertion bias, maximum topic bonus,
and number of returned complete paths (1–8). These are research controls,
not calibrated probabilities. Native trie states retain open-word
start, last phone, trie node and recent lexical context. The beam is
bounded and the competing histories need not be exhaustive. Phone events
and their time boundaries are fixed by the input rolling graph; only
supported alternatives and word closures can change. Selected silence
and ineligible seam events cannot be replaced. An unmatched sequence
has an explicit unknown path with no fabricated concept.

For a known word with prior independent evidence, the scorer divides
its contextual Topic Follower word likelihood by neutral likelihood,
clamps the ratio to [0.125,8], and converts it to signed bounded gain
(factor-1)/(factor+1). Unknowns or no evidence produce zero gain. The
native objective adds acoustic and phonetic/lexical cost, word bias and
the existing repeat penalty, minus the bounded topic contribution.
A topic cap of zero disables its effect on rank while still returning
concept objects; this ablation does not imply that the complete paths
are true speaker words. Acoustic selected-only is a separate control.

The scorer admits independently verified lexical forms or externally
confirmed graph concepts, checks exact graph identity, ordering and
nonoverlap, and uses only records ending at or before the candidate's
start. It retains the most recent 128 eligible records within a 120 s
window. There is no automatic confirmation of a predicted word;
callers must actually establish the provenance. The same exogenous
verified state applies to all hypotheses at a given word start. This
prevents a guess from strengthening itself; learning a reliable
automatic evidence-admission policy remains future work.

## Qualification and scope

The authored phone test demonstrates different latent boundaries for
the same phones (i scream / ice cream), alternate concept selections
for engagement, and a controlled change from sing to ring only when
the measured R alternative is available and an independent wedding
anchor is active. The rolling test runs over actual synthetic
acoustic-derived events with a 120-second seam. The canonical-store
check loads the actual published Boston Crab v0.40 Reader and its ConceptStore.
It verifies both OEWN aliases resolve to the original live concepts and
that independent military and wedding anchors select the corresponding
objects from identical acoustic events, with no store extensions. Neither
the synthetic tests nor retrospective private timing establish improved
recognition of unseen speech. No private recordings, captions, speaker
weight files or real recording results are distributed.
