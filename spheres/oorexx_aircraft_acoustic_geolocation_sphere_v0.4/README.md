# Aircraft Acoustic Geolocation sphere v0.4

Architecture: Tom Dyer. ooRexx v0.2 adapter, estate emulator job, security repair and documentation by ChatGPT GPT-6 (2026-12-12).

This version adds two actively maintained articles to the original acoustic-geolocation sphere: `aircraft-acoustic.wgs84-adapter` documents the post-CODEX-PC security repair; `aircraft-acoustic.emulator-qualification` documents the exact GridEmulator dev17 scenario/ABI and acceptance gates. The preceding start, index, ridge-fit and qualification articles are byte-identically reused from accepted sphere v0.3.

The source package is `packages/oorexx_aircraft_wgs84_adapter_v0.2`, immutable and separate from accepted `packages/oorexx_aircraft_acoustic_geolocation_v0.1-dev4`. Both WGS84 heights are ellipsoid metres; source ADS-B barometric heights and original FC/FD media PTS remain unqualified. No apartment location or historical aircraft identifiers are included in this sphere. GRID FIELD_PASS is *not* claimed by merely writing scenario files: the acceptance boundary is the Autobuilder receipt for BOTH declared tests, followed by a live Gopher sphere.open check.

See the package `docs/EMULATOR_AND_ESTATES.md` for the exact commands and privacy/zone constraints. The Grid emulator owns placement, lawful zone enforcement, replay and fencing; this package owns WGS84 geometry and strict admission only.
