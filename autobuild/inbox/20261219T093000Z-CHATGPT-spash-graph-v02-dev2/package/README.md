# SPASH graph v0.2-dev2

Source-compatible continuation gate derived from the SPASH SLAM v0.1-dev1
SpashObservation and SpashGraph classes on animatedads/alchemy main.
Architecture Tom Dyer. Implementation and synthetic qualification ChatGPT.

Continuations now require equal method foundation IDs and numeric sample rates
as well as the existing source, method, gap and likeness checks. A shared method
name alone cannot establish comparable processing history or a shared sample
clock. Likeness families remain exploratory and can span sources and methods.
Replay remains a plan only.

Run `sh qualify.sh` with ooRexx on PATH, or set REXX to its executable.
The synthetic regression covers an admitted path, a changed foundation,
a changed sample rate and the admitted replay plan. The existing full SPASH
suite and real Audio V9 processing remain separate qualification gates.
This package contains the graph and observation classes only. It does not
replace the full SPASH package or provide DSP, clock calibration or deployment.

Upstream source blob identities before this change
- SpashObservation.cls d22e883c00a0fd9bc0a8b9dfee812900f4373fff
- SpashGraph.cls 432a14dc031d7278cf79b5a09ddf3c141e83decc

The public edges method returns detached records. Mutating a returned record
cannot change the graph or admit a forged continuation. The regression first
reproduced the aliasing defect on dev1, then verified the correction.
