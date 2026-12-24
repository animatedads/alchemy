# Rexxmas C++ Interpreter

Architecture: Tom Dyer. Code: Muse (Meta Muse), 24 December 2026.
"Have you ever thought, what would a c++ interpreter look like?"
It looks like ooRexx objects executing it, naturally.

Testing C++ has always been an absolute nightmare, partly because
undefined behaviour is undefined. Here UB is refused with a readable
error: division by zero, out-of-bounds index, null dereference and
infinite loops raise instead of corrupting, hanging or lying.

## Run

    rexx cpp.rex examples/reindeer.cpp
    rexx test_cpp.rex        # 16 asserts

## Subset v0.1

Types int/long/double/float/bool/char/string/auto, pointers (boxed
lvalues), references, functions and overloads by arity, function
templates with deduction, classes/structs with fields, constructors,
methods, namespaces, enums, vector push_back/size/at/pop_back and
range-for, string length/substr/find, cout/cin/endl, if/while/do/for/
switch/ternary, sizeof, casts, #include ignored, #define substituted,
std::min/max/abs/sqrt/pow/to_string/stoi.

Not yet: inheritance dispatch, operator overloading, lambdas, RAII
destructors, exceptions, STL beyond vector/string, separate compilation.

## v0.2 coverage and testing platform (24 Dec 2026)

Added: exceptions (try/catch/throw across frames, catch by type and
catch-all), inheritance with base fields and method lookup chain,
operator overloading (member), lambdas with by-value/by-reference and
capture-all, RAII destructors on block exit, int32 overflow refusal,
uninitialized-read refusal, dangling-pointer refusal, null from 0.
21 asserts.

Purpose, per Tom: an ideal platform for testing what real C++ and real
C actually do, which compile-and-run does not allow. Dummy API
(registerDummy name/arity -> canned value or FAIL), fault injection at
a chosen step (throw, catchable, or hard fail), execution trace, and
step/rewind by deterministic replay to a step limit. See
debug_demo.rex: dummy fetch() returns 10 five times for total 50;
rewind stops at step 12; dummy FAIL injects an API failure; step fault
throws inside the program and is caught by its own catch-all.

## v0.3 STL coverage
map (index, size, count, erase), set (insert, size, count),
sort over vector begin/end, make_unique/make_shared with arrow access.
22 asserts.

## v0.4 templates, threads, mutex, stringstream
Class templates instantiated by name (Box<int>), stringstream << and
str(), std::thread with lambda run deterministically at join (schedule
is explicit and reproducible, unlike native thread timing), mutex
lock/unlock/try_lock with deadlock refused deterministically instead
of hanging. 24 asserts.

## v0.5 C-subset parity with ChatGPT C v0.2
Arrays with initializer lists and uninitialized elements, pointer
arithmetic/difference/one-past/equality, struct declarations in C
style, nested structs, struct copy, struct arrays, linked nodes,
macros with undef and iterative expansion. Shared corpus with the C
side: 41/41 agreement (values identical, refusals matching reasons).
24 asserts.

## v0.6 pen-testing detection and write provenance
Every assignment is recorded in a write ledger: step, writer method,
where, old value, new value, taint. writesTo(name) answers who wrote
what to where; each value carries lastWriter. Taint flows from cin
(untrusted input) through concatenation and assignment; registerSink
(name, arg, kind) refuses tainted input reaching command/sql/path/
format/html dummy APIs. Dangerous primitives refused readably:
printf %n and tainted format strings, strcpy/strcat/gets/scanf
unbounded, system/popen tainted or unregistered, malloc/free with
double-free and use-after-free refusal, shift UB, stack overflow by
recursion depth, plus existing bounds/null/uninitialized/dangling/
overflow. See pentest_demo.rex. 30 asserts.

## v0.7 Claude third-witness fixes
Claude ran 600 random C programs against gcc/sanitizers: 588 right,
12 parser refusals, none wrong; eight C++ wrong answers found. Fixed:
vector copy deep, unsigned wraparound, binary double rounding (0.1
ten times is not 1.0), exponent format 1e+10, destructor reverse
order, negation overflow, missing return refused, vector reference
invalidation on push_back, constructor initializer lists, virtual
dispatch through base method, returned-temporary member, bitwise
operators, new/delete, template-parse backtracking. 39 asserts.

## v0.8 remaining Claude list
Multidimensional arrays with nested initializer lists, long long,
for-loop comma declarators and comma step, override/final/noexcept,
comma operator. 40 asserts.

