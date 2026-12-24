# Rexxmas reversible C API witness v0.1-dev1

Architecture: Tom Dyer. ooRexx environment and bridge: ChatGPT.
Dependencies: accepted Alchemy packages oorexx_rexxmas_c_interpreter_v0.6
and oorexx_asm_machine_v0.1-dev1. No modification to either package.

## Purpose

The original compiler witness v0.1-dev1 had 60 link failures due to external
library dependencies. This extension links the exact compiled objects against
ten small x86-64 SysV ABI thunks (mov syscall-number into EAX; syscall; ret).
The non-Linux syscall numbers 9000–9009 dispatch to ApiEnvironment, a pure
ooRexx subclass of the accepted machine's LinuxEnvironment. No real OS
syscalls for these APIs, no host malloc/free, and no expected-value stubs.
The native comparison still uses the real C library via the original wrapper.

Implemented: malloc, calloc, realloc, free, memcpy, memmove, memset, strlen,
strcpy, strcat. A bounded 1 MiB heap at 0x60000000, aligned monotonically
allocated blocks separated by guard gaps, no address reuse; live allocation
checks on direct machine reads/writes as well as library operations.
Returns NULL on exhaustion, oversized allocation or selected failure ordinals.
calloc zeroes storage; malloc leaves bytes unknown; realloc preserves raw
bytes plus known masks, leaves old allocation alive on failure. Copy/move
preserve indeterminate bytes rather than reading padding as scalar values.
Strings refuse unknown bytes. Each API call updates per-name call ordinal,
trace and heap metadata using the machine's journalled AsmModule state; memory
writes use the journalled memory API. Refused instructions roll back changes.

## Qualification (24 Dec 2026, GCC 14.2.0, ooRexx r13938)

Selected exactly the 60 previously unlinked rows (34 source programs, 5
optimization levels as applicable). All 60 compiled-object hashes match the
original blocked objects exactly. All now link with the API thunks.
Native C/source comparisons: 60/60 agree. Actual machine runs: 56 agree,
4 explicit CPU refusals, zero incorrect completed values. The four are all
heap_padding_copy.c (O1/O2/O3/Os): compiled code loads a whole word containing
three unknown padding bytes, then shifts RBX right 32 bits. The result only
depends on the known high four bytes; the current CPU model refuses to shift
partially unknown registers. This is a CPU limitation, not a C failure, and
the strict qualifier remains nonzero. All 56 completed runs rewind to zero
and forward to the original result, heap metadata, bytes/known masks and API
trace, with no live heap blocks at successful program termination.

Seven fault-injection cases and seven fault/refusal fixtures: baseline and
first/second malloc failures, realloc failure preserves old allocation,
calloc failure, direct out-of-bounds and freed access, double/invalid free,
uninitialised scalar result (detected at the observation boundary), overlapping
memcpy, and uninitialised string. Undefined-behaviour fixtures are compiled
only for virtual execution; never executed natively. Fault tests compare
actual C engine results/diagnostics and actual machine results/refusals.

The branch test finds the second malloc transaction by searching the tape
for ORD.malloc=2, rewinds to immediately before that syscall, changes the
test policy, then runs new instructions from the same machine object. Original
return 15; new return -2 with first allocation freed and failure journalled.
The intervention (external failure schedule) is not itself a tape step; the
resulting program/API changes are taped. It does not dishonestly claim to
rewind the test operator's decision.

## Run

Set the two dependency roots to the accepted package directories:
    export REXXMAS_C_ROOT=/path/to/oorexx_rexxmas_c_interpreter_v0.6
    export REXXMAS_ASM_ROOT=/path/to/oorexx_asm_machine_v0.1-dev1
    sh run_tests.sh

Dependencies: GCC, GNU binutils, Python 3 orchestration and ooRexx.
The submission contains source and the fixed selection list, not generated
ELFs or duplicate interpreter dependencies. The separate evidence ZIP
retains generated binaries and observations. Native/virtual binaries are
built independently of any expected answer. Only the declared padding
refusal is accepted by the bounded Autobuilder gate; any other refusal,
unknown observation, wrong result, missing image or missing replay fails.
The strict qualification command reports every refusal as a non-pass.

## Limits

This is a deterministic dummy API profile, not production libc. No errno,
thread safety, allocator reuse, alignment variations, arbitrary libc
formatting, OS/network APIs or native processes. No claim to detect every
machine-level C UB: allocation extent checks do not track pointer origin
or C subobjects, and unknown bytes may legitimately be moved. The source
interpreter remains the more precise source-level witness. The machine
retains writes by instruction and API syscall, not a C-source variable
mapping. No complete ABI caller-clobber model; the thunks preserve more
registers than real libc is required to preserve. The 1 MiB cap is deliberate.
For realloc(p,0), this model selects free-and-NULL. Failure injection covers
allocation calls, not arbitrary I/O yet. The source-local branch test uses
the current machine's fixed stack and CPU limits.
