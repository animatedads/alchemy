# Integrated reduced QEMU bank qualification
2026-12-15. Architecture Tom Dyer. Native guest, preloaded ELF and ooRexx parent:
ChatGPT. Reduced QEMU: MuSE. Host qualification: Codex.
Source: Architect-relayed host transcript.

QEMU 8.2.2 reduced distribution binary verified against supplied archive SHA256,
supports pc-i440fx, pc-dimm, isa-debug-exit, TCG and KVM. Standard heap16/RAM40,
cold preloaded ELF with per-generation directional banks, actual ooRexx parent,
two waves of four jobs per accelerator. All expected results and bundle digest
checks pass.

| Accelerator | Wave | Waiting PSS MiB | Completed held PSS MiB | Jobs |
|---|---:|---:|---:|---:|
| TCG | 1 | 72.29 | 141.22 | 4/4 |
| TCG | 2 | 72.84 | 141.72 | 4/4 |
| KVM | 1 | 77.46 | 116.94 | 4/4 |
| KVM | 2 | 77.53 | 116.99 | 4/4 |

Per-worker averages: TCG 18.14125 waiting, 35.3675 completed;
KVM 19.37375 waiting, 29.24125 completed. KVM completed average 17.32% lower
in this comparison. PSS includes QEMU guest/bank mappings; not the parent or
kernel-only memory, and not guaranteed peaks.

Host evidence /tmp/umi-bank-qemu82-tcg and /tmp/umi-bank-qemu82-kvm.
Extracted emulator and firmware /tmp/qemu-umi-test/qemu-umi-8.2.2.
Raw logs, exact binary digest and smaps not independently retrieved here.
Archive build-qemu-umi.sh checksum mismatch remains a packaging issue;
binary checksum matches. Do not silently regenerate the manifest.

The host used a temporary copy of the older parent corrected for CALL s~close
and literal dollar PID. Both fixes are ALREADY in the development branch,
commit 266d34b8202996d3067e9a7c70e9ee82eebdc30d. Independently fetched current
bank-pool-test.rex blob 650ca3ce0210b63b76d87aa8fc00644060fd741e: both s~close
instructions and shell "$$" present. No further edits required to those lines.
Exact committed version host rerun, artifact pin and Autobuilder still pending.
No claim production ABI2 services, reset/reuse or failure recovery qualified.

Retain this SeaBIOS/trampoline combination as the qualified candidate control
for any future minimal reset ROM experiment. Firmware reduction is a separate
candidate, not a prerequisite for packaging the measured configuration.