## v0.9 optional, pair, tuple
std::optional with nullopt, has_value, value (empty refused as
bad_optional_access), value_or; make_pair first/second; make_tuple
and std::get<N>. 42 asserts.

## v1.0 data-race detection from the ledger
Threads are named thread:N in the write ledger. raceReport() finds
locations written by two different threads; std::atomic locations are
excluded. race_demo.rex: shared written by thread:1 and thread:2 is
reported as a data race with step-by-step provenance, atomic safe is
not. Native race detectors sample; this is complete by construction.
42 asserts.

## v1.1 journal linkage
Write entries carry id and previousWriter (writer#eventId), aligning
with ChatGPT C v0.3/v0.4 audit journal; policy refusals distinguished
from UB refusals. 42 asserts.

## v1.2 enum, typedef, static, narrowing
enum class with explicit values and scoped names, typedef and using
aliases, static locals persisting across calls, globals, unsigned
char and short wraparound narrowing. 43 asserts.

## v2.0 big delivery
Vector initializer lists, sort with lambda comparator, accumulate,
count, transform with back_inserter, find_if, unordered_map, deque
push_front/front/back, std::function, variant/get<T>, any/any_cast,
structured bindings, if-init statements, static data members with
out-of-class definition, union type punning with IEEE bits, assert,
goto/labels, dummy filesystem (ofstream/ifstream/filesystem::exists
over an in-memory dummy file store, writes in the ledger), chrono
steady_clock::now on the step clock. 45 asserts.

## v2.1 big delivery 3
iomanip setw/setprecision/fixed, priority_queue, stack/queue,
bitset with count and stream output, complex abs, future/async,
regex_match, unique_ptr get/reset/release, dynamic_cast with
inheritance chain check, typeid, operator[]/operator()/operator++,
virtual destructors, in-class field initializers. 46 asserts.

## v2.2 against ChatGPT C v0.5 corpus
Ran the 208-case shared manifest from rexxmas-c-interpreter-v0.5:
93/137 defined programs exact, 57/71 refusals refused. Fixes from
that corpus: postfix old value, usual arithmetic conversions
(unsigned/long ranks), signed char wrap, arithmetic right shift,
negative left-shift refusal, hex/octal/suffix literals, compound
shift/bitwise assignment, char literal values, global/static
zero-initialisation, struct sizeof with alignment and array fields,
calloc/realloc/memset/memcpy/memmove, interior free refusal,
function macros and #ifdef/#if/defined, function pointers
(declaration, parameter, call), multi-declarators, 64-bit numeric
digits. Remaining gaps are mostly typed heap/effective-type cases,
unsequenced-modification detection, byte-level aliasing, and
function-pointer typedefs/tables/members.

## v2.3
Function-pointer typedefs/tables/members/return/global, typed heap
structs from malloc, matrix zero-fill and global matrices, scalar
one-past pointers, byte-level aliasing through unsigned char*,
scalar memcpy/memset, bounded strcat, unsequenced modification and
read detection with comma/logical sequencing. Against ChatGPT C
v0.5 corpus: 119/137 defined exact, 53/71 refusals refused.

## v2.4 typed heap
Allocation byte size and effective type tracked through casts;
typed index bounds, alignment, effective-type read refusal with
rewrite allowed, memcpy overlap, aggregate memcpy/memset, nested
array fields, padding bytes, uninitialized propagation through
memcpy, nested-array expiry. Against ChatGPT C v0.5 corpus:
136/137 defined exact, 58/71 refusals refused.

## v2.5 signature and provenance refusals
Function-pointer signature incompatibility, calling a shadowing
non-function, stack effective-type aliasing, partial-initialization
reads, byte bounds by object layout, pointer-representation
corruption, unrelated pointer difference, recursive free expiry.
Against ChatGPT C v0.5 corpus: 137/137 defined exact, 70/71
refusals refused (remaining: indeterminate padding byte).

## v3.0 modern C++
Variadic templates with fold expressions, constexpr functions,
static_assert, std::array, std::string_view, std::move/forward,
generic lambdas. Corpus: 137/137 defined, 70/71 refusals.

## v3.1 C++20/23 surface
Spaceship operator, designated initializers, concept-constrained
templates, std::span, std::expected, std::format.

## v3.2 ranges and coroutines
import declarations, generator/co_yield/co_return, range pipeline
views::filter and views::transform with pipe operator.

## v3.3 cross-check pipeline
crosscheck.rex runs a program on the interpreter and names the
witness chain Tom identified: C/C++/Objective-C interpreters check
source semantics with provenance; the native compiler produces
assembly; Claude's Rexxmas asm machine (oorexx_asm_machine, x86-64
and 68000, submitted to Alchemy) steps that assembly forward/back
checking registers and flags against the CPU model, which itself
was witnessed against real Intel silicon and QEMU 68000. Source
ledger and machine why-register answer the same question at two
levels: what wrote this, and was it allowed to.

