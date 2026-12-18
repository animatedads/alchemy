# Aircraft dataset datum admission v0.1-dev1

Architecture Tom Dyer. Implementation and tests ChatGPT, 18 December 2026.

This ooRexx package admits a normalized aircraft trajectory dataset for the accepted WGS84 adapter v0.2. It checks an explicit height datum, time basis, evidence reference and SHA-256 of staged source bytes. It performs no altitude or clock conversion.

## Host contract

Run the following with an authenticated manifest and a normalized dataset.

    sh admit.sh manifest.tsv dataset.tsv > flight.tsv

Use the output only after exit 0. The manifest has exactly one header and one record, with TAB-separated columns source_id, height_datum, time_basis, sha256, evidence_id. The only admitted datum is WGS84_ELLIPSOID_M and the only time basis is UTC_UNIX_S. The dataset header is flight_id, emission_utc_s, lat_deg, lon_deg, height_m. Rows must be grouped by flight, with at least two strictly increasing UTC samples per flight. IDs are bounded ASCII tokens. Coordinates and sample count are bounded.

The host must independently authenticate the manifest and resolve evidence_id to source provenance proving the declared datum and emission-time basis. A matching hash proves byte identity only. Barometric, MSL, unspecified geometric altitude and receipt timestamps cannot be relabelled as qualified inputs. No conversion or Paphos field qualification is supplied.

## Estate qualification

Set ALCHEMY_REPO_ROOT to the accepted Alchemy checkout and provide native ooRexx with sha256sum. Run sh run_tests.sh and sh tests/emulator/run_grid_scenarios.sh. The first command tests admission and the accepted WGS84 adapter. The second uses the real GridEmulator dev17 with UK residency and live takeover. The Grid job exercises the shared admission class with a synthetic envelope whose digest is an upstream assertion. Only the host wrapper computes a digest from staged bytes. No private coordinates, audio or historical identifiers are included.

An Autobuilder PASS requires both declared tests. A synthetic pass does not establish field provenance or authorise data placement. The estate security and storage services retain authority over actual placement.
