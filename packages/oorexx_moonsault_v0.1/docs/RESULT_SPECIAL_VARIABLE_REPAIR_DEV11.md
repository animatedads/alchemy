# Moonsault Glenburn dev11 — exact ooRexx RESULT collision repair and north-wrap sample

## Actual estate execution receipt (not a guess)

Rasen Falcon REQ-00008639 replies to test-only REQ-00008411: source PR #131 at commit `70102a0805a0297814dfe2fd46b79a27d8810613`, Linux x86-64, ooRexx 5.3.0 r13762, rxmath. `test_moon_disk_centroid.rex` PASS, `test_glenburn_daylight_moon_20261121.rex` PASS. `test_single_body_pose.rex` FAIL (159) at `MoonsaultSingleBodyCameraPose.cls` line 64: `Error 97.1: Object "RESULT" does not understand message "[]="`. Original pose call failed before the ambiguity and numeric loop were reached.

`RESULT` is an ooRexx special variable populated/dropped by unassigned messages; it must not be used as an ordinary holder for a mutable result directory. The first `result['BEARING_TRUE']=...` changed it; the following assignment encountered the uninitialised special string. This patch renames the method's output to `poseOut` and the finite sensitivity sample directory to `sweepOut`.

## Additional numerical bug prevented

The older sampling treated every azimuth above 180° as negative, only appropriate for east-looking cameras whose nominal heading remains safely away from ±180°. The dev11 class unwraps every candidate azimuth relative to its *nominal* camera azimuth using the signed shortest angular difference. The returned low/high heading can cross 0° true and now comes with `BEARING_WRAPS_NORTH`, `LOW_BEARING_OFFSET_DEG`, `HIGH_BEARING_OFFSET_DEG` and `NOMINAL_BEARING_TRUE`; no silently sorted 356° / 4° interval. Exposes `directionSensitivity(bodyAz, bodyAlt, ...)` as reusable pure geometry. `moonSensitivity` retains its original call signature and delegates to it, preserving historical keys.

## Independent native reference checks executed here

```
g++ -std=c++17 -O2 -Wall -Wextra tests/reference_north_wrap.cpp -o /tmp/reference_north_wrap
/tmp/reference_north_wrap
# north-wrap samples=729 nominal=0.3 offsets=-4.26444,4.26444 headings=356.036,4.56444
# INDEPENDENT NORTH WRAP REFERENCE PASS (NOT ooRexx execution)

g++ -std=c++17 -O2 tests/reference_jpeg_oracle.cpp -ljpeg -o /tmp/reference_jpeg_oracle
/tmp/reference_jpeg_oracle PRIVATE_SHARED_JPEG
# 48 warm pixels, centroid=(541.800931,480.130384), nominal yaw 90.504277°, pitch=-2.091388°
# C++ IMAGE/NUMERIC REFERENCE PASS (NOT an ooRexx execution)
```

The `PRIVATE_SHARED_JPEG` is the user's previous resized photograph and is **not** included in source control or release. The user-reported Samsung Gallery timestamp and location association are externally supplied evidence; the compressed shared JPEG contains no numerical GPS EXIF. No single-body optical solution is an independently measured geographic position. `ONE_NM_CERTIFIED=false` and `GPS_POSITION_INFERRED=false` remain invariant. Numerical results depend on nominal 26mm-equivalent pinhole assumptions, unknown roll and image crop.

## Mandatory estate requalification

No ooRexx interpreter is installed in the current sandbox and outbound binary downloads are blocked. The new ooRexx code has NOT been executed in this turn. Run these tests at the new PR commit on the existing estate node with ooRexx 5.3.x and rxmath:

```
cd packages/oorexx_moonsault_v0.1
export REXX_PATH="$PWD/src"
rexx tests/test_single_body_pose.rex
rexx tests/test_moon_disk_centroid.rex
rexx tests/test_glenburn_daylight_moon_20261121.rex
```

All three need exact stdout, exit code and SHA before qualification. The last two PASSED on the older exact commit; those results cannot substitute for testing this new commit.

Open gates: valid camera roll from gravity/IMU or independently measured structural verticals; original unaltered full-resolution photo to calibrate focal/crop and numerical GPS; multiple independent celestial/body/landmark measurements for a position fix; external 1 NM and 5m accuracy validation.