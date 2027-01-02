# ooRexx Compress v0.1-dev6

**dev6 = dev5 with one change: inflate and gunzip build their output in one buffer** (Architecture: Tom Dyer;
this change, its test and its measurements: Claude (Opus 5.6), lane oodialog_designer, 2 January 2027; approved
by lane clarify, REQ-00019105). dev5 made a new string of the whole output for every literal and every match, so
that the time grew with the square of the output. In `src/NativeCompressProvider.cls`, from `inflateReader` to
`copyMatch`, the output is a `.MutableBuffer` now; callers of `inflate` and `gunzip` get a string, as before. Nothing else of
dev5 is changed, the interface is the same, and the earlier authors' work stands as it did.

| Unpacked | dev5 | dev6 |
|---|---|---|
| 593,401 bytes | 0.19 s | 0.04 s |
| 2,373,601 bytes | 2.26 s | 0.15 s |
| a Word document's text, 2,510,438 bytes | 21.4 s | 1.9 s |
| an Excel sheet, 5,945,306 bytes | not run | 9.5 s |

(The first two are long matches at distance 1, made by the test; the others are real files.)

**Tests.** New: `tests/test_inflate_buffer.rex` (22 checks: matches that overlap themselves, distance 1 and 3 with
length 258, distance equal to length; stored, fixed and dynamic blocks in one stream; the output limit in every kind of
block; the time does not grow with the square: dev5 fails that one). Beside it, not in the package: 120 streams by zlib at
six levels and five strategies, each right, each refused one byte below its length.

**Packages that name oorexx_compress.** They name dev5's folder and go on using dev5 until they change that line
themselves. Their own Autobuild tests were run with dev6 in that folder; the list and the results are in
`QUALIFICATION.md`.

**Seen, not changed.** The zstd decoder builds a block's output in the same way, but a block holds 128 KiB at the most;
62,500, 125,000 and 250,000 bytes took 0.8, 1.3 and 2.3 s. `CompressBuild~VERSION` has said 0.1-dev4 since dev4.

**dev5 = dev4 + indexed PNG encoding** (Architecture: Tom Dyer; PNG work: Claude (Opus 5.5), 2026-11-03).
dev5 adds `src/IndexedPngEncoder.cls` (RFC 1950 framing, native Adler-32, indexed-colour PNG
container over this package's own stored DEFLATE and CRC-32), an optional FOREIGN lane
`foreign/ForeignPngProvider.cls` + `python/oorexx_compress_native.py` (zlib over Foreign Runtime),
and `tests/test_png_encoder.rex` / `run_png.sh` / `validate_png.py` (independent stdlib decode; both
lanes must decode to identical pixels). Nothing in dev4 is changed. The PNG work was first
submitted by mistake as a second "dev3" built on dev2; dev5 supersedes that submission.
SLAM 450 uses it to send panoramas and the plan map to LLM pilots.


Bootstrap-safe compression for ooRexx.

API: `oorexx.compress/0.1`

The default provider is pure ooRexx. It requires no Python, Java, shell
compressor, system compression library, compiler, or Foreign Runtime. dev4 also
contains an **optional** Foreign Runtime/libzstd provider; foreign acceleration
is never a bootstrap prerequisite.

## Native capabilities

### gzip / DEFLATE

- CRC32;
- gzip framing;
- DEFLATE stored blocks (`BTYPE=00`) encode/decode;
- DEFLATE fixed-Huffman blocks (`BTYPE=01`) encode/decode;
- DEFLATE dynamic-Huffman blocks (`BTYPE=10`) decode;
- RFC 1951 code-length alphabet and repeat rules;
- canonical literal/length and distance tree reconstruction;
- empty unused distance alphabet for literal-only dynamic blocks;
- bounded 32 KiB LZ77 matching in the native fixed encoder;
- overlapping history-copy semantics in all compressed decoders;
- gzip FHCRC and CRC32/ISIZE validation;
- bounded raw-DEFLATE decoding with a live maximum-output ceiling for archive/package consumers.

The bootstrap encoder deliberately stays Stored/Fixed. Dynamic-Huffman encoding
is not required to reconstruct the platform and is not claimed. `inflate()` also
has no preset-history API. See `DEFLATE_CONFORMANCE.md` for the exact native
boundary.

### Zstandard

The pure ooRexx encoder intentionally remains a small bootstrap encoder: it
emits standards-conformant Raw/RLE blocks and can therefore represent arbitrary
byte strings without requiring Foreign Runtime.

The pure ooRexx decoder is broader. Within the native 8 MiB window policy and
without an external dictionary it implements:

- standard and skippable frames, including concatenated frame streams;
- variable frame headers, optional/unknown Frame_Content_Size, Window_Descriptor
  and Single_Segment framing;
- Raw_Block, RLE_Block and Compressed_Block;
- Raw, RLE, Huffman-compressed and Treeless literals;
- direct and FSE-compressed Huffman weight descriptions;
- one-stream and four-stream Huffman literal payloads;
- predefined, RLE, FSE-compressed and Repeat_Mode sequence tables;
- literals-length, match-length and offset codes;
- repeat-offset/history execution across compressed blocks;
- 128 KiB Block_Maximum_Size enforcement;
- optional content checksum using native XXH64, seed 0, low 32 bits little-endian;
- standards-required reserved-bit/type rejection while ignoring the frame-header
  unused bit.

Non-zero dictionaries are an explicit capability boundary. The native decoder
also deliberately refuses windows larger than 8 MiB as a local resource policy.

## Optional foreign provider

`foreign/ForeignCompressProvider.cls` uses libzstd through ooRexx Foreign
Runtime. It provides accelerated general Zstandard compression/decompression
while retaining the same `Compress` facade. gzip/DEFLATE continue to use the
pure ooRexx reference implementation.

The provider deliberately does not hide target compatibility.
`libzstd.bridge.json` expects the package transaction to stage a compatible or
rebuilt `libzstd.so.1` beside the bridge before activation.

## Bootstrap rule

Every capability required to install the bootstrap package set remains
available in pure ooRexx. Package integrity remains SHA-256-authoritative;
container checksums are additional transport-corruption detection.
