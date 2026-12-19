# Moonsault UTC qualification dev13

Architecture Tom Dyer. Coding and report ChatGPT.

This source-only qualification package contains the Moonsault ephemeris,
conditional single-body pose and lunar ROI implementations with their
regressions. It carries the dev12 UTC regression repair and rejection tests.
The package uses native ooRexx and its matching rxmath library.

Run `bash run.sh` with ooRexx available, or supply the absolute path of the
approved r13938 Ubuntu deb as the sole argument. The latter extracts the
runtime to a temporary directory. The runner checks the source manifest
before execution. Run on the estate Linux x86-64 host compatible with the deb.

No private imagery is included. This does not qualify camera calibration,
GPS location, live SLAM integration or the NoSQLServer catalogue import.
The test package is a source snapshot for qualification and requires review
against the accepted package when promoted.
