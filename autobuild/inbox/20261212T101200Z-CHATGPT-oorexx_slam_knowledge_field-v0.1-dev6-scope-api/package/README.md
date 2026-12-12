# SLAM Knowledge Field v0.1-dev6

Architecture: Tom Dyer. Implementation: ChatGPT. Runtime: ooRexx.
An independent knowledge-evidence package beneath Topic Follower, Boston Crab,
Phonom and the other SLAM consumers. This is an offline, first implementation
increment, NOT a deployed knowledge service or a real encyclopedic model.

## Native objects

* KnowledgeSource: source wiki, snapshot date, pinned SHA256 descriptor of
  the staged XML or compressed bzip2 bytes, explicit digest kind (XML_SHA256
  or BZIP2_SHA256), official dump URL, licence.
* KnowledgeReference: stable wiki/page/revision identity, source object,
  title, optional section and permanent oldid URL. Section reference keeps
  immutable source identity.
* WikiArticle: reference object, namespace, main-slot model/format, content,
  redirect target, availability. `eligible` excludes redirects, non-main
  namespace, unsupported models, deleted/external and empty text.
* KnowledgeEntityRef: separate Wikidata QID reference; not a Boston Concept
  and not a claim that the QID is valid in a particular snapshot. The original
  QID is retained alongside optional resolved QID and asserted role.
* KnowledgeConceptLink: source-name + optional OEWN reference, interpreted
  using a receiving Boston ConceptStore. Same native instance when known;
  unknown/conflicting refs stay explicit, never create extensions.
* KnowledgeField: native field with reference, entity and concept-link
  collections; collections returned as copies preserving contained identity.
* KnowledgeLexicalWeight: native field, term, explicit counts, common
  vocabulary count, alpha and smoothed frequency ratio (lift). It is not a
  calibrated probability of a topic or a word, and is not wired to Phonom yet.

```rexx
reader = .WikiExportReader~new(xmlPath, source)
do forever
  article = reader~next
  if article == .nil then leave
  if article~eligible then say article article~reference~id
end
if \reader~complete then exit 1
::requires 'WikiExport.cls'
```

A returned page is a provisional object: the complete input must reach
validated EOF and its digest must independently match before any staged result
can be promoted. Early close is distinguished from complete EOF. Reference
objects retain the exact source object. The source descriptor alone does not
prove authenticity, licensing or admission.

## Streaming reader

The subset follows the main slot of MediaWiki export 0.10/0.11:
https://www.mediawiki.org/xml/export-0.11.xsd
and https://wikitech.wikimedia.org/wiki/MediaWiki_Content_File_Exports .
Direct revision model, format and text are used; later secondary content slots
are not concatenated. Numeric XML scalar references decode to UTF-8, and
predefined XML escapes decode exactly once. Literal CRLF/CR in scalar text
is normalized in accordance with XML text rules. Externally located or deleted
content is unavailable; it is NOT fetched.

Reader input is a local regular, immutable, independently verified XML file
with a complete root and explicit enwiki dbname, or the bounded stdin
stream of the verified bzip2 adapter below. No HTTP, backtracking, XML DTD/entity resolution, comments, CDATA, prefixed
elements, history/cross-shard deduplication or general XML/XSD validation.
Unsupported or malformed selected structures fail closed. It is intentionally
not a universal XML parser; ignored metadata is not schema-validated. Literal UTF-8 is checked
across stream chunks, including ignored metadata. In the next corpus pilot use real pinned export
samples to qualify XML dialect coverage before running bulk work.

Tunables: chunk 64 KiB default, maximum lexical node 8 MiB, maximum page
16 MiB, depth 64; individually validated. No entire-dump array. The caller
must not accumulate all returned articles. Oversize input is rejected, not
truncated. The lexical peak metric measures the input buffer, not total RAM.

Offline aggregate audit (run only within an admitted workspace):

```sh
sh audit_export.sh /immutable/staged.xml <expected-uncompressed-sha256> \
  2026-11-01 https://dumps.wikimedia.org/<official-export-part>
```

The wrapper requires an independently admitted digest, checks it and then
parses, using a read-only file path. It does not claim to defend against
concurrent mutation of a writable workspace. The production adapter must
bind staged input to an immutable verified Storage Fabric object before
opening; the wrapper alone is not a security boundary. The audit outputs only
aggregate counts and byte metrics, not article text. It does not publish.

## Qualification

All XML pages and field counts in the checked-in fixtures are synthetic,
authored for this test. The Boston reader source is real v0.47; fixture concept
names and mapping are deliberately minimal test data, not an OEWN release.
No public dataset download or private transcript is in this package.

Local ooRexx 5.3.0 tests: 104 native/streaming checks, 16 native Boston
concept checks, 33 native Boston reference bridge checks, 27 malformed-input
rejection checks, six compressed-input cases, checksum and aggregate audit.
Bridge uses a native BostonReading revived from a synthetic reading, and a
minimal fixture exposing the actual native ConceptStore; not a full story read.
Prior dev1 stress (unchanged default lexical reader algorithm): 100 pages / 105703 bytes, 4962 bytes lexical peak; 10000 pages /
10597907 bytes, 4990 bytes lexical peak; parse 2.75 s for 10k, observed process
peak RSS 18984 KiB in each run. Synthetic performance is not an estimate of
full real Wikipedia throughput.

