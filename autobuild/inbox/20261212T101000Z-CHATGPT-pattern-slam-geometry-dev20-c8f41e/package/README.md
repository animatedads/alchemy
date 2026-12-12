# Pattern SLAM geometry v0.1-dev20

Architecture: Tom Dyer. Implementation: ChatGPT. Native ooRexx (local r13938). PGC2 adds reusable colourless 8x8 coverage maps and analytic edge/gradient references; PGS2 grouping code and its qualification are carried forward unchanged from dev19.

## PGC2 raw RGB groups

    rexx coverage.rex encode output.pgc2 WIDTH HEIGHT Q first.rgb second.rgb
    rexx coverage.rex decode output.pgc2 output-

Each input is packed RGB, exactly 3*width*height bytes, same dimensions; up to 16 frames, up to 2 million pixels per frame. Output files are output-1.rgb, output-2.rgb, etc. Paths cannot contain spaces. Q is a maximum absolute error per channel in 0..63, not a quality percentage. Q=0 is exact. Local error budget is Q/4 (integer division) for maximum channel range >=80, Q/2 for >=30, else Q. Prior-frame reuse is evaluated against the original input tile and the already reconstructed previous tile, preventing cumulative error. Odd dimensions are edge-padded internally and cropped during output.

PGC2 encodes flat colours, previous-frame tiles, whole-tile aliases, bounded quantised raw tiles, 4-bit/8-bit colourless coverage maps and their aliases, and 246 numbered analytic ramp/edge configurations (some generate identical maps). Endpoints are independently encoded RGB. A canonical orientation allows reuse under colour inversion. A candidate's reconstructed pixels are checked against the local budget before selection. Record costs are greedy; xz-wrapped size is not optimised and no general non-regression guarantee is claimed. The format is experimental and not a hardened hostile-input service. There is no continuous path fitting, general rotations or scale-independent shape matching yet. No Bookie code is incorporated.

## Local benchmark, 12 December 2026

Full container sizes, external xz -9 (not native entropy coding). All xz streams recover the exact PGC2 stream. The encoder and decoder are native; external Python/Pillow/NumPy only prepare test inputs and independently measure reconstructed RGB. Letter group: dev17 synthetic anti-aliased lettering and its exact colour inversion, two 768x512 frames. Screen group: the earlier two user screenshots, 709x1536 each; no user image is distributed. Lossless input means decoded source RGB, not original compressed file bytes.

| Group | Q | Raw PGC2 bytes | xz bytes | Max channel error | PSNR dB |
|---|---:|---:|---:|---:|---:|
| Letter | 0 | 638631 | 57800 | 0 | inf |
| Letter | 6 | 179422 | 28376 | 6 | 68.93 |
| Letter | 12 | 173598 | 28460 | 12 | 63.56 |
| Letter | 24 | 137542 | 26332 | 24 | 52.28 |
| Screen | 0 | 1190511 | 379548 | 0 | inf |
| Screen | 6 | 688079 | 273496 | 6 | 46.79 |
| Screen | 12 | 587939 | 226996 | 12 | 42.71 |
| Screen | 24 | 475284 | 180520 | 24 | 34.94 |

Zero local budget violations across all eight trials. Independent lossless WebP: letter 37892 B, screen 305124 B. Both lossless PGC2 results are larger than lossless WebP. Lossy sizes must not be described as beating lossless WebP at equal quality. At Q6 the synthetic letter group uses 1809 shared sampled coverage definitions; frame 2 references 1922 sampled masks and 25 analytic curves, introducing no new masks. Q12 is larger than Q6 after xz; do not claim monotonic size. These are synthetic related graphics and two screenshots, not a representative natural-image benchmark.

## Qualification and estate

    sh run_tests.sh

The runner uses a temporary directory and requires ooRexx. Tests: PGS2 exact byte-for-byte stream reconstruction and 61 malformed-stream rejections; PGC2 independent odd-size RGB fixtures, exact and bounded reconstruction, palette inversion, previous-frame reuse, analytic ramp witness, 81 local error checks and 23 malformed-stream rejections. Local PASS before submission. No grid emulator is needed: the code has no MU/MI, queue, storage or network dependency. No estate acceptance is claimed before a PASS receipt. PGS2 still requires the dev17 raster encoder/decoder for PGC1 images; those are not part of this submission. The standalone PGC2 works directly on raw RGB.
