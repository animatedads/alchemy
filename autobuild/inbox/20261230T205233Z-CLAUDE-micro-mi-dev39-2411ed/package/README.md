# RexxOS micro MI v0.1-dev39: a frame of 14 MiB each way

Architecture: Tom Dyer (30 Dec 2026: "Need bigger grid transfer for up and down paths"). Native guest: ChatGPT. This version's change and this text: Claude (Opus 5.6), grid chat, because Tom said that the other chats are busy.

The program was limited to 1 MiB, the argument to 1 MiB and a frame to 8 MiB. Now the frame is the only limit, 14 MiB down and 14 MiB up: the bank of 16 MiB less its 2 MiB of headers.

- `commissioning/emulator/runner.cpp`: program, argument and INPUT slots are used where they arrive (`take`); the buffers of 1 MiB are gone and the image is 2 MiB smaller. A result may have 14 MiB.
- WORK and OUTPUT slots have 8 MiB together, as before. Where the parent gives a heap (`UMICFG01`), the built-in heap of 16 MiB is free and holds them.
- `commissioning/bank/`: the QEMU adapter and its build tool, until now only on a branch. Addresses, headers and order of publication are unchanged.
- `commissioning/emulator/build.sh`: `-U_FORTIFY_SOURCE`, without which Ubuntu's g++ does not link it.

The interpreter archive is dev38's, byte for byte. Checks: `commissioning/emulator/test_runner.py` (dev38's cases, and 13.5 MB down in one frame, 13 MiB up); on the QEMU guest `tests/unit_umi_big.rex` of rexxos_grid_emulator dev70.

# RexxOS micro MI v0.1-dev38 — optimized native interpreter and configurable µMI resources

Dev36: fixed-C-locale binary64 `strtod`, deterministic legacy `rand`/`srand`, synthetic local `getpid`, optional measured CPU accounting `clock`. `make native-process-check` and `make -j4 all check eh-check` pass. Controlled dev35 combined objects: 16 -> 11 strong undefined, eight weak unchanged. See `docs/dev36-native-numeric-process.md` and `evidence/dev36/`.

Dev35: native bounded formatted C I/O, exact binary64 general formatting, pointer scan and activity-local log integration. `make native-stdio-route-check UPSTREAM=/verified/r13938` and `make -j4 all check eh-check` pass. Controlled dev34 objects: 26 -> 16 strong undefined, eight weak unchanged. See `docs/dev35-native-stdio.md` and `evidence/dev35/`.
Architecture: Tom Dyer. Native guest implementation: ChatGPT.

Native instance setup, private environment snapshots and external dispatch. `make native-instance-check UPSTREAM=/verified/r13938` passes 1000 ASan/UBSan and 1000 static no-libc policy/snapshot suites; production adapter compiles. Both controlled relocatable links against original dev32 combined objects + updated lifecycle/instance adapters reduce 37 -> 26 strong undefined, 8 weak unchanged. No new symbols. `make -j4 all check eh-check` passed. Full interpreter execution and production ABI2 remain outstanding. See docs/dev34-native-instance.md and evidence/dev34.

# RexxOS micro MI v0.1-dev33
Architecture: Tom Dyer. Native guest implementation: ChatGPT.

Private bounded environment and native process identity/lifecycle hooks against genuine r13938 declarations. 1000 ASan/UBSan +1000 static no-libc suites PASS; kernel and EH regressions PASS. Controlled dev32 combined objects 48 -> 37 strong unresolved, eight weak unchanged; no fresh upstream compile or final native interpreter run. `make native-lifecycle-check UPSTREAM=/verified/r13938`. See docs/dev33-native-lifecycle.md and evidence/dev33. Reset integration and upstream VALUE error reporting remain open.

# RexxOS micro MI v0.1-dev32
Architecture: Tom Dyer. Native guest implementation: ChatGPT.

Seven native TreeFinder methods, real upstream common search and fixture result callbacks. 1000 ASan/UBSan and 1000 standalone static no-libc suites PASS, previous file/name/iterator and kernel/EH regressions PASS. Controlled 55 -> 48 strong unresolved; 8 weak unchanged. No fresh 203-unit compile or actual interpreter run. `make native-tree-check UPSTREAM=/verified/r13938`. See docs/dev32-virtual-tree.md and evidence/dev32.

