# Topic Follower dev7 / Structured Utterance native seam

Architecture: Tom Dyer. Implementation: ChatGPT.
Dependencies: Structured Utterance v0.3, Alchemy Objects v0.8,
ooRexx Crypto v0.1, Boston Crab v0.43 for JSON; v0.40 and v0.42 remain gated.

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
utterance history or cross-request sharing. Each contiguous permitted
run is scanned using its exact original separatorBefore and text
as temporary scanner input. The canonical result is not that string:
it is a native collection of TopicSpanObservation objects. Each
observation inherits GraphObservation and has one or more
TopicSegmentSlice objects with original native segment references,
ordinal, one-based offset and length, observation-relative offset,
and text. The observation retains exact surface including intervening
separators. Slice coordinates are ooRexx byte positions, not Unicode
codepoints. The ~offset accessor is relative to the first source slice;
~runOffset identifies the position in the permitted scanner run.

A cross-segment observation is shared by identity in each contributing
segment's list and appears once in evidence~observations. Callers
wanting to count or enumerate lexical observations should use the
latter. A segment's local topic snapshot is causal: an incomplete
word or phrase does not contribute votes until its final bytes have
arrived. The segment's eventual observation list may reference a
phrase whose end occurs later; that is not a prediction or backdating.
Omitted segments break runs and reset local context. Punctuation
is handled as before. An omission is treated as an unknown text
boundary, not as permission to reconstruct withheld characters.

This remains separate from Boston's one-token readObservations
input. The original TopicSentence adapter remains supported.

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
disclosure. No automatic serialization or storage.

## Explicit documentary JSON boundary

Boston Crab v0.43 now has BostonReading, native Concept~makeJson and
UnknownConcept. Use TopicEvidenceReading only at the explicit storage
or wire boundary. It is a topic-evidence companion with schema
alchemy.topic-follower.evidence/1, not a replacement for
alchemy.bostoncrab.reading/1 or the Structured Utterance seal.
Native Concept references use Boston's exact {concept,oewn} shape;
no compiled IDs. The same concept-reference convention applies to
selected and alternative senses. No inline markers or second
concept reference dialect.

```rexx
archive = .TopicEvidenceReading~fromEvidence(ev,.true)
jsonText = archive~toJson
other = .TopicEvidenceReading~fromJson(jsonText,otherReader~cs)
do missing over other~unknown
  say 'Unresolved:' missing
end
say other~observation(3)['concept']
::requires 'TopicEvidenceReading.cls'
```

The explicit .true opt-in is needed for FULL_INTERNAL evidence; it
is not an authorization decision. Public-only is permitted by default
but is not disclosure-approved. The caller must apply estate access
and privacy controls before export. No filesystem writes are performed.

The archive's native ~tree preserves ordered source segments, their
separators, local ranks, whole-document ranks, ordered observations,
surface and lemma, selected/alternative concept objects, heuristic sense
weights, per-node votes, and source slices. Observation IDs are local
to the archive and link both segment and topic source lists.
~observation(id) resolves an observation record; ~supportingObservations
resolves rank sources to the same record instances. ~fromJson rehydrates
concept IDs against the supplied recipient store. An unknown source
name or a conflicting known name/OEWN pair remains Boston UnknownConcept
and is exposed in ~unknown; it is never silently aliased. Source
Structured Utterance seal, generation-time metadata and native
TopicNode graph are not recreated from this documentary projection;
retain the original utterance separately. Archived scores are
historical evidence, not trusted inputs to a live classifier or
proof of permission, consent, privacy or intent. This uses the
estate json.cls for the structure. Source text/lemma/separator and
source IDs are explicitly quoted as literal JSON strings: numerical
spellings such as 001 and literal backslash-u0041 survive exactly.
Offset units remain ooRexx byte positions; this is not a new Unicode
normalisation system.

Verified Boston v0.43's actual live BostonReading -> JSON -> native
BostonReading -> sealed StructuredUtterance -> topic evidence. The
realiser does not assign privacy authority: UNKNOWN remains UNKNOWN,
and the public-only bridge excludes these segments. The checked-in
normalized story_typhoon expected reading.json has a trailing comma
in the reader object (RF REQ-00008611); the qualification uses the
live runtime output instead. RF REQ-00008607 records the shared
concept-reference convention and name/synset conflict observation.

Qualification: tests/check_utterance.sh uses actual v0.42 compiled
Boston WordNet source plus a fresh deterministic overlay derived from
the synthetic dev4 fixture. The 209 additional concepts and mapping
records use authoritative v0.42 names; original v0.40 additions are
not blindly appended, since some names/mappings evolved upstream.

Dev6 gate tests/check_boston43_reading.sh compiles the same declared
OEWN fixture on actual v0.43, reruns graph and existing bridge tests,
then runs split-segment and JSON/Boston interoperability checks.

Dev7: .TopicUtteranceBridge~new(model,160) explicitly selects the content-event window. Default remains 48; protected gaps still reset local context. Attached hyphens within known lexical compounds retain their exact surface and segment slices.
