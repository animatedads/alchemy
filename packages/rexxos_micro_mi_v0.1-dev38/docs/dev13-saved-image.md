# Native startup image bridge — candidate

Architecture: Tom Dyer. Implementation: ChatGPT. Upstream pin: ooRexx r13938, Git 95125325c354ca3531956dd6ee9d11bb60217795, tree 83238e89c7d4966c9c27345e12ddcba829605bf9.

The upstream `MemoryObject::saveImage` writes `saveHandler.imageOffset` as a native `size_t` at offset zero and writes exactly that many bytes. `loadImage` reads the size, allocates an old-space buffer of that size, then reads the remaining bytes and reports the actual count. `restoreImage` performs object/behaviour relocation and virtual-function restoration. The native candidate retains those operations. It replaces only the two-argument `MemoryObject::loadImage` body in a scratch copy, rather than pretending a Linux filesystem exists. The three-argument filesystem overload and image-save path remain in source and may still contribute unresolved symbols. Do not treat this as a complete filesystem port.

Commissioning supplies an immutable, trusted, pinned-build LP64 little-endian `rexx.img` separately from any untrusted LOAD job payload. Parent verifies provenance, digest, architecture and revision before mapping. Native `bind_saved_image` accepts one image per clean lifetime; header equals exact byte extent, extent is >8 and <=64 MiB, returned view excludes the 8-byte header. The bridge allocates the total size using the real upstream old-space allocator and copies only the body. It does NOT validate the object graph, authenticate image bytes or restore objects itself. Never provision arbitrary job-supplied saved images; size framing is not a trust boundary. Fixture data are not real object images.

## Real-source qualification

On a clean pinned upstream checkout, with fresh out-of-tree CMake metadata:

    make clean all check eh-check
    cmake -S "$SOURCE" -B "$CONFIG" -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
    python3 tests/compile_upstream_bridge.py "$SOURCE" "$CONFIG/compile_commands.json" --all-shared --objects "$NATIVE_OBJECTS" --native-candidate
    python3 tests/native_link_census.py "$NATIVE_OBJECTS" "$LINK_REPORT"

`NATIVE_OBJECTS` and `LINK_REPORT` must not already exist. Native-candidate mode retains Linux-configured upstream headers and uses freestanding x86-64 code generation, no red zone, no PIE/PIC, SSE2/no AVX, exceptions and RTTI retained. It substitutes the pinned loadImage scratch source plus the established platform bridges; does not edit upstream. The real source compilation is not executed locally. The relocatable-link diagnostic combines genuine selected objects with actual native kernel support, then separately includes actual static compiler libraries. Reports duplicate definitions/link errors and unresolved symbols; no final executable or reachability claim. Archive hashes recorded. A result of zero unresolved would still not qualify the interpreter.

If a genuine saved image built from the pinned source with matching architecture is available, `build/saved-image-test /path/to/rexx.img` checks only framing and exact body copying. Record how it was built, file SHA-256 and byte length. Do not substitute a random or unverified installed image.

Current local boot images retain test-only fixtures and 2MiB heap. A real interpreter needs separately provisioned working memory, a native platform configuration, image commissioning and more unresolved services. No QEMU in this workspace. No changes to parent UmiHost or agreed mailbox ABI 1.
