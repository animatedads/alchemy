# RexxOS Python µMI v0.1-dev3 — frozen XML and private interpreter heap
Architecture: Tom Dyer. Implementation: ChatGPT. 15 December 2026.

Genuine CPython 3.13.5 static core, with 46 frozen standard-library resources (834099 bytes of marshal data). The XML capability is explicitly retained: built-in `_elementtree` and `pyexpat`, frozen `xml.etree.ElementTree` and supporting resources. No stdlib search path for the hosted fixture (`sys.path == []`). This is not a security sandbox, nor does it establish that no CPython or native library calls can reach host OS facilities. SHA2 is still absent in this profile; no dummy crypto. Host libexpat is used. CPython needs a source-level native port and freestanding libexpat/other dependencies before QEMU execution.

## Reproduce
Requires the matching genuine 3.13.5 interpreter archive, config, source stdlib and headers plus compiler, binutils, libexpat/zlib development libraries. See pinned input hashes in evidence/dev2 and frozen source/marshal hashes in evidence/dev3/frozen-manifest.tsv. Source and evidence package; no redistribution of the compiled CPython ELF. The dev2 guest diagnostic source remains intact. Build and run:

```
make frozen-check
make arena-check
make arena-probe
make native-boot
```

Frozen and arena profiles each pass 16 suites, including two waves of four genuine hosted Python jobs, XML parsing/serialization, namespace/attribute processing, UTF-16, exception rollback, slot bounds, logs and deadline recovery. The XML profile has 458 strong unresolved names in the selected relocatable link before host support libraries; entry and module registrations differ from dev2's 405-name reduced profile, so not a direct like-for-like difference. `sys.path == []` and named frozen/builtin module origins checked; no arbitrary OS access isolation claimed. The current hosted job frame remains dev37 (no A5 sentinel); the dev38 bank transport integration must deliberately adapt the frame, not silently accept incompatible profiles.

## Bounded memory

32 MiB aligned private arena supplied to all three CPython PyMem allocator domains (RAW/MEM/OBJ). Free-list search, alignment, splitting/coalescing, bounded sizes, realloc preserving old bytes on failure, zero-initialized calloc and overflow checks. Freestanding allocator object has no undefined symbols. A first linear physical-block scan was too slow; revised free list passes all 16 regression suites. 50,000 deterministic transitions pass ASan/UBSan, including exhaustion, overflow and coalescing. A genuine hosted job returns `45` using about 3.86 MiB peak allocated payload, with ~293 KiB still live after Py_FinalizeEx; process retirement reclaims this, no warm-generation reuse claim. A 40 MiB bytearray request produces MemoryError and returns `bounded`. Allocator statistics exclude metadata and direct native malloc/mmap outside PyMem; not a full guest memory limit. No claim about total CPython memory, native execution or safe adversarial allocator pointers.

## External libraries

See docs/ROM-LIBRARY-PERSONALITY.md: existing ROM1 admission and read-only mapping, proposed ROM2 closed native extensions, explicit frozen module catalogue, per-library logs, native API version and private mutable state. No new independent ELF loader. This is the design and qualification plan, not an implementation of external slot injection. The current XML link against host expat is an obvious candidate for future native library packaging. No actual ROM1/ROM2 execution by Python in this increment.

## Scope

No new QEMU or KVM qualification; previous dev2 diagnostic and baseline reference remain separate from actual hosted Python. No native CPython boot, no production ABI2, no estate-ready deployment, no Git or Autobuilder submission. Pinned upstream source tree still needed to replace POSIX-dependent initialization and remaining libc/OS paths. The local shell could not download it or the common ROM source (network DNS unavailable); the ROM1 source and ROM2 proposal were read via GitHub connector. No claims of security containment.
