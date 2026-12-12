# Estate emulator qualification contract (pending host receipt)

**Authority:** sidecar `door-visual-audio-coupling`, not FD evidence authority.
**Runtime:** ooRexx >=5.3.0 r13938; `rxmath` from installed ooRexx. No Python.
**Contract:** place package within one MI as immutable source. Stage only *synthetic* data in test workspace. Invoke `rexx tests/selftest.rex .`; expect PASS and zero exit status. Verify the timestamp sensitivity by rerunning with lag=0: the known 5-frame synthetic delay must correlate substantially less than at .166666667.
**Real footage:** private estate Storage reference only, UK locality and existing authorisation; do not copy original video/music/mark tracking CSV into GitHub or any public CI artefact.
**Optional provider gate:** with estate-supplied FFmpeg executable and an approved locally materialized video path, `rexx ExtractEnvelopes.rex video.mp4 envelope.csv`. Baseline `DoorCoupling.rex` accepts precomputed envelope CSV so the emulator does not need FFmpeg.
**Host receipt:** Must include interpreter revision, MI/site, lane/job id, git commit, exit code, deterministic fixture output and any network-source prohibition. *No host run has been recorded for dev1.*
