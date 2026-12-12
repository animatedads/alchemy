# Door Audio Coupling v0.1-dev1 — ooRexx

**Owner lane:** `door-visual-audio-coupling`. A separate evidential sidecar to the existing **FD Door Micro Motion** visual-only package (never insert sound into FD visual event creation).

## Method

- Input 1: measurement CSV with original per-frame mark/scratch/plain dx,dy, timestamps and steady flags. The experimental `door_subpixel_motion_and_audio.csv` is accepted directly; no Python computation is performed by this package. Production adapters should prefer the FD event/sample schema and a separately authorised mark ROI.
- Input 2: audio-band RMS dB envelopes with *actual video-clock PTS*; derived using the existing FFmpeg audio decoder. Eleven spectral ranges between 40 and 6000 Hz are generated, decimated to 533/16000-second audio blocks. **No simulated zero-time timestamp.**
- `DoorCoupling.rex` computes three-frame smoothed magnitudes, fixed-lag Pearson correlation at 150 ms, beginning [100,116) and end [133,149) separately, plus same-door scratch/plain controls and a 96-member deterministic time-shift max-over-11-band null.
- Positive control `tests/selftest.rex` synthesises audio that drives motion precisely five video frames later and verifies recovery in both intervals.

## Run

```sh
rexx ExtractEnvelopes.rex /data/1000066648.mp4 /scratch/envelope.csv
rexx DoorCoupling.rex /private/door_subpixel_motion_and_audio.csv /scratch/envelope.csv /scratch/analysis.csv 0.15
rexx tests/selftest.rex .
```

`ExtractEnvelopes.rex` is the ooRexx orchestration of a **declared external FFmpeg provider**; it is not an estate decoder. For emulator execution, supply precomputed envelope CSV and motion CSV in the scenario and invoke `DoorCoupling.rex` without FFmpeg. Execution uses ooRexx 5.3.0 and the estate-provided `rxmath` library for square roots. No detached Python, no PyPI, no network, no mutable estate services. Inputs and logs are local private evidence, never GitHub fixtures. Input paths to FFmpeg are deliberately character-restricted to avoid shell metacharacters pending proper provider argv integration.

## Scientific limits / next increment

* The 30 fps visual stream cannot resolve 630–1000 Hz structural motion. Its measurable response is under 15 Hz; musical bands are **amplitude envelopes only**.
* The source stream audio starts at +0.252792 s video PTS. That is distinct from a hypothesised +0.150 s door reaction lag.
* `RMS_level` in dB from FFmpeg second-order filters is **not the previous Python Hilbert-envelope/Butterworth method**. They are not interchangeable measurements; a disagreement is method sensitivity, not a refutation of the original exploratory observation.
* Scratch/plain controls lie on the same door and cannot establish a stationary reference; use immovable-frame probes from FD before asserting displacement. No causal classification from mere timing.
* Surrogates test a predeclared fixed lag, two predeclared windows and the maximum over 11 bands. They do not adjust for human selection of windows and bands, codec artefacts, multiple visual features or lag fishing. The returned p-value is exploratory.
* Inputs with the original private music/video must never be pushed to a public repository; only source, tests with synthetic data, provenance notes and bounded aggregate results.

**Qualified locally:** Ubuntu ooRexx 5.3.0 r13938 (provided .deb extracted in sandbox); real footage 1471 steady frames, 11 bands; selftest. **Estate emulator run remains to be requested/confirmed separately; local execution is not host qualification.**
