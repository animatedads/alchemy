# Queue Fabric QGRAPH1Z and QGRAPH2 v0.1-dev3

Architecture: Tom Dyer. Coding and written by: ChatGPT.

Additive graph codecs; Queue Fabric v0.9-dev11 and ooRexx Compress v0.1-dev5 are dependencies. The existing QGRAPH1 and journal formats remain unchanged. QGRAPH2 now traverses directly, using the same first-encounter IDs, postorder node emission, registered factories and three-pass restore semantics. QGRAPH1Z remains unchanged. Each supports encode, decode, canEncode, typeRegistry, pack (QGRAPH1 text -> new representation) and unpack (exact QGRAPH1 text).

## QGRAPH2
Binary on the wire. Magic QGRAPH2 (7 bytes), unsigned big-endian 32-bit node count, then root token and that many nodes in original graph order. Token N = nil, S = length-prefixed raw string, R = unsigned 32-bit node ID. Node: ID, one-byte kind; A then count and tokens; T then length-prefixed map type, count and key/value tokens; P then length-prefixed registered persistent type and state token. All lengths/counts/IDs are unsigned 32-bit network order. Raw strings preserve arbitrary bytes, including NUL. Arrays, Tables, IdentityTables, Directories and registered persistent types are preserved within existing QGRAPH1 semantics. References checked against declared node set; duplicate IDs, invalid kinds, trailing bytes and truncated data fail. encode/decode no longer construct QGRAPH1 text. pack/unpack remain the original compatibility conversion APIs.

## QGRAPH1Z
Magic QGRAPH1Z (8 bytes), unsigned big-endian 32-bit uncompressed QGRAPH1 byte count, four CRC32 bytes in the Compress facade's existing representation (little-endian), then raw DEFLATE from existing Compress~deflateFixed. Decode with Compress~inflate(bytes, declaredSize), verify exact byte count and CRC, validate graph shape before invoking existing restore. The native compressor may accept equivalent streams/padding according to its own decoder; this is not a canonical cryptographic envelope. No shell, external compressor, alternative compression library or dynamic class loading. Compression is explicit and not promised to shrink every graph. CRC is not authentication. Authenticate before decoding; do not compress secrets together with attacker-controlled values where an observer can measure lengths.

## Bounds and compatibility
8 MiB encoded limit, 20,000,000-byte QGRAPH1 intermediate limit, 65,536 nodes, 262,144 collection entries, 4,096-byte persistent type ID. Direct encode charges raw bytes and collection entries during traversal; direct decode validates the entire binary graph before allocating registered objects. The 20,000,000 text limit applies only to compatibility conversion APIs. Existing registered factories remain trusted and responsible for their own state validation. No mixed-format fallback or journal migration. New wire profile and binary inner record integration are separate, not active here.

## Qualification
Local ooRexx 5.3.0 r13938: QGRAPH2 runtime 33 checks passed against Library dev6 QueueGraphPayloadCodec and Alchemy Objects 0.8/Crypto 0.8.6. Binary string 1,000/8,000/32,000/48,000 bytes encoded as 1,016/8,016/32,016/48,016 bytes, respectively. QGRAPH1Z source translation passed locally; actual compression dependency not available locally in this increment. Mandatory Autobuild checks run both codecs against accepted dev11 and accepted Compress dev5; pending at submission. No native XTP profile switch or deployment.

## Dev3 qualification
Retains all original tests and adds byte-for-byte comparison of direct encoding with pack(legacy~encode(...)), including cyclic graph and registered persistent types. Adds 128 KiB and 1 MiB binary exact-wire/round-trip checks and timing observations. No timing threshold. Host runtime pending; no carrier dependency switch or deployment. Direct decoder uses token arrays and retains raw binary; resource usage still requires measurement. Existing pack/unpack and QGRAPH1Z unchanged.
