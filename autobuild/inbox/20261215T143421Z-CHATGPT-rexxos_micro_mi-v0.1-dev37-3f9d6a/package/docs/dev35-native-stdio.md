# Dev35 — native formatted C I/O
Architecture: Tom Dyer. Native µMI implementation and qualification: ChatGPT.

The adapter implements `snprintf`, `printf`, `vprintf`, `fprintf`, `vfprintf`,
`fwrite`, `fflush`, `stdout`, `stderr` and `__isoc23_sscanf`. The latter is
restricted to `%p` and `0x%p`, the pointer scans used by NativeActivation.
It checks pointer-width overflow; other scan formats are refused.

The C formatter supports integer bases, strings, characters, pointers, field
width, precision, dynamic width/precision, signed/zero/alternate padding and
binary64 `%g`/`%G` (1–128 significant digits, default six, zero treated as one).
It constructs the exact decimal representation of the binary64 significand
using integer arithmetic, rounds once (nearest, ties even), then chooses fixed
or exponential notation. No host locale, libm or floating arithmetic is used
in the conversion. This is needed by NumberStringClass.cpp, which calls
`snprintf` with `%.*g` and precision up to 18. Other floating conversions,
wide strings, positional formats and `%n` are deliberately unsupported.
Pointer output is always `0x` followed by lowercase hexadecimal, including null.
`snprintf` provides normal truncation and required-length reporting for
supported formats, capped at 1 MiB; unsupported formats return -1 (the buffer
may contain a partial prefix). No general-purpose libc conformance claim.

Console writes are bounded at 16 KiB per call, atomic per record and delivered
synchronously via one trusted sink bound before interpreter startup. The
opaque FILE tokens are only for stdout and stderr, not host file handles.
Other FILE pointers are rejected, no implicit filesystem opening. `fwrite`
returns whole-item count or zero on rejection. Flush has no pending buffer.
Bind `umi::routed_console_sink` in production; the route test proves standard
fprintf follows activity-local library ownership and nested scope restoration.
The existing simple dev27 `umi_native_console_printf` ABI remains unchanged.
Production boot binding still outstanding. Runtime/job logs retain their
existing format; this change does not implement ABI2 export or UTC anchoring.

Qualification: `make native-stdio-check` and `make native-stdio-route-check
UPSTREAM=/verified/r13938`. 4,000 generated binary64 samples (including
subnormals and nonfinite values) compared to host snprintf under ASan/UBSan;
static no-libc witness reproduces fixed digest d864dc586892aa94. Explicit
integer, precision, truncation, pointer scan, rejected conversion and log
sink cases. Additional route variant: 1,000 interleaved lifecycles in UBSan
and 1,000 in static no-libc, verifying the existing 6,000 library and 2,000
job records per environment (some emissions replaced by standard fprintf).
Earlier ROM and routing targets also pass. Both ROM hashes unchanged.
`make -j4 all check eh-check` passed. First test assertion had incorrect
length (20 rather than 19); subsequent static build caught invalid test
arguments and placeholder hash. Both corrected; initial logs retained.
The route witness uses UBSan without ASan because of manual stack switching.

Controlled linkage: same verified dev34 native-support and compiler-archives
combined objects, add only native-stdio.o with `ld -r`. Before and after
undefined sets and input hashes in evidence/dev35. Both links pass; ten
strong names removed, no new names, final count 16 strong/8 weak. The earlier
26 count included ten (not eleven) formatted-I/O names. No fresh 203-unit
compile. Full census option `--native-stdio` includes the new build object.

Remaining: four linker names (_GLOBAL_OFFSET_TABLE_, __umi_eh_header,
__umi_map_start, __umi_map_end), strtod, clock, arc4random/getentropy/rand/srand,
close/exit/getpid/ioctl/open/read. Several of the latter are compiler archive
host references; their ownership and required semantics must be established
before elimination. Entropy must not be substituted with a predictable RNG.
No final native interpreter link or execution, real QEMU run, production
ABI2, or confirmed Autobuilder publication.
