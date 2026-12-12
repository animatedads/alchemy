# Source integrity and qualification gates

Draft PR #138, media-object-access lane. Delivered native ooRexx 5.3.0 r13196 executions for actual Sydney MPEG-TS indexing, native H.264 RGB frames, MP4 test-only bounded sample seeks, PNG RGBA split planes, JPEG, crop/resize, evolving subtraction and scale-aware dual-landmark registration. Prior logs are in package docs and Rasen Falcon component requests.

DO NOT CLAIM: fully qualified arbitrary H.264 exact random access, all MP4 edit-list/fragmented MP4 cases, surveyed camera reprojection or full 3D visual SLAM. The production MP4 adapter is pending full integrated execution.
## 10 December 2026 — unqualified compact MP4 sample-map increment

`MediaMp4SampleTable` on draft PR #138 now accepts `stz2` 4/8/16-bit
compressed sample size fields, keeps explicit `stsz` exclusive, marks all
samples as **container sync candidates** when `stss` is absent, and pins
both source identity and original size. New `test_mp4_stz2_implicit_sync.rex`
checks logical 1 GiB sparse source offsets, bounded compressed byte spans
and `M4SIDX|1` index reopen without rereading the source.

**These new tests and the complete canonical MP4-to-H264 path are not
natively qualified at this HEAD.** Authoring container lacked `rexx`.
Prior native PASS evidence is immutable evidence for older exact SHAs, not
this change. The authoritative Gopher sphere registration is still
unverified, and this Git file is source-only continuity.

## 12 December 2026 — Autobuilder and native dependency closure

CODEX-PC reported (REQ-00009933/09935) that the older MP4 suite stopped
with ooRexx Error 98.903 loading `moa_png`; subsequent JPEG-provider
compilation lacked `jpeglib.h`. This did **not** qualify real TP08 or
the canonical production MP4-to-H264 adapter. The PNG load was caused by
`Mp4File.cls` importing `MediaFileProbe.cls`, whose broad dispatcher
imports optional format-specific codec packages.

The production MP4 metadata module no longer imports `MediaFileProbe.cls`;
`MediaFile~openMp4` is cold-loadable with no PNG/JPEG/H264 provider, and
`MediaFile~open` generic dispatch continues to require the explicitly
loaded `MediaFileProbe.cls`. A new fresh-process
`test_mp4_cold_import.rex` and mandatory
`run_autobuild_core.sh` with eleven ooRexx metadata tests are committed.
The package now has `integration.json` schema 0.3 with
`publish.tree.source="."` and publish path
`packages/oorexx_media_object_access_v0.1-dev1`.

**Autobuilder intake (SOURCE_PRESENT, not PASS):**
submission id
`20261212T100800Z-CHATGPT-oorexx_media_object_access-v0.1-dev1-bc48e1`,
ready commit `e419db8e59726d872c2614f243334f302b6442f0`,
immutable package Git tree `074c6fdb15b5e33ed19b3cd1d39f8d80d2350e7f`.
This is the exact staged package; publication requires a durable
`autobuild/receipts/<submission_id>.json` PASS on main. No receipt was
available at submission check time. Do not infer `LOCAL_PASS` or
`FIELD_PASS` from branch creation.

A later draft-branch-only source file
`run_native_mp4_qualify.sh` builds **only** `moa_h264`,
`moa_raster`, `moa_raster_ops`, then runs
`test_mp4_production_h264.rex` on two required resident originals,
checking canonical mapper vs independent comparator. It is **not** part
of the immutable Autobuilder package tree above; further publication
requires a distinct intake/version after the first result.

Read-only Autobuilder and native evidence request: Rasen Falcon
REQ-00010567. Source-controlled sphere publication does not establish
Gopher runtime registration or real camera decode-seek qualification.
