# Upstream source pin and µMI interface boundary

Official mirror: https://github.com/ooRexx/ooRexx
Commit: 95125325c354ca3531956dd6ee9d11bb60217795
Tree: 83238e89c7d4966c9c27345e12ddcba829605bf9
Git SVN provenance: https://svn.code.sf.net/p/oorexx/code-0/main/trunk@13938 (UUID 0b6cbdbe-3aab-466e-b73a-abd511dda0a2).
Verified by GitHub commit/tree metadata, 13 Dec 2026. The complete source has not been copied into the cloud build environment (network unavailable). It is not vendored in this archive.

Read-only source review at that commit:
- `common/platform/unix/SysThread.hpp/.cpp`: attach/current identity, startup/shutdown, creation, dispatch, termination, join, yielding, millisecond/microsecond sleep; 512 KiB default thread stack. Activity runtime needs real thread identities.
- `common/platform/unix/SysSemaphore.hpp/.cpp`: recursive mutex ownership, immediate acquisition, timed acquisition, event post broadcasts, event remains posted until reset; indefinite and timed waits.
- `interpreter/platform/unix/SysActivity.cpp`: launch activity and obtain actual current stack low address and size for recursion checks; platform implementation uses pthreads and may use thread-local caches. µMI must supply actual stack bounds.

Dev4: one-vCPU stackful cooperative activities, root + three worker slots; each worker has a 512 KiB static stack, monotonic IDs, bounded stack checks/canary, join/reap, explicit yield and park/wake, recursive mutex and manual-reset broadcast event. Same native context switch and scheduler run in the host test and guest; host only uses pthread_getattr_np to establish the root stack bounds. The host activity test uses UBSan, not ASan (custom stacks not registered with ASan). Existing heap/image tests retain ASan and UBSan.

Not yet provided: preemption, timed waits, clock, TLS, C++ exceptions or unwinding, FPU/SIMD state, guard pages, detachment, concurrent independent scheduler instances, real ooRexx SysThread/SysActivity adapters, REXXAPI, native packages, XTP. No pthread API is claimed. If every activity is waiting, park refuses instead of pretending an event occurred; a terminal worker with no runnable successor traps. No indefinite blocking or external event source exists yet. Guest interrupts remain disabled; no arbitrary third-party code may execute.

Source qualification (on a host permitted to retrieve public source):
```
git clone --no-checkout https://github.com/ooRexx/ooRexx.git oorexx-r13938
git -C oorexx-r13938 checkout --detach 95125325c354ca3531956dd6ee9d11bb60217795
sh tests/source_inventory.sh /absolute/path/to/oorexx-r13938
```
This is an explicit source acquisition step, not a network dependency of the kernel build. Alternatively use an unmodified upstream SVN checkout at r13938. A full source-native link closure and platform adapter must precede any interpreter execution claim. The current guest merely validates the embedded Rexx source.

Update dev6: exact clean upstream checkout was independently verified on the Architect's host in REQ-00011213, and dev5 guest timing passed REQ-00011231. Candidate `SysThread`, `SysSemaphore`, `SysMutex` adapters now exist; `SysActivity` and full source-native compilation remain outstanding. The earlier dev4 limitations are historical; see native-adapters.md for current limits.
