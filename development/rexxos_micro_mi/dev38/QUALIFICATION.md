# Dev38 commissioning evidence — 2026-12-15

Architecture: Tom Dyer. Native guest implementation: ChatGPT.

Architect supplied successful host-run transcripts for exact candidate commit `5754e2079e5fd9b5e50a877f94ab01fa93bf9031` on QEMU 11.1.3. TCG used the original script; KVM used a temporary copy with `accel=tcg` replaced by `accel=kvm`. Both runs completed all three witnesses, each with `UMI NATIVE QEMU PASS` and expected exit code 33. Core and personality returned 42; unmodified upstream JSON suite 284/284, 0 failed. Reported logs/ELFs: TCG `/tmp/tmp.h9P2cRsMjj/build/qemu-native`; KVM `/tmp/tmp.JNyPLe8olt/build/qemu-native`. Initial KVM attempt failed due to absent /dev/kvm; after host kvm_intel module load, successful rerun reported. Raw logs and ELF hashes have not been independently retrieved by this chat. Separate CODEX-PC request REQ-00011835 outstanding at time of writing.

Accepted dependency: dev37 Autobuilder PASS, run `20261215T143538Z-7958fd43bf4d-d36a354c`.

Reproduce with `UMI_ACCEL=tcg sh commission-qemu.sh /path/to/dev37` or `UMI_ACCEL=kvm sh commission-qemu.sh /path/to/dev37`. Accelerator selection was added after these runs; updated script itself has not been rerun. No silent fallback. Neither test is production ABI2, dynamic library provisioning, or arbitrary job execution under QEMU.

Parallel parent-side milestone: Claude REQ-00011841 reports emulator dev34 local 21/21 integration, 27 jobs on six native workers, and live MI loss after step 12 with promotion and matching reference result. Full emulator suite and Autobuilder acceptance remain pending.
