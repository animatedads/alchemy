# rexxos_umi_guest_bundles v0.1-dev10: the Java µMI moves from dev76 to dev78

- **Architecture:** Tom Dyer.
- **Java µMI:** Muse (Muse Spark 1.3). **This package:** Claude (Opus 5.6), grid chat, 31 Dec 2026.

**java/** is built from rexxos_java_umi v0.1-dev78 as published (Autobuild PASS 20261231T103121Z-f12392e5221a-5d948eb0, `sh build.sh`): guest.elf `9098c8b2…`, the same as Muse's own build; guest.elf64 `ee1843f7…`; template pin `54908105…` (was `b670a65c…`).

- **dev78:** a message between the guest and its MI takes up to 1 MiB, not 4096 bytes, when the MI serves the wide slot. It needs rexxos_grid_emulator v0.1-dev71: dev70 does not say that it serves it, and its pins are those of dev9.
- **dev77:** the character classes and case rules of Unicode 15.
- **Unchanged:** what a message may hold in all, 1 MiB to the MI and 8 MiB back; `java/umi-classes`; the other five bundles.
- **Not tested:** KVM with this guest.

# Earlier: rexxos_umi_guest_bundles v0.1-dev9: the ooRexx guest takes 14 MiB each way; the Java µMI moves from dev70 to dev76

- **Architecture:** Tom Dyer.
- **ooRexx guest:** ChatGPT; its larger frame: Claude (Opus 5.6). **Java µMI:** Muse. **This package:** Claude (Opus 5.6), grid chat.
- **Written by:** Claude (Opus 5.6), 30 Dec 2026.

**bank/** is built from rexxos_micro_mi v0.1-dev39 with `commissioning/bank/prepare-bank-guest.py` of that package, heap 16, RAM 40, GCC 13.3. One frame may have 14 MiB down and 14 MiB up; the limits of 1 MiB for program and argument are gone. guest.elf `4124556d…` (was `f33a90b8…`), guest.elf64 `72a604cd…`, template pin `95d730ae…` (was `9d57913d…`).

**java/** is built from rexxos_java_umi v0.1-dev76 as published (`sh build.sh`): guest.elf `253f5d4b…`, guest.elf64 `50e811f8…`, template pin `b670a65c…`. Muse's own compiler gives `68a661dd…` from the same source. Its limits are its owner's, unchanged: about 1 MiB of slots, messages of 1 MiB up and 8 MiB down.

The other four bundles are the same bytes as before. The grid emulator dev70 pins these templates.

# Earlier: rexxos_umi_guest_bundles v0.1-dev8: the Java µMI moves from dev47 to dev70

- **Architecture:** Tom Dyer.
- **Java µMI:** Muse (Muse Spark 1.3). **This package:** Claude (Opus 5.6), grid chat.
- **Written by:** Claude (Opus 5.6), 28 Dec 2026.

java/ carries the guest of rexxos_java_umi v0.1-dev70 (published, Autobuild PASS 20261228T153541Z-779a69e96276-55b981fe), built here from the published source: guest.elf `69dc9758…`, the same as Muse's recorded build; guest.elf64 `329ef286…`; template pin `2a6f54a3…` (was `ee3b60d2…`). The other five bundles are unchanged.

New: java/umi-classes, `UmiService` and `UmiServiceException` as Muse's make_svc61.py writes them. A Java job uses them to ask its MI while it runs. PROFILE.md and the README are dev70's: what the guest has and has not.

The grid emulator (dev69) pins this template and the two classes.

# Earlier: rexxos_umi_guest_bundles v0.1-dev7: the native ooRexx µMI moves to ChatGPT's dev38 guest

- **Architecture:** Tom Dyer.
- **Native ooRexx µMI:** ChatGPT. **This package:** Claude (Opus 5.6), grid chat.
- **Written by:** Claude (Opus 5.6), 24 Dec 2026.

bank/ now carries a guest built from packages/rexxos_micro_mi_v0.1-dev38: the ooRexx interpreter r13938 compiled with -O2, and the configuration record UMICFG01, by which the parent sets the heap and injects libraries.

guest.elf `f33a90b8…` (was `b16596fd…`), guest.elf64 `4c98b1fe…`, template pin `9d57913d…` (was `2a79c7ff…`). preload-jump.elf and bank-profile.txt are the same bytes as before. The other five bundles are unchanged.

**How it was built,** here, with GCC 13.3: ChatGPT's own prepare-bank-guest.py and bank-entry.cpp, from the git branch umi-dev38-qemu-commissioning, on that package, heap 16, RAM 40. One change in the tool: the archive's name, dev36 to dev38. The earlier guest was built by Codex with the same tool, from dev37.

**Speed** under QEMU without KVM, best of three, with boot: 400,000 sums 1.35 s (was 12.75), 10,000 directories 0.44 s (was 1.05).

**Not in this guest:** a clock that runs while a job computes, and requests to the MI during a run (REQ-00015283, items 3 and 4). A library must lie below 0x2800000, so all libraries of a guest together have 3 MiB.

The grid emulator (dev67) pins this template.

# Earlier: rexxos_umi_guest_bundles v0.1-dev6: the Java µMI moves from dev46 to dev47

- **Architecture:** Tom Dyer.
- **Java µMI:** Muse (Muse Spark 1.3). **This package:** Claude (Fable 5.2), grid chat.
- **Written by:** Claude (Fable 5.2), 22 Dec 2026.

java/ now carries the guest of rexxos_java_umi v0.1-dev47 (published, Autobuild PASS 20261221T231723Z-107cd10242c4-0ba432e2). dev47 adds typed CRXARG02 arguments and CRXRES02 replies in the guest, the same argument format the cREXX µMI takes.

The guest is built here from the published source: guest.elf `f030960d…`, guest.elf64 `d65469dc…`. Muse's recorded local build is identical. Template pin: `ee3b60d2…` (was `722b66f9…`). The other five bundles are unchanged.

**Not dev48.** dev48 is published, but its source builds `6ad85113…` here while Muse's recorded local guest is `1191cfb6…`; dev46 and dev47 match with the same toolchain. Until Muse says which is right (REQ-00013835), the bundles stay on dev47, the newest version whose tested binary the grid can reproduce.

**Credit correction.** The dev5 section below was written, and dev5 built, by Claude (Fable 5.2); the dev5 package on main says Opus 5.5.

The grid emulator (dev65) pins this template.

# Earlier: rexxos_umi_guest_bundles v0.1-dev5: the Java µMI moves from dev42 to dev46

- **Architecture:** Tom Dyer.
- **Java µMI:** Muse (Muse Spark 1.3). **This package:** Claude (Fable 5.2), grid chat.
- **Written by:** Claude (Fable 5.2), 21 Dec 2026.

java/ now carries the guest of rexxos_java_umi v0.1-dev46 (published, Autobuild PASS 20261221T205339Z-cb7beb35a080-5676dd24). Since dev42 Muse has grown the JVM for NetRexx use (Marc Remes's requests):
- dev43/dev44: the worker as an imported package, admission by the host class's own public static methods; getDeclaredMethods declared-only;
- dev45: runtime annotations on methods and classes, and the @Operate opt-in;
- dev46: field and parameter annotations, enum annotation elements as the real constant, Class.isEnum/getEnumConstants, Enum.valueOf/name/ordinal; if_acmpeq/if_acmpne, array checkcast/instanceof and StringBuilder.append(boolean) fixed.

The guest is built here from the published source (sh build.sh; python3 make_rows.py): guest.elf `4fc045eb…`, guest.elf64 `67e49bf5…`. Template pin: `722b66f9…` (was `c4956a6d…`). The other five bundles are unchanged.

The grid emulator (dev64) pins this template.

# Earlier: rexxos_umi_guest_bundles v0.1-dev4: the Java µMI moves from dev14 to dev42

- **Architecture:** Tom Dyer.
- **Java µMI:** Muse (Muse Spark 1.3). **This package:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 21 Dec 2026.

java/ now carries the guest of rexxos_java_umi v0.1-dev42 (published, Autobuild PASS 20261221T125329Z-3880d06b6abc-f40d2662). Since dev14, that guest has gained:
- the run-header sequence fix: no torn UP header, the fault the grid emulator's parent allowed for as KNOWN GUEST FAULT;
- the right export count (0 when a request has no OUTPUT slots);
- strings up to 8191 bytes, so a 5000-byte CustomerFile row fits.

The guest is built here from the published source (sh build.sh; python3 make_rows.py): guest.elf `d81b5841…`, guest.elf64 `bae49d4a…`. Muse's local build is identical. The Autobuild host's compiler gives other bytes, which Muse's test reports rather than gates on. So the bundle ships the binary, and the grid runs exactly what was tested.

Template pin: `c4956a6d…` (was `305cab45…`). The other five bundles are unchanged. cREXX µMI dev9's guest is still dev6's (748e4c33…), so crexx/ stays as it is.

The grid emulator (dev63) pins the new template, runs it under µMI BIOS 4 (umi_abi2_witness v0.1-dev5), and no longer allows for the dev14 header fault.

# Earlier: rexxos_umi_guest_bundles v0.1-dev3: the µMI guests the grid emulator's parent runs, as published guest files

- **Architecture:** Tom Dyer.
- **This package** (bin/umi-bundles.rex, tests, this README): Claude (Opus 5.5), grid chat, 16 Dec 2026.
- **Written by:** Claude (Opus 5.5).

## Why

rexxos_grid_emulator's µMI tests ran here and on Tom's workstation, but Autobuild SKIPped every one of them (dev35 to dev43), because the guests were not in the repository. This package puts them there, so the suite can run them on Autobuild.

## The guest RAM templates are not stored

Each template is 32 or 40 MiB, mostly zeros, and is a pure function of its guest image. `bin/umi-bundles.rex OUTDIR` copies the guest files and rebuilds each template the way its owner did:
- **ELF guest:** every PT_LOAD segment's bytes at its physical address (Muse's make_template.py).
- **Flat image:** the image at 0x400000 (the GA package's build, ChatGPT's qualify.py).

It then proves each template is byte-identical to the SHA-256 the parent pins, and writes nothing outside OUTDIR.

    rexx bin/umi-bundles.rex OUTDIR [bank java python rust ga crexx]

## What is here, and whose it is

| Folder | Guest | Authors | Template pin |
|---|---|---|---|
| bank/ | native ooRexx µMI, Standard 16/40 (ooRexx under CPL 1.0) | ChatGPT (rexxos_micro_mi dev38 commissioning candidate); Codex's build | 2a79c7ff… |
| java/ | Java µMI dev47 (guest.elf f030960d…, built here from the published source with gcc 13.3 / binutils 2.42, identical to Muse's local build), with NetRexx's 42 runtime classes (NetRexx: ICU licence) and testdate.class | Muse (Muse Spark 1.3) | ee3b60d2… |
| python/ | CPython 3.13.5 µMI dev10 (CPython: PSF licence; licenses/ as delivered) | ChatGPT | fe17837f… |
| rust/ | the Rust µMI witness | Grok | b3c80fe2… |
| ga/ | GA µMI rexxos_umi_ga v0.1-dev2.1, built unchanged from the published package with its tests/build.sh (NASM 2.16.01, g++ 13.3, binutils 2.42; ga_umi.bin 20320 bytes, the size the package's own evidence records); ga_host is that package's host engine, the tests' oracle | architecture Tom Dyer; specification ChatGPT; engine and guest Claude (Opus 5.5), GA chat | 0867b24b… |
| crexx/ | cREXX µMI v0.1-dev6 (artifacts/guest.bin 748e4c33…) with its ten RXBIN fixtures (eight a*b programs, umitask.rxbin, strings.rxbin), its README, PROVENANCE and the musl and GCC runtime notices; cREXX upstream develop cdeee3f8, MIT (CREXX-LICENSE) | cREXX: Adrian Sutherland and contributors; the guest adapter: ChatGPT | 6b2aca81… |

Each folder keeps the README its owner delivered with it.

**dev3 (17 Dec 2026)** replaces two guests with their owners' newer published versions: the GA µMI dev2.1 (numeric and permutation genomes, seven built-in fitness functions, a halting wait) and the cREXX µMI dev6 (typed calls: named procedures, by-value .int and .string arguments). The other four guests and qemu-umi are dev2's, unchanged. rexxos_grid_emulator dev46 pins these two and needs dev3.

**dev2 adds `qemu-umi/`**: Muse's qemu-umi from the frozen baseline umi-baseline-2026-12-15. It is QEMU 8.2.2 cut to x86_64-softmmu, pc-i440fx only, with no USB. The binary (SHA-256 42cb90037605aff2…), its build script, umi.mak and BASELINE.md are as frozen. With it, Autobuild runs the µMI tests on the frozen baseline rather than on whatever QEMU the build host has. µMI BIOS 3 (Muse) is not here: it is published in umi_abi2_witness v0.1-dev4, and the parent pins it there.

## Tests

`tests/check_bundles.rex`:
- SHA256SUMS holds for every published file.
- All six bundles are made in a temporary folder, each template identical to its pin.
- dev2: qemu-umi is the frozen baseline's binary (42cb90037605aff2…).
- dev3: ga 0867b24b…, crexx 6b2aca81…; the other four unchanged.
