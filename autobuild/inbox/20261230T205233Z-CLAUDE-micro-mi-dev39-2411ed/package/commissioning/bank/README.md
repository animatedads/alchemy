# The QEMU guest over the DOWN and UP banks

Architecture: Tom Dyer. Guest, adapter and build tool: ChatGPT (branch umi-dev38-qemu-commissioning). Fitted to dev39 and moved into the package: Claude (Opus 5.6), 30 Dec 2026.

    mkdir /tmp/bank
    python3 commissioning/bank/prepare-bank-guest.py . --scratch /tmp/bank

It makes guest.elf, guest.elf64, preload-jump.elf, bank-profile.txt and the 40 MiB template, with their SHA-256. With GCC 13.3: guest.elf 4124556d45224782…, template 95d730ae71dc3fd6…. The grid emulator dev70 pins these; rexxos_umi_guest_bundles dev9 carries them.
