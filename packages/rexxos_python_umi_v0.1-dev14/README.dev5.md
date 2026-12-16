# RexxOS Python µMI v0.1-dev5 — native portable byte/wide-character runtime
Architecture: Tom Dyer. Implementation: ChatGPT. BIOS 3 and reduced QEMU: Muse. 15 December 2026.

This increment provides 35 real C ABI functions needed by the existing CPython 3.13.5 static closure. Byte memory, narrow and wide string operations, reentrant tokenization, fixed C-locale wide collation and six checked memory/string entry points are implemented without libc, OS calls or heap allocation. Checked bounds violations trap rather than pretending success. Wide character ABI is 32-bit signed wchar_t on x86-64; no general Unicode locale support, multibyte conversion, numeric parsing or locale configuration is claimed. The compiled adapter has no undefined symbols. The routines are candidates for common native platform services across Rexx, Python and future JVM personalities. The existing Expat-specific runtime remains separately linked; no common estate integration claim.

## Reproduce
Use verified dev3 CPython and dev4 Expat archives/headers, GNU x86-64 toolchain, and separately supplied frozen QEMU/BIOS bundle. No Python source changes or new upstream interpreter build. On a private copy:

```
sha256sum -c SHA256SUMS
make text-check text-native text-python-check text-closure
cmp build/text-guest.bin commissioning/text-guest.bin
python3 tests/text_bios_check.py "$QEMU" "$BIOS" commissioning/text-guest.bin
python3 tests/expat_bios_check.py "$QEMU" "$BIOS" commissioning/expat-rom-guest.bin --rom commissioning/expat-rom.bin --private commissioning/expat-private.bin
```

## Evidence
* Exact same relocatable closure inputs as dev4, verified name-set equality: 409 -> 374 undefined strong symbol names (35 resolved, no new names). Link census only, not complete native Python. `evidence/dev5/resolved-symbols.txt` enumerates them. The baseline includes `_GLOBAL_OFFSET_TABLE_`, a linker-managed reference, consistently counted in both measurements.
* Hosted differential test: rename the exact freestanding object symbols using objcopy to compare with glibc in the same process; 50,000 generated suites, six positive checked-copy cases and six deliberate overflow traps (SIGILL). No sanitizer claim for this specific test. Actual native guest links the unrenamed object; no host libraries. 13 boots execute 1,000 native selftest iterations before readiness, 8/8 diagnostic jobs and 5/5 transport refusals, TCG, immutable template verified. `T` debug marker proves completion of the native test in every boot, checked by wrapper. These are text runtime tests, not Python interpreter jobs. No native fault-handler qualification: checked-copy trap is fail-stop and guest supervisor must handle a fault.
* Hosted genuine CPython static core with native text layer and static Expat: 16/16 existing frozen tests (C locale), including XML. Host libc/libm/zlib and operating system still used for other calls. This is not an isolation boundary or proof every internal libc caller uses our implementations.
* Existing exact externally mapped Expat binary: 8/8 XML cases and 5/5 transport refusals under frozen QEMU and BIOS 3, immutable ROM/private templates verified. Native text layer is not linked into that unchanged binary. The TCG text test emits a benign-for-this-test warning about missing kvmvapic.bin in the frozen bundle; all expected exit statuses and markers matched. KVM not available locally.

## Remaining
374 unresolved names in controlled closure, including CPython startup environment, pthread/TLS and scheduler, signal semantics, file and stream adapters, C23 numeric conversions, floating-point math, entropy/time, dynamic loader replacement, and OS-only modules to exclude or rebuild. Need genuine CPython source build for native ABI (prebuilt Linux archive alone does not establish interrupt safety or ABI suitability). Still no actual bare-metal Python execution, production ROM2, general library catalogue, per-library timestamped logs, mixed-language pool, KVM or Git/Autobuilder publication. The common parent/BIOS/fabric remains the target, not a separate Python operating system.
