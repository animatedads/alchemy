# RexxOS Python µMI v0.1-dev4 — genuine native Expat and external ROM candidate
Architecture: Tom Dyer. Implementation: ChatGPT. BIOS 3 and reduced QEMU: Muse. 15 December 2026.

This increment qualifies a real native XML engine on the frozen BIOS 3/QEMU 8.2.2 baseline, independently of the ongoing CPython port. It includes a statically linked native diagnostic, a separately mapped fixed-address library candidate, and a genuine hosted CPython linked to the very same libexpat archive. Neither native guest runs Python yet.

## Reproduce
The exact native commissioning binaries are supplied, with Expat MIT notice in `licenses/`. Verify hashes before running. Do not substitute an unverified firmware, ELF or library. Use the separately supplied frozen platform bundle (not redistributed).

```
(cd commissioning && sha256sum -c SHA256SUMS)
python3 tests/expat_bios_check.py "$QEMU" "$BIOS" commissioning/expat-guest.bin
python3 tests/expat_bios_check.py "$QEMU" "$BIOS" commissioning/expat-rom-guest.bin --rom commissioning/expat-rom.bin --private commissioning/expat-private.bin
```

Build on x86-64 using GNU tools, pinned Expat 2.8.3 headers and static archive (Debian 2.8.3-1~deb13u1, see evidence/dev4/expat-inputs.sha256). Older Expat versions do not expose XML_SetHashSalt16Bytes. The hosted CPython profile requires the exact pinned CPython 3.13.5 artifacts and stdlib from dev3. Build from source in an isolated writable copy:

```
make expat-native expat-rom expat-python-check
```

The native archive is the distro PIC library, not a newly cross-compiled Expat source tree. No Linux loader, libc or kernel linked in either native guest. Native runtime implements bounded heap, C memory/string functions, unsigned conversion, single-activity errno and empty environment. Unsupported OS calls fail with ENOSYS; unexpected arc4random/debug-stdio/assert/stack faults terminate the diagnostic, not return fabricated success. Each fixture uses a parent-generated 16-byte entropy input (host os.urandom) with nonzero first eight bytes, sets the Expat hash salt explicitly and initializes a private compiler stack guard. Not a production entropy provisioning interface. Original archive was not compiled with the guest's no-red-zone flags; interrupts remain disabled, single activity, no general interrupt-enabled ABI claim. No general libc claim or source audit. `objdump` scan finds no syscall/sysenter/int 0x80 mnemonics, not a formal proof of native behavior.

## External prepared library candidate
See `docs/EXPAT-ROM2-WITNESS.md`. This is a fixed-address offline-resolved commissioning example of the ROM2 design, not existing ROM1 ET_DYN admission, not production ABI2, not a general loader. No runtime ELF relocations. The immutable 4 MiB mapping holds executable code and constants; separate private 8 MiB region holds prelinked data, BSS and a 4 MiB arena. The guest itself is about 2.3 KiB of boot/mailbox code and contains no Expat. Both mappings are additional QEMU pc-dimm slots. Guest page tables set ROM text R/X, constants R/NX and library state RW/NX; mailbox pages NX. The immutable code file is mapped by QEMU readonly/rom. No independent deliberate page-fault test or whole-guest W^X audit in this increment. Main guest retains the earlier broad boot mapping. Test runner uses fixed addresses and trusted local fixture bytes, not production manifest authority, named library lookup or dynamic admission. Per-library timestamped console routing remains outstanding.

## Results
* Static native Expat: 8/8 cases and 5/5 refusal checks, TCG, two waves of four. Native external ROM candidate: independently 8/8 and 5/5, same baseline. Reference compares exact event counts, FNV-1a event fingerprint, error codes and status to hosted pyexpat; fingerprint is a regression checksum, not security authentication. Fixtures: namespaces/attributes, UTF-16, malformed and empty XML, refused DTD, mixed text, 500000 bytes character data, 300 nested elements. DTD disabled; no external entity resolver. Heap fully released for each completed parse. Zero seed, wrong envelope, invalid length, wrong generation, wrong acknowledgement refused. Parent waits for exact QEMU exit before accepting snapshot. Main RAM template, shared ROM and private initial template byte-identical throughout. No cross-label sharing test; one test residency label only.
* Exact same CPython link inputs, before and after adding static Expat: 458 -> 409 strong unresolved names (not a native CPython link). Genuine frozen CPython plus static libexpat passes all 16 existing tests, no dynamic libexpat dependency; still Linux-hosted, uses libc/libm/zlib.
* Native guest Expat and external ROM ELF have zero unresolved symbols; external ELF has no runtime relocations. Source/ELF segment and artifact hashes in evidence/dev4 and commissioning. PSS is aggregate sampled QEMU process PSS, not guest RAM or a total system budget.

## Outstanding
Native CPython startup and remaining runtime closure, Python extension binding to ROM, actual common catalogue/admission and signed artifact identity, ooRexx wrapper, per-library logs, native platform entropy/time, KVM (not available in this container), production integration, and Autobuilder/Git submission. No native Python execution or security containment qualification claim.
