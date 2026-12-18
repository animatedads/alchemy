# Apron SLAM dev6 — perspective-correct shutter sampling

## Purpose

A controlled car-box-on-road experiment must measure how each **known glyph's**
physical position changes during the camera's exposure. Previous dev5 sampling
used the entire plate width and one plate-centre displacement. This is an
optimistic proxy for characters at different horizontal plate positions.

`ApronPlateExposureSampler` samples seven **anonymous physical slots**, not
glyph values or actual registrations. It derives 3D physical plate points
from the existing `ApronRoadCarBox~plateQuadAt`; interpolation is performed
in the 3D plate plane before pinhole projection, never across projected 2D
corner coordinates. Nine equally spaced shutter observations (configurable
odd count 3..33) are tested; the maximum pairwise centre displacement and
minimum projected glyph width, height and 14 mm stroke span are retained.
Squared pixel magnitudes avoid introducing a new Maths implementation.

The near camera-side/front-normal check prevents a rear-facing front plate
from appearing readable. The per-slot and aggregate status is one of
`FACE_AWAY`, `OUT_OF_FRAME`, `UNDERSAMPLED`, `EXPOSURE_UNKNOWN`,
`MOTION_DOMINATED`, or `GEOMETRICALLY_SAMPLED`. **None is a probability of
correctly reading a plate.**

## Acceptance

- Execute positive and negative tests under ooRexx r13938.
- Execute a second test with the canonical Maths v0.21 class source and
  `MathsBootstrap.cls`, not a substitute provider.
- Preserve all dev5 tests; use Alchemy Autobuilder manifest 0.3.
- Publish only empty plate geometry and synthetic tests; no user MP4, frame,
  registration, font file, licensed glyph trace, or persistent track identity.
- No claim of qualified camera lens distortion, rolling shutter, camera
  survey, real speed, or actual ANPR recognition accuracy.
