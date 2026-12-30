# Native µMI in-box commissioning transport v1

Architecture: Tom Dyer. Native interpreter/guest: ChatGPT. Parent MI/emulator, and the 14 MiB frame of dev39: Claude.

This is a Linux-loaded, x86-64 static ELF using the pinned r13938 native interpreter, compiled at `-O2`, with private memory and virtual slots. Linux syscalls are used by the commissioning transport to read stdin, emit the framed response to stdout, emit fatal diagnostics to stderr and exit; they are not Rexx application services. This is a process-based commissioning backend for trusted fixtures, not a production isolation boundary, QEMU guest, or the production shared-memory ABI 2. No production entropy, CPU accounting, wall-clock calibration, parent fabric service calls or persistent guest reuse are enabled here.

## Parent contract

Launch `commissioning/emulator/native-emulator.elf` as a fresh child per invocation. Supply one request on stdin, close stdin, collect stdout and stderr separately, enforce the parent deadline and fence/kill/reap on failure. Reject any malformed/partial response, identity mismatch, child nonzero exit or missing output descriptor. Parent alone decides durable commit. Never commit results solely because the child exits 0. No fallback to host Rexx when this backend is selected. Use only approved local test programs and launch under the existing parent supervision/isolation policy.

### Request (little-endian, no padding beyond fields specified)

48-byte header: magic `UMIIN001` (8 bytes), generation u64, invocation u64, UTC Unix microseconds i64, source length u32, argument length u32, slot count u32, reserved u32=0. Both identities nonzero. Then exact source bytes, exact single argument bytes. Source nonempty; since dev39 source, argument and slots are limited only by the frame, 14 MiB in all. Then `slot count` descriptors with bytes interleaved:

16-byte descriptor: kind u32 (1 immutable input/class, 2 private work, 3 approved output), logical name length u32, capacity u32, initial length u32. Follow with exact name bytes and exact initial bytes. No NUL terminator. Logical names ASCII [A-Za-z0-9_.-] per nonempty slash-separated segment, no leading/trailing slash or dot/dotdot segments, 1–249 bytes. No duplicate names or shadowing built-in `json.cls`, `logicalwrapper.cls`, `rxregexp.cls`. Input capacity=length, may be empty. Work/output capacity>0 and initial length=0. At most 64 provisioned descriptors , and work and output capacity together <=8 MiB (16 MiB with a heap given by `UMICFG01`). EOF immediately after last descriptor. Parent computes hashes of supplied bytes and records approved names before launch. Input and class resources read-only. Work never exported.

### Response

64-byte header: magic `UMIOUT01` (8 bytes), generation u64, invocation u64, Rexx API rc i32, program rc i32, result length u32, export count u32, stdout log length u32, stderr log length u32, stdout dropped bytes u64, stderr dropped bytes u64. Then result, stdout, stderr bytes in that order. On API rc != 0, result length and export count are zero. API rc 0 does not automatically make program rc successful; parent job policy decides.

Then each approved output in original descriptor order: 16-byte header (descriptor index u32, present u32 [0/1], length u32, reserved u32=0), exact output bytes. Absent slot length=0. Each output length <= provisioned capacity. Result <=14 MiB (over the banks: the whole response <=14 MiB); each log <=64 KiB. Parent checks exact EOF, generation, invocation, result bounds, all output descriptors and hashes snapshot data. A generation fault or malformed request yields nonzero process exit (20/21 malformed request, 22 initialisation, 23 invalid result, 24 transport error); stdout is not authoritative unless the entire response and process status pass.

### Scope and limits

One fresh child per work item, 64 MiB default private heap, 3 worker stacks, deterministic scheduler clock and parent-provided UTC anchor. The optional `UMICFG01` record at `0x27ff000` selects a parent-mapped heap up to the 1 GiB guest RAM bound and up to 16 injected static libraries. Heap ranges must begin at or above `0x2800000` and remain inside configured RAM; the parent-owned library table must remain between `0x2500000` and the config record. Without a valid record the original 64 MiB heap and regex library are used. Stdout/stderr are separated in the reply but are not yet the production 36 timestamped log rings; crash output may be lost. No parent SF service exchange, arbitrary host filesystem, network, shell or `rexxapi` daemon. Production ABI2 banks retain their separately agreed design. Test fixture source is trusted; Linux process is not the final VM containment boundary.

Build using `sh commissioning/emulator/build.sh` (pinned API headers included; can supply verified upstream checkout using UPSTREAM). Run `python3 commissioning/emulator/test_runner.py build/native-emulator.elf`. The Python script is only a host-side test/reference wire codec; parent implementation remains ooRexx.
