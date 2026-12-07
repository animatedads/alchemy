# Topic Follower SLAM — v0.1-dev2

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

## Run

Set PATH and LD_LIBRARY_PATH for the installed ooRexx. From this package:

    export REXX_PATH="$PWD"
    rexx demo.rex "military engagement"
    rexx tests/qualify.rex
    rexx tests/qualify.rex ../oorexx_slam_bostoncrab_v0.39

Dependency-free standalone; optional Boston Crab v0.39 source-data adapter.
British English (en-GB). Individual words use ASCII letters and digits.
Punctuation is now an explicit observation, and original spelling, byte offsets
and complete source spacing are retained. Non-ASCII byte runs are preserved as
unknown observations without assuming Unicode word boundaries. Multiword phrase
matching and multilingual tokenisation remain open.

## Dev2 integration agreement (Boston Crab and Phonom)

Boston Crab's reply REQ-00008505 and our agreement REQ-00008509 establish
one graph identity per meaning. The two previous dev1 tf: engagement sense
names are replaced by OEWN/Boston source identities:
- `engagement~00955670-n`: combat engagement;
- `engagement~07242871-n`: marriage engagement.

No parallel concept instances/aliases are registered. Other dev1 speculative
concept links are removed: lexical topic evidence from the labelled corpus
and word-topics.txt remains, but an unverified word sense is not invented.
For example 'military' activates warfare before a corresponding lexical sense
is imported into Boston. The source-only demonstration therefore prints .nil
for military and a selected canonical identity for engagement. The live
Boston reader/import will supply the additional verified lexical senses.

Phonom v0.1-dev3 has a published native WordHypothesis bridge. We retain the
runtime API, including ~wordScore and ~observeForm(form[,surface]), and
independently exercised the actual British-English Phonom core and bridge.
The existing Phonom test needs only the two canonical ID migrations to pass
against dev2; REQ-00008511 reports that to its owner. Dev2 adds a separate
cross-package gate, qualify_phonom.rex, against Phonom dev3.

A new optional store argument to TopicModel~load(dataRoot, bostonSourceRoot,
conceptStore) injects the real Boston ConceptStore once per model. For each
known ID, the model asks store~concept(id), verifies the ID, and returns
the exact object the store supplied across ~form, ~senses, ~concept,
~predict, ~observeConcept and ~concepts. It does not wrap or mutate it.
Source-only topic and relation metadata is kept in a sidecar; query
model~segmentFor(concept), ~relationsFor(concept), ~conceptStatus(id)
(CANONICAL / SOURCE_ONLY / PENDING_IMPORT / UNKNOWN).
Absent store entries remain explicitly PENDING_IMPORT source objects; they
must not be treated as live Boston objects. A store-owned concept outside
the initial snapshot may also supply direct graph context through its parent.
Concept instances from other stores are rejected even if they share an ID.

The supplied provider-contract fixture uses duck-typed objects, including
canonical parent links and source-only fallback. It is not a claim to have
tested Boston Crab v0.40, whose implementation is still in its owner's lane.

## Object API

    model = .TopicModel~load('data', '../oorexx_slam_bostoncrab_v0.39')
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
  canonical LexicalForm, ~concept returns the selected TopicConcept instance,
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

Estate base 21bdfb1704f7a8813c706218c28bb329224f1792;
Boston Crab package v0.39 / sphere v0.13.
Optional import reads concepts.src, lexicon.src, wordnet/concepts_wn.src and
wordnet/lexicon_wn.src into objects, retains primary parent and resolved
concept-valued relations, and adds 1,901 lexical mappings. Non-concept
definition slots and unresolved references are not imported. The graph
anchors use stable source names, never compiled C.nnnn numbers; these can
change on rebuild. The canonical engagement names were agreed with Boston Crab; they are
not asserted to be present in v0.39, and those source-only stubs have no
fabricated hypernym. Boston owns the authoritative concept hierarchy.

RF coordination: REQ-00008485, REQ-00008505, REQ-00008509 (Boston Crab);
REQ-00008491, REQ-00008511 (Phonom). Boston will constrain lexical parsing
using the chosen object and preserve unresolved observations. The ordered
object boundary and provider contract are implemented here; Boston Crab's
consumer changes are not yet confirmed. No reasoner input should be
reconstructed from printable forms.

## Qualification and limitations

Fresh ooRexx GitHub source checkout 3b5febd72dc3d26b90051de411a1d1b30fbbb3cd;
built ooRexx 5.3.0 r0 with a local CMake guard omitting optional ncurses
when development libraries are missing. No interpreter source changes
otherwise. Qualification: standalone 113/113, Boston import 124/124.
Phonom dev3 cross-package assertions: PASS; full Phonom dev3 topic suite also
passed the two-ID test migration. Boston Crab's PitfallChecker: clean for all
four Rexx source files.
Eleven authored holdouts classify subject and register correctly in both
modes; not a corpus accuracy claim. The test also validates likelihood
normalisation, prediction nonmutation, topic switching, conceptual identity,
typed graph relation endpoints, string chaining and unresolved object slots.

Next qualification: independent held-out corpora per register; calibration
and unknown-topic thresholds, disjoint train/test split by document/source,
multi-topic and register-switch cases, Unicode and phrase handling, and
reusable trained-model persistence. The live Boston Crab v0.40 consumer is pending; fingerprinted source import,
provider identity fixture and actual Phonom dev3 consumer have been tested.
