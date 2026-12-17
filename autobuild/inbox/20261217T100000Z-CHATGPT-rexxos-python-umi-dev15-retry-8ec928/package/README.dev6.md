# RexxOS Python µMI v0.1-dev6 — portable numeric and shared estate runtime
Architecture: Tom Dyer. Python µMI and original bank layout: ChatGPT. BIOS 3 and reduced QEMU: Muse. Common parent backend: Claude. 15 December 2026.

## Status
This is a native runtime commissioning increment, **not native CPython execution**. It adds real LP64 C/C23 integer conversions, GNU C-locale classification tables and binary64 decomposition/rounding primitives. It also builds the exact existing estate dev37 NativeStdio and NativeProcess sources in the same BIOS3 guest, with explicit binding of console/CPU-accounting test sinks. No copy of the common parent has been created or changed. The old PYBOOT01 diagnostic runner is used solely for component dry commissioning, not as a production parent or genuine Python job qualification.

## Results
* 409,048 direct comparisons of integer value, end pointer and errno with glibc, incl. C23 binary prefixes, legacy octal/hex, invalid bases, overflow and signed/unsigned boundaries.
* 700,882 bit-exact binary64 value comparisons for floor, ceil, trunc, round, copysign, modf and frexp, incl. signed zero, subnormals, infinity and quiet NaNs. Signaling NaNs excluded; floating environment/exception flags and non-default rounding environment are not qualified.
* 1,152 exact native GNU C-locale table entries vs glibc (all 384 indices, each of classification/lower/upper). Generated tables reproduce byte-identically. Single-locale, single-context errno and locator storage; no threaded/TLS claim.
* 50,000 dev5 portable text regression suites and twelve checked-copy positive/negative cases pass.
* Frozen QEMU 8.2.2 binary sha256 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9, BIOS 3 sha256 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260, 40 MiB CoW template and 16 MiB DOWN/UP. 13 independent boots, each 1,000 numeric suites and estate source binding/console checks before readiness; 8/8 transport jobs and 5/5 refusals; template unchanged. TCG only. An absent unused kvmvapic option ROM warning is expected.
* Pinned NativeStdio formats, bounded capture, stdout/stderr distinction, refusal of unsupported format/oversized write; synthetic PID, deterministic non-cryptographic legacy PRNG, and CPU counter binding and fail-stop behavior verified. This is a real code reuse witness, not a complete stdio or clock implementation for CPython. Test sink is guest-private; production routing must use common platform logs. Snapshot inputs under estate/dev37 have exact Git blob IDs in GIT-BLOBS.txt; upstream remains authoritative.
* Existing external Expat ROM2 diagnostic: 8/8 XML cases, 5/5 refused cases; unchanged ROM/private templates. No Python execution in this test.
* Clean build produces byte-identical 41,016-byte flat native numeric guest and 50,264-byte ELF; no undefined guest symbols.

## Link accounting
The measured dev5 CPython closure was 374 unresolved strong names. Intersection with the actual new compiled definitions is 21 names: 11 numeric/errno, 3 ctype, 5 shared stdio and 2 shared process. Thus 353 remain in the *projected name census*; this is not a fresh CPython relocatable link or evidence of semantic usability. The GNU C23 checked formatted-I/O symbols and many OS-configured CPython references remain outside the profile. The new source does not get linked into host CPython, since replacing host TLS errno with a guest-global value would be incorrect.

## Reproduce
From this directory: 
```
sha256sum -c SHA256SUMS
make numeric-native numeric-check ctype-check text-check
cmp build/numeric-guest.bin commissioning/numeric-guest.bin
cmp build/numeric-guest.elf commissioning/numeric-guest.elf
make numeric-bios-check QEMU="$QEMU" BIOS="$BIOS"
python3 tests/expat_bios_check.py "$QEMU" "$BIOS" commissioning/expat-rom-guest.bin --rom commissioning/expat-rom.bin --private commissioning/expat-private.bin
```
Use the pinned binaries above, no fallback. GCC 14.2 / binutils / glibc 2.41 test oracle. See evidence/dev6 for full logs. Existing hosted CPython/Expat witnesses from earlier releases are preserved but not re-run here.

## Native CPython execution gate
This environment no longer contains the genuine CPython 3.13.5 source, development headers, static archive, or matching configuration used in previous hosted stages. Only the installed Linux shared library is present. Do not link or claim a Linux shared-object interpreter as a native uMI. The required source package and exact common UmiNativeHost personality API have been requested from Claude (REQ-00011951). See docs/NATIVE-CPYTHON-GATE.md. Next milestone is a source-built CPython core with a native ABI, booting and processing actual general source in the common UMIIN001/UMIOUT01 wire contract. No separate parent, no method-menu substitute. KVM and Git/Autobuild publication remain outstanding.
