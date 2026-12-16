# External Expat commissioning profile
Architecture Tom Dyer; implementation ChatGPT. Candidate only.

The existing common ROM1 contract rejects imports, mutable storage, BSS, TLS and dynamic relocations. Expat has private state and is not a ROM1 library. This experiment implements a concrete fixed-address ROM2-style split, not a new general loader or an amendment to the accepted common ABI. The parent must prepare exact closed libraries and provision separate generation-private state before boot.

| Resource | GPA | Capacity | Intended mapping |
|---|---|---:|---|
| Main immutable template/private CoW RAM | 0 | 40 MiB | Existing boot |
| DOWN | 0x100000000 | 16 MiB | R/NX guest, parent writer |
| UP | 0x101000000 | 16 MiB | RW/NX guest, parent reader |
| Expat code | 0x102000000 | 2 MiB | R/X |
| Expat constants | 0x102200000 | 2 MiB | R/NX |
| Private initialized data, GOT, BSS and heap | 0x103000000 | 8 MiB | RW/NX |

`expat-rom.elf` is offline-linked ET_EXEC at fixed addresses, with three load segments and no unresolved names or relocations. `objcopy` produces the external immutable and private initial-state images. Exact entry is `umi_expat_run` at 0x102000000. ABI1 entry from `native/expat_library.h` takes a version, trusted seed, read-only XML address/length, and private result pointer. Caller checks returned status. Neither job nor host frame supplies arbitrary function addresses. The parent uses fresh state backing per generation; no shared mutable data; no hot replacement. A different version or residency label must get separate immutable backing according to common policy. This witness assumes trusted compilation and fixed mapping; no claim of protection from a malicious privileged native module.

Mailbox uses dev38 bank readiness/hold/ack framing but deliberately distinct `PYXML001` envelope, not UMIWIRE1 and not a normal Python job. DOWN bulk is 16 bytes host-generated test entropy then XML (0..1 MiB). UP bulk is exactly 48 bytes: `XMLRES01`, status u32 (0 accepted,1 parse error,2 DTD refused), error u32 (Expat error enum), FNV-1a64 event fingerprint, element/attribute/maxdepth/textbytes each u32, peak arena allocated payload u64. Error replies contain no partial event data. QEMU exit 33 required for valid response; wrong input/ack exit 35. Parent reads final output after exit. Host runner is Python test tooling, not an estate parent implementation.

R/X and R/NX page-table settings follow the 2 MiB page layout, CR0.WP and EFER.NXE. QEMU ROM backing protects code separately. Direct negative CPU page-fault verification, arbitrary mapping discovery, admission and relocation validation, approved external log callbacks, multi-library composition and binding to CPython/ooRexx remain required. In particular Python's normal `pyexpat` module is not yet invoking this external bank; the hosted witness uses a static link with the same genuine Expat archive.
