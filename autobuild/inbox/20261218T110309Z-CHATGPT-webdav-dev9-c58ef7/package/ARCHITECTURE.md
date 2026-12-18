# WebDAV dev9 qualification

The native test gate selects an explicit runtime profile. The bundled Storage sources are restricted to qualification.

# WebDAV dev8 qualification

The estate runner selects the interpreter explicitly and resolves the pinned Storage package from the estate root. The optional live TLS harness composes the HTTPS server with the same WebDAV streaming adapter.

# WebDAV dev7 continuity

HTTPS owns HTTP and TLS framing. WebDAV supplies the selected representation length through a metadata-only HttpResponse subclass for HEAD. Ordinary Storage-backed GET selects the registered byte-source factory directly without first materialising the object. Range GET retains the bounded range path. Terminal HTTP upload failure aborts its staged session; this does not change the resumable session API.

## Prior architecture

# WebDAV v0.1-dev6 architecture

```text
client PUT body
    |
    v
HTTPS v0.4.8 requestBodyStream
    |  bounded chunk / disconnect / finish
    v
WebDavHttpsStreamingAdapter
    |
    v
WebDavHttpsUploadConsumer
    |
    v
WebDavStreamingUploadSession
    |
    v
StorageByteSink staging
    |  exact length + SHA-256 + policy
    v
StorageRef / catalogue / namespace publication
```

No namespace or catalogue publication occurs before the final commit.

```text
client GET
    ^
    | bounded TLS writes
HTTPS v0.4.8 HttpResponse~stream
    ^
    | readChunk(max)
StorageByteSource (fresh per request)
    ^
    | source factory
WebDavByteSourceRegistry
```

## Authority

- HTTPS owns TCP, TLS, HTTP framing, request-body delivery and response-body
  transport backpressure.
- WebDAV owns DAV method selection, preconditions, properties, locks, sync and
  the decision to publish a completed upload.
- Storage Fabric owns StorageRef identity, namespace policy, byte source/sink,
  verification and storage commit mechanics.
- Queue Fabric owns durable command delivery when selected.
- Hercules/Storage media codecs own AWSTAPE representation mechanics.

The HTTPS streaming seam is duck-typed and has no WebDAV/Storage dependency.
The WebDAV adapter is its consumer, not its owner.

## Concurrency rule

A `StorageByteSource` has mutable read position.  A reusable DAV object must
therefore expose a source *factory* for concurrent HTTP GETs.  dev6 local-file
registration creates a fresh source for every response.
