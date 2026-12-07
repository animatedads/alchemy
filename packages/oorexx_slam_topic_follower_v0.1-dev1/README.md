# Topic Follower SLAM — v0.1-dev1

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
British English (en-GB). This version tokenises ASCII letters and digits; original
token spelling/case is retained, but punctuation, exact spacing, multiword
phrase matching and multilingual tokenisation are not yet implemented.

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
    military  -  military
    engagement  -  combat engagement

- TopicSentence subclasses Array; iterate over ordinary ooRexx objects.
- TokenObservation~string returns original surface token, ~form returns the
  canonical LexicalForm, ~concept returns the selected TopicConcept instance,
  and ~senses returns ranked SenseHypothesis objects. No choice is made when
  there is no sense or none has a probability strictly above 0.5. The token is
  retained, with a .nil concept slot. ~usedAsEvidence identifies topic-bearing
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
senses.txt supply the namespaced extension graph and lexical edges; train.txt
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
change on rebuild. The tf: concepts are local extension concepts, not
claims that Boston Crab already defines them.

RF coordination: REQ-00008485 to CLAUDE on boston-crab, asking for native
concept-array input, unresolved slot handling and a shared graph-object
contract. The proposed integration boundary is implemented here; Boston
Crab's consumer changes are not yet confirmed. No reasoner input should
be reconstructed from printable forms.

## Qualification and limitations

Fresh ooRexx GitHub source checkout 3b5febd72dc3d26b90051de411a1d1b30fbbb3cd;
built ooRexx 5.3.0 r0 with a local CMake guard omitting optional ncurses
when development libraries are missing. No interpreter source changes
otherwise. Qualification: standalone 85/85, Boston import 94/94.
Boston Crab's PitfallChecker: clean for all three Rexx source files.
Eleven authored holdouts classify subject and register correctly in both
modes; not a corpus accuracy claim. The test also validates likelihood
normalisation, prediction nonmutation, topic switching, conceptual identity,
typed graph relation endpoints, string chaining and unresolved object slots.

Next qualification: independent held-out corpora per register; calibration
and unknown-topic thresholds, disjoint train/test split by document/source,
multi-topic and register-switch cases, Unicode and phrase handling, and
reusable trained-model persistence. No live Boston Crab consumer yet.
