# SPEAR–Topic Follower object boundary, dev11

Architecture: Tom Dyer. SPEAR source-only research. Private data excluded.

## Responsibility and interfaces

Topic Follower owns the conceptual graph, lexicon/sense identities and topic
likelihood. SPEAR owns timed acoustic possibilities and the recognition
branches. Phonom owns phonetic/T9/context lexical predictions. Do not
conflate these independent sources of evidence. The native rolling phone
decoder remains unchanged; this experimental ooRexx word-span adapter is
not yet wired into the continuous recording decoder.

No source release or verified API for the separate Topic Follower chat was
located when this boundary was implemented. The following locally implemented,
typed reference objects are a provisional integration contract and test
provider, NOT the other project's trained semantic model.

| Object | Semantics |
|---|---|
| SpearConcept | Graph snapshot ID, stable concept ID, label, subject or genre. |
| SpearConceptLink | Source and target concept object references and edge weight. |
| SpearLexicalSense | Stable sense ID, word form and concept object reference. Two senses can have identical spelling and phones. |
| SpearTopicGraph | Immutable graph snapshot; typed edges and lexical sense lookup. |
| SpearTopicEvidence | Confirmed sense object, time bounds, strength, provenance. |
| SpearTopicState | Graph object, immutable observation history and time; support query by concept object. |
| SpearPhoneSpan | Complete possible canonical-phone sequence, start/end ms, acoustic delta, seam eligibility, selected flag. |
| SpearRecognitionHistory | Persistent parent, selected candidate object, independent topic state, cumulative cost. |
| SpearTopicCandidate | Timed span, word and sense, raw Phonom score, separate lexical and topic costs. |
| SpearTopicForecast | Speculative word, sense, pronunciation, prefix length, nextPhone(), distinct from observed candidates. |

Concept objects are interned within a particular graph snapshot;
membership checks require the actual object, not merely matching label
or stable ID. Senses use their own IDs. Object references travel in-process.
Collections returned from public methods are defensive copies. Each competing
history references its parent and its own state. Topic and genre can coexist;
neither is a mandatory single-label classifier. External storage/queue
transport will require versioned graph identity and object-ID resolution at
the receiver, not prose or untyped IDs; no new queue/storage implementation
is claimed here.

## Example

```rexx
/* graph supplied by the reference/provider adapter */
initial = .SpearTopicState~new(graph)
history = .SpearRecognitionHistory~new(initial)
ranker = .SpearTopicPhonom~new(phonom, .5, 1, 4)
predictions = ranker~forecast(history, .array~of('EH','N','G'))
ranked = ranker~rank(history, acousticSpanObjects)
branch = history~extend(ranked[1])
/* branch~candidate~sense~concept is an object, if sense is known */
```

An independently verified matching sense can be provided as the second
argument of extend. This is an explicit trust boundary: the caller is
responsible for authenticating provenance; a string provenance label
does not establish evidentiary quality. Acoustic evidence alone does
not distinguish homophonous senses. An ambiguous choice should remain
unconfirmed until independent disambiguation is available.
Only the legacy Phonom call projects the last two word forms and input
canonical phone array onto its documented string arguments. No concept
object, graph, evidence, or semantic branch is flattened. The return is
a candidate/forecast object array.

## Reference scoring policy (illustrative, not fitted)

For an observation with strength s, age a milliseconds, add
s * 30000/(30000+a) mass to its concept and one-hop edge-weighted
mass to each neighbouring concept. Support is mass/(1+mass). This is
bounded evidence support, not calibrated probability; multiple concepts
may have simultaneous high support. Keep at most 128 independent,
nonoverlapping observations within 120 seconds. Reject duplicates,
foreign graph identities, speculative evidence and clock rewind.
Recognition branch extension advances time without producing an
observation by default. A previous hypothesis may be revised by
branching from its persistent ancestor; no state mutation or refeeding
its own predictions.

For full acoustic spans, lower costs rank first:
acoustic delta + lexical cost - topic bonus.
Lexical cost = weight*(1-PhonomScore/bestPhonomScore);
topic bonus = cap*support(concept). Cap zero is the semantic off control.
Only supplied acoustic alternatives within the configured delta cap
and eligible at rolling seams can be changed. Unknown words/sounds
have neutral topic support; unmatched sounds are explicitly retained.
The experimental interface takes supplied complete same-interval acoustic
word paths; it does not infer boundaries from the dev10 event graph.

Prefix forecasts use the same independent lexical and topic components,
but no acoustic observation or timing: forecasts must never be committed
or counted as evidence. The next expected phoneme can be inspected by
the downstream recogniser. Forecasts are currently conditional on the
Phonom top-K list (maximum 100 word forms, expanded into all known
senses of those forms), so a topic-favoured word outside that list will
not be recovered. The production graph provider should allow topic
lexicon candidates to join a wider phonetic search before final pruning.

## Qualification

From package root, with ooRexx 5.3.0 on PATH and Phonom dev2 class source:
```sh
sh tests/run_topic.sh ABSOLUTE_US_MODEL ABSOLUTE_GB_MODEL ABSOLUTE_PHONOM_SRC
```

Synthetic conceptual graph and phone strings; actual independent
Phonom US and GB models. Tests include same-spelling/same-pronunciation
military/marriage engagement, multiple concept/genre activation,
graph propagation and recency, branch isolation, untrusted evidence,
immutable arrays, known and unknown words, acoustic eligibility,
prefix forecasts, and zero semantic weight. No held-out audio accuracy
results are claimed by dev11. Next: exchange graph/provider contract
with the Topic Follower chat, use a verified graph snapshot, integrate
object candidates and forecast bridge into rolling decoding, and compare
semantic-off and semantic-on on genuinely held-out speech.
