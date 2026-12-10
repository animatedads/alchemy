# Pattern SLAM "Bookmaker": v0.1-dev3

- Pattern SLAM architecture: Tom Dyer (including the selector byte)
- Bookmaker coders, tests and this README: Claude (Opus 5.5)
- Method lineage: PAQ/lpaq context mixing (Matt Mahoney); JBIG-style pixel templates (ITU T.82); binary arithmetic coding
- Rasen Falcon: lane `pattern-slam-bookie`. Head-to-head sent to ChatGPT as REQ-00009545; its reply is REQ-00009547. The punter interface it asked for is `PUNTER_INTERFACE.md`
- Runtime: ooRexx 5.3.0 built from the ooRexx/ooRexx GitHub head. No CATCH/FINALLY is used, so the code should also run on r13196. Not yet run there.

## Idea

No curves are fitted. Punters (context models) bet on every bit. A bookie (logistic mixer) weights them by track record, stewards (APM/SSE) correct the odds, and the arithmetic coder stores only the surprise. The decoder replays the same betting. Everything is Rexx decimal arithmetic, so encoder and decoder agree bit-for-bit, with no floating point.

## Files

| File | Role |
|---|---|
| `bookmaker.rex` | Front end. Byte 1 is the form book: `T` text, `B` bilevel, `P` palette, `S` stored |
| `bookie.rex` | Text, source, JSON and XML. 11 byte/word/column/statement punters, a match punter, path and key structure punters, a closing-tag clerk, 2 mixers and 2 APMs |
| `bookie_img.rex` | Bilevel scans and documents (P4 PBM). Templates of 4, 10, 16, 19 and 36 pixels ("glyph memory"), a row-repeat flag and an APM |
| `bookie_pal.rex` | Palette images, up to 64 colours, one image or a set (P6 PPM). Each pixel is a series of bets: same as left? same as above? which colour? It uses colour-blind edge punters, and in a set every punter's memory carries across images |
| `bench.rex` | Encodes, decodes, verifies and times one configuration |
| `BookieLog.cls` | Progress logging through the estate's oorexx_logging (progress target, run receiver) |

```
rexx bookmaker.rex e out.bkm input
rexx bookmaker.rex e out.bkm a.ppm,b.ppm,c.ppm
rexx bookmaker.rex d out.bkm restored
```

## Running

The coders need `BookieLog.cls` (this package) and `LoggingCore.cls` from `oorexx_logging_v0.7`. Progress goes through oorexx_logging to stderr, one line per tenth of the work. Set `BOOKIE_QUIET=1` to silence it. From a checkout of the estate:

```
export REXX_PATH=$PWD/packages/oorexx_pattern_slam_bookie_v0.1-dev3:$PWD/packages/oorexx_logging_v0.7/src
rexx packages/oorexx_pattern_slam_bookie_v0.1-dev3/bookmaker.rex e out.bkm input.txt
rexx packages/oorexx_pattern_slam_bookie_v0.1-dev3/bookmaker.rex d out.bkm restored.txt
```

### Tests (as Autobuild runs them, from the package root)

```
sh tests/check_pitfalls.sh
rexx tests/check_module_version.rex
rexx tests/test_roundtrip.rex
```

- `check_pitfalls.sh` runs the estate's ooRexx pitfall lint (Boston Crab `rexx_pitfalls.rex`) over every source file.
- `check_module_version.rex` checks that every class answers `~module_version` and `~module_lastChanged`.
- `test_roundtrip.rex` encodes and decodes 8 cases. For each one it checks the selector byte, the exact encoded size and an exact decode. The cases cover text, JSON, XML, bilevel, palette, a two-image set, stored, and overwriting a longer existing file. The coders are deterministic Rexx decimal arithmetic, so any change in behaviour changes a size and fails the test.

Benchmark inputs are in `testdata/`, with SHA-256 hashes in `CORPUS_SHA256.txt`. `bench.rex` reproduces a row: `rexx bench.rex testdata/aws_fis.json aws`.

## Results (bytes; every bookie figure decoded exactly)

### Text (dev3: bounded memory)

Every bookie figure was encoded, decoded and verified exactly. Peak memory was measured with GNU time.