See DEVELOPMENT.md for deployment boundaries and next gates.

## Compressed read-only audit

```sh
bash audit_bzip2.sh /immutable/staged.xml.bz2 <expected-compressed-sha256> \
  2026-11-01 https://dumps.wikimedia.org/<official-part> <max-expanded-bytes>
```

Dependencies: Bash, bzip2, sha256sum, realpath and ooRexx. Independent byte
hash precedes decompression; no expanded file. The pipe reads in bounded
chunks; the parser rejects expanded input beyond the declared maximum.
The wrapper holds aggregate output until both parser and decompressor
succeed and rejects any bzip2 diagnostic (including trailing garbage).
Concatenated valid bzip2 members are supported. This is a sequential
integrity audit, not a random-access multistream-index reader. The source
must be immutable during the hash and read. Calling audit_stream.rex alone
does not establish integrity. No persistent output, service, or corpus.

## Boston Crab v0.47 integration

KnowledgeBostonBridge maps native KnowledgeReference and KnowledgeEntityRef
to Boston ExternalRef, and emits BostonLink candidates. Article fields
include source URL, snapshot, license, compressed/raw digest kind and digest.
QID remains distinct from a resolved QID and display label. Reading entities
must exist in the named reading; a same-number entity from another reading
is refused. Class/individual roles are declared assertions, not conclusions
established by the bridge. Class matches require the dual-key resolved
native Boston Concept. ILI and P8814 are candidate origins only: this
increment does not fetch or validate either mapping and never accepts one.
An optional positive lexical lift is explicitly labelled uncalibrated.
No implicit link attachment, acceptance or mutation of Structured Utterance.
A caller may explicitly attach a candidate using BostonReading~addLink.

The bridge checks scalar reference fields through the native JSON
serialization path before emitting them. Boston v0.47/json.cls loses some
numeric-looking strings (e.g. section '001' becomes '1'); such references
are refused rather than silently changed. The original native reference
remains unchanged. BostonReading v0.47 may also resolve a concept by name
alone when reloading a foreign JSON file with conflicting OEWN. We reject
conflicting dual keys before creating a candidate. Do not ingest arbitrary
Boston JSON as accepted evidence; both upstream issues reported to Boston
on REQ-00008721. This package does not patch Boston.

Wikipedia text-derived weights carry attribution/share-alike considerations;
the source descriptors retain license and exact revision. Wikidata IDs,
claims and labels require their own snapshot/provenance and CC0 data contract.
No actual Wikidata query, validation or review pipeline is implemented here.

## Dev3: real-file preflight and revision availability

CODEX-PC real November 2026 pilot (RF REQ-00008793) independently
verified the 2,152,836,948-byte compressed shard against the official
manifest SHA-256. Dev2 then rejected a text-byte mismatch after 40.95 s
(27,368 KiB peak RSS); no verified page count, no expanded file, test
writes on the Architect's USB drive. No full-corpus claim. Evidence:
compressed source SHA256
caae4b3e6a285e4997ff61484f98beef71ecb6871168d174cbdbe788c60594d2.

Wikimedia documents missing historical revision text with original
bytes and main-slot sha1 attributes retained:
https://wikitech.wikimedia.org/wiki/MediaWiki_Content_File_Exports#Revisions_whose_text_MediaWiki_has_lost
and https://www.mediawiki.org/xml/export-0.11.xsd (TextType vs revision SHA1).
Dev3 recognizes only exact empty text with positive declared byte count
and a structurally plausible main-slot SHA1 attribute as MISSING_TEXT.
It is not eligible, contributes no tokens, preserves original page/revision
identity, declared byte string and SHA1 descriptor. Does not assert the
missing hash was verified. A genuine zero-byte text remains PRESENT;
deleted and external remain separately classified. Non-empty mismatches,
missing or malformed SHA1 on empty positive-count text, malformed counts
or unavailable text containing content still fail. The 20-digit bound and
exact normalized-decimal comparison avoid Rexx numeric rounding.
Diagnostic gives validated page/revision IDs and declared/decoded lengths,
not article contents. Aggregates report missing_text, deleted and external
only on complete validated input. The excerpt is a synthetic dialect fixture,
not recovered article material.

The actual mismatch could have another cause; independently diagnose the
pinned shard and rerun rather than assuming the documented lost-text
exception explains the original failure. No new download required.

## Dev4: bounded byte-discrepancy qualification

The same verified shard failed dev3 (RF REQ-00008821, REQ-00008823).
Independent Expat reproduced page 43495437, revision 629845277, declared
2109 bytes versus decoded 2107 after 38,679 direct comparisons; native
audit 53.99 s including checksum and 27,620 KiB peak RSS. Nonempty text,
plausible SHA1, no deleted/external marker. Cause unconfirmed: literal
CR/CRLF normalization, character transformations or other differences
must be investigated against raw bytes and the revision hash. No aggregate
or measured full-shard throughput was obtained.

