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