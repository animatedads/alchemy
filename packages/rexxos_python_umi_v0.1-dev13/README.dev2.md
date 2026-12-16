# RexxOS Python µMI v0.1-dev2 — BIOS3 commissioning and reduced CPython link

Architecture: Tom Dyer. Python personality and diagnostic implementation: ChatGPT. BIOS3 and reduced QEMU: Muse. Native Rexx parent/guest reference: ChatGPT, Claude and Codex qualification. 15 December 2026.

Two **separate** witnesses: (1) genuine CPython 3.13.5 hosted job execution, now statically linking its interpreter core, (2) actual BIOS3 boot and directional-bank exchange with a freestanding x86-64 diagnostic guest. They are not joined into a native Python runtime in this release. Neither the hosted witness nor the diagnostic guest is a production µMI. Do not schedule untrusted jobs or estate data through them.

## Reproduce

Linux x86-64, GCC/binutils, make, CPython 3.13 headers, matching static archive, distro builtin config, zlib/expat development libraries. PYTHON, PYCONFIG, PYLIB, PYBUILTINS override defaults together; exact hashes of the tested local input config and archive are in evidence/dev2/cpython-inputs.sha256. No external download or upstream source archive used. The package contains source and small guest binaries; hosted binaries are built on the target (rather than shipping a linked interpreter without its complete corresponding source/licence). The included dev1 source and its prior evidence remain for comparison.

```
make clean all check
make static-core-check reduced-check native-boot
make bios3-check QEMU=/absolute/path/to/qemu-umi BIOS=/absolute/path/to/umi-bios.bin ACCEL=tcg
```

QEMU and BIOS are the separately supplied archives, not redistributed here. Unpack them first; retain the QEMU `pc-bios` directory next to its executable. BIOS3 binary SHA-256 `724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260`, QEMU SHA-256 `4f2d4bee95a691124c7ea96d9dd6315e2b236a42bbd158987542b244f106f0d7`. QEMU binary and firmware checks passed; bundled build-qemu-umi.sh failed its supplied manifest check. The script was not executed. BIOS is a 128 KiB ROM, hands over to physical address 0x400010 in 32-bit protected mode. No SeaBIOS guest, Linux kernel, guest filesystem, network device, or `-kernel` option in the diagnostic run.

## Native transport witness

Uses the layout from the candidate RexxOS dev38 branch at commit `35dffc448e6eed0d19e80e6967800a81e4c2f80b` (development/rexxos_micro_mi/dev38/BANK-PRELOAD-INTEGRATION.md and bank-entry.cpp). Parent owns lifecycle. 40 MiB sparse preloaded private CoW RAM template, code at 4 MiB, private page tables and stack, x86-64 long mode, two separate 16 MiB banks at 4 GiB and 4 GiB+16 MiB. DOWN is mapped read-only via QEMU ROM and guest page-table write protection; parent UP mapped read-only. The permissions were configured, not independently fault-injection qualified. Guest reads boot identity `UMIBNK01` and publishes `UMIBRD01`; request and completion sequence at +0x1000, envelope +0x2000, hold acknowledgement +0x5000, payload +0x200000. 8 MiB bound. No production ABI2 service channel. Distinct diagnostic envelope `PYBOOT01` prevents the parent from confusing echo with genuine `UMIWIRE1` job result. Successful debug exit 33; refusal 35. Parent reads final bytes after exact exit, checks identity and payload, hashes immutable template, kills and reaps all children on error. Parent test runner is Python host test tooling, not production MI. Polling uses PAUSE (not idle blocking); no CPU savings claim.

Two four-guest waves 8/8 passed; 5/5 rejection tests (invalid flag, wrong generation, wrong envelope, zero length, wrong hold acknowledgement). Waiting/held aggregate QEMU PSS 56.72/57.05 MiB and 56.82/57.16 MiB. PSS sampled sequentially, excludes parent/kernel and is a small diagnostic only, not Python job memory. TCG only, no /dev/kvm. Template unchanged. No native Python code executed. Evidence: bios3-tcg.log, guest-elf.txt, guest-undefined.txt, platform-hashes.txt, platform-manifest-check.txt.

## CPython link closure

The distro static archive initially refused final link due to missing HACL SHA2 companion symbols (dev1). The first profile removes the optional `_sha2` builtin registration and links non-PIE, exporting symbols for the hosted extension loader. 534 strong undefined names in the selected relocatable closure, prior to host support libraries. The second profile removes eleven registrations total: `_sha2`, `_socket`, `select`, `_posixsubprocess`, `fcntl`, `grp`, `syslog`, `pwd`, `_elementtree`, `pyexpat`, `zlib`. Uses the exact same archive and entry object, reducing the selected closure to 405 unresolved strong names (129 fewer). zlib remains a link dependency via binascii CRC32; expat no longer needed. Host OS modules required by CPython startup, including posix and _io, remain. Removing builtin registrations does not prevent dynamic imports; hosted SHA256 may be provided by host OpenSSL extension. No hash stubs; no claim of native SHA256. Both profiles passed all 12 dev1 suites including two four-child real Python job waves, classes, JSON, binary slots, exceptions, logs and deadline recovery. Selected closure counts are not directly comparable to dev1 archive-wide 545-name union. See static-core-check.log, reduced-check.log, corresponding undefined lists and ldd evidence.

## Next integration gate

Obtain pinned genuine CPython upstream source matching the selected release. Build a native personality from source with an explicit frozen import/encoding path, bounded allocation and native math/C-runtime boundary; remove or replace actual POSIX-dependent initialization, dynamic loading, environment, host file I/O, thread, time and entropy calls. Reuse the boot and directional-bank transport only after the guest execution adapter produces real UMIWIRE1 replies, with distinct runtime identity at placement. Preserve parent time/entropy/slot and sovereignty policy; no cross-label template sharing. A true native Python `return 42` witness under BIOS3 is the next milestone, followed by the complete mixed Rexx/Python emulator gate. Native CPython, actual ROM extension injection, production ABI2, KVM, security isolation and Autobuilder/Git publication outstanding. No fake interpreter or substitute Python subset.
