# Queue Fabric QGRAPH2 carrier v0.1-dev4

Architecture Tom Dyer. Implementation ChatGPT. Additive to the accepted dev1 carrier.

The explicit queue.transport.qgraph2 service uses the QGRAPH2 binary envelope and a binary inner DELIVER: 5 byte QFD2! magic, 4 byte unsigned big endian graph length, exact graph bytes. The encoded carrier limit is 1 MiB. Native XTP ordered sessions and end of message remain unchanged. The legacy journal codec stays unchanged; the commissioned type registry restores wire objects. Existing compact carrier and QueueXTPWire link crypto and transcript are unchanged. No compression or automatic fallback. Legacy text DELIVER is refused on qgraph2. Control and RESULT records retain their format.

This release pins graph codecs v0.1-dev3, which traverses and restores binary graphs directly. The QGRAPH1 conversion remains available for compatibility qualification. The native gate runs the direct graph regression, accepted compact and stream tests, 32 binary command checks, and two OS tasks exchanging 1, 40, 64, 128 KiB binary payloads each way. It checks one queue entry per message, exact content, FIFO, sender drain and no extra get. Actual compact carrier bytes must fall between application bytes and application bytes + 2048 per message. This measures session message bytes, excluding packet headers and retransmissions. Receiver buffering remains in RAM. Live protected cross-MU commissioning remains outstanding.

The sender rejects unsupported QGRAPH2 graphs before opening a session, returning XTP_GRAPH_ENCODE_REJECTED. String subclasses without a registered persistence contract are rejected without flattening their identity. The binary DELIVER gate covers nested subclasses and the exact encoded size boundary.

## Runtime boundaries

The QGRAPH2 service is opt-in. Both endpoints must commission the binary
codec, type registry and QFD2! carrier. QGRAPH1 journals and ordinary
queue.transport endpoints remain unchanged. A peer without this service
continues to use its commissioned QGRAPH1 service. A QGRAPH2 frame must
never be silently downgraded or sent to an uncommissioned endpoint.

| Runtime | Current boundary | QGRAPH2 implication |
| --- | --- | --- |
| ooRexx MI / host | Queue Fabric and XTP carrier | Native codec and boundary gate in this package |
| cREXX MI | QGRAPH1 text profile over commissioned carriers | Keep legacy service; binary graph support requires separate qualification |
| NetRexx MI | Queue transport and mixed-runtime ownership tests | Keep legacy service until binary and identity semantics are qualified |
| cREXX µMI | Parent-managed UMIIN001 slot exchange | Treat payload as opaque; no direct QGRAPH2 service |
| Java µMI | Parent-managed DOWN/UP slots | Treat payload as opaque; no direct QGRAPH2 service |
| Python / ooRexx µMI | Guest job slot ABI | Parent owns transport and commit |

The mixed-runtime boundary gate exercises native ooRexx round trips,
cycles, aliases, arbitrary bytes and rejection of cross-format input.
It does not establish cREXX, NetRexx or Java binary codec support.
Cross-MU protected commissioning and mixed-language binary exchange
remain separate acceptance tests. Route only to explicitly commissioned
services and retain the current ownership, epoch and retry rules.
