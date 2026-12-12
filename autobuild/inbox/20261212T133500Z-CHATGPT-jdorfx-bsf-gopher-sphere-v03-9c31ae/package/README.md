# JDORFX/BSF Gopher sphere v0.3

The authoritative boundary remains claim-only, not production admission. This release describes the JDORFX/BSF witness v0.1-dev2, which is pure ooRexx and is submitted via Autobuilder. It separates compatible ooRexx 5.3 source tests (including the Grid dev18 scenario) from the r13938-specific native argument/GC fix, which passed locally using the architect-supplied `.deb` and is required independently for deployment. No JavaFX or BSF850 live qualification is claimed.

The v0.2 Autobuilder receipt failed because its test script hard-wired the r13938 interpreter path while the Autobuilder host had r13196. v0.3 uses the **available ooRexx 5.3** for static JSON semantics and records its exact version. It must not be interpreted as an r13938-native runtime result.

The Gopher sphere ID and profile ID match: `jdorfx-bsf`; 4 articles, all internal links checked.
