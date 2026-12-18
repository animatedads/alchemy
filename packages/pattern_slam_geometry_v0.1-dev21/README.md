# Pattern SLAM geometry v0.1-dev21

Architecture Tom Dyer. Implementation ChatGPT. Native ooRexx.

PGC3 extends the PGC2 colourless coverage codec with references to the
reconstructed tile immediately left or above. Each reference costs one byte.
The encoder checks the original tile against the referenced reconstruction
using the same local error budget as PGC2. References cannot cross frame
boundaries. The decoder still accepts PGC2 and rejects spatial opcodes in it.
Analytic masks are cached by ID during encoding and decoding.

## Usage

    rexx coverage.rex encode output.pgc3 WIDTH HEIGHT Q first.rgb second.rgb
    rexx coverage.rex decode output.pgc3 output-
    sh run_tests.sh

Inputs are packed RGB, same dimensions, up to 16 frames and 2 million pixels
per frame. Paths cannot contain spaces. Q is a maximum per-channel error
from 0 to 63. High-contrast tiles use Q/4, medium-contrast tiles Q/2,
and other tiles Q. Q=0 is exact. The output files are output-1.rgb etc.

PGS2 packing is carried forward unchanged and operates on PGC1 streams.
PGC3 is experimental and uses greedy record selection. Spatial references
can change subsequent dictionary selection and the final compressed size.
No comparative size improvement is claimed without a new benchmark.

## Qualification

Native ooRexx r13938 tests cover PGS2 exact round trips and 61 malformed
streams, PGC3 81 local error bounds and 26 malformed streams, independent
spatial reference witnesses and PGC2 compatibility. Tests use temporary
files. No estate services are required. Autobuild runs the same test script.
