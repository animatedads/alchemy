# ooRexx Aircraft WGS84 Trajectory Adapter v0.1

Architecture: Tom Dyer. Implementation and testing: ChatGPT GPT-6 (2026-12-07).

Purpose: bridge *already extracted*, externally source-qualified WGS84 ADS-B trajectory samples to the receiver-relative 9-column TSV consumed by the accepted `oorexx_aircraft_acoustic_geolocation_v0.1-dev4` predictor. This package does not claim to ingest raw readsb JSON, identify flights, locate a private receiver, or verify real audio. Use a registered Alchemy database provider to supply the input view; do not hard-code user location, original recording files, flight-list identities or database connection strings here.

Input heights are WGS84 **ellipsoidal metres**, not ADS-B barometric altitude or pressure altitude and not EGM geoid heights. It is a hard boundary: obtain a qualified conversion or abstain. Input UTC must be source-bound. Flight rows are grouped by flight and ordered by emission UTC; duplicate UTC, unbounded gaps, out-of-range geographic coordinates, and repeated disjoint flight IDs are rejected. Split a discontinuous trace upstream with a new segment identity. Numeric degrees are projected into ECEF metres; velocities come from finite differences in ECEF, which are estimates with no calibrated uncertainty. No flight extrapolation is performed. No private coordinates appear in tests.

Run:

```sh
rexx src/AdsbWgs84ToRelative.rex receivers.tsv flights.tsv 20 > receiver_relative.tsv
```

Run `sh run_tests.sh` with authentic ooRexx and `ALCHEMY_REPO_ROOT` pointing to Alchemy main; tests use the existing v0.1-dev4 predictor without modifying it. `OOREXX_ACOUSTIC_PACKAGE_ROOT` permits an explicitly supplied compatible local predictor for isolated testing. The local synthetic 2-flight, 2-receiver test has 16 output positions and tests CPA crossing, Doppler approach/recede, and negative duplicates/gaps/geography. Results are LOCAL_PASS until Autobuilder produces a PASS receipt. A successful test is not a field match.

Integrations: the Adapter owns WGS84 coordinate transformation only; Physics World owns atmosphere and advanced physics; Layered Audio/SPASH own original sample-clock and ridge evidence, SLAM owns alternative receiver hypotheses, Storage Fabric enforces data zoning and provenance. Do not transfer private original media, receiver coordinates or track inventories into shared Git artifacts. If trajectory data carries residency restrictions, enforce at storage/compute placement and leave only aggregate test results in cross-node messages.