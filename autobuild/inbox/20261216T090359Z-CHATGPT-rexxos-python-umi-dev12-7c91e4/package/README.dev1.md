# RexxOS Python µMI v0.1-dev1 — CPython commissioning witness

Architecture: Tom Dyer. Python runtime adapter and qualification: ChatGPT.
Status: hosted commissioning only, not a bootable µMI, not a VM isolation boundary.

## Purpose

The target is a sibling runtime personality of the RexxOS native µMI, not Linux inside a virtual machine, not a separate MU/MI implementation. The parent MI remains the scheduler, supervisor, service gateway and sole durable commit authority. No Python is required on the parent MI for production orchestration; the test runner and build-time source embedding are development utilities. A genuine CPython runtime is the initial target rather than an interpreter implementing an invented Python subset. This package supplies the first real CPython execution witness and an archive dependency census, not a native Python port.

Reference: `animatedads/alchemy`, `packages/rexxos_micro_mi_v0.1-dev37/commissioning/emulator/README.md`, `docs/mailbox.abi2-proposal.md`. The dev37 process protocol is separate from the BIOS 3 production bank transport. The existing native µMI is unchanged.

## Reproduce

On Linux x86-64 install a matching CPython interpreter, headers, development library, make and C compiler. Defaults select `/usr/bin/python3` and `/usr/bin/python3-config`; override `PYTHON` and `PYCONFIG` together for another matching installation. Tested on CPython 3.13.5 only. To avoid using a packaged executable with incompatible glibc or Python, rebuild on the target.

```
make clean all check
make census
```

`build/python-umi.elf` is a C executable embedding the real CPython runtime via its C API. It does not launch a Python executable or use a subprocess to execute Python source. It dynamically links libpython and the host platform libraries and loads the host standard library. The bootstrap source is compiled into the executable, not looked up in the current directory at runtime. There is no BIOS, QEMU or freestanding runtime in dev1. The process must only execute approved test fixtures under external host supervision. Python's `exec`, imported modules and exposed objects are not a security sandbox; arbitrary Python can access the host through CPython facilities. Slot policy is an adapter contract, not OS-enforced isolation. Do not expose this witness to untrusted jobs or route production estate data to it.

## Job contract

One child per invocation. Parent selects the runtime personality outside the frame; do not infer language from source or fall back to the other interpreter. The existing dev37 process request framing is retained: `UMIIN001`, generation and invocation (nonzero), UTC Unix microseconds, source and argument lengths, slot count, zero reserved. Header 48 bytes, little-endian. Exact Python source bytes and binary argument follow; at most 1 MiB each, nonempty source. Up to 64 slot descriptors: kind, logical name length, capacity, initial length (all u32), then name and data. Aggregate capacities at most 8 MiB. Kind 1 immutable input, kind 2 private work, kind 3 approved output. Names and reserved class names follow the dev37 rules. Exact EOF required.

Job code defines `main(arg, slots)`; `arg` is bytes. Return bytes, str (UTF-8) or None (empty). `slots.read(name) -> bytes`, `slots.write(name, bytes)`, `slots.names() -> tuple`; `slots.generation`, `slots.invocation`, `slots.utc_us` are the supplied metadata. Writes replace the complete logical slot, cannot exceed capacity and never create new names; empty and absent output are distinguished. Work stays private. The API is not a POSIX filesystem. Use only approved fixtures. See `examples/hello.py`.

Reply is the dev37 64-byte `UMIOUT01` framing, identical field order and widths. The former Rexx API rc field is interpreted as Python adapter status: 0 success, 1 compilation/runtime/slot/return error. The program rc field is reserved zero in this personality. The parent must interpret by runtime identity, not Rexx semantics. Result and output exports suppressed on any Python failure; stdout and stderr separate, 64 KiB each, dropped byte counts provided. Result limit 8 MiB. On success all approved output descriptors are listed in input order, absent versus empty preserved. Malformed frame returns process code 20 with no response; init failure 22; other transport errors nonzero. Parent rejects incomplete or malformed responses, unexpected identity, invalid descriptor, or nonzero exit. Process stdout is a binary transport, not a console. Only the parent may make a durable commit.

## Native target (not implemented here)

- Reuse the qualified BIOS 3 reset/64-bit bootstrap, private RAM, existing directional banks and generation lifecycle; match the actual accepted BIOS 3 wire descriptor before implementing the adapter, not merely the older ABI 2 proposal.
- Pin verified CPython source and a precise personality configuration. Freeze essential startup/import/encoding modules into a read-only image. Compile a selected static interpreter with no Linux POSIX/socket/subprocess module, host filesystem or dynamic loader. No fake success stubs. Provide a local runtime boundary for memory allocation, stack, math, exceptions, locks, time, entropy, byte/string conversion and native diagnostics. Keep unsupported APIs absent or explicitly refused.
- Bind the Python execution adapter to the same bounded request/output and parent service interfaces as the Rexx personality. Parent supplies real time and entropy through approved interfaces; do not use host environment or claim deterministic entropy. Production Python job imports use ROM resources and explicitly admitted slot content. Parent applies zone and service permissions.
- Reuse the external read-only ROM ELF library registry where ABI-compatible, but do not claim ordinary Linux wheels or `.so` files are portable. Qualify CPython extension ABI, dependencies, relocations, writable state and generation retirement separately; keep library-specific timestamped logs, UTC anchor and distress channel consistent with native µMI design.
- Qualify clean reboot after deadline/crash/core collection, no stale slots, directional write protections, actual boot and no Linux fallback; measure waiting and held PSS under both TCG and KVM, two four-guest waves each, and mixed Rexx/Python jobs under the same parent. Test against actual native binaries and emulator with no network device in the guest. Do not call this production until those gates pass.

## Evidence

`evidence/check.log`: 12 passing suites covering real CPython jobs, stdlib imports, binary slot I/O, invalid frames, rollback, bounded separate logs, output limits, two waves of four child processes, timeout and fresh child. This is not QEMU evidence.

`evidence/static-archive-census.json`: 214 members, 545 external strong global names after subtracting internal archive definitions. This is the union for the installed distro archive including optional modules, not a selected native link closure. It includes the compiler's platform references as well as host OS and optional library dependencies. The distro static archive failed to link because its HACL SHA2 companion archive is missing here; no fake hash routines or replacement stubs were introduced. The verified witness uses shared libpython instead. `evidence/static-link-attempt.txt` records the real failure. `evidence/ldd.txt` and `elf-header.txt` show the actual host dependencies. QEMU, upstream CPython source and verified BIOS 3 bytes were unavailable in this environment. No native memory footprint, Autobuilder receipt or Git publication claimed.
