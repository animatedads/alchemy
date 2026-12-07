# Maths v0.21 compatibility probe — 7 December 2026

The exact Git source `packages/oorexx_maths_v0.21/rexx` at commit e7abfb87dd9ab85fed15f8b05b79805be79d7125 was recovered and all nine source blob identities checked with git hash-object. No sources were edited; no production dependency changed.

| File | Git blob SHA-1 |
|---|---|
| MathCryptoEvidence.cls | 82551ae64fc1cd6eb7a3ee086e8d8a67a2db42d5 |
| MathDynamicsProvider.cls | 012d54a228b0da12063c212b7ec2cf8876983507 |
| MathFastLanes.cls | c37ac2ce9530286a8728e7acf2546ba821a54718 |
| MathNumpyProvider.cls | 28ff6165ac89e3dfef7b42ac08783d2076cec2bc |
| MathProofProviders.cls | 03def2e8907f44dda4fff1f44647a86332dd62ba |
| MathRxMathProvider.cls | bdfa3aa3796db16e1a4aed4207b9ac1cb6c40617 |
| MathTheory.cls | c591ca5b025ae82322c29830eef47413878fbf5e |
| Maths.cls | d085bd3df311d60d1c24df7ef36edb1567ad1423 |
| MathsBootstrap.cls | ae1ea69d01cea84891958429debf0c9fe2b02ca6 |

Using r13196, fixed Wire3D dev29.25 src and local POI dev3 source, set REXX_PATH to POI/src:Wire3D/src:maths-v0.21/rexx:runtime/bin, with **no** v0.8 directory. Executed:
- rexx Wire3D/tests/test_maths3d_integration.rex — PASS (50 digits, quaternion order, T*R*S, OpenGL conventions, matrix arrays and clip-volume).
- rexx POI/tests/test_demo.rex — PASS.
- rexx POI/examples/generate_demo.rex preview21.json — PASS.
- Python JSON decode and complete semantic equality comparison with the previously generated v0.8 snapshot — True.

Status: `NATIVE_SUBSET_COMPATIBLE`. Original renderer explicitly requires OOREXX_MATHS_V0.8 and the generated descriptor still carries that legacy token (it is **not truthful evidence of provider version during the v0.21 probe**). The probe is intentionally not packaged or rendered as a v0.21 release. Full renderer and cross-target conformance, new explicit provider provenance/contract, versioned package integration and sealed dependency closure remain required. Production pin unchanged.
