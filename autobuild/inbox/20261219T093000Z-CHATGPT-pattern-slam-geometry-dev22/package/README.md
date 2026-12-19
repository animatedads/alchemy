# Pattern SLAM geometry v0.1-dev22

Architecture Tom Dyer. Implementation ChatGPT. Native ooRexx.

PGC4 extends PGC3 with one-byte references to the upper-left and upper-right
reconstructed tiles. The encoder checks the current tile against each
reference using its local error budget. References stay within the frame.
The decoder also reads PGC2 and PGC3, with version-specific opcode checks.
Exact tile aliases now bypass the more expensive coverage fit when the
alias is already shorter than any coverage record.

## Usage

    rexx coverage.rex encode output.pgc4 WIDTH HEIGHT Q first.rgb second.rgb
    rexx coverage.rex decode output.pgc4 output-
    sh run_tests.sh

Inputs are packed RGB, same dimensions, up to 16 frames and 2 million pixels
per frame. Paths cannot contain spaces. Q is a maximum per-channel error
from 0 to 63. High-contrast tiles use Q/4, medium-contrast tiles Q/2,
and other tiles Q. Q=0 is exact. Output files are output-1.rgb etc.

PGS2 packing is carried forward unchanged and operates on PGC1 streams.
PGC4 uses greedy selection. No general size improvement or speedup has
been established on real images. The standalone codec requires no estate
services. Run the supplied qualification through Autobuild or alchemytest
with ooRexx on PATH.

## Qualification

Native ooRexx r13938 tests cover PGS2 exact round trips and 61 malformed
streams, PGC4 81 local error bounds and 29 malformed streams, legacy
decoding, and independent diagonal reference witnesses. The diagonal
fixture also checks that the encoder selects both diagonal directions.
Tests use temporary files.
