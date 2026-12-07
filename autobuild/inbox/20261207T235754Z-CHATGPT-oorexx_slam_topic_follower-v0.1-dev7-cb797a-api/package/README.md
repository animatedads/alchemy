# Topic Follower SLAM — v0.1-dev7

Architecture: The Architect (Tom Dyer). Implementation: ChatGPT, 2026-12-07.

## Purpose

A small, 100% ooRexx, object-valued probabilistic context engine. Words activate
concept graph segments; segment evidence changes the probability of subsequent
words and of the meanings of ambiguous words. Subject and document register
are independent axes: authentication is the subject of a statute, judgment,
RFC or complaint, without those documents becoming the same register.

The model is a supplementary likelihood layer, not a reasoner or truth
authority. Boston Crab continues to reason on concepts; Phonom may supply
phonetic/T9 candidate priors.

## New in dev7

Optional broader transportation and industrial graph with verified OEWN
anchors; default graph unchanged. GraphTopicModel~session accepts an
explicit content-event window (48 default, 1..10000); TopicUtteranceBridge
accepts the same optional constructor argument. Hyphenated known compounds
match one observation with exact original source spans, without merging
unknown or punctuated words. See [Graph topics](GRAPH_TOPIC.md).

## New in dev6

Cross-segment word/phrase analysis retains native segment slices and
one observation identity, with causal snapshot timing. Explicit
JSON documentary companion uses Boston Crab v0.43 concept references,
checked on actual Boston Reading -> sealed Structured Utterance output.
See [Structured Utterance integration](STRUCTURED_UTTERANCE.md).

## New in dev5

Native Structured Utterance v0.3 evidence companion. No changes to
the sealed utterance or generation-time evidence. Boston Crab v0.42
qualification is additional to the supported v0.40 integration.
See [Structured Utterance integration](STRUCTURED_UTTERANCE.md).

## New in dev4

[Graph analysis, lock policy and reproducible evaluation](GRAPH_TOPIC.md).
Lexical prediction stays neutral until a subject/register has independently
locked. Immediate object-valued sense inference is unchanged. A separate
WordNet semantic projection follows parent and typed part-whole relationships,
with local and whole-document context, including native observation evidence.
No private subtitle data is included.

## Run

Set PATH and LD_LIBRARY_PATH for the installed ooRexx. From this package:

    export REXX_PATH="$PWD"
    rexx demo.rex "military engagement"
    rexx tests/qualify.rex
    rexx tests/qualify.rex ../oorexx_slam_bostoncrab_v0.40

Dependency-free standalone; optional Boston Crab v0.40 source-data adapter.
British English (en-GB). Individual words use ASCII letters and digits.
Punctuation is now an explicit observation, and original spelling, byte offsets
and complete source spacing are retained. Non-ASCII byte runs are preserved as
unknown observations without assuming Unicode word boundaries. Multiword phrase
matching and multilingual tokenisation remain open.

## Dev3 live Boston Crab + Phonom integration

Boston Crab v0.40 is published. Its compiled ConceptStore maps the OEWN
synsets 00955670-n and 07242871-n to its actual canonical objects, named
battle and betrothal respectively. Dev2 used the preliminary
engagement~00955670-n and engagement~07242871-n names agreed in
REQ-00008505/8509; those were seed identities, not the final store names.
Dev3 migrates to the actual v0.40 names. Do not create concepts under the
earlier names. The alias map is a separate lookup, not a second graph.
Use model~conceptBySynset('00955670-n') or
model~conceptBySynset('oewn:00955670-n'); both return the exact battle object.
A conflicting synset mapping is an error, not an implicit graph fork.

    reader = .Reader~new(compiledBostonRoot)
    model = .TopicModel~load('data', bostonSourceRoot, reader~cs)
    session = model~session~observe('military')
    sentence = session~observeSentence('The engagement lasted two hours.')
    result = reader~readObservations(sentence)
    ::requires 'TopicFollower.cls'
    ::requires 'reader.cls'

In a live model, sentence[2]~concept == reader~cs~concept('battle').
In a separate Reader/session with wedding context, the same word selects
that store's exact betrothal object. Both sentences yield one proposition,
no unread sentence and no notes. The verb's HEADS item index is 3.
Boston's own observation suite also passes 43/43.

The optional store argument binds the actual supplied concept object.
Source-only metadata lives in a sidecar; query model~segmentFor(concept),
~relationsFor(concept), ~conceptStatus(id)
(CANONICAL / SOURCE_ONLY / PENDING_IMPORT / UNKNOWN).
Absent store entries are marked PENDING_IMPORT and are not live Boston
objects. A store-owned concept outside the initial snapshot can supply
direct graph context through its parent. Same-name objects from other
stores are rejected by identity. The source-only seed data remains useful
without Boston, but is not a separate authoritative ontology.

Phonom v0.1-dev3's actual WordHypothesis bridge is qualified using the new
source names, retaining word identity, both sense alternatives, acoustic/T9
hard constraints, and accept-only evidence. Its owner has been informed of
the ID migration. The independent Topic Follower gates run the real dev3
and dev4 optimised bridges.

RF: REQ-00008505, 8509, 8525 (Boston canonical object contract);
REQ-00008511 (Phonom). The parser still owns syntactic interpretation: an
unresolved Topic Follower choice is nil, even though Boston may pick a sense
using grammar or its own context. No probability printed in this README is
a calibrated real-world confidence.

## Object API

    model = .TopicModel~load('data', '../oorexx_slam_bostoncrab_v0.40')
    session = model~session
    sentence = session~observeSentence('military engagement')
    say sentence[1] sentence[2]
    do o over sentence
      say o ' - ' o~concept
    end
    selectedConcepts = sentence~concepts
    ::requires 'TopicFollower.cls'

