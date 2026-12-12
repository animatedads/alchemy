# Estate emulator qualification procedure — KL10 gate v0.1-dev3

Target: supported Linux 64-bit ooRexx MI user space. This is a **read-only** offline processor; no root, network, SSH credentials, private CA, Storage Fabric, Queue Fabric, XTP, LDAP or guest attachment required.

1. Use an **admitted** estate MI and the exact accepted autobuilder artifact/revision. Record MU/MI IDs, zone, ooRexx `rexx -v` version and executor SHA. Do not assume any host's zone or runtime without measuring it.
2. Ensure `rexx`, `rexxc`, `sha256sum`, `bash`, `mktemp` and standard `RexxUtil` are present. No Python or non-platform native dependency is part of the KL10 gate.
3. Run `bash run_tests.sh`. Capture full output and exit status. This compiles all ooRexx sources and tests, then validates a **synthetic** 1024-page/524288-word current-schema freeze and memory digest. This does not start or modify KLH10 or the ooRexx KL10 guest.
4. For the genuine 512K guest, provide two authorized `KL10_STATE/1` freeze paths only once upstream `KL10State~load` independently confirms integrity and attachments. Run `rexx bin/kl10-compare.rex BASE STATE`; capture output with exact source SHA and hashes for both states. CLI exit 0 means **candidate equality**, not permission to restart.
5. Do not store guest tapes, raw original machine memory or credentials in the autobuilder test fixture, ZIP, source branch or Gopher sphere.

The analyzer hashes canonical memory records in a short-lived temporary file via the same `sha256sum` used by upstream KL10State; temporary filenames must be shell-safe, and temporary files are cleaned on all tested success/failure paths.

**Evidence state at package creation:** local native r13938 compile and tests PASS, estate MI run not yet reported, authentic KL10 replay not performed by this package.
