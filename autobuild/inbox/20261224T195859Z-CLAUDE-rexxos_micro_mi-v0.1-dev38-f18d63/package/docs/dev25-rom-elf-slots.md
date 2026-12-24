# Dev25 — external ROM ELF slots (ROM1)

Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI: Claude.

The standard interpreter personality does not include every native engine. The
parent provisions a job-specific list of approved ELF modules and class files.
This first increment implements a restricted ELF admission and native registry
adapter, plus real execution fixtures. It does not implement QEMU slot mapping,
a general-purpose dynamic loader, Foreign Runtime FFI, or OpenSSL/SQLite ports.

## Ownership and lifecycle

Logical catalogue: `elf/<library-name>` (not a host path). Provision at clean
generation startup before any package or job runs. Parent selects exact artifact
version, expected hash, architecture, required export names, signature/provenance,
residency and resource policy. Manifest is trusted parent metadata, not RUN data.
No arbitrary upload-to-execute path. Different library sets are different
personalities; replace the generation rather than hot-unload a library whose
addresses may still be retained. Parent admission and hypervisor mapping are
not supplied by this adapter. The parent must verify the exact mapped bytes,
not merely a file name, and prevent replacement/writes for the generation.

Map loadable code R/X and constants R/NX. Never W/X. Preserve the exact file
layout required by ROM1 (p_offset = p_vaddr). Library file and manifest are
immutable; private work memory belongs to the guest. Metadata may be read from
the immutable file backing. Page-granular permissions apply. Image sharing is
per parent MI and exact residency label; never share mutable state or deduplicate
between labels. No new mailbox offsets or physical addresses are assigned here.

## ROM1 admission

ELF64 little endian x86-64 ET_DYN, SysV OSABI, no entry point; two PT_LOAD
segments (R and RX), one read-only PT_DYNAMIC, page-aligned nonoverlapping load
pages, no writable segments, p_filesz = p_memsz. The conventional SysV hash,
dynamic symbol and string tables and five matching metadata-only dynamic tags
are supported. Reject imports (including weak), relocations, TLS, init/fini,
IFUNC, writable sections, BSS and external dependencies. Exported symbols are
defined default-visible global functions inside the RX range, and the trusted
manifest chooses which names are registered. The validator is a structural
profile check, not a proof of native machine-code behaviour, code provenance or
an independent sandbox. Trusted compilation must also honor the µMI ABI (no
red-zone dependence for real guest calls, no OS syscalls, no unauthorized I/O,
no exception unwinding across a ROM1 boundary, no unavailable CPU extensions).
Initial bounds: 32 ROM modules, 32 exposed functions/module, 64 MiB file/module,
128 combined library names, 128 section headers, 4096 dynamic symbols. Capacity
and total mapped footprint must also be budgeted by the parent. `inspect_rom`
never executes code. `bind_rom_libraries` merges the generation's existing static
catalogue with explicitly admitted ROM entries, once; `SysLibrary` lookup is
unchanged. Export tables and backing must live through the generation.

## ROM2 design, not implemented

For useful engines such as OpenSSL and SQLite, build a µMI-compatible package
with a closed dependency set and a declared runtime ABI. Parent-side build/link
preparation should resolve required relocations against that closed set, with
code and read-only data sealed before execution; mutable globals, BSS, library
contexts and allocations must be private. Only approved native runtime services
(e.g. heap, slot I/O, calendar time and explicitly authorized entropy) are
available, not Linux libc's host OS services or arbitrary loader search. Standard
Linux `.so` files are not assumed compatible even if all code is statically
linked: direct OS dependencies remain possible. No default TLS/network stack
or host key access is introduced. Long-lived estate keys remain parent-owned;
job-provisioned crypto code may process its authorized data. Foreign Runtime's
native call/marshalling ABI, package descriptors and class wrappers need separate
integration and qualification against this registry. No stock libcrypto or
SQLite execution is claimed. No OS-level isolation between native modules within
one µMI; every admitted module must be trusted for that guest's execution scope.

## Qualification

`make native-rom-check UPSTREAM=/path/to/verified-r13938`

Builds two real PIC ET_DYN ELF libraries from local fixture C, one with two
exports and one with one. Each has no dynamic relocations or imports and no
writable loadable segments. Hosted ASan/UBSan harness maps the exact library files
read-only, enables execution only on their code pages, checks registration via
actual upstream SysLibrary declaration, calls three ROM functions 10000 times
per routine (accumulate called twice per iteration for separate private state),
and checks the existing static registry. The standalone no-libc test embeds the
same immutable ELF bytes in its executable's RX section as a test fixture;
this is not an external QEMU mapping or full guest boot. Both tests reject
truncated/malformed/unsupported inputs, missing exports and duplicate modules.
File hashes unchanged after tests. The ordinary dynamically linked incompatible
fixture is rejected; the optional local audit of stock libcrypto, libssl and
SQLite is inspection only and rejects each. See evidence/dev25. Existing `make
-j4 all check` and `make eh-check` pass. No upstream interpreter recompilation or
link census in this increment; dev24's 74 strong unresolved is the last census.