# RexxOS micro MI v0.1-dev31
Architecture: Tom Dyer. Native guest implementation: ChatGPT.

Virtual slot enumeration against actual r13938 SysFileIterator declarations.
1000 ASan/UBSan and 1000 static no-libc suites PASS, previous names/slots/catalog/resource and kernel/EH regressions PASS. Controlled 60 -> 55 strong unresolved, eight weak unchanged; original 203 upstream objects reused. No host filesystem. Full SysFileTree formatting, real interpreter and ABI2 integration, and publication remain outstanding. `make native-iterator-check UPSTREAM=/verified/r13938`. See docs/dev31-virtual-iterator.md and evidence/dev31.

# RexxOS micro MI v0.1-dev29

Five native Alarm/Ticker methods against genuine r13938 declarations; 1000 UBSan and 1000 no-libc suites PASS, prior kernel and exception checks PASS. Controlled dev28 combined objects 67 -> 62 strong undefined, 8 weak unchanged. `make native-timers-check UPSTREAM=/path/to/verified-r13938`; see docs/dev29-native-timers.md and evidence/dev29. No actual interpreter execution, production reset, QEMU or publication claim.

# RexxOS micro MI v0.1-dev28

Fixed C locale, binary64 floor, tokenisation, native error catalogue and genuine typed SysVersion/SysGetErrorText routines. 10000 UBSan + 10000 static no-libc suites, 200000 generated binary64 differential samples (finite values compared), current kernel and personality/slot/queue/macro/semaphore regressions PASS. Controlled same 203 objects 74 -> 67 strong undefined, 8 weak unchanged. See docs/dev28-native-ctext.md. No full native interpreter execution or publication claim.

# RexxOS micro MI v0.1-dev27
Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI/UmiHost/RTO pool: Claude.

Activity-local library console scopes, a native scheduler-clock adapter and bounded formatted console output. Two real ROM libraries and genuine SysFile writes exercise 1,000 nested/interleaved lifecycles per UBSan and static no-libc environment: 6,000 library records and 2,000 job records each. `make native-console-route-check UPSTREAM=/path/to/verified-r13938` and kernel, exception, semaphore, queue and log regressions pass. See docs/dev27-console-route.md for supported format subset and integration boundaries. No general libc printf/FILE ABI, real QEMU or Foreign Runtime invocation, new interpreter census or publication claim.

# RexxOS micro MI v0.1-dev26
Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI/UmiHost/RTO pool: Claude.

Per-library timestamped console log slots. Two real ROM1 ELF fixtures emit through an explicit callback into independent bounded slots with invocation identity, monotonic timestamps, stream and sequence. 20000 timestamped records per ASan/UBSan and no-libc environment plus retention/overflow tests. `make native-rom-check UPSTREAM=/path/to/verified-r13938`; `make -j4 all check`; `make eh-check` PASS. See docs/dev26-library-logs.md. Clock callback is test-controlled; parent UTC anchor, ordinary library stdio/FFI and wire export still outstanding. Last interpreter census unchanged (74 strong unresolved). No native interpreter/QEMU or Autobuilder publication claim.

# RexxOS micro MI v0.1-dev25
Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI/UmiHost/RTO pool: Claude.

External ROM ELF library slots, first native admission/registry profile. Two actual self-contained PIC `.so` fixtures execute through the existing SysLibrary catalogue in ASan/UBSan and static no-libc tests. 10000 iterations per environment; caller-owned state; immutable backing unchanged; malformed profiles and incompatible Linux libraries rejected. See docs/dev25-rom-elf-slots.md for the ROM1 contract, limitations, and ROM2 proposal. `make native-rom-check UPSTREAM=/path/to/verified-r13938`. Kernel `make -j4 all check`, `make eh-check` pass. No external QEMU mapping, real OpenSSL/SQLite execution, Foreign Runtime FFI or final native interpreter execution. Last interpreter census remains dev24's 74 strong undefined, eight weak; no new census performed. No Autobuilder receipt.

# RexxOS micro MI v0.1-dev24
Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI/UmiHost/RTO pool: Claude.

Dev24 implements all 11 retained portable SysUtils semaphore routines using the existing cooperative runtime. 1000 UBSan and 1000 static no-libc typed-entry suites PASS, prior regression targets PASS. Controlled relocatable links: 85 -> 74 strong undefined, eight weak unchanged. See docs/dev24-local-semaphores.md for explicit native semantics, limits, test reproduction and integration limitations. No host semaphore support, no cross-µMI locks, no native interpreter execution claim.

