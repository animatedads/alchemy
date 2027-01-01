# SPASH Ogg page catalogue, sparse waypoints and source-bound sidecar — v0.4

Architecture: Tom Dyer. Implementation and qualification script: ChatGPT GPT-6.

## Existing estate interfaces

This adds Ogg structural indexing alongside the existing SPASH native spash_ogg_seek.c decoder and existing MediaByteSource absolute-range protocol. It uses the same sizeBytes, sourceIdentity and readAt(offset,count) interface as Media Object Access. It does NOT copy that interface or supplant MediaSeekIndex: the latter rightly requires proven decoder access points, which arbitrary Ogg page/granule positions are NOT.

Run via shell command: sh run_tests.sh, with ooRexx 5.3.0 in an isolated package directory. Only the source's 27-byte Ogg page headers and 0–255 lacing bytes are fetched; compressed packet bytes are not read. The scan is one-time local linear page enumeration, producing sparse per-track waypoints. Subsequent pageAtOrBefore(key,granule) queries use binary search, with no new source reads. Results distinguish physical Ogg serial numbers, simultaneous logical streams, and a new link group after all active streams close; both serial and group form a track key (e.g. 1/17).

Each byte-source must be the authorized resident replica. Source identity and length are rechecked at the end, but this interface alone cannot establish immutable content, physical locality, authorization or SHA-256. Storage Fabric owns those guarantees.

## Qualification boundary

- Synthetic positive: 8 structural pages, 2 overlapping serials, 1 subsequently chained link, 3 distinct track identities; exact page/offset/granule and binary search checks.
- Virtual 1 GiB+ source: 16,512 pages of 65,307 bytes each (1,078,349,184 logical bytes), WITHOUT allocating or transferring that payload. Structural metadata reads 4,656,384 bytes, far less than 1 GiB, and 130 sparse waypoints with stride 128. This is a virtual byte-source fixture, NOT a playable 1 GiB Ogg.
- Eleven fail-closed synthetic cases cover invalid magic, truncation, no BOS, duplicate BOS, sequence gap, reverse granule, unclosed stream, invalid identity, invalid stride metadata budget, and source identity changing during indexing.

This parser does NOT verify CRC, codec headers, packet continuation, Vorbis/Opus-specific granule-time conversion, decode preroll or audio samples. Its output must never be advertised as a sample-accurate codec seek or real multi-logical-stream decoder qualification. An Ogg page waypoint may help choose a bounded region, but native libav still owns codec framing and verifies exact output against its audio clock and reference.

Default limits: 1,000,000 pages and 16 MiB of fetched headers/lacing bytes per scan; sparse stride 64. Larger budgets must be explicitly configured; no automatic whole-file Storage Fabric transfer.

Reference: Rasen Falcon sphere spash-ogg-seek, articles ogg.seek.start and ogg.seek.storage. Original TP07 native seek at 85% was independently reported as 1,035,389 compressed bytes of 162,805,582 (0.636%); that qualification predates the source fence and is separate from this index.

## v0.2 native qualification correction (12 December 2026)

The first immutable v0.1 Autobuilder submission returned FAIL, not PASS: ooRexx error 99.907, because two separate EXPOSE statements appeared at the beginning of `init` and `scanPages`. The corrected version uses one initial EXPOSE statement per method, checks no-granule cases without numeric conversion of `.nil`, enforces the metadata budget BEFORE header reads, and adds the changing-source negative case. Its independent source compilation/fixture PASS must be established by a **new** Autobuilder receipt for v0.2. Prior v0.1 failure must never be erased or relabelled.

## v0.3 compact source-bound sidecar (12 December 2026)

Class `src/SpashOggIndexSnapshot.cls` serializes the complete structural sparse waypoint catalogue to a bounded text snapshot with a binary-safe hexadecimal source identity, source size, link-group/serial track keys and physical page offsets. Restore checks exact immutable source identity and source size, count/format/bounds/ordering and rejects altered or stale snapshots; every in-memory lookup checks the version fence. Sidecar publication (atomic write, checksum, access control and StorageRef authorization) remains Storage Fabric's responsibility.

`tests/test_snapshot.rex` exercises synthetic multiple logical streams and a virtual 1 GiB+ recording: no source reads on restore or further hot lookups, and a compact text payload. Seven additional negative cases cover malformed text, alternate source identity, changed length, point count, trailing bytes, out-of-range offsets and source mutation after restore. The snapshot still encodes only Ogg **page candidates**, never certified codec/preroll access points; decoding must use the native libav provider and independent PCM timing validation.

v0.2 and v0.3 are separate immutable Autobuilder submissions. Their qualification states are determined only by their respective receipts, never by a PR source commit.

## v0.4 ooRexx execution-state hygiene

The class-level scan uses `indexObject`, never the special ooRexx variable `RESULT`, so nested message invocations cannot replace the reference held by the application. The immutable v0.2/v0.3 submissions are not modified; v0.4 is a new complete source/test package. Its native ooRexx PASS status must be established by a v0.4 Autobuilder receipt. All previous version results remain separate.
