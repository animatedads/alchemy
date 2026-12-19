# Glenburn daylight Moon: photo-observed pixel evidence -> conditional camera attitude

## Provenance and scope

Observation from a user-supplied, reencoded JPEG 1152x1536 (the original phone image is reported by Gallery to be 3000x4000). The same scene appears in a Samsung Gallery screenshot recorded as 21 Nov 2026 15:44:59 GMT, with a **nominal** 26 mm equivalent focal length. Exact original EXIF is unavailable. The public PA2 8EL area-centre 55.822975N, 4.431436W is a **location input to the ephemeris**, not an independently estimated GPS coordinate. No original image bytes, address, or personally identifying metadata are committed to Git.

An explicit 45x45-pixel region of the reencoded photo (x520..564, y460..504) contains the Moon. Under a deliberately conservative blue-sky warm-core rule (R>=224, G>=218, R-B>=14, G-B>=10), an independent native libjpeg check detects **48 warm pixels** with intensity-weighted centroid **(541.800931, 480.130384)** in 1152x1536 image coordinates, 0-based. This is the saturated/warm illuminated **core**, not a calibrated limb or centre of mass; a nominal 3px core/limb uncertainty is carried separately. Its match to the phone Gallery's distinct display proves neither EXIF provenance nor equal optical crop.

Independent Moon prediction for 2026-11-21T15:44:59Z at the assumed postcode centroid: azimuth **88.8206708° true**, geometric elevation **+11.9130042°**. The earlier r13196 ooRexx ephemeris check gave Moon az **88.848276°**, elevation **+11.8992156°** (Schlyter simplification). Both are predictions, not pixel observations. Real optical centroid and predicted sky direction are separate inputs to the attitude solve.

## Model

A pinhole camera with full-frame equivalent diagonal 43.2666153 mm and nominal 26 mm eq. For scaled 1152x1536, focal length f=sqrt(w*w+h*h)*26/43.2666153 = **1153.7764 px**. Principal point assumed (576,768). Aspect, optical crop, distortion and camera roll are not calibrated.

Define sx=(x-cx)/f; sy=(cy-y)/f; roll rho rotates the screen-right basis toward the screen-up basis; a=sx cos(rho)-sy sin(rho); b=sx sin(rho)+sy cos(rho). For measured celestial azimuth A, altitude h, solve pitch E = asin(sin(h)*sqrt(1+a²+b²)/sqrt(1+b²)) - atan(b), then yaw = A - atan2(a, cos(E)-b*sin(E)). All angles in degrees in the ooRexx API.

At assumed roll rho=0, the native independent reference implementation produces:
- camera yaw **90.504277° true**, optical axis pitch **-2.091388°**, focal **1153.7764 px**.
- This is a **conditional attitude** at a **supplied approximate position**. It cannot determine camera GPS or the true roll. The Moon (one point) provides two angular constraints; camera orientation has three unknown degrees of freedom.

A 729-corner deterministic sensitivity sample, NOT a continuous guaranteed bound or a statistical confidence interval, uses roll -10/0/+10 degrees; nominal equivalent focal length 26mm ±10%; principal point each coordinate shifted -2/0/+2% of frame dimension; ROI centroid each axis ±3px. Outcome:
- sampled true bearing **86.244562°–95.027070°**;
- sampled optical-axis elevation **-5.574812°–+1.250895°**.

The intrinsic full-frame equivalent is a nominal phone description, not calibrated per-sensor focal data. Lens distortion and frame rescaling can exceed those assumptions. A gravity/IMU roll sample and original camera JPEG with numerical EXIF would make this significantly stronger. A known building face or surveyed surface normal may provide an independent yaw/pitch check; absence of these must not be concealed by a one-body algebraic roundtrip.

## Implementation, qualification, and safety

- `src/MoonsaultSingleBodyCameraPose.cls`: ooRexx class owns pinhole inversion, forward direction, and bounded roll/lens/principal-point sensitivity; returns `CONDITIONAL_ATTITUDE_NOT_LOCATION` and `ONE_NM_CERTIFIED=.false`.
- `src/MoonsaultMoonDiskCentroid.cls`: accepts the shared Media Object Access frame (`width`, `height`, `pixelAt`), runs bounded explicit warm-core ROI photometry; never labels arbitrary peaks automatically as Moon.
- `tests/test_single_body_pose.rex` and `tests/test_moon_disk_centroid.rex`: synthetic ooRexx regressions; `tests/test_glenburn_real_jpeg.rex` opt-in private JPEG test using MediaJPEG and MediaLocalByteSource, which are in-process native-code providers, not Python/image subprocesses.
- `tests/reference_jpeg_oracle.cpp` is **only an independently executed native C++/libjpeg oracle**, not a production pathway or proof ooRexx tests ran. In this sandbox there is no ooRexx interpreter installed. Source and test harness are published; native ooRexx execution receipt remains OPEN until a compatible estate runner executes it.
- The native oracle passed on the actual reencoded JPEG: 48 pixels, centroid (541.800931,480.130384), yaw90.504277°, pitch-2.091388°; 729 sensitivity samples, with the ranges above. It neither reads user GPS nor produces it.
- No geographic fix, phone IMU measurement, physical 3D sightline or SLAM450 surveyed 5m proof is claimed. Moonsault owns prediction and geometric hypotheses; visual evidence authority/quality gate remains with the observation/SLAM component.