# RexxOS micro MI v0.1-dev23
Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI/UmiHost/RTO pool: Claude.

Standard personality adds genuine upstream regex (1000 static no-libc automaton suites PASS), unchanged JSON and LogicalWrapper class resources, and a cross-platform-only RexxUtil registration profile. Both combined relocatable links PASS; strong undefined 89 -> 85, eight weak unchanged. JSON execution, final native interpreter, package activation and production mapping remain outstanding. See docs/dev23-personality.md.

# RexxOS micro MI v0.1-dev22
Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI/UmiHost/RTO pool: Claude.

Dev22 removes ten unused UNIX-specific RexxUtil registrations at build time. Both controlled relocatable links pass; 99 -> 89 strong unresolved, eight weak unchanged. No stub implementations. See docs/dev22-native-rexxutil.md for the reproducible native profile build and link comparison. Saved-image compatibility remains unqualified.

## Previous adapter build instructions
# RexxOS micro MI v0.1-dev21
Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI/UmiHost/RTO pool: Claude.

Dev21 extends virtual file slots with logical class/package names, invocation reset/stale stream rejection and distinct µMI and job log slot sets. Read docs/dev21-names-and-logs.md for the contract, initial limits and outstanding integration. Prior documentation/evidence retained.

## Reproduce
```
make native-logs-check UPSTREAM=/absolute/path/to/verified-r13938
make -j4 all check eh-check native-queue-check native-macro-check UPSTREAM=/absolute/path/to/verified-r13938
python3 tests/native_link_census.py /path/to/verified-203-objects /new/control-dir --native-macro
python3 tests/native_link_census.py /path/to/verified-203-objects /new/candidate-dir --native-names
```
Local results in evidence/dev21. Name/reset 10000 suites per environment, search path 1000 hosted suites, distinct log lifecycle 1000 suites per environment; regressions pass. Relocatable strong undefined 110 -> 99; 8 weak unchanged. Used identical previously compiled genuine upstream objects, not a fresh compile. New log set is direct adapter, not production guest transport. Native interpreter execution, production ABI2 and Autobuilder publication outstanding.

## v0.1-dev30 — generation-bound UTC calendar

Architecture: Tom Dyer. Native µMI implementation and qualification: ChatGPT.

`NativeCalendar` binds a parent-provisioned UTC Unix microsecond anchor to the
active generation's monotonic scheduler clock. The parent must establish a
valid corresponding clock sample before enabling the interpreter; no host RTC,
localtime, time-zone database, network clock or invented epoch is used. The
initial calendar policy is UTC (offset 0), proleptic Gregorian years 1–9999,
POSIX seconds (no representation of leap seconds). All arithmetic is bounded;
clock rollback, missing anchor, and overflow are refused. No in-generation
wall-clock adjustment or resynchronization. A generation-retirement caller
must quiesce activities before unbinding. The caller remains responsible for
physical generation isolation and anchor authenticity.

`SystemInterpreter::getCurrentTime` uses the genuine `RexxDateTime` fields.
The upstream activation marks the returned timestamp valid unconditionally;
therefore a missing/invalid anchor traps instead of returning false calendar
information. `time()` returns Unix seconds (floor for pre-epoch fractions),
or -1 when unavailable, leaving an output pointer unchanged on failure.
The C `clock()` function is intentionally not implemented: process CPU time
must not be silently substituted with elapsed scheduler time. Actual QEMU
calibration and parent boot descriptor time provisioning are still needed.

Qualification: `make native-calendar-check UPSTREAM=/verified/r13938`.
100,000 generated Gregorian samples in each of UBSan (host `gmtime_r`
comparison) and static no-libc execution. Both use the actual upstream
`RexxDateTime.cpp` implementation and check its `getUnixTime()` conversion.
The initial static test exposed a missing constructor walk in the probe,
not a calendar arithmetic defect; the corrected probe executes its init
array before tests. The production boot must do the same. Test clock is
controlled; no actual QEMU calendar claim. `make -j4 all check eh-check`
passed. Controlled identical dev29 combined objects with the two new adapter
objects: strong references 78->76 before compiler archives, 62->60 after;
8 weak after archives unchanged, no new names. No fresh 203-object compilation
or final native interpreter link. Other adapter tests were not rerun. Full
Rexx DATE/TIME clauses, boot binding, log UTC correlation, CPU accounting,
ABI2 integration and Autobuilder intake remain outstanding.

