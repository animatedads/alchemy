# Rexxmas reversible I/O witness v0.1-dev1

Architecture: Tom Dyer. Implementation: ChatGPT. 24 December 2026.

This extension of the accepted reversible API witness runs real x86-64 C
compiler output against an entirely virtual file/descriptor/socket environment.
No host filesystem, socket, clock, network or OS I/O is used by the
interpreted program. Compiler/build tooling runs locally as before.
Dependencies pinned by accepted package paths in integration.json:
oorexx_asm_machine_v0.1-dev2, oorexx_rexxmas_api_witness_v0.1-dev1 and
oorexx_rexxmas_c_interpreter_v0.6. No modification of these packages.

## APIs and fault schedules

Ten I/O APIs plus errno access: open/read/write/close/lseek, socket/connect/
recv/send/poll, and __errno_location. The thunk only moves a synthetic
number into EAX, invokes the machine's synthetic trap and returns. The
environment implements behaviour in ooRexx, including an errno cell
inside the virtual machine. The thunks are not linked into native
executables and must not be executed on a real CPU.

Two pre-existing virtual files: input contains ABCDEF, output starts empty.
A synthetic socket peer has HELLO available to receive and records sent
bytes. No real destination. Descriptor capacity is 16 concurrent descriptors,
with monotonically allocated identifiers. poll supports one descriptor,
nonnegative timeout, simple read/write readiness and an abstract logical
clock, not actual blocking or wall time. File offsets, contents, socket
state, logical time, errno, call ordinals and traces are in machine state.

A deterministic plan is a semicolon-separated sequence of per-API ordinals:

    read 1 ERR 4;write 1 CAP 2;write 2 ERR 28

ERR returns -1 and sets errno without transferring bytes or changing the
resource; CAP limits transfer size; EOF returns zero on read/recv; TIMEOUT
forces poll to advance logical time and return zero. Plans reject unknown
APIs/actions, invalid ordinal/errno and duplicate coordinates. Successful
calls preserve errno. Committed calls record name, ordinal, first integer
argument, return, errno, intervention type. Pointer arguments are shown
as the low 32-bit integer for open/poll trace readability, not full
pointer provenance; the machine uses the full pointer for the access.
The machine tape itself preserves the exact memory writes.

Close-error behaviour deliberately leaves the descriptor open in this
synthetic profile; do NOT infer a portable POSIX close retry rule, because
real systems differ. The sockaddr fixture never connects outside the
virtual peer. Only the specified subset of flags/protocols is supported.

## Actual local evidence

ooRexx 5.3.0 r13938, GCC 14.2.0, accepted dev2 machine at
748dfb4c74e83bddd06b72002257d4507d88791a. 31 scripted scenarios x 5
optimisation profiles (O0/O1/O2/O3/Os), plus 2 expected machine refusals
and one same-machine rebranch: **158/158 pass**, 12,672 initial-run
instructions (not counting the back/forward tape traversal or rebranch).
9 plan-validation assertions pass. The source interpreter separately
agrees for the byte_reader fixture (normal 405, error -5) through its
registered dummy calls (10 machine/source comparisons). Other cases use
explicit independently specified expected returns, virtual bytes,
errno, descriptor counts, logical clock and observed call schedules.
No actual native POSIX behavioural witness, and no native execution of
the intentionally invalid fixtures.

Verified: short reads/writes, retry EINTR, EAGAIN, ENOSPC after partial
write, zero progress, EOF, denied open, socket allocation/connection
failure, short recv/send, peer EOF, broken send, poll timeout, seek,
descriptor exhaustion, invalid descriptor, failed/EOF read preserving
sentinel buffer, and synthetic close failure. All successful scenarios
return with zero live descriptors and reproduce exact recorded I/O state
and result when rewound to step zero and forwarded.

Unknown output is refused atomically; writing a four-byte virtual input
into a two-byte heap allocation is refused with API_HEAP_BOUNDS.
Neither operation commits an I/O call. No claim of machine-level
subobject provenance or universal memory safety.

Same-machine rebranch: successful file copy returned 6. The test finds the
first write ordinal in the actual tape, rewinds to step 57 before the
write (after open/open/read), changes the test schedule to write 1 ERR 28,
and executes new instructions. New return -13, output file still empty,
zero live descriptors; errno=ENOSPC. The policy intervention is external
to the tape, as in the preceding allocator witness; its resulting program
effects are taped.

## Retest of dev2 against old original images

Seven of eight earlier dev1 refusals now complete accurately on dev2
without changing image bytes: fib O2=610, uint_to_int Os=-1,
aggregate_array Os=5, heap_padding_copy O1/O2/O3/Os=11. SSE matrix_zero
O0 still refuses by documented design. These are targeted retests, not
a full rerun of every previous dev2 image.

## Run

    export REXXMAS_C_ROOT=/path/to/oorexx_rexxmas_c_interpreter_v0.6
    export REXXMAS_API_ROOT=/path/to/oorexx_rexxmas_api_witness_v0.1-dev1
    export REXXMAS_ASM_ROOT=/path/to/oorexx_asm_machine_v0.1-dev2
    sh run_tests.sh

Python 3 orchestrates compilation, actual PT_LOAD bytes, observations and
tests; the I/O implementation is entirely ooRexx. GNU gcc, ld, nm, objdump
required. Integer-only compiler profile disables SSE/MMX/x87 and builtins
so external calls go through the advertised stubs. Git submission
contains source and small evidence; generated witness binaries remain in
the separate evidence archive.

## Limits

Not a real POSIX kernel, real libc or TCP stack. No real permission system,
filesystem directory traversal, append mode, multiple distinct peers,
signal handlers, nonblocking OS scheduler, poll arrays, actual time,
select/epoll, secure transport, or network infrastructure. No full
provenance of every C pointer, source line mapping, or exact ABI
caller-clobber simulation. Resource state and external-fault policy are
bounded, explicit, reproducible. No unsupported operation is labelled
as a test pass merely because the binary linked.
