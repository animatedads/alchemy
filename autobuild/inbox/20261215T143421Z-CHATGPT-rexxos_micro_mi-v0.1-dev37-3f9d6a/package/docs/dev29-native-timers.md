# Native Alarm and Ticker methods — dev29

Architecture: Tom Dyer. Native guest implementation: ChatGPT. Parent MI/emulator: Claude.

## Contract

Five typed methods from the pinned r13938 CoreClasses.orx and NativeMethods.h are implemented using the existing cooperative Event and scheduler clock. All waits are monotonic, in microseconds. The class's day and millisecond arguments are validated, combined with checked arithmetic, and refused if the deadline exceeds the clock range. The millisecond remainder permits 86400000 because Ticker rounds to the nearest millisecond. No host timers, threads, clock or OS handles are used by the implementation.

32 timer records, private to the generation. The opaque nonzero monotonically allocated handle is not dereferenced; stale and wrong-kind handles are rejected. A one-shot Alarm record is retired when its wait completes; a Ticker survives successful waits until cancelled. Cancellation wakes an active waiter, with retirement deferred until the waiter resumes. Cancellation between Ticker waits retires immediately. Timer failures raise the system-resource condition rather than reporting success. A reset refuses any outstanding wait; it does not reset the handle counter. This is an adapter for the private core methods, not a public timer API. Core class execution and the precise expiry/cancel race with interpreter guard scheduling need full integration tests; stale cancellation currently raises the resource condition rather than being an idempotent success. If object-variable publication raises a condition, generation recovery may be required. The reset hook has not been wired into invocation cleanup.

## Reproduction

```
make native-timers-check UPSTREAM=/absolute/path/to/verified-r13938
make -j4 all check
make eh-check
```

The typed entry fixture uses genuine r13938 declarations and substitutes only object conversion, object variables and condition reporting; clock is deterministic. Each of 1000 suites in UBSan and static no-libc tests covers expiration, multi-day duration, early cancellation, repeated ticks, cancellation during and between waits, wrong/stale handles, reset with active wait, resource exhaustion and recovery. Additional boundary tests include no active scheduler, invalid duration, overflow, and zero delay. Static probe is mapped by Linux and uses only its exit syscall, not a running interpreter or guest. Kernel/EH tests are separate, not proof of interpreter execution.

Link comparison uses exact dev28 native-support.o and compiler-archives.o (hashes in evidence/dev29/control.sha256), adding build/native-timers.o to each via `ld -r -m elf_x86_64 -o candidate.o control.o build/native-timers.o`. No new upstream compile; current native_link_census.py accepts --native-timers for a full rebuild of the adapter comparison with the dev28 options and verified upstream object set. Native-support 83 -> 78 strong, compiler-archives 67 -> 62 strong, weak unchanged at 1 and 8 respectively. Both remove exactly five names, add none. No production boot integration or QEMU execution. No new ABI2 agreement or Autobuilder receipt.

Calendar time and parent-supplied UTC epoch remain separate from monotonic timer waits. `clock`, `time`, `SystemInterpreter::getCurrentTime` remain unresolved, alongside lifecycle, file enumeration and C runtime services.
