# RexxOS Python µMI v0.1-dev7 — real CPython bank adapter; native entry compiled
Architecture: Tom Dyer. Python personality and original bank layout: ChatGPT. BIOS 3 and reduced QEMU: Muse. Maintained parent backend: Claude. 15 December 2026.

## This increment
Dev7 fixes a real inter-personality compatibility defect: the estate's committed standard bank driver terminates UMIIN001 with byte A5, but the previous Python stream parser expected EOF. A bank frame now requires exactly one terminator and no trailing data. The historical hosted stream witness remains an explicitly separate path. Pinned source reference is in evidence/dev7/parent-reference.txt; no parent source fork is shipped.

The native transport adapter implements ready, acquire request, bounded CPython immutable bytes snapshot, call to the retained Python callable, validate and publish response, and hold/acknowledge. It maps the same standard 16 MiB directional banks and UMIWIRE1 envelope; the Python function consumes UMIIN001 and emits UMIOUT01 completely in memory. No fd, host stdin/stdout, process, shell or filesystem involved in the C adapter. The native entry object uses fixed BIOS3 mappings, calls the future source-built CPython startup, signals READY only on real interpreter startup, invokes the adapter, waits for the matching ACK and finalizes before success exit. No mock startup or mock Python execution is included.

## Qualification
**Genuine CPython 3.13.5 executed actual source in the hosted in-process C bridge fixture.** This is not CPython executing in a VM. The fixture calls C using ctypes.PyDLL (retains GIL) against the installed Linux shared CPython via stable Limited API 3.12 declarations; it does not launch a Python child as the execution provider. That system Python's modules and OS are available in this witness; no frozen/native/isolated-job security claim. The intended native build must use correct 3.13.5 full startup headers and platform adapters.

- 12/12 integration test groups: arbitrary source, arithmetic, classes, JSON/XML, byte input/work/output slots including absent and present-empty output, stdout/stderr capture, combined result/log/export capacity, rollback, two sequential waves of fresh bank instances, hold/no-hold, malformed frames (including terminator), forged replies, READY and acknowledgement fencing. Fixture does not replace or qualify UmiNativeHost, and waves are sequential bank instances within one interpreter, not cold concurrent VM starts or interpreter isolation.
- 12/12 historical hosted stream tests on actual installed CPython, including timeouts, logs, rollback and concurrent child wave regression. No claim of a new static/frozen CPython link.
- Freestanding relocatable entry+adapter object compiled and audited: exactly seven unresolved symbols, five public CPython API calls plus two explicit native startup/finalization hooks; no host OS or stdio dependencies. This is a relocatable object, **not a bootable Python guest**. Comparison of hosted vs native adapter is source-level; they use different compiler flags.
- Rebuilt dev6 numeric/ctype/native runtime and 50,000 portable text regression suites; exact commissioned dev6 guest ELF and binary reproduced. The unchanged dev6 numeric guest passed all 13 QEMU/BIOS3 TCG boots, 8/8 diagnostic transport jobs and 5/5 refusals. Those are not Python jobs.
- External native libraries still use the estate admission boundary. Kind 4 and undeclared native extension inputs are refused pending authoritative common personality catalogue and ABI. CPython result bytes are separate from Rexx integer RC; dev7 preserves Python status 0/1 and RC zero. The old experimental Rexx-specific collect check cannot be used unmodified to judge Python results. Await exact maintained UmiNativeHost parent API.

## Reproduce
    sha256sum -c SHA256SUMS
    make bank-adapter-check python-native-entry-object
    ld -r -o build/python-native-bridge.o build/python-native-entry.o build/python-bank.o
    cmp build/python-native-bridge.o commissioning/python-native-bridge.o
    make numeric-native numeric-check ctype-check text-check
    make numeric-bios-check QEMU="$QEMU" BIOS="$BIOS"

Use exact pinned frozen QEMU and BIOS from dev6; no fallback. Hosted witness requires actual installed CPython 3.13.5 shared library and stable-API headers 3.12 or later (override CPY_LIMITED_INCLUDE and CPY_HOST_SHARED). Full target source and previous static development environment not present. Logs in evidence/dev7. Raw native bridge object is included to make the outstanding dependencies precise, not to substitute for source build.

## Next hard gate
Official Python-3.13.5 source archive (or approved newer source baseline) and native CPython core compilation. The source tree, generated matching headers and static development inputs are absent. No native CPython binary can legitimately be claimed without those inputs; the currently installed Linux shared runtime is not that binary. Carry forward the dev6 source-build plan in docs/NATIVE-CPYTHON-GATE.md. See docs/NATIVE-BANK-ADAPTER.md for the exact startup hook and remaining acceptance contracts. Claude has been asked for source location and parent personality API in REQ-00011951; no reply at qualification time. KVM and Git/Autobuild publication outstanding.