Strict byte validation remains the default and will still reject this
record. Explicit diagnostic quarantine only, for immutable, verified
staged sources:

    bash audit_bzip2.sh ARCHIVE COMPRESSED_SHA256 SNAPSHOT_DATE OFFICIAL_DUMP_URL MAX_EXPANDED_BYTES MAX_QUARANTINED

The optional final argument (also available on audit_export.sh) is a
canonical integer 0..1000, default 0. A nonempty mismatched revision with
positive declared count, plausible main-slot SHA1 descriptor and bounded
numeric identity may become a native WikiArticle with BYTE_MISMATCH,
available=false, eligible=false and empty content. Original reference,
declared bytes, decoded byte count and SHA1 are preserved. Nothing is
repaired or hash-verified at revision level by this branch. MISSING_TEXT,
DELETED and EXTERNAL remain distinct. The reader refuses a further mismatch
beyond the explicit budget. Unknown entity, malformed structural record,
invalid count, complete-stream and compressed-source verification failures
are not exceptions. The ledger holds only bounded identity/length/hash
metadata; no title or text. Summary and ledger are emitted only on completion
(and both subprocesses must succeed for a compressed stream). See fixtures
and tests for strict rejection, two accepted quarantine records, exceeded
budget, subsequent valid content and failure after quarantine.

Passing the diagnostic audit does not admit the source into production.
No disputed revision may contribute weights; no automatic acceptance,
deployment or activation. Source completeness/eligibility and the
quarantine ledger must be considered when reviewing the pilot. The
quarantine mode does not establish cause or solve the mismatch.

## Dev5: strict UTF-8 and original representation fidelity

The Architect raised Unicode as the likely cause of the real dev3 byte-count
discrepancy; proof for the specific revision remains pending (RF
REQ-00008827, Unicode supplement REQ-00008841). Two composed U+00E9 scalars
encode to four UTF-8 bytes; two decomposed U+0065/U+0301 sequences encode to
six. This explains how a two-byte delta could arise, not what did arise.
Expat and the native reader agreed on 2107 UTF-8 bytes: both preserve
canonical composition, with XML line-end normalization distinguished.

The previous reader checked numeric XML references but trusted raw UTF-8.
This release validates all incoming literal UTF-8 bytes, using bounded
incremental carry (at most three bytes), an ASCII-run fast path, and XML 1.0
scalar bounds. Rejects isolated continuation, overlong sequences, malformed
continuations, surrogate encoding, above U+10FFFF, invalid XML controls,
U+FFFE/U+FFFF and truncated scalar at EOF. Explicit XML declaration must
specify version 1.0 and, if encoding given, UTF-8. Invalid literal encoding
fails even with quarantine enabled; no completed audit output. No
normalization, replacement character insertion or transcoding. An actual
literal U+FFFD is valid XML and preserved, not evidence of a decoder
repair. Numeric XML references remain separately validated.

Tests exercise valid scalar boundaries, composed and decomposed byte
identity, literal and numeric entities, hostile sequences and incomplete
EOF at chunk sizes 1,2,3,4,7,64,65536. A composed 4-byte text declaring
6 bytes remains a strict mismatch, even if its NFD length happens to match.
Canonical/compatibility transformations are independently diagnostic only.
No hash-confirmed recovery or source revision SHA1 validation implemented
in dev5; quarantine does not establish root cause. Downstream normalized
lexical keys, when implemented, must not replace the original source byte
identity or structured anchors.

References: https://www.rfc-editor.org/rfc/rfc3629 ;
https://www.w3.org/TR/xml/#charsets ;
https://www.unicode.org/reports/tr15/ .

## Dev6: opt-in original-revision scope gate

Architecture Tom Dyer; implementation ChatGPT. Independent USB census
REQ-00009069: 3,997,160 pages, 12,915,041,783 expanded bytes, 898,507
main-namespace pages matching length and SHA1; 412 length and 330 hash
mismatches outside namespace 0. REQ-00009067 proved two stripped CR bytes
in one original revision. No general repair.

The optional ninth WikiExportReader argument is a native WikiRevisionGate
with injected digestHex(bytes) provider. Default behavior unchanged.
Scoped mode forbids quarantine; non-main records are unavailable
OUT_OF_SCOPE with no content and original metadata plus decoded length.
All present main-namespace records including redirects and empty text
must match original length and SHA1; missing/deleted/external are unavailable.
WikiArticle~verifiedOriginal is a provisional result of the supplied
provider, not independent archive verification or production admission.
No production SHA1 provider is bundled. Fixtures use precomputed values.
Existing CLI remains legacy strict. Never configure fixture provider in production.

Grid emulator dev17 scope scenario uses the actual native gate on synthetic
rows to test deterministic reduction and promotion, not full corpus processing.
Estate Jobs dev9 owns scheduling, placement, leases and storage. Next:
trusted estate SHA1 provider, bounded bzip2 pull decoder from EstateReader,
staged outputs after digest/decoder/XML EOF and current lease. No path
access in application units. No USB rerun or NewYork1 activation; the
latest CODEX-PC environment lacks the approved USB root.
