# Aircraft Acoustic Geolocation Gopher Sphere v0.3

Architecture: Tom Dyer. Sphere update and native sample-adapter implementation: ChatGPT GPT-6, 2026-12-07.

Extends v0.2 without changing its accepted historical/clock/qualification articles. Adds `aircraft-acoustic.wgs84-adapter` for WGS84 ellipsoidal height and ECEF velocity projection, strict source gap admission, the nine-column receiver-relative contract, finite-difference uncertainties, private location/data zoning, and the accepted dev4 Doppler predictor. No raw Paphos tracks, original recording media or exact personal location is stored.

Canonical external source: `packages/oorexx_aircraft_acoustic_geolocation_v0.1-dev4` (accepted). Candidate companion: `packages/oorexx_aircraft_wgs84_adapter_v0.1` (requires independent Autobuilder qualification). Source data selection goes via Alchemy SQLite/RexxSQL, not ad hoc SQLCOMMAND. Fixed flight IDs in ridge observations are hypotheses and must be confirmed independently. The 2023-10-10 sparse historical index remains a prior host-side handoff, not a new field trial.

The original v0.2 articles and test script are preserved byte-identically via immutable Git blob copies, with updated entrypoint and profile metadata. Run `sh tests/check_sphere_json.sh` for the complete published tree; a successfully opened Rasen Falcon sphere article is the discoverability check after publication.