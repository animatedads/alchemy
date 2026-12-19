## 2026-12-19 — UTC source qualification dev13

Architecture Tom Dyer. Coding and update ChatGPT.

The dev12 Unix regression repair and UTC boundary tests passed on native
ooRexx 5.3.0 r13938. The six-test source witness is submitted in
`autobuild/inbox/20261219T094500Z-CHATGPT-moonsault-utc-dev13/package`.
Its manifest and runner passed locally. ALCHEMYTEST order REQ-00012913
requests independent execution. Estate acceptance remains pending.

The prior r13762 pose failure and its repair remain part of the history.
No private JPEG was used in this run. No physical calibration, GPS fix,
1 NM certification, live SLAM integration or database import is claimed.

## 2026-12-10 — dev11 RESULT variable repair and north-bearing wrap

CODEX-PC test-only execution REQ-00008639 (ooRexx r13762, pinned PR131 head `70102a08`) confirmed **2 PASS/1 FAIL**: Moon disk centroid PASS, ephemeris PASS, and single-body pose FAIL at `MoonsaultSingleBodyCameraPose.cls:64` with Error 97.1, because `RESULT` is an ooRexx special return variable cleared by the first unassigned collection message. The original dev10 pose class was NOT ooRexx-qualified.

Dev11 repairs the two output-object variables to `poseOut` and `sweepOut`, preserves `moonSensitivity` public input signature, introduces generic `directionSensitivity(bodyAz,bodyAlt,...)` and correctly unwraps sensitivity offsets **relative to the nominal true heading**. The new 0/360 boundary regression has a separate compiled C++ numerical oracle: 729 sampled 0.3°-reference headings give 356.036°..4.564° across north, PASS. Existing independent libjpeg check of original compressed shared image remains PASS: 48 warm-core pixels, (541.800931,480.130384), conditional 90.504277° true bearing at zero roll. **Neither C++ check qualifies ooRexx implementation.**

New source and test on PR #131; prior native failure and exact commands documented in `packages/oorexx_moonsault_v0.1/docs/RESULT_SPECIAL_VARIABLE_REPAIR_DEV11.md`. The new ooRexx runtime retest is **OPEN**, requested TEST-ONLY as Rasen Falcon REQ-00009699 at pinned dev11 branch HEAD. Never claim GNSS-derived location, 1 NM accuracy, 5 m SLAM450 evidence, original camera EXIF or completed ooRexx qualification from this patch. No private image bytes or exact user address committed.

## 2026-12-07 — Glenburn daylight Moon single-body attitude (dev10)

**Direct code, not future work:** `packages/oorexx_moonsault_v0.1/src/MoonsaultSingleBodyCameraPose.cls` and `MoonsaultMoonDiskCentroid.cls`, synthetic regressions, optional private JPEG verification via the shared Media Object Access native JPEG frame API, and explicit finite uncertainty sampling are committed to draft Moonsault PR #131. A real user-supplied **reencoded** 1152×1536 JPEG supplied the photometric warm-disk pixel centre (541.800931,480.130384) at 0-based image coordinates. An independently compiled C++/libjpeg verification reported 48 warm pixels and reproduced this centre, and nominal conditional camera optical axis **90.504277° true / -2.091388° pitch** using the public Glenburn area-centre Moon prediction for 2026-11-21 15:44:59 GMT and **assumed** 26mm-equivalent focal / zero roll.

**Critical authority boundary:** The screenshot's Gallery location tag is not a GPS solution recovered from the pixels. One Moon gives two angular constraints; camera roll remains unconstrained without IMU/geometry. Deterministic 729-point roll/lens/principal-point/centroid sensitivity sampling spans 86.244562°–95.027070° true and -5.574812°–+1.250895° pitch, but is **not** a guaranteed continuous uncertainty interval nor statistical accuracy. Source returns `CONDITIONAL_ATTITUDE_NOT_LOCATION`; `ONE_NM_CERTIFIED=false`, `GPS_POSITION_INFERRED=false`. No surveyed 5m result.

**Execution receipt:** native C++ reference PASS (2026-12-07); **ooRexx runtime execution OPEN** because this ChatGPT sandbox has no `rexx`. The executable ooRexx regressions were submitted as a **test-only** request for an estate node; do not upgrade qualification until its stdout/runtime/ref are recorded. `docs/GLENBURN_SINGLE_BODY_ATTITUDE_20261207.md` is the authority for detailed formula, provenance, and unknowns. No user images or exact residential address in Git.

# Moonsault Navigation — Gopher Sphere v0.1 (source continuity)

## Identity and authority

Canonical programme: Alchemy. Component lane: `moonsault` (Rasen Falcon). Source: `packages/oorexx_moonsault_v0.1` on GitHub `animatedads/alchemy`; draft PR #131. This sphere is a **retrieval/continuity document**, not a second executable implementation.

Moonsault owns celestial catalogues, predicted Sun/Moon/star geometry, evidence qualification and experimental sky-based camera calibration. Its numerical predictions are **not direct camera observations**. SLAM450 retains authoritative camera observations, flight control and navigation decisions. Media Object Access owns pixels, decoded frames and large-file seek semantics. Location Service owns versioned Place/building/jurisdiction objects and coordinate-reference resolution.

## Current measured baseline (2026-11-11)

The 10-Nov Sydney camera sample has 9 Yale-matched star tracks, each with six native MP4/H.264 observations. The baseline 9-star plate fits at 0.56850 px RMS and yields a provisional true azimuth 208.01903° and altitude +0.92962°. A three-landmark camera-position model places the observation near Kirribilli at latitude -33.848212 / longitude 151.215134. These are **model estimates**; no surveyed camera pin or 5 m location qualification has been proven.

The new `MoonsaultRecoveryEnvelope.cls` reports finite-grid angular-error feasibility for the ±1 NM dead-reckoning reacquisition objective. Its radius is conditional on input allowances, not independently measured accuracy. The 54-sample landmark perturbation stress test is explicitly not a confidence interval. Native ooRexx r13196 tests are recorded in `qualification/RECOVERY_INTEGRITY.md` and package documentation.

## Hard gates

- Separate predicted ephemeris from measured sky observations and rejected cloud/aircraft false positives.
- Preserve source-image timestamps vs MP4 replay/slider timestamps.
- No invented star identity or heading when plate fit/held-out evidence is inadequate.
- Approximate skyline/pylon point picks are not survey-grade 3D tie points.
- No independent ±1NM GPS-ground-truth verification has been supplied.
- Source files, reference astronomical catalogue and numeric test evidence may enter Git; user webcam pixels do **not**.
- 5 m SLAM450 visual performance does not automatically transfer to this fixed camera.

## Discovery / deployment status

This folder is an **authored GitHub sphere artifact**. Rasen Falcon `sphere_check` returned `UNKNOWN_SPHERE` for the previous Moonsault package identifier on 11 Nov 2026. Source commit, lane artifact link and active runtime registry publication are different steps; do not claim the runtime sphere resolves until independently checked.