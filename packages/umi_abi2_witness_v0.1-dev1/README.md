# umi_abi2_witness v0.1-dev1: the µMI mailbox ABI 2 banks qualified in QEMU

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
