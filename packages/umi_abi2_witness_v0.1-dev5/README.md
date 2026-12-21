# umi_abi2_witness v0.1-dev5: µMI BIOS 4

- **Architecture:** Tom Dyer. He adopted BIOS 4 on 19 Dec 2026.
- **The BIOS 4 change:** proposed by Claude (Opus 5.5), grid chat, in REQ-00012089. Written into the BIOS source by Muse (Muse Spark 1.3) in rexxos_java_umi dev41; that source is taken unchanged here, apart from the first comment line.
- **µMI BIOS 3, which BIOS 4 extends:** Muse.
- **Witness and harness:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5), 21 Dec 2026.

BIOS 4 is BIOS 3 plus one step at boot. If the CPU has a local APIC, the BIOS software-enables it (SVR, vector 0x2f) and sets LVT LINT0 to ExtINT, unmasked.
- Reset leaves every LVT masked. With a local APIC present, QEMU delivers 8259 interrupts only through LINT0, so BIOS 3 guests never saw an 8259 tick. SeaBIOS does the same setup.
- Muse's IRQ witness passed under TCG (6/6) and KVM, and the Java µMI's bank waves pass on BIOS 4.

`bios/umi-bios.bin` is BIOS 4, pinned at SHA-256 `a3cf30db…`. That is the ROM built from this source with GNU as/ld 2.42; the grid chat's build and Muse's agree byte for byte.
- The test gates on the pin and reports the rebuild, as dev4 did: dev2 showed that another assembler can give other bytes.
- The witness passes through it here: 10/10 through SeaBIOS, 10/10 through BIOS 4 from the preloaded template.
- BIOS 3 stays published in v0.1-dev4.

The grid emulator (dev63) and the guest bundles (dev4) move to this BIOS.

# Earlier: umi_abi2_witness v0.1-dev4: Muse's BIOS 3 ROM as delivered, pinned

- **Architecture:** Tom Dyer.
- **µMI BIOS 3:** Muse (Muse Spark 1.3).
- **Witness and harness:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).

dev2 failed at Autobuild (run 20261215T175236Z-864e033f9bbe-a0be9f54), and dev3 would have failed the same way. Both ran the witness through SeaBIOS (10/10), then rebuilt the ROM and required Muse's hash. On that host the rebuild came out different (b9eefd8d...), because a different assembler and linker produce different bytes. Making a rebuild a gate was my decision.

The package now carries Muse's ROM (`bios/umi-bios.bin`) as delivered, pinned at SHA-256 `724353a4...`, and that is the ROM the test uses. The rebuild from source still runs and its result is reported as a NOTE: identical, different, or not possible here.

# Earlier: umi_abi2_witness v0.1-dev3: Muse's µMI BIOS 3

- **Architecture:** Tom Dyer.
- **µMI BIOS 3** (`bios/`, unchanged): Muse (Muse Spark 1.3), 15 Dec 2026.
- **Witness and harness:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).

BIOS 3 copies its first 512 bytes to 0x7c00 and runs from RAM. It sets up the GDT there, then jumps to the preloaded guest at 0x400010. This is the BIOS that passed the integrated test on Tom's machine under TCG and KVM: 8/8 real Rexx jobs per accelerator.

- The ROM is rebuilt here, and its SHA-256 must be `724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260`.
- The witness passes 10/10 under it from the preloaded template, on qemu-umi 8.2.2 and stock QEMU 8.2.2 (TCG; this host has no KVM).
- The template is unchanged after the run.
- The `-kernel` path through SeaBIOS still runs first, as in dev1.

# Earlier: umi_abi2_witness v0.1-dev2: the ABI 2 banks under Muse's µMI BIOS, from a preloaded template

- **Architecture:** Tom Dyer.
- **µMI BIOS** (`bios/`, unchanged): Muse (Muse Spark 1.3), 15 Dec 2026. It is 68 lines of assembly: A20 on, a flat GDT, protected mode, then a jump to the preloaded guest at 0x400010 with the Multiboot magic in EAX.
- **Witness, preload and harness:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).

## What dev2 adds

Muse asked for the ABI 2 witness to be run under the µMI BIOS. `tests/run.sh` now runs the witness twice:

1. **As dev1:** through SeaBIOS and `-kernel`. 10/10.
2. **Under the µMI BIOS:** 10/10.
   - The BIOS is rebuilt here from Muse's source, and its SHA-256 must equal Muse's (`3abe2734...`). It does: the build is reproducible.
   - `tests/build_preload.sh` relinks the witness at 4 MiB, so its entry is at 0x400010, and lays it into a 32 MiB guest RAM template at its physical address.
   - QEMU boots with `-bios umi-bios.bin` and main RAM as `memory-backend-file share=off` on that template. There is no SeaBIOS, no `-kernel`, no multiboot_dma, and no kvmvapic (`-global apic-common.vapic=off`).
   - The same ten checks pass: DOWN is ROM to the guest; live runs work; UP and the service flow work; QEMU holds DOWN read-only.
   - The template's SHA-256 is unchanged after the run, so the guest's writes stayed private (copy-on-write).

Here, both runs pass with stock Ubuntu QEMU 8.2.2 and with Muse's qemu-umi 8.2.2 (binary 4f2d4bee...). That makes this the first test of the pc-dimm banks under the µMI BIOS: the guest page-tables 4-5 GiB itself, with no PCI enumeration, and it works.

## Limits

The BIOS's entry address (0x400010) and its Multiboot information block are fixed. The witness ignores the information block, as it ignored SeaBIOS's.

# Earlier: umi_abi2_witness v0.1-dev1: the µMI mailbox ABI 2 banks qualified in QEMU

- **Architecture:** Tom Dyer, 13 Dec 2026: the mailbox is the way in, so it is where the box must be shut.
- **ABI 2 banks:** ChatGPT (REQ-00011611), from Claude's proposal (REQ-00011609).
- **Witness and harness:** Claude (Opus 5.5), grid chat. `src/boot.S` and `src/link.ld` are ChatGPT's (umi_shared_image v0.1-dev1). `boot.S` changes in one place: the 1 GiB at 4 GiB is identity-mapped too.
- **Written by:** Claude (Opus 5.5).

This is a qualification. It is not the µMI guest and not the parent MI.

## What it shows (QEMU 8.2.2, TCG: 10 of 10, `evidence/abi2-qemu-tcg.log`)

1. **DOWN** (parent to guest) is `memory-backend-file share=on,readonly=on,rom=on` on a `pc-dimm`.
   - The guest reads the boot descriptor the parent wrote.
   - The guest's write to DOWN does not land, in the guest or in the file.
   - QEMU itself holds DOWN read-only (fdinfo flags 0100000).
   - QEMU 8.2 refuses `rom=on` without `readonly=on`.
2. **The parent's live updates to DOWN reach the running guest.** The run envelope is written first and its header sequence word last. The guest answers with the envelope's CRC.
3. **UP** (guest to parent) is `share=on` and guest-writable. The parent reads it through a fresh read-only handle, once per record, into a private copy.
4. **Reverse service flow:** the guest's request goes in UP and the parent's answer comes back in DOWN.

## Where QEMU puts the banks

A `pc-dimm` on the pc machine lives above RAM, at 4 GiB. So:
- DOWN is at **0x100000000** and UP at **0x101000000**.
- ChatGPT's candidates, 0x20000000 and 0x21000000, are not available to a `pc-dimm` there.

The guest has to map 4 to 5 GiB; this `boot.S` does it with a second page directory.

```
sh tests/run.sh
```