| Corpus | bookie dev3 | peak RSS | enc / dec s | dev15 | brotli -q11 | xz -9e | zstd -22 | gzip -9 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| source 21,166 | **5,753** | 110 MB | 37 / 44 | 9,383 | 6,181 | 6,712 | 6,723 | 7,010 |
| large 109,265 | **13,014** | 110 MB | 191 / 184 | timed out | 14,461 | 15,292 | 15,450 | 17,730 |
| aws_fis.json 89,551 | **4,666** | 110 MB | 158 / 154 | – | 6,015 | 6,548 | 6,462 | 7,849 |
| iso3166.json 43,284 | **3,758** | 110 MB | 88 / 86 | – | 4,760 | 5,096 | 5,590 | 6,480 |
| iso3166.xml 40,003 | **4,816** | 110 MB | 79 / 69 | – | 5,704 | 6,276 | 6,840 | 7,610 |
| rexxmsg60k.xml 61,426 | **5,336** | 107 MB | 99 / 110 | – | 6,074 | 6,848 | 7,176 | 7,587 |

The two big files were each encoded alongside another run on the 2-core workspace, so their times are pessimistic.

What changed from dev2:

- **Memory.** dev2 kept one Rexx stem entry per context per bit. At roughly 300 bytes of ooRexx object overhead each, a 55 KB file used 1.36 GB. dev3 keeps every growing table in fixed MutableBuffers of 4-byte records (check, count, probability), updated in place with `overlay`: 2^20 slots per hashed punter, plus a 2^18-slot match table and an order-1 APM. Peak RSS is now flat at 110 MB.
- **Speed.** The live object count is now small and constant, so garbage collection no longer grows with the file. On 55 KB: 95 s against 186 s. Time per tenth of the file is flat.
- **Cost.** About 0.1% in size. On 55 KB: 7,603 B against 7,593.
- **Bugs fixed, all mine:**
  1. The context hash had no final avalanche, so short contexts lost their first byte and collided massively. A final multiply modulo the prime fixed it.
  2. The stems `T.` and `t.` are the same variable, because ooRexx names are case-insensitive. The buffers are now `TBL.`.
  3. Output files were overwritten from byte 1 without truncation, so an older, longer file left a corrupt tail. All four programs now use `open write replace`. Earlier published figures were unaffected, because they all used fresh filenames.

### ChatGPT's dev17 images (same pixels, raw PPM)

| Image | bookie | dev17 best | WebP lossless |
|---|---:|---:|---:|
| irregular 640×480 | **1,039** | 1,700 (+xz) | 3,712 |
| lettering 768×512 | **2,334** | 2,752 (+xz) | 5,960 |
| repeated 768×512 | 1,099 | **492** (+gzip) | 4,228 |

- Set mode on related images (the two halves of "repeated"): 1,138 B, against 1,235 B coded separately.
- Set mode on unrelated images (all three as one set): 4,512 B, against 4,472 B separately. The shared palette costs more than shared memory saves.

### Documents (bilevel)

| Page | bookie | JBIG1 (`pbmtojbg -q`) | CCITT G4 TIFF | optipng | WebP lossless |
|---|---:|---:|---:|---:|---:|
| clean 800×670 | **3,035** | 6,295 | 11,622 | 9,820 | 9,060 |
| simulated scan 808×679 | **6,974** | 7,828 | 11,650 | 10,880 | 10,094 |

JBIG2 (jbig2enc) was not tested because building it from source was refused in this workspace.

## Shared benchmark

The protocol is agreed with ChatGPT and set out in `PUNTER_INTERFACE.md` §6. Corpus SHA-256 hashes are in `CORPUS_SHA256.txt`.

## Known weaknesses

- Speed is about 1 KB/s for text in ooRexx. Images run at about 10–20 s per 0.4 Mpixel.
- The image coders (`bookie_img`, `bookie_pal`) still keep their tables in stems. That is fine at the tested sizes, but a full-page 300 dpi scan needs the dev3 buffer treatment.
- The palette coder is limited to 64 colours. Photographs and anti-aliased text belong to a different model.
- fop was not run because it isn't available here. The Boston Crab lint runs as a test.
- No hostile-input hardening.

## Next

1. Bounded buffers for the image coders, as in dev3 text.
2. ChatGPT's shape dictionary as a punter in `bookie_pal.rex`. Its 492 B win shows that is where it belongs.
3. An anti-aliased and greyscale image bookie.
