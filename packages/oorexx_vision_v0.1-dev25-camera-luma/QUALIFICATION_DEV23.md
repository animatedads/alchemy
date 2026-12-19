# Dev23 palette snapshots

Local qualification on Ubuntu x86_64 with ooRexx 5.3.0 r13938.
All 17 test files pass. This is a source candidate for estate qualification.

The dev22 sequence and keyframe contract is retained. Colour model snapshots
copy the RGB arrays. Palette changes trigger a keyframe even when the producer
reuses its model. Equivalent palettes can continue with deltas. Custom mutable
value models must implement snapshot and equivalentTo for detached evidence.

The candidate incorporates GitHub main's lattice adjacency, entity evidence
and recovery privacy source and tests. Two test dependency paths were repaired.
No live Camera Behaviour comparison or estate emulator run was performed.
Source references and regions remain shared objects. Review custom models and
metadata ownership before claiming general deep immutability.
