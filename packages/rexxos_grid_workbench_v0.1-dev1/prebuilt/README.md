# Prebuilt parts of the boot tests

Made in the grid chat's workspace on 24 Dec 2026 by Claude (Opus 5.6). For tests only: a node builds its own.

- `rexxos-bzImage`: Linux 6.12.111, built from the kernel.org source with the deployer kit's own `kernel/build-kernel.sh`. The source's signature was checked against the pinned signer; see `kernel-source-provenance.txt`. Licence GPL-2.0; the configuration is `rexxos-kernel.config`.
- `cornerman-native.cpio`, `libffi.cpio`: library layers made by the deployer's `mi_build.sh` in a builder MI. Their contents are in the `.manifest` files.

`SHA256SUMS` covers all of them, and `setup.sh` checks it.
