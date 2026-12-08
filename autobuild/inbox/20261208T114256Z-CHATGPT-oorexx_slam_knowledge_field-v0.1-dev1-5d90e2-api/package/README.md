# SLAM Knowledge Field v0.1-dev1

Architecture: Tom Dyer. Implementation: ChatGPT. Runtime: ooRexx.
An independent knowledge-evidence package beneath Topic Follower, Boston Crab,
Phonom and the other SLAM consumers. This is an offline, first implementation
increment, NOT a deployed knowledge service or a real encyclopedic model.

## Native objects

* KnowledgeSource: source wiki, snapshot date, pinned SHA256 descriptor of
  the *uncompressed staged XML bytes*, official dump URL, licence.
* KnowledgeReference: stable wiki/page/revision identity, source object,
  title, optional section and permanent oldid URL. Section reference keeps
  immutable source identity.
* WikiArticle: reference object, namespace, main-slot model/format, content,
  redirect target, availability. `eligible` excludes redirects, non-main
  namespace, unsupported models, deleted/external and empty text.
* KnowledgeEntityRef: separate Wikidata QID reference; not a Boston Concept
  and not a claim that the QID is valid in a particular snapshot.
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
with a complete root and explicit enwiki dbname. No compressed-stream adapter,
HTTP, backtracking, XML DTD/entity resolution, comments, CDATA, prefixed
elements, history/cross-shard deduplication or general XML/XSD validation.
Unsupported or malformed selected structures fail closed. It is intentionally
not a universal XML parser; ignored metadata is not schema-validated and raw
UTF-8 relies on official export integrity. In dev2 use real pinned export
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
authored for this test. The Boston reader source is real v0.46; fixture concept
names and mapping are deliberately minimal test data, not an OEWN release.
No public dataset download or private transcript is in this package.

Local ooRexx 5.3.0 tests: 104 native/streaming checks, 16 native Boston
checks, 27 malformed-input rejection checks, checksum and aggregate audit.
Stress: 100 pages / 105703 bytes, 4962 bytes lexical peak; 10000 pages /
10597907 bytes, 4990 bytes lexical peak; parse 2.75 s for 10k, observed process
peak RSS 18984 KiB in each run. Synthetic performance is not an estimate of
full real Wikipedia throughput.

See DEVELOPMENT.md for deployment boundaries and next gates.
