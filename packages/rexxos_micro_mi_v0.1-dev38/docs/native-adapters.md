# Native ooRexx platform adapter candidate

Source reference: official ooRexx/ooRexx commit 95125325c354ca3531956dd6ee9d11bb60217795, tree 83238e89c7d4966c9c27345e12ddcba829605bf9, SVN r13938. CODEX-PC verified a clean detached checkout, source inventory rc0 (REQ-00011213). Dev5 native timing was independently qualified (REQ-00011231). No upstream source is redistributed here; these are newly implemented candidate adapters. Full upstream integration has not been compiled.

| Upstream class | Native boundary |
|---|---|
| common/platform/unix/SysThread | `port/SysThread.hpp` and `port/Platform.cpp`: real cooperative identity and lifecycle; stack creation from a bounded pool, no pthread dependency. `terminate` detaches, not kill. Completed detached workers reaped at create, detach or unbind. `getMillisecondTicks` uses monotonic time; no wall time. |
| common/platform/unix/SysSemaphore | `port/SysSemaphore.hpp`: manual-reset broadcast event; timed and indefinite waits; lifetime checks reject closing while a caller is still waiting. No POSIX `timespec` helper. |
| common/platform/unix/SysMutex | Same header: recursive ownership, try/request, absolute timeout, release and quiescent close. No kernel lock elision or fabricated success. |
| interpreter/platform/unix/SysActivity | NOT PORTED. Must use native `ActivityId`, actual `Activities::bounds`, create/dispatch to real upstream `Activity::runThread`. Audit all `thread_id_t` and `pthread_t` call sites. |

The current native scheduler supports one root plus three worker slots. A bounded fixed pool (three 512 KiB stacks) is used for this qualification; the adapter accepts smaller aligned stacks down to 4 KiB, not larger stacks. There is no preemption or arbitrary foreign thread attachment. `Platform` has exclusive ownership of its worker slots during binding; do not mix its thread creation with raw scheduler creation. Thread result pointers are ignored, matching the `SysThread` join wrapper's void result, not a POSIX join interface. Unexpected deadlock traps; false timeout is never manufactured. Clock is experimental and polling, no wall clock. It is not migration-safe.

C++ runtime binding is separate in `src/cxx_heap.cpp`. The guest checks real virtual dispatch/deletion and heap recovery. Global `new/delete` support normal alignment only; allocation before binding or exhaustion traps; no exception ABI, RTTI, TLS, aligned allocation or libc implementation. Static constructor test precedes binding; the full interpreter may need the allocator initialized before constructors. Do not treat this as full C++ runtime support. The host platform tests use real native stack switching; they do not exercise guest global operators. Guest validation is mandatory before claiming those operators work on the target.

Next real-port evidence gate: collect pinned source call-site inventory (script below), adapt actual `SysActivity`, source-native compile/link against upstream r13938, establish generated interpreter image and REXXAPI initialization, execute embedded `boot.rex` and validate a computed witness. No hardcoded output or host interpreter substitution. Maintain independent native G7 platform identity.
