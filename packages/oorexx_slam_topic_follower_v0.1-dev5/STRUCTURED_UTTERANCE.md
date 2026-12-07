# Topic Follower dev5 / Structured Utterance native seam

Architecture: Tom Dyer. Implementation: ChatGPT.
Dependencies: Structured Utterance v0.3, Alchemy Objects v0.8,
ooRexx Crypto v0.1, Boston Crab v0.42; the v0.40 baseline remains gated.

Structured Utterance owns generation-time communicative purpose, data
role, privacy, lineage, information-use, generation intent, acts and
brand context. Topic Follower observes lexical senses and topics after
generation. A detected topic does **not** assert why an agent generated a
span, provide a privacy authority, replace a communicative act, or certify
a generation intent. Boston owns concept identity and interpretation.

```rexx
/* u is the original sealed StructuredUtterance. root holds compiled
   Boston words and topic projection files. Trusted in-process use only. */
reader = .Reader~new(root)
model = .GraphTopicModel~new(root,reader~cs)
bridge = .TopicUtteranceBridge~new(model)
res = bridge~analyseInternal(u)
if res~ok then do
  ev = res~value
  do segmentEvidence over ev~segments
    do o over segmentEvidence~observations
      say o " - " o~concept
    end
  end
end
::requires 'TopicUtteranceBridge.cls'
::requires 'reader.cls'
```

The returned `TopicUtteranceEvidence` has `~utterance` (exact original
object), `~segments` (ordered companion objects), `~localRanks` and
`~documentRanks` (native TopicNode-keyed tables of GraphTopicRank
objects with original supporting GraphObservation references). Each
TopicSegmentEvidence retains `~segment` (exact original sealed segment),
`~ordinal`, `~caption`, `~observations` and its contemporaneous
`~localRanks`. Offset is 1-based in its source segment. Arrays are
copied at list access, no cryptographic claim is made for the derived
graph evidence or its graphs. The source seal is never modified.

A new session is created for every analysis; no private previous
utterance history or cross-request sharing. A graph observation covers
one word or a longest recognised phrase wholly within one source segment.
This version does not join a lexical form split across segment boundaries;
fragments may be independently tokenised. Callers should provide
word-aligned segments for reliable results. This companion is not a replacement for Boston's one-token
readObservations input. The older TopicSentence adapter remains supported.

`analyseInternal` is an explicit trusted in-process operation, not an
access-control mechanism or permission grant. It observes original
segment text; its evidence has the same confidentiality obligations as
that source. Do not persist or export it automatically.

`analysePublic` is a separate conservative public-only analysis:
only PUBLIC, RETAIN, NONE-data-role segments with no lineage are
scanned. Segments in the target acts of any documented information-use
edge are additionally excluded, even when their text is marked PUBLIC.
Every omitted segment clears the local cue window but preserves the
earlier public-only cumulative evidence. No original utterance, segment,
source ID or lineage references are returned; only ordinals and omission
count remain. This is not a de-identification certification, as source
labels and declared relationships may be incomplete and the ordinal
structure itself can be sensitive. This API must remain in the caller's
authorised boundary; use the estate privacy policy for external
disclosure. No automatic JSON serializer or storage path.

For wire/disk interchange, use a coordinated versioned JSON representation
with natural text plus stand-off concept references and offsets, not
inline markers. Coordinate with Boston Crab's ongoing schema work
(RF REQ-00008583). Stable identities are source names or OEWN synset IDs;
never compiled C.nnnn ids. Rehydrate in the receiver's store. Preserve
the distinction between a selected concept and ranked alternatives,
unresolved words, semantic evidence, provenance and generation-time
intent. Do not invent a competing JSON dialect.

Qualification: tests/check_utterance.sh uses actual v0.42 compiled
Boston WordNet source plus a fresh deterministic overlay derived from
the synthetic dev4 fixture. The 209 additional concepts and mapping
records use authoritative v0.42 names; original v0.40 additions are
not blindly appended, since some names/mappings evolved upstream.