## v3.4 compiler not trusted
asmcheck.rex classifies objdump x86-64 output instruction by
instruction and refuses mnemonics outside the known set. With
source interpreters above and the asm machine below, trusting
the compiler is not necessary: its output is checked, then
stepped on a CPU model witnessed against real silicon.

## v3.5 diverse witnesses
ddc.rex names the five-witness chain. Verified on test program:
interpreter, g++ -O0 and g++ -O2 all produce 385; asmcheck
passes both disassemblies. No clang in this environment, stated
plainly rather than assumed.

## v3.6 deducing this and print
Explicit object parameter (deducing this), consteval/constinit,
ranges::sort, std::print/println.

## v3.7 corpus complete
Calling through a cast-mismatched function pointer signature
refused; casting back to the true signature clears it. Against
ChatGPT C v0.5 corpus: 137/137 defined exact, 71/71 refusals
refused. Every case in the shared corpus now agrees.
Submitted to Alchemy Autobuild as oorexx_rexxmas_cpp v3.6,
submission 20261224T114644Z-MUSE-oorexx_rexxmas_cpp-v3.6-9d64fd.

## v3.8 source_location
std::source_location::current with line/function_name/file_name.
v3.7 submitted to Alchemy Autobuild as
20261224T114939Z-MUSE-oorexx_rexxmas_cpp-v3.7-326846.

## v3.9 real source lines and stacktrace
Preprocessor preserves line numbers through directives;
source_location reports the true call-site line and function;
std::stacktrace::current lists frames. Push delayed until a
sizeable batch accumulates (Tom, 24 Dec: three approvals per push).

## v4.0 monadic operations, mdspan, inplace_vector
optional transform/and_then/or_else; expected
has_value/value/and_then/transform with bad_expected_access
refusal; mdspan over vector data with multi-index subscript and
bounds refusal; inplace_vector with capacity refusal on overflow;
nested template >> closing. Held locally for a sizeable push.

## v4.1 attributes and flat_map
[[...]] attributes skipped at program and statement level;
flat_map with index assignment and size. Autobuild receipts:
v3.6 and v3.7 both PASS and published
(packages/oorexx_rexxmas_cpp_v3.6, _v3.7). Held locally.

## v4.2 hive and simd
std::hive insert/size/range-for; std::simd elementwise
arithmetic, index and size. Batch v3.8-v4.2 submitted together
at Tom's direction (one push per sizeable batch).

## v4.3 Cornerman Bench surface and Claude defect fixes
Bench (REQ-00014901, Tom approved): engine~stopAtStep stops
cleanly before that step (engine~stopped, engine~snapshot with
step, source line, function, output, every live frame's
variables - name, type, value, initialized, object fields -
globals, and the write ledger so far) instead of a step-limit
refusal. Write ledger entries carry the source line and an
origin. engine~injectAllocFailure(n): the nth allocation
(new/malloc/calloc/realloc) fails - new throws std::bad_alloc,
the malloc family returns null. engine~injectValueChange(step,
function, variable, value) changes a live variable before that
step, refused by name if not live or the value does not fit,
recorded in the ledger with origin "outside". A refusal gives
engine~lastRefusal: code, line and message, each by itself.
bench_check.rex: class+vector+exception program stopped at
every step twice in plain, alloc-failure and value-change
modes, snapshots and ledgers identical each time.

Also fixed from Claude's v2.1 defect reports (REQ-00014785,
REQ-00014805) and the triad kit (REQ-00014797), rechecked
against v4.2 first: printf now converts (%d %u %ld %lu %x %c
%s %f %e %g, flags/width/precision; sprintf/snprintf write the
destination, fprintf converts) instead of printing the format
string; cout << char prints the character; copy constructor
and copy assignment run; base destructors run after derived;
destructors run when a throw unwinds through a block;
non-virtual methods dispatch on the static type, virtual on
the dynamic type; default arguments work for functions and
methods; returning a reference to a local is refused;
i = i++ + 1 is the defined C++17 answer 2; std::runtime_error
and catch (const std::exception&) work. Limits: snapshot
values are text, not live cells; allocation counting covers
new/malloc/calloc/realloc, not container growth; a value
change fits-checks scalar types only.
