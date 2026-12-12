# ooRexx WebDAV Gateway v0.1-dev7

## Dev7 — native estate qualification

- r13938 native application-contract regression against exact Storage Fabric dev23-precision2.
- HEAD returns selected representation length via HttpResponse's public metadata contract, with no byte-source allocation for ordinary source-backed objects. Range is ignored for HEAD.
- Full GET of ordinary source-backed objects always streams; small source-backed objects are not silently buffered.
- Terminal streamed PUT denial cleans the staged sink; standalone resumable session semantics are unchanged.
- Native consumer fixture covers independent source cursors, successful commit, denied commit, abort, and sequential-media exclusion.
- Run `WEBDAV_STORAGE_ROOT=/exact/storage/root REXX=/path/to/rexx bash tests/run_estate.sh`. The gate checks runtime and exact dependency member SHA-256 values.

This is a candidate artifact: live HTTPS v0.4.8 TLS, real Queue broker, and estate emulator execution remain unqualified. The Autobuilder integration intentionally publishes artifact only. No canonical accepted package promotion is implied.

## Dev6 history


dev6 closes the host-boundary gap identified in dev5 by wiring WebDAV to the
new generic HTTPS Server v0.4.8 bounded streaming contract.

## HTTPS streaming integration

`WebDavHttpsStreamingAdapter` installs two complementary surfaces:

- the ordinary `WebDavHttpsAdapter` interceptor for DAV methods and bounded
  bodies;
- a pre-body HTTPS streaming selector for ordinary PUT requests.

For a claimed PUT, HTTPS supplies body chunks to `WebDavHttpsUploadConsumer`.
The consumer delegates to `WebDavStreamingUploadSession`, which stages to a
StorageByteSink and publishes only after exact byte count, physical stage size,
SHA-256 verification, Storage policy/preconditions, catalogue admission and
namespace binding.  Disconnect/abort never publishes a partial object.

The consumer's `maximumChunkBytes` delegates to the upload session's
`nextMaximum()`, so WebDAV can tighten transport backpressure dynamically.

Sequential-media content types are deliberately not claimed by the generic
streaming PUT path.  Cards, paper and AWSTAPE continue through the
representation-aware import path until their codecs expose a streaming import
contract.

## Full streaming GET

Objects backed by a registered byte source can now return
`HttpResponse~stream(source, size, ...)` for an unbounded full GET.  HTTPS owns
HTTP/TLS writes and Storage remains byte-source authority.  Range GET remains
bounded and unchanged.

`WebDavByteSourceRegistry` now supports source factories.  Local-file-backed
objects use `registerLocalFile()`, which creates a fresh `StorageByteSource` per
request so concurrent GETs do not share mutable source position/open state.
Callers that register other reusable sources should use `registerFactory()` for
the same reason.

## Existing dev5 capabilities retained

- PROPFIND / PROPPATCH;
- COPY / MOVE;
- shared and exclusive DAV locks;
- RFC 4918 state-list core for `If`;
- Range GET / If-Range;
- RFC 6578-style sync-collection REPORT;
- restartable lock and sync journals;
- durable collection dead properties;
- Queue Fabric typed mutation objects;
- cards, paper and AWSTAPE representations;
- HET remains explicitly unsupported.

## Qualification boundary

The dev5 package has prior exact ooRexx 5.3.0 r13196 evidence at 14/14 PASS.
The dev6 delta has static integration forcing tests in the current environment,
but this exact dev6/HTTPS-v0.4.8 pair still requires exact-host runtime and live
TLS large PUT/GET qualification.