Evidence: `evidence/dev30/`. Full census option `--native-calendar` requires
building the new target first; the upstream date object is already part of
the 203 interpreter objects, so the test-only date object is not added again.

## dev37 — first genuine static native interpreter execution

The three commissioning witnesses link the exact previously qualified dev36 combined object against the new `NativeBoundary` and a dedicated static test entry. No host C library or dynamic loader is linked. The Linux kernel only maps the ELF and supports the test entry's diagnostic write and exit syscalls; the interpreter itself receives bounded native resources and adapters. This is **not** a bootable µMI or an ABI2 execution qualification.

On x86-64 Linux, verify and execute the supplied witnesses (each starts a new private generation):

```
sha256sum -c commissioning/witnesses.sha256
./commissioning/witnesses/native-core.elf
./commissioning/witnesses/native-personality.elf
./commissioning/witnesses/native-json.elf
```

Re-link using the pinned r13938 upstream headers and exact packaged combined object:

```
make native-full-check UPSTREAM=/absolute/path/to/verified-r13938
make -j4 all check eh-check
```

The combined object is included to make this specific experiment reproducible without re-running the 203-unit compilation; a fresh whole-source build is a separate qualification requirement. See the earlier source inventory, `tests/compile_upstream_bridge.py`, `tests/native_link_census.py` and prior evidence for the compilation and adapter lineage. It contains upstream ooRexx and GCC runtime code; consult the upstream source/license and compiler runtime license (GCC Runtime Library Exception). Upstream sources are the pinned source archive identified by `evidence/dev14/source-archive.sha256` and vendor/class notices supplied with the corresponding source. `evidence/dev37` records the exact outcomes.

Results: core and personality return 42; the unchanged upstream JSON suite reports 284/284, no failures, with the external XSLT checks skipped. Temporary file slots are explicitly provisioned; there is no `/tmp` directory on the guest. `getentropy` refuses absent/failed providers without changing caller bytes, `arc4random` traps on failure, and residual compiler file descriptor operations refuse all calls. Entropy test uses deterministic fixture only after interpreter return. A production trusted entropy source and termination/fencing sink, real time anchor and QEMU/ABI2 integration are outstanding. The witness deliberately runs one invocation per process; no multi-job isolation claim. Boot targets remain the previous bootstrap.

### Dev37 emulator commissioning addendum

`commissioning/emulator/README.md` defines the process-based in-box transport. `commissioning/emulator/native-emulator.elf` executes real provisioned work items; standard JSON, regex, class resources and private slot I/O are qualified. `integration.json` declares the Autobuilder acceptance test. The dev37 interpreter object and three original witnesses are byte-identical to the original archive. Not production ABI2 or QEMU.

### Git delivery
Large files are each independently gzip-compressed as ordinary Git files, with exact uncompressed SHA-256 hashes in `commissioning/prepare-binaries.sh`. Run `sh commissioning/prepare-binaries.sh` in an isolated installed package copy before using the emulator ELF. `sh commissioning/autobuild-test.sh` verifies and restores them in a temporary work copy. No split archive or external fetch is required.
## dev38 — optimized interpreter and parent-selected µMI resources

The 203 pinned r13938 interpreter translation units are rebuilt with `-O2`. The optimized aggregate is `commissioning/dev38-compiler-archives.o`; `nm -C` confirms `ObjectHeader::isObjectLive` is folded into callers. A narrowed native `SysRexxUtilFunctions.h` profile keeps unsupported host-only SysUtil operations out of the µMI image.

`commissioning/emulator/runner.cpp` now reads the optional 64-byte `UMICFG01` record at `0x27ff000`. The parent can choose a heap range inside guest RAM (bounded to 1 GiB) and inject up to 16 static libraries through a checked table. The default 64 MiB heap and built-in regex library stay in effect when no matching record is present. The record follows the layout in REQ-00015067.

Validation: the actual native interpreter and JSON suite pass (284/284), the six-worker process transport passes all existing cases, and the complete native adapter suite passes. See `evidence/dev38/qualification.txt`. No QEMU execution of the new record or crypto signature is claimed; those still need qualification against the parent-composed µMI template. Archive and ELF hashes are recorded there and in their adjacent checksum files.
