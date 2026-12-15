# Independent genuine guest TCG qualification — 2026-12-15

Architecture Tom Dyer. Guest and parent ChatGPT; reduced QEMU and ROM MuSE;
tested guest bundle supplied by Architect from Codex.

Actual local container runs, Debian x86_64, ooRexx 5.3.0 r13938, no /dev/kvm.
QEMU 8.2.2 SHA256 4f2d4bee95a691124c7ea96d9dd6315e2b236a42bbd158987542b244f106f0d7.
Bundle archive SHA256 aa543a93068f42b3a3461625278da474d163b917942194b1701d32cce80308f2.
Manifest verified before and after each wave:
```
79c048f23acd5cd5266bc5987420419a2824a1dd0c0d9694ef550d7b6b9159da  bank-profile.txt
b16596fd55457392595dc0ec4b6ae0d3c09b659f1adccee645bba522b06a44a2  guest.elf
23fa38f202db4253013a46eb80b9f526ad22f22d9f94c54f5c2a40d3e34bdf17  guest.elf64
2a79c7ff79914507e21a4d938e1c23dc966ace27f43ad62fca293804b4b49bea  guest-ram-preloaded.bin
9451f7328bfa0edcfe7a056a21c4fd7d7a3341d9311d047c26542af04c21f096  preload-jump.elf
```
UMIBUNDLE1 RAM40 heap16. Exact committed ooRexx parent Git blob
650ca3ce0210b63b76d87aa8fc00644060fd741e verified with git hash-object.
Baseline uses explicit TCG, preloaded backing, bundled pc-bios.
Direct ROM local variant Git blob 72f0d27cdabf08e5297bd2e18683207ebd81dca2:
only append -bios ROM to firmware options and omit -kernel and boot path.
Actual guest.elf64 entry 0x400010 verified with readelf.
ROM SHA256 3abe2734b9de82f12c32a581b7ed6da6249c03dd3579220503bb078d4784cc1e.
Same emulator, host, bundle and parent logic, no accelerator fallback.

| Boot | Wave | Waiting PSS MiB | Completed-held PSS MiB |
|---|---:|---:|---:|
| SeaBIOS/trampoline | 1 | 71.80 | 147.73 |
| SeaBIOS/trampoline | 2 | 72.22 | 148.22 |
| Direct ROM | 1 | 56.78 | 131.57 |
| Direct ROM | 2 | 56.80 | 131.62 |

Both runs PASS 8/8 genuine native interpreter jobs, 49/55/3/42 then
121/210/5/42, including fixture log/export validation. All sixteen exits
33 and manifest still verifies. Average PSS per worker 18.0025/36.99375
vs 14.1975/32.89875 MiB waiting/completed. Reduction 21.14%/11.07%.
QEMU process PSS only, not parent or kernel-only memory or guaranteed peak.
Local evidence archive umi-local-tcg-qualification.tar.gz SHA256
2f17d19550a1790843ba6a387a2d23b9b27fa87437600339b3b24df8f4c5beaa
contains logs, smaps, parent sources and manifest; supplied to Architect
separately, not committed here.

Independent MuSE report supplied by Architect: qemu-umi-nousb, TCG,
same profile and manifest checks, direct ROM, two waves of four, same
results and slot exports PASS 8/8. Missing kvmvapic.bin warning in MuSE run;
no PSS figures reported for those completed jobs. Earlier direct ROM
readiness-only PSS is a separate result. MuSE exact emulator digest not
provided in this report; do not conflate its variant with local binary.

Remaining: matched KVM direct ROM comparison, independent ABI2 bank witness,
portable direct-ROM boot contract and package publication via Autobuilder.
Current bank codec is commissioning UMIWIRE1, not full production ABI2.
No reset/reuse or recovery qualification asserted.