Actual output:

    military engagement
    military  -  The NIL object
    engagement  -  combat engagement

- TopicSentence subclasses Array; iterate over ordinary ooRexx objects.
  ~source and ~string preserve the exact original input, including punctuation
  and spacing. Punctuation/unknown observations retain their original slots.
- TokenObservation~string returns original surface token, ~form returns the
  canonical LexicalForm, ~concept returns the selected concept instance (actual Boston Concept when bound),
  and ~senses returns ranked SenseHypothesis objects. No choice is made when
  there is no sense or none has a probability strictly above 0.5. The token is
  retained, with a .nil concept slot. ~offset and ~length are 1-based byte span
  coordinates relative to the original input (~offset is .nil for external
  observeForm calls without source position); ~kind is word, punctuation or unknown.
  ~usedAsEvidence identifies topic-bearing
  tokens. Selection snapshots use context before the current token, so a
  word cannot elevate its own preferred sense by feeding itself into context.
- TopicConcept~string is readable display; ~id is the source-stable name;
  ~parent and ~relations retain graph object references; ~segment returns
  the anchored subject TopicNode (inherited from is-a ancestors).
- TopicRelation~kind, ~source and ~target retain a typed graph edge.
- TopicSentence~concepts returns an ordered Array of the actual selected
  concept references, including .nil positions. No string flattening.
- TopicSession~observeForm(form [,surface]) accepts a lexical object.
- TopicSession~observeConcept(concept) accepts a concept object belonging to
  the same graph, biases subject without inventing a register, and returns
  ConceptObservation. Neither operation needs textual serialization.
- TopicSession~observe(text) updates context and returns the session.
- TopicSession~rank('subject'|'register') returns TopicHypothesis objects
  (node and probability); ~probability(node) aggregates parent probability
  from descendants; ~status returns UNKNOWN, AMBIGUOUS or LIKELY.
- TopicSession~senses(word) returns ranked sense objects; ~predict(array,
  limit [,priors]) returns ranked WordHypothesis objects (~form, ~probability,
  ~senses, ~concept, printable ~string). Candidate priors are an optional
  Table keyed by canonical word, enabling Phonom integration.
- TopicSession~predictVocabulary([prefix [,limit]]) generates candidate
  forms from the learned vocabulary itself. Candidate probabilities are
  normalised over the full candidate set before truncation; not absolute
  next-token probabilities. Predictions do not modify vocabulary or evidence.

## Data and statistical method

topics.txt defines two independent graph hierarchies. concepts.txt and
senses.txt supply verified canonical identity anchors and lexical edges;
word-topics.txt provides explicit lexical topic evidence without claiming a sense; train.txt
has authored, labelled en-GB examples (not harvested real documents).
For each observed word, class unigram likelihood uses its class count and
20 background-distributed smoothing pseudo-counts. The subject graph adds
a fixed eight-count semantic prior budget per leaf, split over anchored
lexical forms, and across ambiguous segments. This avoids rewarding a
graph simply because more terms have been imported in it.

On each useful token the class prior is mixed with 6% uniform probability
to permit recovery; bounded likelihood ratios then update the distribution.
Adjacent repeated tokens are capped at two; common function words are
ignored for updates. Direct concept evidence multiplies affected class
weights by 16. All class distributions normalise over the registered
vocabulary and a single unknown bucket. Prediction combines topic and
register mixture likelihoods, dividing out the common background and
optionally multiplying by a caller's candidate prior. The two axes can
correlate, so this is a ranking heuristic, not a calibrated confidence model.
Per-sense scores use the graph segment's relative posterior; unanchored
senses retain a neutral weight. Ties are deterministically ordered by
identifier but remain ambiguous.

## Boston Crab integration

Boston Crab v0.40, compiled locally in a temporary directory.
Optional import reads concepts.src, lexicon.src, wordnet/concepts_wn.src,
wordnet/wn_map.words and wordnet/lexicon_wn.src into objects, retains primary parent and resolved
concept-valued relations, and adds 1,907 lexical mappings. Non-concept
definition slots and unresolved references are not imported. The graph
anchors use stable source names, never compiled C.nnnn numbers; these can
change on rebuild. Battle and betrothal are the verified Boston names. Boston owns the
authoritative concept hierarchy (battle -> military-action; betrothal ->
promise). Topic Follower separately anchors their likelihood segments.

## Qualification and limitations

Fresh ooRexx GitHub source checkout 3b5febd72dc3d26b90051de411a1d1b30fbbb3cd;
built ooRexx 5.3.0 r0 with a local CMake guard omitting optional ncurses
when development libraries are missing. No interpreter source changes
otherwise. Qualification: standalone 113/113, Boston v0.40 source and provider fixture 124/124; live Reader 32/32.
Phonom dev3 cross-package assertions: PASS; full Phonom dev3 topic suite also
passed the earlier two-ID test migration. Boston Crab's PitfallChecker: clean for all
five Rexx source files.
Eleven authored holdouts classify subject and register correctly in both
modes; not a corpus accuracy claim. The test also validates likelihood
normalisation, prediction nonmutation, topic switching, conceptual identity,
typed graph relation endpoints, string chaining and unresolved object slots.

Next qualification: independent held-out corpora per register; calibration
and unknown-topic thresholds, disjoint train/test split by document/source,
multi-topic and register-switch cases, Unicode and phrase handling, and
reusable trained-model persistence. The live Boston Crab v0.40 Reader, source import,
provider contract and actual Phonom dev3 consumer are qualified.
