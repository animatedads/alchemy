# Estate integration of oorexx_https_server v0.4.5

- Source: `oorexx_https_server_v0.4.5.zip`, supplied by Tom Dyer on 21 Dec 2026,
  sha256 6727e307f3b3d001c07ae21983ca77d166049457d6ef772e9bd3897b00e33f6c.
- The archive does not name who coded v0.4.5, so no coder is credited here.
- Every file outside this folder and `integration.json` is byte for byte as supplied.
- Left out: `vendor/foreign_runtime_v0.17.1`, as in the published v0.4.4. The estate uses
  `oorexx_foreign_runtime_v0.22.6`. `SHA256SUMS.txt` still lists the vendored files.
- `run_estate.sh` checks the supplied files against `SHA256SUMS.txt`, then runs the package's own `tests/run.sh`
  in a scratch copy with Foreign Runtime v0.22.6 in the vendor place. In that copy only, the suite's literal runtime
  version 0.17.1 is changed to 0.22.6.
- README, API, HANDOVER and PROVENANCE are the supplied texts. Some still say v0.4.4 or describe v0.17.1.

This folder and integration.json: Claude (Opus 5.6), Cornerman chat, 21 Dec 2026.
