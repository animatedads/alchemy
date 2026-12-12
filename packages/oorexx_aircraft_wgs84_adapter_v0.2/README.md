# Aircraft WGS84 trajectory adapter v0.2 — estate-ready ooRexx

Architecture: Tom Dyer. Code, tests, documentation: ChatGPT GPT-6, 12 December 2026.

A native ooRexx WGS84 ellipsoidal-position adapter to the published Aircraft Acoustic Geolocation Doppler predictor v0.1-dev4. This release repairs the receiver/flight identifier admission defect independently exposed by CODEX-PC and exposes the SAME geometry class as an emulated estate job. **There is no ADS-B JSON ingestion, no assumed pressure-altitude conversion and no claim of a field acoustic match.**

## Command-line contract

```
rexx src/AdsbWgs84ToRelative.rex receivers.tsv flights.tsv 20 > receiver_relative.tsv
```

Receivers: `cell_id,lat_deg,lon_deg,h_ellipsoid_m`. Flights: `flight_id,emission_utc_s,lat_deg,lon_deg,h_ellipsoid_m`. Both are TAB-separated with exact header, distinct flight groups, monotonically increasing UTC per group and maximum adjacent flight gap supplied as the third argument in seconds. Output: `cell_id,flight_id,emission_utc_s,dx_m,dy_m,dz_m,vx_mps,vy_mps,vz_mps`. All height values MUST be justified WGS84 **ellipsoidal** metres, **not** barometric/pressure or MSL/geoid altitude. Cartesian output is ECEF metres with ECEF finite-difference velocity. Downstream `DopplerTrackPredictor.rex` supplies acoustic received-time projection and Doppler ratio.

ID grammar is `[A-Za-z0-9_.:-]{1,64}`. The adapter fails on embedded control bytes, whitespace/path injection, duplicate IDs, and case-only collisions. The adapter buffers results and emits no TSV prefix if admission fails. An exit status of zero is mandatory before consuming output.

## Tests

```
export ALCHEMY_REPO_ROOT=/path/to/accepted/alchemy
sh run_tests.sh
sh tests/emulator/run_grid_scenarios.sh
```

An actual ooRexx interpreter plus `rxmath` are mandatory. Local smoke test also accepts `OOREXX_ACOUSTIC_PACKAGE_ROOT=/path/to/compatible/accepted-predictor` for an isolated source-equivalent geometry-only workspace; **Autobuilder uses accepted dev4 through `ALCHEMY_REPO_ROOT`**.

`run_tests.sh` includes native geometric/CPA checks, Doppler integration, malformed input controls, 77 strict token checks, 68 binary control rejections + 2 case collisions, a replay/additive Grid job unit test and `.Package~new` class admission. A second mandatory Autobuilder test runs the **real** estate GridEmulator v0.1-dev17 for UK-RESIDENT transport/placement and killed-live takeover. No other Grid/RTO2/foreign-runtime implementation is vendored.

See [docs/EMULATOR_AND_ESTATES.md](docs/EMULATOR_AND_ESTATES.md) for the evidence boundary, dependencies, scenario details and qualification conditions.

Original flight samples and private receiver information remain outside the repository. Paphos sample-exact clock, height datum and original audio spectral observations are still outstanding field prerequisites.
