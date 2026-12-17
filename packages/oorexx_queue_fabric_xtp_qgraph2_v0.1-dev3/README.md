# Queue Fabric QGRAPH2 carrier v0.1-dev3

Architecture Tom Dyer. Implementation ChatGPT. Additive to the accepted dev1 carrier.

The explicit queue.transport.qgraph2 service uses the QGRAPH2 binary envelope and a binary inner DELIVER: 5 byte QFD2! magic, 4 byte unsigned big endian graph length, exact graph bytes. The encoded carrier limit is 1 MiB. Native XTP ordered sessions and end of message remain unchanged. The legacy journal codec stays unchanged; the commissioned type registry restores wire objects. Existing compact carrier and QueueXTPWire link crypto and transcript are unchanged. No compression or automatic fallback. Legacy text DELIVER is refused on qgraph2. Control and RESULT records retain their format.

This release pins graph codecs v0.1-dev3, which traverses and restores binary graphs directly. The QGRAPH1 conversion remains available for compatibility qualification. The native gate runs the direct graph regression, accepted compact and stream tests, 32 binary command checks, and two OS tasks exchanging 1, 40, 64, 128 KiB binary payloads each way. It checks one queue entry per message, exact content, FIFO, sender drain and no extra get. Actual compact carrier bytes must fall between application bytes and application bytes + 2048 per message. This measures session message bytes, excluding packet headers and retransmissions. Receiver buffering remains in RAM. Live protected cross-MU commissioning remains outstanding.

The sender rejects unsupported QGRAPH2 graphs before opening a session, returning XTP_GRAPH_ENCODE_REJECTED. String subclasses without a registered persistence contract are rejected without flattening their identity. The binary DELIVER gate covers nested subclasses and the exact encoded size boundary.
