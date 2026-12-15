# BIOS 3 — genuine bank guest TCG and KVM qualification
2026-12-15. Architecture Tom Dyer; firmware MuSE; native interpreter bank
guest and parent ChatGPT; external host tests Codex.

Uploaded archive umi-bios(3).tar.gz SHA256
9295862c02ab25cface2b9d8f19f1512dd122004e7ac72b12e94bb2b0e4e365e.
Local build-umi-bios.sh rebuilt 131072-byte ROM byte-identical to supplied ROM.
ROM SHA256 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260.
Unlike first ROM, copies 512 bytes from F000:0000 to RAM at 0x7c00,
patches GDT descriptor base there and enters protected mode in low RAM.
Passes Multiboot magic and RAM info pointer, jumps to fixed 0x400010.
Still fixed entry and placeholder memory information: not generic firmware.

Local actual execution: supplied Standard bank bundle (heap16 RAM40),
same reduced QEMU 8.2.2 binary SHA256
4f2d4bee95a691124c7ea96d9dd6315e2b236a42bbd158987542b244f106f0d7,
ooRexx 5.3.0 r13938. Existing local direct-ROM driver with ROM pathname
changed only (blob f5e5bd2f30f601ab731dff5954ad9d7a6bc9e17f).
Explicit TCG, no -kernel, SeaBIOS or trampoline in boot path.
All eight exit statuses 33; all five bundle checksums verified each wave
and after run; expected results 49/55/3/42 then 121/210/5/42, log and
slot export checks. Local /tmp/umi-bios3-EdSEhn.
Evidence archive umi-bios3-tcg-evidence.tar.gz SHA256
d34e16578404c34b39e3677b7fa6df8bea3a8649fb5716516163c801855ffe92
includes ROM source/binary, driver, logs and raw smaps; excludes mailbox data.

Codex report supplied by Architect: same ROM SHA256, QEMU8.2.2, two
waves per accelerator, all jobs and bundle digests pass; temporary
parent syntax/PID fixes already present in Git baseline.
| Host / accelerator | Wave | Waiting PSS MiB | Completed-held PSS MiB |
|---|---:|---:|---:|
| ChatGPT TCG | 1 | 56.80 | 132.29 |
| ChatGPT TCG | 2 | 56.88 | 132.29 |
| Codex TCG | 1 | 59.14 | 129.36 |
| Codex TCG | 2 | 57.19 | 129.36 |
| Codex KVM | 1 | 68.82 | 108.71 |
| Codex KVM | 2 | 68.82 | 108.71 |
8/8 per host/accelerator. KVM mean per worker 17.205/27.1775 MiB.
PSS is QEMU process accounting only; not peak or full system cost.
Codex raw smaps and exact QEMU digest not independently retrieved.
Local sandbox has no /dev/kvm. Do not attribute all cross-host differences
to firmware. Direct boot KVM qualification for this exact ROM reported PASS.
Remaining gates: stable selectable ROM boot profile in parent, explicit
boot memory contract, independent ABI2 witness, artifact provenance and
Autobuilder acceptance. No general reset/reuse, production ABI2 or recovery claim.
