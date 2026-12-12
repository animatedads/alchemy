# Apron SLAM v0.1-dev5 — uncertainty envelope

## Purpose
`ApronSamplingEnvelope.cls` assesses **all** plausible camera/road/car models, not just the single best-looking plate projection. Its inputs are the existing `ApronCalibrationResult`, named physical hypotheses, transient calibration track and an optional explicit shutter duration. It calls the existing `ApronPlateSamplingGate` for numerical geometry. It never accepts pixels, plates, registration strings, vehicle identity or private video.

A fit-score difference of `costDelta` and a hard residual `maxCost` select candidate physical models. These are sensitivity limits, **not likelihood ratios or probabilities**. Every included candidate contributes to the minimum projected glyph/stroke width and maximum projected exposure displacement.

## Conservative result states
- `GEOMETRY_REJECTED`: insufficient/high-residual fit or no fit scores.
- `NO_PLAUSIBLE_MODEL`: no physical hypothesis survives the hard cutoff.
- `OUT_OF_FRAME_POSSIBLE`: at least one plausible complete plate lies partly outside the sensor.
- `UNDERSAMPLED_POSSIBLE`: at least one plausible model falls below glyph/stroke sampling limits.
- `EXPOSURE_UNKNOWN`: no measured or expressly supplied shutter time.
- `MOTION_DOMINATED_POSSIBLE`: at least one plausible model's motion exceeds glyph width.
- `CALIBRATION_UNQUALIFIED`: geometry could be sampled, but a consistent fit and distinct surveyed road stations are absent.
- `GEOMETRY_SAMPLED_ONLY`: all examined models pass these *geometry-only* gates and a minimal surveyed baseline exists. This is **not** an OCR probability or an independently verified camera calibration.

Two independent surveyed road stations at least 2 m apart are a *necessary, not sufficient*, constraint on scale. A single road cross-section or visually estimated edge is not a road survey.

## Qualification and limitations
Synthetic positive and negative ooRexx tests are included in `tests/run.sh`. New dev5 native execution remains **NOT_RUN** pending a usable ooRexx interpreter. Five Python static source-shape checks and six Gopher pack checks passed locally on 10 December 2026. The older 147 native checks were executed for dev4, and must not be represented as dev5 runtime qualification.

Real sensor calibration, lens distortion, shutter/rolling-shutter metadata, H.264 exact frame access, accepted MathsBootstrap linkage and real plate-recognition recall remain unqualified. No footage, font or plate data may enter the committed sources or test fixtures.
