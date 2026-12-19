# UTC qualification dev12

Architecture: Tom Dyer
Coding and update: ChatGPT
Date: 2026-12-18

PR 131 head 73fa6089b8ffe28564a1c1d3461f1b24d3f575ee was tested on
native ooRexx 5.3.0 r13938 with matching rxmath.

The Unix/ISO equivalence regression initially failed with Error 97.1.
A trailing Rexx continuation consumed the comma between array arguments,
producing an invalid directory key. The test now preserves the separator.
All seven timestamp pairs pass for both bodies.

The UTC validation regression rejects eight malformed or unsupported inputs
and accepts four valid boundary or leap-day inputs.

The single-body pose, Moon ROI synthetic, Glenburn prediction and
six-case ephemeris regressions also passed on r13938. The private JPEG
was not run. These results qualify the tested source contracts only.
Physical camera calibration, GPS position and 1 NM certification remain
unqualified.

Run with the package src directory on REXX_PATH and matching rxmath on
the native library path.

    rexx tests/test_unix_slam450.rex
    rexx tests/test_utc_rejection.rex
    rexx tests/test_single_body_pose.rex
    rexx tests/test_moon_disk_centroid.rex
    rexx tests/test_glenburn_daylight_moon_20261121.rex
    rexx tests/test_ephemeris.rex

Self-score: 9/10 for source-contract qualification on r13938.
Physical camera and deployed estate qualification remain open.
