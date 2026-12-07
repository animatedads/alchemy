# First public SPEAR source release, 0.1-dev13

Architecture: The Architect (Tom Dyer). Implementation and update: ChatGPT.
Source publication authorised by the Architect on 7 December 2026; the
autobuilder path is approved. No private recordings or derived voice data
are part of the submission. Earlier private checkpoints remain separate.

## Versioned dependencies

- Phonom v0.1-dev3: published US and GB model bytes pinned as in lib/phonom.cls.
  Core and topic adapter source pinned in tests/autobuild_qualify.sh.
- Topic Follower v0.1-dev1: published graph snapshot pinned by manifest.
- GPU/CPU reference dependencies are listed in docs/DEPENDENCIES.tsv; optional
  live GPU service and estate zone/authentication/queue integration remain
  fail-closed, not an Autobuilder gate.
- ooRexx 5.3.x, C++17, POSIX sha256sum. The optional caption-teacher native
  module additionally uses legacy PocketSphinx. The mandatory gates do not
  require private data, PocketSphinx model downloads or a GPU.

## Object boundary

SPEAR's British path now consumes Phonom dev3 PhonomTopicPredictor
directly, including its all-compatible-candidate search prior to top-K
selection. Native WordHypothesis and SenseHypothesis references survive;
SPEAR's bounded acoustic ranking uses the original baseScore and maps
the topicFactor to signed bounded gain (factor-1)/(factor+1).
Phonom's candidate-relative fused probability is retained. The US path
uses the earlier compatible Phonom core and Topic Follower object
adapter because upstream PhonomTopicPredictor is British-only.
Unknown lexical forms receive neutral topic gain. In the GB path, the
topic-aware shortlist is upstream; a zero SPEAR topic cap is only a
ranking ablation on that shortlist, not a neutral retrieval experiment.

The continuous phone decoder does not yet invoke Topic Follower.
The native object adapter accepts explicit timed word-span alternatives and
exports TopicSentence objects to the proposed Boston Crab receiver.
The RF coordination is REQ-00008485 and the Phonom integration messages
REQ-00008491 and REQ-00008497. No consumer deployment claimed.

## Autobuild tests

The source manifest covers every release file except itself. The mandatory
test wrapper runs in an isolated temporary copy to avoid publishing native
binaries, generated fixtures, journals or test work directories. Tests
include corpus validation, phone acoustic training, profile routing,
phonetic/temporal/rolling decoders, real Phonom US/GB API and projection
qualification, and real Topic Follower's native word/concept contract.
All test recordings are generated tone-like synthetic waveforms.
They are not English speech accuracy or hardware GPU qualification.

## dev14 continuation

Dev13 above is historical. The dev14 source-only release pins Phonom dev4,
Topic Follower dev2 and Boston Crab v0.40 (for the canonical-store gate).
The new native semantic graph search closes words inside the beam and
retains native TopicSentence/TokenObservation objects; no pre-segmented
word spans are required. Its mandatory synthetic and rolling-graph gates
do not use recording-specific speaker data or transcripts. The independent
verified-evidence rule, limitations and ablation options are in
SEMANTIC_GRAPH.md.

## dev15 continuation

Topic Follower dev3 replaces the dev2 source snapshots for engagement
with Boston Crab v0.40's actual battle and betrothal concepts. The live
gate verifies both canonical IDs, OEWN aliases, actual parent relations,
alternative senses and two independent semantic paths using the published
Reader store. No fixture or extension is used.
