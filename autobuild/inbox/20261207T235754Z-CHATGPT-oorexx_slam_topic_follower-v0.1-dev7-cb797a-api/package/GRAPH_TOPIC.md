# Topic Follower dev7 — WordNet graph analysis

Architecture: Tom Dyer. Implementation: ChatGPT.
Runtime: ooRexx. The offline preparation script requires Python 3 and PyYAML
solely to parse the verified OEWN YAML distribution and build data files. The
runtime, scan, posterior, graph traversal and observation processing are ooRexx.

## Early context and prediction

The existing TopicModel/TopicSession API and Boston/Phonom native objects remain.
A single cue may change ~senses (e.g. military -> battle), but ~wordScore gates
subject and register independently, until ~context(axis)~state == 'LOCKED'.
The immutable context snapshot contains ~node (the actual TopicNode), ~support,
~probability and ~margin. A lock requires three distinct cues in the last 12
usable observations, each individually favouring a class by >=1.5x; acquisition
requires leading posterior >=0.70 and margin >=0.35. Retention requires the
same leader, >=0.55 posterior, >=0.15 margin, >=2 distinct cues. This is a
heuristic, not a calibrated confidence. In the tracking state the ungated
mixture is still available via ~rawWordScore. Existing ~status is unchanged.
~evidence continues to invalidate Phonom's likelihood cache. Unknown tokens
do not change that coarse posterior/revision. Do not confuse top rank and lock.

## Semantic projection

GraphTopicModel is an **additional**, configurable, nonexclusive graph layer.
Load a Boston compiled folder with hydrated data and reuse the exact Reader
ConceptStore. Topic nodes are native TopicNode objects. Each root/subtopic is
anchored to verified OEWN synsets (data/graph-topics.txt); these are semantic
projections, not claims that the topic hierarchy is WordNet's is-a hierarchy.
The provided graph explores the military/naval, engineering, politics/history,
science, media and commerce areas. Other domains can substitute a topic file.
GraphTopicModel does not change TopicSession's existing subject/register tree,
and GraphTopicSession is not yet plugged into Phonom's TopicSession bridge.

    reader = .Reader~new(root)
    graph = .GraphTopicModel~new(root,reader~cs)
    session = graph~session
    caption = session~observeCaption('0:00','The submarine sailed.')
    do item over caption
      say item '-' item~concept
    end
    do rank over session~active
      say rank~node rank~weight rank~support
    end
    ::requires 'GraphTopicFollower.cls'
    ::requires 'reader.cls'

~form, ~senses and ~concept retain actual graph references. GraphCaption is a
separate analysis view grouping longest matched noun phrases of up to five
words and preserving their original text offsets, not a drop-in replacement
for the Boston parser's one-token TopicSentence. ~sources on each GraphTopicRank
retains the underlying GraphObservation objects; no flattened evidence.

For each lexical form, use all imported noun senses and the complete selected
adjective families (explicitly anchored adjective synsets) with reciprocal
rank priors normalised per form; cross-POS ordering is a heuristic, not POS
tagging. Do not automatically accept the first sense as truth. The graph
retains all hypernyms, instance hypernyms and domain_topic relations with
weight one, plus a verified inverse mero_part edge with weight <=0.5
(divided by number of known wholes). At most one part-of edge can contribute
along a path. Boston's native primary parent is retained; part-of does not
become is-a. Multiple paths contribute their maximum affinity, not repeated
votes. Each form contributes at most one unit mass to each projected node;
overlapping nodes may legitimately receive the same evidence.

A configurable local window (48 content observations by default) keeps at most one representative
per lemma; unknown content ages out evidence. A branch locks independently
with >=3 distinct source lemmas each weight >=0.25 and aggregate weights >=1.5.
A parent receives its descendants' evidence. Multiple branches can lock at
once. ~snapshot(.true), ~active(.true), and ~rank(parent,.true) track the whole
document separately. Cumulative distinct support is not a probability and
can accumulate incidental topics in long documents, so inspect the evidence.
~wordScore is neutral (1) before lock; active topics can raise sense and
lexical weights by at most 3, but never feed the enhanced posterior back into
the source cue votes. WordNet identifies polysemy, not correct POS in context.

## Reproduce on a private subtitle file

Use the authoritative OEWN 2025 release, not guessed lemma names:

    git clone --depth 1 --branch 2025-edition https://github.com/globalwordnet/english-wordnet.git oewn2025
    # exact tag commit dc343f2683279ecbb13fab4e2fd778d7b162d287
    python3 tools/prepare_wordnet.py --wordnet oewn2025 --boston "$BC_ROOT" \
        --topics data/graph-topics.txt --text /private/transcript.txt --out /private/overlay
    rexx "$BC_ROOT/compile.rex" /private/overlay
    REXX_PATH="$PWD:$BC_ROOT" rexx tools/assess_subtitles.rex /private/overlay

The builder strips YouTube chapter/title lines and time/duration metadata,
preserves caption timestamps and never trains on counts. It hydrates a new
private source copy using existing Boston names and exact WordNet mappings,
then imports new concepts with Boston's source naming convention. New names
are provisional until accepted by Boston's lane; consumers should key by
OEWN synset. Source graph and existing package never modified. Raw captions,
source-specific vocabulary and results remain in the caller's private folder.
The Git package's regression fixture is independently authored and contains
no private transcript. OEWN 2025 data derived from Princeton WordNet and
Open English WordNet, CC BY 4.0 and WordNet license; see fixture license files
and provenance. No external network access is needed to run its tests.

Timing: CLI reports a detection after processing an entire timestamped caption,
not exact speech word onset; caption starts are descriptive. Morphology uses
conservative regular endings and a small irregular list, and proper names,
misspellings, units and ASR homonyms can create spurious votes. Nouns and
selected adjectival senses only, not full POS or entity resolution. No
confidence calibration or general-purpose unsupervised topic discovery claim.

## Optional transport and industry profile (dev7)

The default data/graph-topics.txt remains unchanged. The independent
optional data/graph-topics-transport-industry.txt adds general branches
for transport, logistics, animal and road/rail transport, military
vehicles, air warfare, aviation, manufacturing, firearms, rocketry
and several maritime and industrial subtopics. The anchors are
verified OEWN 2025 synset IDs, not keywords from a private corpus.

Use the same private preparation tool with --topics pointing to the
optional profile. GraphTopicModel~session(160) selects a wider local
content window without changing the lock threshold, graph, or cumulative
distinct-lemma evidence. The standalone subtitle tool accepts the
window as its second argument (default 48); the Structured Utterance
bridge constructor accepts the same optional second argument. Valid
integer windows are 1..10000. Long windows improve continuity but
can carry stale topics after a transition. Compare short and medium
windows; lock coverage is not accuracy. Both contexts are independent
sessions; no hypothesis is fed back as source evidence.

Known WordNet hyphenated compounds use exact surface and offsets
with a normalized space-separated lexeme key. A hyphen is only
consumed inside a known phrase and only when attached on both sides;
other punctuation and spaced dashes remain hard boundaries. Word
counters count the underlying word spans, not the internal hyphen.
No change to the one-token Boston adapter.

tests/qualify_transport.rex uses a synthetic authored OEWN overlay
from tests/graph_transport_input.txt and the actual Boston v0.43
store; 25 checks for branch activation, U-boat sense identity,
punctuation, counter integrity, 48/160 window expiry, and bounds.
It is a qualification fixture, not independent accuracy evidence.
