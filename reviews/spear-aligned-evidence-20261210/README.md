# SPEAR aligned evidence review — 10 December 2026
Architecture: Tom Dyer. Code and qualification: ChatGPT.

Additive review for accepted SPEAR 0.1-dev15. Phonom dev7 exposes
predictWeightedAllophones with independent aligned slot likelihoods. SPEAR
local_delta values are not calibrated likelihoods, and adjacent decisions
share acoustic context. The conservative bridge queries one complete path
at a time with unit compatibility weights, retains the original span and
events, and leaves local acoustic costs outside Phonom's lexical ranking.
It does not create a Cartesian product of alternatives, infer an allophone
identity from a learned cluster name, or silently collapse a British phone
inventory. The caller is responsible for binding the actual trained model
inventory. The sum of local deltas is diagnostic, not a global likelihood.

The source is a review add-on, not an accepted SPEAR dev16 package. No live
recognition, private media, or private acoustic weights are included.

## Qualification
Run from the SPEAR package root, with the review directory and Phonom dev1
src on REXX_PATH (and interpreter libraries on LD_LIBRARY_PATH):

    rexx /path/to/review/aligned_path_test.rex /path/to/phonom-dev1/model

22 checks passed on ooRexx 5.3.0 r13196 with the real Phonom dev1 model and
SPEAR dev12 lib/topic.cls, whose SHA-256 equals the dev15 manifest entry
(de68c72e41432eb8df51b7b92eac6c7d6f9e62d2f691777177214fbcac8ab60a).
The timed graph uses a protocol fixture; the weighted Phonom dev7 call
uses a fixture, not a live provider. Cross-package gate and calibration
remain open. Do not convert exp(-local_delta) to likelihoods without
independent empirical qualification. Do not treat the selected hypothesis
as independent topic evidence. The actual acoustic model is unchanged.
