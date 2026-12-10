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
