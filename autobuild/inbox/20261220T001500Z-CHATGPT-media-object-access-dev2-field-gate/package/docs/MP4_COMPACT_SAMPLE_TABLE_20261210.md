# MP4 compact-size and implicit-sync support — 10 December 2026

## Source increment

The same ooRexx `MediaMp4SampleTable` is extended, not bypassed by a second parser.

- `stz2` CompactSampleSizeBox, versions supported: full-box version 0.
- `field_size=4`: first sample in the HIGH nibble, second in the low nibble; odd last nibble padding ignored.
- `field_size=8`: one unsigned byte per compressed sample size.
- `field_size=16`: two unsigned big-endian bytes per compressed sample size.
- Each sample size must be positive. The table must contain exactly one of `stsz` or `stz2`; contradictory or absent tables reject. Other width/version/truncation reject.
- Existing `stsc`, `stco/co64`, integer `stts/ctts`, source-size bounds, movie `elst` mapping and persisted `M4SIDX|1` sample snapshot are reused unchanged.

**Sync-table rule:** under ISO BMFF, if `stss` is not present, every sample is treated as a sync *candidate*. These candidate flags are preserved across snapshot export/reopen, but are **not proof** of an independently decodable H.264/HEVC sample or an open-GOP random access point.

**Source mutation guard:** `MediaMp4SampleTable` now pins both the byte source's identity and its original size. Build completion, sample access, time lookup, range planning and index export reject changes in either value. As before, a path-plus-size identity alone does not give a distributed immutable version: Storage Fabric must bind its authoritative generation and content identity.

## Synthetic test

`tests/test_mp4_stz2_implicit_sync.rex`, added to `run_tests.sh`, exercises three 5-sample compact tables over a *logical* 1 GiB sparse byte source, with sample sizes 3,7,10,15,2, compressed offsets beginning at 1,000,000,200, and a 90,000 Hz timebase.

| field_size | encoded sample sizes (hex) | expected fifth sample size |
|---|---|---|
| 4-bit | `37 AF 20` | 2 |
| 8-bit | `03 07 0A 0F 02` | 2 |
| 16-bit | `0003 0007 000A 000F 0002` | 2 |

For every width, the test validates VBR byte offsets, implicit sync candidates, timestamp-to-sample plan, bounded compressed sample ranges, and source-bound index text roundtrip with **zero source reads during index reopen**. The parser is not allowed to read any `mdat` bytes.

## Qualification boundary and next gate

**Source committed; the new integrated `stz2` test has not yet run against the GitHub feature-branch source.** The Debian 13 container initially had no installed `rexx`, but both uploaded ooRexx .deb packages were recovered from the Library and extracted in an isolated, non-system test directory.

- ooRexx **r13196**: original dev1 `test_seek_index.rex` PASS and `test_sparse_mp4.rex` PASS (32 bytes for sparse 1 GiB tail metadata); both rc=0.
- ooRexx **r13938**: the same original dev1 tests PASS, rc=0.
- ooRexx **r13938**: a separate *standalone arithmetic smoke* of the new `stz2` packed 4/8/16-bit extraction rules PASS. This was not the current package's `MediaMp4SampleTable` implementation.
- The legacy dev1 ZIP required moving test `::requires` clauses to trailing valid positions in the isolated test **copy**; the branch had received those test corrections earlier.

These results verify the available native runtimes, old sparse/index baseline and compact-width arithmetic **only**. The full new branch, `test_mp4_stz2_implicit_sync.rex`, source-fenced snapshot and canonical MP4/H.264 production adapter remain awaiting exact-HEAD end-to-end native execution.

On the resident target, run `rexx tests/test_mp4_stz2_implicit_sync.rex` and then `sh run_tests.sh`, recording exact HEAD, RC, stdout, allocations and actual compressed-source reads. Then exercise two real H.264 MP4 originals through `test_mp4_production_h264.rex`; do not substitute the test-only independent mapper for production. For release, check unsupported malformed `stz2` fields, fragmented MP4, codec dependency/preroll, source mutation and Storage Fabric identity fencing separately.

Authority remains with ooRexx Media Object Access and Storage Fabric. No private recordings, pixels, or source hashes are placed in the repository.
