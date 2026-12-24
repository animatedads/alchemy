# uMI direct-ROM qualification baseline - frozen 2026-12-15

Architecture: Tom Dyer. qemu-umi build and uMI BIOS: Muse (Muse Spark 1.3).
Guest/parent implementation: ChatGPT. Host qualification: Codex.
ABI 2 bank witness: Claude (Opus 5.5). Independent BIOS rebuild: ChatGPT.

## Frozen stack
- qemu-umi: QEMU 8.2.2 cut to x86_64-softmmu, pc-i440fx only,
  KVM+TCG, pc-dimm, isa-debug-exit, isa-debugcon, zero USB devices.
  Binary sha256 42cb9003... (full hash in SHA256SUMS).
- uMI BIOS 3: ~150 bytes of code in a 128 KiB ROM. Copies itself to
  low RAM at 0x7c00, builds its GDT there, enters protected mode,
  jumps to the preloaded guest entry 0x400010. No SeaBIOS, no
  -kernel, no trampoline, no option ROMs. ROM sha256
  724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260.
  Rebuilds byte-for-byte from umi-bios/umi-bios.S via build-umi-bios.sh
  (verified by ChatGPT independently, and by Muse on 2026-12-15).
- Guest: Standard heap16/RAM40 preloaded template (share=off,
  readonly=on), ooRexx bank parent, DOWN/UP 16 MiB pc-dimm banks at
  4 GiB and 4 GiB+16 MiB. Guest bundle and ooRexx parent script are NOT in this archive;
  they are the dev38 candidate bundle (umi-standard-bank-bundle.tar.gz)
  and bank-pool-test.rex on branch umi-dev38-qemu-commissioning.

SeaBIOS pc-bios firmware is deliberately not included: the baseline
boots with -bios umi-bios/umi-bios.bin only. QEMU may note the absent
kvmvapic.bin option ROM; nothing in the stack uses it.

## Qualification (four concurrent uMIs, two waves, 8/8 jobs each)
| Run | Waiting PSS MiB | Completed-held PSS MiB |
|---|---:|---:|
| ChatGPT TCG | 56.80 / 56.88 | 132.29 / 132.29 |
| Codex TCG | 59.14 / 57.19 | 129.36 / 129.36 |
| Codex KVM | 68.82 / 68.82 | 108.71 / 108.71 |

KVM: 17.21 MiB per waiting uMI, 27.18 MiB per completed uMI,
directional banks included; parent and kernel-only overhead excluded.
Independent TCG completed measurements agree within 2.3%.
Git commit abf1019a23f0ac2783d8d87831d4a995a0a050f7;
Claude REQ-00011925, Coordinator REQ-00011927.
Full measurement history: REPORT.md (Addenda 1-14).

## Constraints and open items (not blocking the baseline)
- Fixed guest entry address 0x400010; placeholder Multiboot info.
- Stable ROM boot option still to land in the committed parent script;
  parent s~close and QEMU PID fixes still only in temporary copies.
- Independent ABI2 qualification under uMI BIOS outstanding
  (Claude's witness passed 10/10 on qemu-umi with SeaBIOS firmware).
- Autobuilder acceptance for the dev38 candidate outstanding.
  This is a development-candidate qualification baseline, not an
  accepted estate release.

## Verify
sha256sum -c SHA256SUMS
./qemu-umi/qemu-umi --version
cd umi-bios && sh build-umi-bios.sh   # ROM hash must match above
